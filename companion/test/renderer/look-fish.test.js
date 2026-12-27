'use strict';
// The fish of the Moonbell look (src/renderer/look/moonbell/fish.js) through the look's contract, on stand-in canvases:
// which residents are drawn, where, how large, in which pose and in how much detail, against the art study
// (art/moonbell-hd/page.html). Evidence: WSL-verified drawing commands. What the shader makes of them is compared with the
// study's own shader by scripts/check-art.mjs.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { near } = require('../helpers/look-near.js');
const { studyPlaces } = require('../helpers/look-study.js');
const { studyBeat } = require('../helpers/study-pose.js');

const MOONBELL = path.resolve(__dirname, '../../src/renderer/look/moonbell');
const load = async () => ({ ...await import(path.join(MOONBELL, 'index.js')), ...await import(path.join(MOONBELL, 'species.js')),
  ...await import(path.resolve(MOONBELL, '../../palette.js')) });

// The study's twelve, in its order, and one more fish that nobody knows.
const TWELVE = [6291, 6643, 13755, 13888, 6308, 6359, 13757, 13890, 13759, 6361, 251524, 8959];
const UNKNOWN = 999999;

const fishOf = (item, more = {}) => ({ item, q: 1, style: 'midwater', ...more });
// n places spread over the tank, near and far, half of the fish facing left.
const placesOf = (n) => Float64Array.from(Array.from({ length: n }, (_, i) => [0.05 + 0.9 * (i * 0.618034 % 1), 0.25 + 0.6 * (i * 0.7549 % 1),
  0.1 + 0.8 * (i * 0.5698 % 1), i % 2 ? -1 : 1]).flat());
const viewOf = (items, more = {}) => ({ width: 1340, height: 650, ratio: 1, time: 7.3, night: false,
  residents: items.map((item) => (typeof item === 'number' ? fishOf(item) : item)), positions: placesOf(items.length), ...more });

const SPECK = () => ({ vertices: new Float32Array(30), indices: new Uint32Array(3) }); // for the reef, which does not matter here
async function openLook(options = {}, canvasOptions = {}) {
  const { openMoonbell } = await load();
  const canvases = createCanvases(canvasOptions);
  const look = openMoonbell({ createCanvas: canvases.create, buildPiece: SPECK, ...options });
  return { look, canvases };
}
function finish(look, view) {
  let steps = 0;
  do {
    look.step(view);
    steps += 1;
    assert.ok(steps < 200, 'the look never gets ready');
  } while (!look.ready());
  return steps;
}
// Steps until nothing is left to get ready. step does one, and whatever is to be looked at after it.
function settle(look, step) {
  let steps = 0;
  do {
    step();
    steps += 1;
    assert.ok(steps < 200, 'the look never settles');
  } while (!look.settled());
}
// The fish in one frame, as they stand on the tank: the middle of each in the page's pixels, the pixels to one unit of it,
// and what the shader was told.
function drawnFish(look, view) {
  const canvas = createCanvases().create(Math.round(view.width * view.ratio), Math.round(view.height * view.ratio));
  const ctx = canvas.getContext('2d');
  ctx.setTransform(view.ratio, 0, 0, view.ratio, 0, 0);
  look.fish(ctx, view);
  assert.deepEqual([ctx.depth, ctx.globalAlpha], [0, 1]);
  if (canvas.marks.length === 0) return [];
  assert.equal(canvas.marks.length, 1, 'all of them in one picture');
  const [{ image, source, shown, corner, right, down }] = canvas.marks;
  assert.deepEqual([source, corner], [[0, 0, image.width, image.height], [0, 0]]);
  near([right, down], [[canvas.width, 0], [0, canvas.height]], 1e-6);
  return shown.draws.map(({ uniforms: u, count, vertexArray }) => ({ x: (u.lens[2] + 1) / 2 * view.width, y: (1 - u.lens[3]) / 2 * view.height,
    size: [u.lens[0] * view.width / 2, u.lens[1] * view.height / 2], z: u.depth[0], yaw: u.view[0], tilt: u.view[1], phase: u.phase[0],
    motion: u.motion[0], spine: u.motion[0] === 0 ? u.spine : null, night: u.night[0], outline: u.outline, colour: u.outline[0] > 0 ? u.colour : null, count, shape: vertexArray.data }));
}
const bodies = (fish) => fish.filter(({ outline }) => !outline || outline.every((v) => v === 0));

test('each fish is drawn at its simulated place, moved inwards and sized as in the study', async () => {
  for (const more of [{}, { width: 2560, height: 1440 }, { width: 1024, height: 900, ratio: 1.25, night: true }]) {
    const view = viewOf(TWELVE, more);
    const { look } = await openLook();
    finish(look, view);
    const fish = bodies(drawnFish(look, view));
    assert.equal(fish.length, 12);
    const expected = studyPlaces(view).map(({ x, y, z, size }) => ({ x: (x + 1) / 2 * view.width, y: (1 - y) / 2 * view.height, size: [size, size], z }));
    const byPlace = (a, b) => a.x - b.x || a.y - b.y;
    near(fish.map(({ x, y, size, z }) => ({ x, y, size, z })).toSorted(byPlace), expected.toSorted(byPlace), 1e-6);
    assert.ok(fish.every(({ night }) => night === Number(view.night)));
    fish.forEach(({ yaw }, i) => assert.ok(Math.abs(yaw - (i % 2 ? Math.PI : 0)) < 0.14, `fish ${i} faces the right way from the start`));
  }
});

