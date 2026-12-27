'use strict';
// The running screensaver, the .scr with /s (src/main/launch.js and screensaver.js): its windows, what they show and when it
// ends, on a stand-in for Electron with fake time and a Windows file system in memory (asap-plan.md sections 3.1 and 3.5).
// What a display shows is drawn by the page as it is built, on a stand-in browser (helpers/tank-page.js).
// Evidence: WSL-verified logic. What Windows does with it is desktop-verified only by the owner.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32 } = require('node:path');
const { launch } = require('../../src/main/launch.js');
const { createElectron } = require('../helpers/fake-electron.js');
const { createMemoryFs, unknownCalls } = require('../helpers/memory-fs.js');
const { createTime } = require('../helpers/fake-time.js');
const { frame, clientFile } = require('../helpers/frame.js');
const { G1, G2 } = require('../helpers/golden.js');
const { createCanvases } = require('../helpers/look-canvas.js');
const { near } = require('../helpers/look-near.js');
const { buildTankPage, openTankPage } = require('../helpers/tank-page.js');

process.env.TZ = 'UTC'; // for the time that the page shows
// The screensaver imports the palette when it starts. Loaded once here, that takes no real time in the tests.
test.before(() => import('../../src/renderer/palette.js'));
test.afterEach(() => assert.deepEqual(unknownCalls(), [], 'test/helpers/memory-fs.js does not have these calls'));

const HOME = 'C:\\Users\\Keeper\\AppData\\Local\\AzerothAquarium';
const SCR = 'C:\\Apps\\AzerothAquarium\\AzerothAquarium.scr';
const APP = 'C:\\Apps\\AzerothAquarium\\resources\\app.asar';
const saveOf = (account) => `C:\\Program Files (x86)\\World of Warcraft\\_forever_\\WTF\\Account\\${account}\\SavedVariables\\AzerothAquarium.lua`;
const fileOf = (payload) => clientFile(frame(JSON.stringify(payload)));
const payloadOf = (seq, savedAt = 1795000000 + seq) => ({ ...G2.payload, seq, savedAt });
const copyOf = (account, payload) => ({ v: 1, account, payload });
const REEF = { look: 'moonbell' }; // what every page hears of its look where the player picked none

// The PC has been idle for a minute when Windows starts it. Pages load by themselves, a moment after their window opens.
function setUp({ settings, saves = {}, lastGood, args = ['/s'], ...electronOptions } = {}) {
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock);
  for (const [account, payload] of Object.entries(saves)) memory.put(saveOf(account), typeof payload === 'string' ? payload : fileOf(payload));
  if (settings !== undefined) memory.put(`${HOME}\\settings.json`, JSON.stringify(settings));
  if (lastGood !== undefined) memory.put(`${HOME}\\last-good.json`, JSON.stringify(lastGood));
  const e = createElectron({ appPath: APP, exists: memory.hasFolder, loads: true, ...electronOptions });
  let lastInput = time.clock() - 60000;
  const looks = []; // when the idle time was asked for
  Object.defineProperty(e.electron.powerMonitor, 'idleTime', { get: () => { looks.push(time.clock()); return Math.floor((time.clock() - lastInput) / 1000); } });
  const exits = [];
  const { exit } = e.app;
  // As Electron does it: every window is destroyed, and says so.
  e.app.exit = (code) => { exits.push(code); exit(code); for (const win of e.alive()) win.destroy(); };
  const started = [];
  const program = async (file) => { started.push(file); return { stdout: '' }; };
  const warnings = [];
  const start = async () => {
    launch(e.electron, { env: { LOCALAPPDATA: 'C:\\Users\\Keeper\\AppData\\Local' }, platform: 'win32', execPath: SCR, argv: [SCR, ...args], fs: memory.fs,
      path: win32, clock: time.clock, timers: time.timers, programs: { run: program, start: program }, warn: (text) => warnings.push(text) });
    await time.advance(0);
    e.ready();
    await time.advance(0);
  };
  const pageOf = (win) => win.webContents.mainFrame.url.replace('app://aquarium/', '');
  return { ...e, time, memory, exits, started, warnings, looks, start, pageOf,
    inputElsewhere: (at = time.clock()) => { lastInput = at; },
    tank: () => e.windows.find((w) => pageOf(w) === 'index.html?night=1'),
    water: () => e.windows.filter((w) => pageOf(w) === 'index.html?night=1&water=1') };
}

test('a window over the whole of every display: the tank at night on the primary, its scenery on the other, at negative x', async () => {
  const t = setUp();
  await t.start();
  assert.equal(t.windows.length, 2);
  assert.deepEqual(Object.fromEntries(t.windows.map((w) => [t.pageOf(w), w.bounds])), {
    'index.html?night=1': { x: 0, y: 0, width: 1920, height: 1080 },
    'index.html?night=1&water=1': { x: -2560, y: 226, width: 2560, height: 1440 },
  });
  assert.deepEqual(t.exits, []);
});

test('each window is frameless and full screen, above everything else, off the taskbar, shown, and the night water\'s colour while it loads', async () => {
  const t = setUp();
  await t.start();
  assert.equal(t.windows.length, 2);
  for (const win of t.windows) {
    assert.deepEqual([win.options.frame, win.options.roundedCorners, win.options.skipTaskbar, win.fullScreen, win.onTop, win.level, win.visible],
      [false, false, true, true, true, 'screen-saver', true]);
    assert.equal(win.options.backgroundColor, '#020A14');
    assert.equal(win.options.show, false);
  }
  assert.deepEqual(t.windows.map((w) => w.focused), t.windows.map((w) => w === t.tank()), 'the keys go to the tank\'s window');
});

test('its pages are as closed off as the viewer\'s, and can ask main for nothing', async () => {
  const t = setUp();
  await t.start();
  assert.equal(t.windows.length, 2);
  for (const win of t.windows) {
    assert.deepEqual(win.options.webPreferences, { preload: `${APP}\\src\\main\\preload.js`, contextIsolation: true, sandbox: true,
      nodeIntegration: false, webviewTag: false, devTools: false, spellcheck: false });
    assert.deepEqual(win.openHandler({ url: 'https://example.com/' }), { action: 'deny' });
  }
  assert.equal(t.request('https://example.com/'), false);
  assert.equal(t.request('app://aquarium/tank.js'), true);
  assert.deepEqual(t.answers(), []);
});

test('the tank is on the display the player chose; once that one is gone, on the primary', async () => {
  const t = setUp({ settings: { screensaverDisplay: '1' } });
  await t.start();
  assert.equal(t.tank().bounds.x, -2560);
  assert.deepEqual(t.water().map((w) => w.bounds.x), [0]);
  const gone = setUp({ settings: { screensaverDisplay: '77' } });
  await gone.start();
  assert.equal(gone.tank().bounds.x, 0);
  assert.equal(gone.water().length, 1);
});

test('it shows the save as it is, on the tank\'s page alone, and looks at it once', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  await t.start();
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)]);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state: 'ok', battery: false, ...REEF });
  t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(8)));
  await t.time.advance(120000);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)], 'the same fish all night: a second snapshot would start them anew');
  assert.deepEqual(t.sentTo(t.water()[0], 'aaq:snapshot'), []);
  assert.deepEqual(t.sentTo(t.water()[0], 'aaq:status').at(-1), { state: null, battery: false, ...REEF });
  assert.deepEqual(t.exits, []);
});

test('it shows the picked account\'s tank, else the one saved last', async () => {
  const picked = setUp({ settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500), SECOND: payloadOf(3) } });
  await picked.start();
  assert.equal(picked.sentTo(picked.tank(), 'aaq:snapshot')[0].seq, 500);
  const t = setUp({ saves: { FIRST: payloadOf(500) } });
  await t.time.advance(1000);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.start();
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot')[0].seq, 3);
});

test('a WoW folder set in settings.json is the one it reads', async () => {
  const t = setUp({ settings: { wowFolder: 'D:\\WoW\\_forever_' }, saves: { KEEPER: payloadOf(7) } });
  t.memory.put('D:\\WoW\\_forever_\\WTF\\Account\\OTHER\\SavedVariables\\AzerothAquarium.lua', fileOf(payloadOf(9)));
  await t.start();
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot')[0].seq, 9);
});

test('when the save does not read, the last good copy shows, and the page is told why', async () => {
  const torn = fileOf(payloadOf(8)).slice(0, -40);
  const corrupt = clientFile(frame('{"v":1}'));
  const newer = clientFile(frame('{"v":2}', 2));
  for (const [save, state] of [[torn, 'torn'], [corrupt, 'corrupt'], [newer, 'newer'], ['nothing here', 'missing'], [undefined, 'missing']]) {
    const t = setUp({ saves: save === undefined ? {} : { KEEPER: save }, lastGood: copyOf('KEEPER', payloadOf(7)) });
    await t.start();
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)], state);
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state, battery: false, ...REEF });
  }
  const locked = setUp({ saves: { KEEPER: payloadOf(8) }, lastGood: copyOf('KEEPER', payloadOf(7)) });
  locked.memory.fs.promises.readFile = async () => { throw Object.assign(new Error('EBUSY'), { code: 'EBUSY' }); };
  await locked.start();
  assert.deepEqual(locked.sentTo(locked.tank(), 'aaq:snapshot'), [payloadOf(7)]);
  assert.equal(locked.sentTo(locked.tank(), 'aaq:status').at(-1).state, 'unreadable');
});

test('when Windows does not let it look for the newest save, the page is told that the save cannot be opened, not that there is none', async () => {
  for (const call of ['readdir', 'stat']) {
    for (const lastGood of [undefined, copyOf('KEEPER', payloadOf(7))]) {
      const t = setUp({ saves: { KEEPER: payloadOf(8) }, lastGood });
      t.memory.fail(call, 'EACCES');
      await t.start();
      assert.deepEqual([t.sentTo(t.tank(), 'aaq:snapshot'), t.sentTo(t.tank(), 'aaq:status').at(-1).state], [[lastGood ? payloadOf(7) : null], 'unreadable'], call);
    }
  }
});

test('a save older than the last good copy does not replace it; a reset does', async () => {
  for (const [save, shown] of [[payloadOf(6), 7], [payloadOf(7), 7], [payloadOf(8), 8], [payloadOf(1, 1795009999), 1]]) {
    const t = setUp({ saves: { KEEPER: save }, lastGood: copyOf('KEEPER', payloadOf(7)) });
    await t.start();
    assert.equal(t.sentTo(t.tank(), 'aaq:snapshot')[0].seq, shown, `save ${save.seq}`);
  }
});

