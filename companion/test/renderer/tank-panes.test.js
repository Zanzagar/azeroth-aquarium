'use strict';
// One tank across several displays (docs/design/owner-forks.md, "One tank across both monitors, as an option"), by the pages as
// they are built (src/renderer/tank.js): the one that runs the tank and says in every frame how it is, and the others, which
// only draw. One page can run at a time here, so the first is run to its end, and what it said is then given to the other,
// frame by frame, as main passes it on (test/main/screensaver.test.js). Evidence: WSL-verified logic.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { buildTankPage, openTankPage } = require('../helpers/tank-page.js');
const { G1, G2 } = require('../helpers/golden.js');
const { near } = require('../helpers/look-near.js');

process.env.TZ = 'UTC';
const LOADING = { state: 'ok', battery: false, look: 'moonbell' }; // what all pages hear at first
const REEF = { ...LOADING, allReady: true }; // and the page that runs the tank once the others can draw the reef too
const FLAT = { state: 'ok', battery: false };
const other = ({ allReady: _, ...status }) => ({ ...status, state: null }); // what the other pages hear: nothing of the save
const [WIDTH, HEIGHT] = [640, 360];
const SIZE = { width: WIDTH, height: HEIGHT };
const PANES = '?night=1&panes=1920x1080,1920x1080';
const TITLE = 'No fish in your tank yet';
const saveOf = (count) => ({ ...G2.payload, residents: Array.from({ length: count }, (_, i) => ({ item: [6291, 8959, 13757, 6361][i % 4], q: 1 + i % 2, style: ['midwater', 'darter'][i % 2] })) });

// Chance is the same in every run: where the simulation's fish begin, and where in the wide tank each is and goes on.
const settled = new WeakSet();
function settleChance(t) {
  if (settled.has(t)) return;
  settled.add(t);
  let seed = 7;
  t.mock.method(Date, 'now', () => 1795000000000);
  t.mock.method(Math, 'random', () => ((seed = seed * 16807 % 2147483647) - 1) / 2147483646);
}
// The page that runs the tank, on the display to the right, with its save read.
async function openFirst(t, payload = saveOf(8), told = REEF, options = {}) {
  settleChance(t);
  const page = await openTankPage(t, options.out ?? await buildTankPage(t), { ...SIZE, search: `${PANES}&pane=1`, ...options });
  page.snapshot(payload);
  page.status(told);
  await page.ready();
  return page;
}
// Its next frame, with what it said in it. Electron copies that on its way.
function step(page, fps) {
  const [scenes, words] = [page.scenes.length, page.said.length];
  const shown = page.frame(fps);
  return { shown, scenes: page.scenes.length - scenes, scene: structuredClone(page.scenes.at(-1)), words: page.said.slice(words) };
}
const openSecond = (t, out, told = REEF, options = {}) => openTankPage(t, out, { ...SIZE, search: `${PANES}&pane=0&follow=1`, ...options })
  .then((page) => {
    page.status(other(told));
    return page;
  });
const [POSED, CLOCK, FIRST_FISH, PER_FISH, X] = [2, 3, 5, 9, 3]; // where these are in a scene (look/scene.js)

// The fish that a page shows, in pixels of the whole tank, 1280 wide. left is where the page begins in it.
function fishOn(shown, left) {
  const layer = shown.marks.findLast(({ shown: gl }) => gl?.draws[0]?.uniforms.spine);
  if (!layer) return [];
  return layer.shown.draws.filter(({ uniforms: { outline } }) => outline[0] === 0).map(({ uniforms: u }) => ({ x: left + (u.lens[2] + 1) / 2 * WIDTH, y: (1 - u.lens[3]) / 2 * HEIGHT,
    size: u.lens[0] * WIDTH / 2, z: u.depth[0], yaw: u.view[0], phase: u.phase[0] }));
}
const jellies = ({ marks }) => marks.filter(({ shown }) => shown && !shown.draws[0]?.uniforms.spine).length;
const isSame = (a, b) => Math.abs(a.x - b.x) < 1e-6 && Math.abs(a.y - b.y) < 1e-6 && a.z === b.z;
const READY = ['loading', 'moonbell']; // what the other page says of the reef until it could draw it with all of the fish
const isStill = (shown) => shown === null; // nothing was drawn, so the last picture stays. Asserted by this alone: a frame takes minutes to print
const textsOf = ({ texts }) => texts.map(([text]) => text);
// The other page draws a scene a hundred times. After that it has the reef.
function untilReef(page, scene) {
  let shown;
  for (let i = 0; i < 100; i++) {
    page.scene(scene);
    shown = page.frame();
  }
  if (!shown.reef) throw new Error('no reef');
}