// The same residents in another order, each with its own place.
function reordered(view, order) {
  const { residents, positions } = view;
  return { ...view, residents: order.map((i) => residents[i]), positions: Float64Array.from(order.flatMap((i) => [...positions.subarray(4 * i, 4 * i + 4)])) };
}
// What is drawn, in an order of its own. The shapes are made anew in every look, so only their sizes are compared.
const signature = (fish) => fish.map((f) => JSON.stringify({ ...f, shape: f.shape.map((list) => list.length) })).toSorted();
const BEAT = 2 * Math.PI;
const apart = (a, b) => Math.min(Math.abs(a - b), BEAT - Math.abs(a - b)); // two phases of the beat

test('the motion follows the species and the resident: in another order, the same fish swim the same way in the same places', async () => {
  const view = viewOf([...TWELVE.with(1, fishOf(6643, { q: 2 })), 6291, 6303, 6291, UNKNOWN]);
  const other = reordered(view, [15, 3, 12, 0, 7, 14, 1, 9, 13, 2, 11, 5, 4, 10, 8, 6]);
  const frames = async (from) => {
    const { look } = await openLook();
    finish(look, from);
    return [0, 0.4, 9].map((later) => {
      const now = { ...from, time: from.time + later };
      look.step(now);
      return signature(drawnFish(look, now));
    });
  };
  const [a, b] = [await frames(view), await frames(other)];
  assert.equal(a[0].length, 17, 'sixteen fish, and the rim of one');
  assert.deepEqual(b, a);
});

test('twins that can be told apart keep their own beat when the list is in another order, also where the simulation then places them anew', async () => {
  // Two that differ in nothing but one of their coordinates, or where they look.
  for (const [axis, other] of [0.6, 0.6, 0.6, -1].entries()) {
    const positions = Float64Array.of(0.5, 0.5, 0.5, 1, 0.5, 0.5, 0.5, 1);
    positions[4 + axis] = other;
    const pairIn = async (order) => {
      const view = reordered(viewOf([6291, 6291], { positions }), order);
      const { look } = await openLook();
      finish(look, view);
      return signature(drawnFish(look, view));
    };
    assert.deepEqual(await pairIn([1, 0]), await pairIn([0, 1]), `axis ${axis}`);
  }

  const twins = [fishOf(6291, { q: 1 }), fishOf(6291, { q: 2 }), fishOf(6291, { q: 1, style: 'darter' }), fishOf(UNKNOWN), fishOf(288206), fishOf(6291, { q: 3 })];
  const beats = async (residents) => {
    const view = viewOf(residents); // the first place for the first of the list, as the simulation does it
    const { look } = await openLook();
    finish(look, view);
    const fish = bodies(drawnFish(look, view));
    return new Map(residents.map((resident, i) => [resident, fish.find(({ z }) => Math.abs(z - view.positions[4 * i + 2]) < 1e-6).phase]));
  };
  const first = await beats(twins);
  for (const order of [[5, 4, 3, 2, 1, 0], [2, 0, 4, 1, 5, 3]]) {
    const now = await beats(order.map((i) => twins[i]));
    for (const [resident, phase] of first) assert.equal(now.get(resident), phase, JSON.stringify(resident));
  }
});

test('twins beat their tails out of step, also twelve of them, and go on doing so', async () => {
  for (const items of [[6291, 6291], Array(12).fill(6291), [13755, 13755, 13888, 13888, UNKNOWN, 288206]]) {
    const view = viewOf(items);
    const { look } = await openLook();
    finish(look, view);
    for (const time of [7.3, 8, 500]) {
      const now = { ...view, time };
      look.step(now);
      const fish = bodies(drawnFish(look, now));
      assert.equal(fish.length, items.length);
      fish.forEach((one, i) => fish.slice(0, i).filter((two) => two.shape === one.shape)
        .forEach((two) => assert.ok(apart(one.phase, two.phase) > 0.3, `${items} at ${time}: ${one.phase} and ${two.phase}`)));
    }
  }
});

test('a fish that turns comes round in half a second or more, with its face to the glass, and never jumps', async () => {
  const view = viewOf([6291], { positions: Float64Array.of(0.5, 0.5, 0.5, 1) });
  const { look } = await openLook();
  finish(look, view);
  const heading = (time) => {
    const now = { ...view, time };
    look.step(now);
    return drawnFish(look, now)[0].yaw;
  };
  assert.ok(Math.abs(heading(7.3)) < 0.15, 'facing right');
  for (const [facing, goal] of [[-1, Math.PI], [1, 0]]) {
    view.positions[3] = facing;
    const start = view.time;
    const seen = [];
    for (let i = 1; i <= 60; i++) seen.push(heading(start + i / 30));
    view.time = start + 2;
    const steps = seen.map((v, i) => Math.abs(v - (i ? seen[i - 1] : Math.PI - goal)));
    assert.ok(Math.max(...steps) < 0.35, `a jump of ${Math.max(...steps)}`);
    assert.ok(seen.every((v) => v > -0.15 && v < Math.PI + 0.01), 'its tail never comes to the glass'); // snout at sin(yaw) towards the viewer
    assert.ok(Math.abs(seen[13] - goal) > 0.1 && Math.abs(seen[35] - goal) < 0.15, `${seen}`);
  }
});