test('the same account in small letters is the same folder: an older save there does not replace its last good copy', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(6) }, lastGood: copyOf('keeper', payloadOf(7)) });
  await t.start();
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)]);
});

test('another account\'s last good copy shows when the save to show does not read, and the page is told how that one read', async () => {
  const torn = fileOf(payloadOf(8)).slice(0, -40);
  for (const [settings, saves, state] of [[{ account: 'SECOND' }, {}, 'missing'], [{ account: 'SECOND' }, { FIRST: payloadOf(9) }, 'missing'],
    [{}, { SECOND: 'nothing here' }, 'missing'], [{}, { SECOND: torn }, 'torn'], [{}, {}, 'missing']]) {
    const t = setUp({ settings, saves, lastGood: copyOf('FIRST', payloadOf(7)) });
    await t.start();
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)], JSON.stringify([settings, Object.keys(saves)]));
    assert.equal(t.sentTo(t.tank(), 'aaq:status').at(-1).state, state);
  }
});

test('a good save of the account to show wins over another account\'s last good copy, however high the seq of that one', async () => {
  for (const settings of [{ account: 'SECOND' }, {}]) {
    const t = setUp({ settings, saves: { SECOND: payloadOf(3) }, lastGood: copyOf('FIRST', payloadOf(500)) });
    await t.start();
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(3)]);
    assert.equal(t.sentTo(t.tank(), 'aaq:status').at(-1).state, 'ok');
  }
});

test('the same seq and time in two accounts are two saves: the fish of the account to show win over the other\'s last good copy', async () => {
  const other = { ...payloadOf(7), residents: G2.payload.residents.slice(0, 1) };
  for (const settings of [{ account: 'SECOND' }, {}]) {
    const t = setUp({ settings, saves: { SECOND: other }, lastGood: copyOf('FIRST', payloadOf(7)) });
    await t.start();
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [other]);
  }
});

test('with nothing to show at all it still runs: the page says that there are no fish yet', async () => {
  const t = setUp({ lastGood: { v: 1, account: 7 } });
  await t.start();
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [null]);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state: 'missing', battery: false, ...REEF });
  await t.time.advance(3600000);
  assert.deepEqual(t.exits, []);
});

test('settings or a last good copy that cannot be read do not stop it', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  t.memory.fail('readFileSync', 'EACCES');
  await t.start();
  await t.time.advance(499);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)]);
  assert.ok(t.warnings.some((w) => /settings\.json/.test(w)) && t.warnings.some((w) => /last-good\.json/.test(w)), t.warnings.join('; '));
});

test('a last good copy that another program holds for a moment is read a little later, so its later tank stays over a restored older save', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(8) }, lastGood: { v: 1, account: 'KEEPER', payload: payloadOf(9) } });
  t.memory.fail('readFileSync', 'EBUSY', `${HOME}\\last-good.json`);
  await t.start();
  await t.time.advance(250);
  assert.deepEqual([t.alive().length > 0, t.sentTo(t.tank(), 'aaq:snapshot')], [true, []], 'the displays are covered meanwhile');
  t.memory.fail('readFileSync', null);
  await t.time.advance(100);
  assert.deepEqual([t.sentTo(t.tank(), 'aaq:snapshot'), t.warnings], [[payloadOf(9)], []]);
});

test('a page that loads late, or again, is told the same', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) }, loads: false });
  await t.start();
  await t.time.advance(700);
  assert.deepEqual(t.tank().webContents.sent, [], 'nothing is sent to a page that is not there yet');
  for (const win of t.windows) win.webContents.emit('did-finish-load');
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)]);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status'), [{ state: 'ok', battery: false, ...REEF }]);
  assert.deepEqual(t.sentTo(t.water()[0], 'aaq:status'), [{ state: null, battery: false, ...REEF }]);
});

test('on a slow disk the displays are covered at once, and the fish come when the save has been read', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  const { readFile } = t.memory.fs.promises;
  let disk;
  t.memory.fs.promises.readFile = (...args) => new Promise((resolve) => { disk = () => resolve(readFile(...args)); });
  await t.start();
  assert.deepEqual(t.windows.map((w) => w.visible), [true, true]);
  assert.deepEqual([t.sentTo(t.tank(), 'aaq:snapshot'), t.sentTo(t.tank(), 'aaq:status')], [[], [{ state: null, battery: false, ...REEF }]], 'nothing is claimed yet');
  disk();
  await t.time.advance(0);
  assert.deepEqual([t.sentTo(t.tank(), 'aaq:snapshot'), t.sentTo(t.tank(), 'aaq:status').at(-1)], [[payloadOf(7)], { state: 'ok', battery: false, ...REEF }]);
});

test('a key in any of its windows ends it at once, with code 0', async () => {
  for (const which of [0, 1]) {
    const t = setUp();
    await t.start();
    t.input(t.windows[which], 'rawKeyDown', { key: 'a', code: 'KeyA' });
    assert.deepEqual(t.exits, [0]);
    assert.equal(t.time.pending(), 0, 'nothing is left to do');
  }
});

test('a mouse that moves 12 px or less does not end it, in the first seconds or later; one that moves further does', async () => {
  const t = setUp();
  t.moveMouse(400, 300);
  await t.start();
  for (const ms of [10, 1500, 1200, 5000, 60000]) {
    await t.time.advance(ms);
    t.input(t.tank(), 'mouseMove', { x: 400 + (ms % 7), y: 300 });
    t.inputElsewhere(); // the system's idle time starts again for it, as for any input
    await t.time.advance(3000);
    assert.deepEqual(t.exits, [], `${ms} ms later`);
  }
  t.input(t.tank(), 'mouseMove', { x: 417, y: 300 });
  assert.deepEqual(t.exits, [0]);
});

test('a first move that is one long jump ends it, at once or later: the mouse is where it lay when the windows were shown', async () => {
  for (const ms of [1, 1900, 2100, 10000]) {
    const t = setUp();
    t.moveMouse(400, 300);
    await t.start();
    await t.time.advance(ms);
    t.moveMouse(410, 300);
    assert.deepEqual(t.exits, [], `10 px after ${ms} ms`);
    const far = setUp();
    far.moveMouse(400, 300);
    await far.start();
    await far.time.advance(ms);
    far.moveMouse(445, 300);
    assert.deepEqual(far.exits, [0], `45 px after ${ms} ms`);
  }
});

test('a preview\'s first move counts from where a window first sees the mouse while the hand may still be moving, and from where it lay after 2 s of rest', async () => {
  const preview = async () => {
    const t = setUp();
    t.moveMouse(400, 300);
    t.inputElsewhere(); // the click on Windows' Preview button
    await t.start();
    return t;
  };
  for (const ms of [1, 300, 1900]) { // the hand goes on, and the first that a window sees of it is far from where it was
    const t = await preview();
    for (let gone = 100; gone < ms; gone += 100) { await t.time.advance(100); t.inputElsewhere(); }
    await t.time.advance(ms % 100);
    t.moveMouse(700, 300);
    t.inputElsewhere();
    t.moveMouse(712, 300);
    await t.time.advance(10000);
    assert.deepEqual(t.exits, [], `after ${ms} ms`);
    t.moveMouse(713, 300);
    assert.deepEqual(t.exits, [0], `after ${ms} ms`);
  }
  const rested = await preview();
  await rested.time.advance(2500);
  rested.moveMouse(445, 300);
  assert.deepEqual(rested.exits, [0]);
});

test('to ask the desktop where the mouse lies is no input: a key elsewhere right after it still ends the preview', async () => {
  const t = setUp();
  t.inputElsewhere();
  await t.start();
  await t.time.advance(400);
  t.inputElsewhere(); // the hand comes to rest, so the mouse is looked up at 2.4 s or soon after
  await t.time.advance(2150);
  t.inputElsewhere();
  await t.time.advance(600);
  assert.deepEqual(t.exits, [0]);
});

test('a mouse that goes from one display to the next ends it as soon as it is more than 12 px from where it was first', async () => {
  const t = setUp();
  t.moveMouse(10, 700);
  await t.start();
  for (const x of [10, 4, 0, -1, -2]) {
    t.moveMouse(x, 700);
    assert.deepEqual(t.exits, [], `at ${x}`);
  }
  t.moveMouse(-3, 700);
  assert.deepEqual(t.exits, [0]);
});

// Two displays of different scales, as Electron gives them on Windows: side by side in both units, with the same top edge.
const MIXED = [
  { id: 5, label: '', scaleFactor: 2, bounds: { x: 0, y: 0, width: 1920, height: 1080 }, pixelBounds: { x: 0, y: 0, width: 3840, height: 2160 } },
  { id: 1, label: '', scaleFactor: 1, bounds: { x: -2560, y: 0, width: 2560, height: 1440 }, pixelBounds: { x: -2560, y: 0, width: 2560, height: 1440 } },
];

test('a mouse that rests on the line between two displays of different scales does not end it, and a move there does', async () => {
  const t = setUp({ displays: MIXED });
  t.moveMouse(0, 1200);
  await t.start();
  for (const x of [0, -1, 1, -2, 0]) { // 1200 px down is 600 units down on the one, and 1200 on the other
    t.moveMouse(x, 1200);
    assert.deepEqual(t.exits, [], `at ${x}`);
  }
  t.moveMouse(-13, 1200);
  assert.deepEqual(t.exits, [0]);
});

test('on a display that Windows scales the 12 px are only about that many: Electron tells the place in whole units of the display', async () => {
  for (const from of [[400, 300], [401, 300], [400, 301], [401, 301]]) {
    for (let k = 0; k < 16; k++) {
      const [c, s] = [Math.cos(k * Math.PI / 8), Math.sin(k * Math.PI / 8)];
      for (const [far, exits] of [[9, []], [16, [0]]]) { // 12, less or more what two pixels of a unit can hide each way
        const t = setUp({ displays: MIXED });
        t.moveMouse(...from);
        await t.start();
        t.moveMouse(Math.round(from[0] + far * c), Math.round(from[1] + far * s));
        assert.deepEqual(t.exits, exits, `${far} px from ${from}, ${k}`);
      }
    }
  }
});

test('a resting mouse does not end it when its window hears of the display\'s scale only after the first look at the mouse', async () => {
  const t = setUp({ displays: MIXED });
  t.moveMouse(2000, 1200);
  await t.start();
  t.moveMouse(2000, 1200, { told: 1 });
  t.moveMouse(2000, 1200);
  assert.deepEqual(t.exits, []);
  t.moveMouse(2014, 1200);
  assert.deepEqual(t.exits, [0]);
});

