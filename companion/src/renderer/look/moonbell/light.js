// The Moonbell reef's light, painted with a 2D context: the still water, rock overhangs and haze of the backdrop, and the
// shafts, specks, glows and bubbles that move in front of it. Ported from the December 19 art study (art/moonbell-hd/:
// lagoon.js for the backdrop, cove.js for the rest). The study's other shore, in cove.js, belongs to its other art styles
// and never shows with the HD reef, so it is not here.
//
// The colours are the study's own, which the owner approved with the look (docs/design/owner-forks.md, "Moonbell HD is the
// desktop tank's look"), not blends from palette.js. Every size is in the tank's own pixels.

import { isHere, paneOf, touches } from '../panes.js';
import { ORNAMENTS, ornamentPlace, overhang } from './layout.js';

const { ceil, cos, sin, min, max, hypot, PI, round } = Math;
const TURN = 2 * PI;

const displayOf = (view) => view.width / paneOf(view).spread; // the width that the study's light is made for

const DAY = Object.freeze({
  water: ['#085f76', '#126688', '#214d86', '#31215c', '#110e37'],
  surfaceGlow: ['#23dfe6da', '#c0fffedf'], // the wide one and the bright one inside it
  streak: '#cefdf823',
  haze: '#26214b94',
  shaft: '#ffffe01b',
  speck: '#e3fffe',
});
const NIGHT = Object.freeze({
  water: ['#071b49', '#142869', '#241754', '#100e32'],
  surfaceGlow: ['#594ae0d0', '#74c7ff9f'],
  streak: '#91dbff1d',
  haze: '#0c1430af',
  shaft: '#6ecbff19',
  speck: '#9beaff',
});
const coloursOf = (night) => (night ? NIGHT : DAY);

// The same by day and by night.
const OVERHANG = [[0, '#061126'], [0.8, '#0d2241'], [1, '#163756']];
const LANTERN_GLOW = '#61f1d73f';
const SPECK_GLOW = '#97ffec9e';
const BUBBLE = { rim: '#cdffffae', glint: '#faffff' };

function withStops(gradient, stops) {
  for (const [offset, colour] of stops) gradient.addColorStop(offset, colour);
  return gradient;
}
const evenly = (colours) => colours.map((colour, i) => [i / (colours.length - 1), colour]);

// A soft round glow. colour is #RRGGBBAA, and fades to nothing at the radius.
export function drawGlow(ctx, x, y, radius, colour) {
  ctx.fillStyle = withStops(ctx.createRadialGradient(x, y, 0, x, y, radius), [[0, colour], [1, `${colour.slice(0, 7)}00`]]);
  ctx.fillRect(x - radius, y - radius, 2 * radius, 2 * radius);
}

// What the backdrop's plan (layout.js) asks this module to paint, by its name there.
const PAINT = {
  water(ctx, { streaks }, { width, height, night }) {
    const colours = coloursOf(night);
    ctx.fillStyle = withStops(ctx.createLinearGradient(0, 0, 0, height), evenly(colours.water));
    ctx.fillRect(0, 0, width, height);
    // Light from the surface, stretched with the glass from the study's 1040 by 595.
    ctx.save();
    ctx.translate(width * 0.495, 0);
    ctx.scale(width / 1040, height / 595);
    drawGlow(ctx, 0, -26, 635, colours.surfaceGlow[0]);
    drawGlow(ctx, 0, -65, 333, colours.surfaceGlow[1]);
    ctx.restore();
    ctx.fillStyle = colours.streak;
    for (const { x, y, rx, ry } of streaks) {
      ctx.beginPath();
      ctx.ellipse(x, y, rx, ry, 0.01, 0, TURN);
      ctx.fill();
    }
  },

  lantern(ctx, { x, y, radius }) {
    drawGlow(ctx, x, y, radius, LANTERN_GLOW);
  },

  // The dark rock in an upper corner. The right-hand one (side -1) is mirrored.
  overhang(ctx, { side }, view) {
    const { width, height } = view;
    const display = displayOf(view);
    const points = 92;
    ctx.save();
    if (side === -1) {
      ctx.translate(width, 0);
      ctx.scale(-1, 1);
    }
    ctx.fillStyle = withStops(ctx.createLinearGradient(0, 0, 0, height * 0.21), OVERHANG);
    ctx.beginPath();
    ctx.moveTo(0, 0);
    for (let j = 0; j <= points; j++) {
      const u = j / 250;
      ctx.lineTo(display * u, height * overhang(u, side) + height * 0.012 * sin(j * 0.544 + side) * max(0, 1 - u * 2.4));
    }
    ctx.lineTo(display * 0.38, 0);
    ctx.closePath();
    ctx.fill();
    ctx.restore();
  },

  // Hides the rocks' lower edge and lets the sand fade into the distance.
  haze(ctx, step, { width, height, night }) {
    ctx.fillStyle = withStops(ctx.createLinearGradient(0, height * 0.793, 0, height * 0.958),
      [[0, '#15174400'], [0.34, coloursOf(night).haze], [1, '#15163200']]);
    ctx.fillRect(0, height * 0.79, width, height * 0.18);
  },

  // Darkens the edges of the glass.
  vignette(ctx, step, { width, height }) {
    const middle = [width / 2, height * 0.5];
    ctx.fillStyle = withStops(ctx.createRadialGradient(...middle, height * 0.27, ...middle, hypot(width, height) * 0.55),
      [[0, '#01163100'], [0.64, '#05152f12'], [1, '#04071daf']]);
    ctx.fillRect(0, 0, width, height);
  },
};

