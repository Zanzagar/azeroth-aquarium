// How a Moonbell HD fish moves, and where on the glass it is drawn: the art study's numbers (art/moonbell-hd/build_fish.py,
// pose(), and page.html, repaint()), without any drawing. What the bend does to a fish's surface is in fish.js's shader.

const { PI, abs, cos, max, min, sin } = Math;

export const BEAT_SECONDS = 4 / 3; // one beat of a tail, at pace 1 (species.js)

// The study kept eight poses of a beat and blended them with a cubic B-spline. shareOf(pose, at) is the share of one of them at a
// moment of the beat, at from 0 to 8. The blend weakens a wave: to ONCE of its strength when it swings once a beat, and to
// TWICE when it swings twice.
const POSES = 8;
export const ONCE = (2 + cos(PI / 4)) / 3;
export const TWICE = 2 / 3;
function shareOf(pose, at) {
  const away = abs((at - pose + 1.5 * POSES) % POSES - POSES / 2); // round the beat, the shorter way
  return away <= 1 ? (4 - 6 * away ** 2 + 3 * away ** 3) / 6 : max(0, 2 - away) ** 3 / 6;
}

// The spine behind a fish's neck, as points a fixed distance apart along it, with four numbers each: how far along the fish the
// point is, how far to its side, and the sine and cosine of the angle there.
export const SPINE_PIECES = 32;
export const SPINE_LENGTH = 2; // longer than any fish reaches behind its neck
const CUTS = 16; // steps to each piece while the curve is added up

// How each model's spine swings: sway is the most it turns, in radians, grow is added to that for each unit along it, and
// wave is how fast the swing runs down it.
const FINNED = { sway: 0.5, grow: 0, wave: 3.7 };
const SPINES = new Map([
  [6308, { ...FINNED, sway: 0.34 }], // catfish
  [13890, { ...FINNED, sway: 0.24 }], // armorfish
  [8959, { ...FINNED, sway: 0.215 }], // halibut
  [6361, { ...FINNED, sway: 0.32 }], // albacore
  [251524, { ...FINNED, sway: 0.59 }], // whimsyfin
  [13757, { sway: 0.27, grow: 0.45, wave: 6.7 }], // eel
]);

// The points in one pose. Adding up angles keeps the spine's length, so a tail never stretches.
function spineAt(model, joint, phase) {
  const { sway, grow, wave } = SPINES.get(model) ?? FINNED;
  const step = SPINE_LENGTH / SPINE_PIECES / CUTS;
  const angleAt = (t) => (sway + grow * t) * min(1, t * 2.5) * sin(phase - t * wave);
  let [along, side] = [joint, 0];
  const points = [along, side, 0, 1];
  for (let i = 1; i <= SPINE_PIECES * CUTS; i += 1) {
    const angle = angleAt((i - 0.5) * step);
    along -= step * cos(angle);
    side += step * sin(angle);
    if (i % CUTS === 0) points.push(along, side, sin(angleAt(i * step)), cos(angleAt(i * step)));
  }
  return points;
}
const spines = new Map(); // of each model, its eight poses

// bendSpine(model, joint, phase, into): fills into with the spine's points at that phase of the beat.
export function bendSpine(model, joint, phase, into) {
  if (!spines.has(model)) spines.set(model, Array.from({ length: POSES }, (_, k) => spineAt(model, joint, k * 2 * PI / POSES)));
  into.fill(0);
  for (const [k, points] of spines.get(model).entries()) {
    const share = shareOf(k, phase / (2 * PI) * POSES);
    if (share > 0) for (let i = 0; i < into.length; i += 1) into[i] += share * points[i];
  }
}

// What moves on one model only, by how much: the whimsyfin's trailing fins, the nightfin's crest, the halibut's fringe and
// the eel's rise and fall.
const STILL = Object.freeze([0, 0, 0, 0]);
const FRILLS = new Map([
  [251524, Object.freeze([0.095 * TWICE, 0, 0, 0])],
  [13759, Object.freeze([0, 0.052 * ONCE, 0, 0])],
  [8959, Object.freeze([0, 0, 0.062 * ONCE, 0])],
  [13757, Object.freeze([0, 0, 0, 0.04 * ONCE])],
]);
export const frillsOf = (model) => FRILLS.get(model) ?? STILL;