test('a small mouse move during startup does not mask a later key outside the screensaver', async () => {
  for (const [move, key] of [[2910, 3440], [2510, 3090], [2040, 2580], [2550, 3050], [2510, null]]) {
    const t = setUp();
    t.moveMouse(400, 300);
    await t.start();
    await t.time.advance(move);
    t.input(t.tank(), 'mouseMove', { x: 400, y: 300 });
    t.inputElsewhere(); // the small move resets the system idle clock
    if (key) {
      await t.time.advance(key - move);
      t.inputElsewhere();
    }
    await t.time.advance(5000);
    assert.deepEqual(t.exits, key ? [0] : [], JSON.stringify({ move, key }));
  }
});

test('a slow first timer does not hide input just after the two-second grace period', async () => {
  for (const delay of [75, 499]) {
    for (const at of [1999, 2001]) {
      const t = setUp();
      // A busy startup delays the first callback. Later timers run on time.
      const { setTimeout } = t.time.timers;
      t.time.timers.setTimeout = (fn, ms) => {
        t.time.timers.setTimeout = setTimeout;
        return setTimeout(fn, ms + delay);
      };
      await t.start();
      await t.time.advance(at);
      t.inputElsewhere();
      await t.time.advance(500);
      assert.deepEqual(t.exits, at < 2000 ? [] : [0], `input at ${at} ms after startup with ${delay} ms delay`);
    }
  }
});

test('a busy power check or recent mouse input cannot mask a later detectable key', async () => {
  for (const { delay, cost, click, move, busyAt = [1500 + delay], key } of [
    { delay: 0, cost: 500, key: 2050 },
    { delay: 0, cost: 800, move: 10430, busyAt: [11500, 12300], key: 10960 },
    { delay: 0, cost: 800, move: 10430, busyAt: [11500, 12300], key: null },
    { delay: 250, cost: 500, move: 10430, busyAt: [11500], key: 10960 },
    { delay: 0, cost: 400, move: 2400, busyAt: [3500], key: 2900 },
    { delay: 250, cost: 500, key: 2200 },
    { delay: 250, cost: 0, click: 1100, key: 2300 },
    { delay: 250, cost: 500, key: 1999 },
  ]) {
    const t = setUp();
    const { clock, timers } = t.time;
    const { setTimeout } = timers;
    const start = clock();
    // The first timer runs late. During a synchronous power check, already
    // armed timers come due but cannot run until the main thread is free.
    let busyUntil = start;
    t.time.clock = () => Math.max(clock(), busyUntil);
    timers.setTimeout = (fn, ms) => setTimeout(() => {
      if (clock() < busyUntil) setTimeout(fn, busyUntil - clock());
      else fn();
    }, ms + t.time.clock() - clock() + (clock() === start ? delay : 0));
    t.electron.powerMonitor.isOnBatteryPower = () => {
      if (busyAt.includes(clock() - start)) busyUntil = clock() + cost;
      return false;
    };
    t.moveMouse(400, 300);
    await t.start();
    if (click || move) {
      await t.time.advance(click || move);
      if (move) t.input(t.tank(), 'mouseMove', { x: 400, y: 300 });
      t.inputElsewhere();
    }
    // Windows sees the input at its actual time even if the app is busy.
    if (key !== null) {
      await t.time.advance(key - (click || move || 0));
      t.inputElsewhere(key + start);
    }
    await t.time.advance(5000);
    assert.deepEqual(t.exits, key === null || key < 2000 ? [] : [0], JSON.stringify({ delay, cost, click, move, busyAt, key }));
  }
});

test('input that none of its windows saw ends it within half a second: it asks for the idle time twice a second, all night', async () => {
  const t = setUp();
  await t.start();
  const { length } = t.looks;
  await t.time.advance(8 * 3600 * 1000);
  assert.equal(t.looks.length - length, 8 * 3600 * 2);
  assert.deepEqual(t.exits, []);
  t.inputElsewhere();
  await t.time.advance(500);
  assert.deepEqual(t.exits, [0]);
  await t.time.advance(60000);
  assert.deepEqual(t.exits, [0], 'once');
});

test('a preview from Windows\' own dialog is not ended by the click that started it', async () => {
  const t = setUp();
  t.inputElsewhere();
  await t.start();
  await t.time.advance(300);
  t.inputElsewhere(); // the hand leaves the mouse while the windows open
  await t.time.advance(60000);
  assert.deepEqual(t.exits, []);
});

test('a window that Windows closes ends all of it: no display is left covered', async () => {
  for (const which of [0, 1]) {
    const t = setUp();
    await t.start();
    t.windows[which].close();
    assert.deepEqual(t.exits, [0]);
    assert.deepEqual(t.alive(), []);
  }
});

test('both pages are told when the PC runs on battery, at the start and within half a second of a change, and told nothing else again', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  t.electron.powerMonitor.onBattery = true;
  await t.start();
  const batteryOf = (win) => t.sentTo(win, 'aaq:status').map(({ battery }) => battery);
  for (const win of t.windows) assert.equal(batteryOf(win).at(-1), true);
  const before = t.windows.map((win) => win.webContents.sent.length);
  await t.time.advance(60000);
  assert.deepEqual(t.windows.map((win) => win.webContents.sent.length), before, 'nothing is sent while nothing changes');
  t.electron.powerMonitor.onBattery = false;
  await t.time.advance(500);
  for (const win of t.windows) assert.equal(batteryOf(win).at(-1), false);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state: 'ok', battery: false, ...REEF });
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').length, 1, 'the fish go on where they were');
});

test('it writes nothing but its own Chromium folder, starts no program, takes no lock and makes no tray icon', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(8) }, lastGood: copyOf('KEEPER', payloadOf(7)) });
  await t.start();
  await t.time.advance(3600000);
  t.input(t.tank(), 'mouseDown', { x: 1, y: 1 });
  assert.deepEqual(t.memory.changes, [['mkdir', `${HOME}\\screensaver`]]);
  assert.deepEqual(t.log.filter(([what]) => what === 'setPath' || what === 'lock'), [['setPath', 'userData', `${HOME}\\screensaver`]]);
  assert.deepEqual([t.started, t.trays, t.opened], [[], [], []]);
});

test('before its windows open: no spelling dictionary to download, the filter on, no name lookups and no application menu', async () => {
  const t = setUp();
  const made = [];
  t.app.on('web-contents-created', () => made.push(t.log.length));
  await t.start();
  const before = t.log.slice(0, made[0]);
  for (const step of [['switch', 'host-resolver-rules', 'MAP * ~NOTFOUND'], ['spellcheck', []], ['filter'], ['protocol', 'app'], ['menu', null]]) {
    assert.ok(before.some((entry) => JSON.stringify(entry) === JSON.stringify(step)), JSON.stringify(step));
  }
});

test('a start that fails leaves no message box on an empty room\'s screen, and ends', async () => {
  const early = setUp({ settings: { wowFolder: 'C:/' } }); // the companion's own folder would lie inside the WoW folder
  await early.start();
  const late = setUp();
  late.electron.session.defaultSession.setSpellCheckerLanguages = () => { throw new Error('no session'); };
  await late.start();
  for (const t of [early, late]) {
    assert.deepEqual([t.exits, t.errors], [[1], []]);
    assert.ok(t.warnings.some((w) => /could not start/.test(w)), t.warnings.join('; '));
  }
});

// --- The tank's look (docs/design/owner-forks.md, "Moonbell HD is the desktop tank's look").

// What settings.json can hold of the look, as the viewer's tests have it (shell.test.js). The first is no file at all.
for (const [what, settings] of [
  ['no settings yet', undefined],
  ['settings without a look', { alwaysOnTop: true }],
  ['a look that this version does not know', { look: 'prism' }],
  ['Moonbell', { look: 'moonbell' }],
]) {
  test(`with ${what}, every display gets the Moonbell reef from its first message on, and only the tank's hears of the save`, async () => {
    const t = setUp({ settings, saves: { KEEPER: payloadOf(7) }, loads: false });
    await t.start();
    for (const win of t.windows) win.webContents.emit('did-finish-load');
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:status'), [{ state: 'ok', battery: false, look: 'moonbell' }]);
    assert.deepEqual(t.water().map((win) => win.webContents.sent), [[['aaq:status', { state: null, battery: false, look: 'moonbell' }]]]);
  });
}

test('the reef is on every display, at night, also after other news, and the tank on the one that the player picked for it', async () => {
  const t = setUp({ settings: { look: 'moonbell', screensaverDisplay: '1' }, saves: { KEEPER: payloadOf(7) } });
  await t.start();
  assert.equal(t.tank().bounds.x, -2560);
  const told = t.sentTo(t.tank(), 'aaq:status');
  assert.ok(told.length > 0 && told.every((status) => status.look === 'moonbell'), JSON.stringify(told));
  assert.deepEqual(told.at(-1), { state: 'ok', battery: false, look: 'moonbell' });
  t.electron.powerMonitor.onBattery = true;
  await t.time.advance(500);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state: 'ok', battery: true, look: 'moonbell' });
  assert.deepEqual(t.sentTo(t.water()[0], 'aaq:status').at(-1), { state: null, battery: true, look: 'moonbell' });
  assert.ok(t.sentTo(t.water()[0], 'aaq:status').every((status) => status.look === 'moonbell'));
});

test('every page that draws a look hears when the PC goes to sleep and when it wakes, each once', async () => {
  const t = setUp({ settings: { look: 'moonbell' }, saves: { KEEPER: payloadOf(7) } });
  await t.start();
  const own = [[t.tank(), { state: 'ok', battery: false, look: 'moonbell' }], [t.water()[0], { state: null, battery: false, look: 'moonbell' }]];
  const before = own.map(([win]) => t.sentTo(win, 'aaq:status').length);
  t.electron.powerMonitor.emit('suspend');
  t.electron.powerMonitor.emit('resume');
  own.forEach(([win, awake], i) => assert.deepEqual(t.sentTo(win, 'aaq:status').slice(before[i]), [{ ...awake, asleep: true }, awake]));
});

