'use strict';
// The painter (src/renderer/look/painter.js): one look on the tank's canvas, and the 2D tank whenever that look is not
// there yet, cannot run here, or fails. Evidence: WSL-verified logic with stand-in looks.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { G2 } = require('../helpers/golden.js');

const load = () => import(path.resolve(__dirname, '../../src/renderer/look/painter.js'));

const SCENE = { width: 640, height: 360, ratio: 1.5, night: false, time: 1, residents: G2.payload.residents,
  positions: new Float64Array(8), banner: { text: 'Saved', tone: 'info' } };

// A painter over a stand-in look. log holds what happened, in order; look says how the look behaves.
async function paintWith(look = {}) {
  const { createPainter } = await load();
  const log = [];
  const frames = []; // as the tank page's drawing gets them
  const canvas = createCanvases().create(960, 540);
  const ctx = canvas.getContext('2d');
  ctx.setTransform(1.5, 0, 0, 1.5, 0, 0);
  const run = (name, ...args) => {
    log.push(name);
    return look[name]?.(...args);
  };
  const painter = createPainter({
    openLook() {
      run('open');
      return { name: 'stand-in', step: (view) => run('step', view), ready: () => look.isReady !== false,
        backdrop: (c, view) => run('backdrop', c, view), ...(look.fish && { fish: (c, view) => run('fish', c, view) }),
        close: () => run('close') };
    },
    // As the tank page's drawing will: its own water and fish, unless a look brings them.
    drawFrame(c, frame, layers = {}) {
      frames.push(frame);
      c.save();
      c.fillRect(0, 0, frame.width, frame.height);
      if (layers.backdrop) layers.backdrop();
      else log.push('water');
      if (frame.waterOnly) log.push('no fish');
      else if (frame.residents.length === 0) log.push('empty text');
      else if (layers.fish) layers.fish();
      else log.push('sprites');
      if (frame.banner) log.push('banner');
      c.restore();
    },
  });
  const paint = (frame = SCENE, on = true) => {
    log.length = 0;
    const shown = painter.paint(ctx, frame, on);
    return [shown, painter.fallback(), ...log];
  };
  return { paint, painter, canvas, ctx, look, log, frames };
}

test('a look that is ready draws the backdrop, with the tank\'s sprites and banner in front of it', async () => {
  const views = [];
  const { paint } = await paintWith({ step: (view) => views.push(view), backdrop: (c, view) => views.push(view) });
  assert.deepEqual(paint(), [true, null, 'open', 'step', 'backdrop', 'sprites', 'banner']);
  assert.deepEqual(paint(), [true, null, 'step', 'backdrop', 'sprites', 'banner'], 'opened once, one step a frame');
  assert.ok(views.length === 4 && views.every((view) => view === SCENE), 'the look sees the frame itself');
});

test('a look that is still loading shows the 2D tank meanwhile, and does not count as failed', async () => {
  const { paint, look } = await paintWith({ isReady: false });
  assert.deepEqual(paint(), [false, 'loading', 'open', 'step', 'water', 'sprites', 'banner']);
  for (let i = 0; i < 100; i++) paint();
  assert.deepEqual(paint(), [false, 'loading', 'step', 'water', 'sprites', 'banner']);
  look.isReady = true;
  assert.deepEqual(paint(), [true, null, 'step', 'backdrop', 'sprites', 'banner']);
});

test('an empty tank and a page without fish get the look too', async () => {
  const { paint } = await paintWith();
  assert.deepEqual(paint({ ...SCENE, residents: [] }), [true, null, 'open', 'step', 'backdrop', 'empty text', 'banner']);
  assert.deepEqual(paint({ ...SCENE, residents: [], waterOnly: true, banner: null }), [true, null, 'step', 'backdrop', 'no fish']);
});

test('a look that brings its own fish draws them in place of the sprites', async () => {
  const { paint } = await paintWith({ fish: () => {} });
  assert.deepEqual(paint(), [true, null, 'open', 'step', 'backdrop', 'fish', 'banner']);
});

test('an error anywhere draws the same frame in 2D, and the look is not tried again until it is turned off and on', async () => {
  const fail = () => { throw new Error('the graphics card is gone'); };
  for (const where of ['open', 'step', 'backdrop', 'fish']) {
    const { paint, look, frames } = await paintWith({ fish: () => {}, [where]: fail });
    const [shown, reason, ...log] = paint();
    assert.deepEqual([shown, reason], [false, 'failed'], where);
    assert.equal(frames.at(-1), SCENE, `${where}: the 2D tank gets the same frame, with its fish and their places`);
    assert.deepEqual(log.slice(-3), ['water', 'sprites', 'banner'], where);
    assert.equal(log.includes('close'), where !== 'open', `${where}: closed when it was open`);
    assert.deepEqual(paint(), [false, 'failed', 'water', 'sprites', 'banner'], `${where}: not tried again`);
    assert.deepEqual(paint(SCENE, false), [false, null, 'water', 'sprites', 'banner'], `${where}: turned off`);
    look[where] = undefined;
    if (where === 'fish') look.fish = () => {};
    assert.equal(paint()[0], true, `${where}: turned on again`);
  }
});

