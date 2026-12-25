// The Moonbell reef's pictures: a WebGL surface that is never on the page draws the scenery pieces (reef-mesh.js) into 2D
// pictures of their final size. Shader, poses and light are ported from the December 19 art study
// (art/moonbell-hd/lagoon.js).
//
// It works in steps, one a frame, so that no frame waits for the whole reef. A step makes at most one piece, and draws at
// most SQUARES_PER_STEP squares of the pictures. What stays afterwards is the finished backdrop, one picture per ornament and the
// jellyfish, which is drawn live. A piece is never enlarged: a rock wider than the surface is drawn square by square
// straight into the backdrop, and only where it is behind the glass.

import { FLOATS_PER_VERTEX, MATERIAL, buildPiece as buildMesh } from './reef-mesh.js';
import { ORNAMENTS, PIECE, backdropPlan, ornamentPlace } from './layout.js';
import { drawGlow, paintStep } from './light.js';

const { PI, ceil, cos, floor, max, min, round, sin } = Math;

const SURFACE_SIDE = 1024; // pixels: with 4x smoothing about 40 MB while the reef is built, whatever the window's size
const SQUARES_PER_STEP = 8;
// After a change of size, the frames it must hold still before the reef is drawn again. Until then the old one is stretched.
const FRAMES_TO_SETTLE = 5;

const ORNAMENT_TILT = 0.244;
const BACKDROP_PIECES = [PIECE.ROCKS, PIECE.KELP, PIECE.FEATHERS, PIECE.SAND, PIECE.STAR];
const FARTHEST_FIRST = [...ORNAMENTS].sort((a, b) => b.depth - a.depth);

// The live jellyfish: across and down as shares of the tank, size in pixels of the study's 610-pixel tank, phase, so that
// they do not beat together, and strength. The two small ones are far away and take another colour.
const JELLIES = [
  { across: 0.415, down: 0.312, size: 17, phase: 2, alpha: 0.47, far: true },
  { across: 0.633, down: 0.479, size: 24, phase: 0.73, alpha: 0.52, far: true },
  { across: 0.54, down: 0.326, size: 54, phase: 4.8, alpha: 0.94, far: false },
];
const JELLY = Object.freeze({
  tilt: 0.16,
  frame: 4.34, // its square picture's side, in its own units, which holds every beat
  above: 1.45, // the part of that over its middle
  glow: '#e680ff7c',
  farGlow: '#76f5ff82',
  farFilter: 'hue-rotate(-59deg) saturate(1.24)',
});
const SHADOW = 'rgba(4,16,40,.47)'; // under an ornament

const VERTEX = `#version 300 es
precision highp float;
layout(location = 0) in vec3 point;
layout(location = 1) in vec3 normal;
layout(location = 2) in vec3 colour;
layout(location = 3) in float material;
uniform vec2 view;   // turned around the upright axis, and tilted towards the glass
uniform vec4 lens;   // scale and shift from the posed piece to the square that is drawn
uniform float phase; // the jellyfish's beat
uniform highp int piece;
out vec3 rest;
out vec3 facing;
out vec3 paint;
flat out highp int kind;

vec3 pose(vec3 p) {
  float c = cos(view.x), s = sin(view.x), u = cos(view.y), v = sin(view.y);
  float z = c * p.z - s * p.x;
  return vec3(c * p.x + s * p.z, u * p.y - v * z, u * z + v * p.y);
}

void main() {
  vec3 p = point;
  if (piece == ${PIECE.JELLY}) {
    // The bell contracts from its top to its rim. What hangs below it sways more the farther down it is.
    float trail = max(-p.y, 0.0);
    float squeeze = (0.5 - 0.5 * cos(phase - 0.27 * p.y)) * smoothstep(-0.9, 0.04, p.y);
    p.xz *= 1.0 - 0.17 * squeeze;
    p.y += 0.106 * squeeze * (p.y + 0.5);
    p.x += trail * (0.146 * sin(1.58 * trail - phase * 0.8 + point.z) + 0.07 * cos(3.5 * trail - phase));
    p.z += 0.078 * trail * cos(trail * 2.0 - phase * 0.96 + point.x);
  }
  vec3 world = pose(p);
  gl_Position = vec4(world.xy * lens.xy + lens.zw, -world.z * 0.24, 1.0);
  rest = p;
  facing = pose(normal);
  paint = colour;
  kind = int(material + 0.1);
}`;

