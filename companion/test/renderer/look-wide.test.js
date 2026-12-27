'use strict';
// One tank across several displays, as the Moonbell look draws it (src/renderer/look/, src/renderer/draw.js): every page its own
// part, and together the one picture that a single page as wide as all of them would show. On stand-in canvases.
// Evidence: WSL-verified drawing commands. How the reef fills the width and the line between two displays are judged from
// the pictures of scripts/check-art.mjs.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { near } = require('../helpers/look-near.js');
const { placementOf } = require('../helpers/look-study.js');

const RENDERER = path.resolve(__dirname, '../../src/renderer');
const load = async () => Object.assign({}, ...await Promise.all(['draw.js', 'look/panes.js', 'look/painter.js', 'look/moonbell/index.js', 'look/moonbell/reef-mesh.js']
  .map((name) => import(path.join(RENDERER, name)))));

// The displays of one desk: their shapes from left to right, and each page's own size and scale.
const OWNER = { shapes: ['2560x1440', '2560x1440'], pages: [[2560, 1440, 1], [2560, 1440, 1]] };
const MIXED = { shapes: ['1080x1920', '3840x2160', '1920x1080'], pages: [[1080, 1920, 1], [1920, 1080, 2], [1536, 864, 1.25]] };
// Two displays of 16 to 10, one of them scaled to a page that is not quite. By its own pixels it would have one more plant than the other
// (moonbell/layout.js, garden), and all that is random after them in other places.
const TENTHS = { shapes: ['1920x1200', '1920x1200'], pages: [[1920, 1200, 1], [1463, 914, 1.3125]] };
// An ornament's place falls just on a line between two of these, or on a display that is too narrow for it. At 225 % the page of 3 to 2 is 1003
// pixels wide, which is one more than its shape.
const ON_THE_LINE = [{ shapes: ['2256x1504', '5120x1440', '1080x2160'], pages: [[1003, 668, 2.25], [5120, 1440, 1], [1080, 2160, 1]] },
  { shapes: ['1080x1080', '2800x2200'], pages: [[1080, 1080, 1], [2800, 2200, 1]] },
  { shapes: ['1080x1920', '1440x5120', '1920x1080'], pages: [[1080, 1920, 1], [1440, 5120, 1], [1920, 1080, 1]] }];
// Displays on which not every ornament has room in its own size. On any narrower than 0.6 of its height the large jellyfish has not.
const NARROW = [3, 6].map((count) => ({ shapes: Array(count).fill('1440x5120'), pages: Array(count).fill([1440, 5120, 1]) }));
NARROW.push({ shapes: ['1920x1080', '1200x3840'], pages: [[1920, 1080, 1], [1200, 3840, 1]] });
NARROW.push({ shapes: [...NARROW[0].shapes, '1200x3840', ...NARROW[0].shapes.slice(1)], pages: [...NARROW[0].pages, [1200, 3840, 1], ...NARROW[0].pages.slice(1)] }); // one is a little wider
const SMALL = { shapes: ['640x360', '640x360'], pages: [[640, 360, 1], [640, 360, 1]] };

const fishOf = (item, more = {}) => ({ item, q: 1, style: 'midwater', archetype: 'smallfish', ...more });
const placesOf = (...list) => Float64Array.from(list.flat());

// The page of one display (own), or one page as wide as all of them (own null) and as high as the first: a painter over the
// real look, the size it has in the tank, and draw(scene), which gives the marks of one frame, in heights of the tank from
// its left end.
const shapes = new Map();
async function openPage({ shapes: names, pages }, own, { gl } = {}) {
  const { drawTank, partFrom, spanOf, createPainter, openMoonbell, buildPiece } = await load();
  const [width, height, ratio] = pages[own ?? 0];
  const part = partFrom(new URLSearchParams({ panes: names.join(), pane: String(own ?? 0) }));
  const span = spanOf(part, { width, height });
  if (own === null) Object.assign(span, { left: 0, across: span.width });
  const canvases = createCanvases({ gl });
  const painter = createPainter({ drawFrame: drawTank, openLook: () => openMoonbell({ createCanvas: canvases.create, buildPiece(index) {
    if (!shapes.has(index)) shapes.set(index, buildPiece(index));
    return { ...shapes.get(index), indices: shapes.get(index).indices.slice() };
  } }) });
  const view = (more) => ({ width: span.width, height, ratio, span, night: true, time: 7.3, residents: [], positions: new Float64Array(0),
    messageAlpha: 0, banner: null, waterOnly: false, waiting: false, passed: 0, due: 1 / 30, ...more });
  function draw(more = {}) {
    const canvas = createCanvases().create(Math.round(span.across * ratio), Math.round(height * ratio));
    const ctx = canvas.getContext('2d');
    ctx.setTransform(1 / span.wide, 0, 0, 1 / height, span.left / span.wide, 0);
    const drew = painter.paint(ctx, view(more));
    assert.equal(ctx.depth, 0);
    return drew ? canvas.marks : null;
  }
  // Until the reef and all of its fish are there.
  function ready(more = {}) {
    for (let frames = 1; frames < 200; frames++) if (draw(more)) return frames;
    throw new Error(`no reef: ${painter.fallback()}`);
  }
  return { painter, canvases, span, draw, ready, ratio, height, from: span.left / span.wide, to: (span.left + span.across) / span.wide };
}

