'use strict';
// The Moonbell HD fish as shapes made by code (src/renderer/look/moonbell/fish-mesh.js), against the art study the owner
// chose (docs/design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25). The expected numbers come from the study's
// own Python: moonbell-reference.py ran art/moonbell-hd/sculpt.py and build_fish.py and wrote
// test/fixtures/moonbell-fish.json. Evidence: WSL-verified; it says nothing about speed on a graphics card.
const test = require('node:test');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const fs = require('node:fs');
const path = require('node:path');

const COMPANION = path.resolve(__dirname, '..', '..');
const STUDY = path.resolve(COMPANION, '..', 'art', 'moonbell-hd');
const REFERENCE = JSON.parse(fs.readFileSync(path.join(COMPANION, 'test', 'fixtures', 'moonbell-fish.json'), 'utf8'));
const STUDIED = Object.keys(REFERENCE.fish).map(Number);
const loadMesh = () => import('../../src/renderer/look/moonbell/fish-mesh.js');

const POSITION_ERROR = 1e-6; // in the study's units; a fish is about 2 units long
const WHOLE_ERROR = 1e-7; // for one number over a whole fish: one vertex of the largest, 0.004 out of place, still shows
const at = (list, i) => [list[3 * i], list[3 * i + 1], list[3 * i + 2]];
const axes = (f) => [0, 1, 2].map(f);
const largestGap = (a, b) => Math.max(...a.map((v, k) => Math.abs(v - b[k])));
// One line of the fixture's samples (moonbell-reference.py lists the order).
const sampleOf = (row) => ({ i: row[0], position: row.slice(1, 4), colour: row.slice(4, 7), normal: row.slice(7, 10), swimming: row.slice(10, 13) });

test('the reference numbers were made from the study\'s present files', () => {
  for (const [name, expected] of Object.entries(REFERENCE.sources)) {
    const actual = crypto.createHash('sha256').update(fs.readFileSync(path.join(STUDY, name))).digest('hex');
    assert.equal(actual, expected, `art/moonbell-hd/${name} changed: make the numbers again with moonbell-reference.py`);
  }
});

for (const model of STUDIED) {
  test(`fish ${model} has the study's counts, positions and colours`, async () => {
    const { buildFish } = await loadMesh();
    const { positions, colours, indices } = buildFish(model);
    const expected = REFERENCE.fish[model];
    assert.deepEqual([positions.length / 3, colours.length / 3, indices.length / 3], [expected.vertices, expected.vertices, expected.triangles]);
    for (const { i, position, colour } of expected.samples.map(sampleOf)) {
      assert.ok(largestGap(at(positions, i), position) <= POSITION_ERROR, `vertex ${i} is at ${at(positions, i)}, not ${position}`);
      assert.ok(largestGap(at(colours, i), colour) <= POSITION_ERROR, `vertex ${i} is coloured ${at(colours, i)}, not ${colour}`);
    }
  });
}

// The samples above are 40 places on a fish. These cover every vertex and every triangle, its outside included.
for (const model of STUDIED) {
  test(`fish ${model} matches the study as a whole: its triangles, bounds, mean place and mean colour`, async () => {
    const { buildFish } = await loadMesh();
    const { positions, colours, indices } = buildFish(model);
    const expected = REFERENCE.fish[model];
    const count = positions.length / 3;
    const mean = (list) => axes((k) => { let sum = 0; for (let i = k; i < list.length; i += 3) sum += list[i]; return sum / count; });
    const limits = [Math.min, Math.max].map((pick) => axes((k) => { let v = positions[k]; for (let i = k; i < positions.length; i += 3) v = pick(v, positions[i]); return v; }));
    const triangles = Buffer.alloc(indices.length * 2);
    indices.forEach((index, i) => triangles.writeUInt16LE(index, 2 * i));
    assert.equal(crypto.createHash('sha256').update(triangles).digest('hex'), expected.trianglesSha256, 'the list of triangles');
    limits.forEach((limit, i) => assert.ok(largestGap(limit, expected.bounds[i]) <= POSITION_ERROR, `bounds ${limits}`));
    assert.ok(largestGap(mean(positions), expected.meanPosition) <= WHOLE_ERROR, `mean place ${mean(positions)}, not ${expected.meanPosition}`);
    assert.ok(largestGap(mean(colours), expected.meanColour) <= WHOLE_ERROR, `mean colour ${mean(colours)}, not ${expected.meanColour}`);
  });
}

