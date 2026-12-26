'use strict';
// The Moonbell look (src/renderer/look/moonbell/index.js and reef.js) through its contract, on stand-in canvases: what it
// builds in which step, what it draws and where, against the art study (art/moonbell-hd/), and what it keeps and releases.
// Evidence: WSL-verified drawing commands. The pictures themselves come from scripts/check-art.mjs.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { near } = require('../helpers/look-near.js');
const { studyFrame, placementOf } = require('../helpers/look-study.js');

const MOONBELL = path.resolve(__dirname, '../../src/renderer/look/moonbell');
const load = async () => ({ ...await import(path.join(MOONBELL, 'index.js')), ...await import(path.join(MOONBELL, 'reef-mesh.js')) });

const SIZES = [[960, 600], [2560, 1440], [3840, 2160]];
const SPECK = { build: () => ({ a: new Float32Array(30), b: new Uint32Array(3) }) };
const viewOf = (more = {}) => ({ width: 960, height: 600, ratio: 1, time: 7.3, night: false, residents: [], ...more });

// The real shapes, each made once for all of these tests.
const shapes = new Map();
async function openLook(options = {}, canvasOptions = {}) {
  const { openMoonbell, buildPiece } = await load();
  const canvases = createCanvases(canvasOptions);
  const built = [];
  const look = openMoonbell({ createCanvas: canvases.create, ...options, buildPiece(index) {
    built.push(index);
    if (!shapes.has(index)) shapes.set(index, buildPiece(index));
    return { ...shapes.get(index), indices: shapes.get(index).indices.slice() };
  } });
  const gl = canvases.all[0].getContext('webgl2');
  return { look, canvases, built, gl };
}
function finish(look, view) {
  let steps = 0;
  while (!look.ready()) {
    look.step(view);
    steps += 1;
    assert.ok(steps < 200, 'the reef never gets ready');
  }
  return steps;
}
function drawn(look, view) {
  const canvas = createCanvases().create(Math.round(view.width * view.ratio), Math.round(view.height * view.ratio));
  const ctx = canvas.getContext('2d');
  ctx.setTransform(view.ratio, 0, 0, view.ratio, 0, 0);
  look.backdrop(ctx, view);
  return { ctx, marks: canvas.marks };
}
function studyMarks({ width, height, ratio, time, night }) {
  const { create } = createCanvases();
  const canvas = create(width * ratio, height * ratio);
  const ctx = canvas.getContext('2d');
  ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
  const study = studyFrame({ createCanvas: create, shapes: SPECK, night });
  study.water(ctx, width, height, time, ratio, night);
  study.props(ctx, width, height);
  const [shore, jellies, ...rest] = canvas.marks;
  return { backdrop: shore.image.marks, jellies: jellies.image.marks.filter((m) => m.op !== 'clear'), rest };
}

// The port draws a large piece in several squares: one entry for each run of squares that show the same piece.
function pieces(marks) {
  const found = [];
  for (const mark of marks) {
    if (mark.op !== 'image') found.push({ mark });
    else {
      const placement = placementOf(mark);
      const last = found.at(-1);
      const same = last?.placement && ['piece', 'yaw', 'alpha'].every((k) => last.placement[k] === placement[k])
        && Math.hypot(...last.placement.foot.map((v, k) => v - placement.foot[k])) < 1e-6;
      if (same) last.tiles.push(mark);
      else found.push({ placement, tiles: [mark] });
    }
  }
  return found;
}

test('the reef is built one piece at a time, and is ready only when all of it is', async () => {
  const { look, canvases, built } = await openLook();
  assert.equal(look.name, 'moonbell');
  const perStep = [];
  while (!look.ready()) {
    const before = [built.length, ...canvases.all.map((c) => c.marks.length)];
    look.step(viewOf({ width: 2560, height: 1440 }));
    const drawnNow = canvases.all.reduce((sum, c, i) => sum + c.marks.filter((m) => m.op === 'image').length
      - (before[i + 1] === undefined ? 0 : c.marks.slice(0, before[i + 1]).filter((m) => m.op === 'image').length), 0);
    perStep.push([built.length - before[0], drawnNow]);
    assert.ok(perStep.length < 60, 'the reef takes over two seconds at 30 frames a second');
  }
  assert.ok(perStep.every(([shapesMade, squares]) => shapesMade <= 1 && squares <= 8), JSON.stringify(perStep));
  assert.deepEqual([...built].sort((a, b) => a - b), [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], 'each piece once');
});

