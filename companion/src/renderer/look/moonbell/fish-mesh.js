// The Moonbell HD fish, made by code when they are needed, so no model file ships: a readable port of the art study's
// art/moonbell-hd/sculpt.py, which the owner chose (docs/design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25).
// All of it is our own original work. fish-parts.js holds the tools and explains the axes; species.js says which fish of
// the catalogue wears which model.
//
// Each model is a list of cross sections from tail to snout ([x, height of the centre, half height, half breadth]) and
// a function that dresses them. The numbers are the study's drawing: places, sizes and bends chosen by eye.

import { createSculptor, DETAILS, mix, PIGMENTS, ramp, SIDES, steps } from './fish-parts.js';

const { white, gold, red, blue, violet, orange, deep, ink, aqua, jade, wine, sky, cream, bronze, mint, ruby, night,
  ice } = PIGMENTS;
const { sin, cos, PI } = Math;

// times(n, f): f(0), f(1), ... f(n - 1).
const times = (n, f) => Array.from({ length: n }, (_, i) => f(i));

const SMALLFISH_BODY = [[-0.59, 0.025, 0.009, 0.01], [-0.515, 0.022, 0.075, 0.055], [-0.36, 0.015, 0.12, 0.09],
  [-0.14, 0.015, 0.202, 0.127], [0.12, 0.021, 0.24, 0.158], [0.34, 0.02, 0.225, 0.163], [0.51, 0.004, 0.16, 0.14],
  [0.62, -0.016, 0.083, 0.092], [0.669, -0.019, 0.014, 0.018]];
const BLOATED_SMALLFISH_BODY = [[-0.59, 0.025, 0.009, 0.01], [-0.515, 0.022, 0.075, 0.055], [-0.36, -0.021, 0.167, 0.138],
  [-0.14, -0.064, 0.338, 0.257], [0.12, -0.068, 0.388, 0.303], [0.34, -0.043, 0.318, 0.257], [0.51, -0.018, 0.194, 0.17],
  [0.62, -0.016, 0.083, 0.092], [0.669, -0.019, 0.014, 0.018]];

// A slim fish with a forked lemon tail and a row of diamonds. The Bloated form is the same fish around a round belly,
// which pushes its fins out by `swell`.
function smallfish(fish, swell = 0) {
  const { addPoint, closeRing, onFlank, paint } = fish;
  const sun = [deep, aqua, gold, orange, cream];
  fish.body([cream, ice, white, mint, jade, aqua, blue, night, sky]);
  fish.fin([-0.46, 0, 0.055], [-0.46, 0, -0.025], [[-0.872, 0, 0.316], [-0.846, 0, 0.226], [-0.786, 0, 0.138],
    [-0.697, 0, 0.053], [-0.662, 0, 0.014], [-0.725, 0, -0.054], [-0.803, 0, -0.119], [-0.867, 0, -0.233]], sun, cream,
  { bow: [0, 0.022, 0] });
  fish.fin([0.235, 0, 0.19 + swell], [-0.229, 0, 0.105 + swell], [[0.116, 0, 0.397 + swell], [-0.13, 0, 0.43 + swell],
    [-0.208, 0, 0.373 + swell], [-0.324, 0, 0.306 + swell], [-0.39, 0, 0.236 + swell]], sun, cream);
  fish.fin([0.03, 0, -0.16 - 4 * swell], [-0.28, 0, -0.07 - 3 * swell], [[-0.196, 0, -0.331 - 3 * swell],
    [-0.308, 0, -0.275 - 3 * swell], [-0.414, 0, -0.17 - 3 * swell]], sun, gold);
  for (const side of SIDES) {
    const stripe = times(40, (i) => (i - 26) / 50);
    fish.ribbon(stripe.map((x) => [x, 0.08 + 0.058 * cos(x * 8), 0.11]), side, [gold, cream, white, cream]);
    for (let j = 0; paint.marks && j < 6; j += 1) {
      const [x, level] = [0.196 - j * 0.121, 0.439 + 0.08 * cos(j * 2)];
      const diamond = [[-0.057, 0, aqua], [0, 0.381, ice], [0.05, 0, white], [0, -0.22, jade]]
        .map(([dx, dLevel, colour]) => addPoint(onFlank(x + dx, level + dLevel, side, 0.012), colour));
      closeRing(diamond, onFlank(x, level, side, 0.026), white, side > 0);
      fish.spot(x, -0.4, side, 0.024, 0.074, cream);
    }
    fish.fin(onFlank(0.24, -0.16, side), onFlank(0.14, -0.36, side), [[-0.118, side * (0.347 + swell), -0.138],
      [-0.093, side * (0.317 + swell), -0.211], [-0.013, side * (0.291 + swell), -0.27]], sun, cream,
    { bow: [0.015, side * 0.05, 0.012], flip: side > 0 });
  }
  fish.eyes(0.428, 0.068, 0.105, blue, gold);
  fish.face({ gill: 0.271, corner: 0.509, nose: 0.664, lip: -0.108 });
}

const bloatedSmallfish = (fish) => smallfish(fish, 0.045);

const CATFISH_BODY = [[-0.67, 0.02, 0.01, 0.013], [-0.60, 0.02, 0.081, 0.051], [-0.47, 0.006, 0.103, 0.071],
  [-0.29, 0.005, 0.154, 0.117], [-0.09, 0.018, 0.218, 0.169], [0.12, 0.018, 0.27, 0.223], [0.35, 0.012, 0.296, 0.287],
  [0.54, 0.007, 0.277, 0.313], [0.70, -0.009, 0.232, 0.292], [0.83, -0.033, 0.16, 0.233], [0.905, -0.057, 0.088, 0.15],
  [0.94, -0.058, 0.015, 0.036]];

