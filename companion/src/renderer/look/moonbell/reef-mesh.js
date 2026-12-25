// The Moonbell reef's twelve scenery shapes, made from arithmetic when they are asked for: no model file ships. Ported
// from the December 19 art study (art/moonbell-hd/tide.js; docs/design/owner-forks.md, "Moonbell HD is the desktop tank's
// look"), and equal to it number for number (test/renderer/look-mesh.test.js). All of it is original work.
//
// A piece stands on y = 0 with +y up and +z towards the glass, about two units tall. The random numbers come from a stream
// seeded by the piece, so a piece is the same every time, and every call that draws one must keep its place in the order.

import { randomStream } from './layout.js';

// What the light does on each surface: the fragment shader in reef.js reads these numbers.
export const MATERIAL = Object.freeze({
  SATIN: 0, METAL: 1, NACRE: 2, LUMINOUS: 3, CUT_STONE: 4, BLADE: 5, WATER_GLASS: 6, SEABED: 7,
});
const { SATIN, METAL, NACRE, LUMINOUS, CUT_STONE, BLADE, WATER_GLASS, SEABED } = MATERIAL;

// Vertices are ten floats: position, normal, colour (0 to 1) and material.
export const FLOATS_PER_VERTEX = 10;

const { sin, cos, PI, abs, max, min, floor, round, hypot } = Math;
const TURN = 2 * PI;

// The study's own colours, which the owner approved with the look.
const GOLD = 0xed9531;
const SUN = 0xffcf5a;
const CREAM = 0xfff1ae;
const BRASS = 0xa14f27;
const NAVY = 0x143158;
const TEAL = 0x138d91;
const JADE = 0x36fada;

// Points, directions and colours are [x, y, z] and [r, g, b] arrays; a colour may also be a 0xRRGGBB number.
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]];
const subtract = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const scale = (a, k) => [a[0] * k, a[1] * k, a[2] * k];
const cross = ([x, y, z], [a, b, c]) => [y * c - z * b, z * a - x * c, x * b - y * a];
const unit = (v) => scale(v, 1 / (hypot(v[0], v[1], v[2]) || 1));
const turnZ = ([x, y, z], angle) => [x * cos(angle) - y * sin(angle), x * sin(angle) + y * cos(angle), z];
const rgb = (colour) => (typeof colour === 'number' ? [colour >> 16, (colour >> 8) & 255, colour & 255] : colour);
const blend = (a, b, share) => add(scale(rgb(a), 1 - share), scale(rgb(b), share));
const ramp = (a, b, c, t) => (t < 0.5 ? blend(a, b, t * 2) : blend(b, c, 2 * t - 1));

// Colours that change over a surface take (u, v, point), as grid gives them.
const polished = (u, v, p) => ramp(BRASS, GOLD, 0xffdc78, 0.54 + 0.28 * sin(4 * p[1] + 1.2 * p[0]));

