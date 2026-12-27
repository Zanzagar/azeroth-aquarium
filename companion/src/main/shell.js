'use strict';
// The running companion: the tank window, the tray icon, the status panel and the poller behind them (asap-plan.md
// sections 3.1 and 3.2). It ties the modules together and holds what they share: the settings, the saves found, and what
// the panel shows. launch.js starts it once Electron is ready.
//
// No balloons, no notifications and no starting with Windows (brief.md#decided-lean-progression-2026-12-01).
const { createCalls, registerBridge } = require('./bridge.js');
const { readAddonVersion } = require('./addon-version.js');
const { displayChoices, areStacked, tankPlaces } = require('./displays.js');
const { createInstaller } = require('./install.js');
const { parseCopy, formatCopy, readCopy } = require('./last-good.js');
const { wowFolder, saveFile, sameAccount, findSaves, scanSaves } = require('./paths.js');
const { POLL_MS, createPoller } = require('./poller.js');
const { namedFolder, parseSettings, formatSettings, withOption, withAccount, withWindow, optionsOf, lookOf } = require('./settings.js');
const { SETTINGS, LAST_GOOD } = require('./store.js');
const { createTankWindow } = require('./tank-window.js');
const { createOpener, hardenSession, reveal } = require('./windows.js');
const { wowRunning } = require('./wow.js');

// How often it looks for new accounts, asks whether the PC runs on battery, and while the panel is open whether WoW runs,
// and tries again to store a change.
const SLOW_MS = 60000;