test('with 2D picked its pages hear nothing of looks, nor of a sleep', async () => {
  const t = setUp({ settings: { look: '2d' }, saves: { KEEPER: payloadOf(7) } });
  await t.start();
  const count = () => t.windows.map((win) => t.sentTo(win, 'aaq:status').length);
  const before = count();
  assert.ok(before.every((n) => n > 0));
  t.electron.powerMonitor.emit('suspend');
  t.electron.powerMonitor.emit('resume');
  assert.deepEqual(count(), before);
  for (const win of t.windows) for (const status of t.sentTo(win, 'aaq:status')) assert.deepEqual(Object.keys(status), ['state', 'battery']);
});

test('with a look on, a key, a click and a real mouse move end it at once, whatever its page is doing, and /p still draws nothing', async () => {
  // Main never waits for the page and never hears from it, so what the reef does cannot matter. That it does not in a real
  // Electron, with the reef loading, drawn and failed, is what scripts/check-art.mjs looks at.
  const inputs = [['rawKeyDown', { key: 'a', code: 'KeyA' }], ['mouseDown', { x: 5, y: 5 }], ['mouseWheel', {}], ['touchStart', {}]];
  for (const loads of [false, true]) {
    for (const [type, rest] of inputs) {
      const t = setUp({ settings: { look: 'moonbell' }, loads });
      await t.start();
      t.input(t.tank(), type, rest);
      assert.deepEqual(t.exits, [0], `${type}, ${loads ? 'loaded' : 'not loaded yet'}`);
      assert.equal(t.time.pending(), 0);
    }
    const t = setUp({ settings: { look: 'moonbell' }, loads });
    t.moveMouse(100, 100); // where it rests as the screensaver starts
    await t.start();
    t.input(t.tank(), 'mouseMove', { x: 100, y: 100 });
    t.input(t.tank(), 'mouseMove', { x: 108, y: 100 });
    assert.deepEqual(t.exits, [], 'a table that shakes');
    t.input(t.tank(), 'mouseMove', { x: 113, y: 100 });
    assert.deepEqual(t.exits, [0]);
    const elsewhere = setUp({ settings: { look: 'moonbell' }, loads });
    await elsewhere.start();
    await elsewhere.time.advance(5000);
    elsewhere.inputElsewhere();
    await elsewhere.time.advance(500);
    assert.deepEqual(elsewhere.exits, [0], 'also input that no window of ours saw');
  }
  const preview = setUp({ settings: { look: 'moonbell' }, args: ['/p', '1234'] });
  await preview.start();
  assert.deepEqual([preview.app.exitCode, preview.windows.length], [0, 0]);
});

test('its pages can still ask main for nothing with a look on', async () => {
  const t = setUp({ settings: { look: 'moonbell' } });
  await t.start();
  assert.deepEqual(t.answers(), []);
});

// --- The other displays (docs/design/owner-forks.md, "One tank across both monitors, as an option"): until the player picks
// that option, the tank is on one display and the others show the reef without fish.

// Two displays that are not level, and a third above them.
const DISPLAYS = [[5, 0, 0, 1920, 1080], [1, -2560, 226, 2560, 1440], [9, 200, -900, 1600, 900]].map(([id, x, y, width, height]) => ({ id, label: '',
  scaleFactor: 1, bounds: { x, y, width, height }, size: { width, height }, workArea: { x, y, width, height } }));

test('with two and with three displays, only the tank\'s page ever hears of the save, whatever it holds; every page gets the look, or none with 2D', async () => {
  const torn = fileOf(payloadOf(8)).slice(0, -40);
  for (const count of [2, 3]) {
    for (const [settings, look] of [[{}, { look: 'moonbell' }], [{ look: '2d' }, {}]]) {
      for (const [what, options, payload, state] of [
        ['fish', { saves: { KEEPER: payloadOf(7) } }, payloadOf(7), 'ok'],
        ['no fish', { saves: { KEEPER: G1.payload } }, G1.payload, 'ok'],
        ['a damaged save', { saves: { KEEPER: torn } }, null, 'torn'],
        ['a damaged save and a last good copy', { saves: { KEEPER: torn }, lastGood: copyOf('KEEPER', payloadOf(7)) }, payloadOf(7), 'torn'],
        ['no save', {}, null, 'missing'],
      ]) {
        const t = setUp({ settings: { ...settings, screensaverDisplay: '1' }, displays: DISPLAYS.slice(0, count), loads: false, ...options });
        await t.start();
        for (const win of t.windows) win.webContents.emit('did-finish-load');
        const where = `${count} displays, ${what}, ${JSON.stringify(look)}`;
        assert.deepEqual(t.windows.map((win) => win.bounds), DISPLAYS.slice(0, count).map(({ bounds }) => bounds), where);
        assert.deepEqual(t.windows.map((win) => t.pageOf(win)), ['index.html?night=1&water=1', 'index.html?night=1', 'index.html?night=1&water=1'].slice(0, count), where);
        assert.deepEqual(t.tank().webContents.sent, [['aaq:snapshot', payload], ['aaq:status', { state, battery: false, ...look }]], where);
        for (const win of t.water()) assert.deepEqual(win.webContents.sent, [['aaq:status', { state: null, battery: false, ...look }]], where);
      }
    }
  }
});

test('with three displays, all pages hear of the battery, and those with a look of a sleep', async () => {
  for (const [settings, look] of [[{}, { look: 'moonbell' }], [{ look: '2d' }, {}]]) {
    const t = setUp({ settings, displays: DISPLAYS, saves: { KEEPER: payloadOf(7) } });
    await t.start();
    const news = async (happen) => {
      const before = t.windows.map((win) => win.webContents.sent.length);
      await happen();
      return t.windows.map((win, i) => win.webContents.sent.slice(before[i]).map(([, status]) => status));
    };
    const each = (more) => ['ok', null, null].map((state) => [{ state, battery: true, ...look, ...more }]);
    assert.deepEqual(await news(async () => {
      t.electron.powerMonitor.onBattery = true;
      await t.time.advance(500);
    }), each({}));
    assert.deepEqual(await news(() => t.electron.powerMonitor.emit('suspend')), look.look ? each({ asleep: true }) : [[], [], []]);
    assert.deepEqual(await news(() => t.electron.powerMonitor.emit('resume')), look.look ? each({}) : [[], [], []]);
  }
});

test('any input on any of three displays ends all of them at once, with either look, also before a page has loaded', async () => {
  const inputs = [['rawKeyDown', { key: 'a', code: 'KeyA' }], ['mouseDown', { x: 5, y: 5 }], ['mouseWheel', {}], ['touchStart', {}]];
  for (const look of ['moonbell', '2d']) {
    for (const loads of [false, true]) {
      for (const which of [0, 1, 2]) {
        for (const [type, rest] of [...inputs, ['mouseMove', { x: 113, y: 100 }]]) {
          const t = setUp({ settings: { look }, displays: DISPLAYS, loads });
          await t.start();
          assert.deepEqual(t.exits, []);
          t.input(t.windows[which], type, rest);
          assert.deepEqual([t.exits, t.alive(), t.time.pending()], [[0], [], 0], `${type} on display ${which} with ${look}`);
        }
      }
    }
  }
});

// The page in one of the windows, after all that main has told it: draw(seconds, fps) draws on and says what was drawn last:
// the reef or 2D, the text over it, and how many things in it are alive, drawn anew in every frame: the jellyfish and the
// layer of the fish. hear() passes on what main has said since. One page can run at a time, and none of them reaches another
// or main, so a test opens them in turn. gl is what that display's graphics are like (look-canvas.js).
async function pageIn(t, out, s, win, { gl, answer = () => { throw new Error('asked in the screensaver'); }, answerScene = answer } = {}) {
  const { width, height } = win.bounds;
  const page = await openTankPage(t, out, { search: s.pageOf(win).replace('index.html', ''), width, height, gl, answer, answerScene });
  let heard = 0;
  function hear() {
    const { sent } = win.webContents;
    const tell = { 'aaq:snapshot': page.snapshot, 'aaq:status': page.status, 'aaq:scene': page.scene };
    for (; heard < sent.length; heard++) tell[sent[heard][0]](sent[heard][1]);
  }
  hear();
  if (win === s.tank()) await page.ready();
  return { page, hear, draw(seconds, fps) {
    const { reef, water, marks, texts } = page.run(seconds, fps);
    return { shows: reef ? 'reef' : water ? '2D' : 'nothing', texts: texts.map(([text]) => text), alive: marks.filter((m) => m.shown).length, marks };
  } };
}
const EMPTY = ['No fish in your tank yet', 'Catch fish in World of Warcraft: Forever, then /reload or log out.'];

test('the other displays draw the reef without fish, jellyfish or a word, whatever the save holds; with 2D picked, its plain night water', async (t) => {
  const { drawTank } = await import('../../src/renderer/draw.js');
  const out = await buildTankPage(t);
  for (const look of ['moonbell', '2d']) {
    for (const [what, options, texts, alive, counts] of [
      ['two fish', { saves: { KEEPER: G2.payload } }, ['As of 11:08'], 4, [2]],
      ['no fish', { saves: { KEEPER: G1.payload } }, [...EMPTY, 'As of 11:06'], 3, [2, 3]],
      ['a damaged save', { saves: { KEEPER: fileOf(G2.payload).slice(0, -40) } }, ['Damaged: no earlier copy to show'], 3, [2]],
    ]) {
      for (const count of counts) {
        await t.test(`${count} displays, ${look}, ${what}`, async (one) => {
          const s = setUp({ settings: { look }, displays: DISPLAYS.slice(0, count), ...options });
          await s.start();
          const shows = look === '2d' ? '2D' : 'reef';
          const { marks, ...tank } = (await pageIn(one, out, s, s.tank())).draw(3);
          assert.deepEqual(tank, { shows, texts, alive: look === '2d' ? 0 : alive });
          assert.equal(s.water().length, count - 1);
          for (const win of s.water()) {
            const { page, draw } = await pageIn(one, out, s, win);
            const { marks: ours, ...other } = draw(3);
            assert.deepEqual(other, { shows, texts: [], alive: 0 });
            assert.deepEqual([page.errors, page.said, page.classes.has('night')], [[], [], true]);
            if (look === 'moonbell') continue;
            const { width, height } = win.bounds;
            const alone = createCanvases().create(width, height);
            drawTank(alone.getContext('2d'), { width, height, night: true, time: 89 / 30, waterOnly: true });
            near(ours, alone.marks, 1e-6, 'the water it always had');
            assert.equal(page.canvases.all.length, 0, 'nothing is opened for a look');
          }
        });
      }
    }
  }
});