// Broad and low, with brass saddles, freckles and three pairs of barbels.
function catfish(fish) {
  const { onFlank } = fish;
  const sail = [deep, mix(aqua, deep, 0.28), jade, bronze, gold];
  fish.body([cream, mix(bronze, cream, 0.65), mix(jade, cream, 0.48), aqua, mix(aqua, deep, 0.25), mix(aqua, deep, 0.47),
    mix(aqua, deep, 0.73), deep, bronze]);
  fish.fin([-0.50, 0, 0.04], [-0.51, 0, -0.035], [[-1.00, 0, 0.296], [-0.979, 0, 0.245], [-0.92, 0, 0.16],
    [-0.832, 0, 0.078], [-0.77, 0, 0.02], [-0.838, 0, -0.055], [-0.906, 0, -0.13], [-0.945, 0, -0.192],
    [-0.953, 0, -0.234]], sail, cream, { bow: [0.036, 0, 0.004] });
  fish.fin([0.30, 0, 0.23], [-0.19, 0, 0.126], [[0.137, 0, 0.53], [0.055, 0, 0.474], [-0.016, 0, 0.398],
    [-0.088, 0, 0.333], [-0.17, 0, 0.276], [-0.24, 0, 0.21]], sail, gold, { bow: [0.026, 0, 0.013] });
  fish.fin([-0.265, 0, 0.12], [-0.49, 0, 0.065], [[-0.411, 0, 0.235], [-0.467, 0, 0.185], [-0.531, 0, 0.13]], sail, jade);
  fish.fin([0.02, 0, -0.181], [-0.427, 0, -0.08], [[-0.165, 0, -0.334], [-0.247, 0, -0.301], [-0.322, 0, -0.247],
    [-0.386, 0, -0.2], [-0.475, 0, -0.14]], sail, cream);
  for (const side of SIDES) {
    for (let i = 0; i < 5; i += 1) {
      const x = -0.475 + i * 0.159;
      const saddle = [0.16, 0.3, 0.52, 0.72, 0.85, 0.96].map((level) => [x - 0.032 * level, level, 0.10 * (level + 0.1)]);
      fish.ribbon(saddle, side, [deep, bronze, gold]);
    }
    const flankLine = fish.markPlaces.filter((x) => x > -0.535 && x < 0.392);
    fish.ribbon(flankLine.map((x) => [x, -0.075 + 0.072 * cos(6 * x), 0.04 + 0.019 * sin(9 * x)]), side,
      [bronze, gold, cream, bronze]);
    for (let i = 0; i < 11; i += 1) {
      const x = -0.48 + 0.079 * i;
      fish.spot(x, 0.18 + 0.112 * cos(i * 2.6), side, 0.019 + 0.005 * sin(i), 0.077, i % 3 === 0 ? cream : jade);
      if (i % 2) {
        fish.spot(x + 0.027, 0.45 + 0.09 * sin(i), side, 0.011, 0.047, gold);
        fish.spot(x - 0.017, -0.28, side, 0.021, 0.077, deep);
      }
    }
    fish.fin([0.363, side * 0.23, -0.053], [0.25, side * 0.191, -0.114], [[-0.035, side * 0.416, -0.159],
      [-0.058, side * 0.413, -0.216], [-0.067, side * 0.374, -0.278], [-0.057, side * 0.322, -0.319],
      [-0.008, side * 0.264, -0.362]], sail, cream, { bow: [0.025, side * 0.028, 0.007], flip: side > 0 });
    // A curled moustache, a chin streamer and a short barbel at the nose.
    fish.stroke([[0.809, side * 0.182, -0.041], [0.667, side * 0.395, -0.29], [0.25, side * 0.538, -0.36],
      [0.022, side * 0.45, 0.036], [-0.224, side * 0.285, -0.102]], [0.022, 0.015, 0.010, 0.003],
    [bronze, cream, gold, jade], 7, 22);
    fish.stroke([[0.89, side * 0.102, -0.103], [0.955, side * 0.216, -0.27], [0.708, side * 0.336, -0.44],
      [0.51, side * 0.3, -0.292]], [0.017, 0.012, 0.007, 0.0018], [bronze, cream, gold], 6, 16);
    fish.stroke([[0.875, side * 0.12, -0.008], [1.027, side * 0.29, 0.01], [1.007, side * 0.345, 0.21],
      [0.887, side * 0.33, 0.196]], [0.014, 0.011, 0.006, 0.002], [bronze, cream, gold], 6, 15);
  }
  fish.eyes(0.63, 0.077, 0.101, aqua, gold);
  fish.face({ gill: 0.424, corner: 0.753, nose: 0.94, lip: -0.13 });
}

const FIREFIN_BODY = [[-0.625, 0.022, 0.016, 0.018], [-0.54, 0.012, 0.087, 0.05], [-0.41, 0.005, 0.116, 0.064],
  [-0.24, 0.011, 0.213, 0.102], [-0.06, 0.027, 0.318, 0.145], [0.13, 0.041, 0.374, 0.183], [0.30, 0.036, 0.388, 0.201],
  [0.49, 0.02, 0.349, 0.192], [0.64, 0.006, 0.271, 0.169], [0.755, -0.014, 0.172, 0.128], [0.82, -0.018, 0.105, 0.095],
  [0.905, -0.003, 0.038, 0.035]];

// A deep snapper with a tall dorsal sail, five dark bars edged in gold and flame-coloured fins.
function firefin(fish) {
  const { onFlank } = fish;
  const flame = [wine, ruby, red, orange, gold, cream];
  fish.body([cream, gold, orange, mix(red, orange, 0.7), mix(red, orange, 0.44), red, ruby, wine, orange]);
  fish.fin([-0.445, 0, 0.066], [-0.451, 0, -0.058], [[-1.04, 0, 0.376], [-0.987, 0, 0.26], [-0.885, 0, 0.16],
    [-0.935, 0, 0.128], [-0.781, 0, 0.052], [-0.721, 0, 0], [-0.811, 0, -0.064], [-0.893, 0, -0.129], [-0.904, 0, -0.198],
    [-1.004, 0, -0.28]], flame, gold, { bow: [0.044, 0, 0.014] });
  fish.fin([0.504, 0, 0.28], [-0.382, 0, 0.074], [[0.417, 0, 0.532], [0.256, 0, 0.64], [0.074, 0, 0.721],
    [-0.052, 0, 0.646], [-0.147, 0, 0.554], [-0.24, 0, 0.51], [-0.329, 0, 0.411], [-0.489, 0, 0.381], [-0.545, 0, 0.304],
    [-0.566, 0, 0.212]], flame, gold, { bow: [0.047, 0, 0.019] });
  fish.fin([0.122, 0, -0.24], [-0.321, 0, -0.1], [[-0.352, 0, -0.486], [-0.353, 0, -0.401], [-0.41, 0, -0.358],
    [-0.427, 0, -0.294], [-0.526, 0, -0.185]], flame, gold, { bow: [0.031, 0, -0.018] });
  for (const side of SIDES) {
    for (let i = 0; i < 5; i += 1) {
      const x = -0.414 + i * 0.154;
      for (const [offset, shades, share, lift] of [[0, [ruby, wine, ruby], 1, 0.005],
        [0.045, [gold, cream, orange], 0.43, 0.009]]) {
        const bar = steps(13, (t) => [x + offset - 0.107 * sin(PI * t), 0.934 - 1.35 * t,
          0.007 + share * 0.148 * sin(PI * t) ** 0.65]);
        fish.ribbon(bar, side, shades, lift);
      }
    }
    for (let j = 0; j < 9; j += 1) {
      const x = -0.391 + 0.09 * j;
      fish.spot(x, -0.39 + 0.093 * cos(0.9 * j), side, 0.021, 0.067, cream, 0.65);
      if (j % 2) fish.spot(x, 0.331, side, 0.022, 0.057, gold, 0.3);
    }
    for (let j = 0; j < 3; j += 1) fish.spot(0.524 + j * 0.051, -0.183 + 0.044 * j, side, 0.018, 0.05, cream);
    fish.fin([0.368, side * 0.165, -0.056], [0.258, side * 0.158, -0.132], [[-0.086, side * 0.344, -0.025],
      [-0.12, side * 0.356, -0.097], [-0.066, side * 0.365, -0.159], [-0.077, side * 0.342, -0.211],
      [-0.012, side * 0.312, -0.265]], flame, gold, { bow: [0.016, side * 0.02, 0.034], flip: side > 0 });
    fish.fin([0.414, side * 0.057, -0.253], [0.26, side * 0.072, -0.293], [[0.111, side * 0.179, -0.547],
      [0.09, side * 0.148, -0.478], [0.072, side * 0.12, -0.414]], flame, gold);
  }
  fish.eyes(0.613, 0.106, 0.104, ruby, gold);
  fish.face({ gill: 0.418, corner: 0.721, nose: 0.904, lip: -0.205 });
}

