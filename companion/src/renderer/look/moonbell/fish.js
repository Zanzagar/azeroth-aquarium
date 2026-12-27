// The fish of the Moonbell look: one WebGL surface that draws the tank's residents, each in the shape species.js gives it, at
// the place the shared simulation gives it. Shader, sizes and motion are ported from the December 19 art study
// (art/moonbell-hd/page.html and build_fish.py).
//
// Only the species in the tank are built, one a frame. How finely depends on how many fish there are.

import { fishColors } from '../../palette.js';
import { endOf, paneOf } from '../panes.js';
import { trianglesOf } from './fish-mesh.js';
import { createFishMeshes, speciesOf } from './species.js';
import { ONCE, SPINE_LENGTH, SPINE_PIECES, TILT, TWICE, bendSpine, frillsOf, headingOf, offsetsOf, phaseOf, placeOf,
  towards } from './fish-swim.js';
import { openSurface } from './webgl.js';

const { max, min, round } = Math;

const TURN_SECONDS = 0.9; // TUNABLE: a turn that can be followed with the eye, and over before the fish is far
// An Uncommon fish or a better one has a rim in its quality's colour, this share of the tank's shorter side thick. TUNABLE:
// 2 pixels at 650 pixels, the least that still reads as a colour.
const UNCOMMON = 2;
const RIM = 0.0032;
const hasRim = (q) => q >= UNCOMMON;
const REACH = 1.5; // TUNABLE: of any fish to a side, in its own units, with some to spare: fish-swim.js, ROOM, has 1.23

const LEVELS = ['full', 'middle', 'low']; // of detail (fish-parts.js)
// The most triangles a frame may have while a coarser level can still help. TUNABLE: room for the heaviest twelve fish, twelve
// halibut with 767,040, at full detail, as the study drew its twelve. 48 or more fish get low detail and may still have more.
const MOST_TRIANGLES = 800000;
const isFiner = (level, than) => LEVELS.indexOf(level) < LEVELS.indexOf(than);

const MOTIONS = ['spine', 'squid', 'lobster']; // as the shader numbers them
const rgbOf = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16) / 255);
const number = (value) => value.toFixed(6); // as the shader's language writes one

