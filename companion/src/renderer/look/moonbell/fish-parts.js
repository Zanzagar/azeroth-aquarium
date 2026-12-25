// The tools every Moonbell HD fish is sculpted with: colours, the body's loft, fins, eyes, barbels and painted marks,
// and the finished surface. A readable port of the shared half of the art study's art/moonbell-hd/sculpt.py, which the
// owner chose (docs/design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25). fish-mesh.js holds the fish.
//
// Axes, as in the study: x runs from the tail to the snout, y is a fish's breadth and z points up. With the snout to the
// right, the side at -y faces the viewer. A fish is about two units long.

import { FONT_COLORS, QUALITY_COLORS } from '../../palette.js';

const TAU = 2 * Math.PI;
export const SIDES = Object.freeze([-1, 1]); // a fish's two flanks: y = -1 and y = +1

// Points and colours are arrays of three numbers.
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const between = (a, b) => [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const times = (v, k) => [v[0] * k, v[1] * k, v[2] * k];
const unit = (v) => times(v, 1 / Math.max(Math.sqrt(v[0] * v[0] + v[1] * v[1] + v[2] * v[2]), 1e-10));

// Colours are [red, green, blue] from 0 to 1. mix gives a with `share` of b blended in.
export const mix = (a, b, share) => [0, 1, 2].map((k) => a[k] + (b[k] - a[k]) * share);

// The colour at t (0 to 1) along a row of evenly spaced colours. mix also blends points, so a ramp can be a path.
export function ramp(colours, t) {
  const u = Math.max(0, Math.min(1, t)) * (colours.length - 1);
  const i = Math.min(colours.length - 2, Math.trunc(u));
  return mix(colours[i], colours[i + 1], u - i);
}

// Freezes a set of colours, and every colour or row of colours in it: fish share them, so nobody may change one.
export function freezeColours(set) {
  for (const value of Object.values(set)) if (typeof value === 'object') freezeColours(value);
  return Object.freeze(set);
}

// Every colour of the fish, mixed as the study mixed it from Blizzard's palette (palette.js cites each source).
const unitRgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255);
const deep = [0.02, 0.1, 0.2]; // AzerothAquarium/UI/TankWindow.lua's deep water, which palette.js keeps rounded to #051A33
const gold = unitRgb(FONT_COLORS.normal);
const white = unitRgb(FONT_COLORS.highlight);
const red = unitRgb(FONT_COLORS.red);
const [, , green, blue, violet, orange] = QUALITY_COLORS.map(unitRgb);
const ink = times(deep, 0.42);
const aqua = mix(blue, green, 0.42);
const jade = mix(aqua, white, 0.35);
const wine = mix(mix(red, violet, 0.26), ink, 0.55);
const sky = mix(blue, white, 0.46);
export const PIGMENTS = freezeColours({
  white, gold, red, green, blue, violet, orange, deep, ink, aqua, jade, wine, sky,
  cream: mix(gold, white, 0.66),
  bronze: mix(orange, deep, 0.48),
  mint: mix(jade, white, 0.56),
  ruby: mix(red, wine, 0.36),
  night: mix(mix(blue, violet, 0.47), ink, 0.64),
  ice: mix(sky, white, 0.7),
});
const { cream, bronze } = PIGMENTS;

// How finely the round parts are cut. The levels differ in these loop counts only, so every shape, mark and colour
// stays where it is. `full` is the study's; middle and low are for a slower graphics card or a crowded tank.
// tubeSides, strokeSteps and bossSides multiply the counts a part asks for.
export const DETAILS = Object.freeze({
  full: Object.freeze({ tubeSides: 3, strokeSteps: 2, bossSides: 3, spotSides: 24, rayPoints: 18, loftCuts: 4, ringSides: 72 }),
  middle: Object.freeze({ tubeSides: 2, strokeSteps: 1, bossSides: 2, spotSides: 16, rayPoints: 12, loftCuts: 2, ringSides: 48 }),
  low: Object.freeze({ tubeSides: 1, strokeSteps: 1, bossSides: 2, spotSides: 12, rayPoints: 10, loftCuts: 2, ringSides: 36 }),
});