// sculptor(seed) -> the tools a piece is made with, and mesh() for what they have made so far.
function sculptor(seed) {
  const vertices = [];
  const indices = [];
  const rand = randomStream(seed);
  const pick = (list) => list[floor(rand() * list.length)];

  // A surface of columns by rows squares over point(u, v), u and v from 0 to 1. closed joins its first and last column;
  // flipped turns its outside to the other side. Squares with no area leave no triangle.
  function grid(columns, rows, point, colour, { material = SATIN, closed = false, flipped = false } = {}) {
    const first = vertices.length / FLOATS_PER_VERTEX;
    const stride = columns + 1;
    const points = [];
    for (let j = 0; j <= rows; j++) for (let i = 0; i <= columns; i++) points.push(point(i / columns, j / rows));

    function triangle(a, b, c) {
      const [x, y, z] = cross(subtract(points[b], points[a]), subtract(points[c], points[a]));
      if (x * x + y * y + z * z > 1e-22) indices.push(first + a, first + (flipped ? c : b), first + (flipped ? b : c));
    }
    function alongRow(i, j) {
      const after = i === columns ? (closed ? 1 : columns) : i + 1;
      const before = i === 0 ? (closed ? columns - 1 : 0) : i - 1;
      return subtract(points[j * stride + after], points[j * stride + before]);
    }
    function normalAt(i, j) {
      const k = j * stride + i;
      let across = alongRow(i, j);
      // A row that shrinks to a point has no direction of its own: take its neighbour's.
      if (abs(across[0]) + abs(across[1]) + abs(across[2]) < 1e-10) across = alongRow(i, j === rows ? j - 1 : j + 1);
      const up = subtract(points[j < rows ? k + stride : k], points[j ? k - stride : k]);
      let normal = unit(cross(across, up));
      if (hypot(normal[0], normal[1], normal[2]) < 0.999) normal = [0, 1, 0];
      return flipped ? scale(normal, -1) : normal;
    }

    for (let j = 0; j <= rows; j++) {
      for (let i = 0; i <= columns; i++) {
        const k = j * stride + i;
        const p = points[k];
        const n = normalAt(i, j);
        const c = rgb(typeof colour === 'function' ? colour(i / columns, j / rows, p) : colour);
        vertices.push(p[0], p[1], p[2], n[0], n[1], n[2], c[0] / 255, c[1] / 255, c[2] / 255, material);
        if (i && j) {
          triangle(k - stride - 1, k - stride, k);
          triangle(k - stride - 1, k, k - 1);
        }
      }
    }
  }

  // An egg around centre with the three half-widths of radii, leaning by angle.
  function oval(centre, radii, colour, { material = SATIN, sides = 16, angle = 0 } = {}) {
    grid(sides, max(5, floor(sides * 0.6)), (u, t) => {
      const k = sin(PI * t);
      const p = [radii[0] * k * cos(u * TURN), -radii[1] * cos(PI * t), radii[2] * k * sin(u * TURN)];
      return add(centre, turnZ(p, angle));
    }, colour, { material, closed: true, flipped: true });
  }
  // A small ball. Most of them glow.
  const bead = (centre, radius, colour, { material = LUMINOUS, sides = 12 } = {}) => (
    oval(centre, [radius, radius, radius], colour, { material, sides }));

  // A round pipe along path(t). Each ring's frame follows on from the one before, so the pipe never twists suddenly.
  function tube(path, radius, colour, { material = SATIN, sides = 8, rings = 14 } = {}) {
    const frames = [];
    let side;
    for (let j = 0; j <= rings; j++) {
      const t = j / rings;
      const along = unit(subtract(path(min(1, t + 0.0001)), path(max(0, t - 0.0001))));
      side ??= abs(along[2]) < 0.92 ? [0, 0, 1] : [1, 0, 0];
      const other = unit(cross(along, side));
      side = unit(cross(other, along));
      frames.push([path(t), side, other]);
    }
    grid(sides, rings, (u, t) => {
      const [p, x, y] = frames[round(t * rings)];
      const r = typeof radius === 'function' ? radius(t) : radius;
      return add(p, add(scale(x, r * cos(u * TURN)), scale(y, r * sin(u * TURN))));
    }, colour, { material, closed: true });
  }
  const rod = (a, b, radius, colour, { material = SATIN, sides = 9 } = {}) => (
    tube((t) => add(a, scale(subtract(b, a), t)), radius, colour, { material, sides, rings: 2 }));
  // Part of a circle that faces the glass, from one angle to another.
  const arc = ([x, y, z], size, from, to, radius, colour, { material = METAL, rings = 36 } = {}) => tube((t) => {
    const angle = from + (to - from) * t;
    return [x + size * cos(angle), y + size * sin(angle), z];
  }, radius, colour, { material, sides: 10, rings });

  // A box with quarter-round edges. bend moves its points, to make arch stones and lid slats.
  function block(centre, half, bevel, colour, { material = SATIN, bend = (p) => p } = {}) {
    const b = min(bevel, ...half.map((k) => k * 0.94));
    const inside = half.map((k) => k - b);
    const along = (u, k) => (u < 0.5 ? -inside[k] - b * (1 - u * 2) : inside[k] + b * (u * 2 - 1));
    for (let axis = 0; axis < 3; axis++) {
      for (const side of [-1, 1]) {
        grid(7, 7, (u, v) => {
          const q = [];
          q[axis] = side * half[axis];
          q[(axis + 1) % 3] = along(u, (axis + 1) % 3);
          q[(axis + 2) % 3] = along(v, (axis + 2) % 3);
          const nearest = q.map((x, i) => max(-inside[i], min(inside[i], x)));
          return bend(add(centre, add(nearest, scale(unit(subtract(q, nearest)), b))));
        }, colour, { material, flipped: side < 0 });
      }
    }
  }

  // A pointed leaf from root, leaning by angle and curling towards the glass by curl.
  function petal(root, angle, height, width, curl, colour, { material = BLADE } = {}) {
    grid(10, 11, (u, t) => {
      const k = sin(t * PI) ** 0.73;
      const p = [width * cos(TURN * u) * k, height * t, curl * t * t + width * 0.28 * sin(TURN * u) * k];
      return add(root, turnZ(p, angle));
    }, colour, { material, closed: true, flipped: true });
  }
  function tuft(root, height) {
    for (let k = -3; k <= 3; k++) {
      petal(add(root, [k * 0.018, 0, 0]), k * 0.33, height * (0.62 + rand() * 0.48), height * 0.104, (rand() - 0.42) * height,
        (u, t) => ramp(0x18215a, TEAL, 0x41dec4, t));
    }
  }

  // A rounded, uneven stone, paler towards its top.
  function stone(centre, radii, colour, { sides = 14 } = {}) {
    const a = TURN * rand();
    grid(sides, floor(sides * 0.63), (u, t) => {
      const k = sin(PI * t) ** 0.69 * (1 + 0.074 * cos(5 * u * TURN + a) + 0.03 * sin(9 * u * TURN + t * 9));
      return add(centre, [radii[0] * k * cos(u * TURN),
        -radii[1] * cos(t * PI) + 0.12 * radii[1] * k * sin(TURN * u * 3 + a), radii[2] * k * sin(u * TURN)]);
    }, (u, t) => ramp(0x101632, colour, blend(colour, 0x91ffeb, 0.45), t), { closed: true, flipped: true });
  }

  // The bed of pebbles an ornament stands on.
  function base(radius, { plants = true } = {}) {
    stone([0, 0.044, -0.02], [radius, 0.095, radius * 0.50], 0x224364, { sides: 34 });
    for (let j = 0; j < 24; j++) {
      const a = j * 2.4;
      const k = radius * (0.48 + 0.47 * rand());
      const x = k * cos(a);
      const z = k * 0.52 * sin(a);
      stone([x, 0.047 + rand() * 0.025, z], [0.06 + rand() * 0.146, 0.06 + rand() * 0.077, 0.072 + rand() * 0.11],
        pick([0x235072, 0x3a7194, 0x386883, 0x574d8d, 0x18868e]), { sides: 12 });
    }
    if (plants) for (const s of [-1, 1]) tuft([s * radius * 0.91, 0.088, 0.015], 0.205 + rand() * 0.17);
    for (let i = 0; i < 10; i++) {
      bead([(rand() - 0.5) * radius * 1.84, 0.11 + rand() * 0.08, (rand() - 0.5) * radius], 0.024 + rand() * 0.018,
        rand() > 0.45 ? 0xeafbe0 : JADE, { material: NACRE, sides: 9 });
    }
  }

  // A starfish: five ridged rays with their tips turned up, and beads along them.
  function star(centre, radius, heading = 0) {
    for (let i = 0; i < 5; i++) {
      const direction = heading + TURN * i / 5;
      const at = (x, y, t) => {
        const u = x + 0.057 * sin(t * 5 + i) * t;
        const v = t * (0.96 + 0.042 * sin(i * 2)) + 0.049;
        return add(centre, scale([u * cos(direction) + v * sin(direction), y + 0.07 * t ** 4 + 0.03 * sin(3 * t),
          v * cos(direction) - u * sin(direction)], radius));
      };
      const height = (t) => 0.322 * (1 - t) ** 0.79;
      grid(30, 31, (u, t) => {
        const k = cos(u * TURN);
        const h = sin(u * TURN);
        return at(k * 0.265 * (1 - t) ** 0.74 * (1 + 0.024 * cos(46 * t)),
          height(t) * (0.396 + 0.42 * h + 0.184 * max(0, h) ** 8), t);
      }, (u, t) => blend(ramp(0xa62250, 0xff6250, 0xffbb62, t), 0xffe7a9,
        0.54 * abs(cos(u * TURN)) ** 7 + 0.12 * sin(32 * t) ** 4), { closed: true });
      for (let k = 1; k <= 6; k++) {
        const t = 0.16 + k * 0.12;
        bead(at(0, height(t), t), radius * (0.05 - 0.005 * k), CREAM, { material: NACRE });
        for (const side of [-1, 1]) {
          bead(at(side * 0.135 * (1 - t) ** 0.74, height(t) * 0.786, t - 0.03), radius * (0.023 - 0.002 * k), 0xffb154,
            { material: METAL, sides: 9 });
        }
      }
    }
    oval(add(centre, [0, radius * 0.115, 0]), [radius * 0.32, radius * 0.188, radius * 0.32], 0xf45f49, { sides: 24 });
    for (let j = 0; j < 10; j++) {
      bead(add(centre, scale([0.134 * cos(TURN * j / 10), 0.314, 0.134 * sin(TURN * j / 10)], radius)), 0.024 * radius, CREAM,
        { material: NACRE, sides: 11 });
    }
    oval(add(centre, [0, radius * 0.323, 0]), [radius * 0.092, radius * 0.037, radius * 0.092], 0xffbe62,
      { material: NACRE, sides: 18 });
  }

  // A cut crystal: eight flat sides from a narrow foot to a point, leaning sideways by lean.
  function jewel(foot, radius, height, lean, colour) {
    const hues = [blend(colour, 0x341677, 0.66), blend(colour, 0x5534b4, 0.36), colour, blend(colour, 0xc1fbff, 0.46), 0xe0ffff];
    const sideHues = [hues[0], hues[1], hues[2], hues[2], hues[3]];
    const levels = [[0, 0.62], [0.106, 0.91], [0.68, 1], [0.744, 0.945], [0.92, 0.418], [1, 0.022]]; // height, width
    for (let j = 0; j < 8; j++) {
      const corner = (next, level) => {
        const [y, k] = levels[level];
        const a = TURN * j / 8 + TURN * next / 8;
        return add(foot, [radius * k * cos(a) + y * lean, height * y, radius * k * sin(a)]);
      };
      for (let k = 0; k < 5; k++) {
        grid(3, 4, (u, t) => {
          const s = t * 4 + k * 4;
          const level = min(4, floor(s / 4));
          const v = s / 4 - level;
          const edge = (next) => add(scale(corner(next, level), 1 - v), scale(corner(next, level + 1), v));
          return add(scale(edge(0), 1 - u), scale(edge(1), u));
        }, (u, t) => blend(sideHues[k], hues[j % 3 + 2], 0.19 + 0.65 * t + 0.07 * u), { material: CUT_STONE, flipped: true });
      }
      if (j % 2 === 0) {
        rod(corner(0, 1), corner(0, 2), radius * 0.025, blend(colour, 0xeaffff, 0.72), { material: LUMINOUS, sides: 6 });
      }
    }
  }

  return { rand, pick, grid, oval, bead, tube, rod, arc, block, petal, tuft, stone, base, star, jewel,
    mesh: () => ({ vertices: new Float32Array(vertices), indices: new Uint32Array(indices) }) };
}

