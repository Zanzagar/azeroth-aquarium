'use strict';
// The app's own part in the headless smoke (src/main/smoke.js): it watches the two pages until they show the save it was
// given, then prints what they show as one line of JSON. scripts/smoke.mjs judges the lines. Evidence: WSL-verified on
// stand-in pages here; make companion-smoke runs it for real.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32 } = require('node:path');
const vm = require('node:vm');
const { launch } = require('../../src/main/launch.js');
const { smokeFile } = require('../../src/main/smoke.js');
const { createElectron } = require('../helpers/fake-electron.js');
const { createMemoryFs, unknownCalls } = require('../helpers/memory-fs.js');
const { createTime } = require('../helpers/fake-time.js');
const { clientFile } = require('../helpers/frame.js');
const { G2 } = require('../helpers/golden.js');

test.before(() => import('../../src/renderer/palette.js'));
test.afterEach(() => assert.deepEqual(unknownCalls(), [], 'test/helpers/memory-fs.js does not have these calls'));

const APP = 'C:\\repo\\companion\\out\\smoke\\app.asar';
const DATA = 'C:\\repo\\companion\\out\\smoke\\data';
const SAVE = 'C:\\repo\\companion\\test\\fixtures\\sv-g2.lua';
const ELECTRON = 'C:\\repo\\companion\\out\\electron\\electron.exe';
// The body colours of G2's two fish by day, as a real Electron drew them: Common and Good, each 35 % water.
const COMMON = [0xAB, 0xBB, 0xC7];
const GOOD = [0x19, 0xBB, 0x22];

// A canvas of 100 pixels: so many of each colour, the rest water.
function canvasOf(...runs) {
  const data = new Uint8ClampedArray(400);
  let at = 0;
  for (const [colour, count] of runs) for (let k = 0; k < count; k += 1, at += 4) data.set([...colour, 255], at);
  return { width: 10, height: 10, getContext: () => ({ getImageData: () => ({ data }) }) };
}

// remade gives what differs on the tank page once its window has been made again.
function setUp({ args = [`--smoke=${SAVE}`], isPackaged = false, canvas = canvasOf([COMMON, 30], [GOOD, 30]), residents = '2', remade = {}, panelState = null, refuses = true } = {}) {
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock);
  memory.put(SAVE, clientFile(G2.line));
  const lines = [];
  const warnings = [];
  const started = []; // programs
  const program = async (file) => { started.push(file); return { stdout: '' }; };
  let e;
  // Each page answers as the real one would, from what main told it last.
  const runInPage = (win, code) => {
    const told = (channel) => e.sentTo(win, channel).at(-1);
    const isPanel = win.webContents.mainFrame.url.endsWith('status.html');
    const tank = { canvas, residents, ...(win === e.windows[0] ? {} : remade) };
    const region = win.webContents.mainFrame.url.endsWith('?drag=1') ? 'drag' : 'none'; // as tank.js and tank.css make it
    const status = told('aaq:status');
    const aaq = { onSnapshot: () => {}, onStatus: () => {},
      setOption: (name, value) => (refuses ? e.ask(win, 'setOption', name, value) : Promise.resolve(true)),
      chooseSave: (file) => e.ask(win, 'chooseSave', file) };
    const elements = isPanel ? { export: { dataset: status ? { state: panelState ?? String(status.state) } : {} } }
      : { tank: Object.assign(tank.canvas, { dataset: told('aaq:snapshot') ? { residents: tank.residents } : {} }) };
    const document = { getElementById: (id) => elements[id], body: { innerText: status ? `As of 14:05 (save ${status.copy?.seq})\n\nNot affiliated` : '' } };
    const getComputedStyle = (element) => ({ getPropertyValue: (name) => (element === elements.tank && name === '-webkit-app-region' ? region : '') });
    return vm.runInNewContext(code, { window: { aaq }, document, getComputedStyle });
  };
  e = createElectron({ appPath: APP, exists: memory.hasFolder, loads: true, isPackaged, runInPage });
  const start = async () => {
    launch(e.electron, { env: { LOCALAPPDATA: 'C:\\Users\\Keeper\\AppData\\Local' }, platform: 'linux', execPath: ELECTRON, fs: memory.fs, path: win32,
      argv: [ELECTRON, '--ozone-platform=headless', APP, ...args], clock: time.clock, timers: time.timers, programs: { run: program, start: program },
      warn: (text) => warnings.push(text), out: { write: (text, done) => { lines.push(text); done(); } } });
    e.ready();
    await time.advance(0);
  };
  return { ...e, time, memory, lines, warnings, started, start };
}

test('the save to smoke is the --smoke= argument, wherever it stands', () => {
  assert.equal(smokeFile(['electron', '--no-sandbox', 'app.asar', '--smoke=/a/b c.lua']), '/a/b c.lua');
  for (const argv of [[], ['electron', 'app.asar'], ['--smoke'], ['--smoke='], ['x--smoke=/a']]) assert.equal(smokeFile(argv), null, argv.join(' '));
});

test('it waits until both pages show the save, then prints one line of JSON and ends with code 0', async () => {
  const t = setUp();
  await t.start();
  await t.time.advance(1400);
  assert.equal(t.app.exitCode, null);
  assert.deepEqual(t.lines, []);
  t.request('app://aquarium/index.html');
  t.request('app://aquarium/index.html');
  t.request('https://example.com/');
  await t.time.advance(2000);
  assert.equal(t.app.exitCode, 0);
  const json = t.lines.filter((line) => line.startsWith('{'));
  assert.equal(json.length, 1);
  assert.deepEqual(JSON.parse(json[0]), { status: 'ok', residents: 2, drawn: 2, requests: ['app://aquarium/index.html', 'https://example.com/'] });
  assert.equal(t.lines.at(-1), json[0], 'the last thing it says');
  assert.ok(t.lines.every((line) => line.endsWith('\n')));
});

