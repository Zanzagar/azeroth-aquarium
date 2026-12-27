'use strict';
// The tank page's art (src/renderer/draw.js; asap-plan.md section 3.3): procedural Canvas 2D sprites, one per body of
// Data/Visuals.lua, in Blizzard's palette, against a recording mock context (helpers/mock-canvas.js). Evidence:
// WSL-verified drawing commands; how they look on screen is seen only in slice 3's headless page and the owner's PC.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { createMockContext } = require('../helpers/mock-canvas.js');

const COMPANION = path.resolve(__dirname, '..', '..');
const DRAW_JS = path.join(COMPANION, 'src', 'renderer', 'draw.js');
const loadDraw = () => import(DRAW_JS);
const loadPalette = () => import(path.join(COMPANION, 'src', 'renderer', 'palette.js'));

// The nine bodies of Data/Visuals.lua (asap-plan.md section 3.3), written out here.
const BODIES = ['smallfish', 'frenzy', 'piranha', 'lionfish', 'shark', 'hammerhead', 'manaray', 'seasnake', 'crab'];
const W = 640;
const H = 400;

// The in-game sprite's box (AzerothAquarium/UI/TankWindow.lua:227-231): side floor(min(w, h) * (0.10 + 0.06 * (1 - z))),
// centred at (x * w, y * h) from the bottom-left (the canvas counts y from the top). Sized by depth alone, as the brief
// and asap-plan.md section 3.3 say: TankWindow gives every sprite the same box, whatever its body.
function expectedBox(x, y, z) {
  const side = Math.floor(Math.min(W, H) * (0.10 + 0.06 * (1 - z)));
  const cx = x * W;
  const cy = H - y * H;
  return { cx, cy, side, box: [cx - side / 2, cy - side / 2, cx + side / 2, cy + side / 2] };
}

const union = (inks) => inks.reduce((u, { box }) => [Math.min(u[0], box[0]), Math.min(u[1], box[1]),
  Math.max(u[2], box[2]), Math.max(u[3], box[3])], [Infinity, Infinity, -Infinity, -Infinity]);

async function inksOf(fish, night = false) {
  const { drawFish } = await loadDraw();
  const { ctx, record } = createMockContext({ width: W, height: H });
  drawFish(ctx, fish, W, H, night);
  return record;
}

