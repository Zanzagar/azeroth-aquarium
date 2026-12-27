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

test('in a tank across several displays the loose plants lie in its two front corners, and nowhere else', async () => {
  const { backdropPlan, PIECE } = await load();
  const { partFrom, spanOf } = await import(path.resolve(__dirname, '../../src/renderer/look/panes.js'));
  const corners = { left: 0, right: 0 };
  for (const panes of ['1920x1080,1920x1080', '1920x1080,1080x1920', '1920x1080,1920x1080,1920x1080', '1920x1080,1920x1080,1920x1080,1920x1080']) {
    const span = spanOf(partFrom(new URLSearchParams({ panes, pane: '0' })), { width: 1920, height: 1080 });
    const display = span.width / span.spread;
    // The row at the foot of the rocks stands higher.
    for (const { x } of backdropPlan(span.width, 1080, span).filter(({ piece, y }) => piece === PIECE.FEATHERS && y > 0.88 * 1080)) {
      const [left, right] = [x <= 0.17 * display, x >= span.width - 0.12 * display];
      assert.ok(left || right, `${panes}: ${x / display} displays from the left end of ${span.spread}`);
      corners.left += Number(left);
      corners.right += Number(right);
    }
  }
  assert.ok(corners.left > 5 && corners.right > 3, JSON.stringify(corners));
});
