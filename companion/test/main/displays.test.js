'use strict';
// Which display gets the tank, and the screensaver's window on each one (src/main/displays.js; asap-plan.md sections 3.1
// and 3.5), for one, two and three displays, the owner's own two among them: the primary at 1920 x 1080, and one of
// 2560 x 1440 at 150 % to its left, so at negative x (screensaver-tech.md section 1). Evidence: WSL-verified; what
// Windows does with the windows is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const { planWindows, displayChoices, areStacked, tankPlaces } = require('../../src/main/displays.js');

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

test('a display without any room, as one can be that sleeps, gets no window and counts as not there, whatever was chosen', () => {
  const flat = (display, bounds) => ({ ...display, bounds: { ...display.bounds, ...bounds }, size: { width: 0, height: 0 } });
  for (const none of [{ width: 0 }, { height: 0 }, { width: 0, height: 0 }]) {
    assert.deepEqual(plan([PRIMARY, flat(LEFT, none)], '1'), [{ bounds: PRIMARY.bounds, tank: true }]);
    assert.deepEqual(plan([flat(PRIMARY, none), LEFT]), [{ bounds: LEFT.bounds, tank: true }]);
    assert.deepEqual(plan([PRIMARY, flat(LEFT, none)], 'all'), [{ bounds: PRIMARY.bounds, tank: true }], 'nor has it a part of one tank');
    assert.deepEqual(plan([flat(PRIMARY, none)]), []);
    // Status says the same of it.
    assert.deepEqual(choices([PRIMARY, flat(LEFT, none)], '1'), [{ id: '2528732444', name: 'Display, 1920 x 1080 (primary)', chosen: true }]);
    assert.deepEqual(tankPlaces([PRIMARY, flat(LEFT, none)]), [PRIMARY]);
    assert.equal(areStacked([PRIMARY, flat(ABOVE, none)]), false);
  }
});

const choices = (displays, saved = null) => displayChoices({ displays, primaryId: PRIMARY.id, saved });

test('the panel\'s list names each display from left to right, its real size and which is the primary, with the tank\'s one chosen', () => {
  assert.deepEqual(choices([PRIMARY, ABOVE, LEFT]), [
    { id: '1', name: 'DELL S2721DGF, 2560 x 1440', chosen: false },
    { id: '2528732444', name: 'Display, 1920 x 1080 (primary)', chosen: true },
    { id: '77', name: 'Old one, 1600 x 1200', chosen: false },
  ]);
  assert.deepEqual(choices([PRIMARY, LEFT], '1').map(({ chosen }) => chosen), [true, false, false]);
  assert.deepEqual(choices([PRIMARY, LEFT], '77').map(({ chosen }) => chosen), [false, true, false], 'what the screensaver would do, not what was saved');
});

test('a size that scaling rounded reads as the display\'s own', () => {
  for (const [scaleFactor, dip, real] of [[1.25, [2048, 1152], '2560 x 1440'], [1.75, [2194, 1234], '3840 x 2160'], [2.25, [1707, 960], '3840 x 2160'], [1, [1366, 768], '1366 x 768']]) {
    assert.equal(choices([display(PRIMARY.id, 0, 0, ...dip, { scaleFactor })])[0].name, `Display, ${real} (primary)`);
  }
});

test('displays one above the other are listed from the top', () => {
  assert.deepEqual(choices([PRIMARY, display(9, 0, -1080, 1920, 1080)]).map(({ id }) => id), ['9', '2528732444']);
});

// --- One tank across all displays (docs/design/owner-forks.md, "One tank across both monitors, as an option"): saved as 'all',
// for displays that lie side by side. Each window then has its part of the tank: the shapes of all of them, from left to
// right, and which one is its own.

// The owner's two of December 26: level neither at the top nor at the bottom.
const RIGHT = display(5, 0, 0, 2560, 1440);
const LOWER = display(8, -2560, 294, 2560, 1440);
const partsOf = (displays, primaryId = displays[0].id) => plan(displays, 'all', primaryId).map(({ bounds, tank, part }) => [bounds.x, tank, part]);