function tideArch({ oval, bead, tube, rod, arc, block, petal, tuft, base, star }) {
  const cut = (u, v, [x, y]) => ramp(0x1b3153, 0x33768a, 0x55b4b7,
    0.45 + 0.18 * cos(y * 4.8 + x * 5) + 0.035 * sin(y * 23 + x * 16));
  const crown = 1.33; // the height the arch springs from

  function pillar(s) {
    const x = 0.69 * s;
    for (let j = 0; j < 3; j++) block([x, 0.44 + j * 0.28, 0], [0.195, 0.143, 0.21], 0.023, cut);
    for (const [y, w, h] of [[0.17, 0.314, 0.115], [0.32, 0.264, 0.055], [1.146, 0.24, 0.067], [1.276, 0.296, 0.079]]) {
      block([x, y, 0], [w, h, w * 0.95], 0.03, cut);
      block([x, y + h * 0.58, 0], [w + 0.006, 0.021, w * 0.95 + 0.009], 0.012, polished, { material: METAL });
    }
    for (const z of [-1, 1]) {
      block([x, 0.712, z * 0.213], [0.12, 0.335, 0.027], 0.021, NAVY);
      for (const j of [-1, 1]) {
        rod([x + 0.143 * j, 0.377, z * 0.207], [x + 0.143 * j, 1.087, z * 0.207], 0.018, GOLD, { material: METAL });
      }
      for (const a of [-1, 1]) {
        tube((t) => [x + 0.086 * a * sin(PI * t), 0.427 + 0.578 * t, 0.251 * z], 0.014, 0x7cdac8, { material: METAL });
      }
      for (let j = -1; j <= 1; j++) {
        oval([x, 0.717 + j * 0.132, z * 0.253], [0.037, 0.062, 0.022], j === 0 ? JADE : SUN, { material: LUMINOUS, sides: 12 });
      }
    }
    tuft([x + s * 0.24, 0.104, 0.173], 0.38);
    for (let i = 0; i < 4; i++) {
      oval([s * (0.445 + 0.144 * i), 1.355, 0.161], [0.098, 0.053, 0.193], i % 2 ? 0x0db4a4 : 0x70cab8, { sides: 14 });
    }
  }

  function vault() {
    const stones = 13;
    const keystone = 6;
    for (let j = 0; j < stones; j++) {
      const a = PI * (j + 0.5) / stones;
      block([0, 0, 0], [PI / 26 - 0.003, j === keystone ? 0.237 : 0.189, 0.243], 0.021,
        j === keystone ? polished : j % 2 ? 0x316075 : 0x527f95, { material: j === keystone ? METAL : SATIN,
          bend: ([u, v, z]) => [(0.681 + v) * cos(a + u), crown + (0.681 + v) * sin(a + u), z] });
      if (j === keystone) continue;
      for (const s of [-1, 1]) {
        oval([0.704 * cos(a), crown + 0.704 * sin(a), s * 0.249], [0.033, 0.068, 0.021], j % 2 ? 0x4decca : 0xfad268,
          { material: METAL, sides: 12, angle: a - PI / 2 });
      }
    }
  }

  function trim(z) {
    for (const r of [0.498, 0.835]) arc([0, crown, z], r, 0, PI, 0.022, SUN, { rings: 72 });
    arc([0, crown, z], 0.798, 0, PI, 0.011, TEAL, { material: SATIN, rings: 70 });
    for (const j of [-1, 1]) {
      for (let n = 0; n < 3; n++) {
        petal([0, 2.064, z], j * (0.37 + n * 0.38), 0.286 - n * 0.047, 0.047, z * 0.32, polished, { material: METAL });
      }
    }
    oval([0, 2.084, z * 1.12], [0.138, 0.201, 0.085], SUN, { material: METAL, sides: 24 });
    oval([0, 2.09, z * 1.34], [0.091, 0.149, 0.077], (u, t) => ramp(0x046385, 0x14d9b3, 0xaaffee, t),
      { material: LUMINOUS, sides: 28 });
  }

  function pendant() {
    for (let k = 0; k < 7; k++) bead([0, 1.64 + k * 0.037, 0], 0.024, k % 2 ? GOLD : SUN, { material: METAL, sides: 10 });
    for (let i = 0; i < 2; i++) arc([0, 1.456, 0], 0.191, i * PI, (i + 1) * PI, 0.016, SUN);
    oval([0, 1.46, 0], [0.125, 0.167, 0.117], (u, t) => ramp(0x00a7ff, 0x49ffe0, 0xeaffda, t), { material: LUMINOUS, sides: 32 });
    bead([0, 1.211, 0], 0.049, CREAM, { material: NACRE });
  }

  base(0.96, { plants: false });
  for (const s of [-1, 1]) pillar(s);
  vault();
  for (const z of [-0.249, 0.249]) trim(z);
  pendant();
  star([-0.59, 0.117, 0.318], 0.206, 1.6);
}

