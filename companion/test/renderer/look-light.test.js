'use strict';
// The Moonbell reef's painted light (src/renderer/look/moonbell/light.js): the water and rock behind the pieces, and the
// moving shafts, specks and glows in front of them, against the art study (art/moonbell-hd/: lagoon.js and cove.js).
// Evidence: WSL-verified drawing commands. How they look is judged from pictures.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { near } = require('../helpers/look-near.js');
const { studyFrame } = require('../helpers/look-study.js');

const MOONBELL = path.resolve(__dirname, '../../src/renderer/look/moonbell');
const load = async () => ({ ...await import(path.join(MOONBELL, 'light.js')), ...await import(path.join(MOONBELL, 'layout.js')) });

const SIZES = [[960, 600], [2560, 1440], [3840, 2160], [500, 900]];
const SPECK = { build: () => ({ a: new Float32Array(30), b: new Uint32Array(3) }) };

// One frame as the study draws it: the marks on its cached backdrop, and those on the tank itself.
function studyMarks({ width, height, time, night }) {
  const { create } = createCanvases();
  const canvas = create(width, height);
  studyFrame({ createCanvas: create, shapes: SPECK, night }).water(canvas.getContext('2d'), width, height, time, 1, night);
  return { backdrop: canvas.marks[0].image.marks, tank: canvas.marks };
}

test('the backdrop\'s water, overhangs, haze and lanterns are painted as in the study, by day and by night', async () => {
  const { backdropPlan, paintStep } = await load();
  for (const [width, height] of SIZES) {
    for (const night of [false, true]) {
      const canvas = createCanvases().create(width, height);
      const ctx = canvas.getContext('2d');
      for (const step of backdropPlan(width, height)) if (step.paint) paintStep(ctx, step, { width, height, night });
      const study = studyMarks({ width, height, time: 0, night }).backdrop.filter((m) => m.op !== 'image');
      assert.ok(study.length > 320);
      near(canvas.marks, study, 1e-6, `${width}x${height}, night ${night}`);
      assert.equal(ctx.depth, 0);
    }
  }
});

test('the moving light is the study\'s, at every size and time, by day and by night', async () => {
  const { drawLight, drawOrnamentLight } = await load();
  for (const [width, height] of SIZES) {
    for (const night of [false, true]) {
      for (const time of [0, 7.3, 4000]) {
        const canvas = createCanvases().create(width, height);
        const ctx = canvas.getContext('2d');
        drawLight(ctx, { width, height, time, night });
        drawOrnamentLight(ctx, { width, height, time, night });
        const study = studyMarks({ width, height, time, night }).tank.filter((m) => m.op !== 'image');
        assert.ok(study.length > 300);
        near(canvas.marks, study, 1e-6, `${width}x${height}, night ${night}, time ${time}`);
        assert.deepEqual([ctx.depth, ctx.globalAlpha], [0, 1]);
      }
    }
  }
});
