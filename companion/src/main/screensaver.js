'use strict';
// The running screensaver, the .scr with /s (asap-plan.md sections 3.1 and 3.5): a window over the whole of every display,
// with the tank at night on the chosen one and the same scenery without fish on the others, until somebody is back
// (exitpolicy.js). It reads the save once, and shows the last good copy when the save does not read. It writes nothing, and
// its pages can ask for nothing: no bridge answers them here. The power plan decides when the displays go off, for nothing
// here keeps them on.
//
// Where the player picked one tank across all displays (displays.js), the page on the primary display runs it. In every frame it
// says how the tank is, and main passes that on at once to the others, which only draw their part. That, and what each page can
// draw, is all the pages can say then.
const { decode } = require('../shared/aaq1.js');
const { judge, accepts } = require('../shared/snapshot.js');
const { createPaneCalls, registerBridge } = require('./bridge.js');
const { there, planWindows } = require('./displays.js');
const { createExitPolicy } = require('./exitpolicy.js');
const { readCopy } = require('./last-good.js');
const { saveFile, sameAccount, scanSaves } = require('./paths.js');
const { lookOf } = require('./settings.js');
const { createOpener, hardenSession, reveal } = require('./windows.js');

// What a page of one tank across all displays says of its look when it goes to 2D (bridge.js, DRAWN).
const GAVE_UP = Object.freeze(['unsupported', 'failed', 'slow']);