test('the finished backdrop is the study\'s, piece by piece and paint by paint, at every size', async () => {
  for (const [width, height] of SIZES) {
    for (const [night, ratio] of [[false, 1], [true, 1], [false, 1.5]]) {
      const view = viewOf({ width: width / ratio, height: height / ratio, ratio, night });
      const { look } = await openLook();
      finish(look, view);
      const picture = drawn(look, view).marks[0].image;
      assert.deepEqual([picture.width, picture.height], [width, height]);
      const ours = pieces(picture.marks);
      const glass = ({ corner, right, down }) => [corner[0], right[0], corner[1], down[1]];
      const study = studyMarks(view).backdrop.map((mark) => (mark.op === 'image' ? { placement: placementOf(mark), mark } : { mark }));
      assert.equal(ours.length, study.length);
      for (const [i, { placement, mark }] of study.entries()) {
        const where = `${width}x${height} at ${ratio}, night ${night}, mark ${i}`;
        if (!placement) near(ours[i].mark, mark, 1e-6, where);
        else {
          near(ours[i].placement, placement, 1e-6, where);
          for (const tile of ours[i].tiles) {
            const [x0, x1, y0, y1] = glass(tile);
            assert.ok(x0 >= 0 && y0 >= 0 && x1 <= width && y1 <= height, `${where}: outside the glass`);
            near([x1 - x0, y1 - y0], tile.source.slice(2), 1e-6, `${where}: enlarged`);
            assert.ok([x0, y0].every((v) => Math.abs(v - Math.round(v)) < 1e-6), `${where}: between two pixels`);
          }
        }
      }
    }
  }
});

test('every part of a piece that is behind the glass is drawn, and nothing beside the glass is', async () => {
  const view = viewOf({ width: 2560, height: 1440 });
  const { look } = await openLook();
  finish(look, view);
  const ours = pieces(drawn(look, view).marks[0].image.marks).filter((p) => p.placement);
  for (const mark of studyMarks(view).backdrop.filter((m) => m.op === 'image')) {
    const { piece, yaw, tilt, foot, across, up } = placementOf(mark);
    const drawnHere = ours.find((o) => Math.hypot(o.placement.foot[0] - foot[0], o.placement.foot[1] - foot[1]) < 1e-3);
    const { vertices } = shapes.get(piece);
    const outside = (tile, x, y) => x < tile.corner[0] || y < tile.corner[1] || x > tile.right[0] || y > tile.down[1];
    for (let k = 0; k < vertices.length; k += 10) {
      const [px, py, pz] = vertices.subarray(k, k + 3);
      const x = foot[0] + (Math.cos(yaw) * px + Math.sin(yaw) * pz) * across[0];
      const y = foot[1] + (Math.cos(tilt) * py - Math.sin(tilt) * (Math.cos(yaw) * pz - Math.sin(yaw) * px)) * up[1];
      if (x < 0 || y < 0 || x > view.width || y > view.height) continue;
      assert.ok(!drawnHere.tiles.every((tile) => outside(tile, x, y)), `piece ${piece} at ${foot} is cut off at ${x}, ${y}`);
    }
  }
});

test('a whole frame is the study\'s: backdrop, jellyfish, light, then the ornaments and their shadows', async () => {
  for (const [width, height] of SIZES) {
    for (const [night, ratio, time] of [[false, 1, 0], [true, 1.25, 7.3], [false, 2, 4000]]) {
      const view = viewOf({ width: width / ratio, height: height / ratio, ratio, night, time });
      const { look } = await openLook();
      finish(look, view);
      const { ctx, marks } = drawn(look, view);
      const study = studyMarks(view);
      const where = `${width}x${height} at ${ratio}, night ${night}`;
      near([marks[0].corner, marks[0].right, marks[0].down], [[0, 0], [width, 0], [0, height]], 1e-6, where);
      const jellies = marks.slice(1, 7);
      assert.equal(study.jellies.length, 6);
      for (const [i, mark] of study.jellies.entries()) {
        if (mark.op !== 'image') near(jellies[i], mark, 1e-6, `${where}, jelly mark ${i}`);
        else {
          // The study rounds where the bell hangs in its picture. That moves it by less than a fifth of a pixel.
          const [{ foot, ...ours }, { foot: theirs, ...study2 }] = [placementOf(jellies[i]), placementOf(mark)];
          near(foot, theirs, 0.2, `${where}, jelly mark ${i}: foot`);
          near(ours, study2, 1e-6, `${where}, jelly mark ${i}`);
        }
      }
      const rest = marks.slice(7);
      assert.equal(rest.length, study.rest.length);
      for (const [i, mark] of study.rest.entries()) {
        if (mark.op !== 'image') near(rest[i], mark, 1e-6, `${where}, mark ${i}`);
        else {
          near(placementOf(rest[i]), placementOf(mark), 1e-6, `${where}, ornament mark ${i}`);
          const { image, corner, right, down } = rest[i];
          near([right[0] - corner[0], down[1] - corner[1]], [image.width, image.height], 1e-6, `${where}, ornament mark ${i}: enlarged`);
        }
      }
      assert.deepEqual([ctx.depth, ctx.globalAlpha, ctx.filter], [0, 1, 'none']);
    }
  }
});

test('the live jellyfish are drawn at their size on the screen, never enlarged, up to a 4K screen', async () => {
  for (const [width, height] of SIZES) {
    const view = viewOf({ width, height });
    const { look } = await openLook();
    finish(look, view);
    const jellies = drawn(look, view).marks.slice(1, 7).filter((m) => m.op === 'image');
    assert.equal(jellies.length, 3);
    for (const { source, corner, right } of jellies) {
      assert.ok(Math.hypot(right[0] - corner[0], right[1] - corner[1]) <= source[2] + 1e-6, `${width}: ${source[2]} pixels enlarged`);
    }
  }
});