test('with all of them picked, each display gets its part of one tank from left to right, and the primary has the tank to run', () => {
  assert.deepEqual(plan([RIGHT, LOWER], 'all', 5), [
    { bounds: { x: 0, y: 0, width: 2560, height: 1440 }, tank: true, part: { shapes: ['2560x1440', '2560x1440'], own: 1 } },
    { bounds: { x: -2560, y: 294, width: 2560, height: 1440 }, tank: false, part: { shapes: ['2560x1440', '2560x1440'], own: 0 } },
  ]);
  assert.deepEqual(partsOf([RIGHT, LOWER], 8).map(([, tank]) => tank), [false, true], 'whichever side the primary is on');
});

test('a display\'s shape in the tank is its own, whatever Windows scales it to, how high it stands, or where the desktop begins', () => {
  const shapes = ['1080x1920', '3840x2160', '1920x1080'];
  // Portrait at the left, 4K at 225 % with a gap before it, and the primary at the right and above their middle.
  const three = [display(1, 0, 0, 1920, 1080), display(2, -2207, 700, 1707, 960, { scaleFactor: 2.25 }), display(3, -3290, -400, 1080, 1920)];
  assert.deepEqual(partsOf(three), [[0, true, { shapes, own: 2 }], [-2207, false, { shapes, own: 1 }], [-3290, false, { shapes, own: 0 }]]);
});

test('a single pixel of the desktop that two displays share is enough to keep the tank on one of them; touching is not', () => {
  const lone = [[true, undefined], [false, undefined]];
  for (const [x, y, fits] of [[-2560, 294, true], [-2559, 294, false], [2560, -1440, true], [2559, -1440, false], [0, -1440, false], [300, 1440, false]]) {
    const displays = [RIGHT, display(8, x, y, 2560, 1440)];
    assert.deepEqual(partsOf(displays).map(([, tank, part]) => [tank, part?.own]), fits ? [[true, x < 0 ? 1 : 0], [false, x < 0 ? 0 : 1]] : lone, `${x}, ${y}`);
    assert.equal(areStacked(displays), !fits, `${x}, ${y}`);
  }
  // Two side by side and one above the left of them.
  assert.deepEqual(partsOf([RIGHT, LOWER, display(9, -2000, -900, 1600, 900)]).map(([, tank, part]) => [tank, part]), [[true, undefined], [false, undefined], [false, undefined]]);
});

test('with one display left, a saved "all" is the tank on that one', () => {
  assert.deepEqual(plan([RIGHT], 'all', 5), [{ bounds: RIGHT.bounds, tank: true }]);
  assert.equal(areStacked([RIGHT]), false);
  assert.deepEqual(choices([PRIMARY], 'all'), [{ id: '2528732444', name: 'Display, 1920 x 1080 (primary)', chosen: true }]);
});

test('the panel offers all of them as one tank, last in the list, when they lie side by side, and marks it only when it is what the screensaver does', () => {
  const [left, primary] = [{ id: '1', name: 'DELL S2721DGF, 2560 x 1440', chosen: false }, { id: '2528732444', name: 'Display, 1920 x 1080 (primary)', chosen: false }];
  assert.deepEqual(choices([PRIMARY, LEFT], 'all'), [left, primary, { id: 'all', name: 'Both displays, as one tank', chosen: true }]);
  assert.deepEqual(choices([PRIMARY, LEFT]), [left, { ...primary, chosen: true }, { id: 'all', name: 'Both displays, as one tank', chosen: false }]);
  assert.deepEqual(choices([PRIMARY, LEFT, display(9, 1920, 0, 800, 600)], 'all').at(-1), { id: 'all', name: 'All displays, as one tank', chosen: true });
  assert.deepEqual(choices([PRIMARY, ABOVE], 'all').map(({ id, chosen }) => [id, chosen]), [['2528732444', true], ['77', false]], 'not above one another');
});

test('the tank can be asked for on each display as Electron has it, and on all of them only where that is offered', () => {
  assert.deepEqual(tankPlaces([PRIMARY, LEFT]), [PRIMARY, LEFT, { id: 'all' }]);
  for (const displays of [[PRIMARY, ABOVE], [PRIMARY], []]) assert.deepEqual(tankPlaces(displays), displays);
});