test('two pages show one tank: every fish on each display that any of it is on, in the same place and pose, while it crosses from one to the other', async (t) => {
  const first = await openFirst(t);
  const run = [];
  for (let reef = false; !reef;) {
    const { shown, scene } = step(first);
    ({ reef } = shown);
    assert.equal(scene[POSED], Number(reef), 'how the fish are posed is told once a look has drawn them');
    assert.ok(first.scenes.length < 200);
  }
  first.run(3);
  for (let i = 0; i < 30 * 40; i++) {
    const { shown, ...said } = step(first);
    run.push({ ...said, right: fishOn(shown, WIDTH) }); // no more, for a frame's marks take a megabyte
  }
  assert.ok(run.every(({ scenes, words }) => scenes === 1 && words.length === 0), 'one scene in every frame, and no word');
  assert.deepEqual(first.errors, []);
  // At their own pace: the fastest, a darter in a dash, crosses 0.41 of a display in a second.
  const steps = run.slice(1).flatMap(({ scene }, i) => Array.from({ length: 8 }, (_, k) => Math.abs(scene[FIRST_FISH + PER_FISH * k + X] - run[i].scene[FIRST_FISH + PER_FISH * k + X])));
  assert.ok(Math.max(...steps) <= 0.41 / 2 / 30 && Math.max(...steps) > 0.1 / 2 / 30, `${Math.max(...steps)} of the tank in one frame`);

  const second = await openSecond(t, await buildTankPage(t));
  untilReef(second, run[0].scene);
  let crossings = 0;
  const sides = new Map();
  for (const [i, { right, scene }] of run.entries()) {
    second.scene(scene);
    const left = fishOn(second.frame(), 0);
    // All fish of the scene: which are where, by the page's own numbers.
    const all = [...right, ...left.filter((fish) => !right.some((one) => isSame(one, fish)))];
    assert.equal(all.length, 8, `frame ${i}: none is missing, and none is in two places`);
    for (const fish of all) {
      const reach = 1.23 * fish.size;
      const [onRight, onLeft] = [fish.x + reach > WIDTH, fish.x - reach < WIDTH];
      if (onRight) assert.equal(right.filter((one) => isSame(one, fish)).length, 1, `frame ${i}: ${JSON.stringify(fish)} on the right`);
      if (onLeft) assert.equal(left.filter((one) => isSame(one, fish)).length, 1, `frame ${i}: ${JSON.stringify(fish)} on the left`);
      const [a, b] = [right, left].map((list) => list.find((one) => isSame(one, fish)));
      if (a && b) near(b, a, 1e-6, `frame ${i}`);
    }
    // By their depth, which changes little from one frame to the next, a fish is known again.
    for (const fish of all) {
      const key = [...sides.keys()].find((one) => Math.abs(one.z - fish.z) < 0.01 && Math.abs(one.x - fish.x) < 12);
      if (key && sides.get(key) !== fish.x < WIDTH) crossings += 1;
      if (key) sides.delete(key);
      sides.set(fish, fish.x < WIDTH);
    }
  }
  assert.ok(crossings >= 3, `${crossings} fish went from one display to the other in 40 seconds`);
  await new Promise((resolve) => { setTimeout(resolve, 500); }); // the Lua would take a moment to start
  assert.deepEqual([second.errors, second.said, second.scenes, second.tank.dataset.residents], [[], READY, [], undefined], 'the other page runs no simulation, and says only whether it could draw the reef');
});

// The moving light on the left page at a moment, as moonbell/light.js draws it.
async function lightAt(time) {
  const { drawLight } = await import('../../src/renderer/look/moonbell/light.js');
  const { spanOf, partFrom } = await import('../../src/renderer/look/panes.js');
  const { createCanvases } = require('../helpers/look-canvas.js');
  const span = spanOf(partFrom(new URLSearchParams(`${PANES}&pane=0`)), SIZE);
  const canvas = createCanvases().create(WIDTH, HEIGHT);
  const ctx = canvas.getContext('2d');
  ctx.translate(-span.left, 0);
  drawLight(ctx, { width: span.width, height: HEIGHT, span, night: true, time });
  assert.ok(canvas.marks.length > 100);
  return canvas.marks;
}
// The marks of a frame that stand for it: from the first shaft on.
const lightOf = ({ marks }, light) => { const from = marks.findIndex(({ op }) => op === 'fill'); return marks.slice(from, from + light.length); };