// The fish on a page: the middle of each and the pixels to one unit of it, in heights of the tank, and its pose.
function fishOn(page, marks) {
  const layer = marks.at(-1);
  if (!layer.shown?.draws[0]?.uniforms.spine) return [];
  const { image, corner, right, down } = layer;
  near([corner, right, down], [[page.from, 0], [page.to, 0], [page.from, 1]], 1e-3, 'the layer covers the page');
  assert.deepEqual([image.width, image.height], [Math.round(page.span.across * page.ratio), Math.round(page.height * page.ratio)], 'and is no larger');
  return layer.shown.draws.filter(({ uniforms }) => uniforms.outline[0] === 0).map(({ uniforms: u, count }) => ({ x: corner[0] + (u.lens[2] + 1) / 2 * (right[0] - corner[0]),
    y: (1 - u.lens[3]) / 2, size: u.lens[1] / 2, z: u.depth[0], yaw: u.view[0], phase: u.phase[0], count }));
}
const same = (a, b) => Math.hypot(a.x - b.x, a.y - b.y) < 2e-3 && a.z === b.z;
const [JELLY, ROCKS] = [6, 7]; // two pieces, by their place in moonbell/reef-mesh.js
const REACH = 1.23; // of a fish to either side, in its own units, with all that swings (moonbell/fish-swim.js, ROOM)

test('a fish that leaves one display enters the next at the same height, size and pose: never missing, doubled or cut off for good', async () => {
  for (const desk of [OWNER, MIXED]) {
    const whole = await openPage(desk, null);
    const pages = await Promise.all(desk.pages.map((_, i) => openPage(desk, i)));
    // Three fish cross all of the tank, near and far, two of them the other way.
    const steps = 90;
    const at = (step) => ({ time: step / 12, residents: [fishOf(6291), fishOf(8959, { q: 2 }), fishOf(13757)], positions: placesOf(
      [0.03 + 0.94 * step / steps, 0.5, 0.05, 1], [0.97 - 0.94 * step / steps, 0.3, 0.5, -1], [0.97 - 0.94 * step / steps, 0.7, 0.95, -1]) });
    for (const page of [whole, ...pages]) page.ready(at(0));
    let shared = 0;
    for (let step = 0; step <= steps; step++) {
      const expected = fishOn(whole, whole.draw(at(step)));
      assert.equal(expected.length, 3);
      const seen = pages.map((page) => fishOn(page, page.draw(at(step))));
      for (const fish of expected) {
        const holders = pages.filter((page) => fish.x + REACH * fish.size > page.from && fish.x - REACH * fish.size < page.to);
        assert.ok(holders.length > 0);
        shared += holders.length > 1;
        for (const page of holders) {
          const here = seen[pages.indexOf(page)].filter((one) => same(one, fish));
          assert.equal(here.length, 1, `step ${step}: once on each display that any of it is on`);
          near(here[0], fish, 2e-3, `step ${step}`);
        }
      }
      for (const [i, fish] of seen.entries()) for (const one of fish) assert.ok(expected.some((other) => same(one, other)), `a fish that is nowhere, on page ${i}`);
    }
    assert.ok(shared > 12, `${shared} times a fish was on two displays`);
  }
});

