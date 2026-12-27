'use strict';
// The shell (src/main/launch.js, shell.js, tank-window.js and windows.js): modes, windows, tray, options and the data behind the two pages, on a stand-in for
// Electron with fake time and a Windows file system in memory (asap-plan.md sections 3.1, 3.2 and 3.5). Evidence:
// WSL-verified logic. What Windows does with these windows (focus, always on top, the tray, two displays at different
// scales) is desktop-verified only by the owner.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32 } = require('node:path');
const { launch } = require('../../src/main/launch.js');
const { createElectron } = require('../helpers/fake-electron.js');
const { createMemoryFs, unknownCalls } = require('../helpers/memory-fs.js');
const { standIn } = require('../helpers/placement-stand-in.js');
const { createTime } = require('../helpers/fake-time.js');
const { frame, clientFile } = require('../helpers/frame.js');
const { G2 } = require('../helpers/golden.js');

// The shell imports the palette when it starts. Loaded once here, that takes no real time in the tests.
test.before(() => import('../../src/renderer/palette.js'));
test.afterEach(() => assert.deepEqual(unknownCalls(), [], 'test/helpers/memory-fs.js does not have these calls'));

const LOCAL = 'C:\\Users\\Keeper\\AppData\\Local';
const HOME = `${LOCAL}\\AzerothAquarium`;
const WOW = 'C:\\Program Files (x86)\\World of Warcraft\\_forever_';
const EXE = 'C:\\Apps\\AzerothAquarium\\AzerothAquarium.exe';
const SCR = 'C:\\Apps\\AzerothAquarium\\AzerothAquarium.scr';
const APP = 'C:\\Apps\\AzerothAquarium\\resources\\app.asar';
const LOCK = `${HOME}\\settings.lock`; // what a save of the settings has open, alone (store.js)
const saveOf = (account) => `${WOW}\\WTF\\Account\\${account}\\SavedVariables\\AzerothAquarium.lua`;
const fileOf = (payload) => clientFile(frame(JSON.stringify(payload)));
const payloadOf = (seq, savedAt = 1795000000 + seq) => ({ ...G2.payload, seq, savedAt });
const REEF = { look: 'moonbell', lookPick: 0 }; // what the tank page hears of its look where the player picked none

// time and memory are another copy's, for two copies of the app on one PC.
function setUp({ execPath = EXE, args = [], settings, saves = {}, lastGood, toc, tasklist = '"Wow.exe","1"\r\n', time = createTime(1000000),
  memory = createMemoryFs(time.clock), helper = {}, noDialog = false, platform = 'win32', selected = () => '', ...electronOptions } = {}) {
  for (const [account, payload] of Object.entries(saves)) memory.put(saveOf(account), fileOf(payload));
  if (settings !== undefined) memory.put(`${HOME}\\settings.json`, typeof settings === 'string' ? settings : JSON.stringify(settings));
  if (lastGood !== undefined) memory.put(`${HOME}\\last-good.json`, typeof lastGood === 'string' ? lastGood : JSON.stringify(lastGood));
  if (toc) memory.put(`${WOW}\\Interface\\AddOns\\AzerothAquarium\\AzerothAquarium.toc`, toc);
  const e = createElectron({ appPath: APP, exists: memory.hasFolder, ...electronOptions });
  const asked = []; // when tasklist was asked
  const ran = []; // the other programs, with what they were given
  const programs = {
    async run(file, args, options) {
      if (file !== 'tasklist.exe') {
        ran.push([file, args, options]);
        if (args[1]?.startsWith('HKCU\\Software\\Policies')) {
          return { stdout: '\r\nHKEY_CURRENT_USER\\Software\\Policies\\Microsoft\\Windows\\Control Panel\\Desktop\r\n    ScreenSaveActive    REG_SZ    1\r\n\r\n' };
        }
        return { stdout: '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ    ' + await selected() + '\r\n\r\n' };
      }
      asked.push([file, time.clock()]);
      const stdout = await tasklist;
      if (stdout === null) throw new Error('no tasklist');
      return { stdout };
    },
    start: async (...how) => { ran.push(how); if (noDialog) throw new Error('no dialog'); },
  };
  const warnings = [];
  const start = async () => {
    launch(e.electron, { env: { LOCALAPPDATA: LOCAL }, platform, execPath, argv: [execPath, ...args], fs: memory.fs, path: win32,
      clock: time.clock, timers: time.timers, programs, warn: (text) => warnings.push(text), loadHelper: () => standIn({ fs: memory.fs, path: win32, ...helper }) });
    await time.advance(0);
    assert.deepEqual([e.windows.length, e.log.some(([what]) => what === 'filter')], [0, false], 'nothing opens before Electron is ready');
    e.ready();
    await time.advance(0);
  };
  const load = async (win) => { win.webContents.emit('did-finish-load'); await time.settle(); };
  const settingsNow = () => JSON.parse(memory.text(`${HOME}\\settings.json`));
  return { ...e, time, memory, programs, asked, ran, warnings, start, load, settingsNow,
    tank: () => e.windows.filter((w) => !w.isDestroyed() && w.webContents.mainFrame.url.startsWith('app://aquarium/index.html')).at(-1),
    panel: () => e.windows.filter((w) => !w.isDestroyed() && w.webContents.mainFrame.url === 'app://aquarium/status.html').at(-1) };
}

test('the screensaver preview exits at once with code 0 and touches nothing', async () => {
  for (const args of [['/p', '1234'], ['/P:1234']]) {
    const t = setUp({ execPath: SCR, args });
    await t.start();
    assert.equal(t.app.exitCode, 0);
    assert.deepEqual(t.log, [['exit', 0]]);
    assert.deepEqual(t.windows, []);
    assert.deepEqual(t.memory.changes, []);
  }
});

test('before Electron is ready: the viewer\'s own data folder, then the lock, the scheme and no name lookups', async () => {
  const t = setUp();
  await t.start();
  const before = t.log.slice(0, t.log.findIndex(([what]) => what === 'whenReady'));
  assert.deepEqual(before.map(([what]) => what), ['setPath', 'switch', 'schemes', 'lock']);
  assert.deepEqual(before[0], ['setPath', 'userData', `${HOME}\\viewer`]);
  assert.deepEqual(before[1], ['switch', 'host-resolver-rules', 'MAP * ~NOTFOUND']);
  assert.deepEqual(before[2], ['schemes', [{ scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true } }]]);
});

test('a second viewer opens nothing and quits', async () => {
  const t = setUp({ lock: false });
  await t.start();
  assert.equal(t.app.hasQuit, true);
  assert.deepEqual(t.windows, []);
  assert.deepEqual(t.trays, []);
  assert.deepEqual(t.memory.changes, [['mkdir', `${HOME}\\viewer`]], 'it has to ask for the lock in the viewer\'s folder');
});

test('the .scr with no argument is the settings: its own data folder, no lock, the panel alone; closing it quits', async () => {
  const t = setUp({ execPath: SCR, args: [] });
  await t.start();
  assert.deepEqual(t.log.find(([what]) => what === 'setPath'), ['setPath', 'userData', `${HOME}\\settings`]);
  assert.ok(!t.log.some(([what]) => what === 'lock'));
  assert.equal(t.windows.length, 1);
  assert.ok(t.panel());
  assert.deepEqual(t.trays, []);
  t.panel().close();
  assert.equal(t.app.hasQuit, true);
});

test('the viewer opens the tank page in a resizable window of its own, in the middle of the primary display', async () => {
  const t = setUp();
  await t.start();
  assert.equal(t.windows.length, 1);
  const win = t.tank();
  assert.equal(win.webContents.mainFrame.url, 'app://aquarium/index.html');
  assert.deepEqual(win.bounds, { x: 480, y: 220, width: 960, height: 600 });
  assert.equal(win.isVisible(), true);
  const { resizable, frame: framed, alwaysOnTop, focusable, minWidth, minHeight, title, icon, backgroundColor } = win.options;
  assert.deepEqual({ resizable, framed, alwaysOnTop, focusable, minWidth, minHeight, title }, { resizable: true, framed: true, alwaysOnTop: false,
    focusable: true, minWidth: 240, minHeight: 160, title: 'Azeroth Aquarium' });
  assert.equal(icon, `${APP}\\assets\\icon.ico`);
  assert.equal(backgroundColor, '#051A33', 'the deep water of palette.js, so the window never flashes white');
});

test('every window is sandboxed and isolated, with the preload and no Node', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  assert.ok(t.tank() && t.panel());
  for (const win of t.windows) {
    assert.deepEqual(win.options.webPreferences, { preload: `${APP}\\src\\main\\preload.js`, contextIsolation: true, sandbox: true,
      nodeIntegration: false, webviewTag: false, devTools: false, spellcheck: false });
    assert.equal(win.options.show, false, 'shown by the shell, so a window that must not take the focus never does');
  }
});

test('no page can open a window, go anywhere or embed another page', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  for (const win of t.windows) {
    assert.deepEqual(win.openHandler({ url: 'https://example.com/' }), { action: 'deny' });
    for (const name of ['will-navigate', 'will-frame-navigate', 'will-redirect', 'will-attach-webview']) {
      assert.equal(t.prevented(win.webContents, name, 'https://example.com/'), true, name);
    }
  }
});

test('a page\'s requests are filtered, its files served from the app\'s page folder, and every permission refused', async () => {
  const t = setUp();
  await t.start();
  assert.equal(t.request('app://aquarium/tank.js'), true);
  assert.equal(t.request('file:///C:/Apps/AzerothAquarium/resources/app.asar/page/tank.js'), true);
  for (const url of ['https://unpkg.com/wasmoon-lua5.1@1.18.13/dist/liblua5.1.wasm', 'http://example.com/', 'file:///C:/Windows/win.ini',
    'file:///C:/Apps/AzerothAquarium/resources/app.asar.unpacked/x.js', 'file:///C:/Apps/AzerothAquarium/resources/x.js']) {
    assert.equal(t.request(url), false, url);
  }
  t.memory.put(`${APP}\\page\\tank.js`, 'export {};');
  t.memory.put(`${APP}\\src\\main\\main.js`, 'secret');
  const serve = t.pages.get('app');
  assert.equal(await (await serve({ method: 'GET', url: 'app://aquarium/tank.js' })).text(), 'export {};');
  assert.equal((await serve({ method: 'GET', url: 'app://aquarium/%2e%2e%5csrc%5cmain%5cmain.js' })).status, 403);
  let granted;
  t.electron.session.onPermission({}, 'notifications', (answer) => { granted = answer; });
  assert.equal(granted, false);
  assert.equal(t.electron.session.onPermissionCheck({}, 'geolocation'), false);
});

test('before any window opens: no spelling dictionary to download, the filter on, and no application menu', async () => {
  const t = setUp({ args: ['--status'] });
  const made = [];
  t.app.on('web-contents-created', () => made.push(t.log.length));
  await t.start();
  const before = t.log.slice(0, made[0]);
  for (const step of [['spellcheck', []], ['filter'], ['protocol', 'app'], ['menu', null]]) {
    assert.ok(before.some((entry) => JSON.stringify(entry) === JSON.stringify(step)), JSON.stringify(step));
  }
});

test('a page that does not load is reported, and the app goes on', async () => {
  const t = setUp({ loadError: 'ERR_FAILED (-2)' });
  await t.start();
  assert.deepEqual(t.warnings, ['index.html did not load: ERR_FAILED (-2)']);
  assert.equal(t.app.exitCode, null);
  assert.deepEqual(t.errors, []);
});

test('the tray has our icon and exactly Show tank, Status and Quit; a click on it shows the tank', async () => {
  const t = setUp();
  await t.start();
  assert.equal(t.trays.length, 1);
  const [tray] = t.trays;
  assert.equal(tray.icon, `${APP}\\assets\\icon.ico`);
  assert.equal(tray.tooltip, 'Azeroth Aquarium');
  assert.deepEqual(tray.menu.items.map((item) => item.label), ['Show tank', 'Status', 'Quit']);
  t.tank().close();
  assert.equal(t.tank().isVisible(), false);
  tray.emit('click');
  assert.equal(t.tank().isVisible(), true);
});

test('closing the tank hides it to the tray, and Show tank brings the same window back', async () => {
  const t = setUp();
  await t.start();
  const win = t.tank();
  win.close();
  assert.equal(win.isDestroyed(), false);
  assert.equal(win.isVisible(), false);
  assert.equal(t.app.hasQuit, false);
  t.trays[0].pick('Show tank');
  assert.equal(win.isVisible(), true);
  assert.equal(win.focused, true);
  assert.equal(t.windows.length, 1);
});

test('a minimised tank comes back with Show tank', async () => {
  const t = setUp();
  await t.start();
  t.tank().minimized = true;
  t.trays[0].pick('Show tank');
  assert.equal(t.tank().isMinimized(), false);
});

test('Status opens the panel once, and brings it forward after that; closing it closes it and leaves the app running', async () => {
  const t = setUp();
  await t.start();
  t.trays[0].pick('Status');
  const panel = t.panel();
  assert.ok(panel.isVisible());
  panel.focused = false;
  t.trays[0].pick('Status');
  assert.equal(t.panel(), panel);
  assert.equal(panel.focused, true);
  panel.close();
  assert.equal(panel.isDestroyed(), true);
  assert.equal(t.app.hasQuit, false);
  t.trays[0].pick('Status');
  assert.ok(t.panel() && t.panel() !== panel);
});

test('the panel opens tall enough for all it shows, but no taller than the display has room for', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  assert.deepEqual([t.panel().bounds.width, t.panel().bounds.height], [560, 820]);
  const laptop = { id: 5, label: '', scaleFactor: 1.5, bounds: { x: 0, y: 0, width: 1280, height: 720 }, size: { width: 1280, height: 720 },
    workArea: { x: 0, y: 0, width: 1280, height: 672 } };
  const small = setUp({ args: ['--status'], displays: [laptop] });
  await small.start();
  assert.equal(small.panel().bounds.height, 672);
});

test('Quit quits: nothing hides itself on the way out, and no timer is left', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7) } });
  await t.start();
  t.trays[0].pick('Quit');
  assert.equal(t.app.hasQuit, true);
  assert.deepEqual(t.alive(), []);
  await t.time.settle();
  assert.equal(t.time.pending(), 0);
});

test('quitting right after the panel opens leaves no timer either, with its search still under way', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  await t.start();
  t.trays[0].pick('Status');
  t.trays[0].pick('Quit');
  await t.time.settle();
  await t.time.settle();
  assert.equal(t.time.pending(), 0);
});

test('the app stays alive in the tray with every window closed', async () => {
  const t = setUp();
  await t.start();
  t.tank().destroy();
  assert.equal(t.app.hasQuit, false);
  t.trays[0].pick('Show tank');
  assert.ok(t.tank().isVisible(), 'and a new tank window opens');
});

test('starting the viewer again shows the first one\'s tank, and its status when asked for', async () => {
  const t = setUp();
  await t.start();
  t.tank().close();
  t.app.emit('second-instance', {}, [], 'C:\\', { showStatus: false });
  assert.equal(t.tank().isVisible(), true);
  assert.equal(t.panel(), undefined);
  t.app.emit('second-instance', {}, [], 'C:\\', { showStatus: true });
  assert.ok(t.panel());
  assert.equal(t.windows.length, 2);
});

for (const when of ['right after the lock is held', 'once Electron is ready, before the windows are there']) {
  test(`a second start ${when} is answered when they are: the tank once, and Status in front when one asked for it`, async () => {
    for (const asked of [[false], [true], [true, false], [false, true]]) {
      const t = setUp();
      const ask = () => { for (const showStatus of asked) t.app.emit('second-instance', {}, [], 'C:\\', { showStatus }); };
      const { whenReady } = t.app;
      t.app.whenReady = async () => {
        if (when.startsWith('right after')) ask();
        await whenReady();
        if (!when.startsWith('right after')) ask();
      };
      await t.start();
      const status = asked.includes(true);
      assert.deepEqual([Boolean(t.panel()), t.windows.length, t.tank().isVisible()], [status, status ? 2 : 1, true]);
      if (status) assert.equal(t.inFront(t.panel(), t.tank()), asked.at(-1), 'the last one decides');
      t.tank().close();
      t.app.emit('second-instance', {}, [], 'C:\\', { showStatus: false });
      assert.deepEqual([t.tank().isVisible(), t.windows.length], [true, status ? 2 : 1], 'and later ones as before');
    }
  });
}

test('a plain second start during a start with --status brings the tank to the front, as it does later', async () => {
  const t = setUp({ args: ['--status'] });
  const again = () => t.app.emit('second-instance', {}, [], 'C:\\', { showStatus: false });
  const starting = t.start();
  again();
  await starting;
  assert.deepEqual([t.windows.length, t.inFront(t.tank(), t.panel())], [2, true]);
  t.panel().focus();
  again();
  assert.ok(t.inFront(t.tank(), t.panel()));
});

test('--status is told to the first viewer through the lock', async () => {
  for (const [args, showStatus] of [[[], false], [['--status'], true]]) {
    const t = setUp({ args });
    await t.start();
    assert.deepEqual(t.log.find(([what]) => what === 'lock'), ['lock', { showStatus }]);
  }
});

const DEFAULTS = { v: 1, wowFolder: null, account: null, alwaysOnTop: false, borderless: false, noFocus: false, screensaverDisplay: null,
  window: { display: null, bounds: {} } };

test('the first start leaves a whole settings.json, because the panel sends a player there to set the WoW folder', async () => {
  const t = setUp();
  await t.start();
  assert.deepEqual(t.settingsNow(), DEFAULTS);
});

test('starting changes nothing in a settings.json that is there, readable or not', async () => {
  for (const settings of [{ noFocus: true }, '{ "wowFolder": "D:/WoW", }']) {
    const t = setUp({ settings });
    const before = t.memory.text(`${HOME}\\settings.json`);
    await t.start();
    assert.equal(t.memory.text(`${HOME}\\settings.json`), before);
  }
  const t = setUp({ settings: { noFocus: true } });
  t.memory.fail('readFileSync', 'EACCES');
  await t.start();
  t.memory.fail('readFileSync', null);
  await t.time.advance(120000);
  assert.deepEqual(t.settingsNow(), { noFocus: true }, 'nor later, for a file that could not be read is not a file that is not there');
});

test('initial Status distinguishes settings damage from a first run and individual bad options', async () => {
  const { panelText } = await import('../../src/renderer/status-text.js');
  for (const [settings, warn] of [[undefined, false], ['\uFEFF{"noFocus":true}\r\n', false],
    [{ noFocus: true, account: '..' }, false], ['{', true], ['[]', true], ['{}\f', true]]) {
    for (const execPath of [EXE, SCR]) {
      const t = setUp({ execPath, args: execPath === SCR ? ['/c'] : ['--status'], settings });
      await t.start();
      await t.load(t.panel());
      const status = t.sentTo(t.panel(), 'aaq:status')[0];
      const warning = panelText(status).settingsWarning;
      if (warn) assert.match(warning, /settings\.json.*Settings changes apply only to this session.*restart/i);
      else assert.equal(warning, '');
      if (!warn && settings !== undefined) assert.equal(status.options.noFocus, true);
    }
  }
});

test('a broken settings file at launch survives option changes and the panel explains how to recover', async () => {
  const { panelText } = await import('../../src/renderer/status-text.js');
  for (const text of ['{ "wowFolder": "D:/WoW", }', '[]', 'null', '', '{"noFocus":true}\u00a0', '\f{}', '{}\uFEFF']) {
    const t = setUp({ args: ['--status'], settings: text });
    await t.start();
    await t.load(t.panel());
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
    assert.equal(t.tank().onTop, true);
    assert.equal(t.memory.text(`${HOME}\\settings.json`), text);
    const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.match(panelText(status).settingsWarning, /settings\.json.*this session.*restart/i);
  }
});

test('duplicate byte-order marks and invalid UTF-8 are preserved byte for byte in both settings windows', async () => {
  const file = HOME + '\\settings.json';
  for (const bytes of [Buffer.from('\uFEFF\uFEFF{"account":"A"}'), Buffer.concat([Buffer.from('{"account":"A'), Buffer.from([0xFF]), Buffer.from('"}')])]) {
    for (const execPath of [EXE, SCR]) {
      const t = setUp({ execPath, args: execPath === SCR ? ['/c'] : ['--status'] });
      t.memory.put(file, bytes);
      await t.start();
      await t.load(t.panel());
      const status = t.sentTo(t.panel(), 'aaq:status')[0];
      await t.ask(t.panel(), 'setOption', 'noFocus', true);
      const changed = t.sentTo(t.panel(), 'aaq:status').at(-1);
      if (execPath === SCR) t.panel().close(); else t.trays[0].pick('Quit');
      assert.deepEqual(t.memory.fs.readFileSync(file), bytes);
      assert.equal(status.settingsReadOnly, true);
      assert.equal(status.save, null);
      assert.equal(changed.options.noFocus, true);
    }
  }
});

test('a bad encoding introduced after launch keeps edits in memory and preserves the bytes', async () => {
  for (const execPath of [EXE, SCR]) {
    for (const byte of [0x93, 0xFF]) {
      const t = setUp({ execPath, args: execPath === SCR ? ['/c'] : ['--status'], settings: { account: 'FIRST', noFocus: true } });
      await t.start();
      await t.load(t.panel());
      const file = HOME + '\\settings.json';
      const bytes = Buffer.concat([Buffer.from('{"account":"A'), Buffer.from([byte]), Buffer.from('"}')]);
      t.memory.put(file, bytes);
      const value = byte === 0x93;
      await t.ask(t.panel(), 'setOption', 'alwaysOnTop', value);
      const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
      assert.deepEqual([status.settingsReadOnly, status.options.noFocus, status.save.account, status.options.alwaysOnTop],
        [true, true, 'FIRST', value]);
      assert.deepEqual(t.memory.fs.readFileSync(file), bytes);
    }
  }
});

for (const problem of ['bad encoding', 'missing', 'denied', 'newer', 'invalid JSON']) {
  test('session-only edits after settings become ' + problem + ' while open', async () => {
    for (const execPath of [EXE, SCR]) {
      const t = setUp({ execPath, args: execPath === SCR ? ['/c'] : ['--status'], settings: { account: 'FIRST', noFocus: true } });
      await t.start();
      await t.load(t.panel());
      const file = HOME + '\\settings.json';
      if (problem === 'bad encoding') t.memory.put(file, Buffer.from([0xFF]));
      if (problem === 'missing') t.memory.remove(file);
      if (problem === 'newer') t.memory.put(file, '{"v":2,"extra":"future"}');
      if (problem === 'invalid JSON') t.memory.put(file, '{ "wowFolder": "D:\\Games\\WoW", }');
      const bytes = () => t.memory.text(file) === null ? null : t.memory.fs.readFileSync(file);
      const before = bytes();
      if (problem === 'denied') t.memory.fail('readFileSync', 'EACCES');
      await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
      t.memory.fail('readFileSync', null);
      assert.deepEqual(bytes(), before);
      const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
      assert.deepEqual([status.settingsReadOnly, status.settingsPending], [true, false]);
      assert.deepEqual([status.options.noFocus, status.options.alwaysOnTop, status.save.account], [true, true, 'FIRST']);
      t.memory.put(file, '{"account":"SECOND"}');
      await t.ask(t.panel(), 'setOption', 'noFocus', false);
      await t.time.advance(60000);
      if (execPath === SCR) t.panel().close(); else t.trays[0].pick('Quit');
      assert.equal(t.memory.text(file), '{"account":"SECOND"}');
    }
  });
}

