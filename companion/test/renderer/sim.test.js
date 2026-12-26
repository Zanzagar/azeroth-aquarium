'use strict';
// The tank page's sim (src/renderer/sim.js): the addon's own pure Lua, unchanged, in PUC Lua 5.1 compiled to WASM
// (wasmoon-lua5.1, here its ES module build running in Node, the build the page bundles). Evidence: WSL-verified
// (Node 26 on this box). The real page runs it in Electron in slice 3's smoke test.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { findLua51 } = require('../helpers/lua51.js');

const COMPANION = path.resolve(__dirname, '..', '..');
const REPO = path.resolve(COMPANION, '..');
const ADDON = path.join(REPO, 'AzerothAquarium');
const WASM = require.resolve('wasmoon-lua5.1/dist/liblua5.1.wasm', { paths: [COMPANION] });
const NATIVE_DRIVER = path.join(COMPANION, 'test', 'drivers', 'sim-native.lua');

const loadSim = () => import(path.join(COMPANION, 'src', 'renderer', 'sim.js'));
const loadLuaFiles = () => import(path.join(COMPANION, 'src', 'renderer', 'lua-files.js'));
const loadWasmoon = () => import(require.resolve('wasmoon-lua5.1', { paths: [COMPANION] }).replace(/index\.js$/, 'index.mjs'));

const readAddonLua = (name) => fs.readFileSync(path.join(ADDON, name), 'utf8');

// A sim on the addon's real files, closed when the test ends.
async function newSim(t, { seed = 42, readLua = readAddonLua } = {}) {
  const [{ createSim }, { Lua }] = await Promise.all([loadSim(), loadWasmoon()]);
  const sim = await createSim({ Lua, wasmUri: WASM, readLua, seed });
  t.after(() => sim.close());
  return sim;
}

const native = findLua51({ env: process.env, repo: REPO, exists: fs.existsSync });
const nativeSkip = native.lua ? false
  : `native Lua 5.1 comparison SKIPPED: no Lua 5.1 binary at ${native.tried.join(' or ')} (set LUA51)`;
if (nativeSkip) process.stderr.write(`\n*** ${nativeSkip} ***\n\n`);

// runNative(driver, seed, steps, fps, residents) -> the driver's digest printed by native Lua 5.1.
async function runNative(driver, seed, steps, fps, residents) {
  const { LUA_FILES } = await loadLuaFiles();
  const args = [NATIVE_DRIVER, ADDON, String(seed), String(steps), String(fps), String(LUA_FILES.length), ...LUA_FILES];
  for (const r of residents) args.push(String(r.item), String(r.q), r.style);
  const out = spawnSync(native.lua, args, { input: driver, encoding: 'utf8' });
  assert.equal(out.status, 0, `native Lua failed: ${out.error ? out.error.message : out.stderr}`);
  return out.stdout;
}

// The digest's numbers for one swimmer: its last four fields are x, y, z and facing.
const digestPositions = (digest) => digest.split('\n').flatMap((line) => line.split('\t').slice(-4).map(Number));

// The brief's six residents. Scenario A is the plan's spike (asap-plan.md Appendix A, S1 and S9): quality 1 and
// midwater, as Sim/Tank gives a Common catch. Scenario B gives the same items every quality and every Motion style.
const SIX = [4603, 6289, 6291, 6303, 6308, 6317];
const SCENARIOS = {
  'the spike\'s residents (quality 1, midwater)': SIX.map((item) => ({ item, q: 1, style: 'midwater' })),
  'every quality and style': SIX.map((item, i) => ({
    item, q: i, style: ['bottom', 'midwater', 'darter', 'surface', 'lurker', 'drifter'][i],
  })),
};

