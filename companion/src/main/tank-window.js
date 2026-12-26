'use strict';
// The viewer's tank window and its three options (asap-plan.md section 3.1): always on top, borderless, and do not take
// focus, so a click on the tank leaves WoW in front at its foreground frame rate (screensaver-tech.md section 3). It
// opens where it last was on each display, and hides instead of closing while there is a tray to bring it back.
const { place, remember, onScreen } = require('./placement.js');
const { MIN_SIZE } = require('./settings.js');
const { reveal } = require('./windows.js');

const REST_MS = 500; // a window that has not moved for this long has come to rest

// createTankWindow({ openPage, screen, timers, settings, keepWindow, hides, onLoad }) -> { show, applyOptions, rest, win }
//   openPage     windows.js's opener;
//   settings     () -> the settings as they are now;
//   keepWindow   (edit) changes settings.window, the window's place on each display;
//   hides        () -> whether closing only hides the window now;
//   onLoad       called each time its page has loaded.
// show() opens it or brings it back. applyOptions() follows the settings. rest() keeps a place that is not kept yet.
function createTankWindow({ openPage, screen, timers, settings, keepWindow, hides, onLoad }) {
  let tank = null;
  let madeWith = null; // the borderless and noFocus of the window that is open
  let resting = null; // the timer that will keep its place

  function rest() {
    if (resting === null) return;
    timers.clearTimeout(resting);
    resting = null;
    if (!tank) return;
    // Looked up now: the edit may be made again later (shell.js), when that display may be gone.
    const bounds = tank.getNormalBounds();
    const { id } = screen.getDisplayMatching(bounds);
    keepWindow((window) => remember(window, id, bounds));
  }

  const home = () => place({ displays: screen.getAllDisplays(), primaryId: screen.getPrimaryDisplay().id, saved: settings().window });

  function make(bounds) {
    const { borderless, noFocus, alwaysOnTop } = settings();
    // The page is told to let its water drag the window when there is no title bar. A page counts as visible, and draws, in a
    // window that was never shown, unless paintWhenInitiallyHidden is false (Electron's documentation; measured headless on
    // 45.6.1, 2026-12-26).
    const win = openPage(borderless ? 'index.html?drag=1' : 'index.html', { ...bounds, minWidth: MIN_SIZE.width, minHeight: MIN_SIZE.height,
      frame: !borderless, alwaysOnTop, focusable: !noFocus, paintWhenInitiallyHidden: false }, onLoad);
    // Again, now that the window is on its display: Electron may size a new window by another display's scale [L].
    win.setBounds(bounds);
    for (const moved of ['move', 'resize']) {
      win.on(moved, () => {
        timers.clearTimeout(resting);
        resting = timers.setTimeout(rest, REST_MS);
      });
    }
    win.on('close', (event) => {
      if (!hides()) {
        rest(); // the last moment in which the window can still say where it is
        return;
      }
      event.preventDefault();
      win.hide();
    });
    win.on('closed', () => { if (tank === win) tank = null; });
    tank = win;
    madeWith = { borderless, noFocus };
  }

  function show() {
    if (!tank) make(home());
    if (!onScreen(tank.getNormalBounds(), screen.getAllDisplays())) tank.setBounds(home());
    reveal(tank, !settings().noFocus);
  }

  // Electron fixes a window's frame when the window is made, and on Linux also whether it can take the focus. So a change
  // of either makes the window again, in the same place, without taking the focus from the panel where it was changed.
  function applyOptions() {
    if (!tank) return;
    const { borderless, noFocus, alwaysOnTop } = settings();
    tank.setAlwaysOnTop(alwaysOnTop);
    if (madeWith.borderless === borderless && madeWith.noFocus === noFocus) return;
    rest();
    const old = tank;
    make(old.getNormalBounds());
    if (old.isVisible()) reveal(tank, false);
    old.destroy();
  }

  return { show, applyOptions, rest, win: () => tank };
}

module.exports = { createTankWindow };