// startShell(electron, { ... }) -> { tank, panel, copy }, which give the two windows and the copy on show now. folder is the
// WoW folder of this session. wowFolders lists those that nothing may be written in, and grows here. execPath is the running
// .exe or .scr. firstRun says that there is no settings.json yet. smoke is the one save file the headless
// smoke watches (smoke.js), else null: then there is no tray, and the WoW folder is left alone. onRequest hears of every
// address a page asks for. onSecondStart(listener) is told what each second start of the viewer wants, those before now too.
async function startShell(electron, {
  screensaverLaunch, loadHelper, mode, showStatus, firstRun, settingsReadOnly, settings: firstSettings, folder, wowFolders, dir, store, platform, execPath, fs, path, clock, timers, programs, warn, smoke, onSecondStart, onRequest,
}) {
  const { app, Menu, powerMonitor, Tray, screen } = electron;
  const appPath = app.getAppPath();
  const icon = path.join(appPath, 'assets', platform === 'win32' ? 'icon.ico' : 'icon.png');
  const files = { fs: fs.promises, path };

  let settings = firstSettings;
  let saves = []; // every account's save, newest first
  let watched; // the file the poller watches: undefined before the first search, null when there is none
  let refused = false; // whether the last search found no save because Windows did not let us look (paths.js)
  let wow = null; // whether WoW runs; null when nobody can tell
  let addon = null; // the installed addon's version
  let battery = powerMonitor.isOnBatteryPower();
  let asking = false; // whether one of the two is still at it. Then nothing on show may say what to do with the files
  let outcome = null; // how "Use as screensaver" or "Remove screensaver" went (install.js), until the panel is closed
  let panel = null;
  let tray = null;
  // The unpackaged headless smoke exercises normal tray controls without a desktop.
  const needsFrame = () => tray === null && !smoke;
  let quitting = false;
  let nextSearch = null;
  let nextBattery = null;
  let nextCheck = null;

  hardenSession(electron, { appPath, fs, path, onRequest });
  Menu.setApplicationMenu(null);
  const { WATER } = await import('../renderer/palette.js');
  const lastGood = await readCopy({ store, timers, warn }); // before anything shows
  const { openPage, tell } = createOpener(electron, { appPath, icon, background: WATER.day.bottom, path, warn });

  // --- The look of the tank: Moonbell, unless the player picked 2D. With 2D neither page is told anything of it.
  let lookPicks = 0; // how often one was picked here: picking it again is how a player tries it once more after an error
  let drawn = '2d'; // what the tank's page last said it draws (bridge.js, DRAWN)
  let asleep = false; // the PC, from when Windows says that it will be until it says that it woke
  let tankClosed = true; // not shown yet, or closed, to the tray or for good; but not one that is only minimised or covered

  // For the tank's page. While its window is closed the page lets go of all that the look holds, as with 2D.
  function tankLook() {
    const look = lookOf(settings);
    return look === '2d' || tankClosed ? {} : { look, lookPick: lookPicks, ...(asleep && { asleep }) };
  }
  // A look has to know why its page had no frame for a while: a PC that slept is not too slow for it (look/guard.js).
  for (const [event, sleeps] of [['suspend', true], ['resume', false]]) {
    powerMonitor.on(event, () => {
      asleep = sleeps;
      if (tankLook().look) tellTank();
    });
  }

  // For Status, with the reason why the tank on the screen is in 2D all the same: loading, unsupported, failed or slow,
  // else null.
  function panelLook() {
    const chosen = lookOf(settings);
    if (chosen === '2d') return {};
    const fine = tankClosed || drawn === chosen || drawn === 'hidden';
    return { look: { chosen, problem: fine ? null : drawn === '2d' ? 'loading' : drawn } }; // in 2D it has not started yet
  }

  function sawLook(word) {
    drawn = word;
    tellPanel();
  }

  function openTank(...how) {
    const win = openPage(...how);
    drawn = '2d'; // as every page starts
    tankClosed = true;
    for (const [event, closed] of [['show', false], ['hide', true], ['closed', true]]) {
      win.on(event, () => {
        if (win !== tank.win() || quitting) return; // one that another has replaced, or the end of the app
        tankClosed = closed;
        if (lookOf(settings) === '2d') return;
        tellTank();
        tellPanel();
      });
    }
    return win;
  }

  // --- Settings. This copy of the app follows its own: what settings.json held when it started, and the changes made here
  // since. The file gets each change too, made to what it holds at that moment, because the viewer and the .scr's settings
  // can both be open, and neither may undo the other's. A change that could not be stored holds here all the same, and is
  // stored with the next one, within a minute, or on quitting. A file we can no longer read
  // is different. Keep edits in memory and never queue them for this run.
  let unsaved = [];
  let nextStore = null;

  function change(edit) {
    settings = edit(settings);
    if (settingsReadOnly) return;
    unsaved.push(edit);
    storeChanges();
  }

  // What a text of settings.json says, or null when this version can use none of it. The WoW folder it names may be another one
  // than this copy started with. Then nothing is written in either from now on, also when the rest of the file is of no use here.
  // The file is looked at when the settings are saved and when the screensaver is made or updated, by the same rules each time.
  function parseStored(text) {
    const stored = parseSettings(text, path, null);
    const named = namedFolder(text, path) ?? (stored && wowFolder());
    if (named && !wowFolders.includes(named)) wowFolders.push(named);
    return stored;
  }

  // At startup and after a failed write, keep edits in memory if a
  // settings file we have already seen is no longer readable.
  function canSaveSettings() {
    try {
      const text = store.read(SETTINGS, firstRun);
      if (text === null) return firstRun;
      firstRun = false; // This lookup may be our first sight of the file.
      return parseStored(text) !== null;
    } catch {
      return false;
    }
  }

  function storeChanges() {
    const wasPending = nextStore !== null;
    timers.clearTimeout(nextStore);
    if (settingsReadOnly || (!firstRun && !unsaved.length)) return;
    try {
      const readable = store.change(SETTINGS, (text) => {
        // Only the initial creation may start from a missing file.
        // Another copy may have created it while Electron started.
        // Once seen, it stays protected even if this write fails.
        if (text !== null) firstRun = false;
        const current = firstRun && text === null ? settings : parseStored(text);
        if (!current) {
          settingsReadOnly = true;
          return null;
        }
        if (text !== null && !unsaved.length) return null;
        return formatSettings(unsaved.reduce((all, edit) => edit(all), current));
      }, firstRun, (text) => parseStored(text) !== null);
      if (!readable) settingsReadOnly = true;
      nextStore = null;
    } catch (err) {
      warn(`${SETTINGS} could not be stored: ${err.message}`);
      settingsReadOnly = settingsReadOnly || !canSaveSettings();
      // Another copy can finish the first save before the retry
      // check. Without an edit of our own there is nothing left to do.
      const needed = firstRun || unsaved.length > 0;
      nextStore = settingsReadOnly || !needed ? null : timers.setTimeout(storeChanges, SLOW_MS);
    }
    if (nextStore === null) {
      firstRun = false;
      unsaved = [];
    }
    if (panel && (settingsReadOnly || wasPending !== (nextStore !== null))) tellPanel();
  }

  // The panel sends a player whose WoW is elsewhere to this file, so it is there to edit from the first run.
  // Electron may have waited since launch read the file. Check before
  // opening a window. Keep this copy's options even if another copy
  // has since saved a valid change.
  function checkSettings() {
    if (firstRun) storeChanges();
    else if (!settingsReadOnly && !canSaveSettings()) settingsReadOnly = true;
  }
  checkSettings();

  // --- The save and its snapshots.
  // Another copy of the app may have stored a newer tank of this account since. So the backup is changed as the settings are:
  // under the lock, by what the file holds at that moment. One that was saved as late or later stays, by the server's time: a number
  // alone cannot tell, for they start again at 1 with a wiped or reinstalled WTF folder, and a late try may hold an old high one.
  function keepBackup(copy) {
    const stored = store.change(LAST_GOOD, (text) => {
      const there = parseCopy(text);
      const own = there && sameAccount(there.account, copy.account) ? there.payload : null;
      return !own || copy.payload.savedAt > own.savedAt ? formatCopy(copy) : null;
    });
    if (!stored) throw new Error(`${LAST_GOOD} changed during the save`);
  }

  const poller = createPoller({
    fs: fs.promises,
    clock,
    timers,
    copies: { save: async (copy) => keepBackup(copy) },
    copy: lastGood,
    onSnapshot: (payload) => tell(tank.win(), 'aaq:snapshot', payload),
    onStatus: () => {
      tellTank();
      tellPanel();
    },
    warn,
  });

  // A page that cannot be told, for it was lost just now, is no reason to keep the same news from Status.
  function tellTank() {
    const status = { state: poller.view().state, battery, ...tankLook() };
    try {
      tell(tank.win(), 'aaq:status', status);
    } catch (err) {
      warn(`The tank could not be told how the save reads: ${err.message}`);
    }
  }

  // Electron tells of a change to battery power on macOS only, so it is asked.
  function checkBattery() {
    if (quitting) return;
    nextBattery = timers.setTimeout(checkBattery, SLOW_MS);
    const now = powerMonitor.isOnBatteryPower();
    if (now === battery) return;
    battery = now;
    tellTank();
  }

  // The save to watch: the picked account's, there yet or not, else the one saved last.
  function watchChosen() {
    const { account } = settings;
    const save = account === null ? saves[0] : { account, file: saveFile(folder, account, { path }) };
    const file = save ? save.file : null;
    const none = refused ? 'unreadable' : 'missing';
    if (file === watched && (save || poller.view().state === none)) return;
    watched = file;
    poller.watch(save ? { account: save.account, file } : null, none);
  }

  let listings = 0; // the searches started. One that is no longer the latest when it ends does nothing
  let leaving = false; // Newest save was just chosen: a save that cannot be looked up is then left for any that can

  async function search() {
    const mine = ++listings;
    const file = watched;
    const { saves: found, uncertain, refused: blocked } = await scanSaves(folder, files, file);
    if (quitting || mine !== listings) return;
    // Status can offer readable alternatives even when we cannot tell
    // whether the current save still wins. Keep polling it in that case,
    // unless the player wants the newest instead and there is one.
    saves = found;
    refused = blocked;
    if (file === watched && (!file || !uncertain || (leaving && found.length > 0))) {
      leaving = false;
      watchChosen();
    }
    tellPanel();
    timers.clearTimeout(nextSearch);
    // With nothing to watch yet, the first save shows within seconds.
    nextSearch = timers.setTimeout(search, watched === null ? POLL_MS : SLOW_MS);
  }

  function checkSave(save) {
    if (quitting) throw new Error('cannot check a save during shutdown');
    return files.fs.stat(save.file);
  }

  // The account to pin, or null for the newest save. The list can be a minute old, so the watch moves to the newest once a
  // new one is in.
  function chooseAccount(account) {
    if (quitting) throw new Error('cannot select a save during shutdown');
    change((s) => withAccount(s, account));
    leaving = account === null;
    if (leaving) search();
    else watchChosen();
    tellPanel(); // the watch may stay where it is, or move later
  }

  // --- The tank window.
  const tank = createTankWindow({
    openPage: openTank,
    screen,
    timers,
    // Without a tray the tank needs a taskbar entry and its own
    // close button. Keep the requested options for the next viewer.
    settings: () => !needsFrame() ? settings : { ...settings, borderless: false, noFocus: false },
    keepWindow: (edit) => change((s) => withWindow(s, edit(s.window))),
    hides: () => tray !== null && !quitting,
    onLoad() {
      const { copy } = poller.view();
      tell(tank.win(), 'aaq:snapshot', copy && copy.payload);
      tellTank();
    },
  });

  // An always-on-top tank would cover the panel where its options are, and so would a tank just made again. So the panel
  // is on top whenever the tank is, and comes forward after each change.
  function setOption(name, value) {
    change((s) => withOption(s, name, value));
    tank.applyOptions();
    if (name === 'look') {
      lookPicks += 1;
      tellTank();
    }
    if (panel) {
      panel.setAlwaysOnTop(settings.alwaysOnTop);
      panel.moveTop();
    }
    tellPanel();
  }

  // --- The screensaver. Only the Windows app can be one: a run from the sources has no .exe of its own.
  function screensaverWent(how, more = false) {
    outcome = how;
    asking = more;
    tellPanel();
  }

  async function windowsOnly() {
    screensaverWent('windowsOnly');
    throw new Error('only the Windows app can be a screensaver');
  }

  // The WoW folders to keep the screensaver out of, or null when settings.json cannot tell, now or earlier in this session. It
  // is looked at each time, for the player may have changed it since this copy started.
  function foldersToAvoid() {
    checkSettings();
    return settingsReadOnly ? null : wowFolders;
  }

  // A click crosses IPC. If the initial search finishes before the click
  // arrives, synchronous repair could replace a file after the click.
  // Offer removal only after this instance can no longer start repair.
  let repairPending = Boolean(screensaverLaunch?.repair);
  const screensaver = platform === 'win32' && app.isPackaged
    ? createInstaller({ ...screensaverLaunch, loadHelper, execPath, wowFolder: foldersToAvoid, programs, tell: screensaverWent, warn, fs, path,
      begin() {
        repairPending = false; // either button takes the repair's place (install.js), however long the search still takes
        screensaverWent(null, true);
      } })
    : { install: windowsOnly, remove: windowsOnly, repair: () => {}, earlier: () => null, isOutdated: () => false };

  // display-metrics-changed: Windows moved one, say, which can take the one tank across all of them away.
  for (const change of ['display-added', 'display-removed', 'display-metrics-changed']) screen.on(change, () => tellPanel());

  // --- The status panel. What it is told; renderer/status-text.js puts it in words.
  function panelStatus() {
    const { save: followed, state, stale, copy, backupPending } = poller.view();
    // Status compares names and paths as they are written, so an account gets one spelling here: its folder's, once that is found.
    const save = followed && (saves.find(({ account }) => sameAccount(account, followed.account)) ?? followed);
    const own = copy && save && sameAccount(copy.account, save.account);
    return {
      state,
      stale,
      copy: copy && { account: own ? save.account : copy.account, savedAt: copy.payload.savedAt, clockOffset: copy.payload.clockOffset, seq: copy.payload.seq },
      backupPending,
      save: save && { account: save.account, file: save.file },
      saves: saves.map(({ account, file }) => ({ account, file })),
      pinned: settings.account !== null,
      wowFolder: folder,
      settingsFile: path.join(dir, SETTINGS),
      settingsReadOnly,
      settingsPending: !settingsReadOnly && nextStore !== null,
      wow,
      addon,
      options: optionsOf(settings),
      ...panelLook(),
      noTray: needsFrame(),
      screensaver: {
        repairPending,
        displays: displayChoices({ displays: screen.getAllDisplays(), primaryId: screen.getPrimaryDisplay().id, saved: settingsReadOnly ? null : settings.screensaverDisplay }),
        stacked: areStacked(screen.getAllDisplays()),
        folder: screensaver.launchFolder ?? path.dirname(execPath),
        earlier: asking ? null : screensaver.earlier(),
        // Nobody may follow advice to delete a file that has since been replaced.
        outcome: (outcome === 'ready' || outcome === 'absent') && screensaver.isOutdated() ? 'outdated' : outcome,
      },
    };
  }

  function tellPanel() {
    const status = panelStatus();
    // A lost renderer at load or during a retry cannot change the
    // outcome of the save. A reopened panel receives current status.
    try {
      tell(panel, 'aaq:status', status);
    } catch (err) {
      warn(`Status could not be updated: ${err.message}`);
    }
  }

  // The screensaver goes by what settings.json says of its display, and the player may have picked another one in the .scr's settings
  // since. So Status shows that, with the changes made here that the file does not have yet. All other settings are this copy's own.
  // Until the first save is done, that alone looks at the file, for once it was seen it must never be made anew.
  function readDisplay() {
    if (settingsReadOnly || firstRun) return;
    try {
      const stored = parseStored(store.read(SETTINGS));
      if (stored) settings = { ...settings, screensaverDisplay: unsaved.reduce((all, edit) => edit(all), stored).screensaverDisplay };
    } catch {
      // The next change, or the next use of the screensaver button, finds out what is wrong with the file, and says so.
    }
  }

  // Asked only while the panel is open to show the answers. One that takes long never replaces a newer one, such as that of a panel
  // opened since.
  let asks = 0;
  let answered = 0;
  async function check() {
    const mine = ++asks;
    timers.clearTimeout(nextCheck);
    nextCheck = timers.setTimeout(check, SLOW_MS);
    readDisplay();
    const facts = await Promise.all([wowRunning(programs.run), readAddonVersion(folder, files)]);
    if (mine < answered) return;
    answered = mine;
    [wow, addon] = facts;
    tellPanel();
  }

  function openStatus() {
    if (!panel) {
      const height = Math.min(820, screen.getPrimaryDisplay().workArea.height);
      panel = openPage('status.html', { width: 560, height, minWidth: 380, minHeight: 360 }, tellPanel);
      panel.on('closed', () => {
        panel = null;
        screensaver.cancel?.();
        outcome = null;
        asking = false;
        timers.clearTimeout(nextCheck);
      });
      if (!smoke) check();
      if (!smoke && watched !== undefined) search();
    }
    panel.setAlwaysOnTop(settings.alwaysOnTop);
    reveal(panel, true);
  }

  async function openSaveFolder() {
    const { save } = poller.view();
    if (!save) throw new Error('there is no save yet');
    const problem = await electron.shell.openPath(path.dirname(save.file));
    if (problem) throw new Error(problem);
  }

  // --- The app.
  const quit = () => app.quit();

  app.on('before-quit', () => {
    quitting = true;
    tank.rest();
    if (firstRun || unsaved.length > 0) storeChanges();
    poller.stop();
    for (const timer of [nextSearch, nextStore, nextBattery]) timers.clearTimeout(timer);
  });
  app.on('window-all-closed', () => { if (tray === null) quit(); });

  registerBridge(electron.ipcMain, createCalls({
    showTank: tank.show, openStatus, quit, openSaveFolder, findSaves: () => findSaves(folder, files), checkSave, chooseAccount,
    findDisplays: () => tankPlaces(screen.getAllDisplays()), setOption, installScreensaver: screensaver.install, removeScreensaver: screensaver.remove, sawLook,
  }), warn);

  // Without a tray icon to bring it back, closing the tank quits the app instead of hiding it.
  function makeTray() {
    try {
      tray = new Tray(icon);
      tray.setToolTip('Azeroth Aquarium');
      tray.setContextMenu(Menu.buildFromTemplate([
        { label: 'Show tank', click: () => tank.show() },
        { label: 'Status', click: () => openStatus() },
        { label: 'Quit', click: () => quit() },
      ]));
      tray.on('click', () => tank.show());
    } catch (err) {
      const partial = tray;
      tray = null;
      warn(`no tray icon: ${err.message}`);
      try {
        partial?.destroy();
      } catch (cleanup) {
        warn(`could not remove the tray icon: ${cleanup.message}`);
      }
    }
  }

  if (mode === 'viewer') {
    if (!smoke) makeTray();
    tank.show();
  }
  if (showStatus || smoke) openStatus();
  onSecondStart((data) => {
    tank.show();
    if (data && data.showStatus === true) openStatus();
  });
  if (smoke) poller.watch({ account: 'smoke', file: smoke });
  else {
    // A directory read can stall while the tank is still animating.
    nextBattery = timers.setTimeout(checkBattery, SLOW_MS);
    // A saved account already identifies its file. Let the tank
    // load it while Status looks for the other accounts.
    if (settings.account !== null) watchChosen();
    await search();
  }
  if (!quitting) screensaver.repair(); // last, once the other accounts are found
  // An update that was cut short can leave Windows without its screensaver, and nobody would look in Status for that.
  if (!quitting && mode === 'viewer' && screensaver.earlier() === 'only') openStatus();
  if (repairPending) {
    repairPending = false;
    tellPanel();
  }
  return { tank: tank.win, panel: () => panel, copy: () => poller.view().copy };
}

module.exports = { startShell };