const GLANCE = -0.075; // every fish is seen from a little beside it, and from a little above
export const TILT = -0.075;

// placeOf({ x, y, z }, { width, height, spread, end }) -> where the study draws a fish that the simulation has there: its middle in the
// page's pixels, and size, the pixels to one unit of it. It moves the fish inwards, so that the whole body stays behind the
// glass at both ends of the tank. That is not enough for a fish that drifted on while frames came late, and the study has no such
// margin at the lower edge, so ROOM keeps those in. Only a fish of Sim/Motion.lua's surface style may come out of the water, at
// the top. The simulation is not touched.
//
// In a tank across several displays, spread of them wide (../panes.js), it moves them inwards by the same share of the width as on
// one display. So a fish swims at the same pace there, and stays that much farther from the two ends. Where the display at an end
// is narrow, that would keep them off it. end is the width of the narrower of those two, and they come to its outer quarter
// (TUNABLE: near enough to its end, and still not cut).
//
// TUNABLE, in a fish's units from its middle: a whimsyfin that turns swings its tail 1.19 of them, the halibut's fringe hangs
// down 0.57, and a rim takes 0.03 at most.
const ROOM = Object.freeze({ beside: 1.23, below: 0.6 });
export function placeOf({ x, y, z }, { width, height, spread = 1, end = width }) {
  const size = min(width, height) * (0.148 - 0.052 * z);
  const margin = max(0, min(0.18, 0.25 * end / width, 1.32 * size * spread / width - 0.047));
  const beside = ROOM.beside * size;
  return { x: max(beside, min(width - beside, (margin + (1 - 2 * margin) * x) * width)),
    y: min(height - ROOM.below * size, (1 - (0.043 + 0.9 * y)) * height), size };
}

// headingOf(turned, beat) -> the angle a fish is seen at. turned runs from 0, facing right, to 1, facing left, and between
// them the fish comes round with its face towards the glass. beat is in seconds at pace 1: the head sways a little with it.
export const headingOf = (turned, beat) => PI * turned * turned * (3 - 2 * turned) + GLANCE + 0.057 * sin(2.3 * beat);

// offsetsOf(species, kinds, positions) -> how far ahead each fish is in its beat, in seconds at pace 1, so that twins never
// beat in step. species are numbers, the same for twins; kinds are texts, the same only for twins that nobody can tell apart;
// positions are the simulation's. Which twin gets which beat depends on its kind, and for the same kind on where it is when it
// is first seen, but never on its place in the list, by which the simulation gives out the first places.
const GOLDEN = 0.618034; // spreads any number of twins evenly over a beat
export function offsetsOf(species, kinds, positions) {
  const at = (i, axis) => positions[4 * i + axis] || 0;
  const byKind = (a, b) => (kinds[a] === kinds[b] ? 0 : kinds[a] < kinds[b] ? -1 : 1);
  const byPlace = (a, b) => at(a, 0) - at(b, 0) || at(a, 1) - at(b, 1) || at(a, 2) - at(b, 2) || at(a, 3) - at(b, 3); // 3: facing
  const inOrder = kinds.map((_, i) => i).sort((a, b) => byKind(a, b) || byPlace(a, b));
  const twins = new Map(); // how many of each species came before
  const offsets = [];
  for (const i of inOrder) {
    const before = twins.get(species[i]) ?? 0;
    twins.set(species[i], before + 1);
    offsets[i] = BEAT_SECONDS * ((species[i] + before) * GOLDEN % 1);
  }
  return offsets;
}

// The angle of the beat, kept small: a night has thousands of beats, and the graphics card counts with few digits.
export const phaseOf = (beat) => 2 * PI * (beat / BEAT_SECONDS % 1);

// towards(value, goal, step): value moved to goal by step at most.
export const towards = (value, goal, step) => (abs(goal - value) <= step ? goal : value + (goal > value ? step : -step));