test('a fish that is new faces the right way at once: it does not start with a turn', async () => {
  const { look } = await openLook();
  finish(look, viewOf([6291]));
  const next = viewOf([6291, 6291, 6303], { time: 7.33 });
  look.step(next);
  assert.deepEqual(drawnFish(look, next).map(({ yaw }) => Math.abs(yaw) > 1.5), [false, true, false]);
});

test('a fish that turns back half way does it from where it is', async () => {
  const view = viewOf([6291], { positions: Float64Array.of(0.5, 0.5, 0.5, 1) });
  const { look } = await openLook();
  finish(look, view);
  const seen = [];
  for (let i = 1; i <= 60; i++) {
    view.positions[3] = i > 9 ? 1 : -1;
    const now = { ...view, time: view.time + i / 30 };
    look.step(now);
    seen.push(drawnFish(look, now)[0].yaw);
  }
  assert.ok(Math.max(...seen) > 0.6 && Math.max(...seen) < 2.5, `${seen}`);
  assert.ok(seen.every((v, i) => i === 0 || Math.abs(v - seen[i - 1]) < 0.35));
  assert.ok(Math.abs(seen.at(-1)) < 0.15);
});

// The look with the species it builds noted, a list for each step.
async function openCounting(options = {}, canvasOptions = {}) {
  const { createFishMeshes } = await load();
  const built = [];
  const opened = await openLook({ ...options, meshesAt(detail) {
    const meshOf = createFishMeshes(detail);
    return (item) => {
      built.push([item, detail]);
      return meshOf(item);
    };
  } }, canvasOptions);
  return { ...opened, built };
}
const glassOf = (canvases) => canvases.all.filter((c) => c.contexts.webgl2)[1]; // the reef's surface comes first
const alive = (canvases, kind) => [...glassOf(canvases).contexts.webgl2.alive].filter((o) => o.kind === kind).length;

test('only the species in the tank are built, once and one a step, and the look is not ready before all of them are there', async () => {
  const { look, built } = await openCounting();
  const view = viewOf([6291, 6291, 6303, 13755, 6291, UNKNOWN]);
  let [before, steps] = [0, 0];
  do {
    assert.equal(look.ready(), false);
    look.step(view);
    assert.ok(built.length - before <= 1, 'one a step');
    before = built.length;
    assert.ok((steps += 1) < 200, 'they are never built');
  } while (built.length < 4);
  look.step(view);
  assert.ok(look.ready() && look.settled());
  assert.deepEqual(built.map(([item]) => item).toSorted(), [6291, 6303, 13755, null].toSorted());
  assert.equal(drawnFish(look, view).length, 6);
  for (let i = 0; i < 9; i++) look.step(view);
  assert.equal(built.length, 4);
});

test('a fish that comes later appears a few frames late, while the others swim on', async () => {
  const { look, built } = await openCounting();
  finish(look, viewOf([6291, 6303]));
  const more = viewOf([6291, 6303, 13755, 6361]);
  const seen = [];
  for (let i = 0; i < 4; i++) {
    look.step(more);
    assert.ok(look.ready(), 'the tank does not go back to 2D for it');
    seen.push([drawnFish(look, more).length, look.settled()]);
  }
  assert.deepEqual(seen, [[3, false], [4, false], [4, true], [4, true]]);
  assert.equal(built.length, 4);
  // Also the very first fish, in a tank that was empty.
  const empty = await openCounting();
  finish(empty.look, viewOf([]));
  const first = viewOf([6291]);
  for (let i = 0; !empty.look.settled() || i === 0; i++) {
    empty.look.step(first);
    assert.ok(empty.look.ready() && drawnFish(empty.look, first).length <= 1);
    assert.ok(i < 9);
  }
  assert.equal(drawnFish(empty.look, first).length, 1);
});

test('a species that left the tank is released, and an empty tank holds no surface for fish', async () => {
  const { look, canvases, built } = await openCounting();
  finish(look, viewOf([]));
  assert.equal(glassOf(canvases), undefined, 'nothing is opened for an empty tank');
  const settleAt = (view) => settle(look, () => look.step(view));
  settleAt(viewOf([6291, 6303, 13755]));
  assert.equal(alive(canvases, 'VertexArray'), 3);
  settleAt(viewOf([6303]));
  assert.equal(alive(canvases, 'VertexArray'), 1);
  assert.equal(drawnFish(look, viewOf([6303])).length, 1);
  settleAt(viewOf([6291, 6303]));
  assert.equal(built.length, 4, 'the one that stayed is not built again');
  drawnFish(look, viewOf([6291, 6303]));
  settleAt(viewOf([]));
  const glass = glassOf(canvases);
  assert.deepEqual([glass.width, glass.contexts.webgl2.alive.size, glass.contexts.webgl2.isContextLost()], [0, 0, true]);
  assert.ok(look.ready());
  assert.deepEqual(drawnFish(look, viewOf([])), []);
  // While the page has not read the save yet it draws water only, whatever else it holds.
  settleAt(viewOf([6291], { waterOnly: true }));
  assert.equal(canvases.all.filter((c) => c.contexts.webgl2).length, 2, 'nothing new is opened');
  settleAt(viewOf([6303]));
  assert.equal(drawnFish(look, viewOf([6303])).length, 1, 'fish that come back to an empty tank');
});