test('the clear glass of the jellyfish is drawn last, over everything inside it', async () => {
  const { MATERIAL } = await load();
  const { look } = await openLook();
  finish(look, viewOf());
  const jelly = drawn(look, viewOf()).marks.slice(1, 7).find((m) => m.op === 'image');
  const [solid, glass] = jelly.shown.draws;
  const [vertices, indices] = solid.vertexArray.data;
  const materials = (from, count) => new Set(Array.from(indices.subarray(from, from + count), (v) => vertices[v * 10 + 9]));
  assert.equal(solid.count + glass.count, indices.length);
  assert.deepEqual([solid.offset, glass.offset], [0, solid.count * 4]);
  assert.ok(!materials(0, solid.count).has(MATERIAL.WATER_GLASS));
  assert.deepEqual([...materials(solid.count, glass.count)], [MATERIAL.WATER_GLASS]);
  const order = (list) => Array.from({ length: list.length / 3 }, (_, k) => list.slice(3 * k, 3 * k + 3).join()).sort().join(' ');
  assert.equal(order(Array.from(indices)), order(Array.from(shapes.get(6).indices)), 'the same triangles');
});

test('on a very wide, low glass the pieces that stand beside it are left out', async () => {
  const view = viewOf({ width: 3000, height: 100 });
  const { look } = await openLook();
  finish(look, view);
  const ours = pieces(drawn(look, view).marks[0].image.marks);
  assert.ok(ours.length < studyMarks(view).backdrop.length);
});

test('a window of any shape gets its reef, down to a single pixel', async () => {
  for (const [width, height] of [[1, 1], [1, 900], [900, 60], [160, 120]]) {
    const view = viewOf({ width, height });
    const { look } = await openLook();
    finish(look, view);
    assert.equal(drawn(look, view).marks.filter((m) => m.op === 'image').length, 1 + 3 + 6, `${width}x${height}`);
  }
});

test('a computer without a graphics card for WebGL is told apart, and nothing stays open', async () => {
  const refused = [
    ['no WebGL 2', { gl: null }], ['WebGL that says it is slow', { gl: { caveat: true } }],
    ['no depth buffer', { gl: { noDepth: true } }],
    ['a renderer drawn by the processor', { gl: { renderer: 'ANGLE (Google, Vulkan 1.3.0 (SwiftShader Device (LLVM 10.0.0)), SwiftShader driver)' } }],
    ['Windows\' own software renderer', { gl: { renderer: 'ANGLE (Microsoft, Microsoft Basic Render Driver Direct3D11 vs_5_0 ps_5_0, D3D11)' } }],
    ['Linux\' software renderer', { gl: { renderer: 'Mesa/X.org, llvmpipe (LLVM 15.0.7, 256 bits)' } }],
  ];
  const { openMoonbell } = await load();
  for (const [what, options] of refused) {
    const canvases = createCanvases(options);
    assert.throws(() => openMoonbell({ createCanvas: canvases.create }), (error) => error.unsupported === true, what);
    assert.equal(canvases.pixels(), 0, what);
    const { webgl2 } = canvases.all[0].contexts;
    assert.ok(webgl2 === null || webgl2.isContextLost(), `${what}: its WebGL stays open`);
  }
  for (const renderer of ['ANGLE (NVIDIA, NVIDIA GeForce RTX 4060 Laptop GPU Direct3D11 vs_5_0 ps_5_0, D3D11)', 'ANGLE (AMD, AMD Radeon 780M Graphics Direct3D11)']) {
    openMoonbell({ createCanvas: createCanvases({ gl: { renderer } }).create }).close();
  }
});

test('a graphics card that is lost from the start is a failure, not a computer that cannot do it', async () => {
  const { openMoonbell } = await load();
  for (const dead of [true, 'asked']) {
    const canvases = createCanvases({ gl: { dead } });
    assert.throws(() => openMoonbell({ createCanvas: canvases.create }), (error) => !error.unsupported, `${dead}`);
    assert.equal(canvases.pixels(), 0);
  }
});

test('a graphics card that fails while it is asked about itself leaves nothing open', async () => {
  const { openMoonbell } = await load();
  for (const question of ['getParameter', 'getContextAttributes', 'isContextLost']) {
    const canvases = createCanvases();
    const createCanvas = () => {
      const canvas = canvases.create();
      canvas.getContext('webgl2', { depth: true })[question] = () => { throw new Error('the card does not answer'); };
      return canvas;
    };
    assert.throws(() => openMoonbell({ createCanvas }), (error) => /does not answer/.test(error.message) && !error.unsupported, question);
    const gl = canvases.all[0].getContext('webgl2');
    assert.deepEqual([canvases.pixels(), gl.getExtension('WEBGL_lose_context')], [0, null], `${question}: a lost context has no extensions`);
  }
});

test('a test may allow software WebGL', async () => {
  for (const gl of [{ caveat: true }, { renderer: 'SwiftShader' }]) {
    const { look } = await openLook({ allowSoftware: true }, { gl });
    finish(look, viewOf());
  }
});

