'use strict';
// The whole app on a real Electron with the Moonbell look on, for tests only: scripts/check-art.mjs copies this file into a
// built app, as the entry in place of the app's own. It starts the app's launch.js as Windows would start the viewer or the
// screensaver, with stand-ins only for what a computer without a desktop lacks: the display, the tray, the idle clock, and
// a graphics card, whose work the processor does. It watches, takes the pictures, does what a player would do, and prints one
// line of JSON.
//
// Usage: electron <built app> <plan as JSON>
//   mode: viewer or screensaver; width, height: the display's size; qualities: those of the fish in the save; data,
//   picture, statusPicture: a folder and two files;
//   stage: loading, reef or failed, how far the screensaver's tank is when the input comes; input: key, click or move.
const { app, BrowserWindow, dialog, ipcMain, protocol, session, shell } = require('electron');
const fs = require('node:fs');
const { launch } = require('./src/main/launch.js');

const plan = JSON.parse(process.argv.at(-1));
const report = { ...plan, notes: [] };
const LONGEST_MS = 100000;

const wait = (ms) => new Promise((resolve) => { setTimeout(resolve, ms); });
function finish(code, more = {}) {
  process.stdout.write(`${JSON.stringify({ ...report, ...more })}\n`);
  process.exit(code);
}
setTimeout(() => finish(2, { problem: 'it took too long' }), LONGEST_MS);

const bounds = { x: 0, y: 0, width: plan.width, height: plan.height };
const display = { id: 1, label: '', scaleFactor: 1, bounds, workArea: bounds, size: { width: plan.width, height: plan.height } };
let menu = [];
const electron = { app, BrowserWindow, dialog, ipcMain, protocol, session, shell,
  screen: { on() {}, getAllDisplays: () => [display], getPrimaryDisplay: () => display, getDisplayMatching: () => display },
  powerMonitor: { getSystemIdleTime: () => 3600, isOnBatteryPower: () => false },
  Menu: { setApplicationMenu() {}, buildFromTemplate: (items) => items },
  Tray: class { setToolTip() {} setContextMenu(items) { menu = items; } on() {} } };

// Run in the page before it opens the look: WebGL by the processor passes for a graphics card, and the page's canvases are
// kept where questions can find them.
const PREPARE = `(() => {
  const { getContext } = HTMLCanvasElement.prototype;
  const kept = window.kept = { canvases: new Set(), gl: null };
  HTMLCanvasElement.prototype.getContext = function (kind, attributes) {
    if (this.id !== 'tank') kept.canvases.add(this);
    if (kind !== 'webgl2') return getContext.call(this, kind, attributes);
    const gl = getContext.call(this, kind, { ...attributes, failIfMajorPerformanceCaveat: false });
    const { getParameter } = gl;
    gl.getParameter = (name) => (name === 0x9246 ? 'A graphics card' : getParameter.call(gl, name));
    return (kept.gl = gl);
  };
})()`;
// What is on the tank's canvas. The 2D water is one colour from side to side, where no fish or bubble is; the reef is not.
const LOOK = `(() => {
  const tank = document.getElementById('tank');
  const { data } = tank.getContext('2d').getImageData(0, Math.floor(tank.height * 0.7), tank.width, 1);
  const colours = new Set();
  for (let i = 0; i < data.length; i += 4) colours.add(data[i] << 16 | data[i + 1] << 8 | data[i + 2]);
  return { size: [tank.width, tank.height], reef: colours.size > tank.width / 8,
    opened: window.kept.gl !== null, lost: Boolean(window.kept.gl?.isContextLost()),
    kept: [...window.kept.canvases].reduce((sum, c) => sum + c.width * c.height, 0) };
})()`;
// How many of these colours, the bodies of the save's fish, are on the canvas.
const fishQuestion = (bodies) => `(() => {
  const tank = document.getElementById('tank');
  const { data } = tank.getContext('2d').getImageData(0, 0, tank.width, tank.height);
  const pixels = new Map(${JSON.stringify(bodies.map((hex) => [parseInt(hex.slice(1), 16), 0]))});
  for (let i = 0; i < data.length; i += 4) {
    const colour = data[i] << 16 | data[i + 1] << 8 | data[i + 2];
    if (pixels.has(colour)) pixels.set(colour, pixels.get(colour) + 1);
  }
  return [...pixels.values()].filter((count) => count >= 20).length;
})()`;
const LOSE = `window.kept.gl.getExtension('WEBGL_lose_context').loseContext()`;

