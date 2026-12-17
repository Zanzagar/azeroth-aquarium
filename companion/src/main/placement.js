'use strict';
// Where the tank window opens: the bounds it last had on each display, kept on screen when the displays have changed
// since (asap-plan.md section 3.5; screensaver-tech.md section 3). Pure. Displays are Electron's { id, workArea }, in
// its device-independent pixels; the desktop's origin is the primary display's, so a display may sit at negative x or y.
const { MIN_SIZE } = require('./settings.js');

const FIRST_SIZE = { width: 960, height: 600 };
// Windows draws a window's resize border outside what you see, so a window snapped to the edge of a display starts a few
// pixels before it [I]: 8 px, the usual border at 100 %.
const HIDDEN_BORDER = 8;
const TITLE_BAR = 32; // the top of a window, the hidden border with it
const GRIP = { width: 64, height: 24 }; // enough of a title bar to take hold of

const within = (value, low, high) => Math.max(low, Math.min(high, value));
// How much of one stretch lies on another.
const overlap = (a, aSize, b, bSize) => Math.min(a + aSize, b + bSize) - Math.max(a, b);

function centred(area) {
  const width = Math.max(MIN_SIZE.width, Math.min(FIRST_SIZE.width, area.width));
  const height = Math.max(MIN_SIZE.height, Math.min(FIRST_SIZE.height, area.height));
  return { x: area.x + Math.round((area.width - width) / 2), y: area.y + Math.round((area.height - height) / 2), width, height };
}

// The bounds, shrunk and moved until they lie on the display.
function fitted(bounds, area) {
  const width = within(bounds.width, MIN_SIZE.width, area.width + 2 * HIDDEN_BORDER);
  const height = within(bounds.height, MIN_SIZE.height, area.height + HIDDEN_BORDER);
  return {
    x: within(bounds.x, area.x - HIDDEN_BORDER, area.x + area.width + HIDDEN_BORDER - width),
    y: within(bounds.y, area.y, area.y + area.height + HIDDEN_BORDER - height),
    width,
    height,
  };
}

// place({ displays, primaryId, saved }) -> the bounds to open at. saved is settings.json's window: { display, bounds }.
function place({ displays, primaryId, saved }) {
  const home = displays.find((d) => String(d.id) === saved.display) || displays.find((d) => d.id === primaryId);
  const bounds = saved.bounds[String(home.id)];
  return bounds ? fitted(bounds, home.workArea) : centred(home.workArea);
}

// remember(saved, displayId, bounds) -> saved with the window's bounds on that display, now its last one.
function remember(saved, displayId, { x, y, width, height }) {
  return { display: String(displayId), bounds: { ...saved.bounds, [String(displayId)]: { x, y, width, height } } };
}

// onScreen(bounds, displays) -> whether enough of the window's title bar to take hold of lies on some display.
function onScreen(bounds, displays) {
  return displays.some(({ workArea: area }) => overlap(bounds.x, bounds.width, area.x, area.width) >= GRIP.width
    && overlap(bounds.y, TITLE_BAR, area.y, area.height) >= GRIP.height);
}

module.exports = { place, remember, onScreen };