const FRAGMENT = `#version 300 es
precision highp float;
in vec3 rest;
in vec3 facing;
in vec3 paint;
flat in highp int kind;
uniform float night; // 0 by day, 1 by night
uniform highp int piece;
out vec4 pixel;

void main() {
  vec3 n = normalize(facing);
  if (n.z < 0.0) n = -n;
  float up = 0.5 + 0.5 * n.y;
  float edge = pow(1.0 - max(0.0, n.z), 2.5);
  vec3 sun = normalize(vec3(-0.56, 0.9, 0.56));
  float key = max(dot(n, sun), 0.0);
  float fill = max(dot(n, normalize(vec3(0.77, 0.47, -0.55))), 0.0);
  float glint = pow(max(0.0, dot(n, normalize(vec3(-0.35, 0.52, 1.0)))), kind == ${MATERIAL.METAL} ? 32.0 : 21.0);
  float sweep = pow(max(0.0, dot(n, normalize(vec3(0.7, 0.19, 0.5)))), 16.0);
  vec3 rgb = paint * (vec3(0.44, 0.46, 0.57) + 0.105 * up + key * vec3(0.69, 0.68, 0.66));
  rgb += vec3(0.24, 0.57, 0.67) * fill * 0.5 + edge * vec3(0.09, 0.19, 0.25);
  rgb += glint * vec3(0.24, 0.26, 0.27);
  float alpha = 1.0;
  float glow = 0.0; // how much of its own colour it keeps at night

  if (kind == ${MATERIAL.METAL}) {
    rgb += vec3(0.81, 0.68, 0.41) * glint + 0.25 * sweep + 0.14 * edge;
    rgb *= 0.92 + 0.13 * sin(6.0 * n.y + 0.5 * n.x);
  } else if (kind == ${MATERIAL.NACRE}) {
    rgb += vec3(0.37, 0.28, 0.34) * glint + vec3(0.09, 0.07, 0.14) * sin(n.y * 7.0 + n.x * 2.0) + 0.24 * sweep;
    rgb = mix(rgb, vec3(0.6, 1.0, 1.0), edge * 0.38);
    glow = 0.1;
  } else if (kind == ${MATERIAL.LUMINOUS}) {
    rgb = paint * (0.92 + 0.33 * key) + glint * 0.69 + 0.21 * edge;
    glow = 0.66;
  } else if (kind == ${MATERIAL.CUT_STONE}) {
    rgb += vec3(0.05, 0.19, 0.29) * edge + 0.18 * fill + 0.17 * sin(12.0 * rest.y + n.x * 7.0) * paint;
    rgb += 0.25 * sweep;
    glow = 0.19;
  } else if (kind == ${MATERIAL.BLADE}) {
    rgb += paint * 0.29 * max(0.0, dot(-n, sun));
    glow = 0.08;
  } else if (kind == ${MATERIAL.WATER_GLASS}) {
    rgb += vec3(0.34, 0.04, 0.51) * edge + 0.41 * glint;
    glow = 0.43;
    alpha = 0.68 + 0.29 * edge;
  } else if (kind == ${MATERIAL.SEABED}) {
    float ripple = abs(sin(38.0 * rest.z + 2.3 * sin(4.0 * rest.x + rest.z * 3.0) + cos(8.0 * rest.x + rest.z * 8.0)));
    rgb = paint * (0.59 + up * 0.36) + 0.115 * pow(1.0 - ripple, 3.0);
  }
  if (piece == ${PIECE.JELLY}) glow += 0.18;
  // Pieces that stand on the sand are darker near their foot.
  bool stands = piece <= ${PIECE.GRASS} || piece == ${PIECE.ROCKS} || piece == ${PIECE.FEATHERS};
  if (stands) rgb *= 0.65 + 0.35 * smoothstep(0.02, 0.55, rest.y);
  vec3 dusk = rgb * vec3(0.39, 0.51, 0.78) + edge * vec3(0.06, 0.17, 0.33) + paint * glow;
  pixel = vec4(mix(rgb, dusk, night), alpha);
}`;