test('draw.js has a body for exactly the archetypes of the addon\'s Data/Visuals.lua', async () => {
  const visuals = fs.readFileSync(path.resolve(COMPANION, '..', 'AzerothAquarium', 'Data', 'Visuals.lua'), 'utf8');
  const block = /Visuals\.ARCHETYPES = \{([\s\S]*?)\n\}/.exec(visuals)[1];
  const names = [...block.matchAll(/^ {2}(\w+) = \{/gm)].map((m) => m[1]);
  assert.deepEqual([...names].sort(), [...BODIES].sort());
  const { ARCHETYPES } = await loadDraw();
  assert.deepEqual([...ARCHETYPES].sort(), [...BODIES].sort());
});

test('every body, and the generic one, stays inside its box and fills most of it, at any depth, facing either way', async () => {
  for (const archetype of [...BODIES, null]) {
    for (const z of [0, 0.37, 1]) {
      for (const facing of [1, -1]) {
        for (const scale of [0.8, 1.5]) {
          const fish = { archetype, q: 3, scale, x: 0.5, y: 0.5, z, facing };
          const { inks } = await inksOf(fish);
          const { side, box } = expectedBox(0.5, 0.5, z);
          const where = `${archetype} z ${z} facing ${facing} scale ${scale}`;
          assert.ok(inks.length > 0, `${where}: drew nothing`);
          for (const ink of inks) {
            assert.ok(ink.box[0] >= box[0] - 1e-9 && ink.box[1] >= box[1] - 1e-9 && ink.box[2] <= box[2] + 1e-9
              && ink.box[3] <= box[3] + 1e-9, `${where}: ${ink.op} ${ink.box} is outside ${box}`);
          }
          const u = union(inks);
          assert.ok(u[2] - u[0] >= 0.6 * side, `${where}: ${u[2] - u[0]} wide in a ${side} box`);
        }
      }
    }
  }
});

test('a body\'s Visuals scale leaves its box alone: TankWindow sizes every sprite by depth only', async () => {
  for (const archetype of ['shark', 'smallfish', null]) {
    const fish = { archetype, q: 1, x: 0.4, y: 0.6, z: 0.3, facing: 1 };
    const plain = (await inksOf(fish)).inks;
    for (const scale of [0.5, 0.8, 1.5, 3]) assert.deepEqual((await inksOf({ ...fish, scale })).inks, plain, `${archetype} at ${scale}`);
  }
});

test('each body has its own silhouette', async () => {
  const shapes = new Map();
  for (const archetype of [...BODIES, null]) {
    const { inks } = await inksOf({ archetype, q: 1, scale: 1, x: 0.5, y: 0.5, z: 0.5, facing: 1 });
    const shape = JSON.stringify(inks.map((i) => [i.op, i.box.map((v) => v.toFixed(3))]));
    assert.ok(!shapes.has(shape), `${archetype} draws the same as ${shapes.get(shape)}`);
    shapes.set(shape, archetype);
  }
});

test('a fish facing left is the mirror image of the same fish facing right', async () => {
  for (const archetype of [...BODIES, null]) {
    const fish = { archetype, q: 2, scale: 1, x: 0.3, y: 0.7, z: 0.2, facing: 1 };
    const right = (await inksOf(fish)).inks;
    const left = (await inksOf({ ...fish, facing: -1 })).inks;
    const cx = 0.3 * W;
    const mirrored = right.map((i) => [i.op, (2 * cx - i.box[2]).toFixed(6), i.box[1].toFixed(6), (2 * cx - i.box[0]).toFixed(6),
      i.box[3].toFixed(6)]);
    assert.deepEqual(left.map((i) => [i.op, ...i.box.map((v) => v.toFixed(6))]), mirrored, archetype);
  }
});

// The full scene used by the colour tests: every body at every quality, the banner, day and night.
function busyScene(night) {
  const residents = [];
  const positions = [];
  [...BODIES, null].forEach((archetype, i) => {
    for (let q = 0; q <= 5; q += 1) {
      residents.push({ archetype, q, scale: 1, item: 6000 + i, name: 'x', style: 'midwater' });
      positions.push(0.1 + 0.08 * i, 0.15 + 0.13 * q, (i + q) % 10 / 10, q % 2 ? 1 : -1);
    }
  });
  return { width: W, height: H, night, time: 12.5, residents, positions: Float64Array.from(positions),
    banner: { text: 'As of 14:05', tone: 'info' } };
}

async function allowedColours() {
  const p = await loadPalette();
  const set = new Set([...p.QUALITY_COLORS, ...Object.values(p.FONT_COLORS), ...Object.values(p.WATER.day),
    ...Object.values(p.WATER.night), ...Object.values(p.sceneColors(false)), ...Object.values(p.sceneColors(true))]);
  for (const night of [false, true]) for (let q = 0; q <= 5; q += 1) Object.values(p.fishColors(q, night)).forEach((c) => set.add(c));
  return set;
}

test('every colour drawn comes from palette.js, gradient stops included', async () => {
  const { drawTank } = await loadDraw();
  const allowed = await allowedColours();
  for (const night of [false, true]) {
    for (const banner of [{ text: 'As of 14:05', tone: 'info' }, { text: 'Damaged', tone: 'error' }, { text: 'Newer', tone: 'warn' }]) {
      for (const scene of [{ ...busyScene(night), banner }, { width: W, height: H, night, time: 0, residents: [], banner }]) {
        const { ctx, record } = createMockContext({ width: W, height: H });
        drawTank(ctx, scene);
        assert.ok(record.styles.length > 0);
        for (const { prop, value } of record.styles) {
          if (typeof value === 'string') assert.ok(allowed.has(value), `${prop} ${value} is not a palette colour`);
          else {
            assert.ok(record.gradients.includes(value), `${prop} is neither a palette colour nor a gradient`);
            for (const [, colour] of value.stops) assert.ok(allowed.has(colour), `gradient stop ${colour} is not a palette colour`);
          }
        }
      }
    }
  }
});

test('draw.js writes no colour of its own: no hex, rgb(), hsl() or colour name in its source', () => {
  const src = fs.readFileSync(DRAW_JS, 'utf8');
  assert.doesNotMatch(src, /#[0-9a-f]{3,8}\b/i);
  assert.doesNotMatch(src, /\b(?:rgba?|hsla?|hwb|lab|lch|oklab|oklch|color)\(/i);
  assert.doesNotMatch(src, /['"`](?:black|white|red|green|blue|yellow|gold|orange|purple|gray|grey|silver|navy|teal|transparent)['"`]/i);
});

test('the empty tank says so, in two lines, each fitted to the canvas, gold over white, with the game\'s font shadow', async () => {
  const { drawTank } = await loadDraw();
  const { FONT_COLORS } = await loadPalette();
  const { ctx, record } = createMockContext({ width: W, height: H });
  drawTank(ctx, { width: W, height: H, night: false, time: 0, residents: [], positions: new Float64Array(0), banner: null });
  assert.deepEqual(record.texts.map((t) => t.text),
    ['No fish in your tank yet', 'Catch fish in World of Warcraft: Forever, then /reload or log out.']);
  assert.deepEqual(record.texts.map((t) => t.fillStyle), [FONT_COLORS.normal, FONT_COLORS.highlight]);
  for (const t of record.texts) {
    assert.ok(t.maxWidth > 0 && t.maxWidth <= W, `${t.text}: maxWidth ${t.maxWidth}`);
    assert.deepEqual([t.shadowColor, t.shadowOffsetX, t.shadowOffsetY], [FONT_COLORS.shadow, 1, 1], t.text);
  }
});

test('the banner draws its text in its tone\'s colour, over the fish, and the empty text only when there are none', async () => {
  const { drawTank } = await loadDraw();
  const { FONT_COLORS } = await loadPalette();
  const tones = { info: FONT_COLORS.highlight, warn: FONT_COLORS.normal, error: FONT_COLORS.red };
  for (const [tone, colour] of Object.entries(tones)) {
    const { ctx, record } = createMockContext({ width: W, height: H });
    const scene = busyScene(false);
    drawTank(ctx, { ...scene, banner: { text: `Banner ${tone}`, tone } });
    assert.deepEqual(record.texts.map((t) => [t.text, t.fillStyle]), [[`Banner ${tone}`, colour]]);
    assert.ok(record.texts[0].maxWidth > 0 && record.texts[0].maxWidth <= W);
  }
  const { ctx, record } = createMockContext({ width: W, height: H });
  drawTank(ctx, { ...busyScene(false), banner: null });
  assert.deepEqual(record.texts, []);
});

test('night draws the night water gradient, day the day one, from the top of the water to the bottom', async () => {
  const { drawTank } = await loadDraw();
  const { WATER } = await loadPalette();
  for (const night of [false, true]) {
    const { ctx, record } = createMockContext({ width: W, height: H });
    drawTank(ctx, { width: W, height: H, night, time: 0, residents: [], banner: null });
    const water = record.gradients[0];
    const colours = WATER[night ? 'night' : 'day'];
    assert.deepEqual(water.args, [0, 0, 0, H]);
    assert.deepEqual(water.stops, [[0, colours.top], [1, colours.bottom]]);
    assert.equal(record.inks[0].style, water, 'the water is the first thing drawn');
    assert.deepEqual(record.inks[0].box, [0, 0, W, H], 'and it fills the canvas');
  }
});

test('nothing is drawn from an image: no drawImage, and no image, pattern, font file or URL in draw.js', async () => {
  const { drawTank } = await loadDraw();
  for (const night of [false, true]) {
    const { ctx, record } = createMockContext({ width: W, height: H });
    drawTank(ctx, busyScene(night));
    assert.deepEqual(record.images, []);
    for (const font of record.fonts) assert.match(font, /^(?:bold )?\d+px sans-serif$/, font);
  }
  const src = fs.readFileSync(DRAW_JS, 'utf8');
  assert.doesNotMatch(src, /drawImage|createPattern|\bImage\b|ImageBitmap|url\(|FontFace|\.(?:png|jpe?g|gif|webp|svg|blp|ttf|otf|woff2?)\b/i);
});

test('fish draw from the back of the tank to the front, so nearer fish cover farther ones', async () => {
  const { drawTank } = await loadDraw();
  const { fishColors } = await loadPalette();
  const residents = [{ archetype: 'shark', q: 5, scale: 1.5 }, { archetype: 'shark', q: 3, scale: 1.5 }];
  const { ctx, record } = createMockContext({ width: W, height: H });
  // The legendary shark is nearer (z 0.1) but listed first; the rare one is farther (z 0.9).
  drawTank(ctx, { width: W, height: H, night: false, time: 0, residents, positions: Float64Array.from([0.5, 0.5, 0.1, 1, 0.5, 0.5, 0.9, 1]),
    banner: null });
  const bodies = record.inks.filter((i) => i.style === fishColors(5, false).body || i.style === fishColors(3, false).body)
    .map((i) => i.style);
  assert.equal(bodies[0], fishColors(3, false).body);
  assert.equal(bodies.at(-1), fishColors(5, false).body);
});

test('water only (the screensaver\'s other monitors) draws water, sand and bubbles, but no fish and no empty-tank text', async () => {
  const { drawTank } = await loadDraw();
  const { fishColors } = await loadPalette();
  const fishInk = new Set([0, 1, 2, 3, 4, 5].map((q) => fishColors(q, true).body));
  for (const residents of [busyScene(true).residents, []]) {
    const { ctx, record } = createMockContext({ width: W, height: H });
    drawTank(ctx, { ...busyScene(true), residents, waterOnly: true, banner: null });
    assert.deepEqual(record.texts, []);
    assert.ok(!record.inks.some((i) => fishInk.has(i.style)));
    assert.ok(record.inks.length > 2);
  }
  const { ctx, record } = createMockContext({ width: W, height: H });
  drawTank(ctx, { ...busyScene(true), residents: [], waterOnly: true, banner: { text: 'The tank could not start', tone: 'error' } });
  assert.deepEqual(record.texts.map((t) => t.text), ['The tank could not start'], 'a banner still draws when given');
});

test('in a tank across several displays no sprite is cut at its two ends; between them, over a seam too, and in any other tank each stays where it is', async () => {
  const { drawTank } = await loadDraw();
  const { fishColors } = await loadPalette();
  const { partFrom, spanOf } = await import(path.join(COMPANION, 'src', 'renderer', 'look', 'panes.js'));
  const { body } = fishColors(1, true);
  const rounded = (v) => Number(v.toFixed(6));
  // Where a crab's middle is, from the tank's left end. It is the same to both sides of that.
  const crabAt = (scene, x, z, left = 0) => {
    const { ctx, record } = createMockContext(scene);
    drawTank(ctx, { ...scene, night: true, residents: [{ archetype: 'crab', q: 1 }], positions: Float64Array.of(x, 0.5, z, 1) });
    const [from, , to] = union(record.inks.filter(({ style }) => style === body));
    return rounded(left + (from + to) / 2);
  };
  // Of a sprite in front, at z 0, and at the back, at z 1: 0.16 and 0.1 of the smaller side of the whole tank, in whole pixels.
  for (const [shapes, tank, [near, far]] of [[['1080x1920', '1080x1920'], 2160, [307, 192]], [['1920x1080', '1920x1080', '1920x1080'], 5760, [172, 108]]]) {
    for (const own of shapes.keys()) {
      const [width, height] = shapes[own].split('x').map(Number);
      const span = spanOf(partFrom(new URLSearchParams({ panes: shapes.join(), pane: String(own) })), { width, height });
      const scene = { width: tank, height, span };
      for (const [z, side] of [[0, near], [1, far]]) {
        for (const x of [0, 0.005]) assert.equal(crabAt(scene, x, z, span.left), side / 2, `${shapes} at ${x}`);
        for (const x of [0.995, 1]) assert.equal(crabAt(scene, x, z, span.left), tank - side / 2, `${shapes} at ${x}`);
        for (const x of [0.08, 1 / 3, 0.5, 0.66, 0.92]) assert.equal(crabAt(scene, x, z, span.left), rounded(x * tank), `${shapes} at ${x}`);
      }
      for (const x of [0, 0.005, 0.5, 1]) assert.equal(crabAt({ width, height }, x, 0), rounded(x * width), `one display, at ${x}`);
    }
  }
});

test('bubbles rise: the same bubbles sit higher a moment later', async () => {
  const { drawTank } = await loadDraw();
  const { sceneColors } = await loadPalette();
  const bubbleTops = (time) => {
    const { ctx, record } = createMockContext({ width: W, height: H });
    drawTank(ctx, { width: W, height: H, night: false, time, residents: [], waterOnly: true });
    return record.inks.filter((i) => i.style === sceneColors(false).bubbleRim).map((i) => i.box[1]);
  };
  const [before, after] = [bubbleTops(3), bubbleTops(3.1)];
  assert.ok(before.length >= 6, `${before.length} bubbles`);
  assert.equal(after.length, before.length);
  const rose = before.filter((y, i) => after[i] < y).length;
  assert.ok(rose >= before.length - 1, `${rose} of ${before.length} bubbles rose`);
});