function fanCoral({ rand, pick, oval, bead, tube, base }) {
  const tips = [0xff5078, 0xfa4059, 0xf65e6c, 0xff6874];

  function bud(q, r) {
    for (let j = 0; j < 5; j++) {
      const v = TURN * j / 5;
      oval(add(q, [r * 0.72 * cos(v), r * 0.62, r * 0.72 * sin(v)]), [r * 0.42, r * 0.75, r * 0.44],
        j % 2 ? 0xff9963 : 0xffe290, { sides: 7, angle: -0.5 * cos(v) });
    }
    bead(add(q, [0, r * 1.23, 0]), r * 0.53, 0xffefd0, { sides: 8 });
  }
  // One tapering, curving branch with knobs along it. It forks in two until splits runs out, and then buds.
  function branch(p, angle, length, r, splits, tone) {
    const dx = sin(angle) * length;
    const dy = cos(angle) * length;
    const dz = (rand() - 0.45) * 0.44 * length;
    const bend = length * (rand() - 0.5) * 0.48;
    const path = (t) => add(p, [dx * t + bend * sin(PI * t), dy * t, dz * t + 0.034 * sin(PI * t)]);
    const q = path(1);
    const top = splits ? pick(tips) : 0xffc07e;
    tube(path, (t) => r * (1 - 0.34 * t + 0.06 * cos(10 * t)), (u, t) => blend(tone, top, t + 0.035 * sin(TURN * u * 5)),
      { sides: splits ? 12 : 8, rings: splits ? 10 : 6 });
    oval(q, [r * 0.8, r * 0.92, r * 0.84], top, { sides: splits ? 12 : 9 });
    if (!splits) {
      bud(q, r);
      return;
    }
    for (let j = 0; j < 4; j++) {
      const v = path((j + 1) * 0.18);
      const u = TURN * j * 0.38;
      bead(add(v, [cos(u) * r * 0.74, 0, sin(u) * r * 0.74]), min(r * 0.38, 0.019), j % 2 ? 0xffbb82 : 0xe94368,
        { material: SATIN, sides: 7 });
    }
    branch(q, angle * 0.83 - 0.22 - rand() * 0.36, length * (0.77 + rand() * 0.2), r * 0.737, splits - 1, top);
    branch(q, angle * 0.72 + 0.21 + rand() * 0.49, length * (0.74 + rand() * 0.22), r * 0.72, splits - 1, top);
  }

  base(0.61);
  for (const s of [-1, 0, 1]) branch([s * 0.146, 0.122, 0], s * 1.03, s ? 0.306 : 0.485, s ? 0.078 : 0.105, 4, 0xb51c59);
  // A smaller network grows in front of the main fan.
  branch([-0.113, 0.08, 0.197], -0.72, 0.24, 0.063, 3, 0xe94445);
  branch([0.122, 0.07, 0.2], 0.68, 0.22, 0.061, 3, 0xd9337d);
}