test('the twelve fish of the study are 297,930 vertices and 575,028 triangles in all', async () => {
  const { buildFish } = await loadMesh();
  const fish = STUDIED.map((model) => buildFish(model));
  const total = (count) => fish.reduce((sum, one) => sum + count(one), 0);
  assert.equal(fish.length, 12);
  assert.deepEqual([total((f) => f.positions.length / 3), total((f) => f.indices.length / 3)], [297930, 575028]);
});

test('the surface normals lie within 1 degree of the study\'s for 99 of 100 samples, and all have length 1', async () => {
  const { buildFish } = await loadMesh();
  const angles = STUDIED.flatMap((model) => {
    const { positions, normals } = buildFish(model);
    assert.equal(normals.length, positions.length);
    return REFERENCE.fish[model].samples.map(sampleOf).map(({ i, normal }) => {
      const actual = at(normals, i);
      assert.ok(Math.abs(Math.hypot(...actual) - 1) < 1e-6, `fish ${model}, vertex ${i}: ${actual}`);
      const cosine = actual[0] * normal[0] + actual[1] * normal[1] + actual[2] * normal[2];
      return (Math.acos(Math.max(-1, Math.min(1, cosine))) * 180) / Math.PI;
    });
  }).sort((a, b) => a - b);
  assert.equal(angles.length, 480);
  assert.ok(angles[Math.ceil(angles.length * 0.99) - 1] <= 1, `the 99th percentile is ${angles[Math.ceil(angles.length * 0.99) - 1]} degrees`);
});

// The swim motion of art/moonbell-hd/build_fish.py, pose(), written to use a fish's `joint` and `reach` where the study
// measures them from the vertex again. A drawing step can do the same on the graphics card.
const clamp = (v) => Math.max(0, Math.min(1, v));
const SWAY = { 6308: 0.34, 13890: 0.24, 8959: 0.215, 6361: 0.32, 251524: 0.59 }; // how far each spine swings; others 0.5
const STEP = 0.005; // the length of the spine's straight pieces

function spineCurve(model, joint, phase) {
  const eel = model === 13757;
  const curve = [[joint, 0, 0]];
  for (let i = 1; i <= 400; i += 1) {
    const [x, y] = curve[i - 1];
    const t = i * STEP;
    const turn = (eel ? 0.27 + 0.45 * t : SWAY[model] ?? 0.5) * Math.min(1, t * 2.5) * Math.sin(phase - t * (eel ? 6.7 : 3.7));
    curve.push([x - STEP * Math.cos(turn), y + STEP * Math.sin(turn), turn]);
  }
  return curve;
}

function swimSpine([x0, y0, z0], reach, curve, model, phase) {
  const u = reach / STEP;
  const j = Math.trunc(u);
  const [x, y, turn] = axes((k) => curve[j][k] + (curve[j + 1][k] - curve[j][k]) * (u - j));
  let z = z0 + 0.046 * Math.max(0, Math.abs(y0) - 0.18) * Math.sin(phase * 2 + x0 * 7.5);
  let sideways = y;
  if (model === 251524) z += 0.095 * Math.max(0, -x0 - 0.205) * Math.sin(phase * 2 - 5 * x0 + 6 * y0);
  if (model === 13759) z += 0.052 * Math.max(0, z0 - 0.33) * Math.sin(phase - 5 * x0);
  if (model === 8959) sideways += 0.062 * Math.min(1, Math.max(0, Math.abs(z0) - 0.19) * 4) * Math.sin(phase - 10 * x0 + z0);
  if (model === 13757) z += 0.04 * reach * Math.sin(phase - 4 * reach);
  return [(reach === 0 ? x0 : x) + y0 * Math.sin(turn), sideways + y0 * Math.cos(turn), z];
}

function swimSquid([x, y, z], reach, phase) {
  const pulse = clamp(-x * 9) * 0.087 * Math.sin(phase + 2 * x);
  const skirt = Math.max(0, Math.abs(y) - 0.16);
  return [x + 0.016 * pulse, y * (1 + pulse) + reach * reach * 0.178 * Math.sin(phase - 9 * reach + 4 * z),
    z * (1 + pulse) + 0.27 * reach * reach * Math.sin(phase - 7 * reach + 6 * y) + skirt * 0.23 * Math.sin(phase + x * 5)];
}