for (const [label, residents] of Object.entries(SCENARIOS)) {
  test(`900 steps of ${label} with seed 42 match native Lua 5.1 running the same driver`, { skip: nativeSkip }, async (t) => {
    const { DRIVER_LUA } = await loadSim();
    const sim = await newSim(t, { seed: 42 });
    sim.setResidents(residents);
    let positions;
    for (let i = 0; i < 900; i += 1) positions = sim.step(1 / 30);
    const expected = await runNative(DRIVER_LUA, 42, 900, 30, residents);
    assert.equal(sim.digest(), expected);
    assert.deepEqual([...positions], digestPositions(expected));
  });
}

// An independent oracle: the addon's own in-game tank (Sim/Tank) on native Lua 5.1, sharing no code with the page's
// driver (test/drivers/tank-native.lua). Sim/Tank picks a swimmer's style from its quality (STYLE_BY_QUALITY,
// AzerothAquarium/Sim/Tank.lua:18: bottom, midwater, darter, surface, lurker, drifter for 0-5), and both scenarios
// give the page exactly those styles, so the two must agree digit for digit.
const TANK_NATIVE = path.join(COMPANION, 'test', 'drivers', 'tank-native.lua');

function runTank(seed, steps, fps, residents) {
  const args = [TANK_NATIVE, ADDON, String(seed), String(steps), String(fps)];
  for (const r of residents) args.push(String(r.item), String(r.q));
  const out = spawnSync(native.lua, args, { encoding: 'utf8' });
  assert.equal(out.status, 0, `native Sim/Tank failed: ${out.error ? out.error.message : out.stderr}`);
  return out.stdout.split('\n').flatMap((line) => line.split('\t').map(Number));
}

for (const [label, residents] of Object.entries(SCENARIOS)) {
  test(`900 steps of ${label} swim exactly as the addon's own Sim/Tank swims them on native Lua 5.1`, { skip: nativeSkip }, async (t) => {
    const sim = await newSim(t, { seed: 42 });
    sim.setResidents(residents);
    let positions;
    for (let i = 0; i < 900; i += 1) positions = sim.step(1 / 30);
    assert.deepEqual([...positions], runTank(42, 900, 30, residents));
  });
}

// 48 residents: the six items, each in all six qualities, then repeated, with the six styles in turn.
const FORTY_EIGHT = Array.from({ length: 48 }, (_, i) => ({
  item: SIX[i % 6], q: Math.floor(i / 6) % 6, style: ['midwater', 'bottom', 'surface', 'darter', 'drifter', 'lurker'][i % 6],
}));

test('20,000 steps of 48 swimmers, reading their positions every step, keep Lua\'s memory under 2 MB', async (t) => {
  const sim = await newSim(t, { seed: 7 });
  sim.setResidents(FORTY_EIGHT);
  let most = 0;
  for (let i = 1; i <= 20000; i += 1) {
    const positions = sim.step(1 / 30);
    assert.equal(positions.length, 48 * 4);
    if (i % 500 === 0) most = Math.max(most, sim.memoryKB());
  }
  assert.ok(most > 0 && most < 2048, `Lua's memory reached ${most} KB`);
});

test('a resident\'s name comes from the Catalog, and an item it does not name is "Unknown fish"', async (t) => {
  const sim = await newSim(t);
  const looks = sim.setResidents([
    { item: 6291, q: 1, style: 'midwater' }, // Data/Catalog.lua:17
    { item: 999999, q: 1, style: 'midwater' }, // in no table
    { item: 19808, q: 2, style: 'midwater' }, // Data/Catalog.lua:167: a row with no name (no ItemSparse row)
  ]);
  assert.deepEqual(looks.map((l) => l.name), ['Raw Brilliant Smallfish', 'Unknown fish', 'Unknown fish']);
});