for (const [problem, bytes] of [['malformed', '{'], ['newer', '{"v":2}'], ['bad encoding', Buffer.from([0xff])]]) {
  test('a post-flush read of ' + problem + ' settings protects even an immediate repair', async () => {
    for (const secondRace of [true, false]) {
      const t = setUp({ args: ['--status'], settings: { noFocus: true } });
      await t.start();
      await t.load(t.panel());
      const file = HOME + '\\settings.json';
      const repaired = '{"account":"SECOND"}';
      const { readFileSync } = t.memory.fs;
      let reads = 0;
      t.memory.fs.readFileSync = (name, ...args) => {
        if (name !== file || ++reads === 1) return readFileSync(name, ...args);
        if (secondRace && reads <= 3) {
          t.memory.put(file, '{"account":"FIRST"}');
          return readFileSync(name, ...args);
        }
        t.memory.put(file, bytes);
        const damaged = readFileSync(name, ...args);
        t.memory.put(file, repaired);
        t.memory.fs.readFileSync = readFileSync;
        return damaged;
      };
      await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
      const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
      assert.deepEqual([status.settingsReadOnly, status.settingsPending, status.options.alwaysOnTop], [true, false, true]);
      await t.time.advance(60000);
      t.trays[0].pick('Quit');
      assert.equal(t.memory.text(file), repaired);
    }
  });
}

test('a failed first save cannot recreate settings seen during a failed edit', async () => {
  const t = setUp({ args: ['--status'] });
  const file = HOME + '\\settings.json';
  t.memory.fail('renameSync', 'EIO');
  await t.start();
  await t.load(t.panel());
  t.memory.fail('renameSync', null);
  t.memory.put(file, '{"account":"SECOND"}');
  t.memory.fail('renameSync', 'EIO');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.equal(status().settingsPending, true);
  t.memory.fail('renameSync', null);
  t.memory.remove(file);
  await t.time.advance(60000);
  assert.equal(t.memory.text(file), null);
  assert.deepEqual([status().settingsReadOnly, status().settingsPending, status().options.alwaysOnTop], [true, false, true]);
  t.memory.put(file, '{"account":"FIRST"}');
  t.trays[0].pick('Quit');
  assert.equal(t.memory.text(file), '{"account":"FIRST"}');
});

test('a future settings version is protected from the first launch', async () => {
  const t = setUp({ args: ['--status'] });
  const file = HOME + '\\settings.json';
  const future = '{"v":2,"account":"SECOND","extra":true}';
  t.memory.put(file, future);
  await t.start();
  await t.load(t.panel());
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.deepEqual([status.settingsReadOnly, status.save], [true, null]);
  t.trays[0].pick('Quit');
  assert.equal(t.memory.text(file), future);
});

test('a pending write that finds a newer settings file stops retrying', async () => {
  const t = setUp({ args: ['--status'], settings: { noFocus: true } });
  await t.start();
  await t.load(t.panel());
  await t.time.advance(250); // Keep the regular Status refresh separate from the retry.
  t.memory.fail('renameSync', 'EACCES');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.equal(status().settingsPending, true);
  t.memory.fail('renameSync', null);
  const file = HOME + '\\settings.json';
  t.memory.put(file, '{"v":2}');
  await t.time.advance(60000);
  assert.deepEqual([status().settingsReadOnly, status().settingsPending, status().options.alwaysOnTop], [true, false, true]);
  t.trays[0].pick('Quit');
  assert.equal(t.memory.text(file), '{"v":2}');
});

test('an unreadable file stays untouched through repair, timers and exit until the next launch', async () => {
  for (const execPath of [EXE, SCR]) {
    const t = setUp({ execPath, args: execPath === SCR ? ['/c'] : ['--status'], settings: { alwaysOnTop: false },
      saves: { FIRST: payloadOf(1), SECOND: payloadOf(2), THIRD: payloadOf(3) } });
    t.memory.fail('readFileSync', 'EACCES', HOME + '\\settings.json');
    await t.start();
    t.memory.fail('readFileSync', null);
    await t.load(t.panel());
    const repaired = '{ "noFocus": true, "account": "FIRST" }';
    await t.time.advance(1000);
    t.memory.put(saveOf('THIRD'), fileOf(payloadOf(4)));
    t.memory.put(HOME + '\\settings.json', repaired);
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
    await t.ask(t.panel(), 'chooseSave', saveOf('SECOND'));
    if (t.tank()) t.tank().setBounds({ x: 10, y: 20, width: 800, height: 500 });
    await t.time.advance(120000);
    const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.equal(t.memory.text(HOME + '\\settings.json'), repaired);
    assert.deepEqual([status.settingsReadOnly, status.options.alwaysOnTop, status.save.account], [true, true, 'SECOND']);
    if (t.tank()) t.tank().setBounds({ x: 50, y: 60, width: 750, height: 450 });
    if (execPath === SCR) t.panel().close(); else t.trays[0].pick('Quit');
    assert.equal(t.memory.text(HOME + '\\settings.json'), repaired);
    const again = setUp({ args: ['--status'], memory: t.memory, time: t.time });
    await again.start();
    await again.load(again.panel());
    const restored = again.sentTo(again.panel(), 'aaq:status').at(-1);
    assert.deepEqual([restored.settingsReadOnly, restored.options.alwaysOnTop, restored.options.noFocus, restored.save.account],
      [false, false, true, 'FIRST']);
    await again.ask(again.panel(), 'setOption', 'borderless', true);
    assert.equal(again.settingsNow().borderless, true);
  }
});

test('always on top applies to the open window at once, and is kept in settings.json', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  const win = t.tank();
  assert.equal(await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true), true);
  assert.equal(win.onTop, true);
  assert.equal(t.tank(), win, 'the same window');
  assert.equal(t.settingsNow().alwaysOnTop, true);
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', false);
  assert.equal(win.onTop, false);
  assert.equal(t.settingsNow().alwaysOnTop, false);
});

test('borderless and do-not-take-focus make the window again in the same place, without taking the focus from the panel', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  const first = t.tank();
  const bounds = { x: 1700, y: 90, width: 700, height: 500 }; // hanging off the right edge, as the player left it
  first.setBounds(bounds);
  t.panel().focus();
  assert.equal(await t.ask(t.panel(), 'setOption', 'borderless', true), true);
  const second = t.tank();
  assert.notEqual(second, first);
  assert.equal(first.isDestroyed(), true);
  assert.equal(second.options.frame, false);
  assert.equal(second.webContents.mainFrame.url, 'app://aquarium/index.html?drag=1', 'a window with no title bar is dragged by its water');
  assert.deepEqual(second.bounds, bounds);
  assert.equal(second.isVisible(), true);
  assert.equal(second.focused, false);
  assert.equal(await t.ask(t.panel(), 'setOption', 'noFocus', true), true);
  const third = t.tank();
  assert.equal(second.isDestroyed(), true);
  assert.equal(third.options.focusable, false);
  assert.equal(third.options.frame, false);
  assert.equal(third.focused, false);
  assert.deepEqual(t.settingsNow(), { ...DEFAULTS, borderless: true, noFocus: true, window: { display: '5', bounds: { 5: bounds } } }, 'its place is kept too, though it had not come to rest');
});

test('an option changed while the tank is hidden leaves it hidden, and holds when it is shown', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  t.tank().close();
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  assert.equal(t.tank().isVisible(), false);
  assert.deepEqual([t.tank().options.show, t.tank().options.paintWhenInitiallyHidden], [false, false], 'and its page draws nothing until then');
  t.trays[0].pick('Show tank');
  assert.equal(t.tank().isVisible(), true);
  assert.equal(t.tank().options.frame, false);
  assert.equal(t.windows.filter((w) => !w.isDestroyed()).length, 2);
});

test('the panel stays in front of the tank while its options change: always on top, and made again', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  assert.ok(t.inFront(t.panel(), t.tank()));
  for (const [name, value] of [['alwaysOnTop', true], ['borderless', true], ['noFocus', true], ['alwaysOnTop', false], ['noFocus', false]]) {
    assert.equal(await t.ask(t.panel(), 'setOption', name, value), true);
    assert.ok(t.inFront(t.panel(), t.tank()), `${name} ${value}`);
  }
  assert.equal(t.panel().onTop, false, 'above other programs only while the tank is');
});

test('Status opens the panel in front of a tank that is always on top, and Show tank brings the tank forward again', async () => {
  const t = setUp({ settings: { alwaysOnTop: true } });
  await t.start();
  for (let turn = 1; turn <= 2; turn += 1) { // a new panel, then one that was open
    t.trays[0].pick('Status');
    assert.ok(t.inFront(t.panel(), t.tank()), `Status, time ${turn}`);
    t.trays[0].pick('Show tank');
    assert.ok(t.inFront(t.tank(), t.panel()), `Show tank, time ${turn}`);
  }
});

test('setting an option to what it already is leaves the window alone', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  const win = t.tank();
  for (const name of ['borderless', 'noFocus', 'alwaysOnTop']) assert.equal(await t.ask(t.panel(), 'setOption', name, false), true);
  assert.equal(t.tank(), win);
  assert.equal(win.isDestroyed(), false);
});

test('with do-not-take-focus, showing the tank never takes the focus, but brings it to the top', async () => {
  const t = setUp({ settings: { noFocus: true, alwaysOnTop: true, borderless: true } });
  await t.start();
  const win = t.tank();
  assert.deepEqual([win.options.focusable, win.options.alwaysOnTop, win.options.frame], [false, true, false]);
  assert.deepEqual([win.isVisible(), win.focused, win.raised], [true, false, true]);
  win.close();
  win.raised = false;
  t.trays[0].pick('Show tank');
  assert.deepEqual([win.isVisible(), win.focused, win.raised], [true, false, true]);
});

test('an option the page may not set changes nothing', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  const win = t.tank();
  for (const [name, value] of [['borderless', 'yes'], ['wowFolder', 'C:\\x'], ['frame', false]]) {
    assert.equal(await t.ask(t.panel(), 'setOption', name, value), false, name);
  }
  assert.equal(t.tank(), win);
  assert.deepEqual(t.settingsNow(), DEFAULTS);
});

test('the window\'s place is kept per display once it has come to rest, and used the next time', async () => {
  const t = setUp();
  await t.start();
  for (let x = 0; x < 50; x += 1) { t.tank().setBounds({ x: -2000 + x, y: 400, width: 800, height: 500 }); await t.time.advance(20); }
  assert.deepEqual(t.settingsNow().window, DEFAULTS.window, 'not at every step of a drag');
  await t.time.advance(1000);
  const bounds = { x: -1951, y: 400, width: 800, height: 500 };
  assert.deepEqual(t.settingsNow().window, { display: '1', bounds: { 1: bounds } });
  const again = setUp({ settings: t.settingsNow() });
  await again.start();
  assert.deepEqual(again.tank().bounds, bounds);
});

test('a window only resized, or only moved, is kept too, and the other display\'s place stays', async () => {
  const left = { x: -2000, y: 400, width: 800, height: 500 };
  const right = { x: 100, y: 100, width: 800, height: 500 };
  const t = setUp({ settings: { window: { display: '5', bounds: { 1: left, 5: right } } } });
  await t.start();
  for (const change of [{ width: 900 }, { height: 600 }, { x: 110 }, { y: 120 }]) {
    Object.assign(right, change);
    t.tank().setBounds(right);
    await t.time.advance(1000);
    assert.deepEqual(t.settingsNow().window, { display: '5', bounds: { 1: left, 5: right } }, JSON.stringify(change));
  }
});

test('a window gone before it came to rest is nothing to keep, and no error', async () => {
  const t = setUp();
  await t.start();
  t.tank().setBounds({ x: 10, y: 20, width: 800, height: 500 });
  t.tank().destroy();
  await t.time.advance(1000);
  assert.deepEqual(t.settingsNow().window, DEFAULTS.window);
});

for (const mode of ['viewer', 'settings']) {
  test('a tank without a tray that is moved and closed within half a second keeps its new place, in ' + mode, async () => {
    const t = setUp(mode === 'settings' ? { execPath: SCR, args: ['/c'] } : {});
    if (mode === 'viewer') t.electron.Tray = class { constructor() { throw new Error('unavailable'); } };
    await t.start();
    if (mode === 'settings') await t.ask(t.panel(), 'showTank');
    await t.time.advance(1000);
    const place = { x: 40, y: 60, width: 700, height: 500 };
    t.tank().setBounds(place);
    await t.time.advance(100);
    t.tank().close();
    assert.deepEqual([t.tank(), t.settingsNow().window], [undefined, { display: '5', bounds: { 5: place } }]);
    assert.equal(t.app.hasQuit, mode === 'viewer');
    if (mode === 'settings') t.panel().close();
    await t.time.settle();
    assert.equal(t.time.pending(), 0);
  });
}

test('a window moved just before quitting is kept too', async () => {
  const t = setUp();
  await t.start();
  t.tank().setBounds({ x: 10, y: 20, width: 800, height: 500 });
  t.trays[0].pick('Quit');
  assert.deepEqual(t.settingsNow().window.bounds, { 5: { x: 10, y: 20, width: 800, height: 500 } });
});

test('a tank left on a display that is gone comes back on one that is there', async () => {
  const t = setUp({ settings: { window: { display: '1', bounds: { 1: { x: -2000, y: 400, width: 800, height: 500 } } } } });
  await t.start();
  t.tank().close();
  t.electron.screen.displays = t.electron.screen.displays.filter((d) => d.id === 5);
  t.trays[0].pick('Show tank');
  assert.deepEqual(t.tank().bounds, { x: 480, y: 220, width: 960, height: 600 });
});

test('a setting changed by another copy of the app is not undone: each change is made to the file as it is now', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  t.memory.put(`${HOME}\\settings.json`, JSON.stringify({ account: 'SECOND', noFocus: false }));
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  assert.equal(t.settingsNow().account, 'SECOND');
  assert.equal(t.settingsNow().alwaysOnTop, true);
  t.memory.put(`${HOME}\\settings.json`, JSON.stringify({ ...t.settingsNow(), alwaysOnTop: false }));
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  assert.deepEqual([t.settingsNow().alwaysOnTop, t.settingsNow().borderless], [false, true], 'nor is a change of our own made twice');
});

test('settings that cannot be stored, or even read, still apply, and the failure is reported', async () => {
  for (const call of ['renameSync', 'readFileSync']) {
    const t = setUp({ args: ['--status'] });
    await t.start();
    t.memory.fail(call, 'EPERM');
    assert.equal(await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true), true);
    assert.equal(t.tank().onTop, true, call);
    assert.ok(t.warnings.some((w) => /settings\.json/.test(w) && /EPERM/.test(w)), t.warnings.join('; '));
  }
});

test('the viewer and the .scr\'s settings side by side: neither undoes the other\'s changes, and each shows its own until it starts again', async () => {
  const viewer = setUp({ args: ['--status'], saves: { FIRST: payloadOf(500), SECOND: payloadOf(3) } });
  await viewer.start();
  await viewer.load(viewer.panel());
  const { time, memory } = viewer;
  const last = (t) => t.sentTo(t.panel(), 'aaq:status').at(-1);
  const [tank, { save }] = [viewer.tank(), last(viewer)];
  const scr = setUp({ execPath: SCR, args: ['/c'], time, memory });
  await scr.start();
  await scr.load(scr.panel());
  await scr.ask(scr.panel(), 'setOption', 'noFocus', true);
  await scr.ask(scr.panel(), 'chooseSave', saveOf('SECOND'));
  tank.setBounds({ x: 10, y: 20, width: 800, height: 500 });
  await time.advance(1000);
  await viewer.ask(viewer.panel(), 'setOption', 'alwaysOnTop', true);
  const { noFocus, account, alwaysOnTop, window } = viewer.settingsNow();
  assert.deepEqual({ noFocus, account, alwaysOnTop, window }, { noFocus: true, account: 'SECOND', alwaysOnTop: true,
    window: { display: '5', bounds: { 5: { x: 10, y: 20, width: 800, height: 500 } } } });
  assert.equal(viewer.tank(), tank, 'the viewer\'s window is the same');
  assert.deepEqual([last(viewer).options, last(viewer).save], [{ alwaysOnTop: true, borderless: false, noFocus: tank.options.focusable === false }, save],
    'and its panel says what it does');
  assert.deepEqual([last(scr).options, last(scr).save.account], [{ alwaysOnTop: false, borderless: false, noFocus: true }, 'SECOND']);
  viewer.trays[0].pick('Quit');
  scr.panel().close();
  const again = setUp({ time, memory });
  await again.start();
  const { focusable, alwaysOnTop: onTop } = again.tank().options;
  assert.deepEqual([focusable, onTop, again.tank().bounds], [false, true, { x: 10, y: 20, width: 800, height: 500 }]);
});

test('a change that could not be stored is kept, and stored with the next one, within a minute, or on quitting', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  t.memory.fail('renameSync', 'EPERM'); // as a virus scanner that holds the file for a moment
  assert.equal(await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true), true);
  t.memory.fail('renameSync', null);
  assert.equal(await t.ask(t.panel(), 'setOption', 'borderless', true), true);
  assert.equal(t.tank().onTop, true);
  assert.deepEqual([t.settingsNow().alwaysOnTop, t.settingsNow().borderless], [true, true]);
  t.memory.fail('renameSync', 'EPERM');
  await t.ask(t.panel(), 'setOption', 'borderless', false);
  t.memory.fail('renameSync', null);
  await t.time.advance(60000); // Windows ends the app with no word to it at a shutdown, so it does not wait for quitting
  assert.equal(t.settingsNow().borderless, false);
  t.memory.fail('renameSync', 'EPERM');
  await t.ask(t.panel(), 'setOption', 'noFocus', true);
  t.memory.fail('renameSync', null);
  t.trays[0].pick('Quit');
  assert.equal(t.settingsNow().noFocus, true);
});

test('however many changes could not be stored, they are tried again once a minute; and quitting still quits, with no timer left', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  const timers = t.time.pending();
  t.memory.fail('renameSync', 'EPERM');
  for (const value of [true, false, true]) await t.ask(t.panel(), 'setOption', 'alwaysOnTop', value);
  assert.equal(t.time.pending(), timers + 1);
  const said = () => t.warnings.filter((w) => /settings\.json/.test(w)).length;
  const before = said();
  await t.time.advance(180000);
  assert.equal(said(), before + 3);
  t.trays[0].pick('Quit');
  await t.time.settle();
  assert.deepEqual([t.app.hasQuit, t.alive(), t.time.pending()], [true, [], 0]);
});

test('a place stored late is still that of the display the window was on, though it has been unplugged since', async () => {
  const right = { x: 100, y: 100, width: 800, height: 500 };
  const left = { x: -2000, y: 400, width: 800, height: 500 };
  const t = setUp({ settings: { window: { display: '5', bounds: { 5: right } } } });
  await t.start();
  t.memory.fail('renameSync', 'EPERM');
  t.tank().setBounds(left);
  await t.time.advance(1000);
  t.memory.fail('renameSync', null);
  t.electron.screen.displays = t.electron.screen.displays.filter((d) => d.id === 5);
  await t.time.advance(60000);
  assert.deepEqual(t.settingsNow().window, { display: '1', bounds: { 1: left, 5: right } });
});

test('a lock that cannot be closed is reported, and the change it was for is stored and not made again', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  await t.load(t.panel());
  const { openSync, closeSync } = t.memory.fs;
  let lock = null;
  t.memory.fs.openSync = (name, ...args) => { const fd = openSync(name, ...args); if (name === LOCK) lock = fd; return fd; };
  t.memory.fs.closeSync = (fd) => { closeSync(fd); if (fd === lock) throw new Error('EIO: closeSync'); };
  assert.equal(await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true), true);
  assert.deepEqual([t.settingsNow().alwaysOnTop, t.sentTo(t.panel(), 'aaq:status').at(-1).settingsPending], [true, false]);
  t.memory.put(`${HOME}\\settings.json`, JSON.stringify({ ...t.settingsNow(), alwaysOnTop: false }));
  await t.time.advance(60000);
  assert.equal(t.settingsNow().alwaysOnTop, false, 'another copy changed it since');
  assert.deepEqual(t.warnings, ['settings.lock could not be closed: EIO: closeSync']);
});

test('a late word from a window that was replaced does not lose the new one', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  const first = t.tank();
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  const second = t.tank();
  first.emit('closed');
  first.emit('move');
  t.trays[0].pick('Show tank');
  assert.equal(t.tank(), second);
  assert.equal(t.windows.length, 3, 'the first tank, the panel and the second tank');
  second.close();
  assert.equal(second.isVisible(), false, 'it still hides to the tray');
});

test('the tank page gets the snapshot and { state } when it loads, and again at every change', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  await t.start();
  const win = t.tank();
  await t.load(win);
  assert.deepEqual(t.sentTo(win, 'aaq:snapshot'), [null]);
  assert.deepEqual(t.sentTo(win, 'aaq:status'), [{ state: null, battery: false, ...REEF }]);
  await t.time.advance(1500);
  assert.deepEqual(t.sentTo(win, 'aaq:snapshot').slice(1), [payloadOf(7)]);
  assert.deepEqual(t.sentTo(win, 'aaq:status').at(-1), { state: 'ok', battery: false, ...REEF });
  t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(8)));
  await t.time.advance(3500);
  assert.deepEqual(t.sentTo(win, 'aaq:snapshot').at(-1), payloadOf(8));
  await t.load(win); // a page that loads again gets the latest again
  assert.deepEqual(t.sentTo(win, 'aaq:snapshot').at(-1), payloadOf(8));
  for (const status of t.sentTo(win, 'aaq:status')) assert.deepEqual(Object.keys(status), ['state', 'battery', 'look', 'lookPick'], 'the tank page is told no more than it draws');
});