// What moves in the reef of an empty tank but the light: the jellyfish, as they are drawn and where, and the bubbles above the
// ornaments, which are the only lines in it.
const movingIn = (marks) => marks.filter(({ op, shown }) => op === 'stroke' || (shown && !shown.draws[0]?.uniforms.spine))
  .map(({ op, alpha, path: line, lineWidth, corner, right, down, shown }) => ({ op, alpha, line, lineWidth, corner, right, down, jelly: shown?.draws.map(({ uniforms }) => uniforms) }));
// The same as the look itself draws them on the display own at a moment.
async function movingAt(own, time) {
  const { openMoonbell } = await import('../../src/renderer/look/moonbell/index.js');
  const { createPainter } = await import('../../src/renderer/look/painter.js');
  const { drawTank } = await import('../../src/renderer/draw.js');
  const { spanOf, partFrom } = await import('../../src/renderer/look/panes.js');
  const { createCanvases } = require('../helpers/look-canvas.js');
  const span = spanOf(partFrom(new URLSearchParams(`${PANES}&pane=${own}`)), SIZE);
  const canvases = createCanvases();
  const painter = createPainter({ openLook: () => openMoonbell({ createCanvas: canvases.create }), drawFrame: drawTank });
  const canvas = createCanvases().create(WIDTH, HEIGHT);
  const view = { width: span.width, height: HEIGHT, ratio: 1, span, night: true, time, residents: [], positions: new Float64Array(0), waterOnly: false, waiting: false,
    messageAlpha: 0, banner: null, passed: 1 / 30, due: 1 / 30 };
  for (let i = 0; i < 200; i++) {
    canvas.marks.length = 0;
    if (painter.paint(canvas.getContext('2d'), view) && painter.isReady()) return movingIn(canvas.marks);
  }
  throw new Error(`no reef: ${painter.fallback()}`);
}

test('both pages draw the light, the bubbles and the jellyfish by one clock, that of the page which runs the tank', async (t) => {
  const first = await openFirst(t, G1.payload);
  first.run(20);
  const last = step(first);
  const second = await openSecond(t, await buildTankPage(t));
  second.run(1); // by its own clock
  untilReef(second, last.scene);
  second.scene(last.scene);
  const shown = second.frame();
  const time = last.scene[CLOCK];
  assert.ok(time > 19);
  const light = await lightAt(time);
  near(lightOf(shown, light), light, 1e-6);
  for (const [own, { marks }] of [shown, last.shown].entries()) {
    const [moving, now] = [movingIn(marks), await movingAt(own, time)];
    assert.ok(now.filter(({ jelly }) => jelly).length >= 1 && now.filter(({ op }) => op === 'stroke').length >= 12, `display ${own} has both`);
    near(moving, now, 1e-6, `display ${own}`);
  }
});

test('only the page that runs the tank writes the words and the time, each whole on its display', async (t) => {
  const first = await openFirst(t, G1.payload);
  first.run(4);
  const { shown, scene } = step(first);
  assert.deepEqual(textsOf(shown), [TITLE, 'Catch fish in World of Warcraft: Forever, then /reload or log out.', 'As of 11:06']);
  for (const { place: [x], room } of shown.marks.filter(({ op }) => op === 'text').slice(0, 2)) assert.ok(x - room / 2 >= 0 && x + room / 2 <= WIDTH && room > 200, `${x}, ${room}`);
  for (const told of [REEF, FLAT]) {
    const second = await openSecond(t, await buildTankPage(t), told);
    if (told === REEF) untilReef(second, scene);
    second.scene(scene);
    assert.deepEqual(textsOf(second.frame()), [], told.look);
  }
});

