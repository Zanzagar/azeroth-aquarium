'use strict';
// The whole app on a real Electron, in its standard look, for tests only: scripts/check-art.mjs copies this file into a
// built app, as the entry in place of the app's own. It starts the app's launch.js as Windows would start the viewer or the
// screensaver, with stand-ins only for what a computer without a desktop lacks: the display, the tray, the idle clock, and
// a graphics card, whose work the processor does. It watches, takes the pictures, does what a player would do, and prints one
// line of JSON.
//
// Usage: electron <built app> <plan as JSON>
//   mode: viewer or screensaver; width, height: the display's size; qualities: those of the fish in the save; data,
//   picture, otherPicture, statusPicture: a folder and three files;
//   stage: loading, reef or failed, how far the screensaver's tank is when the input comes; input: key, click or move;
//   other: what a second display shows beside the screensaver's tank, reef or 2D. With 2D its page gets no graphics card. The
//   input goes to that display;
//   one: the player picked one tank across both displays. Then with 2D it is the tank's page that loses its card. The two fish of a
//   save start on one display each, and the picture is taken before either has left its own;
//   frameMs: how long each frame takes by the page's clock, since the processor's own pace here means nothing. A viewer with
//   the stage slow only waits for Status to say that the PC is too slow.
const { app, BrowserWindow, dialog, ipcMain, protocol, session, shell } = require('electron');
const fs = require('node:fs');
const { launch } = require('./src/main/launch.js');

const plan = JSON.parse(process.argv.at(-1));
const report = { ...plan, notes: [] };
// TUNABLE: after this long a run hangs. The processor does the graphics card's work, and may have other work besides: the slow
// viewer, which has to draw some 335 frames before it gives up, took 95 to 148 s, and the large one with fish 99 to 188 s.
const LONGEST_MS = 300000;
// TUNABLE: the least size of a fish in the small picture that PATCHES counts them in. The two of the save were 71 to 187 pixels
// there, and the tip of a fin that a thin gap cuts off is 1 or 2.
const LEAST_FISH = 10;

// Milliseconds since the computer started, the same for every program on it (Linux). The time of day will not do: it can be
// set while a run is under way, and on WSL it was seen to jump six seconds and back every few seconds.
const now = () => Number(process.hrtime.bigint()) / 1e6;
const wait = (ms) => new Promise((resolve) => { setTimeout(resolve, ms); });
function finish(code, more = {}) {
  process.stdout.write(`${JSON.stringify({ ...report, ...more })}\n`);
  process.exit(code);
}
setTimeout(() => finish(2, { problem: 'it took too long' }), LONGEST_MS);

const bounds = { x: 0, y: 0, width: plan.width, height: plan.height };
const display = { id: 1, label: '', scaleFactor: 1, bounds, workArea: bounds, size: { width: plan.width, height: plan.height } };
// To the left of the first and a little lower: two displays are seldom level.
const displays = [display, ...(plan.other ? [{ ...display, id: 2, bounds: { ...bounds, x: -plan.width, y: Math.round(plan.height * 0.2) } }] : [])];
let menu = [];
let mouse = { x: 90, y: 60 }; // on a desktop where a pixel is a pixel
const electron = { app, BrowserWindow, dialog, ipcMain, protocol, session, shell,
  screen: { on() {}, getAllDisplays: () => displays, getPrimaryDisplay: () => display, getDisplayMatching: () => display,
    getCursorScreenPoint: () => mouse, dipToScreenPoint: (point) => point },
  powerMonitor: { on() {}, getSystemIdleTime: () => 3600, isOnBatteryPower: () => false },
  Menu: { setApplicationMenu() {}, buildFromTemplate: (items) => items },
  Tray: class { setToolTip() {} setContextMenu(items) { menu = items; } on() {} } };

const OTHER = plan.one ? 'follow=1' : 'water=1'; // in the address of the other display's page