// The study's own subdivisions of the body between two cross sections: marks are painted at these places.
const MARKS_PER_SPAN = 4;

// A point of the Bezier curve that `points` control.
function curvePoint(points, t) {
  let row = points;
  while (row.length > 1) row = row.slice(1).map((point, i) => mix(row[i], point, t));
  return row[0];
}

// steps(n, f): f(0), f(1 / n), ... f(1).
export const steps = (n, f) => Array.from({ length: n + 1 }, (_, i) => f(i / n));

const CANCELLED = 1e-6; // normals that add up to less than this point nowhere

// A smooth normal at every vertex: the normals of the faces that meet there, each weighted by its angle at the vertex.
// It is Blender's rule, which made the study's normals. `faces` holds four corners a face, the last -1 for a triangle.
// Where a flat fin folds back over itself those normals cancel out, and the vertex takes the normal of one of its faces.
function smoothNormals(positions, faces) {
  const normals = new Float64Array(positions.length);
  const ofOneFace = new Float64Array(positions.length);
  const point = (i) => [positions[3 * i], positions[3 * i + 1], positions[3 * i + 2]];
  for (let i = 0; i < faces.length; i += 4) {
    const corners = faces.slice(i, faces[i + 3] < 0 ? i + 3 : i + 4);
    const points = corners.map(point);
    const edges = points.map((from, k) => unit(between(from, points[(k + 1) % points.length])));
    // The cross product of a quad's diagonals. In a triangle, whose fourth corner is its first, it is that of two sides.
    const normal = unit(cross(between(points[0], points[2]), between(points[1], points[3] ?? points[0])));
    corners.forEach((corner, k) => {
      const [incoming, outgoing] = [edges[(k + points.length - 1) % points.length], edges[k]];
      const cosine = -(incoming[0] * outgoing[0] + incoming[1] * outgoing[1] + incoming[2] * outgoing[2]);
      const angle = Math.acos(Math.max(-1, Math.min(1, cosine)));
      for (let axis = 0; axis < 3; axis += 1) normals[3 * corner + axis] += normal[axis] * angle;
      ofOneFace.set(normal, 3 * corner);
    });
  }
  for (let i = 0; i < normals.length; i += 3) {
    const sum = normals.subarray(i, i + 3);
    normals.set(Math.hypot(...sum) < CANCELLED ? ofOneFace.subarray(i, i + 3) : unit(sum), i);
  }
  return normals;
}

// What a fish is painted with. Without a coat every part keeps the study's dyes. A coat is for a fish that borrows
// another's shape: its own plain colours from belly to back, on its fins, on its trim (barbels, spines, plate rims, the
// gill's edge) and in its iris, and none of the marks painted on the shape's first owner. See species.js.
const STUDY_PAINT = Object.freeze({
  marks: true,
  body: (dyes) => dyes,
  fins: (dyes) => dyes,
  trim: (dyes) => dyes,
  plate: (dyes) => dyes, // { face, bevel: a dye for each corner }
  iris: (dye) => dye,
});

const plainPaint = ({ belly, side, back, fins, trim, iris }) => ({
  marks: false,
  body: () => [belly, belly, side, back, back],
  fins: () => fins,
  trim: (dyes) => dyes.map(() => trim),
  plate: ({ bevel }) => ({ face: side, bevel: bevel.map(() => back) }),
  iris: () => iris,
});