test('while it is built the reef holds little memory, and afterwards only its pictures and the jellyfish', async () => {
  const MB = 1e6;
  // Bytes to a pixel: 4 for a picture. The WebGL surface has 4 for what it shows, and 4 of colour and 4 of depth for each of
  // its four samples (assumed: the usual 4x smoothing). These are calculated, not measured.
  const bytes = (canvases) => canvases.all.reduce((sum, c) => sum + c.width * c.height * (c.contexts.webgl2 ? 36 : 4), 0);
  for (const [width, height, most, after] of [[2560, 1440, 65, 40], [3840, 2160, 95, 80]]) {
    const view = viewOf({ width, height });
    const { look, canvases, gl } = await openLook();
    let peak = 0;
    while (!look.ready()) {
      look.step(view);
      peak = Math.max(peak, bytes(canvases));
    }
    assert.ok(peak <= most * MB, `${width}x${height}: ${peak} bytes at most while building`);
    drawn(look, view);
    assert.ok(bytes(canvases) <= after * MB, `${width}x${height}: ${bytes(canvases)} bytes afterwards`);
    const kinds = [...gl.alive].map((o) => o.kind).sort();
    assert.deepEqual(kinds, ['Buffer', 'Buffer', 'Program', 'VertexArray'], 'one piece, the jellyfish, and the program');
    assert.equal(canvases.all.filter((c) => c.width > 0).length, 8, 'the surface, the backdrop and six ornaments');
  }
});

test('closing releases everything, whenever it comes, and may come twice', async () => {
  for (const steps of [0, 1, 2, 9, 14, 24, 1000]) {
    const { look, canvases, gl } = await openLook();
    const view = viewOf({ width: 2560, height: 1440 });
    for (let i = 0; i < steps && !look.ready(); i++) look.step(view);
    if (steps === 1000) drawn(look, view);
    look.close();
    look.close();
    assert.equal(canvases.pixels(), 0, `after ${steps} steps a canvas still has pixels`);
    assert.equal(gl.alive.size, 0, `after ${steps} steps: ${[...gl.alive].map((o) => o.kind)}`);
    assert.ok(gl.isContextLost());
    assert.equal(look.ready(), false);
  }
});

test('a new size of the glass: the finished reef is stretched until the size holds still, and is then drawn again', async () => {
  const first = viewOf({ width: 960, height: 600 });
  const { look, canvases, built } = await openLook();
  finish(look, first);
  const picture = drawn(look, first).marks[0].image;
  built.length = 0;
  for (let i = 1; i <= 40; i++) look.step(viewOf({ width: 960 + i, height: 600 }));
  assert.deepEqual(built, [], 'nothing is built while the window is being resized');
  const view = viewOf({ width: 1920, height: 900 });
  look.step(view);
  assert.ok(look.ready());
  const { marks } = drawn(look, view);
  assert.equal(marks[0].image, picture);
  near([marks[0].corner, marks[0].right, marks[0].down], [[0, 0], [1920, 0], [0, 900]], 1e-6);
  // An ornament stays on its place in the stretched backdrop: the pearl shell, 44% across.
  const shell = marks.slice(1).filter((m) => m.op === 'image').map(placementOf).find((p) => p.piece === 2);
  near(shell.foot, [1920 * 0.44, 900 * (0.96 - 38 * 0.00122)], 1e-6);

  let steps = 0;
  while (drawn(look, view).marks[0].image === picture) {
    assert.ok(look.ready(), 'the old reef stays until the new one is finished');
    look.step(view);
    steps += 1;
    assert.ok(steps < 100);
  }
  assert.deepEqual([built.length, new Set(built).size], [11, 11], 'all but the jellyfish, once each');
  assert.deepEqual([picture.width, picture.height], [0, 0], 'the old backdrop is released');
  assert.equal(canvases.all.filter((c) => c.width > 0).length, 8);
  built.length = 0;
  for (let i = 0; i < 20; i++) look.step(view);
  assert.deepEqual(built, [], 'a reef that is right is not built again');
});

test('a size that changes in the middle of building starts again without leaving pictures behind', async () => {
  const { look, canvases, built } = await openLook();
  for (let i = 0; i < 12; i++) look.step(viewOf({ width: 2560, height: 1440 }));
  const view = viewOf({ width: 1280, height: 720 });
  finish(look, view);
  assert.equal(drawn(look, view).marks[0].image.width, 1280);
  assert.equal(canvases.all.filter((c) => c.width > 0).length, 8);
  assert.equal(new Set(built).size, built.length, 'a piece that is already there is not built twice');
});

test('back at the finished size before the new one is built, the finished reef stays', async () => {
  const { look, canvases, built, gl } = await openLook();
  const view = viewOf();
  finish(look, view);
  for (let i = 0; canvases.all.length < 9; i++) {
    look.step(viewOf({ width: 1000 }));
    assert.ok(i < 100, 'the new backdrop is never begun');
  }
  look.step(viewOf({ width: 1000 }));
  built.length = 0;
  for (let i = 0; i < 9; i++) look.step(view);
  assert.deepEqual(built, []);
  assert.equal(canvases.all.filter((c) => c.width > 0).length, 8, 'the half-built one is released');
  assert.equal([...gl.alive].filter((o) => o.kind === 'VertexArray').length, 1, 'and so are its pieces');
  drawn(look, view);
});