test('in 2D the two pages show one tank as well', async (t) => {
  const first = await openFirst(t, saveOf(6), FLAT);
  const run = Array.from({ length: 60 }, () => step(first));
  const second = await openSecond(t, await buildTankPage(t), FLAT);
  const { drawTank } = await import('../../src/renderer/draw.js');
  const { spanOf, partFrom } = await import('../../src/renderer/look/panes.js');
  const { readScene } = await import('../../src/renderer/look/scene.js');
  const { createCanvases } = require('../helpers/look-canvas.js');
  for (const { shown, scene } of run) {
    second.scene(scene);
    const { time, residents, positions } = readScene(scene, []);
    assert.equal(residents.length, 6);
    for (const [own, { marks }] of [second.frame(), shown].entries()) {
      const span = spanOf(partFrom(new URLSearchParams(`${PANES}&pane=${own}`)), SIZE);
      const canvas = createCanvases().create(WIDTH, HEIGHT);
      drawTank(canvas.getContext('2d'), { width: span.width, height: HEIGHT, span, night: true, time, residents, positions, banner: own === 1 ? { text: 'As of 11:08', tone: 'info' } : null });
      assert.deepEqual(marks, canvas.marks, `page ${own}`);
    }
  }
});

test('while it is not known which fish there are, the other page waits with the first; then both get the reef with all of them', async (t) => {
  const first = await openFirst(t, null, { ...REEF, state: null });
  const early = Array.from({ length: 60 }, () => step(first)).map(({ shown, scene }) => ({ reef: shown.reef, scene })); // the reef is long there
  assert.ok(early.every(({ reef }) => !reef));
  first.snapshot(saveOf(3));
  first.status(REEF);
  const late = Array.from({ length: 30 }, () => step(first));
  assert.equal(late.at(-1).shown.reef, true);
  const second = await openSecond(t, await buildTankPage(t));
  for (const { scene } of early) {
    second.scene(scene);
    const { reef, water, marks } = second.frame();
    assert.deepEqual([reef, water, marks.some(({ op }) => op === 'text')], [false, true, false], 'the night water');
  }
  assert.deepEqual(second.said, ['loading'], 'nor is it ready yet, for nobody knows its fish');
  const reefs = late.map(({ scene }) => {
    second.scene(scene);
    return second.frame();
  }).filter(({ reef }) => reef);
  assert.ok(reefs.length > 15);
  assert.deepEqual(second.said, READY);
});

test('all pages go from 2D to the reef in one and the same scene, however long each takes to get it ready', async (t) => {
  const first = await openFirst(t, saveOf(3), LOADING);
  const early = Array.from({ length: 150 }, () => step(first)).map(({ shown, scene, words }) => ({ reef: shown.reef, scene, words })); // its own reef is there after a second
  assert.ok(early.every(({ reef, scene, words }) => !reef && scene[POSED] === 0 && !words.includes('moonbell')), 'it waits for the others, in 2D');
  first.status(REEF);
  const { shown, scene } = step(first);
  assert.deepEqual([shown.reef, scene[POSED]], [true, 1]);

  const second = await openSecond(t, await buildTankPage(t));
  for (const [i, { scene: flat }] of early.entries()) {
    second.scene(flat);
    assert.equal(second.frame().reef, false, 'as the page that runs the tank');
    if (i === 10) assert.deepEqual(second.said, ['loading'], 'the reef takes longer than that');
  }
  assert.deepEqual(second.said, READY, 'once, as soon as it can draw it');
  second.scene(scene);
  const same = second.frame();
  assert.equal(same.reef, true, 'in the same scene');
  const all = [...fishOn(shown, WIDTH), ...fishOn(same, 0)].filter((fish, i, list) => list.findIndex((one) => isSame(one, fish)) === i);
  assert.equal(all.length, 3, 'with all the fish at once');
});

// A scene with three fish on the left display, or another.
const THREE = { waiting: false, waterOnly: false, residents: [6291, 8959, 13757].map((item) => ({ item, q: 1, archetype: 'smallfish' })),
  positions: Float64Array.of(0.1, 0.5, 0.5, 1, 0.2, 0.5, 0.6, 1, 0.3, 0.5, 0.7, 1), poses: new Float64Array(6) };
const sceneWith = async () => {
  const { writeScene } = await import('../../src/renderer/look/scene.js');
  let time = 30;
  return (more = {}) => structuredClone(writeScene({ ...THREE, time: time += 1 / 30, ...more }));
};

