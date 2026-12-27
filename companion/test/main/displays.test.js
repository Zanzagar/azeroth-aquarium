'use strict';
// Which display gets the tank, and the screensaver's window on each one (src/main/displays.js; asap-plan.md sections 3.1
// and 3.5), for one, two and three displays, the owner's own two among them: the primary at 1920 x 1080, and one of
// 2560 x 1440 at 150 % to its left, so at negative x (screensaver-tech.md section 1). Evidence: WSL-verified; what
// Windows does with the windows is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const { planWindows, displayChoices } = require('../../src/main/displays.js');

const display = (id, x, y, width, height, rest = {}) => ({ id, label: '', scaleFactor: 1, bounds: { x, y, width, height },
  size: { width, height }, workArea: { x, y, width, height: height - 48 }, ...rest });
const PRIMARY = display(2528732444, 0, 0, 1920, 1080);
const LEFT = display(1, -2560, 226, 1707, 960, { label: 'DELL S2721DGF', scaleFactor: 1.5 });
const ABOVE = display(77, 200, -1200, 1600, 1200, { label: 'Old one' });
const plan = (displays, saved = null, primaryId = PRIMARY.id) => planWindows({ displays, primaryId, saved });

test('with one display, one window covers all of it, the taskbar\'s strip too, and holds the tank', () => {
  assert.deepEqual(plan([PRIMARY]), [{ bounds: { x: 0, y: 0, width: 1920, height: 1080 }, tank: true }]);
});

test('with two displays, the tank is on the primary and the other, at negative x, gets a window of water', () => {
  const windows = [{ bounds: { x: 0, y: 0, width: 1920, height: 1080 }, tank: true }, { bounds: { x: -2560, y: 226, width: 1707, height: 960 }, tank: false }];
  assert.deepEqual(plan([PRIMARY, LEFT]), windows);
  assert.deepEqual(plan([LEFT, PRIMARY]), windows.toReversed(), 'whichever comes first');
});

test('the tank is on the display the player chose, and only there', () => {
  for (const chosen of [PRIMARY, LEFT, ABOVE]) {
    const windows = plan([PRIMARY, LEFT, ABOVE], String(chosen.id));
    assert.deepEqual(windows.map(({ bounds }) => bounds), [PRIMARY.bounds, LEFT.bounds, ABOVE.bounds], 'a window on every display, whatever was chosen');
    assert.deepEqual(windows.filter(({ tank }) => tank).map(({ bounds }) => bounds), [chosen.bounds], chosen.label);
  }
});

test('a chosen display that is no longer there gives way to the primary, and counts again when it is back', () => {
  assert.deepEqual(plan([LEFT, PRIMARY], '77').map(({ tank }) => tank), [false, true]);
  assert.deepEqual(plan([ABOVE, LEFT, PRIMARY], '77').map(({ tank }) => tank), [true, false, false]);
});

test('the tank is somewhere even when no display is the primary one', () => {
  assert.deepEqual(plan([LEFT, ABOVE], null, -1).map(({ tank }) => tank), [true, false]);
  assert.deepEqual(plan([], null, -1), []);
});

const choices = (displays, saved = null) => displayChoices({ displays, primaryId: PRIMARY.id, saved });

test('the panel\'s list names each display from left to right, its real size and which is the primary, with the tank\'s one chosen', () => {
  assert.deepEqual(choices([PRIMARY, ABOVE, LEFT]), [
    { id: '1', name: 'DELL S2721DGF, 2560 x 1440', chosen: false },
    { id: '2528732444', name: 'Display, 1920 x 1080 (primary)', chosen: true },
    { id: '77', name: 'Old one, 1600 x 1200', chosen: false },
  ]);
  assert.deepEqual(choices([PRIMARY, LEFT], '1').map(({ chosen }) => chosen), [true, false]);
  assert.deepEqual(choices([PRIMARY, LEFT], '77').map(({ chosen }) => chosen), [false, true], 'what the screensaver would do, not what was saved');
});

test('a size that scaling rounded reads as the display\'s own', () => {
  for (const [scaleFactor, dip, real] of [[1.25, [2048, 1152], '2560 x 1440'], [1.75, [2194, 1234], '3840 x 2160'], [2.25, [1707, 960], '3840 x 2160'], [1, [1366, 768], '1366 x 768']]) {
    assert.equal(choices([display(PRIMARY.id, 0, 0, ...dip, { scaleFactor })])[0].name, `Display, ${real} (primary)`);
  }
});

test('displays one above the other are listed from the top', () => {
  assert.deepEqual(choices([PRIMARY, display(9, 0, -1080, 1920, 1080)]).map(({ id }) => id), ['9', '2528732444']);
});