test('a build that is given up while the window is resized again leaves no pieces behind', async () => {
  const { look, gl } = await openLook();
  finish(look, viewOf());
  const pieces1 = () => [...gl.alive].filter((o) => o.kind === 'VertexArray').length;
  for (let i = 0; i < 9; i++) look.step(viewOf({ width: 1000 }));
  assert.ok(pieces1() > 1, 'a build was under way');
  look.step(viewOf({ width: 1001 }));
  assert.equal(pieces1(), 1);
  look.step(viewOf());
  assert.equal(pieces1(), 1);
});

test('a size that keeps coming and going never counts as settled', async () => {
  const { look, built } = await openLook();
  finish(look, viewOf());
  built.length = 0;
  for (let i = 0; i < 60; i++) look.step(viewOf({ width: i % 2 ? 960 : 1000 }));
  assert.deepEqual(built, []);
  // Nor does one with a moment of night in between.
  for (let i = 0; i < 5; i++) look.step(viewOf({ width: 1000 }));
  look.step(viewOf({ width: 1000, night: true }));
  built.length = 0;
  look.step(viewOf({ width: 1000 }));
  assert.ok(look.ready());
  assert.deepEqual(built, []);
});

test('no step draws more than eight squares, also after builds that were interrupted', async () => {
  const { look, canvases, built } = await openLook();
  const squares = () => canvases.all.reduce((sum, c) => sum + c.marks.filter((m) => m.op === 'image').length, 0);
  const stepUntil = (view, done) => {
    for (let i = 0; !done(); i++) {
      const before = squares();
      look.step(view);
      assert.ok(squares() - before <= 8, `${squares() - before} squares in one step`);
      assert.ok(i < 100);
    }
  };
  // The first build stops with the crystal made, and the second with the arch, so the third finds both of them there.
  stepUntil(viewOf({ width: 1340, height: 650 }), () => built.at(-1) === 4);
  stepUntil(viewOf(), () => built.at(-1) === 0);
  stepUntil(viewOf({ width: 1840, height: 1100 }), look.ready);
});

test('a stretched backdrop covers the whole tank at any pixel ratio', async () => {
  const { look } = await openLook();
  const small = viewOf({ width: 241, height: 163, ratio: 1.25 });
  finish(look, small);
  const { marks } = drawn(look, small);
  near([marks[0].right[0], marks[0].down[1]], [Math.round(241 * 1.25), Math.round(163 * 1.25)], 1e-6, 'its own size');
  for (const view of [viewOf({ width: 2048, height: 1152, ratio: 1.25 }), viewOf({ width: 777, height: 333, ratio: 1.5 })]) {
    look.step(view);
    const { marks: stretched } = drawn(look, view);
    const edge = [Math.round(view.width * view.ratio), Math.round(view.height * view.ratio)];
    near([stretched[0].right[0], stretched[0].down[1]], edge, 1e-6);
    near(stretched.at(-1).right[0], edge[0], 1e-6, 'the sea grass, which the right-hand side of the glass cuts off');
  }
});

test('while the reef is stretched, each ornament keeps its own glow and bubbles', async () => {
  const { look } = await openLook();
  const wide = viewOf({ width: 960, height: 600 });
  finish(look, wide);
  const tall = viewOf({ width: 600, height: 960 });
  look.step(tall);
  const glowOf = (marks) => marks.find((m) => m.op === 'rect' && m.style.stops?.[0][1] === '#54ffef5d').style.outer;
  const [before, after] = [wide, tall].map((view) => glowOf(drawn(look, view).marks));
  near(after, { centre: [before.centre[0] * 600 / 960, before.centre[1] * 960 / 600],
    reach: [before.reach[0] * 600 / 960, before.reach[1] * 960 / 600] }, 1e-6);
});

test('day turning to night is not shown in the wrong light: the reef is not ready until its night is drawn', async () => {
  const { look } = await openLook();
  finish(look, viewOf());
  look.step(viewOf({ night: true }));
  assert.equal(look.ready(), false);
  finish(look, viewOf({ night: true }));
  const { marks } = drawn(look, viewOf({ night: true }));
  assert.ok(pieces(marks[0].image.marks).filter((p) => p.placement).every((p) => p.placement.night === 1));
});

test('whatever goes wrong with the graphics card throws, and still leaves nothing open', async () => {
  const cases = [
    ['a shader that does not compile', (gl) => { gl.options.fails = 'compile'; }, 0],
    ['a program that does not link', (gl) => { gl.options.fails = 'link'; }, 0],
    ...['Program', 'Shader'].map((kind) => [`no ${kind}`, (gl) => { gl.options.fails = kind; }, 0]),
    ...['Buffer', 'VertexArray'].map((kind) => [`no ${kind}`, (gl) => { gl.options.fails = kind; }, 3]),
    ['too little memory', (gl) => { gl.options.fails = 'memory'; }, 3],
    ['a lost context while building', (gl) => gl.lose(), 5],
    ['a lost context when it was ready', (gl) => gl.lose(), 1000],
  ];
  for (const [what, breakIt, after] of cases) {
    const { look, canvases, gl } = await openLook();
    for (let i = 0; i < after && !look.ready(); i++) look.step(viewOf());
    breakIt(gl);
    assert.throws(() => look.step(viewOf()), (error) => !error.unsupported, what);
    look.close();
    assert.deepEqual([canvases.pixels(), gl.alive.size], [0, 0], what);
  }
});

