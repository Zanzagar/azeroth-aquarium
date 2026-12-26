'use strict';
// The running screensaver, the .scr with /s (asap-plan.md sections 3.1 and 3.5): a window over the whole of every display,
// with the tank at night on the chosen one and the same scenery without fish on the others, until somebody is back
// (exitpolicy.js). It reads the save once, and shows the last good copy when the save does not read. It writes nothing, and
// its pages can ask for nothing: no bridge answers them here. The power plan decides when the displays go off, for nothing
// here keeps them on.
const { decode } = require('../shared/aaq1.js');
const { judge, accepts } = require('../shared/snapshot.js');
const { planWindows } = require('./displays.js');
const { createExitPolicy } = require('./exitpolicy.js');
const { parseCopy } = require('./last-good.js');
const { saveFile, findSaves } = require('./paths.js');
const { lookOf } = require('./settings.js');
const { LAST_GOOD } = require('./store.js');
const { createOpener, hardenSession, reveal } = require('./windows.js');

// The picked account's save, there or not, else the one saved last; null when there is none.
async function chosenSave({ account, folder, files }) {
  return account === null ? (await findSaves(folder, files))[0] ?? null : { account, file: saveFile(folder, account, files) };
}

// readTank({ account, folder, copy, files }) -> { payload, state }: the AAQ 1 payload to show, or null, and how the save
// read, by the same rules as poller.js. copy is the last good one, { account, payload }, or null, whichever account it is of.
async function readTank({ account, folder, copy, files }) {
  const save = await chosenSave({ account, folder, files });
  const last = copy && copy.payload;
  if (save === null) return { payload: last, state: 'missing' };
  let result;
  try {
    result = decode(await files.fs.readFile(save.file));
  } catch (err) {
    return { payload: last, state: err.code === 'ENOENT' ? 'missing' : 'unreadable' };
  }
  const own = copy && copy.account === save.account ? last : null; // seq counts within one account
  const better = result.status === 'ok' && accepts(judge(own, result.payload));
  return { payload: better ? result.payload : last, state: result.status };
}

async function startScreensaver(electron, { settings, folder, store, fs, path, clock, timers, warn }) {
  const { app, Menu, powerMonitor, screen } = electron;
  const appPath = app.getAppPath();
  const policy = createExitPolicy({ startedAt: clock() });
  let shown = null; // readTank's answer, once there is one
  let battery = powerMonitor.isOnBatteryPower();
  let asleep = false; // the PC, from when Windows says that it will be until it says that it woke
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

  // The look that every display's page draws with: Moonbell, unless the player picked 2D. Each page goes back to 2D by itself
  // where the look cannot be (renderer/look/painter.js), so one display's trouble is not another's.
  function lookNow() {
    const look = lookOf(settings);
    return look === '2d' ? {} : { look, ...(asleep && { asleep }) };
  }

  // Only the tank's page hears of the save. The others show scenery alone (owner-forks.md#decided-both-monitors-2026-12-25),
  // which their address says from the start.
  const tellTank = ({ win, tank }) => { if (tank && shown) tell(win, 'aaq:snapshot', shown.payload); };
  const tellStatus = ({ win, tank }) => tell(win, 'aaq:status', { state: tank && shown ? shown.state : null, battery, ...lookNow() });

  // A page with a look has to know why it had no frame for a while (shell.js).
  for (const [event, sleeps] of [['suspend', true], ['resume', false]]) {
    powerMonitor.on(event, () => {
      asleep = sleeps;
      if (lookNow().look) pages.forEach(tellStatus);
    });
  }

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
    win.webContents.on('input-event', (_event, input) => { if (policy.sawInput(win, input, clock())) end(); });
    win.on('closed', end);
    return page;
  }

  const pages = planWindows({ displays: screen.getAllDisplays(), primaryId: screen.getPrimaryDisplay().id, saved: settings.screensaverDisplay }).map(cover);
  for (const { win, tank } of pages) reveal(win, tank); // the tank's window takes the keys

  function look() {
    const seconds = powerMonitor.getSystemIdleTime();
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
  look();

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