const EEL_BODY = [[-1.04, -0.012, 0.003, 0.003], [-0.98, -0.055, 0.017, 0.016], [-0.91, -0.079, 0.035, 0.03],
  [-0.81, -0.065, 0.048, 0.039], [-0.665, 0.041, 0.058, 0.048], [-0.5, 0.123, 0.07, 0.057], [-0.39, 0.121, 0.078, 0.065],
  [-0.24, 0.052, 0.084, 0.07], [-0.08, -0.066, 0.087, 0.074], [0.10, -0.13, 0.092, 0.079], [0.24, -0.118, 0.101, 0.085],
  [0.39, -0.055, 0.11, 0.094], [0.55, 0.037, 0.124, 0.11], [0.675, 0.083, 0.151, 0.14], [0.78, 0.09, 0.16, 0.147],
  [0.87, 0.084, 0.125, 0.126], [0.96, 0.065, 0.076, 0.078], [1.018, 0.062, 0.024, 0.021]];

// A folded veil that follows the body's S curve above and below, ending behind the head.
function eelVeil(fish) {
  const dyes = fish.paint.fins([night, violet, blue, sky, ice]);
  for (const direction of [-1, 1]) {
    let previous = null;
    fish.markPlaces.filter((x) => x <= 0.642).forEach((x, i) => {
      const [middle, halfHeight] = fish.sectionAt(x);
      const height = halfHeight * (0.84 + 0.16 * cos(26 * x)) * (direction === 1 ? 0.71 : 0.38);
      const row = steps(5, (t) => {
        const colour = ramp(dyes, t);
        return fish.addPoint([x - t * height * 0.86, 0.016 * t * sin(17 * x), middle + direction * (halfHeight * 0.8 + t * height)],
          i % 2 ? mix(colour, dyes[0], 0.37 * (1 - t)) : colour);
      });
      if (previous) fish.join(previous, row, { closed: false, flip: direction > 0 });
      previous = row;
    });
  }
}

// Long and ribbon-like, with a white-hot flash of lightning along a cobalt flank.
function lightningEel(fish) {
  fish.body([ice, sky, mix(blue, violet, 0.25), blue, mix(blue, night, 0.55), night, night, mix(night, violet, 0.5), sky],
    { blush: violet, blushAt: 0.78 });
  eelVeil(fish);
  const flash = times(8, (i) => -0.914 + 0.192 * i)
    .flatMap((x) => [[x, 0.05], [x + 0.085, 0.36], [x + 0.07, -0.22], [x + 0.155, 0.001]]);
  for (const side of SIDES) {
    fish.ribbon(flash.map(([x, level]) => [x, level, 0.172]), side, [blue, sky, blue], 0.005);
    fish.ribbon(flash.map(([x, level]) => [x, level, 0.072]), side, [ice, white, ice], 0.011);
    for (let i = 0; i < 14; i += 1) {
      const x = -0.857 + 0.103 * i;
      fish.spot(x, -0.484 + 0.062 * sin(i * 2.3), side, 0.011, 0.067, i % 2 ? sky : ice);
      if (i % 2) fish.spot(x, 0.56, side, 0.011, 0.082, sky);
    }
    fish.fin([0.665, side * 0.121, 0.018], [0.603, side * 0.09, -0.008], [[0.381, side * 0.226, 0.065],
      [0.41, side * 0.211, 0.004], [0.419, side * 0.199, -0.039], [0.434, side * 0.167, -0.094]], [night, violet, blue, ice],
    sky, { bow: [0.006, side * 0.018, 0.017], flip: side > 0 });
    fish.stroke([[0.73, side * 0.069, 0.193], [0.679, side * 0.145, 0.279], [0.579, side * 0.143, 0.281],
      [0.516, side * 0.12, 0.273]], [0.018, 0.013, 0.003], [night, blue, ice], 6, 11);
  }
  fish.eyes(0.809, 0.139, 0.063, blue, ice);
  fish.face({ gill: 0.694, corner: 0.856, nose: 1.017, lip: -0.157, scale: 0.59, accent: sky });
}

const ARMORFISH_BODY = [[-0.675, 0, 0.014, 0.018], [-0.576, 0.007, 0.085, 0.073], [-0.426, 0.012, 0.155, 0.113],
  [-0.23, 0.026, 0.298, 0.19], [0.03, 0.042, 0.385, 0.257], [0.26, 0.048, 0.4, 0.28], [0.48, 0.022, 0.355, 0.263],
  [0.614, -0.007, 0.267, 0.221], [0.755, -0.07, 0.184, 0.18], [0.811, -0.108, 0.097, 0.113], [0.828, -0.137, 0.02, 0.03]];

