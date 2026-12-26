'use strict';
// Which Moonbell HD shape, colours, pace and motion each fish of the addon's catalogue gets
// (src/renderer/look/moonbell/species.js; docs/design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25). The list of
// fish comes from AzerothAquarium/Data/Catalog.lua itself, so a new fish there fails here. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const COMPANION = path.resolve(__dirname, '..', '..');
const read = (...parts) => fs.readFileSync(path.resolve(COMPANION, '..', ...parts), 'utf8');
const loadSpecies = () => import('../../src/renderer/look/moonbell/species.js');

// The catalogue's rows of kind "fish", checked against the count its own header states.
const CATALOGUE = [...read('AzerothAquarium', 'Data', 'Catalog.lua').matchAll(/^\s*\{ id = (\d+), name = "([^"]+)".* kind = "fish"/gm)]
  .map(([, item, name]) => ({ item: Number(item), name }));

// The twelve fish the study modelled, with its pace for each. The study lists both by place in its own tank.
const page = read('art', 'moonbell-hd', 'page.html');
const STUDY_ITEMS = [.../const descriptions=\[([^\]]+)\]/.exec(page)[1].matchAll(/· (\d+)/g)].map((m) => Number(m[1]));
const STUDY_PACES = /time\*\[([\d.,]+)\]\[i\]/.exec(page)[1].split(',').map(Number);

test('the table has one row for each fish of the addon\'s catalogue, and no other', async () => {
  const { SPECIES } = await loadSpecies();
  const stated = Number(/^-- Counts: fish (\d+)/m.exec(read('AzerothAquarium', 'Data', 'Catalog.lua'))[1]);
  assert.equal(CATALOGUE.length, stated, 'the catalogue was read whole');
  const ascending = (a, b) => a - b;
  assert.deepEqual(SPECIES.map((row) => row.item).sort(ascending), CATALOGUE.map((fish) => fish.item).sort(ascending));
});

test('the twelve fish the study modelled wear their own model, the study\'s painting and its pace', async () => {
  const { speciesOf } = await loadSpecies();
  assert.equal(STUDY_ITEMS.length, 12);
  assert.equal(STUDY_PACES.length, 12);
  STUDY_ITEMS.forEach((asked, i) => {
    const { item, model, borrowed, colours, speed } = speciesOf(asked);
    assert.deepEqual({ item, model, borrowed, colours, speed },
      { item: asked, model: asked, borrowed: false, colours: null, speed: STUDY_PACES[i] });
  });
});

// The nearest finished shape for each other fish. From the fish study's table of December 25, which names a stand-in for
// all but the Oil Covered Fish; that one has the smallfish body in the addon's Data/Visuals.lua.
const STAND_INS = {
  6359: [6289, 4603, 6522, 13756, 13758, 6317, 6358, 13754, 13893, 6645, 13881, 21162, 21163, 21243],
  6361: [6303, 8365, 13760, 13889, 6644, 6646, 8366, 13891],
  6291: [21071, 21153, 6458],
  13890: [6362, 21164],
  13757: [13422],
  6308: [6647],
};

test('every other fish borrows the nearest finished shape, says so, and has its own colours', async () => {
  const { SPECIES, speciesOf } = await loadSpecies();
  const borrowers = Object.entries(STAND_INS).flatMap(([model, items]) => items.map((item) => ({ item, model: Number(model) })));
  assert.equal(borrowers.length, 41 - 12);
  for (const { item, model } of borrowers) {
    const found = speciesOf(item);
    assert.deepEqual({ item: found.item, model: found.model, borrowed: found.borrowed }, { item, model, borrowed: true });
    const { belly, side, back, fins, trim, iris } = found.colours;
    for (const colour of [belly, side, back, ...fins, trim, iris]) {
      assert.ok(colour.length === 3 && colour.every((v) => v >= 0 && v <= 1), `${item}: ${colour}`);
    }
  }
  const looks = SPECIES.map((row) => JSON.stringify([row.model, row.colours]));
  assert.equal(new Set(looks).size, looks.length, 'no two fish share both a shape and its colours');
});

test('no caller can repaint a fish for everyone else', async () => {
  const { SPECIES } = await loadSpecies();
  for (const { item, colours } of SPECIES.filter((row) => row.borrowed)) {
    const { fins, ...rest } = colours;
    for (const colour of [...Object.values(rest), ...fins]) assert.throws(() => { colour[0] = 0.5; }, TypeError, String(item));
    assert.throws(() => { fins[0] = [0, 0, 0]; }, TypeError);
    assert.throws(() => { colours.belly = [0, 0, 0]; }, TypeError);
  }
  const { PIGMENTS, DETAILS, createSculptor } = await import('../../src/renderer/look/moonbell/fish-parts.js');
  for (const [name, colour] of Object.entries(PIGMENTS)) assert.throws(() => { colour[0] = 0.5; }, TypeError, name);
  const { paint } = createSculptor([[0, 0, 1, 1], [1, 0, 1, 1]], DETAILS.low);
  assert.throws(() => { paint.marks = false; }, TypeError, 'the study\'s paint, which every fish without a coat shares');
});

test('a fish keeps its shape\'s pace, a Bloated one is slower, and each swims as its shape does', async () => {
  const { speciesOf } = await loadSpecies();
  for (const { item, name } of CATALOGUE) {
    const { model, speed, motion } = speciesOf(item);
    const shapePace = STUDY_PACES[STUDY_ITEMS.indexOf(model)];
    if (model !== item && name.startsWith('Bloated')) assert.ok(speed < 0.75 * shapePace && speed > 0.6 * shapePace, `${name}: ${speed}`);
    else assert.equal(speed, shapePace, name);
    assert.equal(motion, { 13755: 'squid', 13888: 'lobster' }[item] ?? 'spine', name);
  }
});

