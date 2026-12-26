'use strict';
// The displays: which one gets the tank, the screensaver's window on each (asap-plan.md section 3.5), and the list the
// status panel offers. Pure. Displays are Electron's, in its device-independent pixels, where the desktop's origin is the
// primary display's, so one may sit at negative x or y. saved is the settings' screensaverDisplay, or null.

// The display for the tank: the one the player chose while it is there, else the primary.
function tankDisplay({ displays, primaryId, saved }) {
  return displays.find((d) => String(d.id) === saved) ?? displays.find((d) => d.id === primaryId) ?? displays[0];
}

// planWindows({ displays, primaryId, saved }) -> [{ bounds, tank }], one window per display, all of it covered. tank says
// which one shows the tank; the others show its scenery without fish.
function planWindows({ displays, primaryId, saved }) {
  const chosen = tankDisplay({ displays, primaryId, saved });
  return displays.map((d) => ({ bounds: d.bounds, tank: d === chosen }));
}

// A display's size as its maker gives it. Electron divides it by the scale and rounds, so multiplying it back can be one
// off; displays have an even number of pixels each way.
const pixels = (length, scale) => 2 * Math.round((length * scale) / 2);

// displayChoices({ displays, primaryId, saved }) -> [{ id, name, chosen }] for the status panel, from left to right.
function displayChoices({ displays, primaryId, saved }) {
  const chosen = tankDisplay({ displays, primaryId, saved });
  return displays.toSorted((a, b) => a.bounds.x - b.bounds.x || a.bounds.y - b.bounds.y).map((d) => ({
    id: String(d.id),
    name: `${d.label || 'Display'}, ${pixels(d.size.width, d.scaleFactor)} x ${pixels(d.size.height, d.scaleFactor)}${d.id === primaryId ? ' (primary)' : ''}`,
    chosen: d === chosen,
  }));
}

module.exports = { planWindows, displayChoices };
