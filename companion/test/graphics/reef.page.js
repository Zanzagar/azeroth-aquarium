// The page of the reef's picture check (scripts/check-art.mjs): the painter and the Moonbell look on a real canvas, beside
// the art study's own code on another. It runs in headless Electron with WebGL drawn by the processor. The app never loads
// it.
import { createPainter } from '../../src/renderer/look/painter.js';
import { openMoonbell } from '../../src/renderer/look/moonbell/index.js';
import { drawTank } from '../../src/renderer/draw.js';

const TIME = 7.3;

function newCanvas(width, height) {
  const canvas = document.createElement('canvas');
  canvas.width = width;
  canvas.height = height;
  return canvas;
}
const pixelsOf = (canvas) => canvas.getContext('2d').getImageData(0, 0, canvas.width, canvas.height).data;

// The tank page's drawing as it will be: a look's backdrop, or today's 2D tank. The empty tank's text comes with the switch.
const drawFrame = (ctx, frame, layers) => (layers ? layers.backdrop() : drawTank(ctx, { ...frame, waterOnly: true }));

// How far one picture is from another, over red, green and blue from 0 to 255: the mean, and the share of pixels where any
// of them is more than 32 apart.
function difference(a, b) {
  const [p, q] = [pixelsOf(a), pixelsOf(b)];
  let sum = 0;
  let far = 0;
  for (let i = 0; i < p.length; i += 4) {
    const d = [0, 1, 2].map((k) => Math.abs(p[i + k] - q[i + k]));
    sum += d[0] + d[1] + d[2];
    if (Math.max(...d) > 32) far += 1;
  }
  return { mean: sum / (p.length / 4 * 3), far: far / (p.length / 4) };
}

// The study's frame, drawn by its own code. studySource and shapesSource are look-study.js's texts.
function drawStudy({ width, height, night }, { studySource, shapesSource }) {
  const surfaces = [];
  const createCanvas = () => {
    surfaces.push(newCanvas(300, 150));
    return surfaces.at(-1);
  };
  const shapes = new Function(shapesSource)();
  const study = new Function('page', studySource)({ createCanvas, shapes, night });
  const canvas = newCanvas(width, height);
  const ctx = canvas.getContext('2d');
  study.water(ctx, width, height, TIME, 1, night);
  study.props(ctx, width, height);
  for (const surface of surfaces) surface.width = 0;
  return canvas;
}

// checkReef(view, sources) -> what happened, with the picture and the study's as data: URLs.
window.checkReef = (view, sources) => {
  const canvas = newCanvas(view.width, view.height);
  const ctx = canvas.getContext('2d');
  const frame = { ...view, ratio: 1, time: TIME, residents: [], positions: [], banner: null };
  const surfaces = [];
  const createCanvas = () => {
    surfaces.push(newCanvas(300, 150));
    return surfaces.at(-1);
  };
  const strict = createPainter({ openLook: () => openMoonbell(), drawFrame });
  strict.paint(ctx, frame);
  const refused = strict.fallback();

  const painter = createPainter({ openLook: () => openMoonbell({ allowSoftware: true, createCanvas }), drawFrame });
  const times = []; // of each frame until the reef shows, in milliseconds, with the processor doing the card's work too
  let shown = false;
  while (!shown && times.length < 200) {
    const started = performance.now();
    shown = painter.paint(ctx, frame);
    times.push(Math.round(performance.now() - started));
    if (!shown && painter.fallback() !== 'loading') break;
  }
  const report = { ...view, refused, times: times.join(' '), fallback: painter.fallback() };
  if (report.fallback) return report;
  const picture = canvas.toDataURL('image/png');
  const study = drawStudy(view, sources);
  const near = difference(canvas, study);

  // A card that is lost gives the 2D tank in the very next frame, exactly as drawTank alone draws it.
  const flat = newCanvas(view.width, view.height);
  drawFrame(flat.getContext('2d'), frame);
  surfaces[0].getContext('webgl2').getExtension('WEBGL_lose_context').loseContext();
  const lost = [painter.paint(ctx, frame), painter.fallback(), difference(canvas, flat).mean];
  return { ...report, near, lost, open: surfaces.filter((s) => s.width > 0).length, picture, study: study.toDataURL('image/png') };
};