test('a page that hears of the tank late says that it is ready only with all of its fish, and draws them all in its first scene of the reef', async (t) => {
  const scene = await sceneWith();
  const second = await openSecond(t, await buildTankPage(t));
  assert.equal(second.run(4).reef, true, 'by itself, without fish');
  assert.deepEqual(second.said, ['loading'], 'which is not the tank');
  const show = (more) => {
    second.scene(scene(more));
    return second.frame();
  };
  const untilReady = (more) => {
    const { length } = second.said;
    for (let i = 0; second.said.length === length; i++) {
      assert.equal(show({ ...more, poses: null }).reef, false);
      assert.ok(i < 20, 'it never says so');
    }
  };
  untilReady();
  assert.equal(fishOn(show(), 0).length, 3, 'as the first page draws once it has heard that');
  // The page that runs the tank begins again: with a save that is not read yet, and in 2D.
  for (let i = 0; i < 5; i++) show({ waiting: true, waterOnly: true, residents: [], positions: new Float64Array(0), poses: null });
  assert.deepEqual(second.said, [...READY, 'loading'], 'it is not ready while its fish are not known');
  untilReady();
  assert.equal(fishOn(show(), 0).length, 3);
  // Then with other fish, all known at once.
  const others = { residents: [6303, 6308, 6361].map((item) => ({ item, q: 1, archetype: 'smallfish' })) };
  assert.equal(show({ ...others, poses: null }).reef, false);
  untilReady(others);
  assert.deepEqual([fishOn(show(others), 0).length, second.said], [3, [...READY, ...READY, ...READY]]);
});

test('while the save of an empty tank is not read yet no page is ready, also after the first page began again; and one that nobody can see says nothing', async (t) => {
  const scene = await sceneWith();
  const second = await openSecond(t, await buildTankPage(t));
  const show = (waiting) => {
    for (let i = 0; i < 100; i++) {
      second.scene(scene({ waiting, waterOnly: waiting, residents: [], positions: new Float64Array(0), poses: null }));
      second.frame();
    }
    return second.said;
  };
  assert.deepEqual([...show(true)], ['loading']);
  assert.deepEqual([...show(false)], READY);
  assert.deepEqual([...show(true)], [...READY, 'loading']);
  assert.deepEqual([...show(false)], [...READY, ...READY]);
  second.hide(true);
  second.hide(false);
  assert.deepEqual([...show(false)], [...READY, ...READY]);
});

test('a page that hears of the tank only when the first page draws the reef already stays in 2D until it has all of the fish', async (t) => {
  const scene = await sceneWith();
  const second = await openSecond(t, await buildTankPage(t));
  assert.equal(second.run(4).reef, true, 'by itself, without fish');
  const seen = [];
  for (let i = 0; i < 10; i++) {
    second.scene(scene());
    const shown = second.frame();
    if (shown) seen.push(shown.reef ? fishOn(shown, 0).length : '2D');
  }
  assert.ok(seen.includes('2D') && seen.at(-1) === 3 && seen.every((what) => what === '2D' || what === 3), `${seen}`);
});

// The fish that a page shows in 2D, by the colours of their bodies, which nothing else in it has.
async function spritesOn({ marks }) {
  const { fishColors } = await import('../../src/renderer/palette.js');
  const bodies = [0, 1, 2, 3, 4, 5].map((q) => fishColors(q, true).body);
  return marks.filter(({ style }) => bodies.includes(style)).length;
}

test('while the first page draws the reef, a page that cannot shows the water alone: in 2D its fish would be elsewhere, and one could be seen twice', async (t) => {
  const scene = await sceneWith();
  const flat = { ...THREE, poses: null };
  const second = await openSecond(t, await buildTankPage(t));
  const show = async (more) => {
    second.scene(scene(more));
    const shown = second.frame();
    return [shown.reef ? 'reef' : shown.water ? '2D' : 'nothing', shown.reef ? fishOn(shown, 0).length : await spritesOn(shown)];
  };
  assert.deepEqual(await show(flat), ['2D', 3], 'both in 2D, while all wait');
  const late = []; // the ten seconds of the first page are over
  while (late.at(-1)?.[0] !== 'reef') {
    late.push(await show());
    assert.ok(late.length < 100);
  }
  assert.ok(late.length > 10 && late.slice(0, -1).every(([shows, fish]) => shows === '2D' && fish === 0), `${late}`);
  assert.deepEqual(late.at(-1), ['reef', 3], 'then all of them at once, at their places');
  second.canvases.all[0].getContext('webgl2').lose();
  assert.deepEqual(await show(), ['2D', 0], 'nor when it lost the reef and the first page does not know it yet');
  assert.deepEqual(await show(flat), ['2D', 3], 'and with the first page in 2D again they are all there');
});