test('a fish far from a display costs that display nothing', async () => {
  const page = await openPage(OWNER, 0);
  const scene = { residents: [fishOf(6291), fishOf(6291)], positions: placesOf([0.2, 0.5, 0.5, 1], [0.8, 0.5, 0.5, 1]) };
  page.ready(scene);
  assert.equal(fishOn(page, page.draw(scene)).length, 1);
});

test('fish keep their size and their pace over the glass: in a wide tank as on one display of the same height', async () => {
  const { drawTank, createPainter, openMoonbell } = await load();
  const painter = createPainter({ drawFrame: drawTank, openLook: () => openMoonbell({ createCanvas: createCanvases().create }) });
  const alone = (positions) => {
    const frame = { width: 2560, height: 1440, ratio: 1, night: true, time: 0, residents: [fishOf(6291)], positions, waiting: false, passed: 0, due: 1 / 30, banner: null };
    for (let i = 0; i < 100; i++) {
      const canvas = createCanvases().create(2560, 1440);
      if (!painter.paint(canvas.getContext('2d'), frame)) continue;
      const { lens } = canvas.marks.at(-1).shown.draws[0].uniforms;
      return { x: (lens[2] + 1) / 2 * 2560 / 1440, y: (1 - lens[3]) / 2, size: lens[1] / 2 };
    }
    throw new Error('no reef');
  };
  const wide = await openPage(OWNER, null);
  for (const z of [0.05, 0.5, 0.95]) {
    const placed = (x, spread) => placesOf([x / spread, 0.5, z, 1]); // x in widths of one display
    const [a, b] = [0.4, 0.6].map((x) => alone(placed(x, 1)));
    const [c, d] = [0.9, 1.1].map((x) => {
      const scene = { residents: [fishOf(6291)], positions: placed(x, 2) };
      wide.ready(scene);
      return fishOn(wide, wide.draw(scene))[0];
    });
    near([d.x - c.x, c.y, c.size], [b.x - a.x, a.y, a.size], 1e-6, `at depth ${z}`);
  }
});

test('fish come to a narrow display at the end of a wide tank as well', async () => {
  const desk = { shapes: ['1440x5120', ...Array(5).fill('1080x1080')], pages: [[1440, 5120, 1], ...Array(5).fill([1080, 1080, 1])] };
  const page = await openPage(desk, 0);
  const least = 0.03 / page.span.spread; // the simulation's own end (Sim/Motion.lua, MARGIN_X)
  const scene = { residents: [fishOf(6291), fishOf(8959)], positions: placesOf([least, 0.5, 0.05, 1], [least, 0.5, 0.95, -1]) };
  page.ready(scene);
  const fish = fishOn(page, page.draw(scene));
  assert.deepEqual(fish.map(({ x }) => x > 0.2 * page.to && x < 0.8 * page.to), [true, true], `${fish.map(({ x }) => x)} of ${page.to}`);
});

test('a page that is told how the fish are posed draws them just so, whenever it came to the tank and whatever they did before', async () => {
  const residents = [fishOf(6291), fishOf(6291), fishOf(6291)]; // that nobody can tell apart
  const [first, second] = [await openPage(SMALL, 0), await openPage(SMALL, 1)];
  const at = (step) => ({ time: step / 30, residents, positions: placesOf([0.48, 0.2, 0.5, step < 20 ? 1 : -1], [0.5, 0.5, 0.5, -1], [0.52 - step / 1000, 0.8, 0.5, 1]) });
  first.ready(at(0));
  for (let step = 0; step < 25; step++) first.draw(at(step));
  const marks = first.draw(at(25));
  const poses = first.painter.poses();
  assert.ok(poses instanceof Float64Array && poses.length === 6);
  second.ready({ ...at(25), poses });
  const seen = [[first, marks], [second, second.draw({ ...at(25), poses })]].map(([page, list]) => fishOn(page, list).toSorted((a, b) => a.y - b.y));
  assert.deepEqual(seen.map((fish) => fish.length), [3, 3]);
  seen[1].forEach((fish, i) => near(fish, seen[0][i], 1e-6, `fish ${i}`));
  assert.ok(seen[0][2].yaw > 0.3 && seen[0][2].yaw < 2.8, `${seen[0][2].yaw}: half way through its turn`);
  // Without a look on the screen there are none to tell of.
  first.painter.close();
  assert.equal(first.painter.poses(), null);
});

