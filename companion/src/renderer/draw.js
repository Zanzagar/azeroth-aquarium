// The tank page's art: water, sand, rising bubbles and one procedural sprite per body of Data/Visuals.lua, drawn on a
// Canvas 2D context (asap-plan.md section 3.3). Our own simple shapes, in Blizzard's palette: every colour comes from
// palette.js, and nothing is loaded from a file, so no Blizzard art, and no one else's, ever ships with the companion
// (AGENTS.md; Q4's default keeps art from the WoW install off).
//
// Coordinates follow the in-game tank (AzerothAquarium/Sim/Motion.lua:1-2): x and y from 0 to 1 with y = 0 the floor,
// and z from 0 (front glass) to 1. Sizes follow the in-game sprites (AzerothAquarium/UI/TankWindow.lua:227-232).

import { FONT_COLORS, fishColors, sceneColors } from './palette.js';

// The bodies of Data/Visuals.lua's ARCHETYPES (lines 25-55). A resident with none gets the generic body.
export const ARCHETYPES = Object.freeze(['smallfish', 'frenzy', 'piranha', 'lionfish', 'shark', 'hammerhead', 'manaray',
  'seasnake', 'crab']);

export const EMPTY_TITLE = 'No fish in your tank yet';
export const EMPTY_HINT = 'Catch fish in World of Warcraft: Forever, then /reload or log out.';

// Our own design values, as shares of the canvas.
const SAND_SHARE = 0.06; // the sand strip's height
const SAND_WAVE = 0.012; // the height of the waves along its top
const SAND_WAVES = 6; // to a display
const SURFACE = 0.04; // bubbles burst this far below the top
const BUBBLE_COLUMNS = [0.08, 0.21, 0.34, 0.5, 0.63, 0.77, 0.9]; // where bubbles rise, across the width of a display
const BUBBLES_PER_COLUMN = 3;
const BUBBLE_RISE = 0.07; // of the water's height per second
export const PAD = 12; // text inset, in CSS pixels
const MESSAGE_AT = 0.42; // how far down the empty tank's text stands
// TUNABLE: the least a look may leave that text, where the window has it. At its smallest size the longer line takes 309
// pixels in Windows' own font, and squeezed further than this it is hard to read.
export const LEAST_ROOM = 240;
const TAU = Math.PI * 2;

// fishBox(x, y, z, width, height) -> { cx, cy, side }: the in-game sprite's box, side
// floor(min(w, h) * (0.10 + 0.06 * (1 - z))), so nearer fish draw larger (TankWindow.lua:227-228), centred at
// (x * w, y * h) from the bottom-left (line 231). Sized by depth alone, as the in-game sprites are (asap-plan.md section
// 3.3): a body's Visuals scale, which the in-game models apply (AzerothAquarium/UI/Renderer3D.lua:349), does not change
// it. The sim still reports each scale.
export function fishBox(x, y, z, width, height) {
  const side = Math.floor(Math.min(width, height) * (0.10 + 0.06 * (1 - z)));
  return { cx: x * width, cy: height - y * height, side };
}

// Path helpers. Sprites draw in a unit box from -0.5 to 0.5 on both axes, nose towards +x, y down.
function fillPath(ctx, colour, build) {
  ctx.fillStyle = colour;
  ctx.beginPath();
  build();
  ctx.closePath();
  ctx.fill();
}

function strokePath(ctx, colour, width, build) {
  ctx.strokeStyle = colour;
  ctx.lineWidth = width;
  ctx.beginPath();
  build();
  ctx.stroke();
}

const oval = (ctx, colour, x, y, rx, ry) => fillPath(ctx, colour, () => ctx.ellipse(x, y, rx, ry, 0, 0, TAU));
const dot = (ctx, colour, x, y, r) => fillPath(ctx, colour, () => ctx.arc(x, y, r, 0, TAU));
function poly(ctx, colour, points) {
  fillPath(ctx, colour, () => {
    ctx.moveTo(points[0], points[1]);
    for (let i = 2; i < points.length; i += 2) ctx.lineTo(points[i], points[i + 1]);
  });
}

// One sprite per body. c: { body, fin, eye } from palette.fishColors.
function smallfish(ctx, c) {
  poly(ctx, c.fin, [-0.22, 0, -0.46, -0.13, -0.38, 0, -0.46, 0.13]);
  fillPath(ctx, c.fin, () => { ctx.moveTo(-0.06, -0.09); ctx.quadraticCurveTo(0.02, -0.22, 0.12, -0.1); });
  oval(ctx, c.body, 0.06, 0, 0.32, 0.12);
  dot(ctx, c.eye, 0.27, -0.03, 0.03);
}