const VERTEX = `#version 300 es
precision highp float;
layout(location = 0) in vec3 point; // at rest, in the axes of fish-parts.js: x to the snout, y the breadth, z up
layout(location = 1) in vec3 normal;
layout(location = 2) in vec3 colour;
layout(location = 3) in float reach;
uniform highp int motion;
uniform float phase; // of the beat
uniform vec4 spine[${SPINE_PIECES + 1}];
uniform vec4 frills;
uniform float joint;
uniform vec2 view;   // turned around the upright axis, and tilted towards the glass
uniform vec4 lens;   // scale and shift from the posed fish to the tank
uniform float depth; // 0 at the glass, 1 at the back
uniform vec2 outline; // how far a rim stands out around the fish, on the tank; 0 for the fish itself
out vec3 place;
out vec3 facing;
out vec3 paint;

float wave(float shift) { return ${number(ONCE)} * sin(phase + shift); }

vec3 swimSpine(vec3 p) {
  float at = reach * ${number(SPINE_PIECES / SPINE_LENGTH)};
  int i = min(int(at), ${SPINE_PIECES - 1});
  vec4 bent = mix(spine[i], spine[i + 1], at - float(i));
  float flutter = ${number(TWICE)} * 0.046 * max(0.0, abs(p.y) - 0.18) * sin(2.0 * phase + 7.5 * p.x)
    + frills.x * max(0.0, -p.x - 0.205) * sin(2.0 * phase - 5.0 * p.x + 6.0 * p.y)
    + frills.y * max(0.0, p.z - 0.33) * sin(phase - 5.0 * p.x)
    + frills.w * reach * sin(phase - 4.0 * reach);
  float fringe = frills.z * min(1.0, 4.0 * max(0.0, abs(p.z) - 0.19)) * sin(phase - 10.0 * p.x + p.z);
  return vec3((reach > 0.0 ? bent.x : p.x) + p.y * bent.z, bent.y + fringe + p.y * bent.w, p.z + flutter);
}

// The mantle pulses, and a wave runs down the arms.
vec3 swimSquid(vec3 p) {
  float pulse = clamp(-9.0 * p.x, 0.0, 1.0) * 0.087 * wave(2.0 * p.x);
  float arms = reach * reach;
  float skirt = max(0.0, abs(p.y) - 0.16);
  return vec3(p.x + 0.016 * pulse, p.y * (1.0 + pulse) + 0.178 * arms * wave(4.0 * p.z - 9.0 * reach),
    p.z * (1.0 + pulse) + 0.27 * arms * wave(6.0 * p.y - 7.0 * reach) + 0.23 * skirt * wave(5.0 * p.x));
}

vec3 hinged(vec3 p, vec2 pin, float angle) {
  vec2 arm = p.xz - pin;
  return vec3(pin.x + arm.x * cos(angle) - arm.y * sin(angle), p.y, pin.y + arm.x * sin(angle) + arm.y * cos(angle));
}
// The tail, the claws and the legs turn around where they are joined on, and the feelers sway.
vec3 swimLobster(vec3 p) {
  float breadth = abs(p.y);
  if (reach > 0.0) return hinged(p, vec2(joint, 0.0), 0.27 * min(1.0, 7.0 * reach) * wave(-3.0 * p.x));
  if (p.x > 0.321 && breadth > 0.246 && p.z < 0.26) return hinged(p, vec2(0.321, -0.12), 0.128 * wave(4.0 * p.y));
  if (breadth > 0.237 && p.x < 0.24 && p.z < 0.0) return hinged(p, vec2(p.x, -0.01), 0.207 * wave(7.0 * p.y + 13.0 * p.x));
  if (p.z > 0.226) p.z += 0.061 * max(0.0, p.x - 0.272) * wave(5.0 * p.y);
  return p;
}

// From the fish's axes to the glass, x to the right, y up and z towards the viewer, and turned.
vec3 pose(vec3 p) {
  float c = cos(view.x), s = sin(view.x), u = cos(view.y), v = sin(view.y);
  float z = s * p.x - c * p.y;
  return vec3(c * p.x + s * p.y, u * p.z - v * z, v * p.z + u * z);
}

void main() {
  vec3 p = motion == 1 ? swimSquid(point) : motion == 2 ? swimLobster(point) : swimSpine(point);
  place = pose(p);
  facing = pose(normal);
  // The study's colours went through a file that keeps them as light, not as a screen shows them.
  paint = mix(colour / 12.92, pow((colour + 0.055) / 1.055, vec3(2.4)), step(0.04045, colour));
  gl_Position = vec4(place.xy * lens.xy * (1.0 + 0.09 * place.z) + lens.zw, 1.4 * depth - 0.7 - 0.21 * place.z, 1.0);
  if (outline.x > 0.0) {
    // The same fish a little larger, and behind itself, so that only its edge shows.
    float across = length(facing.xy);
    if (across > 0.0001) gl_Position.xy += outline * facing.xy / across;
    gl_Position.z += 0.09;
  }
}`;