// Run in the page before it opens the look: WebGL by the processor passes for a graphics card, the page's canvases are kept
// where questions can find them, and its frames come at an even pace by the clock they are given.
const PREPARE = `(() => {
  // Where in a tank across both displays each fish has its stretch: the first at the left end, the second at the right.
  let fish = 0;
  if (${plan.one === true}) Math.random = () => [0.01, 0.99][fish++ % 2];
  const { requestAnimationFrame } = window;
  let clock = null;
  window.requestAnimationFrame = (draw) => requestAnimationFrame.call(window, (now) => {
    clock = (clock ?? now) + ${plan.frameMs ?? 1000 / 30};
    draw(clock);
  });
  const { getContext } = HTMLCanvasElement.prototype;
  const kept = window.kept = { canvases: new Set(), gl: null, refused: false };
  HTMLCanvasElement.prototype.getContext = function (kind, attributes) {
    if (this.id !== 'tank') kept.canvases.add(this);
    if (kind !== 'webgl2') return getContext.call(this, kind, attributes);
    if (${plan.other === '2D' && !plan.one} && location.search.includes('${OTHER}')) {
      kept.refused = true;
      return null;
    }
    const gl = getContext.call(this, kind, { ...attributes, failIfMajorPerformanceCaveat: false });
    const { getParameter } = gl;
    gl.getParameter = (name) => (name === 0x9246 ? 'A graphics card' : getParameter.call(gl, name));
    return (kept.gl = gl);
  };
})()`;
// What is on the tank's canvas. The 2D water is one colour from side to side, where no fish or bubble is; the reef is not. A
// canvas with nothing on it is clear, and so neither. A black one passes for water here. So rows is the colour that most of a row has, at
// three heights, and check-art.mjs compares that with the water's own.
const LOOK = `(() => {
  const tank = document.getElementById('tank');
  const { data } = tank.getContext('2d').getImageData(0, Math.floor(tank.height * 0.7), tank.width, 1);
  const colours = new Set();
  let solid = true;
  for (let i = 0; i < data.length; i += 4) {
    colours.add(data[i] << 16 | data[i + 1] << 8 | data[i + 2]);
    solid &&= data[i + 3] === 255;
  }
  const reef = colours.size > tank.width / 8;
  const rows = [0.1, 0.4, 0.7].map((at) => {
    const row = tank.getContext('2d').getImageData(0, Math.floor(tank.height * at), tank.width, 1).data;
    const counts = new Map();
    for (let i = 0; i < row.length; i += 4) {
      const colour = row.slice(i, i + 3).join();
      counts.set(colour, (counts.get(colour) ?? 0) + 1);
    }
    const [[most]] = [...counts].sort(([, a], [, b]) => b - a);
    return [at, ...most.split(',').map(Number)];
  });
  return { rows, size: [tank.width, tank.height], reef: solid && reef, water: solid && !reef,
    refused: window.kept.refused, opened: window.kept.gl !== null, lost: Boolean(window.kept.gl?.isContextLost()),
    kept: [...window.kept.canvases].reduce((sum, c) => sum + c.width * c.height, 0) };
})()`;
// The fish in the reef: how many separate patches they make on the surface that holds nothing else, made small, for the
// patches to be found in one go. A patch counts when it has the size of a fish, and is on the tank as well: when nearly all of
// its solid pixels, one for each of the small picture, are the same there.
const PATCHES = `(() => {
  const tank = document.getElementById('tank');
  const glass = [...window.kept.canvases].findLast((c) => c.width === tank.width && c.height === tank.height && c.getContext('2d') === null);
  if (!glass) return 0;
  const small = document.createElement('canvas');
  const [width, height] = [160, Math.round(160 * tank.height / tank.width)];
  Object.assign(small, { width, height });
  const ctx = small.getContext('2d');
  ctx.drawImage(glass, 0, 0, width, height);
  const { data } = ctx.getImageData(0, 0, width, height);
  Object.assign(small, { width: tank.width, height: tank.height });
  ctx.drawImage(glass, 0, 0);
  const [fish, shown] = [ctx, tank.getContext('2d')].map((c) => c.getImageData(0, 0, tank.width, tank.height).data);
  small.width = 0; // it is no canvas of the page's
  const pixelAt = (i) => 4 * (Math.floor((Math.floor(i / width) + 0.5) * tank.height / height) * tank.width + Math.floor((i % width + 0.5) * tank.width / width));
  const seen = Array.from({ length: width * height }, (_, i) => data[4 * i + 3] === 0);
  let patches = 0;
  seen.forEach((_, start) => {
    if (seen[start]) return;
    let [solid, same] = [0, 0];
    const next = [start];
    while (next.length > 0) {
      const i = next.pop();
      if (seen[i]) continue;
      seen[i] = true;
      const at = pixelAt(i);
      if (fish[at + 3] === 255) {
        solid += 1;
        if ([0, 1, 2].every((k) => Math.abs(fish[at + k] - shown[at + k]) <= 2)) same += 1;
      }
      const x = i % width;
      for (const [near, there] of [[i - 1, x > 0], [i + 1, x < width - 1], [i - width, i >= width], [i + width, i < width * (height - 1)]]) {
        if (there && !seen[near]) next.push(near);
      }
    }
    if (solid >= ${LEAST_FISH} && same >= 0.9 * solid) patches += 1;
  });
  return patches;
})()`;
// The fish of the 2D tank: which of these colours, the bodies of every quality, are on the canvas. The answer is how many fish
// the save has when they are those of its fish and no others, and else the qualities that are there. With one tank across both
// displays it is always those, a list.
const spriteQuestion = (bodies) => `(() => {
  const tank = document.getElementById('tank');
  const { data } = tank.getContext('2d').getImageData(0, 0, tank.width, tank.height);
  const pixels = new Map(${JSON.stringify(bodies.map((hex) => [parseInt(hex.slice(1), 16), 0]))});
  for (let i = 0; i < data.length; i += 4) {
    const colour = data[i] << 16 | data[i + 1] << 8 | data[i + 2];
    if (pixels.has(colour)) pixels.set(colour, pixels.get(colour) + 1);
  }
  const seen = [...pixels.values()].flatMap((count, q) => (count >= 20 ? [q] : []));
  return ${plan.one === true} ? seen : String(seen) === '${[...new Set(plan.qualities)].toSorted()}' ? ${plan.qualities.length} : 'qualities ' + seen;
})()`;
const LOSE = `window.kept.gl.getExtension('WEBGL_lose_context').loseContext()`;