function frenzy(ctx, c) {
  fillPath(ctx, c.fin, () => { ctx.moveTo(-0.24, 0); ctx.lineTo(-0.45, -0.17); ctx.quadraticCurveTo(-0.4, 0, -0.45, 0.17); });
  poly(ctx, c.fin, [-0.2, -0.14, -0.14, -0.32, -0.06, -0.17, 0, -0.33, 0.08, -0.17, 0.14, -0.3, 0.2, -0.13]);
  poly(ctx, c.fin, [-0.1, 0.15, -0.02, 0.29, 0.06, 0.15]);
  oval(ctx, c.body, 0.03, 0, 0.3, 0.19);
  poly(ctx, c.eye, [0.34, 0.01, 0.22, -0.02, 0.24, 0.07]);
  dot(ctx, c.eye, 0.18, -0.07, 0.035);
}

function piranha(ctx, c) {
  poly(ctx, c.fin, [-0.26, 0, -0.45, -0.15, -0.4, 0, -0.45, 0.15]);
  fillPath(ctx, c.fin, () => { ctx.moveTo(-0.12, -0.22); ctx.quadraticCurveTo(-0.04, -0.36, 0.08, -0.24); });
  fillPath(ctx, c.fin, () => { ctx.moveTo(-0.12, 0.22); ctx.quadraticCurveTo(-0.06, 0.34, 0.04, 0.24); });
  fillPath(ctx, c.body, () => {
    ctx.moveTo(0.36, 0.04);
    ctx.bezierCurveTo(0.3, -0.3, -0.2, -0.32, -0.28, 0);
    ctx.bezierCurveTo(-0.2, 0.32, 0.26, 0.3, 0.38, 0.1);
  });
  poly(ctx, c.body, [0.3, 0.1, 0.45, 0.06, 0.4, 0.15]);
  strokePath(ctx, c.eye, 0.02, () => { ctx.moveTo(0.37, 0.07); ctx.lineTo(0.24, 0.08); });
  dot(ctx, c.eye, 0.2, -0.08, 0.045);
}

function lionfish(ctx, c) {
  for (const x of [-0.16, -0.08, 0, 0.08, 0.16]) poly(ctx, c.fin, [x - 0.03, -0.1, x - 0.08, -0.44, x + 0.03, -0.11]);
  fillPath(ctx, c.fin, () => { ctx.moveTo(0.02, 0.08); ctx.quadraticCurveTo(-0.1, 0.44, -0.3, 0.36); ctx.lineTo(-0.02, 0.1); });
  fillPath(ctx, c.fin, () => { ctx.moveTo(-0.22, 0.02); ctx.lineTo(-0.44, -0.12); ctx.quadraticCurveTo(-0.4, 0.02, -0.44, 0.16); });
  oval(ctx, c.body, 0.04, 0.02, 0.26, 0.14);
  for (const [x, ry] of [[-0.08, 0.12], [0.04, 0.13], [0.16, 0.1]]) oval(ctx, c.fin, x, 0.02, 0.025, ry);
  dot(ctx, c.eye, 0.22, -0.02, 0.03);
}

// The shark's tail, back fin and side fin, which the hammerhead shares.
function sharkFins(ctx, c) {
  poly(ctx, c.fin, [-0.3, -0.02, -0.47, -0.26, -0.38, 0, -0.44, 0.14]);
  poly(ctx, c.fin, [0.02, -0.09, -0.08, -0.32, -0.16, -0.08]);
  poly(ctx, c.fin, [0.14, 0.07, 0.02, 0.25, -0.02, 0.08]);
}

function shark(ctx, c) {
  sharkFins(ctx, c);
  fillPath(ctx, c.body, () => {
    ctx.moveTo(0.47, 0.02);
    ctx.bezierCurveTo(0.36, -0.12, 0, -0.14, -0.34, -0.02);
    ctx.bezierCurveTo(0, 0.11, 0.3, 0.12, 0.47, 0.02);
  });
  for (const x of [0.14, 0.17, 0.2]) strokePath(ctx, c.fin, 0.012, () => { ctx.moveTo(x, -0.04); ctx.lineTo(x, 0.04); });
  dot(ctx, c.eye, 0.33, -0.02, 0.022);
}