// From here on the reef. Everywhere a mark can be: its points, or the corners of its box or picture.
function pointsOf(mark) {
  if (mark.op === 'image') return [mark.corner, mark.right, mark.down];
  if (mark.op === 'rect') return [[mark.box[0], mark.box[2]], [mark.box[1], mark.box[3]]];
  return mark.path.flatMap(([, ...points]) => points.filter(Array.isArray).flatMap((point, i, [centre]) => (i === 0 ? [point]
    : [point, [2 * centre[0] - point[0], 2 * centre[1] - point[1]]]))); // for a circle or an ellipse both ends of each axis
}
const isOn = (page, mark) => {
  const xs = pointsOf(mark).map(([x]) => x);
  return Math.max(...xs) > page.from + 1e-3 && Math.min(...xs) < page.to - 1e-3;
};
// The live part of the frame, and what was painted on the backdrop, both in heights of the tank.
function framesOf(page, marks) {
  const [backdrop, ...live] = marks;
  near([backdrop.corner, backdrop.right, backdrop.down], [[page.from, 0], [page.to, 0], [page.from, 1]], 1e-3, 'the backdrop covers the page');
  assert.deepEqual([backdrop.image.width, backdrop.image.height], [Math.round(page.span.across * page.ratio), Math.round(page.height * page.ratio)], 'and is no larger');
  const [wide, unit] = [page.span.wide * page.ratio, page.height * page.ratio];
  const inTank = ([x, y]) => [x / wide + page.from, y / unit];
  // One entry for each piece: it is drawn in several squares.
  const pieces = new Map();
  for (const mark of backdrop.image.marks.filter(({ op }) => op === 'image')) {
    const { piece, yaw, foot, across, up } = placementOf(mark);
    const place = { piece, yaw, foot: inTank(foot), size: [across[0] / unit, up[1] / unit] };
    pieces.set([piece, ...place.foot.map((v) => v.toFixed(3)), yaw.toFixed(3)].join(), place);
  }
  // The water, its streaks, the dark rock of the two corners and their lanterns, the haze and the edges' shade.
  const paint = backdrop.image.marks.filter(({ op }) => op !== 'image').map((mark) => pointsOf(mark).map(inTank));
  return { live, pieces: [...pieces.values()], paint };
}
const nearest = (list, place) => list.reduce((best, one) => {
  const away = one.piece === place.piece ? Math.hypot(one.foot[0] - place.foot[0], one.foot[1] - place.foot[1]) + Math.abs(one.yaw - place.yaw) : Infinity;
  return away < best.away ? { one, away } : best;
}, { away: Infinity });

test('the pages of all displays together are one picture: the same rocks, plants, sand, light, jellyfish and ornaments, each where the whole tank has it', async () => {
  for (const desk of [OWNER, MIXED, TENTHS, ...ON_THE_LINE]) {
    const whole = await openPage(desk, null);
    const pages = await Promise.all(desk.pages.map((_, i) => openPage(desk, i)));
    for (const page of [whole, ...pages]) page.ready();
    for (const time of [7.3, 4000]) {
      const expected = framesOf(whole, whole.draw({ time }));
      assert.ok(expected.pieces.length > 100 && expected.live.length > 300);
      const [ornaments, light] = [expected.live.filter(({ op }) => op === 'image'), expected.live.filter(({ op }) => op !== 'image')];
      const found = new Set();
      for (const page of pages) {
        const here = framesOf(page, page.draw({ time }));
        near(here.paint, expected.paint, 2e-3, 'the paint behind the rocks');
        for (const place of here.pieces) {
          const { one, away } = nearest(expected.pieces, place);
          assert.ok(away < 2e-3, `${JSON.stringify(place)} is not in the whole tank`);
          near(place.size, one.size, 2e-3);
          found.add(one);
        }
        // What moves: everything that is on this display, in the same order, and nothing that is nowhere.
        const mine = here.live.filter((mark) => mark.op !== 'image' && isOn(page, mark));
        const theirs = light.filter((mark) => isOn(page, mark));
        assert.equal(mine.length, theirs.length, `${time}`);
        mine.forEach((mark, i) => near(pointsOf(mark), pointsOf(theirs[i]), 3e-3, `light ${i}`));
        for (const mark of here.live.filter(({ op }) => op === 'image')) {
          assert.ok(ornaments.some((other) => Math.hypot(...pointsOf(other)[0].map((v, k) => v - pointsOf(mark)[0][k])) < 3e-3), 'a jellyfish or an ornament that is nowhere');
        }
      }
      assert.deepEqual(expected.pieces.filter((one) => !found.has(one)), [], 'and no rock is missing');
    }
  }
});

