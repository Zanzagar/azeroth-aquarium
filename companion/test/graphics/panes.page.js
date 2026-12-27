// The page of the picture check (scripts/check-art.mjs) for one tank across two displays: the two pages' halves, drawn from one
// scene as the app hands it from page to page, and both side by side. It runs in headless Electron with WebGL drawn by the
// processor. The app never loads it.
import { createPainter } from '../../src/renderer/look/painter.js';
import { openMoonbell } from '../../src/renderer/look/moonbell/index.js';
import { partFrom, spanOf } from '../../src/renderer/look/panes.js';
import { readScene, writeScene } from '../../src/renderer/look/scene.js';
import { drawTank } from '../../src/renderer/draw.js';
import { TANKS } from '../helpers/look-tanks.js';
import { difference, newCanvas, pixelsOf } from './pictures.js';

// The study's twelve, and in the middle of them, on the line, a Whimsyfin that swims to the right.
const EDGE = { item: 251524, q: 1, archetype: 'smallfish' };
const twelve = TANKS['twelve-fish'];
const RESIDENTS = [EDGE, ...twelve.residents.map(({ item, q }) => ({ item, q, archetype: 'smallfish' }))];
const POSITIONS = Float64Array.of(0.5, 0.58, 0.1, 1, ...twelve.positions);

// One page of the tank: own is its place, or null for a single page that shows all of it.
function openPage({ width, height, night, time }, own) {
  const span = spanOf(partFrom(new URLSearchParams({ panes: `${width}x${height},${width}x${height}`, pane: String(own ?? 0) })), { width, height });
  if (own === null) span.across = span.width;
  const canvas = newCanvas(span.across, height);
  const surfaces = [];
  const createCanvas = () => {
    surfaces.push(newCanvas(300, 150));
    return surfaces.at(-1);
  };
  const painter = createPainter({ openLook: () => openMoonbell({ allowSoftware: true, createCanvas }), drawFrame: drawTank });
  // Until every fish is there.
  function paint(scene) {
    const frame = { width: span.width, height, ratio: 1, span, night, time, waiting: false, waterOnly: false, banner: null, messageAlpha: 0, passed: 0, due: 1 / 30, ...scene };
    for (let frames = 0; frames < 200; frames++) if (painter.paint(canvas.getContext('2d'), frame) || painter.fallback() !== 'loading') break;
    painter.paint(canvas.getContext('2d'), frame);
  }
  // How many pixels of the page's 60 columns beside the line one fish covers that is alone in the tank: on its own surface, and as well on
  // the page, or a fish that never got there would count.
  function onLine(residents, positions) {
    paint({ residents, positions });
    const data = pixelsOf(copyOf(surfaces.findLast((surface) => surface.getContext('2d') === null)));
    const [page, across] = [pixelsOf(canvas), canvas.width];
    let count = 0;
    for (let i = 0; i < data.length; i += 4) {
      const x = i / 4 % across;
      const isBeside = own === 0 ? x >= across - 60 : x < 60;
      if (isBeside && data[i + 3] === 255 && [0, 1, 2].every((k) => Math.abs(data[i + k] - page[i + k]) <= 2)) count += 1;
    }
    return count;
  }
  return { canvas, painter, paint, onLine };
}
const copyOf = (canvas) => {
  const copy = newCanvas(canvas.width, canvas.height);
  copy.getContext('2d').drawImage(canvas, 0, 0);
  return copy;
};

// checkPanes({ width, height, night, time, compare }) -> why each page went to 2D, if it did, how many pixels the fish on the line
// has beside it on each display, near: how far both halves are from the same tank on one page, and the pictures as data: URLs by name.
window.checkPanes = ({ compare, ...view }) => {
  const [left, right] = [openPage(view, 0), openPage(view, 1)];
  right.paint({ residents: RESIDENTS, positions: POSITIONS });
  const scene = readScene(writeScene({ time: view.time, waiting: false, waterOnly: false, residents: RESIDENTS, positions: POSITIONS, poses: right.painter.poses() }), []);
  left.paint(scene);
  const both = newCanvas(2 * view.width, view.height);
  [left, right].forEach(({ canvas }, i) => both.getContext('2d').drawImage(canvas, i * view.width, 0));
  const pictures = Object.fromEntries([['left', left.canvas], ['right', right.canvas], ['both', both]].map(([name, canvas]) => [name, canvas.toDataURL('image/png')]));
  const report = { ...view, fallbacks: [left, right].map(({ painter }) => painter.fallback()), edge: [left, right].map((page) => page.onLine([EDGE], POSITIONS.slice(0, 4))) };
  for (const page of [left, right]) page.painter.close();
  if (!compare) return { ...report, pictures };
  const whole = openPage(view, null);
  whole.paint(scene);
  report.fallbacks.push(whole.painter.fallback());
  const near = difference(both, whole.canvas);
  whole.painter.close();
  return { ...report, near, pictures };
};