function hammerhead(ctx, c) {
  sharkFins(ctx, c);
  fillPath(ctx, c.body, () => {
    ctx.moveTo(0.4, 0.01);
    ctx.bezierCurveTo(0.32, -0.12, 0, -0.14, -0.34, -0.02);
    ctx.bezierCurveTo(0, 0.11, 0.28, 0.12, 0.4, 0.01);
  });
  oval(ctx, c.body, 0.4, 0, 0.05, 0.17);
  dot(ctx, c.eye, 0.4, -0.15, 0.022);
  dot(ctx, c.eye, 0.4, 0.15, 0.022);
}

// Seen from above, as a ray reads best: wings, a whip tail and the two horn-like fins at its head.
function manaray(ctx, c) {
  strokePath(ctx, c.fin, 0.02, () => { ctx.moveTo(-0.2, 0); ctx.quadraticCurveTo(-0.34, 0.04, -0.47, 0); });
  fillPath(ctx, c.body, () => {
    ctx.moveTo(0.4, 0);
    ctx.quadraticCurveTo(0.2, -0.44, -0.04, -0.42);
    ctx.quadraticCurveTo(-0.1, -0.1, -0.22, 0);
    ctx.quadraticCurveTo(-0.1, 0.1, -0.04, 0.42);
    ctx.quadraticCurveTo(0.2, 0.44, 0.4, 0);
  });
  poly(ctx, c.fin, [0.36, -0.04, 0.47, -0.09, 0.4, -0.01]);
  poly(ctx, c.fin, [0.36, 0.04, 0.47, 0.09, 0.4, 0.01]);
  oval(ctx, c.fin, 0.05, 0, 0.18, 0.05);
  dot(ctx, c.eye, 0.3, -0.07, 0.02);
  dot(ctx, c.eye, 0.3, 0.07, 0.02);
}

function seasnake(ctx, c) {
  strokePath(ctx, c.body, 0.11, () => {
    ctx.moveTo(-0.4, 0.08);
    ctx.bezierCurveTo(-0.28, -0.18, -0.14, 0.24, 0, 0);
    ctx.bezierCurveTo(0.12, -0.2, 0.22, 0.16, 0.34, 0);
  });
  strokePath(ctx, c.fin, 0.025, () => {
    ctx.moveTo(-0.38, 0.04);
    ctx.bezierCurveTo(-0.27, -0.21, -0.13, 0.2, 0, -0.04);
    ctx.bezierCurveTo(0.11, -0.23, 0.21, 0.12, 0.32, -0.04);
  });
  oval(ctx, c.body, 0.38, -0.01, 0.09, 0.065);
  dot(ctx, c.eye, 0.41, -0.03, 0.018);
}

// Seen from the front, so it is the same either way it faces.
function crab(ctx, c) {
  for (const s of [-1, 1]) {
    for (const leg of [[0.16, 0.1, 0.34, 0.2, 0.4, 0.34], [0.2, 0.06, 0.4, 0.1, 0.46, 0.24], [0.1, 0.14, 0.24, 0.28, 0.28, 0.42]]) {
      strokePath(ctx, c.fin, 0.03, () => { ctx.moveTo(s * leg[0], leg[1]); ctx.lineTo(s * leg[2], leg[3]); ctx.lineTo(s * leg[4], leg[5]); });
    }
    strokePath(ctx, c.fin, 0.04, () => { ctx.moveTo(s * 0.16, -0.06); ctx.lineTo(s * 0.28, -0.2); });
    oval(ctx, c.body, s * 0.3, -0.25, 0.08, 0.06);
    poly(ctx, c.eye, [s * 0.38, -0.25, s * 0.3, -0.255, s * 0.37, -0.2]);
  }
  oval(ctx, c.body, 0, 0.05, 0.27, 0.16);
  for (const s of [-1, 1]) {
    strokePath(ctx, c.fin, 0.02, () => { ctx.moveTo(s * 0.07, -0.08); ctx.lineTo(s * 0.09, -0.19); });
    dot(ctx, c.eye, s * 0.09, -0.21, 0.025);
  }
}

function generic(ctx, c) {
  poly(ctx, c.fin, [-0.24, 0, -0.44, -0.14, -0.44, 0.14]);
  oval(ctx, c.body, 0.04, 0, 0.32, 0.17);
  dot(ctx, c.eye, 0.24, -0.04, 0.03);
}

const SPRITES = new Map(Object.entries({ smallfish, frenzy, piranha, lionfish, shark, hammerhead, manaray, seasnake, crab }));