test('every ornament and jellyfish of the reef is there once, in its own size, and stands whole on one display', async () => {
  const single = await openPage({ shapes: ['2560x1440'], pages: [[2560, 1440, 1]] }, 0);
  single.ready();
  const things = (page) => framesOf(page, page.draw()).live.filter(({ op }) => op === 'image').map((mark) => ({ mark, ...placementOf(mark) }));
  const alone = things(single);
  assert.equal(alone.length, 9);
  const LANDSCAPE = [[2560, 1440, 1], [2560, 1440, 1], [2560, 1440, 1]];
  const DESKS = [OWNER, ...ON_THE_LINE, ...NARROW, { shapes: ['2560x1440', '2560x1440', '2560x1440'], pages: LANDSCAPE }, { shapes: ['3440x1440', '1440x2560'], pages: [[3440, 1440, 1], [1440, 2560, 1]] },
    { shapes: ['1440x2560', '2560x1440'], pages: [[1440, 2560, 1], [2560, 1440, 1]] }, { shapes: ['1920x1080', '2560x1440', '1280x1024', '1920x1200'],
      pages: [[1920, 1080, 1], [2560, 1440, 1], [1280, 1024, 1], [1920, 1200, 1]] }];
  for (const desk of DESKS) {
    const pages = await Promise.all(desk.pages.map((_, i) => openPage(desk, i)));
    let bubbles = 0;
    const all = pages.flatMap((page) => {
      page.ready();
      const rims = page.draw().filter(({ op }) => op === 'stroke');
      assert.ok(rims.every((mark) => isOn(page, mark)), 'the bubbles rise on the display of their ornament');
      bubbles += rims.length;
      return things(page).map((thing) => ({ page, ...thing }));
    });
    const where = desk.shapes.join();
    // They do not gather on one display: each is where its share of the width is, or as near to it as that display lets it.
    for (const [piece, share] of [[0, 0.14], [1, 0.27], [2, 0.44], [3, 0.69], [4, 0.87], [5, 0.95]]) {
      const { page } = all.find((thing) => thing.piece === piece);
      const at = share * page.span.whole;
      assert.ok(at > page.from - 1e-3 && at < page.to + 1e-3, `${where}: ornament ${piece} is on another display than ${at}`);
    }
    // Nor do two stand in one spot, one of them hidden: the crystals and the sea grass are nearest, 1.24 of their units apart on one display.
    const standing = [0, 1, 2, 3, 4, 5].map((piece) => all.find((thing) => thing.piece === piece));
    standing.slice(1).forEach((thing, i) => {
      const apart = (thing.foot[0] - standing[i].foot[0]) / ((Math.abs(thing.across[0]) + Math.abs(standing[i].across[0])) / 2);
      assert.ok(apart > 0.9, `${where}: ornaments ${i} and ${i + 1} are ${apart} apart`);
    });
    assert.equal(bubbles, 4 * 6 * 2, `${where}: six over each of the four that shine, a rim and a glint each`);
    assert.deepEqual(all.map(({ piece }) => piece).toSorted(), alone.map(({ piece }) => piece).toSorted(), where);
    for (const { page, piece, mark, up, foot, across, yaw } of all) {
      // The shape itself, for its picture is cut to the display. A jellyfish moves in its picture, so there all of that counts.
      const { vertices } = shapes.get(piece);
      const reach = [];
      for (let k = 0; k < vertices.length; k += 10) reach.push(foot[0] + (Math.cos(yaw) * vertices[k] + Math.sin(yaw) * vertices[k + 2]) * across[0]);
      const xs = piece === JELLY ? pointsOf(mark).map(([x]) => x) : [reach.reduce((a, b) => Math.min(a, b)), reach.reduce((a, b) => Math.max(a, b))];
      const [from, to] = [page.from <= 1e-9 ? -Infinity : page.from, page === pages.at(-1) ? Infinity : page.to]; // at the ends of the tank it may, as on one display
      assert.ok(Math.min(...xs) >= from - 1e-3 && Math.max(...xs) <= to + 1e-3, `${where}: piece ${piece} from ${Math.min(...xs)} to ${Math.max(...xs)} on a display from ${page.from} to ${page.to}`);
      const sizes = alone.filter((other) => other.piece === piece).map((other) => Math.abs(other.up[1]));
      if (page.to - page.from < 0.6) assert.ok(Math.abs(up[1]) <= Math.max(...sizes) + 1e-3 && Math.abs(up[1]) > 0.25 * Math.min(...sizes), `${where}: piece ${piece} is ${up[1]} high to a unit`);
      else assert.ok(sizes.some((size) => Math.abs(size - Math.abs(up[1])) < 1e-3), `${where}: piece ${piece} has another size`);
    }
  }
});