test('0, 1, 4, 6, 12, 48 and 123 fish are all drawn, every fish of the catalogue and an unknown one among them, twins with one shape between them', async () => {
  const { SPECIES } = await load();
  const kinds = [...SPECIES.map(({ item }) => item), UNKNOWN];
  assert.equal(kinds.length, 42);
  for (const count of [0, 1, 4, 6, 12, 48, 123]) {
    const { look, built, canvases } = await openCounting();
    const view = viewOf(Array.from({ length: count }, (_, i) => kinds[i % kinds.length]));
    finish(look, view);
    const fish = bodies(drawnFish(look, view));
    assert.deepEqual([fish.length, fish.every(({ count: indices }) => indices > 3000)], [count, true]);
    assert.equal(built.length, Math.min(count, kinds.length));
    if (count) assert.equal(alive(canvases, 'VertexArray'), built.length);
  }
});

test('a Common or Poor fish has no rim; a better one has a thin one, in the colour the 2D tank paints that quality in', async () => {
  const { fishColors } = await load();
  for (const night of [false, true]) {
    for (const [width, height] of [[1340, 650], [2560, 1440]]) {
      const view = viewOf([0, 1, 2, 3, 4, 5].map((q) => fishOf(6643, { q })), { night, width, height });
      const { look } = await openLook();
      finish(look, view);
      const fish = drawnFish(look, view);
      assert.equal(bodies(fish).length, 6);
      const rims = fish.filter((one) => !bodies([one]).length);
      assert.deepEqual(rims.map(({ colour }) => `#${colour.map((v) => Math.round(v * 255).toString(16).padStart(2, '0')).join('').toUpperCase()}`),
        [2, 3, 4, 5].map((q) => fishColors(q, night).body));
      rims.forEach(({ outline, ...rim }, i) => {
        const { outline: _, ...own } = bodies(fish)[i + 2];
        assert.deepEqual({ ...rim, colour: null }, own, 'around the fish itself');
        const [across, down] = [outline[0] * width / 2, outline[1] * height / 2]; // pixels
        near(across, down, 1e-6);
        assert.ok(across >= 1.5 && across <= height * 0.004, `${across} pixels`);
      });
    }
  }
});

test('a rim never paints over its own fish, however far that comes towards the glass as it turns: each marks its pixels, and its rim keeps out of those', async () => {
  const residents = [[251524, 3], [6291, 1], [251524, 2], [6643, 5]].map(([item, q]) => fishOf(item, { q }));
  const view = viewOf(residents);
  const { look, canvases } = await openLook();
  finish(look, view);
  assert.equal(glassOf(canvases).contexts.webgl2.getContextAttributes().stencil, true);
  for (let i = 0; i < 2; i++) { // the second frame starts afresh
    drawnFish(look, view);
    const gl = glassOf(canvases).contexts.webgl2;
    assert.equal(gl.cleared(), gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT | gl.STENCIL_BUFFER_BIT);
    const { draws } = gl.shown();
    assert.deepEqual(draws.map(({ uniforms: { outline } }) => outline[0] > 0), [false, true, false, false, true, false, true]);
    const [first, firstRim, common, second, secondRim, third, thirdRim] = draws.map(({ stencil }) => stencil);
    assert.equal(common, null, 'one without a rim marks nothing');
    const marks = [first, second, third].map(({ mark }) => mark);
    assert.ok(new Set(marks).size === 3 && marks.every((mark) => mark > 0 && mark < 256), `${marks}`);
    for (const [body, rim] of [[first, firstRim], [second, secondRim], [third, thirdRim]]) {
      assert.deepEqual(body, { func: 'ALWAYS', mark: body.mark, op: ['KEEP', 'REPLACE', 'REPLACE'] }, 'also where another fish hides it');
      assert.deepEqual(rim, { func: 'NOTEQUAL', mark: body.mark, op: ['KEEP', 'KEEP', 'KEEP'] });
    }
  }
});

test('with more rims than a pixel has numbers for, the marks are wiped before one is used again', async () => {
  const view = viewOf(Array(256).fill(fishOf(6291, { q: 2 })));
  const { look, canvases } = await openLook();
  finish(look, view);
  for (let i = 0; i < 2; i++) {
    look.fish(createCanvases().create(1340, 650).getContext('2d'), view);
    const gl = glassOf(canvases).contexts.webgl2;
    const { draws } = gl.shown();
    const steps = draws.flatMap(({ cleared, uniforms, stencil }) => (cleared ? [cleared] : uniforms.outline[0] === 0 ? [stencil.mark] : []));
    assert.deepEqual(steps, [...Array.from({ length: 255 }, (_, k) => k + 1), gl.STENCIL_BUFFER_BIT, 1]);
  }
});

