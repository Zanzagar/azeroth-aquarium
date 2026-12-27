'use strict';
// How a fish of the simulation, whose tank is one display wide, swims through a tank across several (src/renderer/look/roam.js).
// The simulation is the addon's own Lua. Evidence: WSL-verified logic.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { Lua } = require('wasmoon-lua5.1');
const { near } = require('../helpers/look-near.js');

const COMPANION = path.resolve(__dirname, '..', '..');
const RENDERER = path.join(COMPANION, 'src', 'renderer');
test.before(async () => (await import(path.join(COMPANION, 'scripts', 'copy-lua.mjs'))).copyLua());

const STYLES = ['midwater', 'darter', 'drifter', 'surface', 'bottom', 'lurker'];
// A stream of numbers from 0 to 1, the same in every run.
const randomOf = (seed) => () => ((seed = seed * 16807 % 2147483647) - 1) / 2147483646;

// Twelve fish, two of every style, in a tank that many displays wide.
async function open(t, spread) {
  const { createSim } = await import(path.join(RENDERER, 'sim.js'));
  const { createRoam } = await import(path.join(RENDERER, 'look', 'roam.js'));
  const sim = await createSim({ Lua, wasmUri: path.join(path.dirname(require.resolve('wasmoon-lua5.1')), 'liblua5.1.wasm'),
    readLua: (name) => fs.readFileSync(path.join(COMPANION, 'lua', name), 'utf8'), seed: 4711 });
  t.after(() => sim.close());
  sim.setResidents([...STYLES, ...STYLES].map((style) => ({ item: 6291, q: 1, style })));
  return { sim, roam: createRoam({ spread, random: randomOf(99) }) };
}
const fishIn = (places) => Array.from({ length: places.length / 4 }, (_, i) => [...places.subarray(4 * i, 4 * i + 4)]);

test('in a tank across several displays each fish swims just as the simulation has it, at its own pace, and may only swim on where it would have turned', async (t) => {
  for (const spread of [2, 3, 1.3]) {
    const { sim, roam } = await open(t, spread);
    let was = fishIn(sim.step(0));
    let now = fishIn(roam.start(sim.step(0)));
    assert.deepEqual(now.map(([, y, z, facing]) => [y, z, facing]), was.map(([, y, z, facing]) => [y, z, facing]), 'as it is, somewhere in the tank');
    let [turns, on] = [0, 0];
    for (let step = 0; step < 30 * 90; step++) {
      const places = sim.step(1 / 30);
      const [sims, next] = [fishIn(places), fishIn(roam.follow(places))];
      for (const [i, [x, y, z, facing]] of next.entries()) {
        const [[x0, , , facing0], [x1, y1, z1, facing1]] = [was[i], sims[i]];
        assert.deepEqual([y, z], [y1, z1], 'as high and as deep');
        near(Math.abs(x - now[i][0]) * spread, Math.abs(x1 - x0), 1e-9, 'as far in one step, counted in widths of a tank on one display');
        assert.ok(x >= 0.03 / spread - 1e-9 && x <= 1 - 0.03 / spread + 1e-9, `${x}: behind the glass, as far from its ends as in the simulation`);
        near((x - now[i][0]) * spread * facing, (x1 - x0) * facing1, 1e-9, 'forwards where the simulation swims forwards, also in the step in which it turns a fish that swims on');
        if (facing1 === facing0) assert.equal(facing, now[i][3]);
        else if (facing === now[i][3]) on += 1;
        else turns += 1;
      }
      [was, now] = [sims, next];
    }
    assert.ok(turns > 20 && on > 3, `spread ${spread}: ${turns} turned and ${on} swam on`);
  }
});

test('no part of a wide tank stays without fish, and in half an hour nearly every fish comes to every display', async (t) => {
  for (const spread of [2, 3]) {
    const { sim, roam } = await open(t, spread);
    roam.start(sim.step(0));
    const parts = 5 * spread; // a fifth of a display each
    const time = new Array(parts).fill(0);
    const seen = Array.from({ length: 12 }, () => new Set());
    const steps = 4 * 1800; // half an hour
    for (let step = 0; step < steps; step++) {
      for (const [i, [x]] of fishIn(roam.follow(sim.step(1 / 4))).entries()) {
        time[Math.floor(x * parts)] += parts / 12 / steps;
        seen[i].add(Math.floor(x * spread));
      }
    }
    assert.ok(time.slice(1, -1).every((share) => share > 0.3 && share < 2.2), `${spread}: ${time.map((share) => share.toFixed(2))}`);
    assert.ok(time[0] > 0.02 && time.at(-1) > 0.02, `${time.map((share) => share.toFixed(2))}: and its two ends, where a tank on one display has few as well`);
    assert.ok(seen.filter((displays) => displays.size === spread).length >= 9, `${spread}: ${seen.map((displays) => displays.size)}`);
  }
});

test('other fish start anew, each somewhere in the tank; none are none', async (t) => {
  const { sim, roam } = await open(t, 2);
  assert.equal(roam.start(sim.step(0)).length, 48);
  sim.setResidents([]);
  assert.equal(roam.start(sim.step(0)).length, 0);
  sim.setResidents(Array.from({ length: 40 }, () => ({ item: 6291, q: 1, style: 'midwater' })));
  const across = fishIn(roam.start(sim.step(0))).map(([x]) => x);
  assert.ok(across.some((x) => x < 0.3) && across.some((x) => x > 0.7) && across.every((x) => x > 0 && x < 1), `${across}`);
});