test('the wide tank has as many rocks and plants to a display as a tank on one, large ones only at its two ends, and none of them twice', async () => {
  const piecesOf = async (desk) => {
    const page = await openPage(desk, null);
    page.ready();
    return framesOf(page, page.draw()).pieces;
  };
  const alone = await piecesOf({ shapes: ['2560x1440'], pages: [[2560, 1440, 1]] });
  const wide = await piecesOf(OWNER);
  const middle = (pieces, from, to) => pieces.filter(({ piece, foot: [x, y] }) => piece === ROCKS && y > 0.5 && x >= from && x < to);
  const display = 16 / 9;
  const usual = middle(alone, 0, display).length;
  for (const [from, to] of [[0, display], [display / 2, 1.5 * display], [display, 2 * display]]) {
    const count = middle(wide, from, to).length;
    assert.ok(Math.abs(count - usual) <= 4, `${count} rocks from ${from} to ${to}, and ${usual} on one display`);
  }
  const tallest = (rocks) => Math.max(...rocks.map(({ size }) => size[0]));
  assert.ok(tallest(middle(wide, display / 2, 1.5 * display)) < 0.3 && tallest(middle(wide, 0, display / 2)) > 0.4 && tallest(middle(wide, 1.5 * display, 3 * display)) > 0.4);
  const sizes = wide.map(({ piece, size }) => [piece, ...size.map((v) => Math.abs(v).toFixed(6))].join());
  assert.ok(new Set(sizes).size > 0.8 * sizes.length, 'no rock or plant is repeated in the same size');
});

test('the dark rock in the two upper corners of a wide tank is as wide as on one display, and the streaks of light are as many to each', async () => {
  const paintOf = async (desk) => {
    const page = await openPage(desk, null);
    page.ready();
    const { paint } = framesOf(page, page.draw());
    const corners = paint.filter((points) => points.length > 90).map((points) => points.map(([x]) => x)); // their edge is drawn in 92 steps
    // The streaks are flat, and the lanterns' glows square. The first three of the paint are the water and its light.
    const boxes = paint.slice(3).map((points) => [0, 1].map((k) => Math.max(...points.map((p) => p[k])) - Math.min(...points.map((p) => p[k]))));
    const largest = (list) => Math.max(...list.map(([across]) => across));
    return { left: Math.max(...corners.at(-1)), right: page.to - Math.min(...corners.at(-2)), corners: corners.length, count: paint.length,
      streak: largest(boxes.slice(0, 300)), lantern: largest(boxes.filter(([across, down]) => Math.abs(across - down) < 1e-6)) };
  };
  const alone = await paintOf({ shapes: ['2560x1440'], pages: [[2560, 1440, 1]] });
  const wide = await paintOf(OWNER);
  near([wide.left, wide.right, wide.corners], [alone.left, alone.right, 2], 1e-3);
  assert.equal(wide.count - alone.count, 313);
  near([wide.streak, wide.lantern], [alone.streak, alone.lantern], 0.02, 'nor are they any larger');
  assert.ok(alone.streak > 0.1 && alone.lantern > 0.05, `${alone.streak}, ${alone.lantern}`);
});

test('a page of a wide tank keeps no more pictures than a page with a tank of its own', async () => {
  const pixels = async (desk, own) => {
    const page = await openPage(desk, own);
    let most = 0;
    for (let i = 0; i < 100 && !page.draw(); i++) most = Math.max(most, page.canvases.pixels());
    return [most, page.canvases.pixels()];
  };
  const [building, after] = await pixels({ shapes: ['2560x1440'], pages: [[2560, 1440, 1]] }, 0);
  for (const own of [0, 1]) {
    const [most, left] = await pixels(OWNER, own);
    assert.ok(most <= 1.02 * building && left <= 1.02 * after, `${most} of ${building}, ${left} of ${after}`);
  }
});