test('a pinned tank can load and refresh before the first account search finishes', async () => {
  const t = setUp({ settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(4), SECOND: payloadOf(8) } });
  let release;
  t.memory.fs.promises.readdir = () => new Promise((resolve) => { release = resolve; });
  await t.start();
  await t.load(t.tank());
  await t.time.advance(1500);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1)?.seq, 4);
  t.memory.put(saveOf('FIRST'), fileOf(payloadOf(5)));
  await t.time.advance(3500);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1)?.seq, 5);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(9)));
  release(['SECOND', 'FIRST']);
  await t.time.settle();
  await t.time.advance(3500);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot').map((p) => p?.seq), [undefined, 4, 5]);
});

test('a stalled account search cannot delay battery changes or keep a timer alive after Quit', async () => {
  const t = setUp({ settings: { account: 'KEEPER' }, saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await t.load(t.tank());
  await t.time.advance(1500);
  let release;
  const held = new Promise((resolve) => { release = resolve; });
  let searching = false;
  t.memory.fs.promises.readdir = () => { searching = true; return held; };
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.equal(searching, true);
  for (const battery of [true, false]) {
    t.electron.powerMonitor.onBattery = battery;
    await t.time.advance(60000);
    assert.equal(t.sentTo(t.tank(), 'aaq:status').at(-1).battery, battery);
  }
  t.trays[0].pick('Quit');
  release(['KEEPER']);
  await t.time.settle();
  assert.equal(t.time.pending(), 0);
});

test('the tank is told when the PC runs on battery, at the start and within a minute of a change', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  t.electron.powerMonitor.onBattery = true;
  await t.start();
  await t.load(t.tank());
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status'), [{ state: null, battery: true, ...REEF }]);
  await t.time.advance(1500);
  t.electron.powerMonitor.onBattery = false;
  await t.time.advance(60000);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').slice(1), [{ state: 'ok', battery: true, ...REEF }, { state: 'ok', battery: false, ...REEF }]);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [null, payloadOf(7)], 'the fish go on where they were');
});

test('while nothing changes, nothing is sent: no search starts the watch over', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await t.load(t.tank());
  await t.time.advance(1500);
  const before = t.tank().webContents.sent.length;
  await t.time.advance(600000);
  assert.equal(t.tank().webContents.sent.length, before);
});

test('a tank made again by an option gets the snapshot too', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await t.time.advance(1500);
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  await t.load(t.tank());
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)]);
});

test('the last good copy shows before the save is read, and a new one replaces it in the companion\'s folder only', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(8) }, lastGood: { v: 1, account: 'KEEPER', payload: payloadOf(7) } });
  await t.start();
  await t.load(t.tank());
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [payloadOf(7)]);
  await t.time.advance(1500);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot').at(-1), payloadOf(8));
  assert.deepEqual(JSON.parse(t.memory.text(`${HOME}\\last-good.json`)), { v: 1, account: 'KEEPER', payload: payloadOf(8) });
  assert.ok(t.memory.changes.length > 0);
  assert.ok(t.memory.changes.every(([, p]) => p === HOME || p.startsWith(`${HOME}\\`)), JSON.stringify(t.memory.changes));
});

test('Status says that the backup of the tank on show could not be stored, until it is', async () => {
  const { panelText } = await import('../../src/renderer/status-text.js');
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, lastGood: { v: 1, account: 'KEEPER', payload: payloadOf(7) }, settings: {} });
  await t.start();
  await t.load(t.panel());
  // The save on show, the one in the backup, how Status colours it, and whether it says so.
  const now = () => {
    const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
    const { export: words, tone } = panelText(status);
    return [status.copy.seq, JSON.parse(t.memory.text(`${HOME}\\last-good.json`)).payload.seq, tone, /could not be stored yet/.test(words)];
  };
  const drafts = () => t.memory.list().filter((file) => file.endsWith('.tmp')).length;
  assert.deepEqual(now(), [7, 7, 'info', false]);
  t.memory.fail('renameSync', 'EPERM'); // as a program that holds last-good.json
  await t.time.advance(1500);
  assert.deepEqual([now(), drafts()], [[8, 7, 'warn', true], 1]);
  await t.time.advance(60000);
  assert.equal(t.warnings.filter((w) => /EPERM/.test(w)).length, 1, t.warnings.join('; '));
  t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(9)));
  await t.time.advance(3500);
  assert.deepEqual([now(), drafts()], [[9, 7, 'warn', true], 1]);
  t.memory.fail('renameSync', null);
  await t.time.advance(2000);
  assert.deepEqual([now(), drafts()], [[9, 9, 'info', false], 0]);
});

const backupIn = (memory) => JSON.parse(memory.text(`${HOME}\\last-good.json`));

test('two copies on one account: the one that could not store save 8 does not put it over the save 9 that the other stored', async () => {
  const time = createTime(1000000);
  const viewer = setUp({ time, saves: { KEEPER: payloadOf(8) }, lastGood: { v: 1, account: 'KEEPER', payload: payloadOf(7) } });
  const { memory } = viewer;
  memory.fail('renameSync', 'EPERM');
  await viewer.start(); // looks at 1.5 s, 3.5 s, 5.5 s, 7.5 s and 9 s
  await time.advance(300);
  const settings = setUp({ time, memory, execPath: SCR, args: ['/c'] });
  await settings.start(); // looks at 1.8 s, 3.8 s, 5.8 s and 7.3 s
  await time.advance(5400);
  memory.put(saveOf('KEEPER'), fileOf(payloadOf(9)));
  await time.advance(200);
  memory.fail('renameSync', null);
  await time.advance(1500);
  assert.equal(backupIn(memory).payload.seq, 9, 'stored by the settings window');
  await time.advance(200);
  assert.equal(backupIn(memory).payload.seq, 9, 'after the viewer, which has not read save 9 yet, tried again');
  viewer.trays[0].pick('Quit');
  assert.equal(backupIn(memory).payload.seq, 9);
});

// What another copy left meanwhile, and whether a backup of KEEPER's save 8 that is stored late replaces it: the one that was saved later stays.
for (const [what, left, replaced] of [
  ['an older one', { v: 1, account: 'KEEPER', payload: payloadOf(7) }, true],
  ['the same one', { v: 1, account: 'KEEPER', payload: payloadOf(8), by: 'another copy' }, false],
  ['a newer one', { v: 1, account: 'KEEPER', payload: payloadOf(9) }, false],
  ['one from before a reset', { v: 1, account: 'KEEPER', payload: payloadOf(500, 1794000000) }, true],
  ['one from after a reset, whose number is lower', { v: 1, account: 'KEEPER', payload: payloadOf(1, 1796000000) }, false],
  ['one with the same number from before a reset', { v: 1, account: 'KEEPER', payload: payloadOf(8, 1794000000) }, true],
  ['one from after a reset in the same second', { v: 1, account: 'KEEPER', payload: payloadOf(1, payloadOf(8).savedAt) }, false],
  ['a newer one under the same name in small letters, which is the same folder', { v: 1, account: 'keeper', payload: payloadOf(9) }, false],
  ['one of another account', { v: 1, account: 'SECOND', payload: payloadOf(9) }, true],
  ['a damaged one', '{"v":1,"account":"KEEPER","payl', true],
  ['none', null, true],
]) {
  test(`a backup that is stored late ${replaced ? 'takes the place of' : 'leaves'} ${what}, and Status takes its warning back`, async () => {
    const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, settings: {} });
    const file = `${HOME}\\last-good.json`;
    t.memory.fail('renameSync', 'EPERM');
    await t.start();
    await t.load(t.panel());
    await t.time.advance(1500);
    const pending = () => t.sentTo(t.panel(), 'aaq:status').at(-1).backupPending;
    assert.equal(pending(), true);
    const text = typeof left === 'string' ? left : left && JSON.stringify(left);
    if (left) t.memory.put(file, text);
    t.memory.fail('renameSync', null);
    await t.time.advance(2000);
    const stored = JSON.stringify({ v: 1, account: 'KEEPER', payload: payloadOf(8) });
    assert.deepEqual([t.memory.text(file).trim(), pending()], [replaced ? stored : text, false]);
  });
}

test('a last-good.json that another program holds for a moment at the start is read before anything shows: its later tank stays over a restored older save', async () => {
  for (const code of ['EBUSY', 'EPERM', 'EACCES']) {
    const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, lastGood: { v: 1, account: 'KEEPER', payload: payloadOf(9) }, settings: {} });
    t.memory.fail('readFileSync', code, `${HOME}\\last-good.json`);
    await t.start();
    await t.time.advance(250);
    assert.deepEqual(t.windows, [], 'it does not show a tank that it may have to take back');
    t.memory.fail('readFileSync', null);
    await t.time.advance(100);
    await t.load(t.panel());
    await t.load(t.tank());
    await t.time.advance(8000);
    const { stale, copy, backupPending } = t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.deepEqual([seqsOf(t), stale, copy.seq, backupPending, backupIn(t.memory).payload.seq, t.warnings], [[9], true, 9, false, 9, []], code);
  }
});

test('a last-good.json that stays unreadable keeps the app waiting for less than half a second, and then the save shows', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(8) }, lastGood: { v: 1, account: 'KEEPER', payload: payloadOf(7) }, settings: {} });
  t.memory.fail('readFileSync', 'EBUSY', `${HOME}\\last-good.json`);
  await t.start();
  await t.time.advance(499);
  await t.load(t.tank());
  await t.time.advance(4000);
  assert.deepEqual(seqsOf(t), [null, 8]);
  assert.equal(t.warnings.filter((text) => text.startsWith('last-good.json could not be read: ')).length, 1);
});

test('a tank page that cannot be told anything keeps no news of a save from Status', async () => {
  for (const refuses of [false, true]) {
    const t = setUp({ args: ['--status'], settings: {} });
    await t.start();
    await t.load(t.panel());
    await t.load(t.tank());
    await t.time.advance(2000);
    const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.equal(status().state, 'missing');
    t.tank().webContents.send = () => { throw new Error('the page is gone'); };
    if (refuses) t.memory.fail('renameSync', 'EPERM');
    t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(8)));
    await t.time.advance(6000);
    assert.deepEqual([status().state, status().copy?.seq, status().backupPending], ['ok', 8, refuses]);
    assert.ok(t.warnings.some((text) => text.includes('the page is gone')));
  }
});

test('a backup that is not stored, because the older one went away while it was written, is not taken for stored', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, lastGood: { v: 1, account: 'KEEPER', payload: payloadOf(7) }, settings: {} });
  await t.start();
  await t.load(t.panel());
  const file = `${HOME}\\last-good.json`;
  const { fsyncSync } = t.memory.fs;
  t.memory.fs.fsyncSync = (fd) => { fsyncSync(fd); t.memory.remove(file); };
  await t.time.advance(1500);
  t.memory.fs.fsyncSync = fsyncSync;
  const pending = () => t.sentTo(t.panel(), 'aaq:status').at(-1).backupPending;
  assert.deepEqual([t.memory.text(file), pending()], [null, true]);
  await t.time.advance(2000);
  assert.deepEqual([backupIn(t.memory).payload.seq, pending()], [8, false]);
});

test('in Newest save a backup that could not be stored is stored later, though its save has gone, and else on Quit', async () => {
  for (const quit of [false, true]) {
    const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, settings: {} });
    await t.start();
    await t.load(t.panel());
    t.memory.fail('renameSync', 'EPERM');
    await t.time.advance(1500);
    t.memory.remove(saveOf('KEEPER'));
    await t.time.advance(120000);
    const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.deepEqual([status().save, status().copy.seq, status().backupPending, t.memory.text(`${HOME}\\last-good.json`)], [null, 8, true, null]);
    t.memory.fail('renameSync', null);
    if (quit) t.trays[0].pick('Quit');
    else await t.time.advance(2000);
    assert.equal(backupIn(t.memory).payload.seq, 8);
    if (!quit) assert.equal(status().backupPending, false);
    if (!quit) t.trays[0].pick('Quit');
    await t.time.settle();
    assert.equal(t.time.pending(), 0);
  }
});

test('a backup that finds another copy at the files waits for the next look, and Status speaks of it only when that fails too', async () => {
  for (const looks of [1, 2]) {
    const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, settings: {} });
    await t.start();
    await t.load(t.panel());
    t.memory.fail('openSync', 'EBUSY', LOCK); // as Windows answers while the other one has it
    await t.time.advance(1500 + 2000 * (looks - 1));
    assert.equal(t.memory.text(`${HOME}\\last-good.json`), null);
    const said = () => t.sentTo(t.panel(), 'aaq:status').some((status) => status.backupPending);
    assert.equal(said(), looks === 2);
    t.memory.fail('openSync', null);
    await t.time.advance(2000);
    assert.deepEqual([backupIn(t.memory).payload.seq, said(), t.sentTo(t.panel(), 'aaq:status').at(-1).backupPending], [8, looks === 2, false]);
  }
});

test('a last-good.json that is damaged, or not a tank, is ignored', async () => {
  for (const lastGood of ['{', '[]', { v: 2, account: 'KEEPER', payload: payloadOf(7) }, { v: 1, account: 7, payload: payloadOf(7) },
    { v: 1, account: 'KEEPER', payload: { ...payloadOf(7), residents: 'none' } }, { v: 1, account: 'KEEPER' }]) {
    const t = setUp({ lastGood });
    await t.start();
    await t.load(t.tank());
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [null], JSON.stringify(lastGood));
  }
});

test('a torn save never blanks the tank, in this run or the next', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await t.load(t.tank());
  await t.time.advance(1500);
  t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(8)).slice(0, -40));
  await t.time.advance(20000);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot').at(-1), payloadOf(7));
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state: 'torn', battery: false, ...REEF });
  const again = setUp({ lastGood: t.memory.text(`${HOME}\\last-good.json`) });
  again.memory.put(saveOf('KEEPER'), t.memory.text(saveOf('KEEPER')));
  await again.start();
  await again.load(again.tank());
  await again.time.advance(20000);
  assert.deepEqual(again.sentTo(again.tank(), 'aaq:snapshot'), [payloadOf(7)]);
  assert.deepEqual(again.sentTo(again.tank(), 'aaq:status').at(-1), { state: 'torn', battery: false, ...REEF });
});

// The seq of every tank the page was told to show; null where it was told that there is none.
const seqsOf = (t) => t.sentTo(t.tank(), 'aaq:snapshot').map((payload) => payload && payload.seq);

test('with several accounts the newest save shows, until the player picks one; the pick is kept', async () => {
  const t = setUp({ args: ['--status'], saves: { FIRST: payloadOf(500) } });
  await t.time.advance(1000);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.start();
  await t.load(t.tank());
  await t.time.advance(1500);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1).seq, 3);
  assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('FIRST')), true);
  assert.deepEqual(seqsOf(t), [null, 3], 'the tank on show stays until the picked save has been read');
  await t.time.advance(1500);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1).seq, 500);
  assert.equal(t.settingsNow().account, 'FIRST');
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(4)));
  await t.time.advance(120000);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1).seq, 500, 'a pick holds, however new the other save');
  assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('THIRD')), false);
  assert.equal(await t.ask(t.panel(), 'chooseSave', 'C:\\Windows\\win.ini'), false);
  assert.equal(t.settingsNow().account, 'FIRST');
});

const lastStatus = (t) => t.sentTo(t.panel(), 'aaq:status').at(-1);

// From here on nothing can look up or read FIRST's save.
function denyFirst(t) {
  const fs = t.memory.fs.promises;
  for (const call of ['stat', 'readFile']) {
    const real = fs[call];
    fs[call] = async (file, ...rest) => {
      if (file === saveOf('FIRST')) throw Object.assign(new Error('denied'), { code: 'EACCES' });
      return real(file, ...rest);
    };
  }
}

// FIRST is picked and its tank is on show. SECOND saved later. THIRD comes last in a listing, and nothing watches it.
async function pickFirst(options = {}) {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500), SECOND: payloadOf(2), THIRD: payloadOf(1) }, ...options });
  await t.time.advance(1000);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.start();
  await t.load(t.tank());
  await t.load(t.panel());
  await t.time.advance(1500);
  return t;
}

// From here on a listing looks up the other saves when it starts, stops at THIRD's, which must be the last, and ends when the test lets it
// go: held[0]() for the first. goOn() leaves the listings that start after it alone.
function holdListings(t) {
  const fs = t.memory.fs.promises;
  const { stat } = fs;
  const held = [];
  fs.stat = async (file) => {
    const seen = await stat(file);
    if (file === saveOf('THIRD')) await new Promise((resolve) => { held.push(resolve); });
    return seen;
  };
  return { held, goOn() { fs.stat = stat; } };
}

async function openStatusAgain(t) {
  t.panel().close();
  t.trays[0].pick('Status');
  await t.load(t.panel());
}

const chosen = (t) => [lastStatus(t).pinned, lastStatus(t).save?.account ?? null];
const listed = (t) => lastStatus(t).saves.map((s) => s.account);

for (const later of ['Status opened again', 'Newest save chosen']) {
  test('only the latest listing counts: an older one that ends last changes nothing, not even when the next one starts; ' + later, async () => {
    const t = await pickFirst(later === 'Newest save chosen' ? {} : { settings: undefined });
    const { held, goOn } = holdListings(t);
    await t.time.advance(60000); // the listing of every minute: it sees that SECOND saved last
    assert.equal(held.length, 1);
    goOn();
    t.memory.put(saveOf('FIRST'), fileOf(payloadOf(501)));
    if (later === 'Newest save chosen') assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
    else await openStatusAgain(t);
    await t.time.settle();
    const at = t.memory.listings.at(-1);
    const right = [[false, 'FIRST'], ['FIRST', 'SECOND', 'THIRD']];
    assert.deepEqual([chosen(t), listed(t)], right);
    await t.time.advance(5000);
    held[0]();
    await t.time.settle();
    assert.deepEqual([chosen(t), listed(t)], right);
    await t.time.advance(56000);
    assert.deepEqual(t.memory.listings.filter((when) => when > at).map((when) => when - at), [60000]);
  });
}

test('Newest save is stored at once, and the tank goes on as it is until the listing asked for is in', async () => {
  const t = await pickFirst();
  const { held } = holdListings(t);
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  assert.deepEqual([t.settingsNow().account, chosen(t), listed(t)], [null, [false, 'FIRST'], ['SECOND', 'FIRST', 'THIRD']]);
  t.memory.put(saveOf('FIRST'), fileOf(payloadOf(501)));
  await t.time.advance(1000);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(4)));
  await t.time.advance(120000);
  assert.equal(held.length, 2, 'the listing of every minute hangs too');
  assert.deepEqual([chosen(t), seqsOf(t)], [[false, 'FIRST'], [null, 500, 501]]);
  held[1]();
  await t.time.advance(1500);
  assert.deepEqual([chosen(t), seqsOf(t)], [[false, 'SECOND'], [null, 500, 501, 4]]);
});

test('a slow listing after Newest save costs no backup: a save that is not the newest after all is not read', async () => {
  for (const ms of [0, 1700]) {
    // The backup of FIRST is newer than its file.
    const t = await pickFirst({ saves: { FIRST: payloadOf(499) }, lastGood: { v: 1, account: 'FIRST', payload: payloadOf(500) } });
    assert.deepEqual(listed(t), ['SECOND', 'FIRST']);
    t.memory.put(saveOf('FIRST'), fileOf(payloadOf(499)));
    const fs = t.memory.fs.promises;
    const { readdir } = fs;
    fs.readdir = async (p) => { const names = await readdir(p); await new Promise((resolve) => { t.time.timers.setTimeout(resolve, ms); }); return names; };
    assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
    await t.time.advance(130000);
    const { account, payload } = JSON.parse(t.memory.text(`${HOME}\\last-good.json`));
    assert.deepEqual([account, payload.seq, chosen(t), seqsOf(t)], ['FIRST', 500, [false, 'FIRST'], [500]], `${ms} ms`);
  }
});

test('picking the account that is already followed pins it: Status says so at once, and a later save of another account changes nothing', async () => {
  const t = setUp({ args: ['--status'], saves: { SECOND: payloadOf(3) } });
  await t.time.advance(1000);
  t.memory.put(saveOf('FIRST'), fileOf(payloadOf(500)));
  await t.start();
  await t.load(t.tank());
  await t.load(t.panel());
  await t.time.advance(1500);
  assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account], [false, 'FIRST']);
  assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('FIRST')), true);
  assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account, t.settingsNow().account], [true, 'FIRST', 'FIRST']);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(4)));
  await t.time.advance(120000);
  assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account], [true, 'FIRST']);
  assert.deepEqual(seqsOf(t), [null, 500]);
});

test('a lone picked account whose save disappears stays picked and keeps its tank until the player chooses Newest save, after a restart too', async () => {
  const { panelText } = await import('../../src/renderer/status-text.js');
  let t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500) } });
  const start = async () => {
    await t.start();
    await t.load(t.tank());
    await t.load(t.panel());
    await t.time.advance(1500);
  };
  const restart = async () => {
    t.trays[0].pick('Quit');
    t = setUp({ args: ['--status'], time: t.time, memory: t.memory });
    await start();
  };
  // What is on show, what Status says of the choice, and the picker's entries with their marks.
  const now = () => {
    const { pinned, save } = lastStatus(t);
    return [seqsOf(t), pinned, save.account, panelText(lastStatus(t)).accounts.map(({ name, chosen }) => (chosen ? `*${name}` : name))];
  };
  await start();
  t.memory.remove(saveOf('FIRST'));
  await t.time.advance(120000);
  assert.deepEqual(now(), [[null, 500], true, 'FIRST', ['Newest save', '*FIRST']]);
  await restart();
  await t.time.advance(120000);
  assert.deepEqual(now(), [[500], true, 'FIRST', ['Newest save', '*FIRST']]);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.time.advance(60000);
  assert.deepEqual(now(), [[500], true, 'FIRST', ['Newest save', '*FIRST', 'SECOND']]);

  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  assert.equal(t.settingsNow().account, null);
  await t.time.settle();
  assert.deepEqual(now(), [[500], false, 'SECOND', []], 'the tank stays until the other save has been read');
  await t.time.advance(1500);
  assert.deepEqual(now(), [[500, 3], false, 'SECOND', []]);
  await restart();
  assert.deepEqual(now(), [[3], false, 'SECOND', []]);
});

test('choosing Newest save lists the folders again, so a save made since the last listing is followed at once', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500) } });
  await t.time.advance(1000);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.start();
  await t.load(t.tank());
  await t.load(t.panel());
  await t.time.advance(1500);
  t.memory.put(saveOf('THIRD'), fileOf(payloadOf(8)));
  assert.deepEqual(lastStatus(t).saves.map((s) => s.account), ['SECOND', 'FIRST'], 'not listed yet');
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  await t.time.settle();
  assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account, lastStatus(t).saves.map((s) => s.account)],
    [false, 'THIRD', ['THIRD', 'SECOND', 'FIRST']]);
  await t.time.advance(1500);
  assert.deepEqual(seqsOf(t), [null, 500, 8]);
});