// WebGL without a graphics card would keep the whole processor busy. These are the names it goes by.
const SOFTWARE = /swiftshader|llvmpipe|softpipe|software|basic render/i;

const DROPPED = 'The graphics card dropped the reef';

// An error the painter reports as "unsupported": trying again cannot help on this computer.
const unsupported = (message) => Object.assign(new Error(message), { unsupported: true });

// A canvas gives its memory back at once when it has no size.
function empty(canvas) {
  canvas.width = 0;
  canvas.height = 0;
}

const present = (made, what) => {
  if (!made) throw new Error(`The graphics card gave no ${what}`);
  return made;
};

function compile(gl) {
  const program = present(gl.createProgram(), 'program');
  try {
    for (const [type, source] of [[gl.VERTEX_SHADER, VERTEX], [gl.FRAGMENT_SHADER, FRAGMENT]]) {
      const shader = present(gl.createShader(type), 'shader');
      gl.attachShader(program, shader);
      gl.deleteShader(shader); // the program keeps it for as long as it needs it
      gl.shaderSource(shader, source);
      gl.compileShader(shader);
      if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(shader));
    }
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(program));
  } catch (error) {
    gl.deleteProgram(program);
    throw error;
  }
  return program;
}

// The corners of the box around a mesh, for finding the part of a picture a piece can touch.
function cornersOf(vertices) {
  const low = [Infinity, Infinity, Infinity];
  const high = [-Infinity, -Infinity, -Infinity];
  for (let k = 0; k < vertices.length; k += FLOATS_PER_VERTEX) {
    for (let axis = 0; axis < 3; axis++) {
      low[axis] = min(low[axis], vertices[k + axis]);
      high[axis] = max(high[axis], vertices[k + axis]);
    }
  }
  return [0, 1, 2, 3, 4, 5, 6, 7].map((i) => [i & 1 ? high[0] : low[0], i & 2 ? high[1] : low[1], i & 4 ? high[2] : low[2]]);
}

// Puts the triangles of clear glass last, in place, so that they mix with what is behind them. Returns how many indices
// come before them.
function glassLast({ vertices, indices }) {
  const isGlass = (k) => vertices[indices[k] * FLOATS_PER_VERTEX + 9] === MATERIAL.WATER_GLASS;
  const solid = [];
  const glass = [];
  for (let k = 0; k < indices.length; k += 3) (isGlass(k) ? glass : solid).push(indices[k], indices[k + 1], indices[k + 2]);
  indices.set(solid);
  indices.set(glass, solid.length);
  return solid.length;
}