// One bevelled plate on the flank, centred at x and level, with a stud in its middle.
function plate(fish, x, level, side, dye) {
  const { addPoint, onFlank, paint } = fish;
  const outline = [[0.096, 0.135], [0.076, 0.424], [-0.089, 0.375], [-0.15, 0.008], [-0.08, -0.316], [0.089, -0.27]];
  const rimDyes = paint.trim([bronze, gold, cream, bronze, ink, bronze]);
  const { face, bevel: bevelDyes } = paint.plate({ face: dye, bevel: [deep, jade, sky, deep, night, deep] });
  const [stud, studRing, studTop] = paint.trim([bronze, gold, cream]);
  const [rim, bevel] = [[], []];
  outline.forEach(([dx, dLevel], k) => {
    rim.push(addPoint(onFlank(x + dx, level + dLevel, side, 0.006), rimDyes[k]));
    bevel.push(addPoint(onFlank(x + 0.87 * dx, level + 0.83 * dLevel, side, 0.037), bevelDyes[k]));
  });
  fish.join(rim, bevel, { flip: side > 0 });
  fish.closeRing(bevel, onFlank(x, level, side, 0.075), face, side > 0);
  const [, y, z] = onFlank(x, level, side, 0.077);
  fish.boss([x, Math.abs(y), z], side, 0.024, [[1, 0, stud], [0.8, 0.23, studRing], [0.5, 0.45, studTop]], 7);
}

// A deep-chested fish in two rows of plates, with a serrated crest, a horned brow and cheek spines.
function armorfish(fish) {
  const { onFlank, sectionAt } = fish;
  const brass = [night, deep, bronze, orange, gold, cream];
  fish.body([bronze, cream, mix(aqua, deep, 0.55), deep, night, deep, aqua, jade, ice]);
  fish.fin([-0.54, 0, 0.05], [-0.54, 0, -0.055], [[-0.95, 0, 0.238], [-0.874, 0, 0.131], [-0.854, 0, 0.045],
    [-0.84, 0, -0.038], [-0.87, 0, -0.11], [-0.934, 0, -0.225]], brass, gold);
  for (let k = 0; k < 5; k += 1) {
    const x = 0.46 - 0.174 * k;
    const [z, h] = sectionAt(x);
    fish.fin([x + 0.075, 0, z + 0.76 * h], [x - 0.158, 0, z + 0.56 * h], [[x - 0.01, 0, z + h + 0.099],
      [x - 0.094, 0, z + h + 0.207 - k * 0.017], [x - 0.15, 0, z + h + 0.057]], brass, cream);
  }
  for (const side of SIDES) {
    for (let j = 0; j < 4; j += 1) {
      plate(fish, 0.228 - j * 0.187, 0.388, side, aqua);
      plate(fish, 0.228 - j * 0.187, 0.388 - 0.719, side, blue);
    }
    fish.fin(onFlank(0.36, -0.28, side), onFlank(0.26, -0.52, side), [[0.05, 0.493 * side, -0.16],
      [0.033, 0.501 * side, -0.28], [0.14, 0.451 * side, -0.335], [0.24, 0.312 * side, -0.351]], brass, cream, { flip: side > 0 });
    fish.stroke([[0.708, side * 0.14, 0.113], [0.552, side * 0.257, 0.213], [0.366, side * 0.261, 0.246],
      [0.18, side * 0.271, 0.315]], [0.013, 0.046, 0.037, 0.002], [gold, cream, bronze, gold], 8);
    fish.stroke([[0.462, side * 0.217, -0.118], [0.38, side * 0.378, -0.115], [0.133, side * 0.45, -0.011]],
      [0.057, 0.036, 0.003], [bronze, cream, gold], 7);
  }
  fish.eyes(0.569, 0.043, 0.092, aqua, orange);
  fish.face({ gill: 0.409, corner: 0.657, nose: 0.828, lip: -0.19 });
}

const NIGHTFIN_BODY = [[-0.635, 0.026, 0.011, 0.012], [-0.503, 0.031, 0.085, 0.068], [-0.34, 0.047, 0.136, 0.084],
  [-0.189, 0.066, 0.24, 0.132], [0.023, 0.071, 0.333, 0.172], [0.214, 0.06, 0.347, 0.191], [0.378, 0.041, 0.28, 0.167],
  [0.527, 0.006, 0.204, 0.139], [0.671, -0.032, 0.133, 0.113], [0.745, -0.049, 0.07, 0.062], [0.808, -0.03, 0.011, 0.018]];

// Narrow and tall-finned, with a crescent moon on the shoulder and a scatter of stars.
function nightfin(fish) {
  const { onFlank } = fish;
  const haze = [deep, night, violet, blue, aqua, mint, white];
  fish.body([ice, sky, mix(blue, violet, 0.6), night, mix(night, ink, 0.4), night, violet, sky, mint]);
  fish.fin([-0.46, 0, 0.074], [-0.46, 0, -0.026], [[-1.017, 0, 0.517], [-0.97, 0, 0.346], [-0.889, 0, 0.196],
    [-0.799, 0, 0.115], [-0.697, 0, 0.032], [-0.784, 0, -0.065], [-0.904, 0, -0.205], [-0.953, 0, -0.47]], haze, mint,
  { bow: [0.081, 0.016, 0] });
  fish.fin([0.339, 0, 0.219], [-0.31, 0, 0.109], [[0.262, 0, 0.484], [0.133, 0, 0.622], [-0.084, 0, 0.703],
    [-0.307, 0, 0.722], [-0.525, 0, 0.678], [-0.799, 0, 0.546], [-0.542, 0, 0.474], [-0.424, 0, 0.39],
    [-0.339, 0, 0.247]], haze, ice, { bow: [0.12, 0, 0.02] });
  fish.fin([0.017, 0, -0.165], [-0.331, 0, -0.058], [[-0.559, 0, -0.506], [-0.445, 0, -0.34], [-0.41, 0, -0.185]], haze, mint);
  for (const side of SIDES) {
    // Two curved strokes, one inside the other, make the crescent.
    for (const [width, dye, lift] of [[0.19, violet, 0.012], [0.131, mint, 0.02]]) {
      const crescent = steps(24, (t) => [0.16 - 0.179 * sin(PI * t), 0.759 - 1.015 * t, width * sin(PI * t) ** 0.78 + 0.004]);
      fish.ribbon(crescent, side, [sky, dye, white, dye], lift);
    }
    const flankLine = fish.markPlaces.filter((x) => x > -0.487 && x < 0.37);
    fish.ribbon(flankLine.map((x) => [x, -0.342 + 0.127 * sin(10 * x), 0.044]), side, [aqua, mint, blue, mint]);
    for (let n = 0; n < 9; n += 1) {
      const x = -0.445 + n * 0.083;
      if (Math.abs(x - 0.004) < 0.09) continue; // the crescent is here
      fish.spot(x, 0.237 + 0.304 * sin(n * 3.61), side, n % 3 ? 0.017 : 0.03, 0.097, n % 3 ? mint : cream);
      fish.spot(x + 0.03, 0.715, side, 0.012, 0.051, ice);
    }
    fish.fin(onFlank(0.344, -0.14, side), onFlank(0.26, -0.355, side), [[0.015, 0.41 * side, -0.219],
      [-0.027, 0.372 * side, -0.335], [-0.13, 0.34 * side, -0.518]], haze, ice, { bow: [0.04, 0, 0], flip: side > 0 });
  }
  fish.eyes(0.525, 0.048, 0.104, blue, jade);
  fish.face({ gill: 0.38, corner: 0.644, nose: 0.805, lip: -0.155 });
}