// The 2D tank (src/renderer/draw.js) in the same frames.
async function flatPage({ shapes: names, pages }, own, scene) {
  const { drawTank, partFrom, spanOf } = await load();
  const [width, height] = pages[own ?? 0];
  const span = spanOf(partFrom(new URLSearchParams({ panes: names.join(), pane: String(own ?? 0) })), { width, height });
  if (own === null) Object.assign(span, { left: 0, across: span.width });
  const canvas = createCanvases().create(width, height);
  const ctx = canvas.getContext('2d');
  ctx.setTransform(1 / span.wide, 0, 0, 1 / height, span.left / span.wide, 0);
  drawTank(ctx, { width: span.width, height, span, night: true, time: 7.3, residents: [], positions: [], messageAlpha: 0, ...scene });
  return { marks: canvas.marks, from: span.left / span.wide, to: (span.left + span.across) / span.wide, height };
}

test('in 2D too the pages together are one picture, with as many bubbles and waves in the sand to a display as on one', async () => {
  const scene = { residents: [fishOf(6291), fishOf(6291, { archetype: 'shark', q: 4 })], positions: placesOf([0.5, 0.5, 0.1, 1], [0.9, 0.3, 0.8, -1]) };
  for (const desk of [OWNER, MIXED]) {
    const whole = await flatPage(desk, null, scene);
    for (const own of desk.pages.keys()) {
      const { marks, height } = await flatPage(desk, own, scene);
      assert.equal(marks.length, whole.marks.length);
      // A fish's box is a whole number of the page's pixels, and a bubble's line at least one.
      marks.forEach((mark, i) => near(pointsOf(mark), pointsOf(whole.marks[i]), 1.1 / Math.min(height, whole.height), `${desk.shapes}, page ${own}, mark ${i}`));
    }
  }
  const { drawTank } = await load();
  const alone = createCanvases().create(2560, 1440);
  drawTank(alone.getContext('2d'), { width: 2560, height: 1440, night: true, time: 7.3, waterOnly: true });
  const { marks } = await flatPage(OWNER, null, { waterOnly: true });
  const count = (list) => [list.filter(({ op }) => op === 'stroke').length, Math.max(...list.map(({ path = [] }) => path.filter(([kind]) => kind === 'Q').length))];
  assert.deepEqual(count(marks), count(alone.marks).map((n) => 2 * n), 'bubbles, and waves of the sand');
  const three = await flatPage({ shapes: ['2560x1440', '2560x1440', '2560x1440'], pages: [[2560, 1440, 1]] }, null, { waterOnly: true });
  const columns = three.marks.filter(({ op }) => op === 'stroke').map((mark) => pointsOf(mark)[0][0]);
  assert.ok(columns.length === 3 * 21 && Math.min(...columns) > 0 && Math.max(...columns) < three.to && Math.max(...columns) > three.to - 0.3, `${Math.max(...columns)} of ${three.to}`);
});

