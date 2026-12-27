// Where everything in the Moonbell reef stands, ported from the December 19 art study (art/moonbell-hd/: layout.js for the
// ornaments, lagoon.js for the backdrop). Only the study's default arrangement: nothing here can be moved by the player.
//
// Places are in the tank's own pixels, x from the left and y down from the top. A piece (reef-mesh.js) stands with its point
// (0, 0, 0) at x, y, drawn scaleX and scaleY pixels to its unit. A negative scale mirrors it or hangs it upside down. yaw
// turns it around its upright axis and tilt leans its top towards the glass, in radians.
//
// A tank across several displays (../panes.js) is spread displays wide. The ornaments stand once each, at the same shares of the
// width, but whole on one display. Rocks, plants and streaks are as many to a display as on one, at places of their own, and
// what grows at the sides of the tank grows at its two ends only.

import { isHere, keepWhole } from '../panes.js';

const { ceil, cos, max, min, round } = Math;

// Each piece's place in reef-mesh.js.
export const PIECE = Object.freeze({ ARCH: 0, CORAL: 1, SHELL: 2, COFFER: 3, CRYSTAL: 4, GRASS: 5, JELLY: 6, ROCKS: 7, STAR: 8,
  KELP: 9, FEATHERS: 10, SAND: 11 });

// The six ornaments: across the tank in percent of its width, depth from the front (0) to the back (100), size in percent,
// and how far each is turned, in degrees.
export const ORNAMENTS = Object.freeze([
  { piece: PIECE.ARCH, across: 14, depth: 72, size: 118, turn: 14 },
  { piece: PIECE.CORAL, across: 27, depth: 24, size: 90, turn: -11 },
  { piece: PIECE.SHELL, across: 44, depth: 38, size: 79, turn: 9 },
  { piece: PIECE.COFFER, across: 69, depth: 33, size: 94, turn: -18 },
  { piece: PIECE.CRYSTAL, across: 87, depth: 72, size: 109, turn: 3 },
  { piece: PIECE.GRASS, across: 95, depth: 23, size: 90, turn: -21 },
].map(Object.freeze));

const ORNAMENT_REACH = 1.4; // to either side, in its own units: of the widest, the coral, 1.36

const placeIn = ({ across, depth, size }, width, height) => ({ x: width * across / 100, y: height * (0.96 - depth * 0.00122),
  unit: min(height * 0.121, width * 0.08) * size / 100 * (1.14 - depth * 0.0038) });

// ornamentPlace(ornament, { width, height, span }) -> { x, y, unit, pane }: where it stands, the pixels to its unit, and on which
// display. It is smaller the farther back it stands.
export function ornamentPlace(ornament, { width, height, span }) {
  if (!span) return { ...placeIn(ornament, width, height), pane: 0 };
  const { x, y, unit } = placeIn(ornament, span.whole, 1);
  const stands = keepWhole(span, x, ORNAMENT_REACH * unit);
  return { x: stands.x * span.wide, y: y * height, unit: unit * height * stands.size, pane: stands.pane };
}

// The three ornaments that are higher than the empty tank's text stands (index.js), and how far each reaches to both sides, in its
// own units.
const TALL = [[0, 1.18], [4, 0.91], [5, 0.89]];

// roomForText(view, need) -> { from, to }: on a page of a tank across several displays, the stretch between these ornaments, in
// the page's pixels, that holds the place nearest to its middle where a text of that width is clear of them. Where none is wide
// enough, the widest.
export function roomForText(view, need) {
  const { left, across } = view.span;
  const taken = TALL.map(([index, reach]) => ({ ...ornamentPlace(ORNAMENTS[index], view), reach })).filter(({ pane }) => isHere(view, pane))
    .map(({ x, unit, reach }) => [x - reach * unit - left, x + reach * unit - left]).toSorted(([a], [b]) => a - b);
  const rooms = [...taken, [across]].map(([to], i) => ({ from: i === 0 ? 0 : taken[i - 1][1], to })).filter(({ from, to }) => to > from);
  const awayFrom = ({ from, to }) => (to - from < need ? across + need - (to - from) : max(0, from + need / 2 - across / 2, across / 2 - (to - need / 2)));
  return rooms.reduce((best, room) => (awayFrom(room) < awayFrom(best) ? room : best));
}