const ALBACORE_BODY = [[-0.714, 0.019, 0.009, 0.01], [-0.616, 0.023, 0.048, 0.043], [-0.458, 0.038, 0.081, 0.07],
  [-0.224, 0.02, 0.165, 0.124], [0.087, 0.017, 0.232, 0.187], [0.33, 0.014, 0.252, 0.207], [0.539, 0.007, 0.215, 0.182],
  [0.757, -0.003, 0.136, 0.137], [0.926, -0.019, 0.057, 0.083], [0.987, -0.015, 0.01, 0.017]];

// A spindle-shaped swimmer with a rainbow along its flank, finlets towards the tail and long side fins.
function albacore(fish) {
  const { onFlank, sectionAt } = fish;
  const spectrum = [violet, blue, sky, aqua, jade, gold, orange, ruby];
  fish.body([white, ice, mint, ice, sky, blue, deep, night, aqua]);
  fish.fin([-0.585, 0, 0.042], [-0.585, 0, -0.014], [[-0.986, 0, 0.42], [-0.956, 0, 0.315], [-0.881, 0, 0.178],
    [-0.806, 0, 0.079], [-0.78, 0, 0.022], [-0.806, 0, -0.047], [-0.881, 0, -0.134], [-0.954, 0, -0.273],
    [-0.986, 0, -0.374]], spectrum, cream, { bow: [0.016, 0, 0] });
  fish.fin([0.255, 0, 0.203], [-0.205, 0, 0.117], [[0.13, 0, 0.405], [-0.014, 0, 0.486], [-0.111, 0, 0.342],
    [-0.231, 0, 0.238], [-0.278, 0, 0.191]], spectrum, white, { bow: [0.049, 0, 0.007] });
  for (const up of [-1, 1]) {
    for (let j = 0; j < 5; j += 1) {
      const x = -0.186 - 0.089 * j;
      const [z, h] = sectionAt(x);
      fish.fin([x + 0.01, 0, z + up * 0.77 * h], [x - 0.07, 0, z + up * 0.74 * h],
        [[x - 0.094, 0, z + up * (h + 0.105 - j * 0.012)], [x - 0.082, 0, z + up * (h + 0.021)]], [deep, gold, orange], gold);
    }
  }
  for (const side of SIDES) {
    const places = fish.markPlaces.filter((x) => x > -0.616);
    fish.ribbon(places.filter((x) => x < 0.54).map((x) => [x, 0.12 + 0.148 * sin(5 * x), 0.175]), side, spectrum);
    fish.ribbon(places.filter((x) => x < 0.48).map((x) => [x, -0.124 + 0.132 * sin(5 * x), 0.046]), side, [ice, white, gold]);
    for (let n = 0; n < 8; n += 1) {
      const x = -0.457 + n * 0.108;
      fish.ribbon(steps(8, (t) => [x - 0.047 * t, 0.9 - 0.49 * t, 0.037 * sin(PI * t) + 0.005]), side, [night, sky, jade]);
    }
    fish.fin(onFlank(0.483, -0.159, side), onFlank(0.38, -0.341, side), [[-0.322, 0.495 * side, -0.155],
      [-0.173, 0.458 * side, -0.205], [0.033, 0.384 * side, -0.253], [0.159, 0.315 * side, -0.245]], spectrum, ice,
    { bow: [0.091, side * 0.027, -0.016], flip: side > 0 });
  }
  fish.eyes(0.674, 0.031, 0.078, blue, cream);
  fish.face({ gill: 0.552, corner: 0.81, nose: 0.984, lip: -0.12 });
}

const WHIMSYFIN_BODY = [[-0.35, 0.012, 0.012, 0.011], [-0.252, 0.013, 0.115, 0.08], [-0.124, 0.008, 0.209, 0.144],
  [0.052, 0.014, 0.279, 0.18], [0.23, 0.01, 0.303, 0.216], [0.37, 0.002, 0.255, 0.202], [0.495, -0.012, 0.189, 0.164],
  [0.573, -0.018, 0.121, 0.124], [0.605, -0.015, 0.023, 0.034]];

// Short-bodied, with two loose veils for a tail, ringed spots and a lure on a stalk.
function whimsyfin(fish) {
  const { onFlank } = fish;
  const silk = [ruby, wine, violet, mix(red, white, 0.39), orange, gold, cream];
  fish.body([cream, ice, cream, gold, orange, mix(red, orange, 0.38), ruby, wine, gold]);
  for (const side of SIDES) {
    fish.fin([-0.207, side * 0.012, 0.067], [-0.231, side * 0.013, -0.065], [[-0.632, 0.13 * side, 0.439],
      [-0.978, 0.26 * side, 0.528], [-0.902, 0.281 * side, 0.336], [-1.001, 0.344 * side, 0.162],
      [-0.87, 0.34 * side, 0.016], [-0.963, 0.274 * side, -0.192], [-0.82, 0.222 * side, -0.318],
      [-0.953, 0.166 * side, -0.483], [-0.561, 0.104 * side, -0.388]], silk, cream,
    { bow: [0.061, 0.074 * side, 0.048], flip: side > 0 });
    fish.fin(onFlank(0.177, -0.22, side), onFlank(0.102, -0.34, side), [[-0.32, 0.492 * side, -0.253],
      [-0.342, 0.449 * side, -0.405], [-0.285, 0.382 * side, -0.527], [-0.116, 0.29 * side, -0.408]], silk, cream,
    { bow: [0.032, 0, -0.032], flip: side > 0 });
    for (const [x, level, size] of [[-0.128, 0.3, 0.068], [0.065, 0.55, 0.08], [0.212, 0.337, 0.043], [0.013, -0.104, 0.061],
      [-0.16, -0.29, 0.042]]) {
      fish.spot(x, level, side, size, size * 3.75, cream);
      fish.spot(x, level, side, size * 0.48, size * 1.87, ruby);
    }
    fish.stroke([[0.107, 0.047 * side, 0.26], [0.097, 0.105 * side, 0.576], [-0.104, 0.18 * side, 0.676],
      [-0.178, 0.174 * side, 0.508], [-0.089, 0.17 * side, 0.467]], [0.017, 0.012, 0.008], [orange, cream, gold]);
    fish.boss([-0.089, 0.17, 0.467], side, 0.045, [[1, -0.63, orange], [1, 0.12, gold], [0.644, 0.48, cream]], 12);
  }
  fish.fin([0.173, 0, 0.218], [-0.176, 0, 0.113], [[0.015, 0, 0.411], [-0.197, 0, 0.445], [-0.41, 0, 0.346],
    [-0.331, 0, 0.239]], silk, gold);
  fish.eyes(0.369, 0.053, 0.123, violet, gold);
  fish.face({ gill: 0.202, corner: 0.476, nose: 0.604, lip: -0.169 });
}