test('the text of an empty tank keeps clear of the ornaments of its display, whichever that is, and moves aside no farther than it has to', async () => {
  const THREE = { shapes: Array(3).fill('1920x1080'), pages: Array(3).fill([1920, 1080, 1]) };
  // On these displays no stretch beside the ornaments holds a text that can be read, so it stands above them.
  const LAST = { shapes: ['5120x1440', '1024x1280'], pages: [[2560, 720, 2], [512, 640, 2]] };
  const FIRST = { shapes: ['1080x1920', '1920x1080'], pages: [[540, 960, 2], [1920, 1080, 1]] };
  const EDGE = { shapes: ['768x1366', '1920x1080'], pages: [[768, 1366, 1], [1920, 1080, 1]] }; // 248 pixels are free there, but some of them are the page's edge
  const THIRD = { shapes: ['1920x1080', '1920x1080', '1080x1920'], pages: [[1920, 1080, 1], [1920, 1080, 1], [1080, 1920, 1]] };
  const [BESIDE, ABOVE] = [[0.59, 0.65], [0.45, 0.52]]; // how far down the first line stands
  for (const [desk, pages, least, [high, low]] of [[OWNER, [0, 1], 0.99, BESIDE], [THREE, [0, 1, 2], 0.99, BESIDE],
    [{ shapes: ['1920x1080', '1280x1024', '2560x1440'], pages: [[1920, 1080, 1], [1280, 1024, 1], [2560, 1440, 1]] }, [0, 1, 2], 0.99, BESIDE],
    [LAST, [1], 0.95, ABOVE], [FIRST, [0], 0.99, ABOVE], [EDGE, [0], 0.99, ABOVE], [THIRD, [2], 0.99, ABOVE]]) {
    for (const own of pages) {
      const page = await openPage(desk, own);
      page.ready();
      const marks = page.draw({ messageAlpha: 1 });
      const [title, hint] = marks.filter(({ op }) => op === 'text');
      const where = `${desk.shapes}, display ${own}`;
      // The longer line takes 28.1 times its height in Windows' own font (look-moonbell.test.js).
      const half = hint.height * 28.1 / 2;
      assert.ok(hint.room >= 2 * half * least && title.place[0] === hint.place[0], `${where}: ${hint.room}`);
      assert.ok(title.place[1] > high && title.place[1] < low, `${where}: ${title.place[1]}`);
      const text = { left: hint.place[0] - half, right: hint.place[0] + half, bottom: hint.place[1] + hint.height / 2 };
      const middle = (page.from + page.to) / 2;
      let blocked = false;
      for (const mark of framesOf(page, marks).live.filter(({ op }) => op === 'image')) {
        const { piece, foot, across, up, yaw, tilt } = placementOf(mark);
        if (piece === JELLY) continue;
        const { vertices } = shapes.get(piece);
        const [c, s] = [Math.cos(yaw), Math.sin(yaw)];
        const box = { left: Infinity, right: -Infinity, top: Infinity };
        for (let k = 0; k < vertices.length; k += 10) {
          const x = foot[0] + (c * vertices[k] + s * vertices[k + 2]) * across[0];
          box.left = Math.min(box.left, x);
          box.right = Math.max(box.right, x);
          box.top = Math.min(box.top, foot[1] + (Math.cos(tilt) * vertices[k + 1] - Math.sin(tilt) * (c * vertices[k + 2] - s * vertices[k])) * up[1]);
        }
        assert.ok(box.top > text.bottom || box.right < text.left || box.left > text.right, `${where}: piece ${piece} ${JSON.stringify(box)} meets the text ${JSON.stringify(text)}`);
        blocked ||= box.top <= text.bottom && box.right > middle - half && box.left < middle + half;
      }
      if (!blocked) near(hint.place[0], middle, 0.02, `${where}: there was nothing to move for`);
    }
  }
});

test('the text of an empty tank and the time stand whole on the display whose page writes them, in the middle of it and in its corner', async () => {
  const { EMPTY_TITLE, EMPTY_HINT } = await load();
  const scene = { messageAlpha: 1, banner: { text: 'As of 14:05', tone: 'info' } };
  // The narrow ones have no room for the text beside the ornaments, only above them.
  const NARROW_FIRST = { shapes: ['1080x1920', '1920x1080'], pages: [[540, 960, 2], [1920, 1080, 1]] };
  const NARROW_LAST = { shapes: ['1920x1080', '1920x1080', '1080x1920'], pages: [[1920, 1080, 1], [1920, 1080, 1], [1080, 1920, 1]] };
  for (const [i, desk] of [OWNER, MIXED, NARROW_FIRST, NARROW_LAST].entries()) {
    for (const own of desk.pages.keys()) {
      const flat = await flatPage(desk, own, scene);
      const page = await openPage(desk, own);
      page.ready();
      for (const marks of [flat.marks, page.draw(scene)]) {
        const texts = marks.filter(({ op }) => op === 'text');
        assert.deepEqual(texts.map(({ text }) => text), [EMPTY_TITLE, EMPTY_HINT, 'As of 14:05']);
        for (const { place: [x], room } of texts.slice(0, 2)) {
          if (desk === OWNER || marks === flat.marks) near(x, (page.from + page.to) / 2, 1e-3, `desk ${i}, display ${own}`);
          assert.ok(x - room / 2 >= page.from && x + room / 2 <= page.to, 'and it has no more room than its display');
        }
        near(texts[2].place, [page.from + 12 / page.height, 12 / page.height], 1e-3);
      }
    }
  }
});