// drawFish(ctx, fish, width, height, night): fish is { archetype, q, x, y, z, facing }; facing -1 mirrors it.
export function drawFish(ctx, fish, width, height, night) {
  const { cx, cy, side } = fishBox(fish.x, fish.y, fish.z, width, height);
  if (!(side > 0) || !Number.isFinite(cx) || !Number.isFinite(cy)) return;
  const sprite = SPRITES.get(fish.archetype) || generic;
  ctx.save();
  ctx.translate(cx, cy);
  ctx.scale(fish.facing < 0 ? -side : side, side);
  ctx.lineJoin = 'round';
  ctx.lineCap = 'round';
  sprite(ctx, fishColors(fish.q, night));
  ctx.restore();
}

function drawWater(ctx, width, height, colours) {
  const water = ctx.createLinearGradient(0, 0, 0, height);
  water.addColorStop(0, colours.waterTop);
  water.addColorStop(1, colours.waterBottom);
  ctx.fillStyle = water;
  ctx.fillRect(0, 0, width, height);
}

// spread is how many displays wide the tank is (look/panes.js).
function drawBubbles(ctx, width, height, spread, time, colours) {
  const floor = height * (1 - SAND_SHARE);
  const rise = floor - height * SURFACE;
  const unit = Math.min(width, height) / 400;
  const display = width / spread;
  const columnAt = (k) => Math.floor(k / BUBBLE_COLUMNS.length) + BUBBLE_COLUMNS[k % BUBBLE_COLUMNS.length];
  for (let k = 0; columnAt(k) < spread; k += 1) {
    for (let j = 0; j < BUBBLES_PER_COLUMN; j += 1) {
      const progress = (time * BUBBLE_RISE + k * 0.37 + j / BUBBLES_PER_COLUMN) % 1;
      const r = (1.5 + 2.5 * progress) * unit;
      const x = columnAt(k) * display + Math.sin(time * 1.7 + k + j * 2) * display * 0.006;
      const y = floor - progress * rise;
      ctx.beginPath();
      ctx.arc(x, y, r, 0, TAU);
      ctx.fillStyle = colours.bubbleFill;
      ctx.fill();
      ctx.strokeStyle = colours.bubbleRim;
      ctx.lineWidth = Math.max(1, r * 0.35);
      ctx.stroke();
    }
  }
}

function drawSand(ctx, width, height, spread, colours) {
  const top = height * (1 - SAND_SHARE);
  const wave = height * SAND_WAVE;
  const sand = ctx.createLinearGradient(0, top - wave, 0, height);
  sand.addColorStop(0, colours.sandTop);
  sand.addColorStop(1, colours.sandBottom);
  const waves = Math.round(SAND_WAVES * spread);
  fillPath(ctx, sand, () => {
    ctx.moveTo(0, height);
    ctx.lineTo(0, top);
    for (let i = 0; i < waves; i += 1) {
      const x = (i * width) / waves;
      ctx.quadraticCurveTo(x + width / (2 * waves), top + (i % 2 ? wave : -wave), x + width / waves, top);
    }
    ctx.lineTo(width, height);
  });
}

// In a tank across several displays a sprite is sized by the height of the whole glass, and can be too large for the distance that
// the simulation keeps from the two ends. So there its middle stays half its width away from them.
function awayFromEnds(x, z, width, height) {
  const half = fishBox(x, 0, z, width, height).side / width / 2;
  return Math.min(1 - half, Math.max(half, x));
}

function drawResidents(ctx, residents, positions, { width, height, night, span }) {
  const order = residents.map((_, i) => i).filter((i) => i * 4 + 3 < positions.length)
    .sort((a, b) => positions[b * 4 + 2] - positions[a * 4 + 2]);
  for (const i of order) {
    const [x, y, z, facing] = [positions[i * 4], positions[i * 4 + 1], positions[i * 4 + 2], positions[i * 4 + 3]];
    const at = span ? awayFromEnds(x, z, width, height) : x;
    if ([x, y, z, facing].every(Number.isFinite)) drawFish(ctx, { ...residents[i], x: at, y, z, facing }, width, height, night);
  }
}

// Text, as the game's shadowed font objects draw it (ui-style.md section 4, item 11), in a system sans-serif face: the
// game's own font files are Blizzard's and never ship.
const clampSize = (v, lo, hi) => Math.round(Math.min(hi, Math.max(lo, v)));