// createSculptor(sections, detail, coat) -> the tools for one fish. sections are the body's cross sections from tail to
// snout, each [x, height of its centre, half height, half breadth]; detail is a row of DETAILS; coat is null or a coat.
export function createSculptor(sections, detail, coat = null) {
  const paint = coat ? plainPaint(coat) : STUDY_PAINT;
  const positions = [];
  const colours = [];
  const faces = []; // four corners each; a triangle's fourth is -1

  function addPoint(point, colour) {
    positions.push(point[0], point[1], point[2]);
    colours.push(colour[0], colour[1], colour[2]);
    return positions.length / 3 - 1;
  }

  // The strip of faces between two rows of points. A closed row is a ring; flip turns the strip's outside round.
  function join(a, b, { closed = true, flip = false } = {}) {
    for (let i = closed ? 0 : 1; i < a.length; i += 1) {
      const last = i === 0 ? a.length - 1 : i - 1;
      if (flip) faces.push(b[last], b[i], a[i], a[last]);
      else faces.push(a[last], a[i], b[i], b[last]);
    }
  }

  // Closes a ring with a fan of triangles to one point.
  function closeRing(ring, point, colour, flip = false) {
    const middle = addPoint(point, colour);
    for (let i = 0; i < ring.length; i += 1) {
      const last = i === 0 ? ring.length - 1 : i - 1;
      if (flip) faces.push(middle, ring[i], ring[last], -1);
      else faces.push(ring[last], ring[i], middle, -1);
    }
  }

  // The body's cross section at x: [height of its centre, half height, half breadth], on a smooth curve through the
  // given sections.
  function sectionAt(x) {
    let i = 0;
    while (i < sections.length - 2 && x > sections[i + 1][0]) i += 1;
    const [from, to] = [sections[i], sections[i + 1]];
    const before = sections[Math.max(0, i - 1)];
    const after = sections[Math.min(sections.length - 1, i + 2)];
    const span = to[0] - from[0];
    const u = Math.max(0, Math.min(1, (x - from[0]) / span));
    return [1, 2, 3].map((k) => from[k] + (to[k] - from[k]) * u * u * (3 - 2 * u)
      + span * u * (1 - u) * ((1 - u) * (to[k] - before[k]) / (to[0] - before[0]) - u * (after[k] - from[k]) / (after[0] - from[0])));
  }

  // A point on the body's skin: at x, from the belly (level -1) to the back (level 1), raised off the skin by `lift`.
  function onFlank(x, level, side, lift = 0) {
    const [middle, halfHeight, halfBreadth] = sectionAt(x);
    return [x, side * (halfBreadth * Math.sqrt(Math.max(0, 1 - level * level)) + lift), middle + halfHeight * level];
  }

  // The places along the body where the study paints its marks.
  const markPlaces = sections.slice(1).flatMap((to, i) => Array.from({ length: MARKS_PER_SPAN },
    (_, j) => sections[i][0] + (to[0] - sections[i][0]) * j / MARKS_PER_SPAN));
  markPlaces.push(sections.at(-1)[0]);

  // The body: rings through the cross sections, painted from belly to back with `dyes`, with a blush on the cheek.
  function body(dyes, { blush = cream, blushAt = 0.57 } = {}) {
    const skin = paint.body(dyes);
    const cheekDye = coat ? coat.belly : blush;
    const cuts = detail.loftCuts;
    const places = markPlaces.slice(1).flatMap((to, i) => Array.from({ length: cuts },
      (_, j) => markPlaces[i] + (to - markPlaces[i]) * j / cuts));
    places.push(markPlaces.at(-1));
    let previous = null;
    for (const x of places) {
      const [middle, halfHeight, halfBreadth] = sectionAt(x);
      const ring = [];
      for (let j = 0; j < detail.ringSides; j += 1) {
        const angle = j * TAU / detail.ringSides;
        const level = Math.sin(angle);
        const cheek = Math.exp(-(((x - blushAt) / 0.17) ** 2) - ((level + 0.23) / 0.4) ** 2);
        const colour = mix(ramp(skin, 0.5 + 0.5 * level), cheekDye, 0.31 * cheek);
        ring.push(addPoint([x, halfBreadth * Math.cos(angle), middle + halfHeight * level], colour));
      }
      if (previous) join(previous, ring);
      else closeRing(ring, [x - 0.004, 0, middle], skin[3], true);
      previous = ring;
    }
    const tip = places.at(-1);
    closeRing(previous, [tip + 0.005, 0, sectionAt(tip)[0]], skin[3]);
  }

  // A round tube along a path. Its radius and colour run through `radii` and `dyes` from start to end. The path may not
  // set out straight along y, the direction its first ring is measured from.
  function tube(path, radii, dyes, sides = 6) {
    const count = sides * detail.tubeSides;
    let across = [0, 1, 0]; // carried from ring to ring, so the tube never twists where the path turns upright
    let previous = null;
    path.forEach((centre, i) => {
      const t = i / (path.length - 1);
      const along = unit(between(path[Math.max(0, i - 1)], path[Math.min(path.length - 1, i + 1)]));
      const up = unit(cross(along, across));
      across = cross(up, along);
      const q = t * (radii.length - 1);
      const k = Math.min(radii.length - 2, Math.trunc(q));
      const radius = radii[k] + (radii[k + 1] - radii[k]) * (q - k);
      const colour = ramp(dyes, t);
      const ring = [];
      for (let j = 0; j < count; j += 1) {
        const [c, s] = [Math.cos(TAU * j / count), Math.sin(TAU * j / count)];
        ring.push(addPoint([0, 1, 2].map((axis) => centre[axis] + radius * (across[axis] * c + up[axis] * s)), colour));
      }
      if (previous) join(previous, ring);
      else closeRing(ring, centre, dyes[0], true);
      previous = ring;
    });
    closeRing(previous, path.at(-1), dyes.at(-1));
  }

  // A tube along the smooth curve that `controls` pull on: barbels, spines, arms and legs.
  function stroke(controls, radii, dyes, sides = 6, length = 12) {
    tube(steps(length * detail.strokeSteps, (t) => curvePoint(controls, t)), radii, paint.trim(dyes), sides);
  }

  // A round relief on one flank: rows of [share of the radius, height, colour] from its rim to its middle. A pair of
  // colours runs from the lower edge to the upper one; the last row has one colour, which its middle takes too.
  function boss([x, y, z], side, radius, rows, sides = 20) {
    const count = sides * detail.bossSides;
    let previous = null;
    for (const [share, height, paint] of rows) {
      const ring = [];
      for (let j = 0; j < count; j += 1) {
        const angle = TAU * j / count;
        const colour = Array.isArray(paint[0]) ? mix(paint[0], paint[1], (Math.sin(angle) + 1) * 0.5) : paint;
        ring.push(addPoint([x + Math.cos(angle) * radius * share, side * (y + height * radius),
          z + Math.sin(angle) * radius * share], colour));
      }
      if (previous) join(previous, ring, { flip: side > 0 });
      previous = ring;
    }
    const [, height, colour] = rows.at(-1);
    closeRing(previous, [x, side * (y + (height + 0.02) * radius), z], colour, side > 0);
  }

  // An eye on each flank: an incised rim, an enamel iris, a raised pupil and three catchlights.
  function eyes(x, z, radius, irisDye, glowDye) {
    const iris = paint.iris(irisDye);
    const [glow] = paint.trim([glowDye]);
    const [middle, halfHeight, halfBreadth] = sectionAt(x);
    const y = halfBreadth * Math.sqrt(1 - ((z - middle) / halfHeight) ** 2) + 0.019;
    const rows = [[1.15, -0.68, ink], [1.14, -0.08, [bronze, glow]], [1.08, 0.03, [glow, cream]], [0.98, 0.12, ink],
      [0.89, 0.16, ink], [0.85, 0.19, [glow, iris]], [0.71, 0.25, [cream, iris]], [0.615, 0.28, ink], [0.53, 0.325, ink],
      [0.33, 0.36, ink]];
    const catchlights = [[-0.235, 0.34, 0.205, white], [0.18, 0.16, 0.081, white], [0.38, -0.42, 0.082, glow]];
    for (const side of SIDES) {
      boss([x, y, z], side, radius, rows);
      for (const [dx, dz, size, colour] of catchlights) {
        boss([x + dx * radius, y + 0.385 * radius, z + dz * radius], side, radius * size,
          [[1, 0, colour], [0.68, 0.15, colour]], 10);
      }
    }
  }

  // A mark: a painted band on the flank along [x, level, half width] places.
  function ribbon(path, side, shades, lift = 0.005) {
    if (!paint.marks) return;
    let previous = null;
    path.forEach(([x, level, width], i) => {
      const colour = ramp(shades, i / (path.length - 1));
      const row = SIDES.map((edge) => addPoint(onFlank(x, level + edge * width, side, lift), colour));
      if (previous) join(previous, row, { closed: false, flip: side < 0 });
      previous = row;
    });
  }

  // A mark: an oval spot on the flank, reaching `halfLength` along the body and `halfHeight` levels up and down from its
  // middle, and leaning by `lean`.
  function spot(x, level, side, halfLength, halfHeight, dye, lean = 0) {
    if (!paint.marks) return;
    const ring = [];
    for (let i = 0; i < detail.spotSides; i += 1) {
      const angle = i * TAU / detail.spotSides;
      const [c, s] = [Math.cos(angle), Math.sin(angle)];
      ring.push(addPoint(onFlank(x + halfLength * (c + lean * s), level + halfHeight * s, side, 0.009), dye));
    }
    closeRing(ring, onFlank(x, level, side, 0.012), mix(dye, white, 0.15), side > 0);
  }

  // A fin: rays from the root line (rootA to rootB) to each tip, and a web between them that falls short of the tips.
  // `bow` bends the whole fin; `rib` is the rays' colour.
  function fin(rootA, rootB, tips, finDyes, ribDye, { bow = [0, 0, 0], flip = false } = {}) {
    const dyes = paint.fins(finDyes);
    const [rib] = paint.trim([ribDye]);
    const last = 2 * tips.length - 2;
    const points = detail.rayPoints;
    let previous = null;
    for (let i = 0; i <= last; i += 1) {
      const isRay = i % 2 === 0;
      const tipIndex = Math.trunc(i / 2);
      const root = mix(rootA, rootB, i / last);
      const tip = isRay ? tips[tipIndex] : mix(root, mix(tips[tipIndex], tips[tipIndex + 1], 0.5), 0.84);
      const beam = Array.from({ length: points }, (_, j) => {
        const f = j / (points - 1);
        return add(mix(root, tip, f), times(bow, 4 * f * (1 - f)));
      });
      const row = beam.map((point, j) => {
        const colour = ramp(dyes, j / (points - 1));
        return addPoint(point, isRay ? mix(colour, rib, 0.22) : colour);
      });
      if (previous) join(previous, row, { closed: false, flip });
      previous = row;
      if (isRay) tube(beam, [0.0075, 0.005, 0.0013], [dyes[0], rib, dyes.at(-1)], 4);
    }
  }

  // The gill cover's edge and the mouth on both flanks. `gill` and `corner` (of the mouth) and `nose` are places along
  // the body, `lip` is the mouth's level at the nose.
  function face({ gill, corner, nose, lip, scale = 1, accent = gold }) {
    const [gillEdge] = paint.trim([accent]);
    for (const side of SIDES) {
      for (const [dx, dye] of [[0, ink], [0.022 * scale, gillEdge]]) {
        const edge = steps(12, (t) => onFlank(gill + dx - 0.052 * scale * Math.sin(Math.PI * t), 0.481 - 1.065 * t, side,
          0.009));
        tube(edge, [0.002, 0.011 * scale, 0.003], [dye, dye], 5);
      }
      const mouth = steps(11, (t) => onFlank(corner + (nose - corner) * t, 0.018 * (1 - t) + lip * Math.sin(1.6 * t), side, 0.007));
      mouth.push([nose + 0.006, 0, mouth.at(-1)[2]]);
      tube(mouth, [0.004, 0.011 * scale, 0.009 * scale], [ink, ink], 6);
    }
  }

  // The finished surface, as arrays a graphics card takes: positions, normals and colours hold three numbers a vertex,
  // indices three vertices a triangle. reach holds one number a vertex: reachAt(x, y), or 0 where that is negative.
  function finish(reachAt) {
    const reach = Float32Array.from({ length: positions.length / 3 },
      (_, i) => Math.max(0, reachAt(positions[3 * i], positions[3 * i + 1])));
    const indices = [];
    for (let i = 0; i < faces.length; i += 4) {
      indices.push(faces[i], faces[i + 1], faces[i + 2]);
      if (faces[i + 3] >= 0) indices.push(faces[i], faces[i + 2], faces[i + 3]);
    }
    return {
      positions: Float32Array.from(positions),
      normals: Float32Array.from(smoothNormals(positions, faces)),
      colours: Float32Array.from(colours),
      reach,
      indices: Uint16Array.from(indices), // 16 bits: the largest fish has 33,788 vertices
    };
  }

  return { paint, markPlaces, addPoint, join, closeRing, sectionAt, onFlank, body, tube, stroke, boss, eyes, ribbon, spot, fin, face, finish };
}