test('where another page has to get the reef ready again, all go back to 2D until it has, and the wait starts anew', async (t) => {
  const first = await openFirst(t, saveOf(2), REEF);
  assert.equal(first.run(20).reef, true);
  first.status(LOADING);
  assert.deepEqual([first.run(9).reef, first.run(3).reef], [false, true]);
  first.status(LOADING); // the same news again changes nothing
  assert.equal(first.run(1).reef, true);
});

test('a page that never gets ready does not keep the others in 2D for more than ten seconds', async (t) => {
  const first = await openFirst(t, saveOf(2), LOADING);
  assert.equal(first.run(10).reef, false);
  assert.equal(first.run(2).reef, true);
  // While it waits for the save itself, it does not wait for the others yet.
  const late = await openFirst(t, null, { ...LOADING, state: null });
  late.run(15);
  late.snapshot(saveOf(2));
  late.status(LOADING);
  assert.equal(late.run(9).reef, false);
  assert.equal(late.run(3).reef, true);
});

test('late frames while a page waits in 2D for the others say nothing of the reef: it still comes, on the page that runs the tank', async (t) => {
  const first = await openFirst(t, G1.payload, LOADING);
  for (let i = 0; i < 60; i++) first.frame(); // its reef is ready after a second
  assert.deepEqual([first.said.at(-1), first.scenes.length], ['loading', 60]);
  let held = 0;
  for (; first.frame(4).reef === false; held++) assert.ok(held < 40, `${first.said}`);
  assert.ok(held > 30, `${held} frames, until the wait is over`);
  assert.equal(first.run(2, 4).reef, true, 'and stays when some more are late');
  first.status(REEF);
  assert.deepEqual([first.run(8).reef, first.said], [true, ['loading', 'moonbell']]);
  first.run(30, 4);
  assert.deepEqual(first.said, ['loading', 'moonbell', 'slow'], 'once it is there it is judged as ever');
});

test('nor on a page that follows, however long all of them wait', async (t) => {
  const scene = await sceneWith();
  const second = await openSecond(t, await buildTankPage(t));
  const show = (fps, more) => {
    second.scene(scene(more));
    return second.frame(fps);
  };
  const flat = { ...THREE, poses: null };
  for (let i = 0; i < 90; i++) show(30, flat);
  for (let i = 0; i < 240; i++) assert.equal(show(4, flat).reef, false);
  assert.deepEqual(second.said, READY, 'after a minute');
  for (let i = 0; i < 8; i++) assert.equal(show(4).reef, true, 'and it stays when some more are late');
  for (let i = 0; i < 240; i++) show(4);
  assert.deepEqual(second.said, [...READY, 'slow'], 'once it is there it is judged as ever');
});

// The other page with the reef and three fish on it. next(more) gives it a later scene.
async function openShowing(t, { told = REEF, options } = {}) {
  const sceneAt = await sceneWith();
  const second = await openSecond(t, await buildTankPage(t), told, options);
  const next = (more) => {
    second.scene(sceneAt(more));
    return second.frame(60);
  };
  let shown;
  for (let i = 0; i < 100 && (told.look ? !shown?.reef : i < 2); i++) shown = next();
  return { second, next, sceneAt };
}

test('a page without news holds its picture, and after two seconds shows the reef without fish, jellyfish or a word, moving by its own clock; the fish come back with the news', async (t) => {
  const { second, next, sceneAt } = await openShowing(t);
  const last = sceneAt();
  second.scene(last);
  const before = second.frame(60);
  assert.deepEqual([fishOn(before, 0).length, jellies(before)], [3, 1]);
  for (let i = 0; i < 119; i++) assert.ok(isStill(second.frame(60)), `frame ${i}`);
  const alone = [];
  for (let i = 0; i < 120; i++) alone.push(second.frame(60));
  const drawn = alone.filter(Boolean);
  assert.ok(drawn.length >= 55 && drawn.length <= 62, `${drawn.length} frames in two seconds, no more than any page draws`);
  for (const frame of drawn) assert.deepEqual([frame.reef, fishOn(frame, 0).length, jellies(frame), textsOf(frame)], [true, 0, 0, []]);
  // Its light goes on from the picture that it held, without a jump.
  for (const [i, seconds] of [[0, 1 / 60], [25, 1 / 60 + 25 / 30]]) {
    const light = await lightAt(last[CLOCK] + seconds);
    near(lightOf(drawn[i], light), light, 0.2, `${seconds} s after the last scene, by its own clock`);
  }
  const back = next() ?? second.frame(60); // its display may not be due for a frame just then
  assert.deepEqual([fishOn(back, 0).length, jellies(back), back.reef], [3, 1, true], 'all of them in the first scene');
  assert.deepEqual(second.said, READY);
});