const FRAGMENT = `#version 300 es
precision highp float;
in vec3 place;
in vec3 facing;
in vec3 paint;
uniform float night; // 0 by day, 1 by night
uniform vec2 outline;
uniform vec3 colour; // the rim's
out vec4 pixel;

void main() {
  if (outline.x > 0.0) {
    pixel = vec4(colour, 1.0);
    return;
  }
  // Fins are single sheets, so whichever side of a surface is seen is the side that is lit.
  vec3 smoothed = normalize(facing);
  if (smoothed.z < 0.0) smoothed = -smoothed;
  vec3 n = normalize(mix(normalize(cross(dFdx(place), dFdy(place))), smoothed, 0.78));
  vec3 sun = normalize(vec3(-0.32, 0.77, 0.54));
  float lit = max(0.0, dot(n, sun));
  float edge = pow(max(0.0, 1.0 - abs(n.z)), 2.5);
  float gloss = pow(max(0.0, dot(n, normalize(sun + vec3(0.0, 0.0, 1.0)))), 28.0);
  vec3 base = pow(paint, vec3(0.4545));
  float light = dot(base, vec3(0.23, 0.65, 0.12));
  float dyed = smoothstep(0.13, 0.33, light) * (1.0 - smoothstep(0.80, 0.97, light));
  vec3 rgb = base * (0.78 + 0.34 * lit) + vec3(0.02, 0.05, 0.06) * (0.4 + 0.6 * lit);
  rgb += vec3(0.62, 0.91, 1.0) * 0.28 * edge + 0.12 * gloss;
  rgb += vec3(0.78, 0.94, 1.0) * (0.08 * gloss + 0.09 * edge) + vec3(0.043, 0.019, 0.008) * lit * dyed;
  pixel = vec4(mix(rgb, rgb * vec3(0.43, 0.61, 0.8) + vec3(0.1, 0.25, 0.43) * edge, night), 1.0);
}`;

// The WebGL side: shapes in the graphics card's memory, and one fish drawn at a time over the ones before.
function openGlass(createCanvas, allowSoftware) {
  const surface = openSurface({ createCanvas, allowSoftware, stencil: true, vertex: VERTEX, fragment: FRAGMENT,
    uniforms: ['motion', 'phase', 'spine', 'frills', 'joint', 'view', 'lens', 'depth', 'night', 'outline', 'colour'] });
  const { canvas, gl, uniform } = surface;
  const spine = new Float32Array(4 * (SPINE_PIECES + 1));
  let mark = 0; // of the last fish with a rim, in the stencil

  function clear(width, height, night) {
    surface.resize(width, height);
    gl.viewport(0, 0, width, height);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT | gl.STENCIL_BUFFER_BIT);
    mark = 0;
    gl.uniform1f(uniform.night, night ? 1 : 0);
  }

  // x, y and size are in the surface's pixels, and so is the thickness of the rim: { thick, colour }, or null for none. A fish that
  // turns comes so near to the glass with its head or tail that the rim around that lies in front of the rest of it. So the fish
  // leaves its mark on every pixel that it covers, also behind another one, and its rim keeps out of those. There are 255
  // marks, and once they are used up all are wiped, for each serves only until its fish has its rim.
  function draw({ key, model, motion, joint }, { x, y, size, depth, heading, phase, rim }) {
    const { vertexArray, count } = surface.shapeOf(key);
    if (motion === 'spine') {
      bendSpine(model, joint, phase, spine);
      gl.uniform4fv(uniform.spine, spine);
      gl.uniform4f(uniform.frills, ...frillsOf(model));
    }
    gl.uniform1i(uniform.motion, MOTIONS.indexOf(motion));
    gl.uniform1f(uniform.joint, joint);
    gl.uniform1f(uniform.phase, phase);
    gl.uniform2f(uniform.view, heading, TILT);
    gl.uniform4f(uniform.lens, 2 * size / canvas.width, 2 * size / canvas.height, 2 * x / canvas.width - 1, 1 - 2 * y / canvas.height);
    gl.uniform1f(uniform.depth, depth);
    gl.uniform2f(uniform.outline, 0, 0);
    gl.bindVertexArray(vertexArray);
    if (rim) {
      if (mark === 255) {
        gl.clear(gl.STENCIL_BUFFER_BIT);
        mark = 0;
      }
      mark += 1;
      gl.enable(gl.STENCIL_TEST);
      gl.stencilFunc(gl.ALWAYS, mark, 255);
      gl.stencilOp(gl.KEEP, gl.REPLACE, gl.REPLACE);
    }
    gl.drawElements(gl.TRIANGLES, count, gl.UNSIGNED_SHORT, 0);
    if (!rim) return;
    gl.stencilFunc(gl.NOTEQUAL, mark, 255);
    gl.stencilOp(gl.KEEP, gl.KEEP, gl.KEEP);
    gl.uniform2f(uniform.outline, 2 * rim.thick / canvas.width, 2 * rim.thick / canvas.height);
    gl.uniform3f(uniform.colour, ...rim.colour);
    gl.drawElements(gl.TRIANGLES, count, gl.UNSIGNED_SHORT, 0);
    gl.disable(gl.STENCIL_TEST);
  }

  return { ...surface, clear, draw };
}

