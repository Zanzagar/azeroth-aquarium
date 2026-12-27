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
  const given = []; // the layers that came with each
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
      return { name: 'stand-in', message: look.message, step: (view) => run('step', view), ready: () => look.isReady !== false, settled: () => look.isSettled !== false,
        backdrop: (c, view) => run('backdrop', c, view), ...(look.fish && { fish: (c, view) => run('fish', c, view) }), ...(look.poses && { poses: look.poses }),
        close: () => run('close') };
    },
    // As the tank page's drawing will: its own water and fish, unless a look brings them.
    drawFrame(c, frame, layers = {}) {
      frames.push(frame);
      given.push(layers);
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
  return { paint, painter, canvas, ctx, look, log, frames, given };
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

test('a look that is held gets ready behind the 2D tank, and is drawn in the first frame that does not hold it', async () => {
  const poses = Float64Array.of(1, 0.5);
  const { painter, ctx, log, look } = await paintWith({ isReady: false, poses: () => poses });
  const held = (isHeld) => {
    log.length = 0;
    return [painter.paint(ctx, SCENE, true, isHeld), painter.isReady(), painter.fallback(), ...log];
  };
  assert.equal(painter.isReady(), false, 'before the first frame');
  assert.deepEqual(held(true), [false, false, 'loading', 'open', 'step', 'water', 'sprites', 'banner']);
  look.isReady = true;
  assert.deepEqual(held(true), [false, true, 'loading', 'step', 'water', 'sprites', 'banner']);
  assert.equal(painter.poses(), null, 'nobody saw the fish so');
  look.isSettled = false;
  assert.equal(held(true)[1], false, 'something is still to come');
  look.isSettled = true;
  assert.deepEqual(held(false), [true, true, null, 'step', 'backdrop', 'sprites', 'banner']);
  assert.equal(painter.poses(), poses);
  painter.paint(ctx, SCENE, false);
  assert.deepEqual([painter.isReady(), painter.poses()], [false, null], 'switched off');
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

test('the tank\'s drawing hears where the look has room for the empty tank\'s text', async () => {
  const message = { at: 0.6, width: 0.5 };
  const { paint, given } = await paintWith({ message });
  paint();
  assert.equal(given.at(-1).message, message);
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

test('a look that gives up because it is too slow is told apart too, and stays away until it is chosen again', async () => {
  const { paint, painter, look } = await paintWith({ step() { throw Object.assign(new Error('late'), { slow: true }); } });
  assert.deepEqual(paint(), [false, 'slow', 'open', 'step', 'close', 'water', 'sprites', 'banner']);
  assert.deepEqual(paint(), [false, 'slow', 'water', 'sprites', 'banner']);
  look.step = undefined;
  painter.retry();
  assert.equal(paint()[0], true);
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

test('after a failure, choosing the look again tries it again; while it loads or draws, that starts nothing over', async () => {
  for (const reason of ['failed', 'unsupported']) {
    const { paint, painter, look } = await paintWith({ open() { throw Object.assign(new Error('no'), { unsupported: reason === 'unsupported' }); } });
    assert.equal(paint()[1], reason);
    assert.equal(paint().includes('open'), false);
    painter.retry();
    assert.deepEqual(paint(), [false, reason, 'open', 'water', 'sprites', 'banner'], 'it may well fail again');
    look.open = undefined;
    painter.retry();
    assert.deepEqual(paint(), [true, null, 'open', 'step', 'backdrop', 'sprites', 'banner']);
  }
  const { paint, painter, look } = await paintWith({ isReady: false });
  paint();
  painter.retry();
  assert.deepEqual(paint(), [false, 'loading', 'step', 'water', 'sprites', 'banner']);
  look.isReady = true;
  paint();
  painter.retry();
  assert.deepEqual(paint(), [true, null, 'step', 'backdrop', 'sprites', 'banner']);
});

test('closed, the painter forgets a failure too: the next frame opens the look anew', async () => {
  const { paint, painter, look } = await paintWith({ step() { throw new Error('lost'); } });
  assert.equal(paint()[1], 'failed');
  painter.close();
  assert.equal(painter.fallback(), null);
  look.step = undefined;
  assert.deepEqual(paint(), [true, null, 'open', 'step', 'backdrop', 'sprites', 'banner']);
});

// The painter as the tank page uses it: the Moonbell look, on stand-in canvases with small shapes, and the page's own
// drawTank. What the pieces look like does not matter here.
async function moonbellTank() {
  const { createPainter } = await load();
  const { openMoonbell } = await import(path.resolve(__dirname, '../../src/renderer/look/moonbell/index.js'));
  const { drawTank } = await import(path.resolve(__dirname, '../../src/renderer/draw.js'));
  const canvases = createCanvases();
  const speck = () => ({ vertices: new Float32Array(30), indices: new Uint32Array(3) });
  const painter = createPainter({ openLook: () => openMoonbell({ createCanvas: canvases.create, buildPiece: speck }), drawFrame: drawTank });
  const tank = createCanvases().create(960, 540);
  const ctx = tank.getContext('2d');
  ctx.setTransform(1.5, 0, 0, 1.5, 0, 0);
  // One frame: whether the look drew it, and its marks in short. A water is the 2D tank's, from the top to the bottom.
  const paint = (more = {}) => {
    tank.marks.length = 0;
    const shown = painter.paint(ctx, { ...SCENE, ...more });
    const images = tank.marks.filter((m) => m.op === 'image').length;
    return { shown, reef: images > 0, water: tank.marks[0].op === 'rect' && tank.marks[0].style.kind === 'linear',
      texts: tank.marks.filter((m) => m.op === 'text').map((m) => m.text), last: tank.marks.at(-1), marks: [...tank.marks] };
  };
  return { painter, paint, canvases };
}

test('with the Moonbell look and the real drawing: 2D while it loads, then the reef, and 2D again in the frame the card is lost', async () => {
  const { painter, paint, canvases } = await moonbellTank();
  const G = { residents: [], positions: [] };
  let frames = 0;
  for (let now = paint(G); !now.shown; now = paint(G)) {
    assert.deepEqual([painter.fallback(), now.water, now.reef], ['loading', true, false], 'the 2D tank');
    frames += 1;
    assert.ok(frames < 60);
  }
  assert.ok(frames > 12);
  const reef = paint(G);
  // What the painter reports has to be what is on the canvas: a drawing that ignored the look would still show 2D water.
  assert.deepEqual([reef.shown, painter.fallback(), reef.water, reef.reef], [true, null, false, true]);
  assert.deepEqual(reef.texts, ['No fish in your tank yet', 'Catch fish in World of Warcraft: Forever, then /reload or log out.', 'Saved']);
  assert.equal(reef.last.text, 'Saved', 'the banner is on top');
  canvases.all[0].getContext('webgl2').lose();
  const lost = paint(G);
  assert.deepEqual([lost.shown, painter.fallback(), lost.water, lost.reef], [false, 'failed', true, false]);
  assert.deepEqual(lost.texts, reef.texts, 'with its text and its banner');
  assert.equal(canvases.pixels(), 0, 'nothing of the reef is kept');
});

test('the player\'s fish: as sprites in the 2D tank until all of them are ready, then in one picture in front of the reef, under the banner', async () => {
  const { painter, paint, canvases } = await moonbellTank();
  const fish = { residents: [{ item: 6291, archetype: 'smallfish', q: 1 }, { item: 6358, archetype: 'shark', q: 4 }], positions: Float64Array.of(0.3, 0.5, 0.2, 1, 0.7, 0.4, 0.6, -1) };
  const { fishColors } = await import(path.resolve(__dirname, '../../src/renderer/palette.js'));
  const bodies = [fishColors(4, false).body, fishColors(1, false).body];
  const sprites = (marks) => [...new Set(marks.map((m) => m.style).filter((style) => bodies.includes(style)))];
  let now = paint(fish);
  for (let frames = 0; !now.shown; now = paint(fish)) {
    assert.deepEqual([now.water, now.reef, sprites(now.marks)], [true, false, bodies], 'the whole tank in 2D');
    frames += 1;
    assert.ok(painter.fallback() === 'loading' && frames < 60, painter.fallback());
  }
  assert.deepEqual([now.water, now.reef, sprites(now.marks), now.texts], [false, true, [], ['Saved']]);
  const [picture, banner] = now.marks.slice(-2);
  assert.equal(banner.op, 'text');
  assert.deepEqual([picture.op, picture.image.width, picture.shown.draws.length], ['image', 960, 3], 'two fish, and the rim of the better one');
  // A card that drops only the fish takes the reef with it.
  canvases.all.findLast((c) => c.contexts.webgl2).getContext('webgl2').lose();
  const lost = paint(fish);
  assert.deepEqual([lost.shown, painter.fallback(), lost.water, sprites(lost.marks), canvases.pixels()], [false, 'failed', true, bodies, 0]);
});