test('a graphics card lost in the middle of a step is noticed before the step ends', async () => {
  const { openMoonbell, buildPiece } = await load();
  const canvases = createCanvases();
  const look = openMoonbell({ createCanvas: canvases.create, buildPiece(index) {
    canvases.all[0].getContext('webgl2').lose();
    return buildPiece(index);
  } });
  look.step(viewOf()); // the shader
  assert.throws(() => look.step(viewOf()), /dropped/);
});

test('a graphics card lost between the step and the drawing is noticed in the same frame', async () => {
  const { look, gl } = await openLook();
  finish(look, viewOf());
  look.step(viewOf());
  gl.lose();
  assert.throws(() => drawn(look, viewOf()), /dropped/);
});

test('an error while the live jellyfish are drawn is noticed in the same frame, also when the card is not lost', async () => {
  const { look, gl } = await openLook();
  finish(look, viewOf());
  look.step(viewOf());
  gl.options.fails = 'memory';
  assert.throws(() => drawn(look, viewOf()), /error 1285/);
});

test('a picture whose memory the computer took back is never shown: the look fails instead', async () => {
  for (const which of ['backdrop', 'ornament']) {
    for (const how of ['told', 'asked']) {
      const { look } = await openLook();
      finish(look, viewOf());
      const images = drawn(look, viewOf()).marks.filter((m) => m.op === 'image').map((m) => m.image);
      const picture = which === 'backdrop' ? images[0] : images.at(-1);
      if (how === 'told') picture.lose(); // it may already be back, but empty
      else picture.gone = true; // the page has not been told yet
      assert.throws(() => drawn(look, viewOf()), /dropped/, `${which}, ${how}: drawing`);
      assert.throws(() => look.step(viewOf()), /dropped/, `${which}, ${how}: the next step`);
      look.close();
    }
  }
  // Lost while the frame is drawn, by the last thing that is drawn in it.
  const during = await openLook();
  finish(during.look, viewOf());
  const last = drawn(during.look, viewOf()).marks.at(-1).image;
  const { ctx } = drawn(during.look, viewOf());
  const losing = new Proxy(ctx, { set: (target, key, value) => Reflect.set(target, key, value), get(target, key) {
    if (key !== 'drawImage') return target[key];
    return (image, ...box) => {
      target.drawImage(image, ...box);
      if (image === last) last.gone = true;
    };
  } });
  assert.throws(() => during.look.backdrop(losing, viewOf()), /dropped/, 'at the end of a frame');
  assert.equal(last.gone, true);

  const { look, canvases } = await openLook();
  for (let i = 0; i < 9; i++) look.step(viewOf());
  canvases.all.at(-1).lose();
  assert.throws(() => finish(look, viewOf()), /dropped/, 'while it is built');
});

test('no room for a picture, or a smaller drawing buffer than asked for, throws', async () => {
  const { look, canvases } = await openLook({}, { no2d: true });
  assert.throws(() => finish(look, viewOf()), /no picture/);
  look.close();
  assert.equal(canvases.pixels(), 0);
  const small = await openLook({}, { gl: { smaller: true } });
  assert.throws(() => finish(small.look, viewOf()), /no room/);
});

// Where a drawn piece is on the tank: the box around its points, each moved as the shader in reef.js moves it.
function boxOf(mark, { vertices }, FLOATS_PER_VERTEX, isJelly) {
  const { yaw, tilt, phase, foot, across, up } = placementOf(mark);
  const box = { left: Infinity, right: -Infinity, top: Infinity, bottom: -Infinity };
  for (let k = 0; k < vertices.length; k += FLOATS_PER_VERTEX) {
    let [x, y, z] = vertices.subarray(k, k + 3);
    if (isJelly) {
      const [x0, z0, trail] = [x, z, Math.max(-y, 0)];
      const t = Math.min(1, Math.max(0, (y + 0.9) / 0.94));
      const squeeze = (0.5 - 0.5 * Math.cos(phase - 0.27 * y)) * t * t * (3 - 2 * t);
      const rim = 1 - 0.17 * squeeze;
      y += 0.106 * squeeze * (y + 0.5);
      x = x0 * rim + trail * (0.146 * Math.sin(1.58 * trail - phase * 0.8 + z0) + 0.07 * Math.cos(3.5 * trail - phase));
      z = z0 * rim + 0.078 * trail * Math.cos(trail * 2 - phase * 0.96 + x0);
    }
    const far = Math.cos(yaw) * z - Math.sin(yaw) * x;
    const [u, v] = [Math.cos(yaw) * x + Math.sin(yaw) * z, Math.cos(tilt) * y - Math.sin(tilt) * far];
    const [px, py] = [0, 1].map((axis) => foot[axis] + across[axis] * u + up[axis] * v);
    box.left = Math.min(box.left, px);
    box.right = Math.max(box.right, px);
    box.top = Math.min(box.top, py);
    box.bottom = Math.max(box.bottom, py);
  }
  return box;
}