test('a display whose reef gives up goes to 2D by itself: without a word where the tank is not, with nobody told, and it still ends on input', async (t) => {
  const out = await buildTankPage(t);
  const ways = {
    'no graphics card for it': [{ caveat: true }, () => {}],
    'a graphics card lost while the reef is drawn': [{}, ({ page, draw }) => { draw(0.3); page.canvases.all[0].getContext('webgl2').lose(); }],
    'a picture taken back': [{}, ({ draw }) => draw(3).marks[0].image.lose()],
    'too slow': [{}, ({ draw }) => { draw(3); draw(60, 8); }],
  };
  for (const [way, [gl, spoil]] of Object.entries(ways)) {
    for (const which of ['tank', 'other']) {
      await t.test(`${way}, on the ${which} display`, async (one) => {
        const s = setUp({ saves: { KEEPER: G2.payload } });
        await s.start();
        const win = which === 'tank' ? s.tank() : s.water()[0];
        const told = s.windows.map(({ webContents: { sent } }) => sent.length);
        const shown = await pageIn(one, out, s, win, { gl });
        spoil(shown);
        const { marks: _, ...now } = shown.draw(1);
        assert.deepEqual(now, { shows: '2D', texts: which === 'tank' ? ['As of 11:08'] : [], alive: 0 });
        assert.deepEqual([shown.page.canvases.pixels(), shown.page.said, shown.page.errors], [0, [], []]);
        await s.time.advance(60000);
        assert.deepEqual([s.windows.map(({ webContents: { sent } }) => sent.length), s.exits], [told, []]);
        s.input(win, 'mouseDown', { x: 5, y: 5 });
        assert.deepEqual([s.exits, s.alive()], [[0], []]);
      });
    }
  }
});

test('on battery, or after nights in which the PC slept, the reef stays on the other displays too', async (t) => {
  const s = setUp({ saves: { KEEPER: G2.payload } });
  await s.start();
  const { hear, draw } = await pageIn(t, await buildTankPage(t), s, s.water()[0]);
  assert.equal(draw(3).shows, 'reef');
  for (let i = 0; i < 6; i++) {
    s.electron.powerMonitor.emit('suspend');
    hear();
    draw(15, 8); // a frame now and then
    s.electron.powerMonitor.emit('resume');
    hear();
    assert.equal(draw(7, 8).shows, 'reef', 'a PC that has just woken is busy');
    draw(1);
  }
  s.electron.powerMonitor.onBattery = true;
  await s.time.advance(500);
  hear();
  assert.equal(draw(60, 10).shows, 'reef', 'ten frames a second are all that it asks for');
});

// --- One tank across all displays, once the player picked it (settings.json: screensaverDisplay is "all").

const ALL = { screensaverDisplay: 'all' };
// From left to right: a display of 2560 x 1440, the primary one, and one that is higher than wide, none of them level.
const ROW = [DISPLAYS[0], DISPLAYS[1], { ...DISPLAYS[2], bounds: { x: 1920, y: -300, width: 1080, height: 1920 }, size: { width: 1080, height: 1920 } }];
const [HEAD, PER_FISH] = [5, 9];
// A scene as a page sends it (src/renderer/look/scene.js), of so many fish.
async function sceneOf(count, time = 1) {
  const { writeScene } = await import('../../src/renderer/look/scene.js');
  return writeScene({ time, waiting: false, waterOnly: false, residents: Array.from({ length: count }, () => ({ item: 6291, q: 1, archetype: 'smallfish' })),
    positions: new Float64Array(4 * count).fill(1), poses: new Float64Array(2 * count) });
}

test('with all displays picked, each is covered as ever and gets its part of one tank; the primary one runs it, takes the keys and alone hears of the save', async () => {
  for (const look of ['moonbell', '2d']) {
    const t = setUp({ settings: { ...ALL, look }, displays: ROW, saves: { KEEPER: payloadOf(7) }, loads: false });
    await t.start();
    for (const win of t.windows) win.webContents.emit('did-finish-load');
    const panes = 'panes=2560x1440,1920x1080,1080x1920';
    assert.deepEqual(t.windows.map((win) => [t.pageOf(win), win.bounds, win.fullScreen, win.level, win.visible, win.focused]), [
      [`index.html?night=1&${panes}&pane=1`, ROW[0].bounds, true, 'screen-saver', true, true],
      [`index.html?night=1&${panes}&pane=0&follow=1`, ROW[1].bounds, true, 'screen-saver', true, false],
      [`index.html?night=1&${panes}&pane=2&follow=1`, ROW[2].bounds, true, 'screen-saver', true, false],
    ]);
    const also = look === '2d' ? {} : REEF;
    assert.deepEqual(t.windows[0].webContents.sent, [['aaq:snapshot', payloadOf(7)], ['aaq:status', { state: 'ok', battery: false, ...also }]]);
    for (const win of t.windows.slice(1)) assert.deepEqual(win.webContents.sent, [['aaq:status', { state: null, battery: false, ...also }]]);
    assert.deepEqual(t.answers(), ['aaq:reportLook', 'aaq:reportScene', 'aaq:tookScene'], 'all that its pages can say');
  }
});

test('the page that runs the tank is told when all others can draw the reef, and when one no longer can, or loads again', async () => {
  const t = setUp({ settings: ALL, displays: ROW, saves: { KEEPER: payloadOf(7) }, loads: false });
  await t.start();
  const [first, ...others] = t.windows;
  const NEWS = { state: 'ok', battery: false, ...REEF };
  const counts = () => t.windows.map((win) => win.webContents.sent.length);
  let before = counts();
  const since = () => { const news = t.windows.map((win, i) => win.webContents.sent.slice(before[i])); before = counts(); return news; };
  const say = (win, word) => t.ask(win, 'reportLook', word);
  for (const win of [others[0], first, others[1]]) win.webContents.emit('did-finish-load');
  since();
  await say(first, 'moonbell');
  await say(others[0], 'loading');
  await say(others[0], 'moonbell');
  await say(others[0], 'moonbell');
  assert.deepEqual(since(), [[], [], []], 'not yet');
  assert.equal(await say(others[1], 'moonbell'), true);
  assert.deepEqual(since(), [[['aaq:status', { ...NEWS, allReady: true }]], [], []]);
  await say(first, 'loading');
  assert.deepEqual(since(), [[], [], []], 'the first page says when it draws the reef itself, and nobody waits for that');
  t.electron.powerMonitor.emit('suspend');
  assert.deepEqual(since()[0], [['aaq:status', { ...NEWS, asleep: true, allReady: true }]], 'and in all other news');
  t.electron.powerMonitor.emit('resume');
  since();

  for (const word of ['loading', '2d', 'hidden']) { // of new fish, say
    await say(others[1], word);
    assert.deepEqual(since(), [[['aaq:status', NEWS]], [], []], word);
    await say(others[1], 'moonbell');
    assert.deepEqual(since(), [[['aaq:status', { ...NEWS, allReady: true }]], [], []]);
  }
  others[0].webContents.emit('did-finish-load');
  assert.deepEqual(since(), [[['aaq:status', NEWS]], [['aaq:status', { ...NEWS, state: null }]], []], 'a page that loads again has to get the reef ready first');
  await say(others[0], 'moonbell');
  since();
  first.webContents.emit('did-finish-load');
  assert.deepEqual(since(), [[['aaq:snapshot', payloadOf(7)], ['aaq:status', { ...NEWS, allReady: true }]], [], []], 'the others still have theirs');
  assert.deepEqual(t.warnings, []);
});

test('a saved "all" that does not fit the displays is the tank on the primary one, and its pages can say nothing', async () => {
  for (const displays of [DISPLAYS, [DISPLAYS[0], DISPLAYS[2]], DISPLAYS.slice(0, 1)]) {
    const t = setUp({ settings: ALL, displays });
    await t.start();
    assert.deepEqual(t.windows.map((win) => t.pageOf(win)), ['index.html?night=1', ...displays.slice(1).map(() => 'index.html?night=1&water=1')]);
    assert.deepEqual(t.answers(), []);
    assert.deepEqual(t.windows.map((win) => t.sentTo(win, 'aaq:status').at(-1)), displays.map((_, i) => ({ state: i === 0 ? 'missing' : null, battery: false, ...REEF })), 'and hear what they ever did');
  }
});

test('what the first page says of the tank goes to every other page as it is, and not back', async () => {
  const t = setUp({ settings: ALL, displays: ROW });
  await t.start();
  const [first, ...others] = t.windows;
  for (const count of [0, 2, 256]) {
    const scene = await sceneOf(count);
    const before = first.webContents.sent.length;
    assert.equal(await t.ask(first, 'reportScene', scene), true);
    for (const win of others) assert.deepEqual(win.webContents.sent.at(-1), ['aaq:scene', scene]);
    assert.equal(first.webContents.sent.length, before);
  }
});

test('a page that hangs gets one scene, not all of a night; once it goes on, or loads again, it gets the newest one and all that follow', async () => {
  for (const [what, goesOn] of [['it goes on', (t, win) => t.ask(win, 'tookScene')], ['it loads again', (t, win) => win.webContents.emit('did-finish-load')]]) {
    const t = setUp({ settings: ALL, displays: ROW });
    await t.start();
    const [first, stuck, other] = t.windows;
    const good = await sceneOf(2);
    const clocks = (win) => t.sentTo(win, 'aaq:scene').map((scene) => scene[HEAD - 2]);
    const run = async (from, to) => { for (let i = from; i <= to; i++) assert.equal(await t.ask(first, 'reportScene', good.with(HEAD - 2, i)), true); };
    const upTo = (n) => Array.from({ length: n }, (_, i) => i + 1);
    await run(1, 5);
    assert.deepEqual([clocks(stuck), clocks(other)], [upTo(5), upTo(5)], 'pages that keep up get each of them');
    stuck.hangs = true;
    await run(6, 1800);
    assert.deepEqual([clocks(stuck), clocks(other)], [upTo(6), upTo(1800)], what);
    stuck.hangs = false;
    await goesOn(t, stuck);
    await run(1801, 1803);
    assert.deepEqual(clocks(stuck).slice(6), what === 'it goes on' ? [1800, 1801, 1802, 1803] : [1801, 1802, 1803], what);
    assert.deepEqual([t.exits, t.warnings], [[], []]);
  }
});

