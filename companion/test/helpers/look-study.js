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

module.exports = { sourceOf, studyShapes, studyFrameSource, studyFrame, placementOf };