const HALIBUT_BODY = [[-0.65, -0.008, 0.013, 0.013], [-0.56, -0.018, 0.106, 0.05], [-0.39, -0.012, 0.19, 0.065],
  [-0.23, -0.01, 0.30, 0.094], [0.018, 0.008, 0.389, 0.113], [0.221, 0.005, 0.37, 0.12], [0.449, 0.005, 0.278, 0.107],
  [0.636, 0.002, 0.177, 0.088], [0.749, -0.017, 0.106, 0.078], [0.838, -0.009, 0.039, 0.034], [0.856, -0.02, 0.016, 0.014]];

// A flatfish, thin from side to side, with a fringe of short fins and both eyes on the flank that faces the viewer.
function halibut(fish) {
  const { onFlank, sectionAt } = fish;
  const flake = [deep, bronze, gold, cream];
  fish.body([cream, bronze, mix(gold, bronze, 0.57), mix(aqua, bronze, 0.65), mix(aqua, deep, 0.54), deep, bronze, gold, cream]);
  for (const up of [-1, 1]) {
    for (let i = 0; i < 16; i += 1) {
      const x = 0.578 - i * 0.07;
      const [z, h] = sectionAt(x);
      fish.fin([x + 0.028, 0, z + 0.76 * h * up], [x - 0.1, 0, z + 0.7 * h * up],
        [[x - 0.051, 0, z + up * (h + 0.112 + 0.07 * sin(i * PI / 15) ** 2)], [x - 0.081, 0, z + up * (h + 0.058)]],
        flake, jade, { bow: [0.01, 0, 0] });
    }
  }
  fish.fin([-0.488, 0, 0.059], [-0.496, 0, -0.086], [[-0.74, 0, 0.156], [-0.825, 0, 0.138], [-0.887, 0, 0.026],
    [-0.888, 0, -0.04], [-0.836, 0, -0.124], [-0.734, 0, -0.169]], flake, gold);
  for (const side of SIDES) {
    const flankLine = fish.markPlaces.filter((x) => x > -0.54 && x < 0.486);
    fish.ribbon(flankLine.map((x) => [x, 0.094 + 0.112 * sin(8 * x), 0.042]), side, [cream, gold, jade]);
    for (let i = 0; i < 16; i += 1) {
      const x = -0.461 + Math.trunc(i / 2) * 0.116;
      const level = (i % 2 ? -1 : 1) * (0.39 + 0.235 * sin(2.66 * i));
      fish.spot(x, level, side, 0.041, 0.148, i % 3 ? deep : gold);
      fish.spot(x, level, side, 0.017, 0.076, i % 3 ? mint : cream);
    }
    fish.fin(onFlank(0.341, -0.223, side), onFlank(0.273, -0.31, side), [[0.094, 0.249 * side, -0.114],
      [0.041, 0.243 * side, -0.165], [0.139, 0.201 * side, -0.236]], flake, cream, { flip: side > 0 });
  }
  const viewerSide = -1;
  for (const [x, z, radius] of [[0.548, 0.122, 0.078], [0.635, -0.024, 0.071]]) {
    fish.boss([x, 0.103, z], viewerSide, radius, [[1.2, -0.75, bronze], [1.13, 0, gold], [0.96, 0.13, ink], [0.83, 0.21, jade],
      [0.57, 0.32, ink]], 16);
    fish.boss([x - 0.014, 0.135, z + 0.021], viewerSide, radius * 0.235, [[1, 0, ice], [0.71, 0.13, white]], 8);
  }
  fish.face({ gill: 0.426, corner: 0.703, nose: 0.849, lip: -0.112 });
}

const SQUID_BODY = [[-0.87, 0.08, 0.01, 0.008], [-0.79, 0.085, 0.064, 0.061], [-0.62, 0.084, 0.129, 0.113],
  [-0.41, 0.074, 0.173, 0.149], [-0.15, 0.041, 0.189, 0.176], [0.007, 0.03, 0.191, 0.19], [0.052, 0.024, 0.159, 0.163],
  [0.10, 0.019, 0.167, 0.18], [0.218, 0.006, 0.177, 0.17], [0.326, -0.009, 0.117, 0.113], [0.40, -0.01, 0.047, 0.054]];