// Expected bodies worked out by hand from Data/Visuals.lua: TIERS[q] (lines 88-95) picks entry itemID % #tier + 1, and
// ARCHETYPES (lines 25-55) give its scale. Quality 0 and 1: smallfish (0.8) for an even item, frenzy (1) for an odd one;
// 2: piranha (0.9); 3: shark, hammerhead, seasnake (1.5) for itemID % 3 = 0, 1, 2; 4 and 5: manaray (1.4) even, lionfish
// (1.1) odd.
test('every resident gets its body and size from Visuals.Resolve, by item and quality, unknown items included', async (t) => {
  const sim = await newSim(t);
  const looks = sim.setResidents([
    { item: 6308, q: 0, style: 'bottom' }, { item: 6291, q: 1, style: 'midwater' }, { item: 999999, q: 2, style: 'darter' },
    { item: 6291, q: 3, style: 'lurker' }, { item: 6289, q: 3, style: 'lurker' }, { item: 6290, q: 3, style: 'lurker' },
    { item: 6308, q: 4, style: 'drifter' }, { item: 6317, q: 5, style: 'drifter' },
  ]);
  assert.deepEqual(looks.map((l) => [l.archetype, l.scale]), [
    ['smallfish', 0.8], ['frenzy', 1], ['piranha', 0.9], ['shark', 1.5], ['hammerhead', 1.5], ['seasnake', 1.5],
    ['manaray', 1.4], ['lionfish', 1.1],
  ]);
  assert.deepEqual(looks.map((l) => [l.item, l.q]), [[6308, 0], [6291, 1], [999999, 2], [6291, 3], [6289, 3], [6290, 3],
    [6308, 4], [6317, 5]]);
});

test('a quality outside 0-5, a fraction or none is read as the writer reads it (Appendix B), and a bad item as 0', async (t) => {
  const sim = await newSim(t);
  const looks = sim.setResidents([{ item: 6291, q: 9, style: 'midwater' }, { item: 6291, q: -3, style: 'midwater' },
    { item: 6291, style: 'midwater' }, { item: 6291, q: 2.7, style: 'midwater' }, { item: 'x', q: 1, style: 'midwater' }]);
  // 6291 is odd: lionfish at 5, frenzy at 0 and 1, piranha at 2; item 0 is even: smallfish (Data/Visuals.lua:88-95).
  assert.deepEqual(looks.map((l) => [l.item, l.q, l.archetype]), [[6291, 5, 'lionfish'], [6291, 0, 'frenzy'],
    [6291, 1, 'frenzy'], [6291, 2, 'piranha'], [0, 1, 'smallfish']]);
  assert.equal(looks[4].name, 'Unknown fish');
});

test('an unknown, empty or missing style swims exactly as midwater does', async (t) => {
  const steps = async (style) => {
    const sim = await newSim(t, { seed: 99 });
    const [look] = sim.setResidents([{ item: 6291, q: 1, style }]);
    let positions;
    for (let i = 0; i < 300; i += 1) positions = sim.step(1 / 30);
    return { style: look.style, positions: [...positions] };
  };
  const midwater = await steps('midwater');
  // Only a string crosses into Lua as a style: wasmoon would copy an object in as a table, and throws on a BigInt.
  for (const style of ['zigzag', '', undefined, 7, { name: 'bottom' }, ['bottom'], 5n]) {
    assert.deepEqual(await steps(style), midwater, `style ${String(style)}`);
  }
  assert.notDeepEqual((await steps('bottom')).positions, midwater.positions);
});

test('a resident Visuals gives no body gets the generic body (archetype null), and still swims', async (t) => {
  // An ITEM_OVERRIDES row asking for the item icon (Data/Visuals.lua:101) makes Resolve return nil. The override is
  // added at the end of the file's own chunk, where its local Visuals table is in scope.
  const readLua = (name) => readAddonLua(name)
    + (name === 'Data/Visuals.lua' ? '\nVisuals.ITEM_OVERRIDES[123] = { icon = true }\n' : '');
  const sim = await newSim(t, { readLua });
  const [look] = sim.setResidents([{ item: 123, q: 1, style: 'midwater' }]);
  assert.equal(look.archetype, null);
  assert.equal(look.scale, 1);
  const before = [...sim.step(1 / 30)];
  for (let i = 0; i < 60; i += 1) sim.step(1 / 30);
  assert.notDeepEqual([...sim.step(1 / 30)], before);
});