for (const seen of [true, false]) {
  test('choosing Newest save leaves a picked account whose save cannot be opened, ' + (seen ? 'as the last listing saw' : 'though the last listing still had it'), async () => {
    const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { SECOND: payloadOf(3) } });
    await t.time.advance(1000);
    t.memory.put(saveOf('FIRST'), fileOf(payloadOf(500)));
    await t.start();
    await t.load(t.tank());
    await t.load(t.panel());
    await t.time.advance(1500);
    denyFirst(t);
    if (seen) await t.time.advance(60000);
    assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account, lastStatus(t).saves.map((s) => s.account)],
      [true, 'FIRST', seen ? ['SECOND'] : ['FIRST', 'SECOND']]);
    assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
    await t.time.settle();
    assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account], [false, 'SECOND']);
    await t.time.advance(60000);
    assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account, seqsOf(t)], [false, 'SECOND', [null, 500, 3]]);
  });
}

const NOT_LISTED = {
  'the folder cannot be listed any more': { fails: (t) => t.memory.fail('readdir', 'EACCES'), at: 1500 },
  'the folder could not be listed since the start': { fails: (t) => t.memory.fail('readdir', 'EACCES'), at: 1500, fromStart: true },
  'the folder could not be listed since the start, and the save has not been read yet': { fails: (t) => t.memory.fail('readdir', 'EACCES'), at: 1499, fromStart: true },
  'the only save cannot be looked up at that moment': { fails: denyFirst, at: 1500, alone: true },
};
for (const [problem, { fails, at, fromStart, alone }] of Object.entries(NOT_LISTED)) {
  test('a listing that finds no save does not end the watch of a picked save that reads well: ' + problem, async () => {
    const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500) } });
    await t.time.advance(1000);
    if (!alone) t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
    const { stat, readFile } = t.memory.fs.promises;
    if (fromStart) fails(t);
    await t.start();
    await t.load(t.tank());
    await t.load(t.panel());
    await t.time.advance(at);
    if (!fromStart) fails(t);
    assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
    await t.time.settle();
    assert.deepEqual([chosen(t), listed(t)], [[false, 'FIRST'], []]);
    if (alone) Object.assign(t.memory.fs.promises, { stat, readFile });
    await t.time.advance(1500);
    t.memory.put(saveOf('FIRST'), fileOf(payloadOf(501)));
    await t.time.advance(3500);
    assert.deepEqual([chosen(t), seqsOf(t)], [[false, 'FIRST'], [null, 500, 501]]);
    t.memory.fail('readdir', null);
    t.memory.put(saveOf('SECOND'), fileOf(payloadOf(4)));
    await t.time.advance(60000);
    assert.deepEqual([chosen(t), seqsOf(t)], [[false, 'SECOND'], [null, 500, 501, 4]]);
  });
}

test('picking an account goes to its save at once, also when the last listing failed', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500), SECOND: payloadOf(3) } });
  t.memory.fail('readdir', 'EACCES');
  await t.start();
  await t.load(t.panel());
  await t.time.advance(1500);
  t.memory.fail('readdir', null);
  assert.deepEqual([lastStatus(t).saves, lastStatus(t).save.account], [[], 'FIRST']);
  assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('SECOND')), true);
  assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account], [true, 'SECOND']);
});

test('choosing Newest save lets go of a lone picked save that is missing, and finds the next one within seconds', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' } });
  await t.start();
  await t.load(t.panel());
  await t.time.advance(10000);
  assert.deepEqual([chosen(t), listed(t), lastStatus(t).state], [[true, 'FIRST'], [], 'missing']);
  // The folder is there, and FIRST's save is not in it.
  t.memory.put(`${WOW}\\WTF\\Account\\FIRST\\SavedVariables\\Another.lua`, '');
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  await t.time.settle();
  assert.deepEqual([chosen(t), lastStatus(t).state], [[false, null], 'missing']);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.time.advance(2000);
  assert.deepEqual(chosen(t), [false, 'SECOND']);
});

test('a lone picked save that cannot be opened is watched on after Newest save, until there is another to go to', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500) } });
  denyFirst(t);
  await t.start();
  await t.load(t.panel());
  await t.time.advance(10000);
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  await t.time.advance(180000);
  assert.deepEqual([chosen(t), listed(t), lastStatus(t).state], [[false, 'FIRST'], [], 'unreadable']);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.time.advance(60000);
  assert.deepEqual(chosen(t), [false, 'SECOND']);
});

test('once a listing has followed the newest save, one that cannot be looked up is held as before', async () => {
  for (const newest of ['FIRST', 'SECOND']) { // the save that was picked, or another
    const t = await pickFirst(newest === 'FIRST' ? {} : { settings: { account: 'THIRD' } });
    t.memory.put(saveOf('FIRST'), fileOf(payloadOf(501)));
    assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
    await t.time.settle();
    assert.deepEqual(chosen(t), [false, 'FIRST']);
    denyFirst(t);
    await t.time.advance(120000);
    assert.deepEqual([chosen(t), listed(t)], [[false, 'FIRST'], ['SECOND', 'THIRD']], newest);
  }
});

test('after Quit, Newest save is refused and changes nothing; no timer is left, also when Quit comes during the listing after a choice', async () => {
  for (const early of [true, false]) {
    const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(500), SECOND: payloadOf(3) } });
    await t.start();
    await t.load(t.panel());
    const panel = t.panel();
    const { listings } = t.memory;
    let release;
    t.memory.fs.promises.readdir = () => { listings.push('held'); return new Promise((resolve) => { release = resolve; }); };
    if (!early) assert.equal(await t.ask(panel, 'chooseSave', null), true);
    assert.equal(listings.filter((at) => at === 'held').length, early ? 0 : 1);
    t.trays[0].pick('Quit');
    release?.(['FIRST', 'SECOND']);
    await t.time.settle();
    assert.equal(await t.ask(panel, 'chooseSave', null), false);
    await t.time.settle();
    assert.equal(listings.filter((at) => at === 'held').length, early ? 0 : 1, 'a refused choice lists nothing');
    assert.equal(t.settingsNow().account, early ? 'FIRST' : null);
    assert.equal(t.time.pending(), 0);
  }
});

test('a pick made while the listing after Newest save is under way goes to its save at once, and holds', async () => {
  const t = await pickFirst();
  const { held, goOn } = holdListings(t);
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  await t.time.settle();
  goOn();
  assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('THIRD')), true);
  assert.deepEqual(chosen(t), [true, 'THIRD']);
  held[0]();
  await t.time.advance(120000);
  assert.deepEqual([chosen(t), t.settingsNow().account], [[true, 'THIRD'], 'THIRD']);
});

// Newest save, an account, and Newest save again: listing 0, the pick's own lookup 1 and listing 2.
for (const account of ['FIRST', 'SECOND']) {
  for (const order of ['0 1 2', '0 2 1', '1 0 2', '1 2 0', '2 0 1', '2 1 0', 'picked, 0 2', 'picked, 2 0']) {
    test(`Newest save, ${account} and Newest save again follow what the last listing found, whichever ends first: ${order}`, async () => {
      const t = await pickFirst();
      const { held, goOn } = holdListings(t);
      const answers = [t.ask(t.panel(), 'chooseSave', null)]; // its listing sees that SECOND saved last
      await t.time.settle();
      answers.push(t.ask(t.panel(), 'chooseSave', saveOf(account)));
      await t.time.settle();
      if (order.startsWith('picked')) {
        held[1]();
        await t.time.settle();
        assert.deepEqual(chosen(t), [true, account]);
      }
      t.memory.put(saveOf('FIRST'), fileOf(payloadOf(501)));
      answers.push(t.ask(t.panel(), 'chooseSave', null));
      await t.time.settle();
      assert.equal(held.length, 3);
      const before = chosen(t);
      goOn();
      let ended = false;
      for (const i of order.match(/\d/g)) {
        held[i]();
        await t.time.settle();
        ended ||= i === '2';
        assert.deepEqual(chosen(t), ended ? [false, 'FIRST'] : before);
      }
      await t.time.advance(120000);
      assert.deepEqual([chosen(t), listed(t), t.settingsNow().account], [[false, 'FIRST'], ['FIRST', 'SECOND', 'THIRD'], null]);
      assert.deepEqual(await Promise.all(answers), [true, true, true]);
    });
  }
}

test('an old listing that still saw the former pick does not bring it back once it cannot be opened', async () => {
  const t = await pickFirst();
  t.memory.put(saveOf('FIRST'), fileOf(payloadOf(501)));
  const { held, goOn } = holdListings(t);
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true); // its listing has seen FIRST, and hangs
  await t.time.settle();
  goOn();
  assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('FIRST')), true);
  denyFirst(t);
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  await t.time.settle();
  assert.deepEqual(chosen(t), [false, 'SECOND']);
  held[0]();
  await t.time.settle();
  assert.deepEqual([chosen(t), listed(t)], [[false, 'SECOND'], ['SECOND', 'THIRD']]);
  await t.time.advance(300000);
  assert.deepEqual(chosen(t), [false, 'SECOND']);
});

test('when Status is opened again during the listing after Newest save, its own listing does for the choice too', async () => {
  const t = await pickFirst();
  const { held } = holdListings(t);
  denyFirst(t);
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  await openStatusAgain(t);
  assert.equal(held.length, 2);
  held[0]();
  await t.time.settle();
  assert.deepEqual(chosen(t), [false, 'FIRST']);
  held[1]();
  await t.time.settle();
  assert.deepEqual(chosen(t), [false, 'SECOND']);
});

test('Newest save works while the first listing of a start hangs, which then changes nothing', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(499), SECOND: payloadOf(3), THIRD: payloadOf(1) } });
  await t.time.advance(1000);
  t.memory.put(saveOf('FIRST'), fileOf(payloadOf(500)));
  const { held, goOn } = holdListings(t);
  await t.start();
  await t.load(t.panel());
  assert.equal(held.length, 1);
  goOn();
  await t.time.advance(1000);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(4)));
  assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
  await t.time.settle();
  const timers = t.time.pending();
  held[0]();
  await t.time.settle();
  assert.deepEqual([chosen(t), listed(t), t.time.pending()], [[false, 'SECOND'], ['SECOND', 'FIRST', 'THIRD'], timers]);
});

for (const order of ['Quit 0 1', 'Quit 1 0', '0 Quit 1', '1 Quit 0']) {
  test('Quit leaves no timer when two listings are under way, whichever ends first: ' + order, async () => {
    const t = await pickFirst();
    const { held } = holdListings(t);
    await t.time.advance(60000); // the listing of every minute
    assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
    await t.time.settle();
    assert.equal(held.length, 2);
    for (const step of order.split(' ')) {
      if (step === 'Quit') t.trays[0].pick('Quit');
      else held[step]();
      await t.time.settle();
    }
    assert.deepEqual([t.time.pending(), t.settingsNow().account], [0, null]);
  });
}

test('with settings that cannot be read, choosing Newest save holds for the session and the file stays untouched', async () => {
  for (const since of ['launch', 'later']) {
    const t = setUp({ args: ['--status'], settings: since === 'launch' ? '{' : { account: 'FIRST' }, saves: { FIRST: payloadOf(500), SECOND: payloadOf(3) } });
    const file = `${HOME}\\settings.json`;
    await t.start();
    await t.load(t.panel());
    if (since === 'launch') assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('FIRST')), true);
    else t.memory.put(file, '{"v":2,"account":"FIRST"}');
    const before = t.memory.text(file);
    assert.deepEqual([lastStatus(t).pinned, lastStatus(t).save.account], [true, 'FIRST'], since);
    await t.time.advance(1000);
    t.memory.put(saveOf('SECOND'), fileOf(payloadOf(4)));
    assert.equal(await t.ask(t.panel(), 'chooseSave', null), true);
    await t.time.advance(120000);
    const { settingsReadOnly, settingsPending, pinned, save } = lastStatus(t);
    assert.deepEqual([settingsReadOnly, settingsPending, pinned, save.account], [true, false, false, 'SECOND'], since);
    t.trays[0].pick('Quit');
    assert.equal(t.memory.text(file), before);
  }
});

test('a save that has gone since the panel offered it is refused', async () => {
  const t = setUp({ args: ['--status'], saves: { FIRST: payloadOf(500), SECOND: payloadOf(3) } });
  await t.start();
  t.memory.remove(saveOf('SECOND'));
  assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('SECOND')), false);
  assert.equal(t.settingsNow().account, null);
});

test('without a pick, the tank follows the account that saved last', async () => {
  const t = setUp({ saves: { FIRST: payloadOf(500) } });
  await t.start();
  await t.load(t.tank());
  await t.time.advance(1500);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.time.advance(60000 + 1500);
  assert.deepEqual(seqsOf(t), [null, 500, 3], 'the first tank stays until the second save has been read');
});

test('a newer save of another account that does not read leaves the last good tank on show, after a restart too; Status names its account', async () => {
  const t = setUp({ args: ['--status'], saves: { FIRST: payloadOf(500) } });
  const sees = (app, seqs, status) => {
    assert.deepEqual(seqsOf(app), seqs);
    const { copy, save, state } = app.sentTo(app.panel(), 'aaq:status').at(-1);
    assert.deepEqual([copy.account, copy.seq, save.account, state], status);
    assert.deepEqual(JSON.parse(t.memory.text(`${HOME}\\last-good.json`)), { v: 1, account: 'FIRST', payload: payloadOf(status[1]) });
  };
  await t.start();
  await t.load(t.tank());
  await t.load(t.panel());
  await t.time.advance(1500);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)).slice(0, -40));
  await t.time.advance(60000 + 1500 + 5000);
  sees(t, [null, 500], ['FIRST', 500, 'SECOND', 'torn']);
  t.trays[0].pick('Quit');

  const again = setUp({ args: ['--status'], time: t.time, memory: t.memory });
  await again.start();
  await again.load(again.tank());
  await again.load(again.panel());
  await again.time.advance(1500 + 5000);
  sees(again, [500], ['FIRST', 500, 'SECOND', 'torn']);
  t.memory.put(saveOf('FIRST'), fileOf(payloadOf(501)));
  await again.time.advance(60000 + 1500);
  sees(again, [500, 501], ['FIRST', 501, 'FIRST', 'ok']);
});

test('one account under two spellings is one in Status: no other account is named, and it is in the picker once', async () => {
  const { panelText } = await import('../../src/renderer/status-text.js');
  for (const [account, copied, asOf, names] of [
    ['keeper', 'Keeper', /\(save 7\)$/, ['Newest save', 'KEEPER', 'FIRST']], // the pick, the backup and the folder, each its own way
    [null, 'keeper', /\(save 7\)$/, ['Newest save', 'KEEPER', 'FIRST']],
    ['keepers', 'keeper', /\(save 7\), from account keeper$/, ['Newest save', 'keepers', 'KEEPER', 'FIRST']], // more than case: two accounts
  ]) {
    const t = setUp({ args: ['--status'], settings: { account }, lastGood: { v: 1, account: copied, payload: payloadOf(7) } });
    t.memory.put(saveOf('FIRST'), fileOf(payloadOf(1)));
    await t.time.advance(1000);
    t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(6)));
    await t.start();
    await t.load(t.panel());
    await t.time.advance(1500);
    const text = panelText(t.sentTo(t.panel(), 'aaq:status').at(-1));
    assert.match(text.asOf, asOf, copied);
    assert.deepEqual([text.accounts.map(({ name }) => name), text.accounts.filter(({ chosen }) => chosen).map(({ name }) => name)],
      [names, [account === null ? 'Newest save' : names[1]]], `${account}`);
  }
});

test('a start shows the last good tank at once, whoever\'s it is, and the save to show 1.5 s later', async () => {
  for (const account of [null, 'SECOND']) {
    const t = setUp({ settings: { account }, saves: { FIRST: payloadOf(500) }, lastGood: { v: 1, account: 'FIRST', payload: payloadOf(500) } });
    await t.time.advance(1000);
    t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
    await t.start();
    await t.load(t.tank());
    await t.time.advance(1499);
    assert.deepEqual(seqsOf(t), [500]);
    await t.time.advance(1);
    assert.deepEqual(seqsOf(t), [500, 3]);
    assert.deepEqual(JSON.parse(t.memory.text(`${HOME}\\last-good.json`)), { v: 1, account: 'SECOND', payload: payloadOf(3) });
  }
});

test('in Newest save the tank stays when the only save goes away: then nothing is watched, and Status says whose tank it is', async () => {
  const { panelText } = await import('../../src/renderer/status-text.js');
  const t = setUp({ args: ['--status'], saves: { FIRST: payloadOf(500) } });
  await t.start();
  await t.load(t.tank());
  await t.load(t.panel());
  await t.time.advance(1500);
  t.memory.remove(saveOf('FIRST'));
  await t.time.advance(60000);
  assert.deepEqual(seqsOf(t), [null, 500]);
  const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.deepEqual([status.save, status.saves, status.state, status.copy.account], [null, [], 'missing', 'FIRST']);
  const words = panelText(status);
  assert.match(words.asOf, /^As of \d\d:\d\d \(save 500\), from account FIRST$/);
  assert.match(words.export, /^No export there now: keeping the copy from \d\d:\d\d\. Log out or \/reload with the new addon to save again\.$/);
});

test('a picked account whose save is not there yet is waited for: with no earlier copy the tank stays empty, and no other save is read instead', async () => {
  const t = setUp({ settings: { account: 'SECOND' }, saves: { FIRST: payloadOf(500) } });
  await t.start();
  await t.load(t.tank());
  t.trays[0].pick('Status');
  await t.load(t.panel());
  await t.time.advance(70000);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:snapshot'), [null]);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state: 'missing', battery: false, ...REEF });
  assert.deepEqual(t.sentTo(t.panel(), 'aaq:status').at(-1).save, { account: 'SECOND', file: saveOf('SECOND') }, 'the panel names the one it waits for');
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.time.advance(3500);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1).seq, 3);
});

test('with no save anywhere, the first one to appear is found within seconds', async () => {
  const t = setUp();
  await t.start();
  await t.load(t.tank());
  await t.time.advance(30000);
  assert.deepEqual(t.sentTo(t.tank(), 'aaq:status').at(-1), { state: 'missing', battery: false, ...REEF });
  t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(7)));
  await t.time.advance(2000 + 1500);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1).seq, 7);
});

for (const [what, saves, block] of [
  ['the account folder cannot be listed', { KEEPER: payloadOf(8) }, (t) => t.memory.fail('readdir', 'EACCES')],
  ['no save in it can be looked at', { KEEPER: payloadOf(8), SECOND: payloadOf(7) }, (t) => t.memory.fail('stat', 'EPERM')],
  ['one account has no save and the other\'s cannot be looked at', { KEEPER: payloadOf(8) }, (t) => {
    t.memory.put(saveOf('SECOND').replace('AzerothAquarium', 'Other'), '');
    t.memory.fail('stat', 'EACCES', saveOf('KEEPER'));
  }],
]) {
  test(`when ${what}, the save cannot be opened: neither page speaks of /reload, and the tank comes once Windows lets us look`, async () => {
    const { panelText } = await import('../../src/renderer/status-text.js');
    for (const lastGood of [undefined, { v: 1, account: 'KEEPER', payload: payloadOf(7) }]) {
      const t = setUp({ args: ['--status'], saves, lastGood });
      block(t);
      await t.start();
      await t.load(t.panel());
      await t.load(t.tank());
      const now = () => [t.sentTo(t.panel(), 'aaq:status').at(-1).state, t.sentTo(t.tank(), 'aaq:status').at(-1).state];
      const words = () => panelText(t.sentTo(t.panel(), 'aaq:status').at(-1)).export;
      assert.deepEqual(now(), ['unreadable', 'unreadable']);
      assert.match(words(), /^The save cannot be opened/);
      const { length } = t.sentTo(t.tank(), 'aaq:status');
      await t.time.advance(60000);
      assert.deepEqual([now(), t.sentTo(t.tank(), 'aaq:status').length], [['unreadable', 'unreadable'], length], 'said once, not at every look');
      for (const call of ['readdir', 'stat']) t.memory.fail(call, null);
      await t.time.advance(3500);
      assert.deepEqual([now(), seqsOf(t).at(-1)], [['ok', 'ok'], 8]);
    }
  });
}

test('with no save to follow, Status says at the next look whether there is none or Windows does not let us look', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  await t.load(t.panel());
  const state = () => t.sentTo(t.panel(), 'aaq:status').at(-1).state;
  assert.equal(state(), 'missing', 'no such folder');
  t.memory.fail('readdir', 'EACCES');
  await t.time.advance(2000);
  assert.equal(state(), 'unreadable');
  t.memory.fail('readdir', null);
  t.memory.put(saveOf('SECOND').replace('AzerothAquarium', 'Other'), '');
  await t.time.advance(2000);
  assert.equal(state(), 'missing', 'an account without a save');
});

test('with a save to watch, the accounts are looked for once a minute, and at once when the panel opens, by one timer', async () => {
  const t = setUp({ settings: { account: 'KEEPER' }, saves: { KEEPER: payloadOf(7) } });
  await t.start();
  const started = t.memory.listings[0];
  await t.time.advance(125000);
  assert.deepEqual(t.memory.listings.map((at) => at - started), [0, 60000, 120000]);
  const timers = t.time.pending();
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.deepEqual(t.sentTo(t.panel(), 'aaq:status').at(-1).saves.map((s) => s.account).toSorted(), ['KEEPER', 'SECOND']);
  t.panel().close();
  await t.time.settle();
  assert.equal(t.time.pending(), timers);
});

test('a WoW folder set in settings.json is the one searched', async () => {
  const t = setUp({ settings: { wowFolder: 'D:\\WoW\\_forever_' }, saves: { KEEPER: payloadOf(7) } });
  t.memory.put('D:\\WoW\\_forever_\\WTF\\Account\\OTHER\\SavedVariables\\AzerothAquarium.lua', fileOf(payloadOf(9)));
  await t.start();
  await t.load(t.tank());
  await t.time.advance(1500);
  assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1).seq, 9);
});

const TOC = '## Interface: 16001\r\n## Version: v0.1.0-beta1\r\n';