// A tapered mantle with a skirt of fins, eight arms and two longer tentacles, all reaching forward.
function squid(fish) {
  const { onFlank } = fish;
  fish.body([mint, ice, mint, sky, blue, mix(blue, violet, 0.65), night, sky, mint]);
  for (const side of SIDES) {
    fish.fin([-0.816, side * 0.02, 0.087], [-0.214, side * 0.085, 0.047], [[-0.901, side * 0.133, 0.254],
      [-0.772, side * 0.228, 0.305], [-0.644, side * 0.323, 0.278], [-0.548, side * 0.378, 0.206],
      [-0.472, side * 0.334, 0.119], [-0.404, side * 0.247, 0.072]], [night, violet, sky, ice], mint,
    { bow: [0, side * 0.024, 0.044], flip: side > 0 });
    for (let j = 0; j < 8; j += 1) {
      fish.spot(-0.069 - j * 0.081, 0.29 + 0.22 * sin(j * 0.86), side, 0.021, 0.11, ice);
      fish.spot(-0.091 - j * 0.08, -0.18 + 0.15 * sin(j * 0.86), side, 0.015, 0.091, jade);
    }
    const collar = times(21, (i) => onFlank(0.022 + 0.004 * cos(i * 0.24), -0.89 + i * 0.089, side, 0.006));
    fish.tube(collar, [0.006, 0.014, 0.006], [violet, ice, blue], 6);
    fish.stroke([[0.28, side * 0.08, 0.006], [0.54, side * 0.208, 0.254], [0.737, side * 0.264, 0.272],
      [0.853, side * 0.25, 0.082], [0.985, side * 0.201, 0.215]], [0.031, 0.021, 0.014, 0.021, 0.044, 0.008],
    [sky, violet, blue, ice], 8, 19);
  }
  for (let j = 0; j < 8; j += 1) {
    const [c, s] = [cos(j * PI / 4), sin(j * PI / 4)];
    fish.stroke([[0.273, 0.098 * c, -0.012 + 0.089 * s], [0.455, 0.161 * c, -0.043 + 0.122 * s],
      [0.588, 0.208 * c, -0.24 + 0.23 * s], [0.675 + 0.09 * c, 0.24 * c, -0.265 + 0.274 * s],
      [0.811 + 0.063 * c, 0.156 * c, -0.152 + 0.225 * s], [0.83 + 0.066 * c, 0.166 * c, -0.034 + 0.2 * s]],
    [0.045, 0.039, 0.028, 0.021, 0.012, 0.003], [ice, sky, violet, sky, mint], 7, 16);
  }
  fish.eyes(0.196, 0.024, 0.106, violet, mint);
}

const LOBSTER_BODY = [[-0.66, -0.061, 0.014, 0.013], [-0.59, -0.048, 0.075, 0.083], [-0.44, -0.015, 0.10, 0.12],
  [-0.27, 0, 0.12, 0.135], [-0.14, 0.015, 0.143, 0.152], [0.056, 0.034, 0.182, 0.183], [0.221, 0.034, 0.171, 0.155],
  [0.326, 0.019, 0.118, 0.12], [0.427, 0.038, 0.022, 0.025]];

// Banded armour, a fan of a tail, four pairs of jointed legs, long feelers and a pair of dark claws.
function lobster(fish) {
  fish.body([cream, orange, red, ruby, wine, night, wine, ruby, orange]);
  for (let j = 0; j < 5; j += 1) {
    const x = -0.154 - 0.093 * j;
    const [middle, halfHeight, halfBreadth] = fish.sectionAt(x);
    const band = times(25, (i) => i * PI / 12)
      .map((a) => [x - 0.013 * cos(a * 2), halfBreadth * 1.015 * sin(a), middle + halfHeight * 1.03 * cos(a)]);
    fish.tube(band, [0.019, 0.012, 0.018], [orange, wine, orange], 6);
  }
  fish.fin([-0.51, -0.054, -0.055], [-0.51, 0.054, -0.055], [[-0.763, -0.21, -0.051], [-0.828, -0.14, -0.101],
    [-0.85, -0.061, -0.142], [-0.877, 0, -0.16], [-0.85, 0.061, -0.142], [-0.828, 0.14, -0.101], [-0.763, 0.21, -0.051]],
  [wine, ruby, orange, gold], bronze);
  for (const side of SIDES) {
    for (let j = 0; j < 4; j += 1) {
      const x = 0.155 - 0.091 * j;
      fish.stroke([[x, side * 0.09, -0.017], [x - 0.026, side * 0.223, -0.021], [x - 0.05, side * 0.27, 0.013]],
        [0.034, 0.027, 0.022], [wine, orange, ruby], 7, 5);
      fish.stroke([[x - 0.05, side * 0.27, 0.013], [x - 0.096, side * 0.313, -0.184], [x - 0.153, side * 0.293, -0.227],
        [x - 0.175, side * 0.275, -0.264 - 0.047 * sin(j)]], [0.026, 0.022, 0.014, 0.004], [orange, ruby, wine, orange], 6, 8);
    }
    for (let j = 0; j < 5; j += 1) fish.spot(0.187 - 0.072 * j, 0.513 + 0.09 * sin(j), side, 0.019, 0.115, orange);
    fish.stroke([[0.268, side * 0.07, 0.077], [0.482, side * 0.245, 0.531], [0.61, side * 0.264, 0.413],
      [0.829, side * 0.354, 0.324]], [0.021, 0.013, 0.006, 0.002], [ruby, orange, gold], 6, 17);
    // The arm, the claw's heavy upper half, its thumb, and three teeth on the thumb.
    fish.stroke([[0.148, side * 0.10, -0.046], [0.254, side * 0.23, -0.124], [0.29, side * 0.353, -0.145],
      [0.479, side * 0.343, -0.106]], [0.059, 0.065, 0.053, 0.052], [ruby, wine, orange], 8, 10);
    fish.stroke([[0.394, side * 0.339, -0.12], [0.482, side * 0.368, -0.091], [0.619, side * 0.388, -0.071],
      [0.73, side * 0.39, 0.046], [0.819, side * 0.371, 0.066], [0.882, side * 0.343, 0.024]],
    [0.063, 0.106, 0.145, 0.126, 0.082, 0.054, 0.028, 0.004], [orange, ruby, wine, night, ink, night], 12, 18);
    fish.stroke([[0.569, side * 0.366, -0.118], [0.71, side * 0.39, -0.156], [0.818, side * 0.37, -0.147],
      [0.877, side * 0.334, -0.063]], [0.079, 0.058, 0.031, 0.003], [wine, night, ink, violet], 9, 13);
    for (let j = 0; j < 3; j += 1) {
      fish.stroke([[0.679 + j * 0.046, side * 0.38, -0.12], [0.686 + j * 0.043, side * 0.38, -0.078]], [0.021, 0.002],
        [night, bronze], 5, 3);
    }
  }
  fish.eyes(0.264, 0.103, 0.076, orange, gold);
}

// Our own addition to the study: a plain grey fish without a mark, for an item the companion does not know.
const GENERIC_BODY = [[-0.60, 0.01, 0.012, 0.012], [-0.52, 0.01, 0.075, 0.052], [-0.36, 0.008, 0.135, 0.09],
  [-0.12, 0.01, 0.225, 0.145], [0.13, 0.012, 0.262, 0.172], [0.35, 0.008, 0.24, 0.166], [0.53, 0, 0.17, 0.135],
  [0.655, -0.012, 0.085, 0.082], [0.70, -0.015, 0.014, 0.018]];