test('a scene from any other page, or one with a number that cannot be, is dropped, and nothing else happens', async () => {
  const t = setUp({ settings: ALL, displays: ROW });
  await t.start();
  const [first, ...others] = t.windows;
  const good = await sceneOf(2);
  const count = () => t.windows.map((win) => win.webContents.sent.length);
  const before = count();
  const { mainFrame } = first.webContents;
  const stranger = { mainFrame };
  for (const [sender, scene] of [...others.map((win) => [win.webContents, good]), [stranger, good], ...[null, 'moonbell', good.slice(0, -1), good.with(HEAD + 3, NaN), good.with(HEAD + 3, 2)].map((bad) => [first.webContents, bad])]) {
    assert.equal(await t.electron.ipcMain.handlers.get('aaq:reportScene')({ sender, senderFrame: sender.mainFrame }, scene), false);
  }
  assert.equal(await t.electron.ipcMain.handlers.get('aaq:reportLook')({ sender: stranger, senderFrame: mainFrame }, 'failed'), false, 'nor is a word taken from a page that is none of these');
  assert.deepEqual([count(), t.exits], [before, []]);
  assert.equal(await t.ask(first, 'reportScene', good), true, 'and the next good one counts');
  assert.deepEqual(count(), before.map((n, i) => n + Number(i > 0)));
});

test('when one page\'s look gives up, all pages go to 2D together, once and for the rest of the night', async () => {
  for (const which of [0, 1, 2]) {
    for (const word of ['failed', 'slow', 'unsupported']) {
      const t = setUp({ settings: ALL, displays: ROW, saves: { KEEPER: payloadOf(7) } });
      await t.start();
      const before = t.windows.map((win) => win.webContents.sent.length);
      const since = () => t.windows.map((win, i) => win.webContents.sent.slice(before[i]).map(([, status]) => status));
      assert.equal(await t.ask(t.windows[which], 'reportLook', word), true);
      const flat = ['ok', null, null].map((state) => [{ state, battery: false, ...REEF, flat: true }]);
      assert.deepEqual(since(), flat, `${word} on ${which}`);
      await t.ask(t.windows[(which + 1) % 3], 'reportLook', 'failed');
      t.electron.powerMonitor.emit('suspend');
      t.electron.powerMonitor.emit('resume');
      assert.deepEqual(since(), flat, 'nothing more to say');
      t.electron.powerMonitor.onBattery = true;
      await t.time.advance(500);
      assert.deepEqual(since().map((list) => list.at(-1)), ['ok', null, null].map((state) => ({ state, battery: true, ...REEF, flat: true })));
      t.windows[1].webContents.emit('did-finish-load'); // a page that comes again
      assert.deepEqual(t.sentTo(t.windows[1], 'aaq:status').at(-1), { state: null, battery: true, ...REEF, flat: true });
      assert.equal(await t.ask(t.windows[0], 'reportScene', await sceneOf(1)), true, 'the tank goes on');
    }
  }
});

test('any input on any display ends all of one tank at once, whether its pages have loaded, are drawing or say something; so does a window that is closed', async () => {
  const inputs = [['rawKeyDown', { key: 'a', code: 'KeyA' }], ['mouseDown', { x: 5, y: 5 }], ['mouseWheel', {}], ['touchStart', {}], ['mouseMove', { x: 113, y: 100 }], ['close']];
  for (const loads of [false, true]) {
    for (const which of [0, 1, 2]) {
      for (const [type, rest] of inputs) {
        const t = setUp({ settings: ALL, displays: ROW, loads });
        await t.start();
        const [first] = t.windows;
        await t.ask(first, 'reportScene', await sceneOf(2));
        assert.deepEqual(t.exits, []);
        if (type === 'close') t.windows[which].close();
        else t.input(t.windows[which], type, rest);
        assert.deepEqual([t.exits, t.alive(), t.time.pending()], [[0], [], 0], `${type} on display ${which}`);
        assert.equal(await t.ask(first, 'reportScene', await sceneOf(2)), false, 'a scene still on its way finds nobody');
      }
    }
  }
});

test('a display that goes away, comes back or moves gets the whole tank arranged anew over those that are there, and the screensaver goes on', async () => {
  const t = setUp({ settings: ALL, displays: ROW.slice(0, 2), saves: { KEEPER: payloadOf(7) } });
  await t.start();
  const { screen } = t.electron;
  const change = async (event, displays, metrics = ['bounds']) => {
    screen.displays = displays;
    screen.emit(event, {}, ROW[1], ...(event === 'display-metrics-changed' ? [metrics] : []));
    await t.time.advance(0);
    return t.alive().map((win) => [t.pageOf(win).replace('index.html?night=1', ''), win.bounds, win.fullScreen, win.level, win.visible, win.focused, t.sentTo(win, 'aaq:snapshot').length]);
  };
  const [HALF, WHOLE] = ['&panes=2560x1440,1920x1080&pane=', ''];
  const covers = (address, { bounds }, isTank) => [address, bounds, true, 'screen-saver', true, isTank, Number(isTank)];
  const [first] = t.windows;
  for (const word of ['moonbell', 'failed']) await t.ask(t.windows[1], 'reportLook', word);
  assert.deepEqual(await change('display-removed', [ROW[0]]), [covers(WHOLE, ROW[0], true)], 'the tank is whole on the one that is left');
  assert.deepEqual(t.sentTo(t.alive()[0], 'aaq:status').at(-1), { state: 'ok', battery: false, ...REEF }, 'and tries the reef');
  assert.equal(await t.ask(first, 'reportScene', await sceneOf(2)), false, 'the old page is gone');
  const both = [covers(`${HALF}1`, ROW[0], true), covers(`${HALF}0&follow=1`, ROW[1], false)];
  assert.deepEqual(await change('display-added', ROW.slice(0, 2)), both, 'and across both again');
  assert.equal(await t.ask(t.alive()[0], 'reportScene', await sceneOf(2)), true);
  assert.equal(t.sentTo(t.alive()[1], 'aaq:scene').length, 1);

  const { length } = t.windows;
  assert.deepEqual(await change('display-metrics-changed', ROW.slice(0, 2).map((d) => ({ ...d, workArea: d.bounds })), ['workArea']), both);
  assert.deepEqual([(await change('display-removed', [])).length, t.windows.length], [2, length], 'where nothing changed for the tank, or Windows has no display for a moment, the windows stay');
  // Where only the other display moved, the page that runs the tank is a new one too, for it has to hear of the new page.
  const before = t.alive();
  const lower = { ...ROW[1], bounds: { ...ROW[1].bounds, y: 400 } };
  assert.deepEqual(await change('display-metrics-changed', [ROW[0], lower]), [covers(`${HALF}1`, ROW[0], true), covers(`${HALF}0&follow=1`, lower, false)]);
  assert.ok(before.every((win) => win.isDestroyed()));
  const above = { ...ROW[1], bounds: { ...ROW[1].bounds, x: 0, y: -1440 } };
  assert.deepEqual(await change('display-metrics-changed', [ROW[0], above]), [covers(WHOLE, ROW[0], true), covers('&water=1', above, false)]);

  assert.deepEqual([t.exits, t.warnings.filter((text) => !text.includes('refused'))], [[], []]);
  t.input(t.alive()[1], 'rawKeyDown', { key: 'a', code: 'KeyA' });
  assert.deepEqual([t.exits, await change('display-added', ROW)], [[0], []], 'nothing comes back after its end');
});

test('once the displays no longer hold one tank, main takes no word and no scene from their pages', async () => {
  const t = setUp({ settings: ALL, displays: ROW.slice(0, 2), saves: { KEEPER: payloadOf(7) } });
  await t.start();
  t.electron.screen.displays = [ROW[0], { ...ROW[1], bounds: { ...ROW[1].bounds, x: 0, y: -1440 } }];
  t.electron.screen.emit('display-metrics-changed', {}, ROW[1], ['bounds']);
  await t.time.advance(0);
  const told = t.alive().map((win) => win.webContents.sent.length);
  for (const win of t.alive()) {
    assert.equal(await t.ask(win, 'reportScene', await sceneOf(2)), false);
    for (const word of ['moonbell', 'failed']) assert.equal(await t.ask(win, 'reportLook', word), false);
  }
  assert.deepEqual([t.alive().map((win) => win.webContents.sent.length), t.exits], [told, []]);
});

// --- Displays that come and go while it runs, whatever the player picked. One that Windows switches off goes away as well.

// Windows says that the displays are these now. No display that is there may be bare at any moment of it, nor may the last window
// close: then the app would end. Windows also does something to the windows by itself, before it says so: those on a display that goes
// are minimised (its setting "Minimize windows when a monitor is disconnected", on by default), and a full screen goes along with its
// display. That it does so to a window without a frame that is always on top is not known, so both ways must do.
async function changeDisplays(t, event, displays, { alone = false, metrics = ['bounds', 'workArea'] } = {}) {
  const { screen } = t.electron;
  const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
  const covered = () => assert.ok(screen.displays.every(({ bounds }) => bounds.width === 0 || t.alive().some((win) => win.visible && !win.isMinimized() && same(win.bounds, bounds))),
    `${event}: a display is bare`);
  const before = t.alive();
  const homes = before.map((win) => screen.displays.find(({ bounds }) => same(bounds, win.bounds)));
  screen.displays = displays;
  if (!alone) {
    before.forEach((win, i) => {
      const now = homes[i] && displays.find(({ id }) => id === homes[i].id);
      if (!now) win.minimized = true;
      else if (now.bounds.width > 0) win.bounds = { ...now.bounds };
    });
  }
  for (const win of before) win.prependListener('closed', covered);
  screen.emit(event, {}, displays[0], ...(event === 'display-metrics-changed' ? [metrics] : []));
  if (displays.length > 0) covered();
  for (const win of before) win.off('closed', covered);
  await t.time.advance(0);
  assert.deepEqual([t.exits, t.app.hasQuit], [[], false], event);
}
const PLACES = [['tank', 'night=1'], ['water', 'night=1&water=1']];
// Each window that is there, by its display and what it shows.
const shownBy = (t) => t.alive().map((win) => [win.bounds.x, PLACES.find(([, address]) => t.pageOf(win) === `index.html?${address}`)?.[0], win.fullScreen, win.level, win.visible]);
const covers = (place, shows) => [place.bounds.x, shows, true, 'screen-saver', true];