test('the status panel is told all it shows when it loads', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7) }, toc: TOC, settings: { noFocus: true } });
  await t.start();
  await t.time.advance(1500);
  await t.load(t.panel());
  assert.deepEqual(t.sentTo(t.panel(), 'aaq:status').at(-1), {
    state: 'ok',
    stale: false,
    copy: { account: 'KEEPER', savedAt: 1795000007, clockOffset: -3, seq: 7 },
    backupPending: false,
    save: { account: 'KEEPER', file: saveOf('KEEPER') },
    saves: [{ account: 'KEEPER', file: saveOf('KEEPER') }],
    pinned: false,
    wowFolder: WOW,
    settingsFile: `${HOME}\\settings.json`,
    settingsReadOnly: false,
    settingsPending: false,
    wow: true,
    addon: 'v0.1.0-beta1',
    options: { alwaysOnTop: false, borderless: false, noFocus: true },
    look: { chosen: 'moonbell', problem: 'loading' },
    noTray: false,
    screensaver: { repairPending: false, displays: [{ id: '1', name: 'DELL S2721DGF, 2560 x 1440', chosen: false }, { id: '5', name: 'Display, 1920 x 1080 (primary)', chosen: true },
      { id: 'all', name: 'Both displays, as one tank', chosen: false }], stacked: false,
      folder: 'C:\\Apps\\AzerothAquarium', earlier: null, outcome: null },
  });
  assert.deepEqual(t.sentTo(t.panel(), 'aaq:snapshot'), [], 'the fish are the tank page\'s');
});

test('the panel follows every change: the save, an option, the accounts', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await t.load(t.panel());
  const last = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.equal(last().copy, null);
  await t.time.advance(1500);
  assert.equal(last().copy.seq, 7);
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  assert.equal(last().options.alwaysOnTop, true);
  t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
  await t.time.advance(60000);
  assert.deepEqual(last().saves.map((s) => s.account), ['SECOND', 'KEEPER']);
  await t.ask(t.panel(), 'chooseSave', saveOf('KEEPER'));
  assert.equal(last().save.account, 'KEEPER');
  t.memory.put(saveOf('THIRD'), fileOf(payloadOf(1)));
  await t.time.advance(59000); // the next search; whether WoW runs is asked a little later
  await t.time.advance(1000);
  assert.deepEqual(last().saves.map((s) => s.account), ['THIRD', 'SECOND', 'KEEPER'], 'also when another save stays on show');
});

test('whether WoW runs is asked when the panel opens and every 60 s while it is open, and never in the background', async () => {
  const t = setUp({ saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await t.time.advance(300000);
  assert.deepEqual(t.asked, []);
  t.trays[0].pick('Status');
  const opened = t.time.clock();
  await t.time.advance(180000);
  assert.deepEqual(t.asked, [0, 60000, 120000, 180000].map((ms) => ['tasklist.exe', opened + ms]));
  t.panel().close();
  await t.time.advance(300000);
  assert.equal(t.asked.length, 4);
  t.trays[0].pick('Status');
  await t.time.advance(0);
  assert.equal(t.asked.length, 5, 'and asked again at once when it opens again');
});

test('the panel says when WoW stops, and that it cannot tell when tasklist fails', async () => {
  for (const [tasklist, wow] of [['"Wow.exe","1"\r\n', true], ['INFO: No tasks are running which match the specified criteria.\r\n', false], [null, null]]) {
    const t = setUp({ args: ['--status'], tasklist });
    await t.start();
    await t.load(t.panel());
    assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).wow, wow);
  }
});

test('a panel that is open is told as soon as tasklist answers', async () => {
  let answer;
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7) }, tasklist: new Promise((resolve) => { answer = resolve; }) });
  await t.start();
  await t.load(t.panel());
  await t.time.advance(1500);
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).wow, null);
  answer('"Wow.exe","1"\r\n');
  await t.time.settle();
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).wow, true);
});

test('an answer that comes after Status was closed and opened again does not take the place of a newer one', async () => {
  const answers = [];
  const t = setUp({ args: ['--status'], toc: '## Version: old\n', saves: { KEEPER: payloadOf(7) } });
  t.programs.run = () => new Promise((resolve) => { answers.push((stdout) => resolve({ stdout })); });
  await t.start();
  await t.load(t.panel());
  t.panel().close();
  t.memory.put(`${WOW}\\Interface\\AddOns\\AzerothAquarium\\AzerothAquarium.toc`, '## Version: new\n');
  t.trays[0].pick('Status');
  await t.load(t.panel());
  const facts = () => { const { wow, addon } = t.sentTo(t.panel(), 'aaq:status').at(-1); return [wow, addon]; };
  answers[1]('"Wow.exe","1"\r\n');
  await t.time.settle();
  assert.deepEqual(facts(), [true, 'new']);
  answers[0]('');
  await t.time.settle();
  assert.deepEqual(facts(), [true, 'new']);
  await t.time.advance(60000);
  answers[2]('');
  await t.time.settle();
  assert.deepEqual(facts(), [false, 'new'], 'the next answer counts');
});

test('the addon\'s version is read again every 60 s, so an update shows', async () => {
  const t = setUp({ args: ['--status'], toc: '## Version: @project-version@\n' });
  await t.start();
  await t.load(t.panel());
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).addon, 'dev');
  t.memory.put(`${WOW}\\Interface\\AddOns\\AzerothAquarium\\AzerothAquarium.toc`, TOC);
  await t.time.advance(60000);
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).addon, 'v0.1.0-beta1');
  t.memory.remove(`${WOW}\\Interface\\AddOns\\AzerothAquarium\\AzerothAquarium.toc`);
  await t.time.advance(60000);
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).addon, null);
});

test('Open save folder opens the folder of the save being watched, and nothing a page names', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7) } });
  await t.start();
  assert.equal(await t.ask(t.panel(), 'openSaveFolder', 'C:\\Windows\\System32\\cmd.exe'), true);
  assert.deepEqual(t.opened, [`${WOW}\\WTF\\Account\\KEEPER\\SavedVariables`]);
  const none = setUp({ args: ['--status'] });
  await none.start();
  assert.equal(await none.ask(none.panel(), 'openSaveFolder'), false);
  assert.deepEqual(none.opened, []);
  const gone = setUp({ args: ['--status'], settings: { account: 'SECOND' }, openProblem: 'Failed to open path' });
  await gone.start();
  assert.equal(await gone.ask(gone.panel(), 'openSaveFolder'), false, 'a folder that is not there did not open');
});

test('the panel\'s own calls show the tank and quit the app', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  t.tank().close();
  assert.equal(await t.ask(t.panel(), 'showTank'), true);
  assert.equal(t.tank().isVisible(), true);
  assert.equal(await t.ask(t.tank(), 'openStatus'), true);
  assert.equal(await t.ask(t.panel(), 'quit'), true);
  assert.equal(t.app.hasQuit, true);
});

test('in the .scr\'s settings, the same panel works without a tray: the tank closes for good and quitting waits for both', async () => {
  const t = setUp({ execPath: SCR, args: ['/c'], saves: { KEEPER: payloadOf(7) } });
  await t.start();
  await t.load(t.panel());
  await t.time.advance(1500);
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).state, 'ok');
  await t.ask(t.panel(), 'showTank');
  t.panel().close();
  assert.equal(t.app.hasQuit, false, 'the tank is still open');
  t.tank().close();
  assert.equal(t.app.hasQuit, true);
});

const saverOf = (t) => t.sentTo(t.panel(), 'aaq:status').at(-1).screensaver;
const chosenOf = (t) => saverOf(t).displays.filter(({ chosen }) => chosen).map(({ id }) => id);

test('the screensaver\'s display is picked from those that are there, kept in settings.json, and shown back', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  await t.load(t.panel());
  const tank = t.tank();
  assert.deepEqual(chosenOf(t), ['5'], 'the primary, until one is picked');
  assert.equal(await t.ask(t.panel(), 'setOption', 'screensaverDisplay', '1'), true);
  assert.deepEqual(t.settingsNow(), { ...DEFAULTS, screensaverDisplay: '1' });
  assert.deepEqual(chosenOf(t), ['1']);
  assert.equal(await t.ask(t.panel(), 'setOption', 'screensaverDisplay', '77'), false);
  assert.equal(t.settingsNow().screensaverDisplay, '1');
  assert.equal(t.tank(), tank, 'the viewer\'s window is left alone');
});

test('a display picked in the .scr\'s settings shows in the viewer\'s Status when it opens, and within a minute when it is open', async () => {
  const viewer = setUp({ args: ['--status'], settings: { alwaysOnTop: true } });
  await viewer.start();
  await viewer.load(viewer.panel());
  const { time, memory } = viewer;
  const scr = setUp({ execPath: SCR, args: ['/c'], time, memory });
  await scr.start();
  await scr.ask(scr.panel(), 'setOption', 'screensaverDisplay', '1');
  await scr.ask(scr.panel(), 'setOption', 'alwaysOnTop', false);
  assert.deepEqual(chosenOf(viewer), ['5']);
  await time.advance(60000);
  assert.deepEqual(chosenOf(viewer), ['1']);
  assert.equal(viewer.sentTo(viewer.panel(), 'aaq:status').at(-1).options.alwaysOnTop, true, 'its own options are what it does');
  viewer.panel().close();
  await scr.ask(scr.panel(), 'setOption', 'screensaverDisplay', 'all');
  viewer.trays[0].pick('Status');
  await viewer.load(viewer.panel());
  assert.deepEqual(chosenOf(viewer), ['all']);
  assert.equal(await viewer.ask(viewer.panel(), 'setOption', 'screensaverDisplay', '5'), true);
  assert.deepEqual([chosenOf(viewer), viewer.settingsNow().screensaverDisplay], [['5'], '5']);
});

test('while its own first save of the settings is still to come, Status leaves the file of another copy to that save, and shows its display after it', async () => {
  for (const isGone of [true, false]) {
    const t = setUp();
    t.memory.fail('renameSync', 'EPERM');
    await t.start();
    t.memory.fail('renameSync', null);
    await t.time.advance(30000);
    t.memory.put(`${HOME}\\settings.json`, JSON.stringify({ v: 1, screensaverDisplay: '1' }));
    t.trays[0].pick('Status');
    await t.load(t.panel());
    await t.time.advance(1000);
    assert.deepEqual(chosenOf(t), ['5']);
    if (isGone) t.memory.remove(`${HOME}\\settings.json`);
    await t.time.advance(120000);
    // A file that nobody here has seen is no loss, so the first save makes one as ever.
    assert.deepEqual([t.settingsNow().screensaverDisplay, chosenOf(t), t.sentTo(t.panel(), 'aaq:status').at(-1).settingsPending], isGone ? [null, ['5'], false] : ['1', ['1'], false]);
  }
});

test('a pick of its own that is not stored yet stays in Status, and so does what it knows when settings.json cannot be read', async () => {
  const t = setUp({ args: ['--status'], settings: {} });
  await t.start();
  await t.load(t.panel());
  t.memory.fail('renameSync', 'EPERM');
  await t.ask(t.panel(), 'setOption', 'screensaverDisplay', '1');
  await t.time.advance(120000);
  assert.deepEqual([chosenOf(t), t.settingsNow().screensaverDisplay], [['1'], undefined]);
  t.memory.fail('renameSync', null);
  await t.time.advance(60000);
  assert.deepEqual([chosenOf(t), t.settingsNow().screensaverDisplay], [['1'], '1']);
  for (const text of ['{', JSON.stringify({ v: 2, screensaverDisplay: '5' }), null]) {
    if (text === null) t.memory.remove(`${HOME}\\settings.json`);
    else t.memory.put(`${HOME}\\settings.json`, text);
    await t.time.advance(60000);
    assert.deepEqual(chosenOf(t), ['1'], text);
  }
});

test('a change that waits to be stored brings nothing into Status from a settings.json that is of no use', async () => {
  const t = setUp({ settings: { screensaverDisplay: '1' } });
  await t.start();
  t.trays[0].pick('Status');
  await t.load(t.panel());
  t.memory.fail('renameSync', 'EPERM');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  t.memory.put(`${HOME}\\settings.json`, '{');
  t.panel().close();
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.deepEqual([chosenOf(t), t.sentTo(t.panel(), 'aaq:status').at(-1).settingsPending], [['1'], true]);
});

test('a display plugged in or pulled out shows in the open panel at once', async () => {
  const t = setUp({ args: ['--status'], settings: { screensaverDisplay: '1' } });
  await t.start();
  await t.load(t.panel());
  const { screen } = t.electron;
  const both = screen.displays;
  screen.displays = both.filter(({ id }) => id === 5);
  screen.emit('display-removed', {}, both[1]);
  assert.deepEqual([saverOf(t).displays.map(({ id }) => id), chosenOf(t)], [['5'], ['5']]);
  screen.displays = both;
  screen.emit('display-added', {}, both[1]);
  assert.deepEqual([saverOf(t).displays.length, chosenOf(t)], [3, ['1']]);
  assert.equal(t.settingsNow().screensaverDisplay, '1', 'the pick stays, for when the display is back');
});

test('one tank across both displays is picked like a display, kept through a restart, gone with the second display and back with it', async () => {
  const t = setUp({ args: ['--status'] });
  await t.start();
  await t.load(t.panel());
  assert.equal(await t.ask(t.panel(), 'setOption', 'screensaverDisplay', 'all'), true);
  assert.deepEqual(t.settingsNow(), { ...DEFAULTS, screensaverDisplay: 'all' });
  assert.deepEqual(chosenOf(t), ['all']);
  t.app.quit();

  const again = setUp({ args: ['--status'], settings: t.settingsNow() });
  await again.start();
  await again.load(again.panel());
  assert.deepEqual([chosenOf(again), saverOf(again).stacked], [['all'], false]);
  const { screen } = again.electron;
  const both = screen.displays;
  screen.displays = both.filter(({ id }) => id === 5);
  screen.emit('display-removed', {}, both[1]);
  assert.deepEqual([saverOf(again).displays.map(({ id }) => id), chosenOf(again), saverOf(again).stacked], [['5'], ['5'], false]);
  assert.equal(await again.ask(again.panel(), 'setOption', 'screensaverDisplay', 'all'), false, 'nor can it be asked for now');
  // It comes back above the other one, and then beside it.
  screen.displays = [both[0], { ...both[1], bounds: { ...both[1].bounds, x: 0, y: -1440 } }];
  screen.emit('display-added', {}, both[1]);
  assert.deepEqual([saverOf(again).displays.map(({ id }) => id), chosenOf(again), saverOf(again).stacked], [['1', '5'], ['5'], true]);
  assert.equal(await again.ask(again.panel(), 'setOption', 'screensaverDisplay', 'all'), false);
  screen.displays = both;
  screen.emit('display-added', {}, both[1]);
  assert.deepEqual([chosenOf(again), again.settingsNow().screensaverDisplay], [['all'], 'all'], 'the pick stays');
  for (const id of ['1', 1]) { // in words, as the panel sends it, or as Electron has it
    assert.equal(await again.ask(again.panel(), 'setOption', 'screensaverDisplay', id), true);
    assert.deepEqual([chosenOf(again), again.settingsNow().screensaverDisplay], [['1'], '1']);
  }
});

test('a display that Windows moves shows in the open panel at once, for that can take the one tank away', async () => {
  const t = setUp({ args: ['--status'], settings: { screensaverDisplay: 'all' } });
  await t.start();
  await t.load(t.panel());
  const { screen } = t.electron;
  screen.displays = screen.displays.map((d) => (d.id === 1 ? { ...d, bounds: { ...d.bounds, x: 0, y: -1440 } } : d));
  screen.emit('display-metrics-changed', {}, screen.displays[1], ['bounds']);
  assert.deepEqual([chosenOf(t), saverOf(t).stacked], [['5'], true]);
});

test('Use as screensaver makes the .scr beside the .exe, opens Windows\' dialog, and the panel says so until it is closed', async () => {
  for (const [execPath, args] of [[EXE, ['--status']], [SCR, ['/c']]]) {
    const t = setUp({ execPath, args });
    t.memory.put(EXE, 'the app');
    if (execPath === SCR) t.memory.fs.linkSync(EXE, SCR);
    await t.start();
    await t.load(t.panel());
    assert.equal(await t.ask(t.panel(), 'installScreensaver', 'C:\\evil.scr'), true);
    assert.equal(t.memory.text(SCR), 'the app');
    assert.deepEqual(t.ran, [['rundll32.exe', [`desk.cpl,InstallScreenSaver ${SCR}`], { windowsVerbatimArguments: true }]]);
    assert.equal(saverOf(t).outcome, 'dialog');
    if (execPath === SCR) continue; // there, closing the panel ends the app
    t.panel().close();
    t.trays[0].pick('Status');
    await t.load(t.panel());
    assert.equal(saverOf(t).outcome, null);
  }
});

test('Use as screensaver adds a way out when the path that Windows gets has a space, and only then', async () => {
  const { panelText } = await import('../../src/renderer/status-text.js');
  // Launched as C:\\Fish Link, the app is in C:\\Links\\Tank. MYAPPS~1 is the short name of My Apps.
  const places = [['C:\\Fish Link', 'C:\\Links\\Tank'], ['C:\\MYAPPS~1', 'C:\\My Apps']];
  const resolve = (name) => places.reduce((at, [from, to]) => (at.startsWith(from) ? to + at.slice(from.length) : at), name);
  const wayOut = ' If the screensaver does not start by itself, quit all copies, move the app to a folder without spaces in its path and press "Use as screensaver" there.';
  for (const [folder, name, expected] of [
    ['C:\\Apps\\AzerothAquarium', 'AzerothAquarium.exe', ''], ['C:\\My Apps\\AzerothAquarium', 'AzerothAquarium.exe', wayOut],
    ['C:\\My Apps\\AzerothAquarium', 'AzerothAquarium.scr', wayOut], ['C:\\Apps\\Azeroth Aquarium', 'AzerothAquarium.exe', wayOut],
    ['C:\\Fish Link', 'AzerothAquarium.exe', wayOut], ['C:\\MYAPPS~1\\AzerothAquarium', 'AzerothAquarium.exe', ''],
  ]) {
    const time = createTime(1000000);
    const t = setUp({ execPath: `${folder}\\${name}`, args: ['--status'], time, memory: createMemoryFs(time.clock, resolve) });
    t.memory.put(`${folder}\\AzerothAquarium.exe`, 'the app');
    if (name.endsWith('.scr')) t.memory.fs.linkSync(`${folder}\\AzerothAquarium.exe`, `${folder}\\AzerothAquarium.scr`);
    await t.start();
    await t.load(t.panel());
    assert.equal(await t.ask(t.panel(), 'installScreensaver'), true, folder);
    assert.deepEqual(t.ran.map(([, args]) => args), [[`desk.cpl,InstallScreenSaver ${folder}\\AzerothAquarium.scr`]]);
    const { text, tone } = panelText(t.sentTo(t.panel(), 'aaq:status').at(-1)).screensaver;
    assert.deepEqual([text, tone], ['Windows\' own screensaver dialog is opening, with AzerothAquarium chosen. Set how long to wait there, then press OK. '
      + 'Its small preview stays blank.' + expected, 'info'], folder);
  }
});

test('Remove screensaver checks Windows and leaves deletion to the player', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  await t.ask(t.panel(), 'installScreensaver');
  assert.equal(await t.ask(t.panel(), 'removeScreensaver'), true);
  assert.equal(t.memory.text(SCR), 'the app');
  const policy = ['reg.exe', ['query', 'HKCU\\Software\\Policies\\Microsoft\\Windows\\Control Panel\\Desktop'], { windowsHide: true }];
  const query = ['reg.exe', ['query', 'HKCU\\Control Panel\\Desktop', '/v', 'SCRNSAVE.EXE'], { windowsHide: true }];
  assert.deepEqual(t.ran.slice(1), [policy, query, policy, query]);
  assert.equal(saverOf(t).outcome, 'ready');
});

test('a screensaver that cannot be made answers false, and the panel learns why and where the app is', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  t.memory.fail('linkSync', 'EPERM');
  t.memory.fail('copyFileSync', 'EPERM');
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
  assert.deepEqual([saverOf(t).outcome, saverOf(t).folder, t.ran], ['folder', 'C:\\Apps\\AzerothAquarium', []]);
});

test('an app inside the WoW folder that settings.json names makes no .scr there, and says to move it', async () => {
  const t = setUp({ args: ['--status'], settings: { wowFolder: 'C:\\Apps' } });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
  assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome, t.ran], [null, 'folder', []]);
});

// The app lies in C:\Apps\AzerothAquarium in these, and its .scr is of an older build, so a start would replace that one.
const withOldSaver = (options) => {
  const t = setUp({ args: ['--status'], ...options });
  t.memory.put(EXE, 'the app, updated');
  t.memory.put(SCR, 'the old app');
  return t;
};
const settingsWarningOf = async (t) => (await import('../../src/renderer/status-text.js')).panelText(t.sentTo(t.panel(), 'aaq:status').at(-1)).settingsWarning;

for (const [when, act] of [
  ['before the first window opens', async (t, put) => { const starting = t.start(); put(); await starting; }],
  ['while the accounts are looked for', async (t, put) => {
    const { readdir } = t.memory.fs.promises;
    let release;
    const held = new Promise((resolve) => { release = resolve; });
    t.memory.fs.promises.readdir = async (...args) => { await held; return readdir(...args); };
    await t.start();
    put();
    release();
    await t.time.settle();
  }],
]) {
  test(`a WoW folder that settings.json names only ${when} keeps an automatic update and the button out of it`, async () => {
    const t = withOldSaver();
    await act(t, () => t.memory.put(`${HOME}\\settings.json`, '{"wowFolder":"C:/Apps"}'));
    await t.load(t.panel());
    assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome], ['the old app', 'folder']);
    assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
    assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome, t.ran], ['the old app', 'folder', []]);
  });
}

test('a WoW folder that settings.json names later counts beside the one this copy started with', async () => {
  const t = setUp({ args: ['--status'], settings: { wowFolder: 'C:/Apps' } });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  t.memory.put(`${HOME}\\settings.json`, '{"wowFolder":"D:/Elsewhere"}');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
  assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome, t.ran], [null, 'folder', []]);
});

test('once this copy has seen settings.json name a WoW folder around the companion\'s own files, neither settings nor backup is written there', async () => {
  for (const text of ['{"wowFolder":"C:/Users"}', '{"v":2,"wowFolder":"C:/Users"}', '{"v":"1","wowFolder":"C:/Users"}']) { // of another version too
    const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, settings: {} });
    await t.start();
    t.memory.put(`${HOME}\\settings.json`, text);
    const files = t.memory.list();
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true); // looks at the file once it has the lock, which is an empty file
    await t.time.advance(120000);
    t.trays[0].pick('Quit');
    assert.deepEqual([t.memory.list(), t.memory.text(`${HOME}\\settings.json`)], [[...files, LOCK].sort(), text]);
  }
});