function genericFish(fish) {
  const pewter = mix(white, deep, 0.45);
  const dark = mix(white, deep, 0.75);
  const web = [dark, pewter, mix(white, deep, 0.25)];
  fish.body([white, mix(white, deep, 0.12), mix(white, deep, 0.25), pewter, mix(white, deep, 0.6), dark, dark]);
  // A round tail, one low fin on the back, one below and one on each flank.
  fish.fin([-0.50, 0, 0.055], [-0.50, 0, -0.035], [[-0.80, 0, 0.21], [-0.875, 0, 0.13], [-0.90, 0, 0.01], [-0.875, 0, -0.11],
    [-0.80, 0, -0.19]], web, pewter);
  fish.fin([0.22, 0, 0.23], [-0.26, 0, 0.13], [[0.08, 0, 0.36], [-0.08, 0, 0.385], [-0.24, 0, 0.33], [-0.36, 0, 0.23]], web, pewter);
  fish.fin([0.0, 0, -0.19], [-0.27, 0, -0.10], [[-0.15, 0, -0.31], [-0.27, 0, -0.27], [-0.37, 0, -0.18]], web, pewter);
  for (const side of SIDES) {
    fish.fin(fish.onFlank(0.27, -0.18, side), fish.onFlank(0.18, -0.36, side), [[-0.05, side * 0.31, -0.13],
      [-0.06, side * 0.29, -0.20], [0.01, side * 0.26, -0.25]], web, pewter, { flip: side > 0 });
  }
  fish.eyes(0.44, 0.066, 0.088, pewter, white);
  fish.face({ gill: 0.29, corner: 0.54, nose: 0.695, lip: -0.11, accent: pewter });
}

// How each fish swims, after pose() in the study's art/moonbell-hd/build_fish.py. `joint` is the x where the still part
// of the body ends, and a vertex's reach is how far past it the vertex lies on the part that moves. A drawing step needs
// only those and the vertex's place at rest: a spine bends behind the neck, a squid's arms wave in front of its head, and
// a lobster's tail beats behind its last fixed band (its legs, claws and feelers turn by their place alone).
const spine = (joint) => ({ motion: 'spine', joint, reachAt: (x) => joint - x });
const FISH_SPINE = spine(0.3);
const EEL_SPINE = spine(0.61); // an eel bends from just behind its head
const SQUID_ARMS = { motion: 'squid', joint: 0.29, reachAt: (x) => x - 0.29 };
const TAIL_HALF_BREADTH = 0.226; // further out are the lobster's legs
const LOBSTER_TAIL = { motion: 'lobster', joint: -0.223, reachAt: (x, y) => (Math.abs(y) < TAIL_HALF_BREADTH ? -0.223 - x : 0) };

// Every model: the study's twelve by the item ID of the fish each was sculpted for, and the generic fish.
const MODELS = new Map([
  [6291, { sections: SMALLFISH_BODY, sculpt: smallfish, swim: FISH_SPINE }],
  [6643, { sections: BLOATED_SMALLFISH_BODY, sculpt: bloatedSmallfish, swim: FISH_SPINE }],
  [13755, { sections: SQUID_BODY, sculpt: squid, swim: SQUID_ARMS }],
  [13888, { sections: LOBSTER_BODY, sculpt: lobster, swim: LOBSTER_TAIL }],
  [6308, { sections: CATFISH_BODY, sculpt: catfish, swim: FISH_SPINE }],
  [6359, { sections: FIREFIN_BODY, sculpt: firefin, swim: FISH_SPINE }],
  [13757, { sections: EEL_BODY, sculpt: lightningEel, swim: EEL_SPINE }],
  [13890, { sections: ARMORFISH_BODY, sculpt: armorfish, swim: FISH_SPINE }],
  [13759, { sections: NIGHTFIN_BODY, sculpt: nightfin, swim: FISH_SPINE }],
  [6361, { sections: ALBACORE_BODY, sculpt: albacore, swim: FISH_SPINE }],
  [251524, { sections: WHIMSYFIN_BODY, sculpt: whimsyfin, swim: FISH_SPINE }],
  [8959, { sections: HALIBUT_BODY, sculpt: halibut, swim: FISH_SPINE }],
  ['generic', { sections: GENERIC_BODY, sculpt: genericFish, swim: FISH_SPINE }],
]);

function modelOf(model) {
  if (!MODELS.has(model)) throw new RangeError(`no fish model ${model}`);
  return MODELS.get(model);
}

// The way a model swims: 'spine', 'squid' or 'lobster'.
export const motionOf = (model) => modelOf(model).swim.motion;

// Triangles of each model at full, middle and low detail. A fish in a coat has a few less, because it wears no marks.
const TRIANGLES = new Map([
  [6291, [35044, 15152, 10112]], [6643, [35044, 15152, 10112]], [13755, [48980, 19008, 12464]], [13888, [52200, 20840, 12932]],
  [6308, [56464, 23328, 14844]], [6359, [52116, 22488, 14528]], [13757, [52404, 20992, 15472]], [13890, [48924, 20780, 13808]],
  [13759, [42096, 17948, 11980]], [6361, [46644, 20248, 12736]], [251524, [41192, 17828, 11484]], [8959, [63920, 27608, 15736]],
  ['generic', [32552, 13812, 9300]],
]);
export const trianglesOf = (model, detail) => TRIANGLES.get(model)[Object.keys(DETAILS).indexOf(detail)];

// buildFish(model, { detail, coat }) -> one fish at rest, as arrays a graphics card takes:
//   positions, normals, colours   three numbers a vertex, in the axes of fish-parts.js;
//   indices                       three vertices a triangle;
//   reach                         one number a vertex: how far along the moving part it lies (see above);
//   motion, joint                 'spine', 'squid' or 'lobster', and where the moving part begins.
// detail is 'full' (the study's), 'middle' or 'low'. coat repaints the shape in plain colours (plainPaint in
// fish-parts.js); without one the fish wears the study's own painting. Coats suit the shapes species.js lends out: the
// halibut's eyes, the whimsyfin's lures, the lobster's bands and the squid's collar keep their dyes in any coat.
export function buildFish(model, { detail = 'full', coat = null } = {}) {
  const { sections, sculpt, swim } = modelOf(model);
  if (!Object.hasOwn(DETAILS, detail)) throw new RangeError(`no fish detail ${detail}`);
  const fish = createSculptor(sections, DETAILS[detail], coat);
  sculpt(fish);
  return { motion: swim.motion, joint: swim.joint, ...fish.finish(swim.reachAt) };
}