// The address of a page: by it the page knows from the start what it shows (renderer/tank.js).
function addressOf({ tank, part }) {
  const only = part ? [`panes=${part.shapes.join()}`, `pane=${part.own}`, ...(tank ? [] : ['follow=1'])] : tank ? [] : ['water=1'];
  return `index.html?${['night=1', ...only].join('&')}`;
}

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
  let asleep = false; // the PC, from when Windows says that it will be until it says that it woke
  // Of a tank across all displays: whether every page but the one that runs it can draw its look with all of the fish, and
  // whether one of them had to give it up.
  let allReady = false;
  let gaveUp = false;
  let crashed = false; // whether any page did. From then on all draw in 2D as if one had given up, whatever the player picked
  let plan = []; // what stands on which display (displays.js)
  // A window for each: { place, win, tank, ready, isReading, next }. place is its part of the plan. isReading: it was sent a scene of the
  // tank and has not taken it yet, and next is the newest one since, or null.
  let pages = [];
  let isHeard = false; // whether the pages can say anything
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
  // where the look cannot be (renderer/look/painter.js), so one display's trouble is not another's, but where they show one tank
  // together.
  function lookNow() {
    const look = lookOf(settings);
    return look === '2d' ? {} : { look, ...(asleep && { asleep }), ...(allReady && { allReady }), ...(gaveUp && { flat: true }) };
  }

  // Only the tank's page hears of the save. The others show scenery alone (owner-forks.md#decided-both-monitors-2026-12-25), or
  // hear from that page.
  const tellTank = ({ win, tank }) => { if (tank && shown) tell(win, 'aaq:snapshot', shown.payload); };
  const tellStatus = ({ win, tank }) => tell(win, 'aaq:status', { state: tank && shown ? shown.state : null, battery, ...lookNow() });

  // A page with a look has to know why it had no frame for a while (shell.js).
  for (const [event, sleeps] of [['suspend', true], ['resume', false]]) {
    powerMonitor.on(event, () => {
      asleep = sleeps;
      if (lookNow().look && !gaveUp) pages.forEach(tellStatus);
    });
  }

  // Whether a page of one tank across all displays can draw its look. The page that runs the tank hears when all others can, for
  // they all go to it in the same scene (renderer/tank.js).
  function setReady(page, ready) {
    page.ready = ready;
    const now = pages.every((each) => each.tank || each.ready);
    if (now === allReady) return;
    allReady = now;
    pages.filter(({ tank }) => tank).forEach(tellStatus);
  }

  // An input event as the exit policy takes it. Electron tells the mouse's place in units of the display it is on, so two
  // pixels on the line between displays of different scales can be hundreds of units apart. Hence the real pixels.
  // While Windows reports no display, or only some without a size, the mouse has no place.
  const hasDisplay = () => there(screen.getAllDisplays()).length > 0;
  // Windows moves the mouse with the displays, and the word of that can come after it. So where the displays are not those that the
  // mouse was last seen on, it starts anew.
  let seenOn = null;
  function mouse() {
    const displays = JSON.stringify(screen.getAllDisplays().map(({ id, bounds, scaleFactor }) => [id, bounds, scaleFactor]));
    if (displays !== seenOn) policy.sawDisplays();
    seenOn = displays;
    return screen.dipToScreenPoint(screen.getCursorScreenPoint());
  }
  const onDesktop = ({ type }) => (type === 'mouseMove' && hasDisplay() ? { type, ...mouse() } : { type });

  function cover(place) {
    const { bounds, tank, part } = place;
    const page = { place, tank, win: null, ready: false, isReading: false, next: null };
    page.win = openPage(addressOf({ tank, part }), { ...bounds, frame: false, roundedCorners: false, skipTaskbar: true }, () => {
      page.isReading = false; // what was sent to it before may be lost
      if (part) setReady(page, false); // also when it loads again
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
    // A page that crashes leaves an empty window. The first time all are made anew, in 2D. Those that arrange() closed count no more.
    win.webContents.on('render-process-gone', (_event, { reason }) => {
      if (reason === 'clean-exit' || !pages.includes(page)) return;
      if (crashed) end();
      else {
        crashed = true;
        arrange();
      }
    });
    return page;
  }

  // What the pages of one tank across all displays say (bridge.js). sender is the web contents of the page. After the displays
  // changed they may show no tank together any more, and then nothing they say counts.
  function pageOf(sender) {
    const page = pages.find(({ win }) => !win.isDestroyed() && win.webContents === sender);
    if (!page?.place.part) throw new TypeError('not one of the tank\'s pages');
    return page;
  }
  function sawLook(sender, word) {
    const page = pageOf(sender);
    if (gaveUp) return;
    if (!GAVE_UP.includes(word)) {
      setReady(page, word === 'moonbell');
      return;
    }
    gaveUp = true;
    pages.forEach(tellStatus);
  }
  // Only the page that runs the tank tells of it, and all others hear that as it is.
  function sawScene(sender, scene) {
    if (!pageOf(sender).tank) throw new TypeError('not the page that runs the tank');
    for (const page of pages) if (!page.tank) tellScene(page, scene);
  }
  // One at a time, for Electron keeps all that a page has not read: 30 scenes a second, to a page that hangs all night. Of those that
  // come meanwhile only the newest counts.
  function tellScene(page, scene) {
    page.next = page.isReading ? scene : null;
    if (page.isReading) return;
    page.isReading = true;
    tell(page.win, 'aaq:scene', scene);
  }
  function tookScene(sender) {
    const page = pageOf(sender);
    page.isReading = false;
    if (page.next) tellScene(page, page.next);
  }

  // Covers every display, and does so again, with new windows on all of them, when Windows adds, removes or moves one, or switches it
  // off to sleep. No old window stays: Windows minimises those of a display that goes and may move others along with theirs, and a
  // display can take the place of one that went, so a window's old place does not tell where it is now. The new ones are there before
  // the old ones go, so nothing is bare for a moment and the last window never closes.
  function arrange() {
    const next = ended ? [] : planWindows({ displays: screen.getAllDisplays(), primaryId: screen.getPrimaryDisplay()?.id, saved: settings.screensaverDisplay });
    if (next.length === 0) return; // Windows may have none for a moment
    const old = pages;
    [allReady, gaveUp] = [false, crashed];
    plan = next;
    pages = plan.map(cover);
    for (const { win, tank } of pages) reveal(win, tank); // the tank's window takes the keys
    if (!isHeard && plan.some(({ part }) => part)) {
      isHeard = true;
      registerBridge(electron.ipcMain, createPaneCalls({ sawLook, sawScene, tookScene }), warn, { saysWho: true });
    }
    for (const { win } of old) {
      win.off('closed', end);
      win.destroy();
    }
  }
  arrange();
  for (const change of ['display-added', 'display-removed', 'display-metrics-changed']) {
    // What changed is what the event says. By the time that it comes all can look as before, as for a display that slept for a moment.
    screen.on(change, (_event, _display, metrics) => {
      if (metrics?.length === 1 && metrics[0] === 'workArea') return; // a taskbar that hides moves no window and no mouse
      policy.sawDisplays();
      arrange();
    });
  }

  function look() {
    const seconds = powerMonitor.getSystemIdleTime();
    if (hasDisplay()) policy.sawRest(seconds, mouse);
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

  const copy = await readCopy({ store, timers, warn });
  shown = await readTank({ account: settings.account, folder, copy, files: { fs: fs.promises, path } });
  pages.forEach(tellTank);
  pages.forEach(tellStatus);
}

module.exports = { startScreensaver };
