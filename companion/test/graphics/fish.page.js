// The page of the fish's picture check (scripts/check-art.mjs): tanks of the Moonbell look on a real canvas. The one with the
// study's twelve fish is drawn once more by the art study's own code, with every fish at the same place and in the same
// moment of its beat. It runs in headless Electron with WebGL drawn by the processor. The app never loads it.
import { createPainter } from '../../src/renderer/look/painter.js';
import { openMoonbell } from '../../src/renderer/look/moonbell/index.js';
import { SPECIES, speciesOf } from '../../src/renderer/look/moonbell/species.js';
import { buildFish } from '../../src/renderer/look/moonbell/fish-mesh.js';
import { offsetsOf, placeOf } from '../../src/renderer/look/moonbell/fish-swim.js';
import { drawTank } from '../../src/renderer/draw.js';
import { fishColors } from '../../src/renderer/palette.js';
import { TANKS } from '../helpers/look-tanks.js';
import { studyPose } from '../helpers/study-pose.js';
import { difference, newCanvas, pixelsOf, studyReef } from './pictures.js';

const UNKNOWN = 999999; // an item no table has

// A painter with the look on a canvas of its own. paint(tank) draws until every fish is there.
function openTank(view) {
  const surfaces = [];
  const createCanvas = () => {
    surfaces.push(newCanvas(300, 150));
    return surfaces.at(-1);
  };
  let look;
  const painter = createPainter({ openLook: () => (look = openMoonbell({ allowSoftware: true, createCanvas })), drawFrame: drawTank });
  const canvas = newCanvas(view.width, view.height);
  const frame = (tank, time) => painter.paint(canvas.getContext('2d'), { ...view, ratio: 1, banner: null, waterOnly: false, ...tank, time });
  return {
    canvas,
    // The surface the fish are drawn on: the last that was made for WebGL.
    fish: () => surfaces.findLast((surface) => surface.getContext('2d') === null),
    paint(tank) {
      for (let frames = 0; frames < 200; frames++) if (frame(tank, view.time) && look.settled()) return;
      throw new Error(`the tank did not come: ${painter.fallback()}`);
    },
    frame,
    close: painter.close,
  };
}

const turned = ({ residents, positions }) => ({ residents: [...residents], positions: positions.map((v, i) => (i % 4 === 3 ? -v : v)) });
const copyOf = (canvas) => {
  const copy = newCanvas(canvas.width, canvas.height);
  copy.getContext('2d').drawImage(canvas, 0, 0);
  return copy;
};

function studyTank(view, { residents, positions }, sources) {
  const reef = studyReef(view, sources);
  const species = residents.map(({ item }) => speciesOf(item));
  const offsets = offsetsOf(species.map(({ item }) => item), residents.map(() => ''), positions); // one of each
  const fish = species.map(({ model }) => {
    const shape = buildFish(model);
    const vertices = Array.from(shape.reach, (_, i) => i);
    const poses = Array.from({ length: 8 }, (_, k) => Float32Array.from(vertices.flatMap(studyPose(model, shape, k * Math.PI / 4))));
    return { ...shape, poses };
  });
  const drawn = new Function('page', sources.fishSource)({ createCanvas: () => newCanvas(300, 150), scene: reef.scene, night: view.night,
    width: view.width, height: view.height, time: view.time, positions, fish, beats: species.map(({ speed }, i) => view.time * speed + offsets[i]) });
  reef.close();
  return drawn;
}

// The fish as the tank shows them: a copy of their own surface, clear wherever it is not solid or the tank has another colour.
function seenFish({ canvas, fish }) {
  const seen = copyOf(fish());
  const ctx = seen.getContext('2d');
  const picture = ctx.getImageData(0, 0, seen.width, seen.height);
  const { data } = picture;
  const tank = pixelsOf(canvas);
  for (let i = 0; i < data.length; i += 4) {
    if (data[i + 3] < 255 || [0, 1, 2].some((k) => Math.abs(data[i + k] - tank[i + k]) > 2)) data[i + 3] = 0;
  }
  ctx.putImageData(picture, 0, 0);
  return seen;
}

