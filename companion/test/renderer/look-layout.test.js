'use strict';
// Where everything in the Moonbell reef stands (src/renderer/look/moonbell/layout.js), against the art study it was ported
// from (art/moonbell-hd/: layout.js for the ornaments, lagoon.js for the backdrop). Evidence: WSL-verified numbers.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { near } = require('../helpers/look-near.js');
const { studyFrame, placementOf } = require('../helpers/look-study.js');

const load = () => import(path.resolve(__dirname, '../../src/renderer/look/moonbell/layout.js'));

const SIZES = [[960, 600], [1340, 650], [2560, 1440], [3840, 2160], [500, 900]];
// The study's shapes do not matter here, only where it puts them.
const SPECK = { build: () => ({ a: new Float32Array(30), b: new Uint32Array(3) }) };

function studyOf({ width, height, night = false }) {
  const { create } = createCanvases();
  const study = studyFrame({ createCanvas: create, shapes: SPECK, night });
  const canvas = create(width, height);
  study.water(canvas.getContext('2d'), width, height, 0, 1, night);
  return { study, backdrop: canvas.marks[0].image };
}

test('the six ornaments stand where the study\'s default layout puts them', async () => {
  const { ORNAMENTS } = await load();
  const { study } = studyOf({ width: 960, height: 600 });
  assert.deepEqual(ORNAMENTS.map(({ piece, across, depth, size, turn }) => [piece, across, depth, size, turn]),
    study.places.map(({ across, depth, objectSize, angle }, i) => [i, across, depth, objectSize, angle]));
});

test('the backdrop places the study\'s pieces, in its order, at every size of the glass', async () => {
  const { backdropPlan } = await load();
  for (const [width, height] of SIZES) {
    const plan = backdropPlan(width, height).filter((step) => step.piece !== undefined);
    const marks = studyOf({ width, height }).backdrop.marks.filter((m) => m.op === 'image');
    assert.equal(plan.length, marks.length);
    for (const [i, mark] of marks.entries()) {
      const { piece, yaw, tilt, alpha, foot, across, up } = placementOf(mark);
      const { piece: ours, x, y, scaleX, scaleY, ...pose } = plan[i];
      near({ piece: ours, yaw: pose.yaw, tilt: pose.tilt, alpha: pose.alpha, foot: [x, y], across: [scaleX, 0], up: [0, -scaleY] },
        { piece, yaw, tilt, alpha, foot, across, up }, 1e-6, `${width}x${height}, piece ${i}`);
    }
  }
});