const pageOf = (name) => BrowserWindow.getAllWindows().find((win) => win.webContents.getURL().includes(name));
const ask = (win, question) => win.webContents.executeJavaScript(question);
app.on('web-contents-created', (_event, contents) => {
  contents.on('dom-ready', () => { if (contents.getURL().includes('index.html')) contents.executeJavaScript(PREPARE); });
});

// Looks at the tank until it is as asked.
async function tankIs(good) {
  for (;;) {
    const win = pageOf('index.html');
    const seen = win && !win.webContents.isLoading() ? await ask(win, LOOK) : null;
    if (seen && good(seen)) return seen;
    await wait(50);
  }
}
// Waits until the reef shows with every fish of the save in it. The viewer reads the save once it has been quiet for a while,
// which can be after the reef came.
async function reefWithFish(night) {
  const { fishColors } = await import('./src/renderer/palette.js');
  const bodies = plan.qualities.map((q) => fishColors(q, night).body);
  for (;;) {
    const seen = await tankIs(({ reef }) => reef);
    report.fish = await ask(pageOf('index.html'), fishQuestion(bodies));
    if (report.fish === bodies.length) return seen;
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
  const reef = await reefWithFish(false);
  await wait(300);
  await save(pageOf('index.html'), plan.picture);
  if (plan.statusPicture) fs.writeFileSync(plan.statusPicture, (await pageOf('status.html').webContents.capturePage()).toPNG());
  await ask(pageOf('index.html'), LOSE);
  const lost = await tankIs((seen) => !seen.reef);
  await wait(300);
  await clickOn(pageOf('status.html'), 'look-moonbell');
  const again = await tankIs((seen) => seen.reef);
  await wait(300);
  pageOf('index.html').close();
  const closed = await tankIs((seen) => seen.lost);
  await wait(300);
  menu.find(({ label }) => label === 'Show tank').click();
  const back = await tankIs((seen) => seen.reef && !seen.lost);
  await wait(300);
  clearInterval(noting);
  finish(0, { size: reef.size, held: [reef, lost, again, closed, back].map(({ kept }) => kept > 0) });
}

// The screensaver: input comes while the reef is loading, drawn or failed, and has to end the app at once.
async function screensaver() {
  const { exit } = app;
  let sent = null;
  app.exit = (code) => {
    app.exit = exit;
    finish(code, sent === null ? { problem: 'it ended by itself' } : { endedMs: Date.now() - sent });
  };
  let seen = plan.stage === 'loading' ? await tankIs(({ opened }) => opened) : await reefWithFish(true);
  if (plan.stage === 'failed') {
    await ask(pageOf('index.html'), LOSE);
    seen = await tankIs(({ reef }) => !reef);
  }
  Object.assign(report, { size: seen.size, reef: seen.reef, lost: seen.lost });
  if (plan.picture) {
    await wait(300);
    await save(pageOf('index.html'), plan.picture);
  }
  const { webContents } = pageOf('index.html');
  sent = Date.now();
  if (plan.input === 'key') webContents.sendInputEvent({ type: 'keyDown', keyCode: 'A' });
  else if (plan.input === 'click') webContents.sendInputEvent({ type: 'mouseDown', x: 9, y: 9, button: 'left', clickCount: 1 });
  else for (const x of [100, 140]) webContents.sendInputEvent({ type: 'mouseMove', x, y: 60 });
  await wait(5000);
  finish(3, { problem: 'it did not end' });
}

const saver = plan.mode === 'screensaver';
launch(electron, { env: { LOCALAPPDATA: plan.data }, platform: 'linux', execPath: saver ? '/Azeroth Aquarium.scr' : '/AzerothAquarium.exe',
  argv: ['electron', 'app', saver ? '/s' : '--status'], programs: { run: async () => ({ stdout: '' }), start: async () => {} } });
app.whenReady().then(saver ? screensaver : viewer).catch((error) => finish(1, { problem: error.stack }));