test('before that it says, in words, what the panel shows and how main answered the page', async () => {
  const t = setUp();
  await t.start();
  await t.time.advance(3000);
  assert.deepEqual(t.lines.slice(0, -1), ['calls: onSnapshot onStatus setOption chooseSave\n', 'answers: true false false\n',
    'panel: As of 14:05 (save 7) | Not affiliated\n', 'water: none, then drag\n']);
  assert.equal(JSON.parse(t.memory.text(`${DATA}\\settings.json`)).borderless, true, 'a real change, made through the bridge');
  assert.deepEqual(t.warnings, ['setOption refused: no such option: frame', 'chooseSave refused: not one of the saves found'], 'and two that main refused');
});

test('both pages must show the save: a panel that never says ok fails the smoke', async () => {
  const t = setUp({ panelState: 'torn' });
  await t.start();
  await t.time.advance(26000);
  assert.equal(JSON.parse(t.lines.at(-1)).status, 'torn');
  assert.equal(t.app.exitCode, 1);
});

test('that change makes the tank\'s window again, and the JSON is about the new one, on which the tank must show too', async () => {
  const t = setUp();
  await t.start();
  await t.time.advance(3000);
  assert.deepEqual(t.windows.map((w) => [w.webContents.mainFrame.url, w.isDestroyed()]), [['app://aquarium/index.html', true],
    ['app://aquarium/status.html', false], ['app://aquarium/index.html?drag=1', false]]);
  assert.deepEqual(t.windows[2].bounds, { x: 0, y: 0, width: 900, height: 600 });
  assert.equal(t.app.exitCode, 0);
  for (const [remade, shows] of [[{ residents: '0' }, { residents: 0, drawn: 2 }], [{ canvas: canvasOf([COMMON, 30]) }, { residents: 2, drawn: 1 }]]) {
    const bad = setUp({ remade });
    await bad.start();
    await bad.time.advance(27000);
    const { residents, drawn } = JSON.parse(bad.lines.at(-1));
    assert.deepEqual({ residents, drawn }, shows);
    assert.equal(bad.app.exitCode, 1);
  }
});

test('a smoke that cannot start says why on stderr and ends: with no display there is no message box to show', async () => {
  const t = setUp();
  t.electron.session.defaultSession.setSpellCheckerLanguages = () => { throw new Error('no session'); };
  await t.start();
  assert.deepEqual(t.errors, []);
  assert.ok(t.warnings.some((w) => /could not start: no session/.test(w)), t.warnings.join('; '));
  assert.equal(t.app.exitCode, 1);
});

test('a fish counts as drawn only when enough of its own colour is on the canvas', async () => {
  for (const [canvas, drawn] of [[canvasOf([COMMON, 30], [GOOD, 19]), 1], [canvasOf([COMMON, 20], [GOOD, 20]), 2], [canvasOf(), 0], [canvasOf([GOOD, 100]), 1]]) {
    const t = setUp({ canvas });
    await t.start();
    await t.time.advance(26000);
    assert.equal(JSON.parse(t.lines.at(-1)).drawn, drawn);
    assert.equal(t.app.exitCode, drawn === 2 ? 0 : 1);
  }
});

test('a page that never shows the tank ends the smoke within 30 s, with what was seen and code 1', async () => {
  const t = setUp({ residents: '0' });
  await t.start();
  await t.time.advance(24000);
  assert.equal(t.app.exitCode, null);
  await t.time.advance(3000);
  assert.equal(t.app.exitCode, 1);
  assert.deepEqual(JSON.parse(t.lines.at(-1)), { status: 'ok', residents: 0, drawn: 2, requests: [] });
});

test('the app\'s own files go beside the app.asar, the window is big enough to draw in, and there is no tray', async () => {
  const t = setUp();
  await t.start();
  assert.deepEqual(t.log.filter(([what]) => what === 'setPath'), [['setPath', 'userData', `${DATA}\\viewer`]]);
  assert.deepEqual(t.trays, []);
  assert.equal(t.windows.length, 2);
  assert.deepEqual(t.windows[0].bounds, { x: 0, y: 0, width: 900, height: 600 });
  assert.equal(t.windows[0].options.icon, `${APP}\\assets\\icon.png`, 'Windows alone takes the .ico');
  await t.time.advance(3000);
  assert.ok(t.memory.text(`${DATA}\\last-good.json`).includes('"seq":7'));
  for (const [, p] of t.memory.changes) assert.ok(p === DATA || p.startsWith(`${DATA}\\`), p);
  assert.deepEqual(t.started, [], 'no program is started, tasklist included');
});

test('the shipped .exe ignores --smoke', async () => {
  const t = setUp({ isPackaged: true });
  await t.start();
  assert.deepEqual(t.log.filter(([what]) => what === 'setPath'), [['setPath', 'userData', 'C:\\Users\\Keeper\\AppData\\Local\\AzerothAquarium\\viewer']]);
  assert.equal(t.trays.length, 1);
  await t.time.advance(40000);
  assert.deepEqual(t.lines, []);
  assert.equal(t.app.exitCode, null);
});