function pearlShell({ grid, oval, bead, tube, base }) {
  const flutes = 13;

  // Both valves grow out from the same hinge. at(u, t, k) is a point on one: u along the lip, t from the hinge to the
  // lip, k from the inside to the outside. The fluting continues over the thick lip onto the back.
  const valve = (rear) => (u, t, k) => {
    const v = (u - 0.5) * 2.52;
    const flute = cos(TURN * u * 13);
    const ridge = 0.5 + 0.5 * flute;
    const s = t * (1 - 0.044 * ridge);
    const dent = 0.071 * flute * t + 0.006 * sin(t * 130) * t;
    const x = 1.056 * s * sin(v);
    const f = s * cos(v);
    return rear
      ? [x, 0.216 + 1.314 * f + 0.27 * s * abs(sin(v)), -0.365 - 0.19 * f + 0.4 * s * (v / 1.3) ** 2 + dent + k * 0.052]
      : [x, 0.196 + 0.227 * s * s + 0.071 * s ** 6 + dent * 0.58 + k * 0.055, -0.294 + f * 1.07 + 0.31 * s * abs(sin(v))];
  };
  function half(at) {
    for (const side of [-1, 1]) {
      grid(182, 28, (u, t) => at(u, t, side), (u, t) => {
        const q = sin(TURN * 13 * u) * 0.05 + 0.03 * sin(t * 135) + 0.25 * cos(TURN * u * 13);
        return side === -1 ? ramp(0x361776, 0x7541ca, 0xc17bff, 0.19 + 0.56 * t + q)
          : ramp(0x522079, 0xc665d8, 0xffc891, min(1, 0.125 + 0.73 * t + q * 0.47));
      }, { material: NACRE });
    }
    grid(182, 5, (u, v) => at(u, 1, 2 * v - 1), polished, { material: METAL });
    tube((t) => at(t, 1, 1), 0.021, 0xffd382, { material: METAL, rings: 192 });
    for (let i = 0; i <= flutes; i++) {
      const u = i / flutes;
      tube((t) => at(u, 0.085 + t * 0.912, 1.1), (t) => 0.007 + 0.006 * t, 0xffdceb, { material: NACRE, sides: 7, rings: 18 });
      bead(at(u, 1, 1.05), 0.043, CREAM, { material: NACRE });
    }
    for (let i = 0; i < flutes; i++) bead(at((i + 0.5) / flutes, 1, 1.08), 0.02, 0xffd35a, { material: METAL, sides: 8 });
  }
  function cushion() {
    oval([0, 0.385, 0.21], [0.542, 0.132, 0.435], 0xaa4d99, { material: NACRE, sides: 32 });
    tube((t) => [0.462 * cos(TURN * t), 0.451, 0.212 + 0.342 * sin(TURN * t)], 0.023, GOLD, { material: METAL, rings: 48 });
    for (let j = 0; j < 24; j++) {
      bead([0.466 * cos(j * TURN / 24), 0.479, 0.21 + 0.356 * sin(j * TURN / 24)], 0.039, j % 2 ? CREAM : 0xffabd9,
        { material: NACRE, sides: 9 });
    }
  }
  function pearl() {
    oval([0, 0.837, 0.174], [0.411, 0.423, 0.412],
      (u, t) => ramp(0x9b65cf, 0xfbddea, 0xebfdfd, t + 0.054 * cos(TURN * u * 3)), { material: NACRE, sides: 80 });
    // Its two highlights.
    oval([-0.133, 1.076, 0.482], [0.056, 0.036, 0.029], 0xffffff, { material: LUMINOUS, sides: 18, angle: 0.45 });
    bead([-0.041, 1.038, 0.53], 0.023, 0xfdfff6, { sides: 14 });
  }

  base(0.82);
  for (const rear of [true, false]) half(valve(rear));
  cushion();
  pearl();
}