// randomStream(seed) -> a function that gives the study's random numbers, from 0 up to 1, in the same order every time.
export function randomStream(seed) {
  let state = seed;
  return () => {
    state = (Math.imul(1664525, state) + 1013904223) >>> 0;
    return state / 4294967296;
  };
}

const BACKDROP_SEED = 293;
const TILT = 0.15; // how far most of the backdrop leans
const STREAKS = 313; // broken reflections under the surface
const TIERS = [0.18, 0.36, 0.87]; // the stone tiers' strength, from the farthest to the nearest
const KELP_TURNS = [0.3, -0.14, 1.2, 0.77];
const STARS = [[0.069, 0.924, 0.027], [0.353, 0.933, 0.019], [0.801, 0.941, 0.031], [0.62, 0.868, 0.016],
  [0.191, 0.965, 0.011]]; // across, down and size
const FRONT_CORNERS = [0.17, 0.12]; // where loose feathers lie: so far from the left and the right end, in displays

// The rock overhang's lower edge at u, a share of a display from its own side, as a share of the height. side is -1 for the
// right-hand overhang, which is drawn mirrored, and 1 for the left.
export const overhang = (u, side) => 0.185 * max(0, 1 - u * 2.68) ** 1.65 + 0.006 * cos(71 * u + side);

// The size the sea floor's details are drawn at. A wide tank does not make them larger.
export const reefRadius = (width, height) => min(width / 1.62, height);

// How near to an end of the tank u is, counted in displays from its left end: 1 there, and 0 from half a display on.
const endOf = (u, spread) => max(0, 1 - 2 * min(u, spread - u));

const standing = (piece, x, y, unit, yaw, alpha = 1, tilt = TILT) => ({ piece, x, y, scaleX: unit, scaleY: unit, yaw, tilt, alpha });

// Broken reflections of the surface: ellipses, x, y, and half their width and height.
function streaks({ width, height, spread }, rand) {
  const d = reefRadius(width, height) / 585;
  return Array.from({ length: round(STREAKS * spread) }, () => {
    const x = rand() * width;
    const y = 0.109 * height * rand() ** 3;
    return { x, y, rx: d * (5 + rand() * 44), ry: d * (0.4 + rand() * 1.2) };
  });
}

// Three tiers of stone. Their spacing depends on the width of the glass, and they grow towards its ends.
function* tiers({ display, height, spread }, rand) {
  for (const [k, alpha] of TIERS.entries()) {
    for (let j = -1; j <= 13 * spread + 1; j++) {
      const u = (j + rand() * 0.49) / 13;
      const edge = min(1, endOf(u, spread)) ** 4;
      yield standing(PIECE.ROCKS, u * display, height * (0.817 + 0.014 * k),
        height * (0.12 + rand() * 0.144 + edge * 0.55) * (1 - k * 0.133), ((j + k) % 4) * 0.75, alpha);
    }
  }
}

// One upper corner: hanging kelp, stones that hang over the top edge, and the dark rock they grow from.
function* corner({ width, display, height }, side, rand) {
  const placed = (step) => (side === 1 ? step : { ...step, x: width - step.x, ...(step.scaleX && { scaleX: -step.scaleX }) });
  for (let j = 0; j < 9; j++) {
    const u = (j + 0.25) * 0.039;
    const unit = height * (0.043 + (1 - u * 2.63) ** 2 * (0.153 + 0.152 * rand()));
    const y = height * overhang(u, side) + unit * 1.09;
    yield placed(standing(PIECE.KELP, display * u, y, unit, KELP_TURNS[j % 4], 0.8, 0.1));
    if (j % 2 === 0) yield placed({ paint: 'lantern', x: display * u, y: y - 0.19 * unit, radius: 0.21 * unit });
  }
  for (let j = 0; j < 10; j++) {
    const u = j * 0.04;
    const unit = height * (0.056 + 0.123 * (1 - u * 2.65) ** 2);
    const stone = standing(PIECE.ROCKS, display * u, -0.062 * height, unit, j % 2 ? 0.75 : 0, 0.91);
    yield placed({ ...stone, scaleY: -stone.scaleY });
  }
  yield { paint: 'overhang', side };
}