test('any quality and any swim style the save may hold are drawn', async () => {
  const odd = [fishOf(6291, { style: 'moonwalk' }), fishOf(6291, { style: undefined }), fishOf(6291, { q: undefined }), fishOf(6291, { q: 5, style: '' })];
  const { look } = await openLook();
  finish(look, viewOf(odd));
  const fish = drawnFish(look, viewOf(odd));
  assert.deepEqual([bodies(fish).length, fish.length], [4, 5]);
});

const triangles = (fish) => fish.reduce((sum, { count }) => sum + count / 3, 0);

test('the more fish, the less detail: a frame keeps to 800,000 triangles for as long as a coarser shape can do it', async () => {
  const mix = (count) => viewOf(Array.from({ length: count }, (_, i) => TWELVE[i % 12]));
  for (const [view, detail] of [[mix(1), 'full'], [mix(12), 'full'], [mix(24), 'middle'], [mix(48), 'low'], [mix(123), 'low'],
    [viewOf(Array(12).fill(8959)), 'full'], [viewOf(Array(13).fill(8959)), 'middle'], // the heaviest shape there is
    [viewOf(Array(12).fill(fishOf(6643, { q: 2 }))), 'middle']]) { // a rim is a second drawing of the fish
    const { look, built } = await openCounting();
    finish(look, view);
    const { length } = view.residents;
    assert.deepEqual(new Set(built.map(([, level]) => level)), new Set([detail]), `${length} fish`);
    const drawn = drawnFish(look, view);
    assert.equal(bodies(drawn).length, length);
    if (length < 123) assert.ok(triangles(drawn) <= 800000, `${length} fish: ${triangles(drawn)} triangles`);
    else assert.ok(triangles(drawn) < 1700000, `${triangles(drawn)} triangles`);
  }
});

test('when the number of fish changes the detail, each fish keeps its old shape until its new one is there', async () => {
  const { look, canvases, built } = await openCounting();
  finish(look, viewOf(Array(12).fill(8959)));
  built.length = 0;
  const more = viewOf([...Array(12).fill(8959), 13890]);
  const seen = [];
  settle(look, () => {
    look.step(more);
    seen.push(drawnFish(look, more).length);
    assert.ok(alive(canvases, 'VertexArray') <= 3);
  });
  assert.deepEqual(built.toSorted(), [[13890, 'middle'], [8959, 'middle']]);
  assert.ok(seen.every((count) => count >= 12), `${seen}`);
  assert.equal(alive(canvases, 'VertexArray'), 2, 'the old shape is released');
  finish(look, viewOf([8959]));
  look.step(viewOf([8959]));
  assert.deepEqual(built.at(-1), [8959, 'full'], 'and back');
});

test('while a new list of fish changes the detail, no frame has more triangles than the limit, and no fish goes missing', async () => {
  const uncommon = (item) => fishOf(item, { q: 2 });
  const lists = [
    // A species gets twins, and new ones come with them. The twins need no new species, so their coarser shape comes first.
    [[uncommon(6647)], [...Array(9).fill(uncommon(6647)), 6643, 6645, 8366]],
    // Two species with many twins, and one of them gets more; then a rim for each of them, which is a second drawing.
    [[...Array(10).fill(13888), ...Array(5).fill(6308)], [...Array(10).fill(13888), ...Array(40).fill(6308)]],
    [Array(12).fill(8959), Array(12).fill(uncommon(8959))],
    // The newcomers come first in the list, and first to their coarser shape. Those that were there still go before them.
    [[6303, ...Array(20).fill(6291)], [...Array(40).fill(6303), ...Array(20).fill(6291)]],
    // Of one species some have a rim, and one more with a rim comes first in the list.
    [[6291, ...Array(5).fill(uncommon(6647)), ...Array(3).fill(6647)], [6291, ...Array(6).fill(uncommon(6647)), ...Array(3).fill(6647)]],
    [[6291, 6303, ...Array(5).fill(uncommon(8959))], [6291, 6303, fishOf(8959, { q: 3 }), ...Array(5).fill(uncommon(8959))]],
    [TWELVE, [...TWELVE, ...TWELVE, ...TWELVE]],
    [TWELVE, Array.from({ length: 123 }, (_, i) => TWELVE[i % 12])], // more than the limit in the end, but not before
    [Array(48).fill(6291), [6291, 6303]], // and back to finer shapes
  ];
  for (const [before, after] of lists) {
    const { look, built } = await openCounting();
    finish(look, viewOf(before));
    // How many of each kind: a fish is known by how far away it is, since no two of a list are equally far.
    const kindOf = ({ item, q }) => `${item} of quality ${q}`;
    const kindsOf = (fish, { residents, positions }) => Map.groupBy(bodies(fish),
      ({ z }) => kindOf(residents.find((_, i) => Math.abs(positions[4 * i + 2] - z) < 1e-6)));
    const had = kindsOf(drawnFish(look, viewOf(before)), viewOf(before));
    const more = viewOf(after);
    const wanted = Map.groupBy(more.residents, kindOf);
    built.length = 0;
    const seen = [];
    settle(look, () => {
      look.step(more);
      const fish = drawnFish(look, more);
      seen.push(bodies(fish).length);
      const now = kindsOf(fish, more);
      for (const [kind, { length }] of had) {
        const least = Math.min(length, wanted.get(kind)?.length ?? 0);
        assert.ok((now.get(kind)?.length ?? 0) >= least, `${before.length} and then ${after.length} fish, frame ${seen.length}: ${now.get(kind)?.length} of ${kind}, not ${least}`);
      }
      if (seen.at(-1) < 123) assert.ok(triangles(fish) <= 800000, `${before.length} and then ${after.length} fish, frame ${seen.length}: ${triangles(fish)} triangles`);
    });
    assert.equal(seen.at(-1), after.length);
    if (before.length === 1) assert.deepEqual(seen, [9, 10, 11, 12, 12]);
    if (before.length === 48) assert.equal(seen[0], 2, 'a new fish comes before a finer shape for one that is there');
    assert.ok(built.length <= new Set(after.map((fish) => fish.item ?? fish)).size, 'each species is built once');
  }
});

