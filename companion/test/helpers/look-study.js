'use strict';
// The Moonbell HD study's own scripts (art/moonbell-hd/, kept as the study left them), run as the reference that the port in
// src/renderer/look/moonbell/ is compared with. They are classic page scripts that share one global scope, so each is
// run inside a function that supplies the page's names. Tests only: nothing under src/ may run code from text.
const fs = require('node:fs');
const path = require('node:path');

const STUDY = path.resolve(__dirname, '..', '..', '..', 'art', 'moonbell-hd');
const sourceOf = (name) => fs.readFileSync(path.join(STUDY, name), 'utf8');

// studyShapes() -> { names, build(index) }: tide.js. build returns { a: vertices, b: indices }.
const studyShapes = () => new Function(`${sourceOf('tide.js')}\nreturn reefs;`)();

// The part of a script from one text up to another, or to its end.
function cut(source, from, to) {
  const start = source.indexOf(from);
  const end = to ? source.indexOf(to, start) : source.length;
  if (start < 0 || end < 0) throw new Error(`the study has no ${start < 0 ? from : to}`);
  return source.slice(start, end);
}

// The text of a function body that takes page, { createCanvas, shapes, night }, and returns { water, props, places }: how the
// study's page draws one frame of its HD reef (page.html, repaint). water(ctx, width, height, time, ratio, night) comes
// first, then props(ctx, width, height). places are the study's six ornaments.
function studyFrameSource() {
  const layout = sourceOf('layout.js');
  return `
    const swim = true, flat = false, hasPaint = true, matchScene = true, artMode = 'hd', habitat = 1, dark = page.night;
    const document = { createElement: () => page.createCanvas() }, gl = true, reefs = page.shapes, repaint = () => {};
    const horizons = {}, decor = {};
    ${cut(layout, 'const original=[', 'let layout=')}
    const layout = structuredClone(original);
    ${sourceOf('cove.js')}
    ${sourceOf('lagoon.js')}
    ${cut(layout, 'function props(')}
    return { water, props, places: original };`;
}

// studyFrame({ createCanvas, shapes, night }) -> that function's result. shapes is what studyShapes gives, or a stand-in.
const studyFrame = (page) => new Function('page', studyFrameSource())(page);

// The text of a function body that draws one whole frame of the study, its reef and its swimming fish, and returns that canvas
// and one with the fish alone, { tank, school }. It takes page, { createCanvas, scene, night, width, height, time, positions, beats, fish }: scene is studyFrame's result,
// beats is how far each fish is in its beat, in seconds, and fish are [{ positions, normals, colours, indices, poses }]: a
// shape as buildFish makes it, and its eight poses of a beat, as study-pose.js gives them. The study kept those in files
// that Blender made; upload() stores the same in the graphics card. The rest is page.html's own code. It joined the shaders
// of other art styles into the HD one, which never runs them, so here they are only names.
function studyFishSource() {
  const page = sourceOf('page.html');
  const beats = /time\*\[[\d.,]+\]\[i\]\+i\*\.26/;
  const repaint = cut(page, 'function repaint(){', 'let last=0;');
  if (!beats.test(repaint)) throw new Error('the study counts its beats in another way');
  return `
    const { createCanvas, scene: { water, props }, night: dark, positions, time } = page;
    const currents = 'layout(location=11) in vec3 smoothNormal; uniform bool sculpted, illustrated; vec3 swimming(vec3 p, inout vec3 n) { return p; }';
    const glazing = 'uniform bool studyFish; in vec2 st; in vec3 facet; vec3 portraitColor(vec3 n, vec3 l) { return n; }';
    const pearlLight = 'uniform bool pearl; vec3 pearlColor(vec3 l) { return l; }';
    const scalePaint = 'uniform bool sculpted, illustrated; vec3 flankColor(vec3 l) { return l; }';
    ${cut(page, 'const VERT=', 'function repaint(){')}
    const canvas = createCanvas(), under = createCanvas(), school = createCanvas();
    const gl = canvas.getContext('webgl2', { alpha: true, antialias: true, preserveDrawingBuffer: true }), ctx = under.getContext('2d');
    const program = gl.createProgram();
    for (const [kind, text] of [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, FRAG]]) {
      const shader = gl.createShader(kind);
      gl.shaderSource(shader, text);
      gl.compileShader(shader);
      gl.attachShader(program, shader);
    }
    gl.linkProgram(program);
    if (!gl.getProgramParameter(program, gl.LINK_STATUS)) throw new Error('the study: ' + gl.getProgramInfoLog(program));
    gl.useProgram(program);
    gl.enable(gl.DEPTH_TEST);

    const upright = (list) => Float32Array.from(list, (_, i) => (i % 3 === 0 ? list[i] : i % 3 === 1 ? list[i + 1] : -list[i - 1]));
    const linear = (c) => (c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
    function upload({ positions: rest, normals, colours, indices, poses }) {
      const vao = gl.createVertexArray();
      gl.bindVertexArray(vao);
      const fill = (kind, data) => { gl.bindBuffer(kind, gl.createBuffer()); gl.bufferData(kind, data, gl.STATIC_DRAW); };
      fill(gl.ELEMENT_ARRAY_BUFFER, indices);
      const moved = poses.map((pose) => upright(pose.map((v, i) => v - rest[i])));
      [upright(rest), colours.map(linear), ...moved, , upright(normals)].forEach((data, input) => {
        fill(gl.ARRAY_BUFFER, data);
        gl.enableVertexAttribArray(input);
        gl.vertexAttribPointer(input, 3, gl.FLOAT, false, 0, 0);
      });
      // The keys of its animation: 32 frames to a beat, each pose blended in and out as build_fish.py sets it.
      const frames = Float32Array.from({ length: 33 }, (_, i) => i / 24);
      const weights = Float32Array.from({ length: 33 * 8 }, (_, k) => {
        const d = Math.abs((Math.floor(k / 8) / 4 - k % 8 + 4 + 8) % 8 - 4);
        return d <= 1 ? (4 - 6 * d * d + 3 * d ** 3) / 6 : Math.max(0, 2 - d) ** 3 / 6;
      });
      return { vao, smooth: true, frames, weights, count: indices.length, indexType: gl.UNSIGNED_SHORT };
    }
    const names = page.fish.map(() => ''), schools = { hd: page.fish.map(upload) }, fish = schools.hd, artMode = 'hd', decor = {};
    const swim = true, flat = false, editing = false, ready = true, hasPaint = true, matchScene = true, habitat = 1, selected = -1;
    const included = names.map(() => true), looks = names.map(() => ({ pigment: 0, pattern: 0, scale: 100 }));
    const id = () => ({}), devicePixelRatio = 1, panel = { clientWidth: page.width, clientHeight: page.height };
    const lagoon = { active: () => true, ready: () => true };
    let targets, yaw, pitch;
    ${/yaw=-[\d.]+;pitch=-[\d.]+;/.exec(cut(sourceOf('layout.js'), 'function goSwim('))[0]}
    ${repaint.replace(beats, 'page.beats[i]')}
    repaint();
    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.drawImage(canvas, 0, 0);
    Object.assign(school, { width: canvas.width, height: canvas.height });
    school.getContext('2d').drawImage(canvas, 0, 0);
    gl.getExtension('WEBGL_lose_context').loseContext();
    return { tank: under, school };`;
}