function lostCoffer({ rand, grid, oval, bead, tube, rod, arc, block, petal, stone, base, jewel }) {
  const timber = (u, t, p) => blend(0x672642, 0xdf7531,
    0.5 + 0.27 * cos(35 * p[1] + 0.51 * sin(p[0] * 8)) + 0.11 * sin(27 * p[0] + p[1] * 12));
  const metal = { material: METAL };
  // The open lid leans back: y goes from 0 at the hinge to 1 at its edge.
  const lid = ([x, y, z]) => [x, 0.761 + 0.77 * sin(y * 1.54), -0.48 - 0.255 * y - 0.19 * sin(y * PI) + z];
  const lidMetal = { material: METAL, bend: lid };
  const quilting = (u, t) => abs(sin(u * PI * 7) * sin(t * PI * 4));
  // The height of the treasure over the chest's floor plan.
  const heap = (x, z) => (1 - x * x * 1.26) * (0.92 - 2 * z * z);

  function coin(centre, r, angle) {
    const profile = [[0, -1], [0.93, -1], [1, -0.48], [1, 0.48], [0.93, 1], [0, 1]]; // radius, height
    grid(18, 5, (u, t) => {
      const [across, up] = profile[round(t * 5)];
      const k = across * r;
      return add(centre, turnZ([k * sin(u * TURN), r * 0.18 * up, k * cos(TURN * u)], angle));
    }, (u, t) => (t > 0.6 ? 0xffdb63 : GOLD), { material: METAL, closed: true });
  }
  function box() {
    block([0, 0.427, 0], [0.846, 0.304, 0.497], 0.04, 0x5b263e);
    for (let i = 0; i < 4; i++) {
      const y = 0.212 + 0.145 * i;
      block([0, y, 0], [0.854, 0.069, 0.505], 0.015, timber);
      for (let k = 0; k < 3; k++) {
        const a = rand() * 0.63 - 0.68;
        tube((t) => [a + t * 0.72, y + 0.026 * (k - 1) + 0.005 * cos(t * 14 + i), 0.507], (t) => 0.004 * sin(t * PI),
          i % 2 ? 0x7b3736 : 0xf39838, { sides: 5, rings: 19 });
      }
    }
    block([0, 0.142, 0], [0.906, 0.05, 0.55], 0.021, polished, metal);
    for (const side of [-1, 1]) {
      block([0, 0.718, 0.514 * side], [0.906, 0.05, 0.039], 0.021, polished, metal);
      block([0.864 * side, 0.718, 0], [0.042, 0.05, 0.475], 0.018, polished, metal);
    }
    // A dimmer mound underneath the loose coins closes the gaps around the jewels.
    grid(46, 30, (u, t) => {
      const x = (u - 0.5) * 1.65;
      const z = (t - 0.5) * 0.96;
      return [x, 0.741 + 0.213 * heap(x, z) + 0.018 * cos(33 * z + 3 * sin(x * 21)), z];
    }, (u, t) => blend(0x854122, 0xe58d28, 0.54 + 0.28 * sin(34 * u) * cos(29 * t)), { material: METAL, flipped: true });
  }
  function openLid() {
    for (let j = 0; j < 7; j++) block([0, (j + 0.5) / 7, 0], [0.85, 0.069, 0.066], 0.018, timber, { bend: lid });
    // Its inside is lined with quilted velvet.
    grid(52, 24, (u, t) => lid([(u - 0.5) * 1.55, t * 0.84 + 0.084, 0.085 + 0.019 * quilting(u, t)]),
      (u, t) => blend(0x571842, 0xae3c55, 0.67 * quilting(u, t)));
    for (let i = 1; i < 7; i++) {
      for (let j = 1; j < 4; j++) bead(lid([(i / 7 - 0.5) * 1.55, j * 0.21 + 0.084, 0.092]), 0.024, GOLD, { material: METAL, sides: 9 });
    }
    for (const k of [0, 1]) block([0, k, 0], [0.888, 0.043, 0.111], 0.02, SUN, lidMetal);
  }
  function fittings(s) {
    for (let i = 0; i < 2; i++) {
      const x = s * (0.793 - i * 0.357);
      block([x, 0.424, 0], [0.059, 0.336, 0.55], 0.021, polished, metal);
      for (const y of [0.254, 0.581]) bead([x, y, 0.558], 0.042, CREAM, { material: METAL, sides: 11 });
    }
    for (let i = 0; i < 9; i++) block([s * 0.831, (i + 0.5) / 9, 0], [0.054, 0.06, 0.097], 0.013, polished, lidMetal);
    arc([s * 0.924, 0.476, 0.062], 0.122, PI, 2 * PI, 0.026, SUN, { rings: 28 });
    stone([s * 0.656, 0.02, 0.655], [0.203, 0.067, 0.163], 0x35355f, { sides: 16 });
    for (let n = 0; n < 4; n++) coin([s * 0.656, 0.102 + 0.042 * n, 0.666], 0.122, 0.025);
  }
  function clasp() {
    block([0, 0.557, 0.576], [0.192, 0.187, 0.053], 0.044, BRASS, metal);
    for (let j = 0; j < 8; j++) petal([0, 0.566, 0.637], j * PI / 4, j % 2 ? 0.182 : 0.214, 0.069, 0.018, SUN, metal);
    oval([0, 0.565, 0.674], [0.106, 0.119, 0.057], JADE, { material: LUMINOUS, sides: 24 });
    // The keyhole.
    bead([0, 0.585, 0.723], 0.034, NAVY, { material: SATIN, sides: 10 });
    rod([0, 0.58, 0.724], [0, 0.512, 0.729], 0.017, NAVY);
  }
  function treasure() {
    for (let i = 0; i < 152; i++) {
      const x = rand() * 1.47 - 0.74;
      const z = rand() * 0.866 - 0.39;
      const y = 0.749 + rand() * 0.024 + 0.222 * heap(x, z);
      coin([x, y, z], 0.074 + rand() * 0.05, (rand() - 0.5) * 0.95);
    }
    for (let i = 0; i < 9; i++) {
      const x = (i - 4) * 0.157;
      jewel([x, 0.895 - x * x * 0.14, 0.21 * cos(i * 2.3)], 0.075 + rand() * 0.058, 0.173 + 0.16 * rand(), 0.068 * sin(i * 4),
        [0x18fada, 0xfb42ac, 0x9163ff][i % 3]);
    }
    // A string of pearls hangs over the edge.
    for (let i = 0; i < 25; i++) {
      const t = i / 24;
      bead([0.226 + 0.39 * t, 0.995 - 0.84 * t * t, 0.14 + 1.22 * t - 0.651 * t * t], 0.037, 0xffecdd, { material: NACRE });
    }
  }

  base(0.94, { plants: false });
  box();
  openLid();
  for (const s of [-1, 1]) fittings(s);
  clasp();
  treasure();
}

function violetCrystal({ rand, bead, tube, petal, base, jewel }) {
  base(0.764);
  for (const s of [-1, 1]) {
    jewel([s * 0.357, 0.064, -0.183], 0.224, s === 1 ? 1.52 : 1.25, s * 0.322, s === 1 ? 0x8059ff : 0x30afef);
    jewel([s * 0.462, 0.08, 0.015], 0.155, 0.828, s * 0.394, 0x56f9e2);
  }
  jewel([-0.183, 0.07, -0.065], 0.294, 1.933, 0.234, 0x846dff);
  jewel([0.1, 0.064, 0.252], 0.197, 1.181, 0.184, 0xcf6fff);
  jewel([-0.377, 0.057, 0.243], 0.169, 0.944, -0.119, 0x688cff);
  for (let j = -3; j <= 3; j++) {
    jewel([j * 0.172, 0.074, 0.42], 0.082 + rand() * 0.032, 0.223 + rand() * 0.336, j * 0.039, j % 2 ? 0x5ce5df : 0x897fff);
  }
  // Three beaded wires wind around it.
  for (let j = 0; j < 3; j++) {
    const wire = (a) => [0.48 * cos(a), 0.56 + j * 0.22 + 0.154 * cos(a + 0.51) + 0.176 * sin(a), 0.403 * sin(a)];
    tube((t) => wire(TURN * t), 0.012, polished, { material: METAL, sides: 7, rings: 74 });
    for (let i = 0; i < 12; i++) {
      const lit = i % 3 === 0;
      bead(wire(TURN * i / 12), 0.028, lit ? 0x95ffff : SUN, { material: lit ? LUMINOUS : METAL, sides: 9 });
    }
  }
  // The sparkle in front.
  for (let k = 0; k < 4; k++) {
    petal([0.11, 1.365, 0.239], PI * 0.5 * k, k % 2 ? 0.091 : 0.16, 0.026, 0, 0xe5fff9, { material: LUMINOUS });
  }
}