test('a settings.json that names no WoW folder any more means the default one, wherever that leads', async () => {
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock, (name) => name.replace(/^C:\\Program Files \(x86\)\\World of Warcraft\\_forever_/i, 'C:\\Users')); // a link
  const t = setUp({ args: ['--status'], time, memory, settings: { wowFolder: 'D:/Elsewhere' } });
  await t.start();
  memory.put(`${HOME}\\settings.json`, '{}');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  t.trays[0].pick('Quit');
  assert.equal(memory.text(`${HOME}\\settings.json`), '{}');
});

test('a settings.json that turns into no JSON names no WoW folder, so the backup is still kept', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(8) }, settings: {} });
  await t.start();
  t.memory.put(`${HOME}\\settings.json`, '{"wowFolder":"C:/Users"');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  await t.time.advance(1500);
  assert.equal(backupIn(t.memory).payload.seq, 8);
});

for (const [problem, put] of [
  ['cannot be read', (t) => t.memory.fail('readFileSync', 'EACCES', `${HOME}\\settings.json`)],
  ['is of a newer version', (t, file) => t.memory.put(file, '{"v":2,"wowFolder":"C:/Apps"}')],
  ['is damaged', (t, file) => t.memory.put(file, '{"wowFolder":"C:/Apps"')],
]) {
  test(`while settings.json ${problem}, no start updates the screensaver, the button refuses for as long as the app runs, and Status says why`, async () => {
    const t = withOldSaver({ settings: { wowFolder: 'C:/Apps' } });
    const file = `${HOME}\\settings.json`;
    put(t, file);
    await t.start();
    await t.load(t.panel());
    assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome], ['the old app', 'settings']);
    t.memory.fail('readFileSync', null);
    t.memory.put(file, '{}'); // mended, but this copy goes on without it
    assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
    assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome, t.ran], ['the old app', 'settings', []]);
    assert.match(await settingsWarningOf(t), /^Settings unavailable at /);
  });

  test(`once settings.json ${problem}, the button refuses and Status says why, though the start was good`, async () => {
    const t = setUp({ args: ['--status'], settings: {} });
    t.memory.put(EXE, 'the app');
    await t.start();
    await t.load(t.panel());
    assert.equal(await settingsWarningOf(t), '');
    put(t, `${HOME}\\settings.json`);
    assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
    assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome, t.ran], [null, 'settings', []]);
    assert.match(await settingsWarningOf(t), /^Settings unavailable at /);
  });
}

test('a click that finds settings.json gone while a save of it waits: nothing is pending any more, and the file is not made again', async () => {
  const t = setUp({ args: ['--status'], settings: {} });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  t.memory.fail('renameSync', 'EPERM');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.deepEqual([status().settingsPending, status().settingsReadOnly], [true, false]);
  t.memory.fail('renameSync', null);
  t.memory.remove(`${HOME}\\settings.json`);
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
  assert.deepEqual([status().settingsPending, status().settingsReadOnly], [false, true]);
  await t.time.advance(120000);
  t.trays[0].pick('Quit');
  assert.equal(t.memory.text(`${HOME}\\settings.json`), null);
});

test('with no settings.json yet, also when it could not be made, the screensaver is updated and the button works', async () => {
  for (const refused of [false, true]) {
    const t = withOldSaver();
    if (refused) t.memory.fail('openSync', 'EPERM', LOCK);
    await t.start();
    await t.load(t.panel());
    assert.deepEqual([t.memory.text(SCR), t.memory.text(`${HOME}\\settings.json`) === null], ['the app, updated', refused]);
    assert.equal(await t.ask(t.panel(), 'installScreensaver'), true);
  }
});

test('a click that is the first to see the settings of another copy ends the retry of our own first save, and Status with it', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'the app');
  t.memory.fail('renameSync', 'EPERM');
  await t.start();
  await t.load(t.panel());
  assert.match(await settingsWarningOf(t), /^Settings are not saved yet\. /);
  t.memory.fail('renameSync', null);
  t.memory.put(`${HOME}\\settings.json`, '{"noFocus":true}');
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), true);
  for (const wait of [0, 60000]) {
    await t.time.advance(wait);
    assert.deepEqual([await settingsWarningOf(t), t.settingsNow()], ['', { noFocus: true }], `${wait} ms after it`);
  }
});

test('Quit while the button still compares the files leaves no timer, also when the first save of the settings waits', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'the app');
  t.memory.put(SCR, 'the app'); // another file of the same build, so its bytes are read
  t.memory.fail('renameSync', 'EPERM');
  await t.start();
  await t.load(t.panel());
  const answer = t.ask(t.panel(), 'installScreensaver');
  t.trays[0].pick('Quit');
  assert.equal(await answer, false);
  await t.time.settle();
  assert.deepEqual([t.time.pending(), t.ran], [0, []]);
});

test('an app that really lies in one of Blizzard\'s client folders gets no screensaver there, whatever settings.json says', async () => {
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock, (name) => name.replace(/^C:\\Apps/i, 'D:\\Games\\_classic_era_\\Interface'));
  const t = withOldSaver({ time, memory, settings: { wowFolder: 'E:/WoW/_forever_' } });
  await t.start();
  await t.load(t.panel());
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), false);
  assert.deepEqual([memory.text(SCR), saverOf(t).outcome, t.ran], ['the old app', 'folder', []]);
});

test('each start of the viewer makes a .scr that is there follow a new .exe; the older .scr itself, or its settings, touches nothing', async () => {
  for (const [execPath, args, follows] of [[EXE, [], true], [SCR, ['/c'], false], [SCR, ['/s'], false]]) {
    const t = setUp({ execPath, args });
    t.memory.put(SCR, 'the old app');
    t.memory.put(EXE, 'the app, updated');
    await t.start();
    assert.equal(t.memory.text(SCR), follows ? 'the app, updated' : 'the old app', `${args}`);
    assert.deepEqual([t.ran, t.errors], [[], []]);
  }
});

test('a repair that fails does not stop the start', async () => {
  const t = setUp();
  t.memory.put(SCR, 'the old app');
  t.memory.put(EXE, 'the app, updated');
  t.memory.fail('linkSync', 'EPERM');
  t.memory.fail('copyFileSync', 'EPERM');
  await t.start();
  assert.ok(t.tank().isVisible());
  assert.deepEqual([t.errors, t.memory.text(SCR)], [[], 'the old app']);
  assert.ok(t.warnings.some((w) => /screensaver/.test(w)), t.warnings.join('; '));
});

test('Status opens by itself when an update that was cut short left no screensaver, and offers the way out', async () => {
  const t = setUp();
  t.memory.put(EXE, 'the app');
  t.memory.put(SCR + '.previous', 'the old app');
  await t.start();
  await t.load(t.panel());
  assert.deepEqual([saverOf(t).earlier, saverOf(t).outcome, t.memory.text(SCR)], ['only', null, null]);
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), true);
  assert.deepEqual([saverOf(t).earlier, saverOf(t).outcome, t.memory.text(SCR), t.memory.text(SCR + '.previous')], ['checked', 'dialog', 'the app', 'the old app']);
  // Otherwise a start opens the tank only, also when an older file is still there.
  for (const files of [{ [EXE]: 'the app' }, { [EXE]: 'the app', [SCR]: 'the app', [SCR + '.previous']: 'the old app' }]) {
    const quiet = setUp();
    for (const [name, text] of Object.entries(files)) quiet.memory.put(name, text);
    await quiet.start();
    assert.equal(quiet.panel(), undefined);
  }
});

test('a repair that has to stop is in Status when it opens, and a kept file again after Status was closed', async () => {
  const t = setUp({ helper: { unreadable: true, stuck: true } });
  t.memory.put(EXE, 'the app, updated');
  t.memory.put(SCR, 'the old app');
  await t.start();
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier], ['backup', 'spare']);
  t.panel().close();
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier], [null, 'spare']);
});

test('the advice for a missing screensaver works when it is followed, also after a repair that lost it', async () => {
  const t = setUp({ helper: { unlinkable: true, lost: true } });
  t.memory.put(EXE, 'the app, updated');
  t.memory.put(SCR, 'the old app');
  await t.start();
  t.panel().close();
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier], [null, 'only']);
  // Quit all copies, start the app again, press the button.
  t.trays[0].pick('Quit');
  const next = setUp({ memory: t.memory, time: t.time });
  await next.start();
  await next.load(next.panel());
  assert.equal(await next.ask(next.panel(), 'installScreensaver'), true);
  assert.deepEqual([saverOf(next).outcome, next.memory.text(SCR)], ['dialog', 'the app, updated']);
});

test('every result names the physical folder of the launch, wherever its path leads by now', async () => {
  for (const outcome of ['noDialog', 'folder']) {
    let physical = 'C:\\First';
    const time = createTime(1000000);
    const memory = createMemoryFs(time.clock, (name) => name.replace(/^C:\\Apps\\AzerothAquarium/i, physical));
    const t = setUp({ args: ['--status'], time, memory, ...(outcome === 'folder' ? { settings: { wowFolder: 'C:\\First' } } : { noDialog: true }) });
    t.memory.put(EXE, 'the app');
    await t.start();
    await t.load(t.panel());
    await t.ask(t.panel(), 'installScreensaver');
    physical = 'C:\\Second';
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
    assert.deepEqual([saverOf(t).outcome, saverOf(t).folder], [outcome, 'C:\\First']);
  }
});

test('Status takes advice to delete back when the file has been replaced', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'the app');
  t.memory.put(SCR, 'the app');
  await t.start();
  await t.load(t.panel());
  await t.ask(t.panel(), 'removeScreensaver');
  assert.equal(saverOf(t).outcome, 'ready');
  t.memory.put(SCR, 'another');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  assert.equal(saverOf(t).outcome, 'outdated');
});

test('while Remove or Use is still at it, Status gives no advice about the older file', async () => {
  let answer;
  const t = setUp({ args: ['--status'], selected: () => new Promise((resolve) => { answer = resolve; }) });
  t.memory.put(EXE, 'the app');
  t.memory.put(SCR, 'the app');
  t.memory.put(SCR + '.previous', 'the old app');
  await t.start();
  await t.load(t.panel());
  assert.equal(saverOf(t).earlier, 'spare');
  const removed = t.ask(t.panel(), 'removeScreensaver');
  await t.time.settle();
  assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier], [null, null]);
  // Closing the panel gives the answer up, and the next panel starts afresh.
  t.panel().close();
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier], [null, 'spare']);
  answer('');
  await t.time.settle();
  answer('');
  await removed;
  assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier], [null, 'spare']);
});

test('Quit while the accounts are still looked for starts no repair and opens nothing', async () => {
  for (const files of [{ [EXE]: 'the app', [SCR + '.previous']: 'the old app' }, { [EXE]: 'the app, updated', [SCR]: 'the old app' }]) {
    const t = setUp();
    for (const [name, text] of Object.entries(files)) t.memory.put(name, text);
    let release;
    t.memory.fs.promises.readdir = () => new Promise((resolve) => { release = resolve; });
    await t.start();
    t.trays[0].pick('Quit');
    release([]);
    await t.time.settle();
    assert.deepEqual([t.panel(), t.memory.text(SCR)], [undefined, files[SCR] ?? null]);
  }
});

test('Status opens at once when a repair itself leaves no screensaver', async () => {
  const t = setUp({ helper: { unlinkable: true, lost: true } });
  t.memory.put(EXE, 'the app, updated');
  t.memory.put(SCR, 'the old app');
  await t.start();
  await t.load(t.panel());
  assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier, t.memory.text(SCR), t.memory.text(SCR + '.previous')], ['backup', 'only', null, 'the old app']);
});

test('run from its sources, or on another system, it makes no .scr, starts nothing, and says that only the Windows app can', async () => {
  for (const options of [{ isPackaged: false }, { platform: 'linux' }]) {
    const t = setUp({ args: options.platform ? ['--status'] : ['app.asar', '--status'], ...options });
    t.memory.put(EXE, 'the app');
    t.memory.put(SCR, 'another app');
    await t.start();
    await t.load(t.panel());
    for (const call of ['installScreensaver', 'removeScreensaver']) {
      assert.equal(await t.ask(t.panel(), call), false);
      assert.deepEqual([saverOf(t).outcome, saverOf(t).earlier], ['windowsOnly', null]);
    }
    assert.deepEqual([t.memory.text(SCR), t.ran], ['another app', []]);
  }
});

test('nothing is ever written outside the companion\'s folder, whatever happens in a run', async () => {
  const t = setUp({ args: ['--status'], saves: { KEEPER: payloadOf(7), SECOND: payloadOf(3) }, toc: TOC });
  const before = t.memory.list();
  await t.start();
  await t.load(t.tank());
  await t.load(t.panel());
  await t.time.advance(5000);
  await t.ask(t.panel(), 'chooseSave', saveOf('KEEPER'));
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  t.tank().setBounds({ x: 5, y: 5, width: 500, height: 400 });
  await t.time.advance(5000);
  t.memory.put(saveOf('KEEPER'), fileOf(payloadOf(8)).slice(0, -40));
  await t.time.advance(20000);
  t.trays[0].pick('Quit');
  assert.ok(t.memory.changes.length > 0);
  for (const [what, p] of t.memory.changes) assert.ok(p === HOME || p.startsWith(`${HOME}\\`), `${what} ${p}`);
  assert.deepEqual(t.memory.list(), [...before, `${HOME}\\last-good.json`, `${HOME}\\settings.json`, LOCK].sort());
});

test('a start that fails says why and ends with code 1', async () => {
  const t = setUp();
  t.electron.session.defaultSession.setSpellCheckerLanguages = () => { throw new Error('no session'); };
  await t.start();
  assert.deepEqual(t.errors, [['Azeroth Aquarium', 'The companion could not start: no session']]);
  assert.equal(t.app.exitCode, 1);
});

test('a start that fails before Electron is ready says why and ends too, instead of staying on with no window and no tray', async () => {
  // A WoW folder typed so short that the companion's own folder lies inside it.
  const t = setUp({ settings: { wowFolder: 'C:/' } });
  await t.start();
  assert.deepEqual(t.errors, [['Azeroth Aquarium', `The companion could not start: ${HOME}\\viewer is inside the WoW folder (C:/), where the companion never writes`]]);
  assert.equal(t.app.exitCode, 1);
  assert.deepEqual(t.windows, []);
  assert.deepEqual(t.memory.changes, []);
});

test('settings of another version are not used, but the WoW folder they name still counts: no mode makes a folder in it', async () => {
  for (const [execPath, args] of [[EXE, []], [SCR, ['/c']], [SCR, ['/s']]]) {
    for (const v of ['1', 2, null]) {
      const settings = JSON.stringify({ v, wowFolder: 'C:/Users', noFocus: true });
      const t = setUp({ execPath, args, settings });
      await t.start();
      assert.deepEqual([t.app.exitCode, t.windows, t.memory.changes, t.memory.text(`${HOME}\\settings.json`)], [1, [], [], settings], `${args} ${v}`);
      const said = args[0] === '/s' ? t.warnings.at(-1) : t.errors[0][1];
      assert.match(said, /is inside the WoW folder \(C:\/Users\)/);
    }
  }
});

test('settings that name no WoW folder which could be one stop no start, whatever their version', async () => {
  for (const settings of ['{"wowFolder":"C:/Users"', '["C:/Users"]', '{"v":2}', '{"v":2,"wowFolder":"Users"}', '{"v":2,"wowFolder":7}']) {
    const t = setUp({ settings });
    await t.start();
    assert.deepEqual([t.app.exitCode, t.windows.length, t.memory.hasFolder(`${HOME}\\viewer`)], [null, 1, true], settings);
  }
});

test('settings that cannot be read at start are the defaults for this run, with a warning', async () => {
  const t = setUp({ settings: { noFocus: true } });
  t.memory.fail('readFileSync', 'EACCES', HOME + '\\settings.json');
  await t.start();
  assert.equal(t.tank().options.focusable, true);
  assert.ok(t.warnings.some((w) => /settings\.json/.test(w)), t.warnings.join('; '));
});

for (const mode of ['constructor', 'menu', 'settings']) {
  test('a tank without a tray stays closable and remembers preferences, ' + mode, async () => {
    const t = setUp({ args: mode === 'settings' ? ['/c'] : ['--status'], execPath: mode === 'settings' ? SCR : EXE,
      settings: { borderless: true, noFocus: true } });
    let cleaned = false;
    if (mode === 'constructor') t.electron.Tray = class { constructor() { throw new Error('unavailable'); } };
    if (mode === 'menu') t.electron.Tray = class extends t.electron.Tray {
      setContextMenu() { throw new Error('menu unavailable'); }
      destroy() { cleaned = true; }
    };
    await t.start();
    if (mode === 'menu') assert.equal(cleaned, true);
    await t.load(t.panel());
    if (mode === 'settings') await t.ask(t.panel(), 'showTank');
    const win = t.tank();
    assert.deepEqual([win.options.frame, win.options.focusable], [true, true]);
    const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.equal(status().noTray, true);
    for (const value of [false, true]) {
      for (const option of ['borderless', 'noFocus']) {
        await t.ask(t.panel(), 'setOption', option, value);
        assert.equal(status().options[option], value);
        assert.equal(t.settingsNow()[option], value);
        assert.equal(t.tank(), win);
      }
    }
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
    assert.equal(win.onTop, true);
    t.panel().close();
    win.close();
    assert.equal(t.app.hasQuit, true);
    const again = setUp({ time: t.time, memory: t.memory });
    await again.start();
    assert.deepEqual([again.tank().options.frame, again.tank().options.focusable], [false, false]);
  });
}

test('without a tray the app is an ordinary window: closing the tank quits instead of hiding it where nobody can reach it', async () => {
  const t = setUp();
  t.electron.Tray = class { constructor() { throw new Error('no tray here'); } };
  await t.start();
  assert.ok(t.warnings.some((w) => /no tray here/.test(w)), t.warnings.join('; '));
  assert.equal(t.tank().isVisible(), true);
  t.tank().close();
  assert.equal(t.app.hasQuit, true);
});

test('a settings file that appears before the first window opens survives initialization', async () => {
  for (const late of ['{', '{ "noFocus": true }']) {
    const t = setUp({ args: ['--status'] });
    const starting = t.start();
    t.memory.put(HOME + '\\settings.json', late);
    await starting;
    await t.load(t.panel());
    assert.equal(t.memory.text(HOME + '\\settings.json'), late);
    const damaged = late === '{';
    assert.equal(t.sentTo(t.panel(), 'aaq:status')[0].settingsReadOnly, damaged);
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
    if (damaged) assert.equal(t.memory.text(HOME + '\\settings.json'), late);
    else assert.deepEqual(t.settingsNow(), { ...DEFAULTS, noFocus: true, alwaysOnTop: true });
  }
});

test('a failed read while creating defaults protects the file through retries and exit', async () => {
  for (const execPath of [EXE, SCR]) {
    const t = setUp({ execPath, args: execPath === SCR ? ['/c'] : ['--status'] });
    const starting = t.start();
    const file = HOME + '\\settings.json';
    t.memory.put(file, '{"account":"FIRST"}');
    t.memory.fail('readFileSync', 'EACCES', file);
    await starting;
    await t.load(t.panel());
    t.memory.fail('readFileSync', null);
    await t.ask(t.panel(), 'setOption', 'noFocus', true);
    await t.time.advance(60000);
    const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
    if (execPath === SCR) t.panel().close(); else t.trays[0].pick('Quit');
    assert.equal(status.settingsReadOnly, true);
    assert.equal(t.memory.text(file), '{"account":"FIRST"}');
  }
});

test('a first save that Windows refuses once is pending in Status, in both modes, and the retry stores it', async () => {
  for (const execPath of [EXE, SCR]) {
    const t = setUp({ execPath, args: execPath === SCR ? ['/c'] : ['--status'] });
    t.memory.fail('renameSync', 'EPERM');
    await t.start();
    await t.load(t.panel());
    const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.deepEqual([status().settingsReadOnly, status().settingsPending, t.memory.text(HOME + '\\settings.json')], [false, true, null]);
    t.memory.fail('renameSync', null);
    await t.time.advance(60000);
    assert.deepEqual([status().settingsReadOnly, status().settingsPending, t.settingsNow()], [false, false, DEFAULTS]);
    await t.ask(t.panel(), 'setOption', 'noFocus', true);
    assert.equal(t.settingsNow().noFocus, true);
  }
});

// What may stand at the name of the lock, put there and taken away again.
for (const [what, put, remove] of [
  ['a folder', (t) => t.memory.fs.mkdirSync(LOCK), (t) => t.memory.fs.rmdirSync(LOCK)],
  ['a link', (t) => {
    t.memory.put(LOCK, 'theirs');
    const { lstatSync } = t.memory.fs;
    t.memory.fs.lstatSync = (name, ...args) => (name === LOCK && t.memory.text(LOCK) !== null ? { isFile: () => false } : lstatSync(name, ...args));
  }, (t) => t.memory.remove(LOCK)],
  ['a file that may not be opened', (t) => { t.memory.put(LOCK, 'theirs'); t.memory.fail('openSync', 'EPERM', LOCK); }, (t) => t.memory.fail('openSync', null)],
]) {
  test(`${what} at the name of the lock is left alone: Status says that the settings are not saved yet, and a retry saves them once it can`, async () => {
    const { panelText } = await import('../../src/renderer/status-text.js');
    for (const settings of [undefined, DEFAULTS]) {
      const t = setUp({ args: ['--status'], settings });
      put(t);
      const there = () => [t.memory.text(LOCK), t.memory.hasFolder(LOCK), t.memory.changes.filter(([, name]) => name === LOCK).length];
      const before = there();
      await t.start();
      await t.load(t.panel());
      await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
      const warning = () => panelText(t.sentTo(t.panel(), 'aaq:status').at(-1)).settingsWarning;
      assert.match(warning(), /^Settings are not saved yet\. Spyglass will retry within a minute\./);
      assert.deepEqual([there(), t.tank().onTop, t.memory.text(HOME + '\\settings.json')], [before, true, settings ? JSON.stringify(settings) : null]);
      remove(t);
      await t.time.advance(60000);
      assert.deepEqual([warning(), t.settingsNow().alwaysOnTop], ['', true]);
    }
  });
}

test('a viewer that was ended in the middle of a save does not block the next one', async () => {
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock);
  const program = memory.program();
  const ended = setUp({ args: ['--status'], time, memory: { ...memory, fs: program.fs } });
  await ended.start();
  const { fsyncSync } = memory.fs;
  memory.fs.fsyncSync = () => program.end();
  await ended.ask(ended.panel(), 'setOption', 'alwaysOnTop', true);
  memory.fs.fsyncSync = fsyncSync;
  const next = setUp({ args: ['--status'], time, memory });
  await next.start();
  await next.load(next.panel());
  await next.ask(next.panel(), 'setOption', 'borderless', true);
  assert.deepEqual([next.settingsNow().alwaysOnTop, next.settingsNow().borderless], [false, true]);
  assert.equal(next.sentTo(next.panel(), 'aaq:status').at(-1).settingsPending, false);
  // Both copies run in this one process here, so the second finds the temporary file of the first at its own name.
  assert.deepEqual(next.warnings, [`${HOME}\\settings.json.${process.pid}.0.tmp was there already and was left alone`]);
});

