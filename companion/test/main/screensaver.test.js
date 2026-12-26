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

test('a save older than the last good copy does not replace it; a reset does', async () => {
  for (const [save, shown] of [[payloadOf(6), 7], [payloadOf(7), 7], [payloadOf(8), 8], [payloadOf(1, 1795009999), 1]]) {
    const t = setUp({ saves: { KEEPER: save }, lastGood: copyOf('KEEPER', payloadOf(7)) });
    await t.start();
    assert.equal(t.sentTo(t.tank(), 'aaq:snapshot')[0].seq, shown, `save ${save.seq}`);
  }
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
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)]);
  assert.ok(t.warnings.some((w) => /settings\.json/.test(w)) && t.warnings.some((w) => /last-good\.json/.test(w)), t.warnings.join('; '));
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
  await t.start();
  for (const ms of [10, 1500, 1200, 5000, 60000]) {
    await t.time.advance(ms);
    t.input(t.tank(), 'mouseMove', { x: 400 + (ms % 7), y: 300 });
    t.inputElsewhere(); // the system's idle time starts again for it, as for any input
    await t.time.advance(3000);
    assert.deepEqual(t.exits, [], `${ms} ms later`);
  }
  t.input(t.water()[0], 'mouseMove', { x: 2000, y: 100 });
  assert.deepEqual(t.exits, [], 'the other window has seen nothing of it yet');
  t.input(t.water()[0], 'mouseMove', { x: 2013, y: 100 });
  assert.deepEqual(t.exits, [0]);
});

test('a small mouse move during startup does not mask a later key outside the screensaver', async () => {
  for (const [move, key] of [[2910, 3440], [2510, 3090], [2040, 2580], [2550, 3050], [2510, null]]) {
    const t = setUp();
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
          if (type === 'mouseMove') t.input(t.windows[which], type, { x: 100, y: 100 });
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
async function pageIn(t, out, s, win, { gl } = {}) {
  const { width, height } = win.bounds;
  const page = await openTankPage(t, out, { search: s.pageOf(win).replace('index.html', ''), width, height, gl,
    answer() { throw new Error('asked in the screensaver'); } });
  let heard = 0;
  function hear() {
    const { sent } = win.webContents;
    for (; heard < sent.length; heard++) (sent[heard][0] === 'aaq:snapshot' ? page.snapshot : page.status)(sent[heard][1]);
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
      ['a damaged save', { saves: { KEEPER: fileOf(G2.payload).slice(0, -40) } }, [...EMPTY, 'Damaged: no earlier copy to show'], 3, [2]],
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