// A row of feathers along the foot of the tiers.
function* garden({ width, height, spread }, rand) {
  const radius = reefRadius(width, height);
  const count = ceil(width / radius * 10);
  for (let j = 0; j <= count; j++) {
    const u = (j + rand() * 0.5) / count;
    const edge = endOf(u * spread, spread) ** 5;
    yield standing(PIECE.FEATHERS, width * u, height * (0.83 + 0.02 * rand()), radius * (0.065 + 0.067 * rand() + 0.2 * edge),
      (j % 3 - 1) * 0.46, 0.54);
  }
}

// The sea floor covers the glass from side to side, whatever its shape: the study draws it 4.28 units wide in a picture 1600
// by 240, and stretches that over the width and 32.6% of the height.
const sand = ({ width, height }) => ({ piece: PIECE.SAND, x: width / 2, y: height * (0.78 + 0.326 / 2), scaleX: width / 4.28,
  scaleY: height * 0.326 * 1600 / (240 * 4.28), yaw: 0, tilt: 0.398, alpha: 1 });

// Starfish, and loose feathers in the two front corners.
function* floorLife({ width, display, height, spread }, rand) {
  const radius = reefRadius(width, height);
  for (const [u, v, size] of STARS) yield standing(PIECE.STAR, width * u, height * v, radius * size, 0, 0.85, 0.58);
  for (let j = 0; j < 10 * spread; j++) {
    const u = rand() * spread;
    if (u > FRONT_CORNERS[0] && u < spread - FRONT_CORNERS[1]) continue;
    yield standing(PIECE.FEATHERS, display * u, height * (0.883 + rand() * 0.046), radius * (0.05 + rand() * 0.045),
      j % 2 ? 0.46 : 0, 0.87);
  }
}

function arrangement(width, height, spread) {
  const rand = randomStream(BACKDROP_SEED);
  const tank = { width, height, spread, display: width / spread }; // the width that the study's arrangement is made for
  return [
    { paint: 'water', streaks: streaks(tank, rand) },
    ...tiers(tank, rand),
    ...corner(tank, -1, rand),
    ...corner(tank, 1, rand),
    ...garden(tank, rand),
    sand(tank),
    { paint: 'haze' },
    ...floorLife(tank, rand),
    { paint: 'vignette' },
  ];
}

// A step of a tank one high in a page's pixels: so many to its height, sideways and down.
function inPixels({ x, y, scaleX, scaleY, radius, streaks: list, ...step }, wide, high) {
  return { ...step, ...(x !== undefined && { x: x * wide, y: y * high }), ...(scaleX !== undefined && { scaleX: scaleX * wide, scaleY: scaleY * high }),
    ...(radius !== undefined && { radius: radius * high }), ...(list && { streaks: list.map((s) => ({ x: s.x * wide, y: s.y * high, rx: s.rx * wide, ry: s.ry * high })) }) };
}

// backdropPlan(width, height, span) -> everything in the backdrop, from the back to the front: pieces, and { paint } for what
// light.js paints there. It is the same every time, because its random numbers are, and with a span the same on every page.
export function backdropPlan(width, height, span = null) {
  if (!span) return arrangement(width, height, 1);
  return arrangement(span.whole, 1, span.spread).map((step) => inPixels(step, span.wide, height));
}