test('a Status send failure cannot turn startup protection into a retry', async () => {
  const t = setUp();
  t.memory.fail('renameSync', 'EIO');
  await t.start();
  // Offset the periodic Status refresh from the storage retry.
  await t.time.advance(1000);
  t.trays[0].pick('Status');
  await t.load(t.panel());
  t.memory.fail('renameSync', null);
  const file = HOME + '\\settings.json';
  t.memory.put(file, '{');
  const page = t.panel().webContents;
  const send = page.send;
  let failed = false;
  page.send = (channel, value) => {
    if (channel === 'aaq:status' && value.settingsReadOnly && !failed) {
      failed = true;
      throw new Error('Status went away');
    }
    return send.call(page, channel, value);
  };
  const pending = t.time.pending();
  await t.time.advance(59000);
  assert.equal(failed, true);
  assert.ok(t.warnings.includes('Status could not be updated: Status went away'));
  assert.equal(t.time.pending(), pending - 1);
  await t.time.advance(60000);
  assert.equal(t.memory.text(file), '{');
});

test('a lost panel at first load warns and leaves the startup file intact', async () => {
  const t = setUp({ args: ['--status'] });
  const file = HOME + '\\settings.json';
  t.memory.put(file, '{');
  await t.start();
  t.panel().webContents.send = () => { throw new Error('Lost on load'); };
  await t.load(t.panel());
  assert.ok(t.warnings.includes('Status could not be updated: Lost on load'));
  assert.equal(t.memory.text(file), '{');
});

test('a delayed startup failure shows the display available to the separate saver', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.fail('renameSync', 'EIO');
  await t.start();
  await t.load(t.panel());
  t.memory.fail('renameSync', null);
  t.memory.put(HOME + '\\settings.json', '{');
  await t.ask(t.panel(), 'setOption', 'screensaverDisplay', '1');
  const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.equal(status.settingsReadOnly, true);
  assert.deepEqual(chosenOf(t), ['5']);
});

test('Status distinguishes an outstanding save from a session-only edit and clears it on retry', async () => {
  for (const creating of [true, false]) {
    const t = setUp(creating ? {} : { settings: DEFAULTS });
    t.memory.fail('renameSync', 'EIO');
    await t.start();
    await t.time.advance(1000);
    t.trays[0].pick('Status');
    await t.load(t.panel());
    const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.equal(status().settingsPending, creating);
    await t.time.advance(250); // retry after the periodic Status refresh
    await t.ask(t.panel(), 'setOption', 'screensaverDisplay', '1');
    await t.time.advance(60000);
    assert.equal(status().settingsPending, true);
    assert.equal(status().settingsReadOnly, false);
    assert.deepEqual(chosenOf(t), ['1']);
    t.memory.fail('renameSync', null);
    await t.time.advance(60000);
    assert.equal(status().settingsPending, false);
    assert.equal(t.settingsNow().screensaverDisplay, '1');
  }
});

test('a failed move save warns before the next Status refresh', async () => {
  const t = setUp({ args: ['--status'], settings: DEFAULTS });
  await t.start();
  await t.load(t.panel());
  t.memory.fail('renameSync', 'EIO');
  t.tank().setBounds({ x: 100, y: 100, width: 800, height: 500 });
  await t.time.advance(1000);
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).settingsPending, true);
});

for (const failure of ['folder', 'file']) {
  test('a failed ' + failure + ' lookup keeps the active tank while Status lists readable saves', async () => {
    const t = setUp({ saves: { FIRST: payloadOf(4) } });
    await t.start();
    await t.load(t.tank());
    await t.time.advance(1600);
    const fs = t.memory.fs.promises;
    const { readdir, stat } = fs;
    const denied = () => { throw Object.assign(new Error('busy'), { code: 'EACCES' }); };
    if (failure === 'folder') fs.readdir = denied;
    else fs.stat = async (file) => file === saveOf('FIRST') ? denied() : stat(file);
    t.memory.put(saveOf('SECOND'), fileOf(payloadOf(3)));
    t.memory.put(saveOf('THIRD'), fileOf(payloadOf(2)));
    t.trays[0].pick('Status');
    await t.load(t.panel());
    await t.time.advance(4200);
    const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
    assert.equal(status.save?.account, 'FIRST');
    assert.deepEqual(status.saves.map((s) => s.account), failure === 'folder' ? [] : ['SECOND', 'THIRD']);
    assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1)?.seq, 4);
    assert.equal(JSON.parse(t.memory.text(HOME + '\\last-good.json')).account, 'FIRST');
    Object.assign(fs, { readdir, stat });
    await t.time.advance(62000);
    assert.equal(t.sentTo(t.tank(), 'aaq:snapshot').at(-1)?.seq, 3);
  });
}

for (const quit of [false, true]) {
  test('a choice stalled on a different account is rejected after ' + (quit ? 'Quit' : 'deletion'), async () => {
    const t = setUp({ args: ['--status'], settings: { account: 'FIRST' },
      saves: { FIRST: payloadOf(4), SECOND: payloadOf(3), THIRD: payloadOf(1) } });
    await t.start();
    await t.load(t.panel());
    const fs = t.memory.fs.promises;
    const stat = fs.stat;
    let finish, reads = 0;
    fs.stat = async (file) => {
      if (file === saveOf('SECOND')) reads++;
      const result = await stat(file);
      if (file === saveOf('THIRD') && !finish) await new Promise((resolve) => { finish = resolve; });
      return result;
    };
    const choice = t.ask(t.panel(), 'chooseSave', saveOf('SECOND'));
    await t.time.settle();
    if (quit) t.trays[0].pick('Quit');
    else t.memory.remove(saveOf('SECOND'));
    finish();
    assert.equal(await choice, false);
    await t.time.settle();
    assert.equal(t.settingsNow().account, 'FIRST');
    assert.equal(reads, quit ? 1 : 2);
    if (quit) assert.equal(t.time.pending(), 0);
  });
}

for (const quit of [false, true]) {
  test('the last file check cannot change the account after ' + (quit ? 'Quit' : 'another pick'), async () => {
    const t = setUp({ args: ['--status'], settings: { account: 'FIRST' },
      saves: { FIRST: payloadOf(4), SECOND: payloadOf(3), THIRD: payloadOf(1) } });
    await t.start();
    await t.load(t.panel());
    const fs = t.memory.fs.promises;
    const stat = fs.stat;
    let finish, reads = 0;
    fs.stat = async (file) => {
      const result = await stat(file);
      if (file === saveOf('SECOND') && ++reads === 2) await new Promise((resolve) => { finish = resolve; });
      return result;
    };
    const choice = t.ask(t.panel(), 'chooseSave', saveOf('SECOND'));
    await t.time.settle();
    assert.equal(typeof finish, 'function');
    assert.equal(t.settingsNow().account, 'FIRST');
    if (quit) t.trays[0].pick('Quit');
    else assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('THIRD')), true);
    finish();
    assert.equal(await choice, !quit);
    assert.equal(t.settingsNow().account, quit ? 'FIRST' : 'THIRD');
    if (quit) assert.equal(t.time.pending(), 0);
  });
}

for (const failure of ['directory', 'denied']) {
  test('the final check refuses a ' + failure + ' result without replacing the tank', async () => {
    const t = setUp({ args: ['--status'], settings: { account: 'FIRST' }, saves: { FIRST: payloadOf(4), SECOND: payloadOf(3) } });
    await t.start();
    await t.load(t.panel());
    const fs = t.memory.fs.promises;
    const stat = fs.stat;
    let reads = 0;
    fs.stat = async (file) => {
      if (file === saveOf('SECOND') && ++reads === 2) {
        if (failure === 'denied') throw Object.assign(new Error('busy'), { code: 'EACCES' });
        return { isFile: () => false };
      }
      return stat(file);
    };
    assert.equal(await t.ask(t.panel(), 'chooseSave', saveOf('SECOND')), false);
    assert.equal(t.settingsNow().account, 'FIRST');
  });
}

test('an old final lookup failure cannot roll back a newer choice in Status', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' },
    saves: { FIRST: payloadOf(4), SECOND: payloadOf(3), THIRD: payloadOf(1) } });
  await t.start();
  await t.load(t.panel());
  const fs = t.memory.fs.promises;
  const stat = fs.stat;
  let checks = 0, release, fail;
  fs.stat = async (file) => {
    if (file === saveOf('SECOND') && ++checks === 2) {
      await new Promise((resolve) => { fail = resolve; });
      throw Object.assign(new Error('gone'), { code: 'ENOENT' });
    }
    if (file === saveOf('THIRD') && checks >= 3 && !release) await new Promise((resolve) => { release = resolve; });
    return stat(file);
  };
  const older = t.ask(t.panel(), 'chooseSave', saveOf('SECOND'));
  await t.time.settle();
  const newer = t.ask(t.panel(), 'chooseSave', saveOf('THIRD'));
  await t.time.settle();
  fail();
  // A refusal makes the panel revert to its previous choices.
  assert.equal(await older, true);
  assert.equal(t.settingsNow().account, 'FIRST');
  release();
  assert.equal(await newer, true);
  await t.time.settle();
  assert.equal(t.sentTo(t.panel(), 'aaq:status').at(-1).save.account, 'THIRD');
  assert.equal(t.settingsNow().account, 'THIRD');
});

for (const problem of ['denied', 'missing', 'newer']) {
  test('a lock failure cannot hide ' + problem + ' settings from the retry decision', async () => {
    const t = setUp({ args: ['--status'], settings: { account: 'FIRST' } });
    const file = HOME + '\\settings.json';
    await t.start();
    await t.load(t.panel());
    t.memory.fail('openSync', 'EACCES', LOCK);
    if (problem === 'denied') t.memory.fail('readFileSync', 'EACCES');
    if (problem === 'missing') t.memory.remove(file);
    if (problem === 'newer') t.memory.put(file, '{"v":2}');
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
    const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
    t.memory.fail('openSync', null);
    t.memory.fail('readFileSync', null);
    t.memory.put(file, '{"account":"SECOND"}');
    await t.time.advance(60000);
    t.trays[0].pick('Quit');
    assert.deepEqual([status.settingsReadOnly, status.settingsPending, status.options.alwaysOnTop], [true, false, true]);
    assert.equal(t.memory.text(file), '{"account":"SECOND"}');
  });
}

test('a lock failure with readable settings keeps the retry and merges the later edit', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' } });
  await t.start();
  await t.load(t.panel());
  t.memory.fail('openSync', 'EACCES', LOCK);
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.deepEqual([status.settingsReadOnly, status.settingsPending], [false, true]);
  t.memory.fail('openSync', null);
  t.memory.put(HOME + '\\settings.json', '{"account":"SECOND"}');
  await t.time.advance(60000);
  assert.deepEqual([t.settingsNow().account, t.settingsNow().alwaysOnTop], ['SECOND', true]);
});

test('the retry check remembers a file seen during a failed first-run save', async () => {
  const t = setUp({ args: ['--status'] });
  const file = HOME + '\\settings.json';
  t.memory.fail('renameSync', 'EIO');
  await t.start();
  await t.load(t.panel());
  t.memory.fail('renameSync', null);
  t.memory.put(file, '{}');
  t.memory.fail('openSync', 'EACCES', LOCK);
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  t.memory.fail('openSync', null);
  t.memory.remove(file);
  await t.time.advance(60000);
  const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.deepEqual([status.settingsReadOnly, status.settingsPending, t.memory.text(file)], [true, false, null]);
});

test('a failed first save cannot recreate settings lost during the failed rename itself', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.fail('renameSync', 'EIO');
  await t.start();
  await t.load(t.panel());
  t.memory.fail('renameSync', null);
  const file = HOME + '\\settings.json';
  t.memory.put(file, '{}');
  const { renameSync } = t.memory.fs;
  t.memory.fs.renameSync = (from, to) => {
    if (to !== file) return renameSync(from, to);
    t.memory.remove(file);
    throw Object.assign(new Error('write failed'), { code: 'EIO' });
  };
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
  t.memory.fs.renameSync = renameSync;
  await t.time.advance(60000);
  assert.deepEqual([status.settingsReadOnly, status.settingsPending, t.memory.text(file)], [true, false, null]);
});

test('a first-run lock failure that finds completed settings leaves no pending edit', async () => {
  const t = setUp({ args: ['--status'] });
  const file = HOME + '\\settings.json';
  const { openSync } = t.memory.fs;
  t.memory.fs.openSync = (name, ...args) => {
    if (name !== LOCK) return openSync(name, ...args);
    t.memory.fs.openSync = openSync;
    t.memory.put(file, '{"account":"SECOND"}');
    throw Object.assign(new Error('busy'), { code: 'EACCES' });
  };
  await t.start();
  await t.load(t.panel());
  const status = () => t.sentTo(t.panel(), 'aaq:status').at(-1);
  assert.deepEqual([status().settingsReadOnly, status().settingsPending], [false, false]);
  await t.time.advance(60000);
  assert.equal(status().settingsPending, false);
  assert.equal(t.memory.text(file), '{"account":"SECOND"}');
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  assert.deepEqual([t.settingsNow().account, t.settingsNow().alwaysOnTop], ['SECOND', true]);
});

test('a repair during a retry check cannot hide a missing established file', async () => {
  const t = setUp({ args: ['--status'], settings: { account: 'FIRST' } });
  const file = HOME + '\\settings.json';
  const repaired = '{"account":"SECOND"}';
  await t.start();
  await t.load(t.panel());
  t.memory.fail('openSync', 'EACCES', LOCK);
  t.memory.remove(file);
  const { lstatSync } = t.memory.fs;
  t.memory.fs.lstatSync = (target, ...args) => {
    if (target === file) t.memory.put(file, repaired);
    return lstatSync(target, ...args);
  };
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const status = t.sentTo(t.panel(), 'aaq:status').at(-1);
  t.memory.fail('openSync', null);
  await t.time.advance(60000);
  t.trays[0].pick('Quit');
  assert.deepEqual([status.settingsReadOnly, status.settingsPending, t.memory.text(file)], [true, false, repaired]);
});

for (const mode of ['viewer', 'settings']) {
  for (const state of ['missing', 'denied', 'damaged', 'newer', 'valid']) {
    test('an existing settings file is checked again as the first window opens, ' + mode + ' ' + state, async () => {
      const t = setUp({ execPath: mode === 'viewer' ? EXE : SCR,
        args: mode === 'viewer' ? ['--status'] : ['/c'], settings: { noFocus: true } });
      const file = HOME + '\\settings.json';
      const restored = '{"account":"SECOND"}';
      const starting = t.start();
      // The launch read has finished but Electron is not ready yet.
      if (state === 'missing') t.memory.remove(file);
      if (state === 'denied') t.memory.fail('readFileSync', 'EACCES', file);
      if (state === 'damaged') t.memory.put(file, '{');
      if (state === 'newer') t.memory.put(file, '{"v":99}');
      if (state === 'valid') t.memory.put(file, restored);
      await starting;
      await t.load(t.panel());
      const first = t.sentTo(t.panel(), 'aaq:status')[0];
      t.memory.fail('readFileSync', null);
      if (state !== 'valid') t.memory.put(file, restored);
      await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
      await t.time.advance(60000);
      const last = t.sentTo(t.panel(), 'aaq:status').at(-1);
      if (mode === 'viewer') t.trays[0].pick('Quit'); else t.panel().close();
      const valid = state === 'valid';
      const disk = valid ? t.settingsNow() : t.memory.text(file);
      assert.deepEqual([first.settingsReadOnly, first.options.noFocus, last.settingsReadOnly,
        last.settingsPending, last.options.alwaysOnTop, t.app.hasQuit, disk],
      [!valid, true, !valid, false, true, true, valid ? { ...DEFAULTS, account: 'SECOND', alwaysOnTop: true } : restored]);
    });
  }
}

for (const mode of ['viewer', 'settings']) {
  for (const change of ['screensaver', 'application', 'appeared', 'unreadable', 'stable']) {
    test('startup repair checks the files from before Electron was ready, ' + mode + ' ' + change, async () => {
      const t = setUp(mode === 'viewer' ? { args: ['--status'] } : { execPath: SCR, args: ['/c'] });
      t.memory.put(EXE, 'updated app');
      if (change !== 'appeared') t.memory.put(SCR, 'old');
      // File sizes and the simulated clock stay unchanged on replacement.
      const { lstatSync } = t.memory.fs;
      let waiting = false;
      t.memory.fs.lstatSync = (file, ...args) => {
        if (!waiting && file === SCR && change === 'unreadable') throw new Error('temporarily unreadable');
        return lstatSync(file, ...args);
      };
      const starting = t.start();
      waiting = true;
      if (change === 'screensaver' || change === 'appeared') t.memory.put(SCR, 'new');
      if (change === 'application') t.memory.put(EXE, 'another app');
      const before = t.memory.text(SCR);
      await starting;
      const writes = t.memory.changes.filter(([, file]) => file.startsWith(SCR));
      // The settings window runs from the .scr, so it cannot be the one to replace it.
      const repair = change === 'stable' && mode === 'viewer';
      assert.deepEqual([t.memory.text(SCR), writes.length > 0, t.ran, t.errors, Boolean(t.panel())],
        [repair ? 'updated app' : before, repair, [], [], true]);
    });
  }
}

for (const mode of ['viewer', 'settings']) {
  for (const during of ['settings read', 'account search']) {
    test('repair skips a file replaced during the first ' + during + ' in ' + mode, async () => {
      const t = setUp({ settings: {}, ...(mode === 'viewer' ? { args: ['--status'] } : { execPath: SCR, args: ['/c'] }) });
      t.memory.put(EXE, 'updated app');
      t.memory.put(SCR, 'old');
      const disk = t.memory.fs;
      if (during === 'settings read') {
        const read = disk.readFileSync;
        disk.readFileSync = (file, ...args) => {
          if (file === win32.join(HOME, 'settings.json')) {
            disk.readFileSync = read;
            t.memory.put(SCR, 'new');
          }
          return read(file, ...args);
        };
        await t.start();
      } else {
        let release;
        disk.promises.readdir = () => new Promise((resolve) => { release = resolve; });
        await t.start();
        t.memory.put(SCR, 'new');
        release([]);
        await t.time.settle();
      }
      const writes = t.memory.changes.filter(([, file]) => file.startsWith(SCR));
      assert.deepEqual([t.memory.text(SCR), writes, t.errors, Boolean(t.panel())], ['new', [], [], true]);
    });
  }
}

for (const file of [EXE, SCR]) {
  test('repair uses one checked pair for the build decision on ' + win32.extname(file), async () => {
    const t = setUp();
    t.memory.put(EXE, 'this build');
    t.memory.put(SCR, 'this build');
    // A separate lookup for the build could see a temporary replacement.
    const { statSync } = t.memory.fs;
    t.memory.fs.statSync = (name, ...args) => {
      const current = statSync(name, ...args);
      return name === file ? { ...current, size: 1 } : current;
    };
    await t.start();
    assert.deepEqual([t.memory.changes.filter(([, name]) => name.startsWith(SCR)), t.errors, Boolean(t.tank())], [[], [], true]);
  });
}

for (const mode of ['viewer', 'settings']) {
  for (const problem of ['deleted', 'unreadable']) {
    test('repair stops when the file becomes ' + problem + ' during account search in ' + mode, async () => {
      const t = setUp(mode === 'viewer' ? { args: ['--status'] } : { execPath: SCR, args: ['/c'] });
      t.memory.put(EXE, 'updated app');
      t.memory.put(SCR, 'old');
      let release;
      t.memory.fs.promises.readdir = () => new Promise((resolve) => { release = resolve; });
      await t.start();
      if (problem === 'deleted') t.memory.remove(SCR);
      else {
        const { lstatSync } = t.memory.fs;
        t.memory.fs.lstatSync = (file, ...args) => {
          if (file === SCR) throw new Error('temporarily unreadable');
          return lstatSync(file, ...args);
        };
      }
      release([]);
      await t.time.settle();
      const writes = t.memory.changes.filter(([, file]) => file.startsWith(SCR));
      assert.deepEqual([t.memory.text(SCR), writes, t.errors, Boolean(t.panel())],
        [problem === 'deleted' ? null : 'old', [], [], true]);
    });
  }
}

for (const file of [EXE, SCR]) {
  for (const field of ['ino', 'dev', 'birthtimeNs', 'mtimeNs', 'ctimeNs', 'size']) {
    test('startup repair requires reliable ' + field + ' for ' + win32.extname(file), async () => {
      const t = setUp();
      t.memory.put(EXE, 'updated app');
      t.memory.put(SCR, 'old');
      const { lstatSync } = t.memory.fs;
      let waiting = false;
      t.memory.fs.lstatSync = (name, ...args) => {
        const entry = lstatSync(name, ...args);
        // The file ID is unavailable throughout, or just one field changes while waiting.
        if (name === file) {
          if (field === 'ino') entry.ino = 0n;
          else if (waiting) entry[field] += 1n;
        }
        return entry;
      };
      const starting = t.start();
      waiting = true;
      await starting;
      const writes = t.memory.changes.filter(([, name]) => name.startsWith(SCR));
      assert.deepEqual([writes, t.memory.text(SCR), t.errors, Boolean(t.tank())], [[], 'old', [], true]);
    });
  }
}

test('Status stops for a selected copy and retries after the player changes Windows', async () => {
  let current = SCR;
  const t = setUp({ args: ['--status'], selected: () => current });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  await t.ask(t.panel(), 'installScreensaver');
  assert.equal(await t.ask(t.panel(), 'removeScreensaver'), false);
  assert.deepEqual([t.memory.text(SCR), saverOf(t).outcome], ['the app', 'selected']);
  current = 'C:\\Windows\\Other.scr';
  t.memory.put(current, 'other');
  assert.equal(await t.ask(t.panel(), 'removeScreensaver'), true);
  assert.deepEqual([t.memory.text(SCR), t.memory.text(current), saverOf(t).outcome], ['the app', 'other', 'ready']);
  assert.deepEqual(t.ran.slice(1).map(([, [verb]]) => verb), Array(8).fill('query'));
});

