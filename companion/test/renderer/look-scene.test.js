'use strict';
// What the page that runs a tank across several displays tells the others in every frame (src/renderer/look/scene.js), and
// what they read in it. That main lets only whole scenes through is in test/main/bridge.test.js. Evidence: WSL-verified logic.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const load = () => import(path.resolve(__dirname, '../../src/renderer/look/scene.js'));

const RESIDENTS = [{ item: 6291, q: 1, style: 'midwater', archetype: 'smallfish', scale: 1, name: 'Raw Brilliant Smallfish' },
  { item: 251524, q: 5, style: 'darter', archetype: 'crab', scale: 2, name: 'x' }, { item: 999999999, q: 0, style: 'midwater', archetype: null, scale: 1, name: 'Unknown fish' }];
const KNOWN = RESIDENTS.map(({ item, q, archetype }) => ({ item, q, archetype })); // what the other pages have to know of them
const POSITIONS = Float64Array.of(0.1, 0.2, 0.3, 1, 0.499, 0.6, 0.7, -1, 0.9, 0.95, 0.05, 1);
const POSES = Float64Array.of(0, 0.25, 1, 1.3, 0.4, 0);
const SCENE = { time: 12.5, waiting: false, waterOnly: false, residents: RESIDENTS, positions: POSITIONS, poses: POSES };
// The scene as it is read on another page that has these fish: Electron copies it twice on its way.
async function readBy(residents, more = {}) {
  const { writeScene, readScene } = await load();
  return readScene(structuredClone(writeScene({ ...SCENE, ...more })), residents);
}

test('another page gets the whole scene: the clock, every fish with its body and quality, its place, its heading and its beat', async () => {
  assert.deepEqual(await readBy([]), { ...SCENE, residents: KNOWN });
});

test('an empty tank, one whose fish are not known yet, and one drawn in 2D arrive as they are', async () => {
  const none = { residents: [], positions: new Float64Array(0), poses: null };
  for (const more of [none, { ...none, waiting: true, waterOnly: true }, { ...none, waterOnly: true }, { ...none, poses: new Float64Array(0) }]) assert.deepEqual(await readBy(KNOWN, more), { ...SCENE, ...more });
  assert.deepEqual(await readBy([], { poses: null, waiting: true }), { ...SCENE, poses: null, waiting: true, residents: KNOWN });
});

test('the list of fish stays the same one for as long as they are the same fish, whatever else moves', async () => {
  const { residents } = await readBy([]);
  const moved = POSITIONS.map((v, i) => (i % 4 === 3 ? -v : v / 2));
  const later = await readBy(residents, { time: 12.6, positions: moved, poses: null, waiting: true });
  assert.deepEqual([later.positions, later.residents === residents], [moved, true]);
  // Each other fish in place of one of them, one fish less, and one more.
  for (const others of [...[{ item: 6303 }, { q: 2 }, { archetype: 'shark' }].map((change) => RESIDENTS.with(1, { ...RESIDENTS[1], ...change })), RESIDENTS.slice(0, 2), [...RESIDENTS, RESIDENTS[0]]]) {
    const next = await readBy(residents, { residents: others, positions: new Float64Array(4 * others.length), poses: null });
    assert.notEqual(next.residents, residents, JSON.stringify(others));
    assert.deepEqual(next.residents, others.map(({ item, q, archetype }) => ({ item, q, archetype })));
  }
  assert.equal(residents.length, 3, 'and the page\'s own list is left alone');
});

test('it is small: numbers alone, nine for each fish', async () => {
  const { writeScene } = await load();
  const message = writeScene({ ...SCENE, residents: Array.from({ length: 12 }, () => RESIDENTS[0]), positions: new Float64Array(48).fill(1), poses: new Float64Array(24) });
  assert.ok(message instanceof Float64Array);
  assert.equal(message.byteLength, 8 * (5 + 9 * 12));
});