function seaGrass({ rand, grid, bead, tube, petal, base }) {
  function blade(j) {
    const a = j * 2.4;
    const z = 0.68 * sin(a);
    const x = 0.78 * cos(a);
    const h = (1.37 + 0.91 * rand()) * (1 - 0.26 * abs(x) - 0.23 * z);
    const width = 0.15 * rand() + 0.078;
    const at = (u, t) => {
      const k = sin(PI * t) ** 0.71;
      const l = cos(u * TURN);
      const f = sin(u * TURN);
      const twist = a * 0.48 + t * 2.27;
      const edge = k * (0.036 * sin(14 * t + a) + width);
      return [x * (0.16 + 0.91 * t) + 0.162 * t * sin(t * 7 + a) + edge * l * cos(twist),
        h * t + 0.035 * l * k * cos(16 * t),
        z * t * 0.81 + 0.061 * t * cos(t * 8 + a) + edge * l * sin(twist) + width * k * 0.16 * f];
    };
    grid(18, 43, at, (u, t) => ramp(0x082450, j % 2 ? 0x12b698 : 0x229aaf, j % 3 ? 0x65ffbe : 0xecff81,
      min(1, t + 0.13 * cos(TURN * u * 2))), { material: BLADE, closed: true });
    tube((t) => at(0.25, t), (t) => 0.012 * sin(PI * t) ** 0.6, (u, t) => blend(TEAL, 0xc6ee5b, t),
      { material: BLADE, sides: 6, rings: 32 });
    if (j % 3 === 0) for (let k = 0; k < 3; k++) bead(at(0, 0.78 + k * 0.06), 0.024 - 0.004 * k, 0xc3ffff, { sides: 8 });
  }
  function flower(s) {
    const stem = (t) => [s * (0.51 * t + 0.123 * sin(t * 6)), 0.14 + t * (s < 0 ? 1.13 : 0.8), 0.363 + 0.05 * sin(7 * t)];
    tube(stem, 0.019, 0x68deac, { material: BLADE });
    for (let j = 0; j < 9; j++) {
      petal(stem(1), j * TURN / 9, j % 2 ? 0.165 : 0.116, 0.042, 0.072, j % 2 ? 0xffb462 : 0xff717b, { material: NACRE });
    }
    bead(add(stem(1), [0, 0, 0.046]), 0.067, CREAM);
  }

  base(0.655, { plants: false });
  for (let j = 0; j < 25; j++) blade(j);
  for (const s of [-1, 1]) flower(s);
}

function moonJelly({ grid, oval, bead, tube }) {
  // A point on the bell, at angle a, from its top (t = 0) to its rim (t = 1).
  const bell = (a, t) => {
    const r = sin(1.745 * t) * (0.964 + 0.046 * cos(a * 12) * t + 0.014 * cos(a * 24) * t);
    return [r * cos(a), 0.854 * cos(1.72 * t) - 0.045 * t + 0.066 * cos(a * 12) * t ** 7, r * sin(a)];
  };
  function rib(i) {
    const a = TURN * i / 12;
    tube((t) => bell(a, 0.024 + 0.973 * t), (t) => 0.003 + 0.009 * t, 0xf3bfff, { material: LUMINOUS, sides: 7, rings: 32 });
    for (let j = 0; j < 4; j++) {
      bead(bell(a + 0.1 + 0.08 * j, 0.55 + 0.084 * cos(j * 4 + i)), j === 2 ? 0.022 : 0.013, 0xffe4ff, { sides: 7 });
    }
    // The thin tentacle between this rib and the next.
    const q = a + PI / 12;
    const tentacle = (t) => {
      const r = 0.807 - 0.34 * t + 0.094 * sin(t * 11 + i * 0.38);
      return [r * cos(q + t * 0.44) + 0.26 * t * t, -0.09 - (1.32 + 0.9 * (0.5 + 0.5 * sin(i * 4.8))) * t,
        r * sin(q + t * 0.44)];
    };
    tube(tentacle, (t) => 0.013 * (1 - 0.75 * t), i % 2 ? 0xd9b5ff : 0xffa2fa, { material: LUMINOUS, sides: 7, rings: 41 });
    bead(tentacle(1), 0.019, 0xe984ff, { sides: 8 });
    bead(bell(q, 0.917), 0.04, 0xffebff, { sides: 11 });
  }
  // A frilled arm that hangs from the middle.
  function ribbon(i) {
    const a = i * TURN / 5;
    const h = 1.73 + 0.39 * cos(10 * i);
    const at = (t, s) => {
      const f = a + 2.44 * t + 0.49 * sin(t * 9 + i * 0.58);
      const r = 0.194 + 0.118 * t + 0.09 * sin(t * 12 - i) + s * (0.118 + 0.045 * cos(t * 49)) * (1 - t ** 4);
      return [cos(f) * r + 0.27 * t * t, -0.045 - t * h, sin(f) * r];
    };
    grid(9, 67, (u, t) => at(t, 2 * u - 1), (u, t) => ramp(0x7736f0, 0xd695fd, 0xffbbea, t + 0.23 * sin(6 * u)),
      { material: NACRE });
    for (const s of [-1, 1]) tube((t) => at(t, s), (t) => 0.014 - 0.01 * t, 0xfdaaff, { material: LUMINOUS, sides: 6, rings: 54 });
  }

  grid(144, 55, (u, t) => bell(TURN * u, t), (u, t) => ramp(0xffd6ff, 0xba6dff, 0x6331ce, t - 0.093 * sin(12 * TURN * u) * t),
    { material: WATER_GLASS, closed: true });
  for (let i = 0; i < 12; i++) rib(i);
  for (const t of [0.87, 1]) {
    tube((v) => bell(TURN * v, t), t === 1 ? 0.023 : 0.009, 0xffcdff, { material: LUMINOUS, rings: 144 });
  }
  for (let i = 0; i < 5; i++) ribbon(i);
  oval([0, 0.01, 0], [0.422, 0.155, 0.405], 0xc67af1, { material: WATER_GLASS, sides: 30 });
}