for (const newer of ['selected', 'install', 'closed']) {
  test('a late Explorer instruction cannot replace a newer Status result after ' + newer, async () => {
    let release;
    const pending = new Promise((resolve) => { release = resolve; });
    let calls = 0;
    const t = setUp({ args: ['--status'], selected: () => {
      calls++;
      if (calls === 2) return pending;
      return calls > 2 ? SCR : '';
    } });
    t.memory.put(EXE, 'the app');
    await t.start();
    await t.load(t.panel());
    await t.ask(t.panel(), 'installScreensaver');
    const first = t.ask(t.panel(), 'removeScreensaver');
    await t.time.settle();
    assert.equal(calls, 2);
    if (newer === 'selected') await t.ask(t.panel(), 'removeScreensaver');
    if (newer === 'install') await t.ask(t.panel(), 'installScreensaver');
    if (newer === 'closed') {
      t.panel().close();
      t.trays[0].pick('Status');
      await t.load(t.panel());
    }
    release('');
    await first;
    await t.time.settle();
    assert.equal(saverOf(t).outcome, { selected: 'selected', install: 'dialog', closed: null }[newer]);
  });
}

test('starting a fresh check clears an earlier invitation to delete', async () => {
  let release;
  const pending = new Promise((resolve) => { release = resolve; });
  let busy = false;
  const t = setUp({ args: ['--status'], selected: () => busy ? pending : '' });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  await t.ask(t.panel(), 'installScreensaver');
  await t.ask(t.panel(), 'removeScreensaver');
  assert.equal(saverOf(t).outcome, 'ready');
  busy = true;
  const retry = t.ask(t.panel(), 'removeScreensaver');
  await t.time.settle();
  const during = saverOf(t).outcome;
  release(SCR);
  await retry;
  assert.deepEqual([during, saverOf(t).outcome], [null, 'selected']);
});

test('Status displays the physical folder verified for removal', async () => {
  const launch = win32.dirname(EXE);
  const physical = 'C:\\Actual\\Aquarium';
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock, (name) => name.replace(launch, physical));
  const t = setUp({ args: ['--status'], time, memory });
  t.memory.put(EXE, 'the app');
  await t.start();
  await t.load(t.panel());
  await t.ask(t.panel(), 'installScreensaver');
  await t.ask(t.panel(), 'removeScreensaver');
  const status = saverOf(t);
  assert.equal(t.memory.text(win32.join(status.folder, win32.basename(SCR))), 'the app');
  assert.deepEqual([status.outcome, status.folder], ['ready', physical]);
});

for (const [mode, options] of [
  ['full screen', {execPath: SCR, args: ['/s']}],
  ['preview', {execPath: SCR, args: ['/p', '1']}],
  ['unpackaged', {isPackaged: false, args: ['app.asar','--status']}],
  ['Linux', {platform: 'linux', args: ['--status']}],
]) {
  test('skip startup file inspections in ' + mode, async () => {
    const t = setUp(options);
    t.memory.put(SCR, 'old');
    t.memory.put(EXE, 'updated');
    const reads = [];
    const { lstatSync } = t.memory.fs;
    t.memory.fs.lstatSync = (name, ...args) => {
      if (name === SCR || name === EXE) reads.push(name);
      return lstatSync(name, ...args);
    };
    await t.start();
    assert.deepEqual([reads, t.errors], [[], []]);
  });
}

for (const mode of ['viewer', 'settings']) {
  for (const selection of ['ours', 'none']) {
    test('removal checks the original application before Electron readiness in ' + mode + ' with ' + selection, async () => {
      const t = setUp({ ...(mode === 'viewer' ? { args: ['--status'] } : { execPath: SCR, args: ['/c'] }),
        selected: () => selection === 'ours' ? SCR : '' });
      t.memory.put(EXE, 'old build');
      if (mode === 'settings') t.memory.fs.linkSync(EXE, SCR);
      const starting = t.start();
      t.memory.put(EXE, 'new build');
      if (mode === 'settings') t.memory.remove(SCR);
      t.memory.fs.linkSync(EXE, SCR);
      const before = t.memory.changes.length;
      await starting;
      await t.load(t.panel());
      const ok = await t.ask(t.panel(), 'removeScreensaver');
      const changes = t.memory.changes.slice(before).filter(([, name]) => name.startsWith(SCR));
      assert.deepEqual([ok, saverOf(t).outcome, changes, t.ran], [false, 'restart', [], []]);
    });
  }
}

test('a removal request during discovery prevents a delayed automatic replacement', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'a new build');
  t.memory.put(SCR, 'another file');
  let release;
  t.memory.fs.promises.readdir = () => new Promise((resolve) => { release = resolve; });
  await t.start();
  await t.load(t.panel());
  await t.ask(t.panel(), 'removeScreensaver');
  release([]);
  await t.time.settle();
  const writes = t.memory.changes.filter(([, name]) => name.startsWith(SCR));
  assert.deepEqual([t.memory.text(SCR), writes, saverOf(t).outcome], ['another file', [], 'localFile']);
});

test('a failed early lookup cannot acquire a fresh reference when settings open', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'updated app');
  t.memory.fs.linkSync(EXE, SCR);
  const { lstatSync } = t.memory.fs;
  t.memory.fs.lstatSync = (name, ...args) => {
    if (name === EXE) throw new Error('application temporarily unavailable');
    return lstatSync(name, ...args);
  };
  const starting = t.start();
  t.memory.fs.lstatSync = lstatSync;
  await starting;
  await t.load(t.panel());
  const ok = await t.ask(t.panel(), 'removeScreensaver');
  assert.deepEqual([ok, saverOf(t).outcome, t.ran, t.memory.text(SCR)], [false, 'restart', [], 'updated app']);
});

for (const change of ['replacement', 'renamed', 'unreadable']) {
  for (const selected of [false, true]) {
    test('settings removal requires the actual launcher throughout a ' + change + ' with selected ' + selected, async () => {
      const execPath = change === 'renamed' ? win32.join(win32.dirname(SCR), 'Other.scr') : SCR;
      const t = setUp({ execPath, args: ['/c'], selected: () => selected ? SCR : '' });
      t.memory.put(EXE, 'new build');
      if (change !== 'unreadable') t.memory.put(execPath, 'old build');
      if (execPath !== SCR) t.memory.fs.linkSync(EXE, SCR);
      const starting = t.start();
      if (change === 'replacement') {
        t.memory.fs.linkSync(SCR, SCR + '.old');
        t.memory.remove(SCR);
      }
      if (change !== 'renamed') t.memory.fs.linkSync(EXE, SCR);
      const before = t.memory.changes.length;
      await starting;
      await t.load(t.panel());
      const ok = await t.ask(t.panel(), 'removeScreensaver');
      const writes = t.memory.changes.slice(before).filter(([, file]) => file.startsWith(SCR));
      assert.deepEqual([ok, saverOf(t).outcome, writes, t.ran], [false, 'restart', [], []]);
    });
  }
}

for (const selected of [true, false]) {
  test('viewer detects a byte-identical screensaver replacement before removal with selected ' + selected, async () => {
    const t = setUp({ args: ['--status'], selected: () => selected ? SCR : '' });
    t.memory.put(EXE, 'app');
    t.memory.put(SCR, 'app');
    const starting = t.start();
    t.memory.put(SCR, 'app');
    await starting;
    await t.load(t.panel());
    const ok = await t.ask(t.panel(), 'removeScreensaver');
    assert.deepEqual([ok, saverOf(t).outcome, t.ran, t.memory.text(SCR)], [false, 'localFile', [], 'app']);
  });
}

test('a redirected installation folder stops the command before writing or starting Windows', async () => {
  const launch = win32.dirname(EXE);
  let physical = 'C:\\First';
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock, (name) => name.replace(launch, physical));
  const t = setUp({ args: ['--status'], time, memory });

  t.memory.put(EXE, 'one');
  await t.start();
  await t.load(t.panel());
  physical = 'C:\\Second';
  t.memory.put(EXE, 'two');
  await t.ask(t.panel(), 'installScreensaver');
  const status = saverOf(t);
  assert.deepEqual([status.outcome, t.memory.text(SCR), t.ran], ['installation', null, []]);
});

for (const mode of ['viewer', 'settings']) {
  for (const change of ['replaced', 'missing', 'unreadable', 'new app']) {
    test('startup retains the first screensaver reading in ' + mode + ' when ' + change, async () => {
      const t = setUp(mode === 'viewer' ? { args: ['--status'] } : { execPath: SCR, args: ['/c'] });
      t.memory.put(EXE, 'the application');
      if (change !== 'missing') t.memory.put(SCR, 'first copy');
      const { lstatSync } = t.memory.fs;
      let changed = false;
      t.memory.fs.lstatSync = (file, ...args) => {
        if (!changed && change === 'unreadable' && file === SCR) {
          changed = true;
          throw new Error('initial read failed');
        }
        const entry = lstatSync(file, ...args);
        if (!changed && file === EXE) {
          changed = true;
          if (change === 'new app') t.memory.put(EXE, 'another application');
          else t.memory.put(SCR, 'unrelated');
        }
        return entry;
      };
      await t.start();
      await t.load(t.panel());
      const ok = await t.ask(t.panel(), 'removeScreensaver');
      const writes = t.memory.changes.filter(([, name]) => name.startsWith(SCR));
      const expected = change === 'new app' || change === 'unreadable' ? 'first copy' : 'unrelated';
      assert.deepEqual([changed, t.memory.text(SCR), writes, ok, saverOf(t).outcome, t.ran],
        [true, expected, [], false, 'restart', []]);
      assert.ok(t.warnings.some((message) => message.includes('skipping screensaver repair')));
    });
  }
}

for (const mode of ['viewer', 'settings']) {
  test('Status waits for possible startup repair before offering Remove in ' + mode, async () => {
    const t = setUp(mode === 'viewer' ? { args: ['--status'] } : { execPath: SCR, args: ['/c'] });
    const waits = mode === 'viewer'; // only the viewer repairs
    t.memory.put(EXE, 'updated app');
    t.memory.put(SCR, 'old');
    let finish;
    t.memory.fs.promises.readdir = () => new Promise((resolve) => { finish = resolve; });
    await t.start();
    await t.load(t.panel());
    // IPC from a renderer click could arrive after discovery and repair.
    // Record each Status update alongside the actual file at delivery.
    const before = [saverOf(t).repairPending, t.memory.text(SCR)];
    const panel = t.panel();
    const send = panel.webContents.send.bind(panel.webContents);
    const messages = [];
    panel.webContents.send = (channel, value) => {
      if (channel === 'aaq:status') messages.push([value.screensaver.repairPending, t.memory.text(SCR)]);
      return send(channel, value);
    };
    finish([]);
    await t.time.settle();
    const enabled = messages.filter(([pending]) => !pending);
    if (waits) assert.ok(messages.some(([pending]) => pending));
    assert.deepEqual([before, enabled[0], saverOf(t).repairPending],
      [[waits, 'old'], [false, waits ? 'updated app' : 'old'], false]);
  });
}

test('once Use as screensaver has done the work of the repair, Status offers Remove, also while the first account search hangs', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'updated app');
  t.memory.put(SCR, 'old');
  let finish;
  t.memory.fs.promises.readdir = () => new Promise((resolve) => { finish = resolve; });
  await t.start();
  await t.load(t.panel());
  assert.deepEqual([saverOf(t).repairPending, t.memory.text(SCR)], [true, 'old']);
  assert.equal(await t.ask(t.panel(), 'installScreensaver'), true);
  assert.deepEqual([saverOf(t).repairPending, saverOf(t).outcome, t.memory.text(SCR)], [false, 'dialog', 'updated app']);
  t.memory.put(SCR, 'another file');
  finish([]);
  await t.time.settle();
  assert.deepEqual([saverOf(t).repairPending, t.memory.text(SCR)], [false, 'another file'], 'and no repair comes after it');
});

test('a viewer without a screensaver can offer Remove during a stalled account search', async () => {
  const t = setUp({ args: ['--status'] });
  t.memory.put(EXE, 'new app');
  t.memory.fs.promises.readdir = () => new Promise(() => {});
  await t.start();
  await t.load(t.panel());
  assert.equal(saverOf(t).repairPending, false);
});

// --- The tank's look (docs/design/owner-forks.md, "Moonbell HD is the desktop tank's look").

// The viewer with Status open, both pages loaded. tankTold is what the tank page heard last, and look what Status shows.
async function withLook(options = {}) {
  const t = setUp({ args: ['--status'], ...options });
  await t.start();
  await t.load(t.panel());
  if (t.tank()) await t.load(t.tank());
  return { ...t, tankTold: () => t.sentTo(t.tank(), 'aaq:status').at(-1), look: () => t.sentTo(t.panel(), 'aaq:status').at(-1).look,
    choose: (look) => t.ask(t.panel(), 'setOption', 'look', look), says: (word) => t.ask(t.tank(), 'reportLook', word) };
}

// What settings.json can hold of the look: a choice of 2D or of Moonbell, or none. The first is no file at all.
for (const [what, settings, look] of [
  ['no settings yet', undefined, 'moonbell'],
  ['settings without a look', { alwaysOnTop: true }, 'moonbell'],
  ['a look that this version does not know', { look: 'prism' }, 'moonbell'],
  ['a file that does not read', '{', 'moonbell'],
  ['Moonbell', { look: 'moonbell' }, 'moonbell'],
  ['2D', { look: '2d' }, '2d'],
]) {
  test(`with ${what}, the viewer draws ${look === '2d' ? 'in 2D' : 'the Moonbell reef'}, from its first message on, and Status shows that`, async () => {
    const t = await withLook({ settings });
    const reef = look === 'moonbell';
    assert.deepEqual(t.sentTo(t.tank(), 'aaq:status'), [{ state: 'missing', battery: false, ...(reef && REEF) }]);
    assert.deepEqual(t.look(), reef ? { chosen: 'moonbell', problem: 'loading' } : undefined);
    await t.says(look);
    assert.deepEqual(t.look(), reef ? { chosen: 'moonbell', problem: null } : undefined);
  });
}

test('the standard look is no choice of the player\'s: no change writes one down, and only a pick does', async () => {
  const t = await withLook();
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  await t.load(t.tank());
  t.tank().setBounds({ x: 100, y: 100, width: 800, height: 500 });
  await t.time.advance(1000);
  await t.says('failed'); // nor what the page had to do instead
  await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
  const stored = t.settingsNow();
  assert.deepEqual([stored.borderless, stored.alwaysOnTop, stored.window.bounds[5].x, 'look' in stored], [true, true, 100, false]);
  assert.equal(await t.choose('moonbell'), true);
  assert.equal(t.settingsNow().look, 'moonbell');
});

test('with 2D picked the tank page hears nothing of looks, and no other change takes the choice away', async () => {
  const t = await withLook({ settings: { look: '2d' } });
  t.tank().close();
  t.trays[0].pick('Show tank');
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  const heard = t.sentTo(t.panel(), 'aaq:status').length;
  await t.load(t.tank());
  assert.equal(t.sentTo(t.panel(), 'aaq:status').length, heard, 'a tank that loads is no news for Status');
  t.tank().setBounds({ x: 100, y: 100, width: 800, height: 500 });
  await t.time.advance(1000);
  const [first, , second] = t.windows;
  const told = [first, second].map((win) => win.webContents.sent);
  // As the app sent them at commit 3215577, before it knew of looks.
  assert.deepEqual(told, [[['aaq:snapshot', null], ['aaq:status', { state: 'missing', battery: false }]],
    [['aaq:snapshot', null], ['aaq:status', { state: 'missing', battery: false }]]]);
  assert.equal(t.settingsNow().borderless, true);
  assert.equal(t.settingsNow().look, '2d');
  assert.ok(t.sentTo(t.panel(), 'aaq:status').every((status) => !('look' in status)), 'Status shows 2D for that');
});

test('the look picked in Status is stored, told to the tank page at once and to every new one, and 2D takes it away', async () => {
  const t = await withLook({ settings: { look: '2d' } });
  const first = t.tank();
  assert.equal(await t.choose('moonbell'), true);
  assert.equal(t.settingsNow().look, 'moonbell');
  assert.deepEqual(t.tankTold(), { state: 'missing', battery: false, look: 'moonbell', lookPick: 1 });
  assert.equal(t.look().chosen, 'moonbell');
  assert.equal(t.tank(), first, 'the same window');
  assert.ok(t.inFront(t.panel(), t.tank()));
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  await t.load(t.tank());
  assert.notEqual(t.tank(), first);
  assert.equal(t.tankTold().look, 'moonbell');
  assert.equal(await t.choose('2d'), true);
  assert.equal(t.settingsNow().look, '2d', 'and stays so at the next start');
  assert.deepEqual(t.tankTold(), { state: 'missing', battery: false });
  assert.equal(t.look(), undefined);
});

test('picking the look that is already chosen tells the page that it was picked again', async () => {
  const t = await withLook({ settings: { look: 'moonbell' } });
  await t.choose('moonbell');
  assert.equal(t.tankTold().lookPick, 1);
  await t.choose('moonbell');
  assert.equal(t.tankTold().lookPick, 2);
  t.electron.powerMonitor.onBattery = true;
  await t.time.advance(60000);
  assert.deepEqual([t.tankTold().battery, t.tankTold().lookPick], [true, 2], 'other news is no new pick');
});

test('the tank page hears when the PC goes to sleep and when it wakes, but only where it draws with a look', async () => {
  const t = await withLook({ settings: { look: 'moonbell' } });
  const { powerMonitor } = t.electron;
  const awake = t.tankTold();
  const panelHeard = t.sentTo(t.panel(), 'aaq:status').length;
  powerMonitor.emit('suspend');
  assert.deepEqual(t.tankTold(), { ...awake, asleep: true });
  powerMonitor.emit('resume');
  assert.deepEqual(t.tankTold(), awake);
  assert.equal(t.sentTo(t.panel(), 'aaq:status').length, panelHeard, 'it is no news for Status');
  const flat = await withLook({ settings: { look: '2d' } });
  const heard = flat.sentTo(flat.tank(), 'aaq:status').length;
  flat.electron.powerMonitor.emit('suspend');
  flat.electron.powerMonitor.emit('resume');
  assert.equal(flat.sentTo(flat.tank(), 'aaq:status').length, heard);
});

test('Status says why the reef is not on the screen, from what the tank page reports, picked or not', async () => {
  const t = await withLook();
  assert.deepEqual(t.look(), { chosen: 'moonbell', problem: 'loading' }, 'before the page has said anything');
  for (const [word, problem] of [['loading', 'loading'], ['moonbell', null], ['failed', 'failed'], ['slow', 'slow'], ['unsupported', 'unsupported'], ['hidden', null], ['loading', 'loading'], ['moonbell', null]]) {
    await t.says(word);
    assert.deepEqual(t.look(), { chosen: 'moonbell', problem }, word);
  }
  await t.says('failed');
  await t.choose('2d');
  assert.equal(t.look(), undefined);
});

test('a panel opened later is told the problem too, and a new tank window starts without the old one\'s', async () => {
  const t = await withLook({ settings: { look: 'moonbell' } });
  t.panel().close();
  await t.says('unsupported');
  t.trays[0].pick('Status');
  await t.load(t.panel());
  assert.equal(t.look().problem, 'unsupported');
  const old = t.tank();
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  assert.equal(t.look().problem, 'loading', 'the new page has not said anything yet');
  await t.load(t.tank());
  await t.says('moonbell');
  assert.equal(await t.ask(old, 'reportLook', 'failed'), false, 'a last word of the old page, late');
  assert.equal(t.look().problem, null);
});

test('a tank made again while it is minimised stays hidden, and gets the look only when it is shown', async () => {
  const t = await withLook({ settings: { look: 'moonbell' } });
  Object.assign(t.tank(), { minimized: true, visible: false }); // as Windows sees such a window, and Electron says no hide for it
  await t.ask(t.panel(), 'setOption', 'borderless', true);
  await t.load(t.tank());
  assert.equal(t.tank().isVisible(), false);
  assert.deepEqual([t.tankTold(), t.look().problem], [{ state: 'missing', battery: false }, null]);
  t.trays[0].pick('Show tank');
  assert.equal(t.tankTold().look, 'moonbell');
});

test('a tank window that is gone, where there is no tray to close it to, leaves no problem behind in Status', async () => {
  const t = setUp({ args: ['--status'], settings: { look: 'moonbell' } });
  t.electron.Tray = class { constructor() { throw new Error('no tray here'); } };
  await t.start();
  await t.load(t.panel());
  await t.load(t.tank());
  const look = () => t.sentTo(t.panel(), 'aaq:status').at(-1).look;
  await t.ask(t.tank(), 'reportLook', 'failed');
  assert.equal(look().problem, 'failed');
  t.tank().close();
  assert.equal(t.tank(), undefined);
  assert.deepEqual(look(), { chosen: 'moonbell', problem: null });
  await t.ask(t.panel(), 'showTank');
  await t.load(t.tank());
  assert.equal(look().problem, 'loading');
  assert.equal(t.sentTo(t.tank(), 'aaq:status').at(-1).look, 'moonbell');
});

test('the end of the app is no news for Status', async () => {
  const t = await withLook({ settings: { look: 'moonbell' } });
  const { sent } = t.panel().webContents;
  const { length } = sent;
  t.app.quit();
  assert.deepEqual([t.app.hasQuit, sent.length], [true, length]);
});

test('a tank window closed to the tray lets go of the look, and gets it back when it is shown', async () => {
  for (const noFocus of [false, true]) {
    const t = await withLook({ settings: { look: 'moonbell', noFocus } });
    await t.says('failed');
    t.tank().close();
    assert.equal(t.tank().isVisible(), false);
    assert.deepEqual(t.tankTold(), { state: 'missing', battery: false }, 'as for 2D, so the page closes the look');
    assert.deepEqual(t.look(), { chosen: 'moonbell', problem: null }, 'nothing is on the screen, so nothing is wrong with it');
    const first = t.tank();
    await t.ask(t.panel(), 'setOption', 'borderless', true);
    await t.load(t.tank());
    assert.equal(t.tankTold().look, undefined, 'also when its window is made again meanwhile');
    t.trays[0].pick('Show tank');
    assert.equal(t.tankTold().look, 'moonbell');
    first.emit('hide'); // the old window has no say any more
    await t.ask(t.panel(), 'setOption', 'alwaysOnTop', true);
    t.electron.powerMonitor.onBattery = true;
    await t.time.advance(60000);
    assert.deepEqual([t.tankTold().look, t.look().problem], ['moonbell', 'loading']);
  }
});

test('the .scr\'s settings have no tank, so Status shows the choice and never a problem', async () => {
  const t = await withLook({ execPath: SCR, args: ['/c'] });
  assert.equal(await t.choose('moonbell'), true);
  assert.deepEqual(t.look(), { chosen: 'moonbell', problem: null });
  assert.equal(t.settingsNow().look, 'moonbell');
});
