'use strict';
// The running screensaver, the .scr with /s (asap-plan.md sections 3.1 and 3.5): a window over the whole of every display,
// with the tank at night on the chosen one and night water on the others, until somebody is back (exitpolicy.js). It reads
// the save once, and shows the last good copy when the save does not read. It writes nothing, and its pages can ask for
// nothing: no bridge answers them here. The power plan decides when the displays go off, for nothing here keeps them on.
const { decode } = require('../shared/aaq1.js');
const { judge, accepts } = require('../shared/snapshot.js');
const { planWindows } = require('./displays.js');
const { createExitPolicy } = require('./exitpolicy.js');
const { parseCopy } = require('./last-good.js');
const { saveFile, sameAccount, scanSaves } = require('./paths.js');
const { LAST_GOOD } = require('./store.js');
const { createOpener, hardenSession, reveal } = require('./windows.js');

// { save, refused }: the picked account's save, there or not, else the one saved last. save is null when there is none, and
// refused whether that is only because Windows did not let us look (paths.js).
async function chosenSave({ account, folder, files }) {
  if (account !== null) return { save: { account, file: saveFile(folder, account, files) } };
  const { saves, refused } = await scanSaves(folder, files);
  return { save: saves[0] ?? null, refused };
}

// readTank({ account, folder, copy, files }) -> { payload, state }: the AAQ 1 payload to show, or null, and how the save
// read, by the same rules as poller.js. copy is the last good one, { account, payload }, or null, whichever account it is of.
async function readTank({ account, folder, copy, files }) {
  const { save, refused } = await chosenSave({ account, folder, files });
  const last = copy && copy.payload;
  if (save === null) return { payload: last, state: refused ? 'unreadable' : 'missing' };
  let result;
  try {
    result = decode(await files.fs.readFile(save.file));
  } catch (err) {
    return { payload: last, state: err.code === 'ENOENT' ? 'missing' : 'unreadable' };
  }
  const own = copy && sameAccount(copy.account, save.account) ? last : null; // seq counts within one account
  const better = result.status === 'ok' && accepts(judge(own, result.payload));
  return { payload: better ? result.payload : last, state: result.status };
}

async function startScreensaver(electron, { settings, folder, store, fs, path, clock, timers, warn }) {
  const { app, Menu, powerMonitor, screen } = electron;
  const appPath = app.getAppPath();
  const policy = createExitPolicy({ startedAt: clock() });
  let shown = null; // readTank's answer, once there is one
  let battery = powerMonitor.isOnBatteryPower();
  let nextLook = null;
  let ended = false;

  hardenSession(electron, { appPath, fs, path, onRequest: () => {} });
  Menu.setApplicationMenu(null);
  const { WATER } = await import('../renderer/palette.js');
  const { openPage, tell } = createOpener(electron, { appPath, background: WATER.night.bottom, path, warn });

  // Once: exiting closes the windows, and each of them says so again.
  function end() {
    if (ended) return;
    ended = true;
    timers.clearTimeout(nextLook);
    app.exit(0);
  }

  const tellTank = ({ win, tank }) => { if (tank && shown) tell(win, 'aaq:snapshot', shown.payload); };
  const tellStatus = ({ win, tank }) => tell(win, 'aaq:status', { state: tank && shown ? shown.state : null, battery });

  // An input event as the exit policy takes it. Electron tells the mouse's place in units of the display it is on, so two
  // pixels on the line between displays of different scales can be hundreds of units apart. Hence the real pixels.
  const mouse = () => screen.dipToScreenPoint(screen.getCursorScreenPoint());
  const onDesktop = ({ type }) => (type === 'mouseMove' ? { type, ...mouse() } : { type });

  function cover({ bounds, tank }) {
    const page = { tank, win: null };
    page.win = openPage(tank ? 'index.html?night=1' : 'index.html?night=1&water=1', { ...bounds, frame: false, roundedCorners: false, skipTaskbar: true }, () => {
      tellTank(page);
      tellStatus(page);
    });
    const { win } = page;
    // Again, now that the window is on its display: Electron may size a new window by another display's scale [L].
    win.setBounds(bounds);
    win.setAlwaysOnTop(true, 'screen-saver');
    win.setFullScreen(true);
    win.webContents.on('input-event', (_event, input) => { if (policy.sawInput(onDesktop(input), clock())) end(); });
    win.on('closed', end);
    return page;
  }

  const pages = planWindows({ displays: screen.getAllDisplays(), primaryId: screen.getPrimaryDisplay().id, saved: settings.screensaverDisplay }).map(cover);
  for (const { win, tank } of pages) reveal(win, tank); // the tank's window takes the keys

  function look() {
    const seconds = powerMonitor.getSystemIdleTime();
    policy.sawRest(seconds, mouse);
    const at = clock();
    if (policy.sawIdle(seconds, at)) {
      end();
      return;
    }
    // Arm the timer before checking power or talking to the pages.
    nextLook = timers.setTimeout(look, policy.nextDelay(at));
    const now = powerMonitor.isOnBatteryPower(); // Electron tells of a change to battery power on macOS only
    if (now !== battery) {
      battery = now;
      pages.forEach(tellStatus);
    }
  }
  look(); // now that the windows are shown

  let copy = null;
  try {
    copy = parseCopy(store.read(LAST_GOOD));
  } catch (err) {
    warn(`${LAST_GOOD} could not be read: ${err.message}`);
  }
  shown = await readTank({ account: settings.account, folder, copy, files: { fs: fs.promises, path } });
  pages.forEach(tellTank);
  pages.forEach(tellStatus);
}

module.exports = { startScreensaver };