test('the empty tank\'s text has room of its own, clear of every jellyfish and every ornament, at each size', async () => {
  const { FLOATS_PER_VERTEX, buildPiece } = await load();
  const { drawTank } = await import(path.resolve(MOONBELL, '../../draw.js'));
  const shapeOf = (piece) => {
    if (!shapes.has(piece)) shapes.set(piece, buildPiece(piece));
    return shapes.get(piece);
  };
  const JELLY = 6; // its place in reef-mesh.js, and those of the coral, the shell and the chest, which are below the text
  const BELOW = [1, 2, 3];
  // Some are a window of 960x600 pixels on a display that is scaled to 125, 150 and 200%. The last three, down to the
  // smallest window there is, are too small for text that is clear of all: it is clear of what stands below it.
  for (const [width, height, small] of [[960, 600], [1340, 650], [2560, 1440], [3840, 2160], [800, 500], [768, 480], [640, 400], [480, 300],
    [320, 200, true], [256, 160, true], [240, 160, true]]) {
    const { look } = await openLook();
    const view = (time) => viewOf({ width, height, time });
    finish(look, view(0));
    const { ctx, marks } = drawn(look, view(0));
    marks.length = 0;
    drawTank(ctx, { ...view(0), residents: [] }, { backdrop() {}, message: look.message });
    const [title, hint] = marks;
    assert.deepEqual([title.op, hint.op, marks.length], ['text', 'text', 2]);
    const text = { left: width / 2 - Math.max(title.room, hint.room) / 2, right: width / 2 + Math.max(title.room, hint.room) / 2,
      top: title.place[1] - title.height / 2, bottom: hint.place[1] + hint.height / 2 };
    // The longer line takes 28.1 times its height in Windows' own font. A little narrower does not show.
    if (!small) assert.ok(hint.room >= hint.height * 28.1 * 0.8, `${width}x${height}: ${hint.room} for text ${hint.height} tall`);
    // The jellyfish drift for good: ten minutes, at moments that no beat of theirs shares.
    for (let time = 0; time < 600; time += 13.7) {
      const pieces = drawn(look, view(time)).marks.filter((m) => m.op === 'image').slice(1);
      assert.equal(pieces.length, 9, 'three jellyfish and six ornaments');
      const boxes = pieces.map((mark) => [placementOf(mark).piece, mark]).filter(([piece]) => (small ? BELOW.includes(piece) : piece === JELLY || time === 0))
        .map(([piece, mark]) => [piece, boxOf(mark, shapeOf(piece), FLOATS_PER_VERTEX, piece === JELLY)]);
      for (const [piece, box] of boxes) {
        const clear = box.bottom < text.top || box.top > text.bottom || box.right < text.left || box.left > text.right;
        assert.ok(clear, `${width}x${height} at ${time} s: piece ${piece} ${JSON.stringify(box)} meets the text ${JSON.stringify(text)}`);
      }
    }
  }
});

test('the reef is the same behind an empty tank and behind fish', async () => {
  const { look } = await openLook();
  finish(look, viewOf());
  const count = (residents) => drawn(look, viewOf({ residents })).marks.length;
  assert.equal(count([]), count([{ item: 6291, q: 1 }]));
});

// --- The look for a page that never has fish, as the screensaver's other displays are (docs/design/owner-forks.md, "One tank
// across both monitors, as an option"): the same reef, without the one creature in it.

// A frame in short, for a comparison: pictures by the piece they show, where it stands and in what light.
const inShort = (marks) => marks.map(({ image, shown, ...mark }) => (image ? { ...mark, ...placementOf({ image, shown, ...mark }) } : mark));

test('for a page of scenery only, the reef is the same but for the jellyfish, which could be taken for a fish of the player\'s', async () => {
  for (const [width, height, ratio, night, time] of [[960, 600, 1, true, 0], [2560, 1440, 1.25, true, 7.3], [1340, 650, 2, false, 4000]]) {
    const view = viewOf({ width: width / ratio, height: height / ratio, ratio, night, time, waterOnly: true });
    const where = `${width}x${height} at ${ratio}, night ${night}`;
    const [whole, quiet] = [await openLook(), await openLook({ sceneryOnly: true })];
    for (const { look } of [whole, quiet]) finish(look, view);
    for (let i = 0; i < 3; i++) quiet.look.step(view); // however long it runs
    const [{ marks }, { ctx, marks: ours }] = [drawn(whole.look, view), drawn(quiet.look, view)];
    assert.deepEqual(marks.slice(1, 7).filter((m) => m.op === 'image').map((m) => placementOf(m).piece), [6, 6, 6], 'the jellyfish come after the backdrop');
    const [backdrop, theirs] = [ours, marks].map(([{ image, ...mark }]) => [mark, inShort(image.marks)]);
    assert.deepEqual(backdrop, theirs, `${where}: the backdrop`);
    assert.deepEqual(inShort(ours.slice(1)), inShort(marks.slice(7)), where);
    assert.deepEqual([ctx.depth, ctx.globalAlpha, ctx.filter], [0, 1, 'none']);
  }
});

// The WebGL contexts that are still open, and the canvases that hold pixels.
const surfacesOf = ({ all }) => all.filter((c) => c.contexts.webgl2 && !c.contexts.webgl2.isContextLost()).length;
const heldBy = ({ all }) => all.filter((c) => c.width * c.height > 0);