const pageOf = (name) => BrowserWindow.getAllWindows().find((win) => {
  const url = win.webContents.getURL();
  return url.includes(name) && url.includes(OTHER) === (name === OTHER);
});
const ask = (win, question) => win.webContents.executeJavaScript(question);
app.on('web-contents-created', (_event, contents) => {
  contents.on('dom-ready', () => { if (contents.getURL().includes('index.html')) contents.executeJavaScript(PREPARE); });
});

// Looks at the tank, or at the other display, until it is as asked.
async function tankIs(good, name = 'index.html') {
  for (;;) {
    const win = pageOf(name);
    const seen = win && !win.webContents.isLoading() ? await ask(win, LOOK) : null;
    if (seen && good(seen)) return seen;
    await wait(50);
  }
}
// Waits until the reef, or the 2D tank, shows every fish of the save. The viewer reads the save once it has been quiet for a
// while, which can be after the reef came, and two fish that swim past each other are one patch.
async function allFish(question, good) {
  for (;;) {
    const seen = await tankIs(good);
    report.fish = await ask(pageOf('index.html'), question);
    if (report.fish === plan.qualities.length) return seen;
    await wait(50);
  }
}
const reefWithFish = () => allFish(PATCHES, ({ reef, lost }) => reef && !lost);
// The same for one tank across both displays, with one of its two fish on each. Only the news of the first page brings the other
// page a fish.
async function oneTankWithFish() {
  for (;;) {
    const [seen] = [await tankIs(({ reef, lost }) => reef && !lost), await tankIs(({ reef, lost }) => reef && !lost, OTHER)];
    report.perDisplay = [await ask(pageOf('index.html'), PATCHES), await ask(pageOf(OTHER), PATCHES)];
    report.fish = report.perDisplay[0] + report.perDisplay[1];
    if (report.perDisplay.every((count) => count === plan.qualities.length / 2)) return seen;
    await wait(50);
  }
}
async function flatWithFish(night) {
  const { fishColors } = await import('./src/renderer/palette.js');
  const question = spriteQuestion([0, 1, 2, 3, 4, 5].map((q) => fishColors(q, night).body));
  if (!plan.one) return allFish(question, ({ water }) => water);
  // One of the two fish, which differ in quality, on each display.
  for (;;) {
    const [seen] = [await tankIs(({ water }) => water), await tankIs(({ water }) => water, OTHER)];
    const each = [await ask(pageOf('index.html'), question), await ask(pageOf(OTHER), question)];
    report.perDisplay = each.map(({ length }) => length);
    const isSave = String(each.flat().toSorted()) === String(plan.qualities.toSorted());
    report.fish = isSave ? plan.qualities.length : `qualities ${each.flat()}`;
    if (report.fish === plan.qualities.length && report.perDisplay.every((count) => count === plan.qualities.length / 2)) return seen;
    await wait(50);
  }
}
async function save(win, file) {
  const url = await ask(win, "document.getElementById('tank').toDataURL('image/png')");
  fs.writeFileSync(file, Buffer.from(url.slice(url.indexOf(',') + 1), 'base64'));
}

// What Status says of the look now. Every change is noted.
async function note() {
  const said = await ask(pageOf('status.html'), `(() => {
    const note = document.getElementById('look-note');
    return { words: note.hidden ? '' : note.textContent, moonbell: document.getElementById('look-moonbell').checked };
  })()`);
  if (said.moonbell && said.words !== report.notes.at(-1)) report.notes.push(said.words);
}
async function saveRead() {
  for (;;) {
    const panel = pageOf('status.html');
    if (panel && !panel.webContents.isLoading() && await ask(panel, "document.getElementById('export').dataset.state") === 'ok') return;
    await wait(50);
  }
}
async function clickOn(win, id) {
  const [x, y] = await ask(win, `(() => { const e = document.getElementById('${id}'); e.scrollIntoView(); const r = e.getBoundingClientRect();
    return [Math.round(r.x + r.width / 2), Math.round(r.y + r.height / 2)]; })()`);
  for (const type of ['mouseDown', 'mouseUp']) win.webContents.sendInputEvent({ type, x, y, button: 'left', clickCount: 1 });
}

