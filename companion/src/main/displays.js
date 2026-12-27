'use strict';
// The displays: which one gets the tank, the screensaver's window on each (asap-plan.md section 3.5), and the list the
// status panel offers. Pure. Displays are Electron's, in its device-independent pixels, where the desktop's origin is the
// primary display's, so one may sit at negative x or y. saved is the settings' screensaverDisplay: a display's id, ALL for
// one tank across all of them, or null.
const ALL = 'all';

// One without any room, as a display may be that sleeps or wakes [I], counts as not there, here and for the panel.
const there = (displays) => displays.filter(({ bounds }) => bounds?.width > 0 && bounds.height > 0);

// The display for the tank: the one the player chose while it is there, else the primary.
function tankDisplay({ displays, primaryId, saved }) {
  return displays.find((d) => String(d.id) === saved) ?? displays.find((d) => d.id === primaryId) ?? displays[0];
}

const fromTheLeft = (displays) => displays.toSorted((a, b) => a.bounds.x - b.bounds.x || a.bounds.y - b.bounds.y);

// Whether the displays can hold one tank: there are several, and no two of them share a column of the desktop. How high each
// stands does not matter, nor does a gap between them.
function areSideBySide(displays) {
  const inOrder = fromTheLeft(displays);
  return displays.length > 1 && inOrder.every(({ bounds }, i) => i === 0 || inOrder[i - 1].bounds.x + inOrder[i - 1].bounds.width <= bounds.x);
}
const areStacked = (all) => there(all).length > 1 && !areSideBySide(there(all));
const isOneTank = ({ displays, saved }) => saved === ALL && areSideBySide(displays);

// A display's size as its maker gives it. Electron divides it by the scale and rounds, so multiplying it back can be one
// off; displays have an even number of pixels each way.
const pixels = (length, scale) => 2 * Math.round((length * scale) / 2);
const shapeOf = ({ size, scaleFactor }) => [size.width, size.height].map((length) => pixels(length, scaleFactor));

// planWindows({ displays, primaryId, saved }) -> [{ bounds, tank, part }], one window per display, all of it covered. tank
// says which one shows the tank; the others show its scenery without fish. With one tank across all of them each window has a
// part: { shapes, own }, the displays' shapes from left to right, each as width x height, and the place of its own among
// them. tank is then the one that runs it, on the primary display.
function planWindows({ displays: all, primaryId, saved }) {
  const displays = there(all);
  const chosen = tankDisplay({ displays, primaryId, saved });
  const windows = displays.map((d) => ({ bounds: d.bounds, tank: d === chosen }));
  if (!isOneTank({ displays, saved })) return windows;
  const inOrder = fromTheLeft(displays);
  const shapes = inOrder.map((d) => shapeOf(d).join('x'));
  return windows.map((win, i) => ({ ...win, part: { shapes, own: inOrder.indexOf(displays[i]) } }));
}

// displayChoices({ displays, primaryId, saved }) -> [{ id, name, chosen }] for the status panel, from left to right, and last
// one tank across all of them, where they can hold it.
function displayChoices({ displays: all, primaryId, saved }) {
  const displays = there(all);
  const oneTank = isOneTank({ displays, saved });
  const chosen = tankDisplay({ displays, primaryId, saved });
  const each = fromTheLeft(displays).map((d) => ({
    id: String(d.id),
    name: `${d.label || 'Display'}, ${shapeOf(d).join(' x ')}${d.id === primaryId ? ' (primary)' : ''}`,
    chosen: d === chosen && !oneTank,
  }));
  if (!areSideBySide(displays)) return each;
  return [...each, { id: ALL, name: `${displays.length === 2 ? 'Both' : 'All'} displays, as one tank`, chosen: oneTank }];
}

// tankPlaces(displays) -> what the panel can ask for: every display, by its id, and all of them where they can hold one tank.
const tankPlaces = (all) => [...there(all), ...(areSideBySide(there(all)) ? [{ id: ALL }] : [])];

module.exports = { ALL, there, planWindows, displayChoices, areStacked, tankPlaces };