function basaltShelf({ rand, grid, stone }) {
  for (let i = 0; i < 6; i++) {
    const x = (i - 2.5) * 0.284;
    const z = rand() * 0.54 - 0.31;
    const r = 0.23 + rand() * 0.159;
    const h = 0.36 + 0.32 * rand() + 0.65 * (1 - abs(x));
    const phase = rand() * TURN;
    grid(42, 25, (u, t) => {
      const a = u * TURN;
      const uneven = 0.94 + 0.053 * sin(5 * a + t * 4 + phase) + 0.06 * cos(8 * a + t * 2) + 0.046 * cos(TURN * t * 4);
      const k = r * (1 - 0.32 * t) * uneven * (1 - 0.25 * t ** 7) * min(1, (1 - t) * 25);
      return [x + 0.08 * t + k * cos(a), h * t + 0.25 * k * t * sin(a + phase), z + k * sin(a)];
    }, (u, t) => ramp(0x100f39, 0x2d3274, i % 2 ? 0x4fb3c0 : 0x7462b8, 0.08 + 0.82 * t ** 3 + 0.051 * sin(17 * t)),
    { closed: true, flipped: true });
  }
  for (let k = 0; k < 8; k++) {
    stone([rand() * 1.3 - 0.65, 0.12, 0.26], [0.286, 0.16 + rand() * 0.34, 0.196], k % 2 ? 0x353768 : 0x2e4471, { sides: 16 });
  }
}

function reefStar({ star }) {
  star([0, 0, 0], 1);
}

function lanternKelp({ rand, oval, bead, tube, rod, petal }) {
  for (let j = 0; j < 7; j++) {
    const h = 0.4 + rand() * 0.97;
    const x = (j - 3) * 0.204;
    const a = j * 1.32;
    const vine = (t) => [x + 0.063 * sin(a + 8 * t), 1.44 - h * t, 0.12 * sin(a + t * 4)];
    tube(vine, (t) => 0.013 + 0.016 * (1 - t), 0x17677e, { material: BLADE, sides: 7, rings: 28 });
    for (let i = 0; i < 5; i++) {
      petal(vine(0.18 + 0.121 * i), (i % 2 ? -1 : 1) * (2.47 + rand() * 0.55), 0.129, 0.027, 0.067, i % 2 ? 0x127988 : 0x105069);
    }
    // The lantern at its end.
    const p = vine(1);
    oval(p, [0.058, 0.113, 0.06], (u, t) => ramp(0x70fadb, 0x21bdcd, 0x094964, t), { material: LUMINOUS });
    oval(add(p, [0, 0.085, 0]), [0.064, 0.048, 0.06], 0x277e7d, { sides: 10 });
    rod(add(p, [0, -0.102, 0]), add(p, [0, -0.153, 0]), 0.006, 0x51caca, { material: LUMINOUS, sides: 7 });
    bead(add(p, [0, -0.153, 0]), 0.022, 0xacfff5, { sides: 8 });
  }
}

function featherGarden({ bead, tube, petal, tuft }) {
  for (let k = -1; k <= 1; k++) {
    const stem = (t) => [k * 0.24 + t * 0.37 * k + 0.123 * sin(5 * t + k), t * (1.16 - 0.43 * abs(k)), 0.13 * sin(4 * t)];
    tube(stem, (t) => 0.02 * (1 - t) + 0.009, 0xd34998, { material: BLADE, rings: 18 });
    for (let i = 1; i < 13; i++) {
      const u = i / 13;
      for (const s of [-1, 1]) {
        const v = (1 - u) * 0.24 + 0.05;
        petal(stem(u), s * (0.66 + 0.28 * sin(i * 7)) - 0.37 * k, v, 0.025 + v * 0.029, s * 0.082,
          (a, t) => ramp(0x41256b, 0xc43696, 0xff96bd, t));
      }
    }
    bead(stem(1), 0.033, 0xffabaa, { sides: 9 });
  }
  tuft([-0.2, 0, 0.188], 0.41);
  tuft([0.273, 0, 0.29], 0.273);
}

function sandRipples({ rand, pick, grid, bead, stone }) {
  grid(230, 106, (u, t) => {
    const x = (u - 0.5) * 4.74;
    const z = (t - 0.5) * 1.13;
    return [x, 0.017 * sin(x * 7 + z * 18) + 0.006 * sin(23 * x + 4 * z) * sin(46 * z) + 0.007 * sin(54 * z + sin(6 * x) * 4), z];
  }, (u, t, [x, y, z]) => ramp(0x1c2758, 0x645590, 0x89acbc,
    0.48 + y * 5 + 0.094 * cos(x * 9 + z * 18) + 0.11 * sin(z * 34 + cos(x * 4))), { material: SEABED, flipped: true });
  for (let i = 0; i < 186; i++) {
    const x = 4.44 * rand() - 2.22;
    const z = rand() - 0.5;
    const k = 0.006 + 0.027 * rand() ** 3;
    stone([x, 0.019, z], [k * 1.36, k * 0.63, k], pick([0x366e83, 0x907299, 0x4ab1ba, 0x794985, 0xe58a91]), { sides: 8 });
  }
  for (let k = 0; k < 115; k++) {
    bead([4.27 * rand() - 2.12, 0.024, rand() - 0.5], 0.0016 + rand() * 0.003, 0xffeeb7, { material: NACRE, sides: 6 });
  }
}

// In the study's order. A piece's place in this list is its seed and its number in PIECE (layout.js).
const PIECES = [
  ['Tide arch', tideArch], ['Fan coral', fanCoral], ['Pearl shell', pearlShell], ['Lost coffer', lostCoffer],
  ['Violet crystal', violetCrystal], ['Sea grass', seaGrass], ['Moon jelly', moonJelly], ['Basalt shelf', basaltShelf],
  ['Reef star', reefStar], ['Lantern kelp', lanternKelp], ['Feather garden', featherGarden], ['Sand ripples', sandRipples],
];
export const PIECE_NAMES = Object.freeze(PIECES.map(([name]) => name));

const FIRST_SEED = 98171;
const SEED_STEP = 320;

// buildPiece(index) -> { vertices: Float32Array, indices: Uint32Array }, three indices per triangle.
export function buildPiece(index) {
  const tools = sculptor(FIRST_SEED + SEED_STEP * index);
  PIECES[index][1](tools);
  return tools.mesh();
}