// Steps of a tank whose frames each took so long, until the look gives up, the detail changes or the seconds are over.
const DUE = 1 / 30;
function drawFor(look, built, view, passed, seconds) {
  const { length } = built;
  for (let time = 0; time < seconds; time += passed) {
    try {
      look.step({ ...view, passed, due: DUE });
    } catch (error) {
      return error;
    }
    if (built.length > length) return built.at(-1)[1];
  }
  return null;
}

test('when frames stay late the detail goes down step by step, and then the look gives up, saying that it is too slow', async () => {
  const { look, built, canvases } = await openCounting();
  const view = viewOf(TWELVE);
  finish(look, view);
  assert.equal(drawFor(look, built, view, DUE, 600), null);
  for (const level of ['middle', 'low']) {
    assert.equal(drawFor(look, built, view, 0.12, 60), level);
    settle(look, () => {
      look.step({ ...view, passed: 0.12, due: DUE });
      assert.equal(bodies(drawnFish(look, view)).length, 12, 'every fish stays in the tank meanwhile');
    });
    assert.deepEqual(built.slice(-12).map(([, detail]) => detail), Array(12).fill(level));
    assert.equal(alive(canvases, 'VertexArray'), 12);
    assert.equal(drawFor(look, built, view, DUE, 600), null, 'on time again, it stays at that');
  }
  const error = drawFor(look, built, view, 0.12, 60);
  assert.ok(error.slow === true && !error.unsupported, error.stack);
  // New fish do not bring the detail back that this PC could not draw.
  const again = await openCounting();
  finish(again.look, view);
  drawFor(again.look, again.built, view, 0.12, 60);
  finish(again.look, viewOf([6291]));
  look.close();
  settle(again.look, () => again.look.step(viewOf([6291])));
  assert.deepEqual(again.built.at(-1), [6291, 'middle']);
});

test('where less detail cannot help, slow frames end the look at once: an empty tank, and one that is at low detail already', async () => {
  for (const view of [viewOf([]), viewOf(Array(48).fill(8959))]) {
    const { look, built } = await openCounting();
    finish(look, view);
    const { length } = built;
    assert.equal(drawFor(look, built, view, 0.12, 20).slow, true);
    assert.equal(built.length, length);
  }
});

test('frames are only counted while nothing is being built, and while the window keeps its size', async () => {
  const { look, built } = await openCounting();
  const view = viewOf(TWELVE);
  const slow = { passed: 0.3, due: DUE };
  let frames = 0;
  settle(look, () => {
    look.step({ ...view, ...slow });
    frames += 1;
  });
  assert.ok(frames * slow.passed > 11, `${frames} frames`);
  for (let i = 0; i < 30; i++) look.step({ ...view, ...slow }); // nine seconds
  assert.ok(built.every(([, detail]) => detail === 'full'), 'the time it took to load did not count');
  // Being resized for half a minute: the reef is not drawn again before the size holds still.
  for (let i = 0; i < 100; i++) look.step({ ...view, ...slow, width: 1000 + i });
  assert.ok(look.ready());
  assert.equal(built.length, 12);
});

test('a hidden window, a stopped loop and a sleeping PC never make the look step down', async () => {
  const { createLoop } = await import(path.resolve(MOONBELL, '../../loop.js'));
  const { look, built } = await openCounting();
  const view = viewOf([6291]);
  finish(look, view);
  let hidden = false;
  let pending = null;
  let now = 0;
  const loop = createLoop({ fps: 30, requestFrame: (cb) => { pending = cb; return 1; }, cancelFrame() { pending = null; }, isHidden: () => hidden,
    frame: (dt, passed, due) => look.step({ ...view, passed, due }) });
  const run = (seconds, ms = 1000 / 60) => { // the display's frames, each so many milliseconds after the last
    for (let time = 0; time < seconds * 1000; time += ms) {
      now += ms;
      const cb = pending;
      pending = null;
      cb?.(now);
    }
  };
  const hide = (on) => { hidden = on; loop.visibilityChanged(); };
  loop.start();
  for (let i = 0; i < 40; i++) {
    run(2);
    hide(true);
    run(5);
    hide(false);
    run(6, 100); // busy for a moment, now that it is back
    loop.stop();
    run(5);
    loop.start();
    run(6, 100);
    run(70, 1000 / 30);
    now += 8 * 3600 * 1000; // no frame at all, and nobody said anything
    run(6, 100);
  }
  assert.deepEqual(built, [[6291, 'full']]);
  run(12, 100);
  assert.equal(built.at(-1)[1], 'middle', 'the same loop does notice slow drawing');
});