function swimLobster([x, y, z], reach, joint, phase) {
  const turned = (px, pz, angle) => [px + (x - px) * Math.cos(angle) - (z - pz) * Math.sin(angle), y,
    pz + (x - px) * Math.sin(angle) + (z - pz) * Math.cos(angle)];
  if (reach > 0) return turned(joint, 0, 0.27 * Math.sin(phase - 3 * x) * Math.min(1, reach * 7));
  if (x > 0.321 && Math.abs(y) > 0.246 && z < 0.26) return turned(0.321, -0.12, 0.128 * Math.sin(phase + 4 * y));
  if (Math.abs(y) > 0.237 && x < 0.24 && z < 0) return turned(x, -0.01, 0.207 * Math.sin(phase + 7 * y + 13 * x));
  return [x, y, z > 0.226 ? z + Math.max(0, x - 0.272) * 0.061 * Math.sin(phase + 5 * y) : z];
}

for (const model of STUDIED) {
  test(`fish ${model} swims as the study's from its rest shape, joint and reach`, async () => {
    const { buildFish } = await loadMesh();
    const { positions, reach, joint, motion } = buildFish(model);
    assert.equal(reach.length, positions.length / 3);
    assert.equal(motion, { 13755: 'squid', 13888: 'lobster' }[model] ?? 'spine');
    const curve = spineCurve(model, joint, REFERENCE.phase);
    let moved = 0;
    for (const { i, position, swimming } of REFERENCE.fish[model].samples.map(sampleOf)) {
      const rest = at(positions, i);
      const actual = motion === 'squid' ? swimSquid(rest, reach[i], REFERENCE.phase)
        : motion === 'lobster' ? swimLobster(rest, reach[i], joint, REFERENCE.phase)
          : swimSpine(rest, reach[i], curve, model, REFERENCE.phase);
      assert.ok(largestGap(actual, swimming) <= 2 * POSITION_ERROR, `vertex ${i} (${motion}, reach ${reach[i]}) swims to ${actual}, not ${swimming}`);
      if (reach[i] > 0 && largestGap(position, swimming) > 0.01) moved += 1;
    }
    assert.ok(moved >= 5, `only ${moved} samples with a reach move`);
  });
}

test('the lobster\'s tail beats without its rear legs, which stand beside it', async () => {
  const { buildFish } = await loadMesh();
  const { positions, reach, joint } = buildFish(13888);
  // build_fish.py turns only what is within 0.226 of the middle with the tail, and legs from 0.237 out.
  const behind = Array.from(reach, (v, i) => ({ reach: v, x: positions[3 * i], breadth: Math.abs(positions[3 * i + 1]) })).filter(({ x }) => x < joint);
  const [legs, tail] = [behind.filter((v) => v.breadth > 0.237), behind.filter((v) => v.breadth < 0.22)];
  assert.ok(legs.length > 100 && tail.length > 1000, `${legs.length} leg and ${tail.length} tail vertices`);
  assert.ok(legs.every((v) => v.reach === 0), 'a leg moves with the tail');
  assert.ok(tail.every((v) => v.reach > 0), 'part of the tail stays behind');
});

// The art study counted these with its own Python (sculpt.py with other loop counts): 241,372 is the middle figure in
// the plan's budgets, 156,208 the study's lower one.
const LEVELS = { full: [297930, 575028], middle: [128714, 241372], low: [85354, 156208] };

for (const [detail, expected] of Object.entries(LEVELS)) {
  test(`${detail} detail draws the twelve fish with ${expected[1]} triangles, every number valid, in the same size and colours`, async () => {
    const { buildFish } = await loadMesh();
    const totals = [0, 0];
    for (const model of STUDIED) {
      const { positions, normals, colours, reach, indices } = buildFish(model, { detail });
      const count = positions.length / 3;
      totals[0] += count;
      totals[1] += indices.length / 3;
      assert.ok(positions.every(Number.isFinite) && reach.every((v) => v >= 0 && v < 2), `fish ${model}: positions and reach`);
      assert.ok(colours.every((v) => v >= 0 && v <= 1), `fish ${model}: colours`);
      assert.ok(indices.every((i) => i < count), `fish ${model}: indices`);
      for (let i = 0; i < count; i += 1) assert.ok(Math.abs(Math.hypot(...at(normals, i)) - 1) < 1e-6, `fish ${model}: normal ${i} is ${at(normals, i)}`);
      const { bounds, meanColour } = REFERENCE.fish[model];
      [Math.min, Math.max].forEach((pick, side) => axes((k) => {
        const limit = positions.reduce((v, p, i) => (i % 3 === k ? pick(v, p) : v), positions[k]);
        assert.ok(Math.abs(limit - bounds[side][k]) < 0.01, `fish ${model}: bound ${side}, axis ${k} is ${limit}, not about ${bounds[side][k]}`);
      }));
      axes((k) => {
        const mean = colours.reduce((sum, c, i) => (i % 3 === k ? sum + c : sum), 0) / count;
        assert.ok(Math.abs(mean - meanColour[k]) < 0.08, `fish ${model}: mean colour ${k} is ${mean}, not about ${meanColour[k]}`);
      });
    }
    assert.deepEqual(totals, expected);
  });
}