test('two seconds without news are two seconds on a display that draws only two frames in each, too', async (t) => {
  const { second, next } = await openShowing(t);
  assert.equal(fishOn(next(), 0).length, 3);
  const frames = Array.from({ length: 4 }, () => second.frame(2));
  assert.deepEqual(frames.slice(0, 3).map(isStill), [true, true, true]);
  assert.ok(!isStill(frames[3]), 'after two seconds');
  assert.deepEqual([frames[3].reef, fishOn(frames[3], 0).length], [true, 0]);
});

test('a page draws the last scene that it got, however many came since its last frame', async (t) => {
  const { second, next, sceneAt } = await openShowing(t);
  const at = (x) => sceneAt({ positions: Float64Array.of(x, 0.5, 0.5, 1, x, 0.5, 0.6, 1, x, 0.5, 0.7, 1) });
  const [before] = fishOn(next(), 0);
  for (const x of [0.2, 0.25, 0.4]) second.scene(at(x));
  const xs = fishOn(second.frame(60), 0).map(({ x }) => x);
  second.scene(at(0.4));
  assert.deepEqual([xs.length, fishOn(second.frame(60), 0).map(({ x }) => x)], [3, xs]);
  assert.ok(xs.every((x) => x > before.x + 200));
  assert.ok(isStill(second.frame(60)), 'and that one once');
  assert.deepEqual(second.errors, []);
});

test('one long frame is no silence: after a sleep the fish are where they were until the news comes', async (t) => {
  const { second, next } = await openShowing(t);
  for (let i = 0; i < 3; i++) {
    assert.ok(isStill(second.frame(1 / 3600)), 'an hour in one frame');
    second.frame(60);
    assert.equal(fishOn(next(), 0).length, 3, 'and all fish are in the next one');
  }
});

test('a page that never hears of a tank shows the night water at first, and after two seconds the reef without fish', async (t) => {
  for (const told of [REEF, FLAT]) {
    const second = await openSecond(t, await buildTankPage(t), told);
    const early = second.run(1.9);
    assert.deepEqual([early.reef, early.water, textsOf(early)], [false, true, []]);
    const late = second.run(2);
    assert.deepEqual([late.reef, late.water, textsOf(late), jellies(late)], [told === REEF, told === FLAT, [], 0]);
    assert.deepEqual(second.said, told === REEF ? ['loading'] : [], 'it is not ready');
  }
});

test('whatever a page gives up the look for, it says so once, and draws in 2D at once', async (t) => {
  const { second, next } = await openShowing(t);
  second.canvases.all[0].getContext('webgl2').lose();
  const lost = next();
  assert.deepEqual([lost.reef, lost.water, second.said], [false, true, [...READY, 'failed']]);
  for (let i = 0; i < 5; i++) next();
  second.status(other({ ...REEF, flat: true })); // main's answer, for all pages
  assert.deepEqual([next().water, second.said], [true, [...READY, 'failed']]);

  const refused = await openSecond(t, await buildTankPage(t), REEF, { gl: { caveat: true } });
  refused.frame();
  assert.deepEqual(refused.said, ['unsupported']);

  const first = await openFirst(t, G1.payload, REEF, { gl: { caveat: true } });
  const { shown, scenes, words } = step(first);
  assert.deepEqual([shown.water, words, scenes], [true, ['unsupported'], 1], 'the page that runs the tank says it beside its scenes');
});