// The WebGL side: pieces in the graphics card's memory, and one square drawn at a time.
function openSurface(createCanvas, allowSoftware) {
  const canvas = createCanvas();
  const gl = canvas.getContext('webgl2',
    { alpha: true, antialias: true, depth: true, failIfMajorPerformanceCaveat: !allowSoftware });
  const pieces = new Map();
  let program = null;
  let uniform = null;

  function close() {
    releaseAllBut(null);
    if (program) gl.deleteProgram(program);
    program = null;
    gl?.getExtension('WEBGL_lose_context')?.loseContext();
    empty(canvas);
  }
  // Closes what is open already, because nobody else holds it yet.
  function refuse(error) {
    close();
    throw error;
  }
  if (!gl) refuse(unsupported('No WebGL 2 with a graphics card'));
  const names = gl.getExtension('WEBGL_debug_renderer_info');
  const renderer = String(gl.getParameter(names ? names.UNMASKED_RENDERER_WEBGL : gl.RENDERER));
  const attributes = gl.getContextAttributes();
  if (gl.isContextLost()) refuse(new Error(DROPPED)); // the answers above are empty then, and say nothing about the card
  if (!allowSoftware && SOFTWARE.test(renderer)) refuse(unsupported(`WebGL runs without a graphics card: ${renderer}`));
  if (!attributes.depth) refuse(unsupported('No depth buffer'));

  function start() {
    program = compile(gl);
    uniform = Object.fromEntries(['view', 'lens', 'phase', 'night', 'piece']
      .map((name) => [name, gl.getUniformLocation(program, name)]));
    gl.useProgram(program);
    gl.enable(gl.DEPTH_TEST);
    gl.blendFuncSeparate(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA, gl.ONE, gl.ONE_MINUS_SRC_ALPHA);
  }

  function load(piece, mesh) {
    const made = { buffers: [], vertexArray: null };
    pieces.set(piece, made); // first, so that a piece that fails half way is still released
    made.corners = cornersOf(mesh.vertices);
    made.solid = piece === PIECE.JELLY ? glassLast(mesh) : mesh.indices.length;
    made.count = mesh.indices.length;
    made.vertexArray = present(gl.createVertexArray(), 'vertex array');
    gl.bindVertexArray(made.vertexArray);
    for (const [target, data] of [[gl.ARRAY_BUFFER, mesh.vertices], [gl.ELEMENT_ARRAY_BUFFER, mesh.indices]]) {
      const buffer = present(gl.createBuffer(), 'buffer');
      made.buffers.push(buffer);
      gl.bindBuffer(target, buffer);
      gl.bufferData(target, data, gl.STATIC_DRAW);
    }
    const bytes = Float32Array.BYTES_PER_ELEMENT;
    for (const [i, [size, first]] of [[3, 0], [3, 3], [3, 6], [1, 9]].entries()) {
      gl.enableVertexAttribArray(i);
      gl.vertexAttribPointer(i, size, gl.FLOAT, false, FLOATS_PER_VERTEX * bytes, first * bytes);
    }
    gl.bindVertexArray(null);
  }
  function release(piece) {
    const { buffers, vertexArray } = pieces.get(piece);
    gl.deleteVertexArray(vertexArray);
    for (const buffer of buffers) gl.deleteBuffer(buffer);
    pieces.delete(piece);
  }
  function releaseAllBut(kept) {
    for (const piece of [...pieces.keys()]) if (piece !== kept) release(piece);
  }

  function resize(side) {
    if (canvas.width === side && canvas.height === side) return;
    canvas.width = side;
    canvas.height = side;
    if (gl.drawingBufferWidth !== side || gl.drawingBufferHeight !== side) {
      throw new Error('The graphics card has no room for the reef');
    }
  }

  // Draws a piece, placed as layout.js places it but in the target's own pixels, into the surface's top left corner: the
  // part that falls in area, { x, y, width, height }, which must fit the surface.
  function draw({ piece, x, y, scaleX, scaleY, yaw, tilt }, area, night, phase = 0) {
    const { vertexArray, solid, count } = pieces.get(piece);
    gl.viewport(0, canvas.height - area.height, area.width, area.height);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    gl.uniform4f(uniform.lens, 2 * scaleX / area.width, 2 * scaleY / area.height,
      2 * (x - area.x) / area.width - 1, 1 - 2 * (y - area.y) / area.height);
    gl.uniform2f(uniform.view, yaw, tilt);
    gl.uniform1f(uniform.phase, phase);
    gl.uniform1f(uniform.night, night ? 1 : 0);
    gl.uniform1i(uniform.piece, piece);
    gl.bindVertexArray(vertexArray);
    gl.drawElements(gl.TRIANGLES, solid, gl.UNSIGNED_INT, 0);
    if (solid < count) {
      gl.enable(gl.BLEND);
      gl.depthMask(false);
      gl.drawElements(gl.TRIANGLES, count - solid, gl.UNSIGNED_INT, solid * Uint32Array.BYTES_PER_ELEMENT);
      gl.depthMask(true);
      gl.disable(gl.BLEND);
    }
    return canvas;
  }

  function alive() {
    if (gl.isContextLost()) throw new Error(DROPPED);
  }
  // Asking for errors makes the processor wait for the card, so this is asked once after each step or frame, not each draw.
  function check() {
    alive();
    const error = gl.getError();
    if (error !== gl.NO_ERROR) throw new Error(`The graphics card reported error ${error}`);
  }

  return {
    start, load, release, releaseAllBut, resize, draw, alive, check, close,
    started: () => program !== null,
    has: (piece) => pieces.has(piece),
    cornersOf: (piece) => pieces.get(piece).corners,
  };
}