test('a model or a detail that does not exist is refused by name', async () => {
  const { buildFish } = await loadMesh();
  assert.throws(() => buildFish(4603), /no fish model 4603/);
  assert.throws(() => buildFish(6291, { detail: 'huge' }), /no fish detail huge/);
});

// A fish without a model of its own borrows one in a plain coat (species.js). These coats use colours no fish has, so a
// part that kept the study's paint shows.
const LOUD = { belly: [1, 0, 0], side: [0, 1, 0], back: [0, 0, 1], fins: [[1, 1, 0], [0, 1, 1]], trim: [1, 0, 1], iris: [0.5, 1, 0] };
const QUIET = { belly: [0.9, 0.9, 0.9], side: [0.6, 0.6, 0.6], back: [0.3, 0.3, 0.3], fins: [[0.2, 0.2, 0.2], [0.7, 0.7, 0.7]], trim: [0.4, 0.4, 0.4], iris: [0.1, 0.1, 0.1] };
const HEAD = { 6291: 0.2, 6308: 0.35, 6359: 0.35, 6361: 0.48, 13757: 0.64, 13890: 0.34 }; // just behind each gill

for (const model of Object.keys(HEAD).map(Number)) {
  test(`in a coat, shape ${model} keeps its form and loses the study's paint and marks`, async () => {
    const { buildFish } = await loadMesh();
    const [own, loud, quiet] = [null, LOUD, QUIET].map((coat) => buildFish(model, { detail: 'low', coat }));
    const count = loud.positions.length / 3;
    const ownCount = own.positions.length / 3;
    if (model === 13890) assert.equal(count, ownCount, 'its plates are part of its form');
    else assert.ok(count < ownCount, 'the marks are left out');
    const reachOf = (fish, k) => fish.positions.reduce((v, p, i) => (i % 3 === k ? Math.max(v, Math.abs(p)) : v), 0);
    axes((k) => assert.ok(Math.abs(reachOf(own, k) - reachOf(loud, k)) < 1e-6, `axis ${k}`));

    const wearing = (colour) => Array.from({ length: count }, (_, i) => i).filter((i) => largestGap(at(loud.colours, i), colour) < 1e-3);
    const height = (list) => list.reduce((sum, i) => sum + loud.positions[3 * i + 2], 0) / list.length;
    for (const colour of [LOUD.belly, LOUD.side, LOUD.back, ...LOUD.fins, LOUD.trim]) {
      assert.ok(wearing(colour).length >= 20, `${wearing(colour).length} vertices wear ${colour}`);
    }
    for (const side of [-1, 1]) assert.ok(wearing(LOUD.iris).some((i) => side * loud.positions[3 * i + 1] > 0), `the iris on side ${side}`);
    assert.ok(height(wearing(LOUD.belly)) < height(wearing(LOUD.side)) && height(wearing(LOUD.side)) < height(wearing(LOUD.back)), 'belly, side, back');

    // The cheek has no blush of the study's: under the jaw it is the belly's colour.
    const jaw = model === 13757 ? 0.78 : 0.57;
    const under = Array.from({ length: count }, (_, i) => at(loud.positions, i)).map(([x, y, z], i) => ({ x, y, z, i }))
      .filter(({ x, y }) => Math.abs(x - jaw) < 0.06 && Math.abs(y) < 0.01).sort((a, b) => a.z - b.z)[0];
    assert.ok(largestGap(at(loud.colours, under.i), LOUD.belly) < 1e-3, `under the jaw: ${at(loud.colours, under.i)}`);

    // Only the eyes' ink and white and the lines of the mouth and gill are the same in every coat, all on the head.
    for (let i = 0; i < count; i += 1) {
      if (largestGap(at(loud.colours, i), at(quiet.colours, i)) < 1e-3) {
        assert.ok(loud.positions[3 * i] > HEAD[model], `vertex ${i} at ${at(loud.positions, i)} keeps ${at(loud.colours, i)} in every coat`);
      }
    }
  });
}