// How many pixels there are in a box around the resident i, and how many of them have this colour, but for a rounding.
function count(canvas, view, { positions }, i, hex) {
  const colour = [1, 3, 5].map((k) => parseInt(hex.slice(k, k + 2), 16));
  const { data } = copyOf(canvas).getContext('2d').getImageData(...boxOf(view, positions, i));
  let [solid, like] = [0, 0];
  for (let k = 0; k < data.length; k += 4) {
    if (data[k + 3] < 255) continue;
    solid += 1;
    if (colour.every((v, c) => Math.abs(data[k + c] - v) <= 2)) like += 1;
  }
  return { solid, like };
}
const REACH = 1.2; // of a fish's units: the longest, the whimsyfin, swings its tail 1.13 of them from its middle
function boxOf(view, positions, i) {
  const [x, y, z] = positions.subarray(4 * i);
  const place = placeOf({ x, y, z }, view);
  const half = REACH * place.size;
  return [place.x - half, place.y - half, 2 * half, 2 * half].map(Math.round);
}

// checkFish(view, sources) -> near: how far each of the twelve is from the study's, [item, mean, far], over all that either of
// the two draws of it; rim: how
// many pixels in the colour of its rim an Uncommon fish shows, how many it shows without that rim, and how many it has at all;
// and the pictures as data: URLs by name.
window.checkFish = (view, sources) => {
  const pictures = {};
  const keep = (name, canvas) => { pictures[name] = canvas.toDataURL('image/png'); };
  const tank = openTank(view);
  for (const [name, fish] of Object.entries(TANKS)) {
    tank.paint(turned(fish));
    keep(`${name}-turned`, tank.canvas);
    tank.paint(fish);
    keep(name, tank.canvas);
  }
  const uncommon = TANKS['twelve-fish'].residents.findIndex(({ q }) => q === 2);
  const countRim = () => count(seenFish(tank), view, TANKS['twelve-fish'], uncommon, fishColors(2, view.night).body);
  tank.paint(TANKS['twelve-fish']);
  const { like: shows } = countRim();
  // The study drew no rims.
  const twelve = { ...TANKS['twelve-fish'], residents: TANKS['twelve-fish'].residents.map((resident) => ({ ...resident, q: 1 })) };
  tank.paint(twelve);
  const { like: without, solid: fish } = countRim();
  const [ours, school] = [copyOf(tank.canvas), copyOf(tank.fish())];
  const { tank: study, school: studySchool } = studyTank(view, twelve, sources);
  keep('twelve-fish-study', study);
  const near = twelve.residents.map(({ item }, i) => {
    const { mean, far } = difference(ours, study, [school, studySchool], boxOf(view, twelve.positions, i));
    return [item, Number(mean.toFixed(2)), Number(far.toFixed(4))];
  });
  // The same list, so that they come round: half way after half a turn.
  const round = { ...twelve, positions: turned(twelve).positions };
  for (let i = 1; i <= 13; i++) tank.frame(round, view.time + i / 30);
  keep('twelve-fish-turning', tank.canvas);
  tank.close();
  return { ...view, near, rim: { shows, without, fish }, pictures };
};

// checkCatalogue() -> how many pixels of each fish of the catalogue, and of one nobody knows, show when it is alone in a tank.
window.checkCatalogue = () => {
  const tank = openTank({ width: 480, height: 300, night: false, time: 1 });
  const positions = Float64Array.of(0.5, 0.5, 0.5, 1);
  const seen = [...SPECIES.map(({ item }) => item), UNKNOWN].map((item) => {
    tank.paint({ residents: [{ item, q: 1 }], positions });
    const data = pixelsOf(seenFish(tank));
    let count = 0;
    for (let i = 3; i < data.length; i += 4) if (data[i] > 0) count += 1;
    return [item, count];
  });
  tank.close();
  return { seen };
};