test('a display that is plugged in while it runs is covered at once, with what it shows for the player\'s choice, and one window for each display', async () => {
  const [primary, left, right] = ROW;
  for (const [what, settings, before, after, isPicked] of [
    ['nothing picked', {}, [primary], [primary, left]],
    ['another display picked', { screensaverDisplay: '1' }, [primary, left], [primary, left, right]],
    ['the display itself picked', { screensaverDisplay: '9' }, [primary, left], [primary, left, right], true],
    ['one tank picked, and one above another', ALL, [primary, DISPLAYS[2]], [primary, DISPLAYS[2], left]],
  ]) {
    const t = setUp({ settings, displays: before, saves: { KEEPER: payloadOf(7) } });
    await t.start();
    const old = t.alive();
    await changeDisplays(t, 'display-added', after);
    const added = t.alive().find((win) => win.bounds.x === after.at(-1).bounds.x);
    assert.deepEqual(added.bounds, after.at(-1).bounds, what);
    assert.deepEqual(shownBy(t).find(([x]) => x === added.bounds.x), covers(after.at(-1), isPicked ? 'tank' : 'water'), what);
    assert.equal(added.focused, isPicked === true, `${what}: the keys stay with the tank's window`);
    assert.deepEqual(t.sentTo(added, 'aaq:snapshot'), isPicked ? [payloadOf(7)] : [], what);
    assert.deepEqual(t.sentTo(added, 'aaq:status').at(-1), { state: isPicked ? 'ok' : null, battery: false, ...REEF }, what);
    assert.equal(t.alive().length, after.length, what);
    assert.ok(old.every((win) => win.isDestroyed()), `${what}: nobody knows what Windows did to the old ones`);
    assert.equal(shownBy(t).filter(([, shows]) => shows === 'tank').length, 1, what);
    t.input(added, 'rawKeyDown', { key: 'a', code: 'KeyA' });
    assert.deepEqual([t.exits, t.alive(), t.time.pending()], [[0], [], 0], what);
  }
});