// studyPlaces({ width, height, positions }) -> where the study's page draws each of its twelve fish while they swim, by its own
// arithmetic (page.html, repaint): x and y from -1 to 1, z, facing, and size, the pixels to one unit of a fish. positions are
// the simulation's: x, y, z and facing for each.
function studyPlaces({ width, height, positions }) {
  const source = `const { width: W, height: H, positions } = page, swim = true, selected = -1, time = 0, targets = [];
    const names = Array(12).fill(''), visible = () => false, cols = 4, rows = 3;
    ${cut(sourceOf('page.html'), 'const poses=names.map(', 'const geom=')}
    return poses;`;
  return new Function('page', source)({ width, height, positions });
}

// placementOf(mark) -> where one drawn picture puts its piece, in canvas pixels: foot, the piece's own point (0, 0, 0), and
// across and up, one unit along the picture's x and y; with its pose and light. mark is an 'image' mark of look-canvas.js,
// of the study's reef or of the port's: both draw a piece with WebGL, but through different uniforms.
function placementOf(mark) {
  const { image, source: [sx, sy, sw, sh], shown, alpha, filter, corner, right, down } = mark;
  // From the drawn picture's own pixels to the canvas.
  const place = ([x, y]) => [0, 1].map((k) => corner[k] + (x - sx) / sw * (right[k] - corner[k]) + (y - sy) / sh * (down[k] - corner[k]));
  if (!shown) { // a picture kept on a canvas of its own, which holds the piece
    const { foot, across, up, ...rest } = placementOf(image.marks.at(-1));
    const tip = (d) => place([foot[0] + d[0], foot[1] + d[1]]);
    const from = (d) => tip(d).map((v, k) => v - place(foot)[k]);
    return { ...rest, alpha, filter, foot: place(foot), across: from(across), up: from(up) };
  }
  const { uniforms: u, viewport: [left, bottom, w, h] } = shown.draws[0];
  const [yaw, tilt] = u.view;
  // Clip space = world * scale + shift, where the study's world has its middle at height u.frame[0].
  const [scaleX, scaleY, shiftX, shiftY] = u.lens ?? [u.frame[1], u.frame[2], 0, -u.frame[0] * Math.cos(tilt) * u.frame[2]];
  const point = (x, y) => place([left + (x * scaleX + shiftX + 1) / 2 * w, shown.height - bottom - (y * scaleY + shiftY + 1) / 2 * h]);
  const foot = point(0, 0);
  const from = ([x, y]) => [x - foot[0], y - foot[1]];
  return { piece: (u.piece ?? u.item)[0], yaw, tilt, night: u.night[0], phase: u.phase[0], alpha, filter, foot,
    across: from(point(1, 0)), up: from(point(0, 1)) };
}

module.exports = { sourceOf, studyShapes, studyFrameSource, studyFrame, studyFishSource, studyPlaces, placementOf };