test('a page that is told to draw in 2D, for another lost the look, does so at once, lets go of its own, and says nothing', async (t) => {
  const { second, next } = await openShowing(t);
  second.status(other({ ...REEF, flat: true }));
  const flat = second.frame(30); // before any other scene
  assert.ok(isStill(second.frame(60)), 'and then holds that picture');
  assert.deepEqual([flat.reef, flat.water, second.canvases.pixels(), second.said], [false, true, 0, READY]);
  // The words of an empty tank that have faded stay away.
  const first = await openFirst(t, G1.payload);
  assert.deepEqual(textsOf(first.run(10)).slice(0, 1), [TITLE]);
  assert.deepEqual(textsOf(first.run(30)), ['As of 11:06']);
  first.status({ ...REEF, flat: true });
  const after = first.run(1);
  assert.deepEqual([after.reef, after.water, textsOf(after)], [false, true, ['As of 11:06']]);
});

test('the other page is not slow for the beat of its display or a silence, but it is when its own frames stay late', async (t) => {
  const { second, next, sceneAt } = await openShowing(t);
  second.frame(5); // one long frame is no more than that
  // 30 scenes a second on a display of 60 or 75, with the messages a little early or late.
  for (const fps of [60, 75]) {
    for (let i = 0, due = 0; i < 20 * fps; i++) {
      if (i / fps >= due + (i % 7) / 1000) {
        second.scene(sceneAt());
        due += 1 / 30;
      }
      second.frame(fps);
    }
  }
  // The page that runs the tank has a hard time, and only every sixth frame brings a scene. This one is as quick as ever.
  for (let i = 0; i < 60 * 40; i++) {
    if (i % 6 === 0) second.scene(sceneAt());
    second.frame(60);
  }
  for (let i = 0; i < 8; i++) {
    second.run(3, 60); // no news
    for (let k = 0; k < 60; k++) next();
  }
  assert.deepEqual(second.said, READY);
  for (let i = 0; i < 400 && second.said.length === 2; i++) {
    second.scene(sceneAt());
    second.frame(8);
  }
  assert.deepEqual(second.said, [...READY, 'slow'], 'and not that it is loading while the fish lose detail first');
});

test('a page that was hidden starts anew: what was late before that is forgotten, also when no scene had come for its last frame', async (t) => {
  const { second, next } = await openShowing(t);
  const empty = { residents: [], positions: new Float64Array(0), poses: new Float64Array(0) }; // no fish that could lose detail first
  const late = (count) => { for (let i = 0; i < count; i++) { next(empty); second.frame(5.5); } }; // each stays for a fifth of a second
  for (let i = 0; i < 600; i++) next(empty);
  late(25);
  second.hide(true);
  second.hide(false);
  second.frame(60);
  late(8);
  assert.deepEqual(second.said, READY);
  late(60);
  assert.deepEqual(second.said, [...READY, 'slow']);
});

test('on battery both draw ten frames a second', async (t) => {
  const first = await openFirst(t, saveOf(2), { ...REEF, battery: true });
  first.run(6);
  first.scenes.length = 0;
  first.run(10, 60);
  assert.ok(first.scenes.length >= 99 && first.scenes.length <= 101, `${first.scenes.length} scenes in ten seconds`);
  const { second, sceneAt } = await openShowing(t);
  second.status(other({ ...REEF, battery: true }));
  let drawn = 0;
  for (let i = 0; i < 600; i++) {
    if (i % 6 === 0) second.scene(sceneAt());
    drawn += second.frame(60) !== null;
  }
  assert.ok(drawn >= 97 && drawn <= 100, `${drawn} pictures in ten seconds`);
  second.run(3, 60); // no news
  const alone = Array.from({ length: 600 }, () => second.frame(60)).filter(Boolean).length;
  assert.ok(alone >= 97 && alone <= 101, `${alone} pictures in ten seconds of silence`);
  assert.deepEqual(second.said, READY);
});

test('a page of a whole tank says nothing of its scenes, in the screensaver or the viewer', async (t) => {
  const saver = await openTankPage(t, await buildTankPage(t), { search: '?night=1', answer() { throw new Error('asked in the screensaver'); } });
  saver.snapshot(G2.payload);
  saver.status(LOADING);
  await saver.ready();
  saver.run(3);
  saver.canvases.all[0].getContext('webgl2').lose();
  saver.run(1);
  const viewer = await openTankPage(t, await buildTankPage(t));
  viewer.snapshot(G2.payload);
  viewer.status(LOADING);
  await viewer.ready();
  viewer.run(3);
  assert.deepEqual([saver.said, viewer.said, saver.scenes, viewer.scenes], [[], ['loading', 'moonbell'], [], []]);
});