test('when the tank\'s display goes away the tank is on the primary one, and it moves back when that display is there again', async () => {
  const [primary, left, right] = ROW;
  const t = setUp({ settings: { screensaverDisplay: '1' }, displays: ROW, saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await changeDisplays(t, 'display-removed', [primary, right]);
  assert.deepEqual(shownBy(t), [covers(primary, 'tank'), covers(right, 'water')]);
  const [tank, water] = t.alive();
  assert.deepEqual([tank.focused, t.sentTo(tank, 'aaq:snapshot'), t.sentTo(tank, 'aaq:status').at(-1)], [true, [payloadOf(7)], { state: 'ok', battery: false, ...REEF }]);
  t.electron.powerMonitor.onBattery = true;
  await t.time.advance(500);
  assert.deepEqual([tank, water].map((win) => t.sentTo(win, 'aaq:status').at(-1).battery), [true, true], 'news reaches those that are there');
  await changeDisplays(t, 'display-added', ROW);
  assert.deepEqual(shownBy(t).toSorted(([a], [b]) => a - b), [covers(left, 'tank'), covers(primary, 'water'), covers(right, 'water')]);
});

// By their places alone these cannot be told from displays that never changed.
test('displays of one size of which one goes, or that change places, each have their window, and the fish are to be seen, whatever Windows did to the old ones', async () => {
  const [first, second, third] = [5, 1, 2].map((id, i) => ({ ...ROW[0], id, bounds: { x: 2560 * i, y: 0, width: 2560, height: 1440 } }));
  const at = (display, x) => ({ ...display, bounds: { ...display.bounds, x } });
  for (const [what, settings, before, steps] of [
    ['the primary one goes', {}, [first, second], [['display-removed', [at(second, 0)]]]],
    ['the primary one goes, and it was picked', { screensaverDisplay: '5' }, [first, second], [['display-removed', [at(second, 0)]]]],
    ['the other one becomes the primary one', {}, [first, second], [['display-metrics-changed', [at(second, 0), at(first, -2560)]]]],
    ['they change places', {}, [first, second], [['display-metrics-changed', [at(second, 0), at(first, 2560)]]]],
    ['they change places, and one was picked', { screensaverDisplay: '5' }, [first, second], [['display-metrics-changed', [at(second, 0), at(first, 2560)]]]],
    ['the one between goes', {}, [first, second, third], [['display-removed', [first, at(third, 2560)]]]],
    ['one goes and is back before anyone looked', {}, [first, second], [['display-removed', [first, second]], ['display-added', [first, second]]]],
    ['one is back, and the word of its going never came', {}, [first, second], [['display-added', [first, second]]]],
    ['one slept without a size and woke before anyone looked', {}, [first, second], [['display-metrics-changed', [first, second]], ['display-metrics-changed', [first, second]]]],
    ['the same, and it was picked', { screensaverDisplay: '1' }, [first, second], [['display-metrics-changed', [first, second]]]],
    ['the same, of a change without a name', {}, [first, second], [['display-metrics-changed', [first, second], []]]],
    ['both sleep without a size and wake', {}, [first, second], [['display-metrics-changed', []], ['display-metrics-changed', [first, second]]]],
    ['across both', ALL, [first, second], [['display-removed', [at(second, 0)]], ['display-added', [at(second, 0), at(first, 2560)]]]],
  ]) {
    for (const alone of [false, true]) {
      const t = setUp({ settings, displays: before, saves: { KEEPER: payloadOf(7) } });
      const primary = () => t.electron.screen.displays.find(({ bounds }) => bounds.x === 0 && bounds.width > 0); // the desktop's origin is its corner
      t.electron.screen.getPrimaryDisplay = primary;
      await t.start();
      const old = t.alive();
      if (/is back|before anyone|the same/.test(what)) for (const win of old.slice(1)) win.minimized = !alone; // before the first word of it
      for (const [event, displays, metrics] of steps) await changeDisplays(t, event, displays, { alone, metrics });
      const { displays } = t.electron.screen;
      const seen = t.alive().filter((win) => win.visible && !win.isMinimized());
      assert.deepEqual(seen.map((win) => win.bounds.x).toSorted((a, b) => a - b), displays.map(({ bounds }) => bounds.x).toSorted((a, b) => a - b), what);
      assert.equal(t.alive().length, displays.length, `${what}: and no other window`);
      const home = displays.find(({ id }) => String(id) === settings.screensaverDisplay) ?? primary();
      assert.deepEqual(seen.filter((win) => t.sentTo(win, 'aaq:snapshot').length === 1).map((win) => win.bounds.x), [home.bounds.x], `${what}: one tank, where it belongs`);
      t.input(seen.at(-1), 'rawKeyDown', { key: 'a', code: 'KeyA' });
      assert.deepEqual([t.exits, t.alive(), t.time.pending()], [[0], [], 0], what);
    }
  }
});

test('displays that sleep, one after the other or all at once, and come back leave no window behind and none bare, and any input still ends it', async () => {
  const [primary, left] = ROW;
  const asleep = (display) => ({ ...display, bounds: { x: 0, y: 0, width: 0, height: 0 }, size: { width: 0, height: 0 } });
  for (const settings of [{}, { screensaverDisplay: '1' }, ALL]) {
    const t = setUp({ settings, displays: [primary, left], saves: { KEEPER: payloadOf(7) } });
    await t.start();
    const steps = [['display-removed', [primary]], ['display-removed', []], ['display-added', [primary]], ['display-added', [primary, left]],
      ['display-metrics-changed', [primary, asleep(left)]], ['display-metrics-changed', [asleep(primary), asleep(left)]], ['display-metrics-changed', [primary, left]]];
    for (const [event, displays] of steps) {
      const before = t.alive().length;
      await changeDisplays(t, event, displays);
      await t.time.advance(700); // it looks at the PC's idle time meanwhile
      const there = displays.filter(({ bounds }) => bounds.width > 0).length;
      assert.equal(t.alive().length, there || before, `${event} ${displays.length}: a window for each display that is there, and as before while there is none`);
      assert.ok(t.alive().every(({ bounds }) => bounds.width > 0));
    }
    const { length } = t.windows;
    for (let i = 0; i < 3; i++) t.electron.screen.emit('display-metrics-changed', {}, left, ['workArea']);
    assert.equal(t.windows.length, length, 'nothing is made anew for a taskbar');
    t.input(t.alive().at(-1), 'mouseDown', { x: 5, y: 5 });
    assert.deepEqual([t.exits, t.alive(), t.time.pending()], [[0], [], 0]);
  }
});

test('a mouse that Windows moves off a display that goes away does not end it; a move of the hand after that does', async () => {
  const [primary, left] = ROW;
  for (const settings of [{}, ALL]) {
    for (const rest of [0, 5000]) {
      const t = setUp({ settings, displays: [primary, left] });
      t.moveMouse(-1000, 700);
      await t.start();
      await t.time.advance(rest);
      t.moveMouse(-1000, 700);
      await changeDisplays(t, 'display-removed', [primary]);
      t.moveMouse(300, 700); // where Windows puts it
      t.moveMouse(312, 700);
      assert.deepEqual(t.exits, []);
      t.moveMouse(313, 700);
      assert.deepEqual(t.exits, [0]);
    }
  }
});

test('nor does it when the mouse comes first and the word of the displays after it; the hand\'s own next long move ends it at once', async () => {
  const [primary, left] = ROW;
  const corner = [primary, left].map((d) => ({ ...d, bounds: { ...d.bounds, x: d.bounds.x + 2560, y: d.bounds.y - 226 } }));
  for (const [what, event, displays, x, y] of [
    ['a display goes', 'display-removed', [primary], 300, 700],
    ['the desktop has another corner', 'display-metrics-changed', corner, 1560, 474],
    ['another display takes the place of one', 'display-added', [primary, { ...left, id: 8 }], 300, 700],
    ['a display changes its scale alone', 'display-metrics-changed', [primary, { ...left, scaleFactor: 3 }], 300, 700],
  ]) {
    for (const settings of [{}, ALL]) {
      for (const rest of [0, 5000]) {
        const start = async () => {
          const t = setUp({ settings, displays: [primary, left] });
          t.moveMouse(-1000, 700);
          await t.start();
          await t.time.advance(rest);
          t.moveMouse(-1000, 700);
          t.electron.screen.displays = displays; // Electron knows it, and tells of it a moment later
          t.moveMouse(x, y); // where Windows puts it
          assert.deepEqual(t.exits, [], what);
          return t;
        };
        const before = await start();
        before.moveMouse(x + 12, y);
        assert.deepEqual(before.exits, [], what);
        before.moveMouse(x + 13, y);
        assert.deepEqual(before.exits, [0], `${what}: before the word of it`);
        const after = await start();
        await changeDisplays(after, event, displays);
        await after.time.advance(1000); // meanwhile it asks where the mouse lies, for the PC has long been idle
        after.moveMouse(x + 60, y);
        assert.deepEqual(after.exits, [0], `${what}: one long move after the word of it`);
      }
    }
  }
});

test('a mouse that lies still while the desktop gets another corner, for another display is the primary one now, does not end it', async () => {
  const [primary, left] = ROW;
  const t = setUp({ displays: [primary, left] });
  t.moveMouse(400, 300);
  await t.start();
  await t.time.advance(5000);
  const moved = [primary, left].map((d) => ({ ...d, bounds: { ...d.bounds, x: d.bounds.x + 2560, y: d.bounds.y - 226 } }));
  await changeDisplays(t, 'display-metrics-changed', moved);
  t.moveMouse(2960, 74); // the same place on the same display
  assert.deepEqual(t.exits, []);
  t.moveMouse(2973, 74);
  assert.deepEqual(t.exits, [0]);
});

test('a mouse that moves while there is no display for a moment is no reason to end; from the next display on 13 px are', async () => {
  const [primary] = ROW;
  const t = setUp({ displays: [primary] });
  t.moveMouse(400, 300);
  await t.start();
  await t.time.advance(5000);
  await changeDisplays(t, 'display-removed', []);
  t.inputElsewhere(); // the PC's idle time starts again for it
  t.alive()[0].webContents.emit('input-event', {}, { type: 'mouseMove', x: 900, y: 900 });
  await t.time.advance(3000);
  assert.deepEqual(t.exits, [], 'nor does the idle time make one of it, for a window saw it');
  await changeDisplays(t, 'display-metrics-changed', [{ ...primary, bounds: { x: 0, y: 0, width: 0, height: 0 } }]);
  const { screen } = t.electron;
  const cursor = screen.getCursorScreenPoint;
  screen.getCursorScreenPoint = () => { throw new Error('nowhere'); };
  t.inputElsewhere();
  t.alive()[0].webContents.emit('input-event', {}, { type: 'mouseMove', x: 900, y: 900 });
  await t.time.advance(2500); // it looks at the idle time meanwhile, and at the mouse once that is two seconds
  screen.getCursorScreenPoint = cursor;
  for (const x of [100, 140]) {
    t.moveMouse(x, 900);
    t.alive()[0].webContents.emit('input-event', {}, { type: 'mouseMove', x, y: 900 });
  }
  assert.deepEqual([t.exits, t.warnings], [[], []], 'nor while the only one is there without a size');
  await changeDisplays(t, 'display-added', [primary]);
  t.moveMouse(900, 900);
  t.moveMouse(912, 900);
  assert.deepEqual(t.exits, []);
  t.moveMouse(913, 900);
  assert.deepEqual(t.exits, [0]);
});

test('a taskbar that hides, or the like, leaves the mouse its start: one long move after that ends it at once', async () => {
  const t = setUp({ displays: ROW.slice(0, 2) });
  t.moveMouse(400, 300);
  await t.start();
  await t.time.advance(5000);
  t.electron.screen.emit('display-metrics-changed', {}, ROW[0], ['workArea']);
  t.moveMouse(460, 300);
  assert.deepEqual(t.exits, [0]);
});

// --- A page whose process is gone. Electron says so of its web contents (render-process-gone), and its window stays, with nothing in it.

const crash = (win, reason = 'crashed') => win.webContents.emit('render-process-gone', {}, { reason, exitCode: 5 });

test('a display whose page crashes is covered anew at once, with all others, and all draw in 2D from then on, whatever the player picked; a second crash ends it', async () => {
  for (const [settings, look] of [[{}, REEF], [{ screensaverDisplay: '1' }, REEF], [{ look: '2d' }, {}], [ALL, REEF], [{ ...ALL, look: '2d' }, {}]]) {
    for (const which of [0, 1]) {
      for (const reason of ['crashed', 'oom', 'killed']) {
        const what = `${JSON.stringify(settings)}, ${reason} on ${which}`;
        const t = setUp({ settings, displays: ROW.slice(0, 2), saves: { KEEPER: payloadOf(7) } });
        await t.start();
        const old = t.alive();
        const places = old.map((win) => [win.bounds, t.pageOf(win)]);
        const isTank = old.map((win) => t.sentTo(win, 'aaq:snapshot').length === 1);
        const flat = (more = {}) => isTank.map((tank) => ({ state: tank ? 'ok' : null, battery: false, ...look, ...(look.look && { flat: true }), ...more }));
        const last = () => t.alive().map((win) => t.sentTo(win, 'aaq:status').at(-1));
        crash(old[which], reason);
        assert.ok(t.alive().every((win) => win.visible && win.fullScreen && win.level === 'screen-saver'), `${what}: at once`);
        await t.time.advance(0);
        assert.deepEqual([t.alive().map((win) => [win.bounds, t.pageOf(win)]), t.exits], [places, []], what);
        assert.ok(old.every((win) => win.isDestroyed()), what);
        assert.deepEqual(t.alive().map((win) => t.sentTo(win, 'aaq:snapshot')), isTank.map((tank) => (tank ? [payloadOf(7)] : [])), what);
        assert.deepEqual(t.alive().map((win) => t.sentTo(win, 'aaq:status')), flat().map((status) => [status]), `${what}: from its first word on`);
        for (const win of old) crash(win); // one that closed is no crash, nor are two at the same moment a second one
        crash(t.alive()[0], 'clean-exit');
        assert.deepEqual([t.alive().length, t.windows.length, t.exits], [2, 4, []], what);

        await changeDisplays(t, 'display-metrics-changed', ROW.slice(0, 2));
        t.electron.powerMonitor.onBattery = true;
        await t.time.advance(500);
        assert.deepEqual(last(), flat({ battery: true }), `${what}: for the rest of the run`);
        const [first] = t.alive();
        crash(t.alive()[which]);
        assert.deepEqual([t.exits, t.alive(), t.time.pending()], [[0], [], 0], what);
        crash(first);
        assert.deepEqual([t.exits, t.windows.length], [[0], 6], `${what}: once`);
      }
    }
  }
});

test('a page that crashes while Windows has no display for a moment is made anew, in 2D, as soon as there is one', async () => {
  const [primary] = ROW;
  const t = setUp({ displays: [primary] });
  await t.start();
  const [old] = t.alive();
  await changeDisplays(t, 'display-removed', []);
  crash(old);
  assert.deepEqual([t.alive(), t.exits], [[old], []]);
  await changeDisplays(t, 'display-added', [primary]);
  assert.deepEqual([t.alive().length, old.isDestroyed(), t.sentTo(t.alive()[0], 'aaq:status').at(-1).flat], [1, true, true]);
});

test('after a crash no page opens a graphics card again: the tank is there in 2D, and the plain night water beside it', async (t) => {
  const out = await buildTankPage(t);
  const s = setUp({ saves: { KEEPER: G2.payload } });
  await s.start();
  crash(s.water()[0]);
  await s.time.advance(0);
  s.tank = () => s.alive().find((win) => s.pageOf(win) === 'index.html?night=1');
  for (const win of s.alive()) {
    const { page, draw } = await pageIn(t, out, s, win);
    const { shows, texts, alive } = draw(3);
    assert.deepEqual([shows, texts, alive, page.canvases.all.length, page.said, page.errors], ['2D', win === s.tank() ? ['As of 11:08'] : [], 0, 0, [], []]);
  }
});

test('the pages and main together: the fish of the save swim on both displays as one tank, and a look lost on either takes both to 2D', async (t) => {
  let seed = 7;
  t.mock.method(Math, 'random', () => ((seed = seed * 16807 % 2147483647) - 1) / 2147483646); // where in the wide tank each fish is
  const out = await buildTankPage(t);
  const s = setUp({ settings: ALL, saves: { KEEPER: G2.payload } });
  await s.start();
  s.tank = () => s.windows.find((win) => win.focused); // the page that runs it
  const other = s.windows.find((win) => win !== s.tank());
  const [answer, answerScene] = ['reportLook', 'reportScene'].map((name) => (win) => (said) => s.ask(win, name, structuredClone(said)));
  const start = (win) => pageIn(t, out, s, win, { answer: answer(win), answerScene: answerScene(win) });
  const fishIn = ({ marks }) => marks.findLast(({ shown }) => shown?.draws[0]?.uniforms.spine)?.shown.draws.filter(({ uniforms }) => uniforms.outline[0] === 0).length ?? 0;
  // One frame of the first page after the other. What main passed on of each is kept, for the other page draws them later.
  const first = await start(s.tank());
  first.draw(2);
  assert.equal(await s.ask(other, 'reportLook', 'moonbell'), true); // as the other page will say
  first.hear();
  const drawn = Array.from({ length: 30 * 30 }, () => {
    const { shows, marks } = first.draw(1 / 30);
    return { shows, fish: fishIn({ marks }), scene: s.sentTo(other, 'aaq:scene').at(-1) };
  });
  assert.ok(drawn.every(({ shows, scene }) => shows === 'reef' && scene.length === HEAD + 2 * PER_FISH));

  const { width, height } = other.bounds;
  const second = await openTankPage(t, out, { search: s.pageOf(other).replace('index.html', ''), width, height, answer: answer(other), answerScene: answerScene(other) });
  assert.deepEqual(s.sentTo(other, 'aaq:snapshot'), [], 'it hears nothing of the save');
  for (const status of s.sentTo(other, 'aaq:status')) second.status(status);
  let [together, seen] = [0, 0];
  for (const { fish, scene } of drawn) {
    second.scene(scene);
    const shown = second.frame();
    if (!shown.reef) continue; // while it loads
    const here = fishIn(shown);
    assert.ok(fish + here >= 2, 'both fish, on one display or the other');
    seen += here;
    together += 1;
  }
  assert.ok(together > 700 && seen > 200, `${together} frames with ${seen} times a fish`);
  assert.deepEqual([second.said, second.scenes, second.errors], [['loading', 'moonbell'], [], []]);

  second.canvases.all[0].getContext('webgl2').lose();
  second.scene(drawn.at(-1).scene);
  assert.equal(second.frame().water, true);
  assert.deepEqual(s.windows.map((win) => s.sentTo(win, 'aaq:status').at(-1).flat), [true, true]);
  const again = await start(s.tank());
  assert.equal(again.draw(3).shows, '2D');
  assert.deepEqual([s.warnings, s.exits], [[], []]);
});
