// Where everything in the Moonbell reef stands, ported from the December 19 art study (art/moonbell-hd/: layout.js for the
// ornaments, lagoon.js for the backdrop). Only the study's default arrangement: nothing here can be moved by the player.
//
// Places are in the tank's own pixels, x from the left and y down from the top. A piece (reef-mesh.js) stands with its point
// (0, 0, 0) at x, y, drawn scaleX and scaleY pixels to its unit. A negative scale mirrors it or hangs it upside down. yaw
// turns it around its upright axis and tilt leans its top towards the glass, in radians.

const { abs, ceil, cos, max, min } = Math;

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

// ornamentPlace(ornament, width, height) -> { x, y, unit }: where it stands, and the pixels to its unit. It is smaller the
// farther back it stands.
export function ornamentPlace({ across, depth, size }, width, height) {
  return { x: width * across / 100, y: height * (0.96 - depth * 0.00122),
    unit: min(height * 0.121, width * 0.08) * size / 100 * (1.14 - depth * 0.0038) };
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
const OPEN_FLOOR = [0.17, 0.88]; // no loose feathers between these shares of the width

// The rock overhang's lower edge at u, a share of the width from its own side, as a share of the height. side is -1 for the
// right-hand overhang, which is drawn mirrored, and 1 for the left.
export const overhang = (u, side) => 0.185 * max(0, 1 - u * 2.68) ** 1.65 + 0.006 * cos(71 * u + side);

// The size the sea floor's details are drawn at. A wide tank does not make them larger.
export const reefRadius = (width, height) => min(width / 1.62, height);

const standing = (piece, x, y, unit, yaw, alpha = 1, tilt = TILT) => ({ piece, x, y, scaleX: unit, scaleY: unit, yaw, tilt, alpha });

// Broken reflections of the surface: ellipses, x, y, and half their width and height.
function streaks(width, height, rand) {
  const d = reefRadius(width, height) / 585;
  return Array.from({ length: STREAKS }, () => {
    const x = rand() * width;
    const y = 0.109 * height * rand() ** 3;
    return { x, y, rx: d * (5 + rand() * 44), ry: d * (0.4 + rand() * 1.2) };
  });
}

// Three tiers of stone. Their spacing depends on the width of the glass, and they grow towards its sides.
function* tiers(width, height, rand) {
  for (const [k, alpha] of TIERS.entries()) {
    for (let j = -1; j <= 14; j++) {
      const u = (j + rand() * 0.49) / 13;
      const edge = min(1, abs(2 * u - 1)) ** 4;
      yield standing(PIECE.ROCKS, u * width, height * (0.817 + 0.014 * k),
        height * (0.12 + rand() * 0.144 + edge * 0.55) * (1 - k * 0.133), ((j + k) % 4) * 0.75, alpha);
    }
  }
}

// One upper corner: hanging kelp, stones that hang over the top edge, and the dark rock they grow from.
function* corner(width, height, side, rand) {
  const placed = (step) => (side === 1 ? step : { ...step, x: width - step.x, ...(step.scaleX && { scaleX: -step.scaleX }) });
  for (let j = 0; j < 9; j++) {
    const u = (j + 0.25) * 0.039;
    const unit = height * (0.043 + (1 - u * 2.63) ** 2 * (0.153 + 0.152 * rand()));
    const y = height * overhang(u, side) + unit * 1.09;
    yield placed(standing(PIECE.KELP, width * u, y, unit, KELP_TURNS[j % 4], 0.8, 0.1));
    if (j % 2 === 0) yield placed({ paint: 'lantern', x: width * u, y: y - 0.19 * unit, radius: 0.21 * unit });
  }
  for (let j = 0; j < 10; j++) {
    const u = j * 0.04;
    const unit = height * (0.056 + 0.123 * (1 - u * 2.65) ** 2);
    const stone = standing(PIECE.ROCKS, width * u, -0.062 * height, unit, j % 2 ? 0.75 : 0, 0.91);
    yield placed({ ...stone, scaleY: -stone.scaleY });
  }
  yield { paint: 'overhang', side };
}

// A row of feathers along the foot of the tiers.
function* garden(width, height, rand) {
  const radius = reefRadius(width, height);
  const count = ceil(width / radius * 10);
  for (let j = 0; j <= count; j++) {
    const u = (j + rand() * 0.5) / count;
    const edge = abs(u * 2 - 1) ** 5;
    yield standing(PIECE.FEATHERS, width * u, height * (0.83 + 0.02 * rand()), radius * (0.065 + 0.067 * rand() + 0.2 * edge),
      (j % 3 - 1) * 0.46, 0.54);
  }
}

// The sea floor covers the glass from side to side, whatever its shape: the study draws it 4.28 units wide in a picture 1600
// by 240, and stretches that over the width and 32.6% of the height.
const sand = (width, height) => ({ piece: PIECE.SAND, x: width / 2, y: height * (0.78 + 0.326 / 2), scaleX: width / 4.28,
  scaleY: height * 0.326 * 1600 / (240 * 4.28), yaw: 0, tilt: 0.398, alpha: 1 });

// Starfish, and loose feathers in the two front corners.
function* floorLife(width, height, rand) {
  const radius = reefRadius(width, height);
  for (const [u, v, size] of STARS) yield standing(PIECE.STAR, width * u, height * v, radius * size, 0, 0.85, 0.58);
  for (let j = 0; j < 10; j++) {
    const u = rand();
    if (u > OPEN_FLOOR[0] && u < OPEN_FLOOR[1]) continue;
    yield standing(PIECE.FEATHERS, width * u, height * (0.883 + rand() * 0.046), radius * (0.05 + rand() * 0.045),
      j % 2 ? 0.46 : 0, 0.87);
  }
}

// backdropPlan(width, height) -> everything in the backdrop, from the back to the front: pieces, and { paint } for what
// light.js paints there. It is the same every time, because its random numbers are.
export function backdropPlan(width, height) {
  const rand = randomStream(BACKDROP_SEED);
  return [
    { paint: 'water', streaks: streaks(width, height, rand) },
    ...tiers(width, height, rand),
    ...corner(width, height, -1, rand),
    ...corner(width, height, 1, rand),
    ...garden(width, height, rand),
    sand(width, height),
    { paint: 'haze' },
    ...floorLife(width, height, rand),
    { paint: 'vignette' },
  ];
}