function assertSound(fish, label) {
  const count = fish.positions.length / 3;
  assert.ok(count > 1000 && fish.indices.length / 3 > 2000, `${label}: ${count} vertices`);
  assert.deepEqual([fish.normals.length, fish.colours.length, fish.reach.length], [3 * count, 3 * count, count], label);
  assert.ok(fish.positions.every(Number.isFinite) && Number.isFinite(fish.joint), `${label}: positions and joint`);
  assert.ok(fish.reach.every((v) => v >= 0 && v < 2) && fish.reach.some((v) => v > 0), `${label}: reach`);
  assert.ok(fish.colours.every((v) => v >= 0 && v <= 1), `${label}: colours`);
  assert.ok(count <= 65536 && fish.indices.every((i) => i < count), `${label}: 16-bit indices`);
  for (let i = 0; i < fish.normals.length; i += 3) {
    assert.ok(Math.abs(Math.hypot(fish.normals[i], fish.normals[i + 1], fish.normals[i + 2]) - 1) < 1e-6, `${label}: normal ${i / 3}`);
  }
}

// The vertices of each of the study's fish at each detail, in STUDY_ITEMS' order: counted by the art study's own Python.
const STUDY_VERTICES = {
  full: [18136, 18136, 25170, 26504, 29300, 27222, 27232, 25134, 21912, 24126, 21270, 33788],
  middle: [8062, 8062, 9994, 10728, 12478, 12188, 11296, 10908, 9646, 10794, 9416, 15142],
  low: [5508, 5508, 6654, 6752, 8140, 8130, 8448, 7406, 6596, 7010, 6194, 9008],
};

for (const detail of ['full', 'middle', 'low']) {
  test(`every fish of the table builds at ${detail} detail, in its own colours`, async () => {
    const { SPECIES, createFishMeshes } = await loadSpecies();
    const meshOf = createFishMeshes(detail);
    assert.deepEqual(STUDY_ITEMS.map((item) => meshOf(item).positions.length / 3), STUDY_VERTICES[detail]);
    for (const { item, motion, colours } of SPECIES) {
      const fish = meshOf(item);
      assertSound(fish, item);
      assert.equal(fish.motion, motion);
      for (const colour of colours ? [colours.belly, colours.side, colours.back, ...colours.fins, colours.trim] : []) {
        const wears = fish.colours.some((_, i) => i % 3 === 0 && colour.every((v, k) => Math.abs(fish.colours[i + k] - v) < 1e-3));
        assert.ok(wears, `${item} wears ${colour}`);
      }
    }
  });
}

test('each fish of the table is its own row\'s model in its own row\'s colours, not one that only has as many vertices', async () => {
  const { SPECIES, createFishMeshes } = await loadSpecies();
  const { buildFish } = await import('../../src/renderer/look/moonbell/fish-mesh.js');
  const meshOf = createFishMeshes('low');
  const same = (a, b) => Buffer.from(a.buffer).equals(Buffer.from(b.buffer));
  for (const { item, model, colours } of SPECIES) {
    const [fish, direct] = [meshOf(item), buildFish(model, { detail: 'low', coat: colours })];
    assert.ok(same(fish.positions, direct.positions) && same(fish.colours, direct.colours), String(item));
  }
});

test('twins share one shape, and two fish of different species do not', async () => {
  const { createFishMeshes } = await loadSpecies();
  const meshOf = createFishMeshes('low');
  assert.equal(meshOf(6291), meshOf(6291));
  assert.equal(meshOf(6303), meshOf(6303));
  assert.notEqual(meshOf(6303), meshOf(6361));
  assert.notEqual(meshOf(6303), meshOf(6644));
  assert.notEqual(createFishMeshes('low')(6291), meshOf(6291), 'each set keeps its own shapes');
});

test('an item the table does not know gets the plain generic fish, and no fish of the catalogue does', async () => {
  const { speciesOf, createFishMeshes } = await loadSpecies();
  const generic = speciesOf(999999);
  for (const item of [0, -1, 6292, 288206, undefined, null, NaN, '6291']) assert.equal(speciesOf(item), generic, String(item));
  for (const { item, name } of CATALOGUE) assert.notEqual(speciesOf(item).model, generic.model, name);
  assert.ok(generic.speed > 0);
  assert.equal(generic.motion, 'spine');
  for (const detail of ['full', 'middle', 'low']) {
    const meshOf = createFishMeshes(detail);
    assertSound(meshOf(999999), `generic, ${detail}`);
    assert.equal(meshOf(999999), meshOf(288206));
    for (const item of STUDY_ITEMS) assert.notEqual(meshOf(999999).positions.length, meshOf(item).positions.length, `${item}'s shape`);
  }
});

test('all twelve of the study\'s fish build at full detail in under a second', async (t) => {
  const { createFishMeshes } = await loadSpecies();
  // The best of three: other work on the computer can only make a run slower.
  const runs = [1, 2, 3].map(() => {
    const meshOf = createFishMeshes('full');
    const start = performance.now();
    for (const item of STUDY_ITEMS) meshOf(item);
    return performance.now() - start;
  });
  t.diagnostic(`${runs.map(Math.round).join(', ')} ms`);
  assert.ok(Math.min(...runs) < 1000, `${runs} ms`);
});