const nothingLeft = (canvases) => [canvases.pixels(), canvases.all.every(({ contexts: { webgl2: gl } }) => !gl || (gl.alive.size === 0 && gl.isContextLost()))];

test('whatever goes wrong with the fish\'s own surface throws, as for the reef, and closing leaves nothing open', async () => {
  const fails = (what) => (gl) => { gl.options.fails = what; };
  // steps: how many the fish had before it goes wrong. 1 opens the surface, 2 compiles, then come the shapes.
  const cases = [
    ['a shader that does not compile', fails('compile'), 1], ['a program that does not link', fails('link'), 1],
    ['no room for a shape', fails('Buffer'), 2], ['too little memory', fails('memory'), 2],
    ['a lost card before the shader', (gl) => gl.lose(), 1], ['a lost card between two shapes', (gl) => gl.lose(), 3],
    ['a lost card when all were there', (gl) => gl.lose(), 20],
  ];
  for (const [what, breakIt, steps] of cases) {
    const { look, canvases } = await openLook();
    const view = viewOf([6291, 6303, 13755]);
    for (let i = 0; !glassOf(canvases); i++) {
      assert.ok(i < 200, 'no surface for the fish');
      look.step(view);
    }
    for (let i = 1; i < steps; i++) look.step(view);
    breakIt(glassOf(canvases).contexts.webgl2);
    assert.throws(() => look.step(view), (error) => !error.unsupported && !error.slow, what);
    look.close();
    look.close();
    assert.deepEqual(nothingLeft(canvases), [0, true], what);
  }
});

test('a card that is lost, or runs into an error, while the fish are drawn is noticed in the same frame', async () => {
  for (const [breakIt, message] of [[(gl) => gl.lose(), /dropped/], [(gl) => { gl.options.fails = 'memory'; }, /error 1285/]]) {
    const { look, canvases } = await openLook();
    const view = viewOf([6291]);
    finish(look, view);
    breakIt(glassOf(canvases).contexts.webgl2);
    assert.throws(() => drawnFish(look, view), message);
  }
});

test('a tank larger than the graphics card can draw throws', async () => {
  const { look, canvases } = await openLook();
  const view = viewOf([6291]);
  finish(look, view);
  Object.defineProperty(glassOf(canvases).contexts.webgl2, 'drawingBufferHeight', { value: 100 });
  assert.throws(() => drawnFish(look, { ...view, height: 9000 }), /no room/);
});

test('closing releases the fish at any time', async () => {
  for (const steps of [0, 1, 2, 3, 20]) {
    const { look, canvases } = await openLook();
    const view = viewOf([6291, 6303]);
    finish(look, viewOf([]));
    for (let i = 0; i < steps; i++) look.step(view);
    if (steps === 20) drawnFish(look, view);
    look.close();
    assert.deepEqual(nothingLeft(canvases), [0, true], `after ${steps} steps`);
  }
});

test('when one of the two surfaces cannot be closed, the other one still is, and no canvas keeps its memory', async () => {
  for (const broken of [0, 1]) { // the reef's, the fish's
    const { look, canvases } = await openLook();
    const view = viewOf([6291, 6303]);
    finish(look, view);
    drawnFish(look, view);
    const surfaces = canvases.all.map(({ contexts }) => contexts.webgl2).filter(Boolean);
    assert.equal(surfaces.length, 2);
    surfaces[broken].getExtension = () => { throw new Error('the card does not answer'); };
    assert.throws(() => look.close(), /does not answer/); // which painter.js expects
    const other = surfaces[1 - broken];
    assert.deepEqual([canvases.pixels(), other.alive.size, other.isContextLost()], [0, 0, true], `surface ${broken}`);
  }
});

test('the surface follows the size of the tank, and the fish with it', async () => {
  const { look, canvases } = await openLook();
  const view = viewOf([6291]);
  finish(look, view);
  for (const more of [{}, { width: 900, height: 500 }, { width: 901, height: 501, ratio: 1.25 }, { width: 1, height: 1 }]) {
    look.step({ ...view, ...more });
    assert.equal(drawnFish(look, { ...view, ...more }).length, 1);
    const { width, height, ratio } = { ...view, ...more };
    assert.deepEqual([glassOf(canvases).width, glassOf(canvases).height], [Math.round(width * ratio), Math.round(height * ratio)]);
  }
});

test('a place that is no place is left out, as in 2D, and the other fish swim on', async () => {
  const view = viewOf([6291, 6291, 6303, 6303, 6361]);
  view.positions.set([NaN, 0.5, 0.5, 1], 0);
  view.positions.set([0.5, 0.5, Infinity, 1], 4);
  view.positions.set([0.5, 0.5, 0.5, NaN], 8);
  view.positions = view.positions.subarray(0, 19); // and one that is cut off
  const { look } = await openLook();
  finish(look, view);
  assert.equal(drawnFish(look, view).length, 1);
});