test('an error after half a frame leaves nothing of it on the canvas, and no setting behind', async () => {
  const { paint, canvas, ctx } = await paintWith({ backdrop(c) {
    c.save();
    c.scale(3, 3);
    c.globalAlpha = 0.2;
    c.filter = 'blur(2px)';
    c.fillRect(0, 0, 10, 10);
    throw new Error('lost');
  } });
  paint();
  assert.equal(canvas.marks.length, 1, 'only the 2D frame');
  assert.deepEqual([canvas.marks[0].box, canvas.marks[0].alpha, canvas.marks[0].filter], [[0, 960, 0, 540], 1, 'none']);
  assert.equal(ctx.depth, 0);
  assert.deepEqual(ctx.getTransform(), { a: 1.5, b: 0, c: 0, d: 1.5, e: 0, f: 0 });
});

test('a computer that cannot run the look is told apart from one where it failed', async () => {
  const { paint } = await paintWith({ open() { throw Object.assign(new Error('no graphics card'), { unsupported: true }); } });
  assert.deepEqual(paint(), [false, 'unsupported', 'open', 'water', 'sprites', 'banner']);
  assert.deepEqual(paint(), [false, 'unsupported', 'water', 'sprites', 'banner']);
});

test('an error while closing changes nothing: 2D goes on', async () => {
  const { paint, painter } = await paintWith({ close() { throw new Error('already gone'); }, backdrop() { throw new Error('lost'); } });
  assert.deepEqual(paint().slice(0, 2), [false, 'failed']);
  const other = await paintWith({ close() { throw new Error('already gone'); } });
  other.paint();
  assert.deepEqual(other.paint(SCENE, false), [false, null, 'close', 'water', 'sprites', 'banner']);
  painter.close();
});

test('turned off it draws plain 2D, opens nothing and closes what was open, once', async () => {
  const { paint, painter, log } = await paintWith();
  assert.deepEqual(paint(SCENE, false), [false, null, 'water', 'sprites', 'banner']);
  paint();
  assert.deepEqual(paint(SCENE, false), [false, null, 'close', 'water', 'sprites', 'banner']);
  paint();
  log.length = 0;
  painter.close();
  painter.close();
  assert.deepEqual(log, ['close']);
});

test('a window without a size builds nothing, and is not a failure', async () => {
  const { paint } = await paintWith();
  assert.deepEqual(paint({ ...SCENE, width: 0 }), [false, null, 'water', 'sprites', 'banner']);
  assert.deepEqual(paint({ ...SCENE, height: 0 }), [false, null, 'water', 'sprites', 'banner']);
  assert.equal(paint()[0], true);
});

test('an error in the 2D tank itself is not hidden', async () => {
  const { createPainter } = await load();
  const painter = createPainter({ openLook: () => { throw new Error('no'); }, drawFrame() { throw new Error('2D is broken'); } });
  const ctx = createCanvases().create().getContext('2d');
  assert.throws(() => painter.paint(ctx, SCENE), /2D is broken/);
});

test('with the Moonbell look: 2D while it loads, then the reef, and 2D again in the frame the card is lost', async () => {
  const { createPainter } = await load();
  const { openMoonbell } = await import(path.resolve(__dirname, '../../src/renderer/look/moonbell/index.js'));
  const { drawTank } = await import(path.resolve(__dirname, '../../src/renderer/draw.js'));
  const canvases = createCanvases();
  // Small shapes: where the pieces are matters here, not what they look like.
  const speck = () => ({ vertices: new Float32Array(30), indices: new Uint32Array(3) });
  const painter = createPainter({ openLook: () => openMoonbell({ createCanvas: canvases.create, buildPiece: speck }),
    drawFrame: (c, frame, layers) => (layers ? layers.backdrop() : drawTank(c, { ...frame, residents: [], waterOnly: true, banner: null })) });
  const tank = createCanvases().create(960, 540);
  const paint = () => {
    tank.marks.length = 0;
    return painter.paint(tank.getContext('2d'), { ...SCENE, residents: [] });
  };
  let frames = 0;
  while (!paint()) {
    assert.equal(painter.fallback(), 'loading');
    assert.ok(tank.marks.length > 0 && tank.marks.every((m) => m.op !== 'image'), 'the 2D water');
    frames += 1;
    assert.ok(frames < 60);
  }
  assert.ok(frames > 12);
  assert.ok(tank.marks.some((m) => m.op === 'image'), 'the reef');
  canvases.all[0].getContext('webgl2').lose();
  assert.equal(paint(), false);
  assert.equal(painter.fallback(), 'failed');
  assert.ok(tank.marks.length > 0 && tank.marks.every((m) => m.op !== 'image'), 'the 2D water again');
  assert.equal(canvases.pixels(), 0, 'nothing of the reef is kept');
});