test('createSim refuses to start without the bundled WASM, so wasmoon never downloads its own', async () => {
  const { createSim } = await loadSim();
  const made = [];
  const Lua = { create: async (options) => { made.push(options); throw new Error('stop here'); } };
  for (const wasmUri of [undefined, '', null, 5]) {
    await assert.rejects(createSim({ Lua, wasmUri, readLua: readAddonLua, seed: 1 }), TypeError);
  }
  assert.deepEqual(made, []);
  await assert.rejects(createSim({ Lua, wasmUri: 'app://local/liblua5.1.wasm', readLua: readAddonLua, seed: 1 }), /stop here/);
  assert.deepEqual(made, [{ customWasmUri: 'app://local/liblua5.1.wasm' }]);
});

test('the six files load in the TOC\'s order, each as "@<name>" with the addon\'s name and one shared namespace', async (t) => {
  const asked = [];
  const readLua = (name) => {
    asked.push(name);
    return `${readAddonLua(name)}
assert(select("#", ...) == 2 and (...) == "AzerothAquarium", "${name}: called without the addon's name")
assert(debug.getinfo(1, "S").source == "@${name}", "${name}: wrong chunk name")
assert(ns.name == "AzerothAquarium", "${name}: not Init's namespace")
`;
  };
  await newSim(t, { readLua });
  assert.deepEqual(asked, ['Core/Init.lua', 'Core/Util.lua', 'Sim/Motion.lua', 'Data/ModelCandidates.lua',
    'Data/Catalog.lua', 'Data/Visuals.lua']);
});

test('step returns x, y, z and facing for every swimmer, inside the tank, and a bad dt moves nothing', async (t) => {
  const sim = await newSim(t, { seed: 3 });
  sim.setResidents(FORTY_EIGHT.slice(0, 12));
  let positions;
  for (let i = 0; i < 600; i += 1) positions = sim.step(1 / 30);
  assert.equal(positions.length, 12 * 4);
  for (let i = 0; i < 12; i += 1) {
    const [x, y, z, facing] = positions.slice(i * 4, i * 4 + 4);
    for (const v of [x, y, z]) assert.ok(v >= 0 && v <= 1, `swimmer ${i + 1}: ${v} is outside the tank`);
    assert.ok(facing === 1 || facing === -1, `swimmer ${i + 1}: facing ${facing}`);
  }
  const held = [...positions];
  for (const dt of [0, -1, NaN, Infinity, undefined, '0.1']) assert.deepEqual([...sim.step(dt)], held, `dt ${dt}`);
  assert.equal(sim.digest().split('\n').length, 12);
});

test('setResidents starts again from the seed, so the same residents swim the same way, and fewer leave no trace', async (t) => {
  const sim = await newSim(t, { seed: 11 });
  const run = (list) => {
    sim.setResidents(list);
    let positions;
    for (let i = 0; i < 120; i += 1) positions = sim.step(1 / 30);
    return [...positions];
  };
  const first = run(FORTY_EIGHT);
  assert.deepEqual(run(FORTY_EIGHT), first);
  const fewer = run(FORTY_EIGHT.slice(0, 2));
  assert.equal(fewer.length, 8);
  assert.equal(sim.digest().split('\n').length, 2);
  assert.deepEqual(sim.setResidents([]), []);
  assert.equal(sim.step(1 / 30).length, 0);
  assert.equal(sim.digest(), '');
});

test('the tank draws at most MAX_SWIMMERS (256) residents, the first in the export\'s order', async (t) => {
  const { MAX_SWIMMERS } = await loadSim();
  assert.equal(MAX_SWIMMERS, 256);
  const sim = await newSim(t);
  const many = Array.from({ length: 300 }, (_, i) => ({ item: 6000 + i, q: 1, style: 'midwater' }));
  const looks = sim.setResidents(many);
  assert.equal(looks.length, 256);
  assert.deepEqual([looks[0].item, looks[255].item], [6000, 6255]);
  assert.equal(sim.step(1 / 30).length, 256 * 4);
});
