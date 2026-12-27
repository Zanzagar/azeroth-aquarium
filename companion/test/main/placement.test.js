'use strict';
// Where the tank window opens (src/main/placement.js): the last bounds it had on each display, kept on screen when the
// displays have changed since (asap-plan.md section 3.5; screensaver-tech.md section 3: fall back to the primary
// display; this PC's second monitor sits at negative x). Evidence: WSL-verified; real displays are desktop-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { place, remember, onScreen } = require('../../src/main/placement.js');

// The owner's two monitors (screensaver-tech.md section 1), with a 40 px taskbar on the primary.
const PRIMARY = { id: 5, workArea: { x: 0, y: 0, width: 1920, height: 1040 } };
const LEFT = { id: 1, workArea: { x: -2560, y: 226, width: 2560, height: 1440 } };
const BOTH = { displays: [PRIMARY, LEFT], primaryId: 5 };
const NOTHING = { display: null, bounds: {} };

test('the first time, it opens in the middle of the primary display', () => {
  assert.deepEqual(place({ ...BOTH, saved: NOTHING }), { x: 480, y: 220, width: 960, height: 600 });
  assert.deepEqual(place({ displays: [LEFT, PRIMARY], primaryId: 5, saved: NOTHING }), { x: 480, y: 220, width: 960, height: 600 });
});

test('on a small display it fits inside the work area', () => {
  const small = { id: 9, workArea: { x: 0, y: 0, width: 800, height: 480 } };
  assert.deepEqual(place({ displays: [small], primaryId: 9, saved: NOTHING }), { x: 0, y: 0, width: 800, height: 480 });
});

test('it opens on the display it was last on, at that display\'s own bounds, negative x included', () => {
  const left = { x: -2000, y: 300, width: 1200, height: 800 };
  const right = { x: 100, y: 100, width: 640, height: 400 };
  assert.deepEqual(place({ ...BOTH, saved: { display: '1', bounds: { 1: left, 5: right } } }), left);
  assert.deepEqual(place({ ...BOTH, saved: { display: '5', bounds: { 1: left, 5: right } } }), right);
});

test('when that display is gone, it opens on the primary: at its bounds there, or in the middle', () => {
  const alone = { displays: [PRIMARY], primaryId: 5 };
  const left = { x: -2000, y: 300, width: 1200, height: 800 };
  const right = { x: 100, y: 100, width: 640, height: 400 };
  assert.deepEqual(place({ ...alone, saved: { display: '1', bounds: { 1: left, 5: right } } }), right);
  assert.deepEqual(place({ ...alone, saved: { display: '1', bounds: { 1: left } } }), { x: 480, y: 220, width: 960, height: 600 });
});

test('bounds that no longer fit are moved and shrunk onto the display, with room for a snapped window\'s hidden border', () => {
  const at = (bounds) => place({ ...BOTH, saved: { display: '5', bounds: { 5: bounds } } });
  assert.deepEqual(at({ x: 1800, y: 900, width: 640, height: 400 }), { x: 1288, y: 648, width: 640, height: 400 });
  assert.deepEqual(at({ x: -900, y: -50, width: 640, height: 400 }), { x: -8, y: 0, width: 640, height: 400 });
  assert.deepEqual(at({ x: 0, y: 0, width: 4000, height: 3000 }), { x: -8, y: 0, width: 1936, height: 1048 });
  const snapped = { x: -7, y: 0, width: 974, height: 1047 };
  assert.deepEqual(at(snapped), snapped);
});

test('the window\'s bounds are remembered under the display it is on, the other displays\' kept', () => {
  const a = { x: 100, y: 100, width: 640, height: 400 };
  const b = { x: -2000, y: 300, width: 1200, height: 800 };
  const one = remember(NOTHING, 5, a);
  assert.deepEqual(one, { display: '5', bounds: { 5: a } });
  const two = remember(one, 1, b);
  assert.deepEqual(two, { display: '1', bounds: { 5: a, 1: b } });
  assert.deepEqual(one, { display: '5', bounds: { 5: a } }, 'the earlier value is left alone');
  assert.deepEqual(NOTHING, { display: null, bounds: {} });
});

test('a window counts as on screen while enough of it to grab lies on some display', () => {
  const displays = [PRIMARY, LEFT];
  assert.equal(onScreen({ x: 100, y: 100, width: 640, height: 400 }, displays), true);
  assert.equal(onScreen({ x: -2500, y: 300, width: 640, height: 400 }, displays), true);
  assert.equal(onScreen({ x: -2500, y: 300, width: 640, height: 400 }, [PRIMARY]), false, 'its display is gone');
  assert.equal(onScreen({ x: 1900, y: 100, width: 640, height: 400 }, displays), false, '20 px is not enough to grab');
  assert.equal(onScreen({ x: 1800, y: 100, width: 640, height: 400 }, displays), true);
  assert.equal(onScreen({ x: 100, y: 1020, width: 640, height: 400 }, displays), false);
  // Its title bar is what is taken hold of, so the window's top must show, not just its middle.
  for (const [y, shows] of [[-8, true], [-9, false], [-32, false], [-200, false], [-500, false]]) {
    assert.equal(onScreen({ x: 100, y, width: 640, height: 400 }, [PRIMARY]), shows, `at y ${y}`);
  }
});
