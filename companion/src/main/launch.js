'use strict';
// How the companion starts: the mode, then everything that must be settled before Electron is ready (asap-plan.md
// section 3.5). Everything it uses can be passed in, so tests run it on a stand-in for Electron.
const nodeFs = require('node:fs');
const nodePath = require('node:path');
const { SCHEME } = require('./app-protocol.js');
const { dataDir } = require('./dirs.js');
const { captureLaunch } = require('./install.js');
const { modeOf } = require('./mode.js');
const { wowFolder } = require('./paths.js');
const { createPrograms } = require('./programs.js');
const { startScreensaver } = require('./screensaver.js');
const { namedFolder, parseSettings } = require('./settings.js');
const { startShell } = require('./shell.js');
const { smokeFile, runSmoke } = require('./smoke.js');
const { SETTINGS, createStore } = require('./store.js');

function launch(electron, {
  env = process.env, platform = process.platform, execPath = process.execPath, argv = process.argv, fs = nodeFs, path = nodePath,
  clock = () => performance.now(), timers = { setTimeout, clearTimeout }, programs = createPrograms(), warn = (text) => console.warn(text),
  out = process.stdout, loadHelper,
} = {}) {
  const { app, dialog, protocol } = electron;
  const { mode, showStatus } = modeOf(execPath, argv.slice(app.isPackaged ? 1 : 2));
  // Windows' preview thumbnail stays blank in DC1.
  if (mode === 'preview') {
    app.exit(0);
    return;
  }
  const saver = mode === 'screensaver';

  // The smoke keeps the app's own files beside its app.asar, in the build folder. A packaged app has no smoke.
  const smoke = app.isPackaged ? null : smokeFile(argv);

  async function start() {
    // Only a packaged Windows viewer or settings window will try to repair an existing screensaver.
    const screensaverLaunch = platform === 'win32' && app.isPackaged && !saver
      ? captureLaunch({ execPath, fs, path, warn }) : null;
    const requests = [];
    const dir = smoke ? path.join(path.dirname(app.getAppPath()), 'data') : dataDir({ env, fallback: () => app.getPath('appData'), path });
    let wowFolders = [wowFolder()]; // nothing is ever written in these. The shell adds those that settings.json names later
    const store = createStore({ dir, wowFolder: () => wowFolders, warn, fs, path });
    let text = null;
    let firstRun = false;
    try {
      text = store.read(SETTINGS);
      firstRun = text === null;
    } catch (err) {
      warn(`${SETTINGS} could not be read, so this run uses the defaults: ${err.message}`);
    }
    // A missing file is created on first use. A failed read or parse must survive
    // the entire session, including changes to the window position on exit.
    const parsed = parseSettings(text, path, null);
    const settingsReadOnly = !firstRun && parsed === null;
    const settings = parsed ?? parseSettings(null, path);
    const folder = wowFolder(settings.wowFolder);
    wowFolders = [...new Set([folder, namedFolder(text, path) ?? folder])];

    // Everything down to whenReady() happens at once, while Electron still takes it. Its folder must exist first
    // (Electron's documentation of setPath).
    app.setPath('userData', store.makeFolder(mode));
    // No page of ours names a remote host, so no name needs looking up. This stops Chromium's own background requests,
    // which no request filter sees, at the first step.
    app.commandLine.appendSwitch('host-resolver-rules', 'MAP * ~NOTFOUND');
    protocol.registerSchemesAsPrivileged([SCHEME]);
    // One viewer at a time. The lock lives in the viewer's data folder, so it comes after that is set.
    if (mode === 'viewer' && !app.requestSingleInstanceLock({ showStatus })) {
      app.quit();
      return;
    }
    // A second start says what it wants to the first one and ends. The first one hears it from here on, and answers once its
    // windows are there.
    const early = [];
    let answer = (data) => { early.push(data); };
    const onSecondStart = (listener) => { answer = listener; early.forEach(listener); };
    if (mode === 'viewer') app.on('second-instance', (_event, _argv, _cwd, data) => answer(data));

    await app.whenReady();
    if (saver) {
      await startScreensaver(electron, { settings, folder, store, fs, path, clock, timers, warn });
      return;
    }
    const shell = await startShell(electron, { screensaverLaunch, loadHelper, mode, showStatus, firstRun, settingsReadOnly, settings, folder, wowFolders, dir, store, platform, execPath, fs, path, clock, timers, programs, warn,
      smoke, onSecondStart, onRequest: smoke ? (url) => requests.push(url) : () => {} });
    if (smoke) await runSmoke({ app, shell, requests, clock, timers, out });
  }

  // A companion that did not start has no window and no tray, so it must not stay on. It says why, then ends. The smoke
  // runs with no display, where a message box would crash instead, and the screensaver with nobody there to close one.
  start().catch((err) => {
    const why = `The companion could not start: ${err.message}`;
    if (smoke || saver) warn(why); else dialog.showErrorBox('Azeroth Aquarium', why);
    app.exit(1);
  });
}

module.exports = { launch };