// Sim/Motion.lua's swim styles, and between which heights each keeps a fish. To the sides a fish drifts past its goal when frames
// come late, but never past these two places, and it swims between these two depths.
const STYLES = [...fs.readFileSync(path.resolve(__dirname, '../../../AzerothAquarium/Sim/Motion.lua'), 'utf8')
  .matchAll(/^  (\w+) += \{ yMin = ([\d.]+), yMax = ([\d.]+),/gm)].map(([, name, low, high]) => ({ name, low: Number(low), high: Number(high) }));
const SIDES = [0.03, 0.97];
const DEPTHS = [0.05, 0.95];

test('at every end of the simulated water the whole fish stays behind the glass, through its beat and its turn; only one that swims at the surface may break it', async () => {
  const { SPECIES, speciesOf, createFishMeshes } = await load();
  const surface = STYLES.find(({ name }) => name === 'surface');
  const under = STYLES.filter((style) => style !== surface);
  assert.equal(under.length, 5);
  const heights = [Math.min(...under.map(({ low }) => low)), Math.max(...under.map(({ high }) => high)), surface.high];
  const items = [...SPECIES.filter(({ borrowed }) => !borrowed).map(({ item }) => item), UNKNOWN]; // the others have the same shapes
  const all = items.flatMap((item) => heights.flatMap((y) => SIDES.flatMap((x) => DEPTHS.map((z) => ({ item, x, y, z })))));
  const residents = all.map(({ item }) => fishOf(item, { q: 2 })); // with a rim around it
  const beats = new Map(items.map((item) => [item, studyBeat(speciesOf(item).model, createFishMeshes('low')(item))])); // so many fish are at low detail

  // How far a fish of size 1 reaches from its middle, to the left, the right, up and down, as the shader poses and turns it.
  const seen = new Map();
  function reachOf(item, { phase, yaw, tilt }) {
    const key = [item, phase, yaw].join('/');
    if (seen.has(key)) return seen.get(key);
    const points = beats.get(item)(phase);
    const [c, s, u, v] = [Math.cos(yaw), Math.sin(yaw), Math.cos(tilt), Math.sin(tilt)];
    const reach = { left: 0, right: 0, top: 0, bottom: 0 };
    for (let k = 0; k < points.length; k += 3) {
      const away = s * points[k] - c * points[k + 1];
      const nearer = 1 + 0.09 * (v * points[k + 2] + u * away);
      const across = nearer * (c * points[k] + s * points[k + 1]);
      const up = nearer * (u * points[k + 2] - v * away);
      reach.left = Math.max(reach.left, -across);
      reach.right = Math.max(reach.right, across);
      reach.top = Math.max(reach.top, up);
      reach.bottom = Math.max(reach.bottom, -up);
    }
    seen.set(key, reach);
    return reach;
  }

  // The last one is a small window on a scaled display, whose canvas has 194 pixels for 194.4.
  for (const [width, height, ratio = 1] of [[960, 600], [1340, 650], [2560, 1440], [3840, 1080], [600, 900], [300, 162, 1.2]]) {
    const { look } = await openLook();
    const view = viewOf(residents, { width, height, ratio, positions: Float64Array.from(all.flatMap(({ x, y, z }) => [x, y, z, 1])) });
    settle(look, () => look.step(view));
    let [least, crest] = [{ room: Infinity }, Infinity]; // pixels between a fish and the edge of the glass
    for (let i = 1; i <= 24; i++) { // a turn and a whole beat to the left, and then to the right
      for (let k = 3; k < view.positions.length; k += 4) view.positions[k] = i <= 12 ? -1 : 1;
      const now = { ...view, time: view.time + 0.15 * i };
      look.step(now);
      const fish = drawnFish(look, now).filter(({ colour }) => colour); // the rims, which are the outermost
      assert.equal(fish.length, all.length);
      fish.forEach((one, n) => {
        const { item, y } = all[n];
        const reach = reachOf(item, one);
        // Sideways and up and down, each by what the shader is told for it.
        const [[across, up], [beside, over]] = [one.size, [one.outline[0] * width / 2, one.outline[1] * height / 2]];
        const room = { left: one.x - reach.left * across - beside, right: width - one.x - reach.right * across - beside,
          top: one.y - reach.top * up - over, bottom: height - one.y - reach.bottom * up - over };
        for (const [edge, pixels] of Object.entries(room)) {
          if (edge === 'top' && y === surface.high) crest = Math.min(crest, pixels);
          else if (pixels < least.room) least = { room: pixels, edge, ...all[n] };
        }
      });
    }
    assert.ok(least.room >= 0, `${width}x${height}: ${JSON.stringify(least)}`);
    // At the surface the Nightfin's crest comes out of the water, unless the window is upright, and never much more than that.
    assert.ok(crest > -0.02 * Math.min(width, height) && crest < 0 === width > height, `${width}x${height}: ${-crest} pixels above the water`);
  }
});