// The viewer: the reef comes, is lost, comes back when it is picked again, goes when the window is closed to the tray, and
// comes back with it.
async function viewer() {
  const noting = setInterval(() => note().catch(() => {}), 50);
  await saveRead();
  const reef = await reefWithFish();
  if (plan.stage === 'slow') {
    const { size, rows, kept } = await flatWithFish(false);
    await wait(300);
    finish(0, { size, rows, held: [reef.kept > 0, kept > 0] });
  }
  await wait(300);
  await save(pageOf('index.html'), plan.picture);
  if (plan.statusPicture) fs.writeFileSync(plan.statusPicture, (await pageOf('status.html').webContents.capturePage()).toPNG());
  await ask(pageOf('index.html'), LOSE);
  const lost = await flatWithFish(false);
  await wait(300);
  await clickOn(pageOf('status.html'), 'look-moonbell');
  const again = await reefWithFish();
  await wait(300);
  pageOf('index.html').close();
  const closed = await tankIs((seen) => seen.lost);
  await wait(300);
  menu.find(({ label }) => label === 'Show tank').click();
  const back = await reefWithFish();
  await wait(300);
  clearInterval(noting);
  finish(0, { size: reef.size, rows: lost.rows, held: [reef, lost, again, closed, back].map(({ kept }) => kept > 0) });
}

// The screensaver: input comes while the reef is loading, drawn or failed, and has to end the app at once. askedMs is how long
// the app took to ask for its end. check-art.mjs measures how long it took until this process was gone.
async function screensaver() {
  const { exit } = app;
  let sentAt = null;
  app.exit = (code) => {
    const times = sentAt === null ? { problem: 'it ended by itself' } : { sentAt, askedMs: now() - sentAt };
    process.stdout.write(`${JSON.stringify({ ...report, ...times })}\n`);
    exit.call(app, code);
  };
  let seen = plan.stage === 'loading' ? await tankIs(({ opened }) => opened) : await (plan.one ? oneTankWithFish : reefWithFish)();
  if (plan.stage === 'failed') {
    await ask(pageOf('index.html'), LOSE);
    seen = await flatWithFish(true);
  }
  if (plan.other) {
    await tankIs((it) => (plan.other === 'reef' ? it.reef && (plan.one || it.lost) : it.water && (plan.one ? it.lost : it.refused)), OTHER);
    await wait(300);
    // Both as they are now, for either may have given up since it was seen.
    seen = await ask(pageOf('index.html'), LOOK);
    const { size, reef, water, rows, refused, opened, lost } = await ask(pageOf(OTHER), LOOK);
    report.beside = { size, reef, water, rows, refused, open: opened && !lost };
  }
  Object.assign(report, { size: seen.size, reef: seen.reef, water: seen.water, rows: seen.rows, lost: seen.lost });
  if (plan.picture) {
    await wait(300);
    await save(pageOf('index.html'), plan.picture);
  }
  if (plan.otherPicture) await save(pageOf(OTHER), plan.otherPicture);
  const win = pageOf(plan.other ? OTHER : 'index.html');
  const { webContents } = win;
  const { x: left, y: top } = win.getBounds();
  sentAt = now();
  if (plan.input === 'key') webContents.sendInputEvent({ type: 'keyDown', keyCode: 'A' });
  else if (plan.input === 'click') webContents.sendInputEvent({ type: 'mouseDown', x: 9, y: 9, button: 'left', clickCount: 1 });
  else for (const x of [100, 140]) {
    mouse = { x: left + x, y: top + 60 };
    webContents.sendInputEvent({ type: 'mouseMove', x, y: 60 });
  }
  await wait(5000);
  finish(3, { problem: 'it did not end' });
}

const saver = plan.mode === 'screensaver';
launch(electron, { env: { LOCALAPPDATA: plan.data }, platform: 'linux', execPath: saver ? '/AzerothAquarium.scr' : '/AzerothAquarium.exe',
  argv: ['electron', 'app', saver ? '/s' : '--status'], programs: { run: async () => ({ stdout: '' }), start: async () => {} } });
app.whenReady().then(saver ? screensaver : viewer).catch((error) => finish(1, { problem: error.stack }));