// The whole pixels behind the glass that a placed piece can touch, with one more on each side for its smoothed edge. A
// piece that stands beside the glass gets an area with no squares in it.
function areaOf(corners, { x, y, scaleX, scaleY, yaw, tilt }, width, height) {
  const [c, s, u, v] = [cos(yaw), sin(yaw), cos(tilt), sin(tilt)];
  const across = corners.map(([px, , pz]) => x + (c * px + s * pz) * scaleX);
  const down = corners.map(([px, py, pz]) => y - (u * py - v * (c * pz - s * px)) * scaleY);
  const left = max(0, floor(min(...across)) - 1);
  const top = max(0, floor(min(...down)) - 1);
  const right = min(width, ceil(max(...across)) + 1);
  const bottom = min(height, ceil(max(...down)) + 1);
  return { x: left, y: top, width: right - left, height: bottom - top };
}

// The squares, each no larger than the surface, that make up an area.
function* squaresOf(area) {
  for (let y = area.y; y < area.y + area.height; y += SURFACE_SIDE) {
    for (let x = area.x; x < area.x + area.width; x += SURFACE_SIDE) {
      yield { x, y, width: min(SURFACE_SIDE, area.x + area.width - x), height: min(SURFACE_SIDE, area.y + area.height - y) };
    }
  }
}

