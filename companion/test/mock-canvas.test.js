'use strict';
// The recording canvas behind test/renderer/draw.test.js (helpers/mock-canvas.js): its ink boxes must hold all the ink
// a real canvas would put down, or the "inside its box" checks would pass sprites that spill out. Expected boxes are
// worked out by hand. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { createMockContext } = require('./helpers/mock-canvas.js');

const close = (actual, expected, what) => assert.ok(Math.abs(actual - expected) < 1e-9, `${what}: ${actual}, not ${expected}`);

test('a stroke grows by its half width along each canvas axis, after a non-uniform scale and a rotation', () => {
  // A width-1 round-capped dot is a disc of radius 0.5. scale(2, 1) after rotate(pi / 4) maps it to an ellipse reaching
  // 0.5 * hypot(2cos, 2sin) = 1 along x and 0.5 * hypot(sin, cos) = 0.5 along y (Codex review pass 1).
  const { ctx, record } = createMockContext();
  ctx.scale(2, 1);
  ctx.rotate(Math.PI / 4);
  ctx.lineWidth = 1;
  ctx.lineCap = 'round';
  ctx.lineJoin = 'round';
  ctx.beginPath();
  ctx.moveTo(0, 0);
  ctx.lineTo(0, 0);
  ctx.stroke();
  const [box] = record.inks.map((i) => i.box);
  close(box[0], -1, 'left');
  close(box[2], 1, 'right');
  close(box[1], -0.5, 'top');
  close(box[3], 0.5, 'bottom');
});

test('a uniform scale grows a stroke equally both ways, and a miter join or square cap reaches farther', () => {
  const stroke = (join, cap) => {
    const { ctx, record } = createMockContext();
    ctx.translate(10, 20);
    ctx.scale(-4, 4);
    Object.assign(ctx, { lineWidth: 0.5, lineJoin: join, lineCap: cap });
    ctx.beginPath();
    ctx.moveTo(0, 0);
    ctx.lineTo(1, 0);
    ctx.stroke();
    return record.inks[0].box;
  };
  const round = stroke('round', 'round');
  [[round[0], 10 - 4 - 1], [round[2], 10 + 1], [round[1], 20 - 1], [round[3], 20 + 1]].forEach(([a, e], i) => close(a, e, `round ${i}`));
  const square = stroke('round', 'square');
  close(square[2], 10 + Math.SQRT2, 'square cap');
  const miter = stroke('miter', 'butt');
  close(miter[2], 10 + 10, 'miter join at the default limit 10');
});