// openFish({ createCanvas, meshesAt, allowSoftware }) -> { step, ready, settled, coarser, poses, draw, close }: the look's part for
// the fish, by the contract in index.js, and coarser() below. meshesAt is species.js's createFishMeshes, or a test's.
export function openFish({ createCanvas = () => document.createElement('canvas'), meshesAt = createFishMeshes, allowSoftware = false } = {}) {
  let glass = null; // opened when there is a fish to draw
  let list = null; // the residents as last seen
  let school = []; // a swimmer for each of them
  let finest = 0; // the best level this PC may still have
  let detail = LEVELS[finest]; // the level these fish are to be drawn at
  const shapes = new Map(); // of the species that are built: { key, detail, model, motion, joint }
  let missing = true; // whether the last step still had something to build
  let shown = new Map(); // how many of each kind the last frame had
  let whole = false; // whether everything was there once, since it is known which fish there are
  let clock = 0; // the time of the last step

  // The residents of a new list are new to us, also when the fish are the same: the simulation has placed them anew.
  function meet({ residents, positions }) {
    if (residents === list) return;
    list = residents;
    const species = residents.map(({ item }) => speciesOf(item));
    const kinds = residents.map(({ item, q, style }) => `${item}/${q}/${style}`); // of residents that nobody can tell apart
    const offsets = offsetsOf(species.map(({ item }) => item ?? 0), kinds, positions);
    school = residents.map(({ q }, at) => ({ at, kind: kinds[at], q, species: species[at], offset: offsets[at], turned: positions[4 * at + 3] < 0 ? 1 : 0 }));
    detail = LEVELS.slice(finest).find((level) => trianglesAt(level) <= MOST_TRIANGLES) ?? LEVELS.at(-1);
  }
  const costOf = ({ q, species }, level) => trianglesOf(species.model, level) * (hasRim(q) ? 2 : 1);
  const trianglesAt = (level) => school.reduce((sum, swimmer) => sum + costOf(swimmer, level), 0);

  // A fish turns towards where the simulation says it faces, or is as far round as another page says, with its beat.
  function turn({ time, positions, poses }) {
    const passed = max(0, time - clock);
    clock = time;
    for (const swimmer of school) {
      if (poses) [swimmer.turned, swimmer.offset] = poses.subarray(2 * swimmer.at);
      else swimmer.turned = towards(swimmer.turned, positions[4 * swimmer.at + 3] < 0 ? 1 : 0, passed / TURN_SECONDS);
    }
  }
  // For each resident how far round it is, from 0, facing right, to 1, facing left, and how far ahead in its beat, in seconds.
  const poses = () => Float64Array.from(school.flatMap(({ turned, offset }) => [turned, offset]));

  // Takes the present level away for good, because this PC is too slow for it. Returns false when there is no coarser one, or no
  // fish to draw with it.
  function coarser() {
    const next = LEVELS.indexOf(detail) + 1;
    if (!glass || next === LEVELS.length) return false;
    finest = next;
    detail = LEVELS[finest];
    return true;
  }

  const isTooFine = (species) => shapes.has(species) && isFiner(shapes.get(species).detail, detail);

  // The swimmers whose shapes are there. While one of these shapes is still finer than this many fish allow, only as many
  // as a frame may have: first those that were in the last frame, and the others a few frames later.
  function present() {
    const swimmers = school.filter(({ species }) => shapes.has(species));
    if (!swimmers.some(({ species }) => isTooFine(species))) return swimmers;
    const counts = new Map();
    const [known, others] = [[], []];
    for (const swimmer of swimmers) {
      const { kind } = swimmer;
      const count = (counts.get(kind) ?? 0) + 1;
      counts.set(kind, count);
      (count <= (shown.get(kind) ?? 0) ? known : others).push(swimmer);
    }
    let room = MOST_TRIANGLES;
    return [...known, ...others].filter((swimmer) => {
      const cost = costOf(swimmer, shapes.get(swimmer.species).detail);
      if (cost > room) return false;
      room -= cost;
      return true;
    });
  }

  // A species that is there in another detail is drawn with that one until now.
  function build(species) {
    const old = shapes.get(species);
    const key = `${species.item}/${detail}`;
    const { positions, normals, colours, reach, indices, motion, joint } = meshesAt(detail)(species.item);
    glass.load(key, indices, [[positions, [3]], [normals, [3]], [colours, [3]], [reach, [1]]]);
    shapes.set(species, { key, detail, model: species.model, motion, joint });
    if (old) glass.release(old.key);
  }

  function close() {
    glass?.close();
    glass = null;
    shapes.clear();
  }

  // The next part of the work, and whether there was any. Where the fish are only out of sight for a while (sceneryOnly) their
  // shapes stay, so that all of them are back at once.
  function work({ waterOnly, sceneryOnly }) {
    if (school.length === 0 || (waterOnly && !sceneryOnly)) {
      close();
      return false;
    }
    for (const [species, { key }] of shapes) {
      if (school.some((swimmer) => swimmer.species === species)) continue;
      glass.release(key);
      shapes.delete(species);
    }
    if (!glass) glass = openGlass(createCanvas, allowSoftware);
    else if (!glass.started()) glass.start();
    else {
      const kinds = school.map(({ species }) => species);
      // What costs a frame too much comes first, and what would only look better comes last.
      const next = kinds.find(isTooFine) ?? kinds.find((species) => !shapes.has(species)) ?? kinds.find((species) => shapes.get(species).detail !== detail);
      if (!next) return false;
      build(next);
    }
    return true;
  }

  function step(view) {
    meet(view);
    turn(view);
    glass?.alive();
    missing = work(view);
    whole = !view.waiting && (whole || !missing);
    if (missing) glass.check();
  }

  // A fish whose shape is still to come is left out.
  function draw(ctx, view) {
    const swimmers = present();
    shown = new Map();
    for (const { kind } of swimmers) shown.set(kind, (shown.get(kind) ?? 0) + 1);
    if (swimmers.length === 0) return;
    const { width, height, ratio, night, time, positions } = view;
    const { left, across: shows, spread } = paneOf(view);
    const [across, down] = [max(1, round(shows * ratio)), max(1, round(height * ratio))]; // the page's canvas, as the page makes it
    glass.clear(across, down, night);
    // By those pixels, since a scaled display cuts off or adds a part of one.
    const tank = view.span ? { width, height: down / ratio, spread, end: endOf(view.span) } : { width: across / ratio, height: down / ratio };
    const thick = RIM * min(width, height) * ratio;
    for (const { at, q, species, offset, turned } of swimmers) {
      const [x, y, z, facing] = [0, 1, 2, 3].map((k) => positions[4 * at + k]);
      if (![x, y, z, facing].every(Number.isFinite)) continue; // as the 2D tank does
      const beat = time * species.speed + offset;
      const place = placeOf({ x, y, z }, tank);
      const reach = REACH * place.size;
      if (view.span && (place.x + reach < left || place.x - reach > left + shows)) continue; // all of it is on other displays
      glass.draw(shapes.get(species), { x: (place.x - left) * ratio, y: place.y * ratio, size: place.size * ratio, depth: z,
        heading: headingOf(turned, beat), phase: phaseOf(beat), rim: hasRim(q) ? { thick, colour: rgbOf(fishColors(q, night).body) } : null });
    }
    ctx.drawImage(glass.canvas, 0, 0, across, down, left, 0, across / ratio, down / ratio);
    glass.check();
  }

  return { step, ready: () => whole, settled: () => whole && !missing, coarser, poses, draw, close };
}