test('for a page of scenery only, the reef gives its graphics surface back once its pictures are done, and takes one again for new ones', async () => {
  const { look, canvases, built } = await openLook({ sceneryOnly: true });
  const view = viewOf({ width: 2560, height: 1440, night: true, waterOnly: true });
  finish(look, view);
  assert.deepEqual([surfacesOf(canvases), heldBy(canvases).length], [0, 7], 'in the same step, for a page that is hidden now has no next one: the backdrop and six ornaments');
  assert.ok(canvases.pixels() * 4 <= 20e6, `${canvases.pixels() * 4} bytes`);
  assert.equal(built.includes(6), false, 'no jellyfish is built');
  const { marks } = drawn(look, view);
  for (let i = 0; i < 9; i++) look.step(view);
  assert.ok(look.ready() && look.settled());
  assert.equal(canvases.all.length, 8, 'and nothing is opened again');

  // The window gets another size, as one may that opens on a display with another scale.
  const other = { ...view, width: 2048, height: 1152 };
  built.length = 0;
  let steps = 0;
  do {
    look.step(other);
    assert.ok(look.ready(), 'the old reef stays meanwhile');
    drawn(look, other);
    steps += 1;
    assert.ok(steps < 100);
  } while (!look.settled());
  assert.equal(surfacesOf(canvases), 0);
  assert.deepEqual(built.toSorted((a, b) => a - b), [0, 1, 2, 3, 4, 5, 7, 8, 9, 10, 11]);
  assert.deepEqual([heldBy(canvases).length, marks[0].image.width, drawn(look, other).marks[0].image.width], [7, 0, 2048]);

  // A size that changes back before the new pictures are done leaves nothing open either.
  for (let i = 0; surfacesOf(canvases) === 0; i++) {
    look.step(view);
    assert.ok(i < 100);
  }
  look.step(view);
  look.step(other);
  assert.deepEqual([surfacesOf(canvases), heldBy(canvases).length, look.settled()], [0, 7, true]);
  drawn(look, other);
});

test('for a page of scenery only, the step that draws the last of the reef also gives the surface back, at any size', async () => {
  // At 2560x1080 the last square of all is the eighth in its step. The largest is no display's: there the last ornament alone
  // has more than eight.
  for (const [width, height] of [[2560, 1080], [2560, 1440], [1920, 1080], [960, 600], [20000, 20000]]) {
    const { look, canvases } = await openLook({ sceneryOnly: true });
    const view = viewOf({ width, height, night: true, waterOnly: true });
    const squares = () => canvases.all.reduce((sum, c) => sum + c.marks.filter((m) => m.op === 'image').length, 0);
    const perStep = [];
    while (!look.ready()) {
      const before = squares();
      look.step(view);
      perStep.push(squares() - before);
      assert.ok(perStep.length < 1000);
    }
    assert.ok(perStep.at(-1) > 0 && perStep.every((n) => n <= 8), `${width}x${height}: ${perStep}`);
    assert.equal(surfacesOf(canvases), 0);
  }
});

test('for a page of scenery only, a card that is lost while the reef is drawn, or refused for the next one, throws; one lost in between does not matter', async () => {
  const view = viewOf({ night: true, waterOnly: true });
  const other = { ...view, width: 1280, height: 720 };
  const options = {}; // of the graphics card, from now on
  const open = async () => {
    Object.assign(options, { caveat: false });
    const { look, canvases, gl } = await openLook({ sceneryOnly: true }, { gl: options });
    return { look, canvases, gl, finished: () => finish(look, view) };
  };
  const nothingLeft = ({ look, canvases }) => { look.close(); look.close(); return [canvases.pixels(), surfacesOf(canvases)]; };

  const building = await open();
  for (let i = 0; i < 5; i++) building.look.step(view);
  building.gl.lose();
  assert.throws(() => building.look.step(view), (error) => /dropped/.test(error.message) && !error.unsupported);
  assert.deepEqual(nothingLeft(building), [0, 0]);

  const between = await open();
  between.finished();
  between.gl.lose(); // it was given back
  between.look.step(view);
  assert.equal(drawn(between.look, view).marks[0].op, 'image');
  assert.deepEqual(nothingLeft(between), [0, 0]);

  const refused = await open();
  refused.finished();
  options.caveat = true;
  assert.throws(() => { for (let i = 0; i < 100; i++) refused.look.step(other); }, (error) => error.unsupported === true);
  assert.deepEqual(nothingLeft(refused), [0, 0]);

  const again = await open();
  again.finished();
  for (let i = 0; surfacesOf(again.canvases) === 0; i++) {
    again.look.step(other);
    assert.ok(i < 100, 'no new pictures are begun');
  }
  again.look.step(other);
  again.canvases.all.findLast((c) => c.contexts.webgl2).getContext('webgl2').lose();
  assert.throws(() => again.look.step(other), /dropped/);
  assert.deepEqual(nothingLeft(again), [0, 0]);

  for (const which of [0, -1]) {
    const taken = await open();
    taken.finished();
    drawn(taken.look, view).marks.filter((m) => m.op === 'image').at(which).image.lose();
    assert.throws(() => drawn(taken.look, view), /dropped/, 'a picture whose memory was taken back');
    assert.throws(() => taken.look.step(view), /dropped/);
    assert.deepEqual(nothingLeft(taken), [0, 0]);
  }
});