// Paints one { paint } step of layout.js's plan. view holds width, height, night, and the span of a page that shows a part.
export function paintStep(ctx, step, view) {
  PAINT[step.paint](ctx, step, view);
}

// Slanting shafts from the surface, each five overlapping strips, so that its edges are soft.
function drawShafts(ctx, view) {
  const { height, time, night } = view;
  const width = displayOf(view);
  const apart = 0.073;
  const shafts = 16 + ceil((paneOf(view).spread - 1) / apart);
  ctx.fillStyle = withStops(ctx.createLinearGradient(0, 0, 0, height * 0.9), [[0, coloursOf(night).shaft], [1, '#b4fff600']]);
  ctx.globalAlpha = 0.24;
  for (let i = 0; i < shafts; i++) {
    const x = width * (0.05 + apart * i + 0.038 * sin(i * 117 + time * 0.134));
    const across = (0.004 + 0.03 * (0.5 + 0.5 * sin(i * 157.87)) ** 3) * width;
    if (!touches(view, x - height * 0.32 - width * 0.012, x + across * 2 + width * 0.012)) continue;
    for (let j = -2; j <= 2; j++) {
      const dx = j * width * 0.002;
      ctx.beginPath();
      ctx.moveTo(x + dx, 0);
      ctx.lineTo(x + across + dx, 0);
      ctx.lineTo(x + across * 2 - height * 0.21 + dx * 3, height);
      ctx.lineTo(x - height * 0.32 + dx * 3, height);
      ctx.fill();
    }
  }
}

// Specks that drift up through the water and twinkle. Every ninth one glows.
function drawSpecks(ctx, view, unit) {
  const { width, height, time, night } = view;
  const { spread } = paneOf(view);
  const specks = round(180 * spread);
  for (let i = 0; i < specks; i++) {
    const x = width * (0.5 + 0.498 * sin(81 * i) + 0.013 / spread * cos(9 * i + time * 0.37));
    if (!touches(view, x - 9 * unit, x + 9 * unit)) continue;
    const y = height * (1 - ((i * 0.3382 + time * 0.014) % 1));
    ctx.globalAlpha = 0.15 + 0.42 * ((1 + sin(13 * i + time)) * 0.5);
    ctx.fillStyle = coloursOf(night).speck;
    ctx.beginPath();
    ctx.arc(x, y, (0.67 + i % 4 * 0.31) * unit, 0, TURN);
    ctx.fill();
    if (i % 9 === 0) drawGlow(ctx, x, y, 9 * unit, SPECK_GLOW);
  }
  ctx.globalAlpha = 1;
}

// A glow around the ornaments that shine, by their place in ORNAMENTS, and a line of bubbles above each. above is how far
// over the ornament's foot they start, in its own units.
const SHINING = [
  { index: 0, above: 1.38, glow: '#54ffef5d' },
  { index: 2, above: 0.8, glow: '#dd93ff7e' },
  { index: 3, above: 0.88, glow: '#ffc64b4e' },
  { index: 4, above: 1.1, glow: '#55a6ff8c' },
];
function drawGlowsAndBubbles(ctx, view, unit) {
  const { height, time } = view;
  const bubbles = 6;
  for (const { index, above, glow } of SHINING) {
    const place = ornamentPlace(ORNAMENTS[index], view);
    if (!isHere(view, place.pane)) continue;
    const top = place.y - above * place.unit;
    drawGlow(ctx, place.x, top, place.unit * 1.29, glow);
    for (let j = 0; j < bubbles; j++) {
      const progress = (j / bubbles + time * 0.053 + index * 0.38) % 1;
      const x = place.x + unit * (14 * sin(progress * 21 + j) + 9 * cos(time * 0.52 + index));
      const y = top - progress * height * 0.62;
      const size = unit * (1.35 + 3.9 * progress);
      ctx.globalAlpha = 0.66 * (1 - progress);
      ctx.beginPath();
      ctx.arc(x, y, size, 0, TURN);
      ctx.strokeStyle = BUBBLE.rim;
      ctx.lineWidth = unit * 0.82;
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(x, y, size * 0.67, 3.6, 4.67);
      ctx.strokeStyle = BUBBLE.glint;
      ctx.lineWidth = unit * 1.4;
      ctx.stroke();
    }
    ctx.globalAlpha = 1;
  }
}

// One pixel of the study's tank.
const unitOf = ({ width, height }) => min(width, height) / 590;

// drawLight(ctx, view) and drawOrnamentLight(ctx, view): the moving light of one frame, in the water and then around the
// ornaments. view holds width, height, time in seconds, night, and the span of a page that shows a part.
export function drawLight(ctx, view) {
  ctx.save();
  drawShafts(ctx, view);
  drawSpecks(ctx, view, unitOf(view));
  ctx.restore();
}
export function drawOrnamentLight(ctx, view) {
  ctx.save();
  drawGlowsAndBubbles(ctx, view, unitOf(view));
  ctx.restore();
}
