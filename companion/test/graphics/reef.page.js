// The page of the reef's picture check (scripts/check-art.mjs): the painter and the Moonbell look on a real canvas, beside
// the art study's own code on another. It runs in headless Electron with WebGL drawn by the processor. The app never loads
// it.
import { createPainter } from '../../src/renderer/look/painter.js';
import { openMoonbell } from '../../src/renderer/look/moonbell/index.js';
import { drawTank } from '../../src/renderer/draw.js';
import { difference, newCanvas, studyReef } from './pictures.js';

// checkReef(view, sources) -> what happened, with the picture and the study's as data: URLs by name.
window.checkReef = (view, sources) => {
  const canvas = newCanvas(view.width, view.height);
  const ctx = canvas.getContext('2d');
  const frame = { ...view, ratio: 1, residents: [], positions: [], banner: null, waterOnly: true }; // no text: the study has none
  const surfaces = [];
  const createCanvas = () => {
    surfaces.push(newCanvas(300, 150));
    return surfaces.at(-1);
  };
  const strict = createPainter({ openLook: () => openMoonbell(), drawFrame: drawTank });
  strict.paint(ctx, frame);
  const refused = strict.fallback();

  const painter = createPainter({ openLook: () => openMoonbell({ allowSoftware: true, createCanvas }), drawFrame: drawTank });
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
  const pictures = { '': canvas.toDataURL('image/png') };
  const { canvas: study, close } = studyReef(view, sources);
  close();
  pictures.study = study.toDataURL('image/png');
  const near = difference(canvas, study);

  // A card that is lost gives the 2D tank in the very next frame, exactly as drawTank alone draws it.
  const flat = newCanvas(view.width, view.height);
  drawTank(flat.getContext('2d'), frame);
  surfaces[0].getContext('webgl2').getExtension('WEBGL_lose_context').loseContext();
  const lost = [painter.paint(ctx, frame), painter.fallback(), difference(canvas, flat).mean];
  return { ...report, near, lost, open: surfaces.filter((s) => s.width > 0).length, pictures };
};