function textStyle(ctx, size, colour) {
  ctx.font = `${size}px sans-serif`;
  ctx.fillStyle = colour;
  ctx.shadowColor = FONT_COLORS.shadow;
  ctx.shadowOffsetX = 1;
  ctx.shadowOffsetY = 1;
  ctx.shadowBlur = 0;
}

function drawEmpty(ctx, width, height, alpha, { at = MESSAGE_AT, width: share = 1, bottom = null, middle = width / 2 } = {}) {
  const title = clampSize(Math.min(width, height) * 0.055, 13, 28);
  const hint = clampSize(Math.min(width, height) * 0.035, 11, 18);
  const fit = Math.max(1, Math.min(2 * (Math.min(middle, width - middle) - PAD), Math.max(width * share, LEAST_ROOM)));
  const lowest = bottom === null ? Infinity : height * bottom - hint / 2; // for the middle of the second line
  const apart = Math.max((title + hint) / 2, Math.min(title * 1.4, lowest - height * at)); // the two never meet
  const first = Math.min(height * at, lowest - apart);
  ctx.save();
  if (alpha < 1) ctx.globalAlpha = alpha;
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  textStyle(ctx, title, FONT_COLORS.normal);
  ctx.fillText(EMPTY_TITLE, middle, first, fit);
  textStyle(ctx, hint, FONT_COLORS.highlight);
  ctx.fillText(EMPTY_HINT, middle, first + apart, fit);
  ctx.restore();
}

const TONES = new Map([['info', FONT_COLORS.highlight], ['warn', FONT_COLORS.normal], ['error', FONT_COLORS.red]]);

function drawBanner(ctx, width, height, banner) {
  ctx.save();
  ctx.textAlign = 'left';
  ctx.textBaseline = 'top';
  textStyle(ctx, clampSize(Math.min(width, height) * 0.035, 11, 16), TONES.get(banner.tone) || FONT_COLORS.highlight);
  ctx.fillText(String(banner.text), PAD, PAD, Math.max(1, width - 2 * PAD));
  ctx.restore();
}

// drawTank(ctx, scene, layers) draws one frame, in CSS pixels. scene:
//   width, height   the canvas size;
//   night           the screensaver's night water;
//   time            seconds, for the bubbles;
//   residents       the sim's looks ({ archetype, q, ... }); none draws the empty-tank text;
//   positions       x, y, z and facing per resident, as sim.step returns them;
//   banner          { text, tone } (tone info, warn or error), or null for none;
//   waterOnly       no fish and no empty-tank text: water, sand, bubbles and any banner (the screensaver's other
//                   monitors pass no banner);
//   span            where the page is in a tank across several displays (look/panes.js), or none for a whole tank. width is then
//                   all of it, and the text and the banner stand on this page;
//   messageAlpha    how much of the empty-tank text still shows, from 1 (all of it, as when it is not given) to 0.
// layers is what a look brings (look/painter.js), or nothing for this 2D tank: backdrop() draws all that is behind the
// fish, in place of the water, bubbles and sand; fish(), where there is one, draws the fish in place of the sprites; and
// message says where the empty-tank text has room, as shares of the tank's own size: at, how far down its first line stands,
// bottom, where the room ends, and width; and middle, how far across this page it stands, in pixels, if not in its middle.
export function drawTank(ctx, scene, layers = null) {
  const { width, height, night = false, time = 0, residents = [], positions = [], banner = null, waterOnly = false, messageAlpha = 1, span = null } = scene;
  const colours = sceneColors(night);
  ctx.save();
  if (span) ctx.translate(-span.left, 0);
  layers?.backdrop(); // before the settings below: its lines have ends of their own
  ctx.lineJoin = 'round';
  ctx.lineCap = 'round';
  if (!layers) {
    drawWater(ctx, width, height, colours);
    drawBubbles(ctx, width, height, span?.spread ?? 1, time, colours);
    drawSand(ctx, width, height, span?.spread ?? 1, colours);
  }
  if (!waterOnly && residents.length > 0) {
    if (layers?.fish) layers.fish();
    else drawResidents(ctx, residents, positions, scene);
  }
  if (span) ctx.translate(span.left, 0);
  const across = span?.across ?? width;
  if (!waterOnly && residents.length === 0 && messageAlpha > 0) drawEmpty(ctx, across, height, messageAlpha, layers?.message);
  if (banner) drawBanner(ctx, across, height, banner);
  ctx.restore();
}