// openReef({ createCanvas, buildPiece, allowSoftware }) -> { step, ready, drawBackdrop, drawJellies, drawOrnaments, asBuilt,
// close }.
// Every view holds width and height in the page's pixels, ratio (screen pixels to one of them), time in seconds, and night.
// It throws when it cannot go on. The error has unsupported: true when this computer has no graphics card for it.
export function openReef({ createCanvas = () => document.createElement('canvas'), buildPiece = buildMesh,
  allowSoftware = false } = {}) {
  const surface = openSurface(createCanvas, allowSoftware);
  let shown = null; // the finished pictures
  let building = null; // { key, work, pictures } while there is work to do
  let night = false; // what the last step asked for
  let waiting = { key: null, frames: 0 };

  const keyOf = (view) => [view.width, view.height, view.ratio, Boolean(view.night)].join('/');
  const drop = (pictures) => pictures.contexts.forEach((ctx) => empty(ctx.canvas));
  function newPicture(pictures, width, height) {
    const canvas = createCanvas();
    const ctx = canvas.getContext('2d');
    if (!ctx) empty(canvas);
    pictures.contexts.push(present(ctx, 'picture'));
    // The computer may take a picture's memory back, and then gives an empty picture in its place.
    canvas.addEventListener('contextlost', () => { pictures.lost = true; });
    canvas.width = width;
    canvas.height = height;
    return ctx;
  }
  function requireIntact(pictures) {
    if (pictures.lost || pictures.contexts.some((ctx) => ctx.isContextLost())) throw new Error(DROPPED);
  }

  // One piece in each step. A piece still there from an interrupted build is used again.
  function* load(piece) {
    if (surface.has(piece)) return;
    surface.load(piece, buildPiece(piece));
    yield;
  }

  // A placement in screen pixels, and the area of the screen it can touch.
  function onScreen(placement, { ratio }, { width, height }) {
    const { x, y, scaleX, scaleY } = placement;
    const placed = { ...placement, x: x * ratio, y: y * ratio, scaleX: scaleX * ratio, scaleY: scaleY * ratio };
    return { placed, area: areaOf(surface.cornersOf(placement.piece), placed, width, height) };
  }

  // Draws a placed piece, square by square, on a picture whose top left corner is at origin on the screen. It counts over the
  // whole build, so that no step draws more than its share, whatever it draws.
  function* stamp(ctx, { placed, area }, pictures, origin = { x: 0, y: 0 }) {
    for (const square of squaresOf(area)) {
      const { x, y, width, height } = square;
      const image = surface.draw(placed, square, pictures.view.night);
      ctx.drawImage(image, 0, 0, width, height, x - origin.x, y - origin.y, width, height);
      pictures.squares += 1;
      if (pictures.squares % SQUARES_PER_STEP === 0) yield;
    }
  }

  function* paintBackdrop(view, pictures) {
    const { ratio } = view;
    const ctx = newPicture(pictures, pictures.size.width, pictures.size.height);
    for (const step of backdropPlan(view.width, view.height)) {
      if (step.paint) {
        ctx.setTransform(ratio, 0, 0, ratio, 0, 0);
        ctx.globalAlpha = 1;
        paintStep(ctx, step, view);
        continue;
      }
      ctx.setTransform(1, 0, 0, 1, 0, 0);
      ctx.globalAlpha = step.alpha;
      yield* stamp(ctx, onScreen(step, view, pictures.size), pictures);
    }
    pictures.backdrop = ctx.canvas;
  }

  function* paintOrnament(ornament, view, pictures) {
    const { x, y, unit } = ornamentPlace(ornament, view.width, view.height);
    const placement = { piece: ornament.piece, x, y, scaleX: unit, scaleY: unit, yaw: ornament.turn * PI / 180,
      tilt: ORNAMENT_TILT };
    const spot = onScreen(placement, view, pictures.size);
    const ctx = newPicture(pictures, spot.area.width, spot.area.height); // never empty: each stands behind the glass
    yield* stamp(ctx, spot, pictures, spot.area);
    pictures.ornaments.push({ canvas: ctx.canvas, area: spot.area, foot: { x, y, unit } });
  }

  function* build(view, pictures) {
    if (!surface.started()) {
      surface.start();
      yield;
    }
    surface.resize(SURFACE_SIDE);
    for (const piece of BACKDROP_PIECES) yield* load(piece);
    yield* paintBackdrop(view, pictures);
    for (const piece of BACKDROP_PIECES) surface.release(piece);
    for (const ornament of FARTHEST_FIRST) {
      yield* load(ornament.piece);
      yield* paintOrnament(ornament, view, pictures);
      surface.release(ornament.piece);
    }
    yield* load(PIECE.JELLY);
  }

  const ready = () => shown !== null && shown.view.night === night;

  // The tank's canvas in screen pixels, as the page makes it.
  const sizeOf = ({ width, height, ratio }) => ({ width: max(1, round(width * ratio)), height: max(1, round(height * ratio)) });

  function discardBuild() {
    if (building) drop(building.pictures);
    building = null;
  }
  // Gives up a build that nothing goes on from, with the pieces it had made.
  function abandonBuild() {
    discardBuild();
    surface.releaseAllBut(PIECE.JELLY);
  }
  function begin(key, { width, height, ratio }) {
    const view = { width, height, ratio, night };
    const pictures = { key, view, size: sizeOf(view), contexts: [], lost: false, squares: 0, backdrop: null, ornaments: [] };
    building = { key, pictures, work: build(view, pictures) };
    waiting = { key: null, frames: 0 }; // another change of size has to hold still from the start again
  }
  // Whether the view has asked for the same pictures for a few frames. A window that is being resized never does.
  function hasSettled(key) {
    waiting = { key, frames: waiting.key === key ? waiting.frames + 1 : 0 };
    return waiting.frames >= FRAMES_TO_SETTLE;
  }

  function step(view) {
    surface.alive();
    if (shown) requireIntact(shown);
    night = Boolean(view.night);
    const key = keyOf(view);
    if (shown?.key === key) {
      abandonBuild();
      waiting = { key: null, frames: 0 };
      return;
    }
    if (building?.key !== key) {
      if (ready() && !hasSettled(key)) {
        abandonBuild();
        return;
      }
      discardBuild(); // but keeps its pieces: the next build uses them
      begin(key, view);
    }
    const { done } = building.work.next();
    surface.check();
    requireIntact(building.pictures);
    if (!done) return;
    if (shown) drop(shown);
    shown = building.pictures;
    building = null;
  }

  // Draws what belongs to the finished pictures: draw gets the view with the size they were made for, and what it draws is
  // stretched to this view's until the new pictures are finished.
  function asBuilt(ctx, view, draw) {
    const { size, view: { width, height, ratio } } = shown;
    const now = sizeOf(view);
    ctx.save();
    // By whole screen pixels, so that the pictures reach the edges of the tank's canvas at any ratio.
    ctx.scale(now.width / view.ratio / (size.width / ratio), now.height / view.ratio / (size.height / ratio));
    draw({ ...view, width, height });
    ctx.restore();
  }

  function drawBackdrop(ctx, view) {
    const { backdrop, size, view: { ratio } } = shown;
    asBuilt(ctx, view, () => ctx.drawImage(backdrop, 0, 0, size.width / ratio, size.height / ratio));
  }

  // Three jellyfish that beat and drift. They are part of the scenery: no fish of the player's is ever one of them.
  function drawJellies(ctx, { width, height, ratio, time }) {
    const unit = min(width, height) / 610;
    const sideOf = (size) => min(SURFACE_SIDE, ceil(JELLY.frame * size * unit * ratio));
    if (!building) surface.resize(max(...JELLIES.map(({ size }) => sideOf(size))));
    for (const { across, down, size, phase, alpha, far } of JELLIES) {
      const scale = size * unit;
      const side = sideOf(size);
      const beat = time * 1.46 + phase;
      ctx.save();
      ctx.translate(width * across + scale * 0.34 * sin(beat * 0.24),
        height * down + scale * (0.25 * sin(beat * 0.59) + 0.11 * cos(beat - 0.45)));
      ctx.rotate(-0.1 + 0.17 * sin(phase + time * 0.52));
      ctx.globalAlpha = alpha;
      drawGlow(ctx, 0, 0, scale * 1.97, far ? JELLY.farGlow : JELLY.glow);
      if (far) ctx.filter = JELLY.farFilter;
      const perUnit = side / JELLY.frame; // pixels
      const placed = { piece: PIECE.JELLY, x: side / 2, y: JELLY.above * perUnit, scaleX: perUnit, scaleY: perUnit,
        yaw: 0.37 * cos(time * 0.38 + phase), tilt: JELLY.tilt };
      const image = surface.draw(placed, { x: 0, y: 0, width: side, height: side }, night, beat);
      const span = JELLY.frame * scale;
      ctx.drawImage(image, 0, 0, side, side, -span / 2, -JELLY.above * scale, span, span);
      ctx.restore();
    }
    surface.check(); // after an error or a loss just now they are not there
  }

  function drawOrnament(ctx, { canvas, area, foot }, ratio) {
    ctx.save();
    ctx.translate(foot.x, foot.y);
    ctx.scale(foot.unit, foot.unit);
    ctx.fillStyle = SHADOW;
    ctx.beginPath();
    ctx.ellipse(0, 0.018, 1.06, 0.153, -0.03, 0, 2 * PI);
    ctx.fill();
    ctx.restore();
    ctx.drawImage(canvas, area.x / ratio, area.y / ratio, area.width / ratio, area.height / ratio);
  }
  // The last of a frame's drawing, so this is where a picture lost at any time in the frame is noticed.
  function drawOrnaments(ctx, view) {
    asBuilt(ctx, view, () => {
      for (const ornament of shown.ornaments) drawOrnament(ctx, ornament, shown.view.ratio);
    });
    requireIntact(shown);
  }

  function close() {
    discardBuild();
    if (shown) drop(shown);
    shown = null;
    surface.close();
  }

  return { step, ready, drawBackdrop, drawJellies, drawOrnaments, asBuilt, close };
}
