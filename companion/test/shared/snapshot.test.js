'use strict';
// The snapshot rules (src/shared/snapshot.js) against companion-data-channel.md section 7, step 4, and asap-plan.md
// section 3.2. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { judge, accepts } = require('../../src/shared/snapshot.js');

const snap = (seq, savedAt) => ({ v: 1, seq, savedAt, clockOffset: 0, tank: { capacity: 12 }, residents: [] });
const LAST = snap(7, 1795000123);

test('with no last good snapshot, the first good one is new and kept', () => {
  assert.equal(judge(null, LAST), 'new');
  assert.equal(judge(undefined, LAST), 'new');
  assert.equal(accepts(judge(null, LAST)), true);
});

test('a higher seq is new and kept', () => {
  assert.equal(judge(LAST, snap(8, 1795000999)), 'new');
  assert.equal(accepts('new'), true);
});

test('a higher seq is new even when its savedAt is older: seq decides first', () => {
  assert.equal(judge(LAST, snap(8, 1795000000)), 'new');
});

test('an equal seq is unchanged and ignored, even with another savedAt', () => {
  assert.equal(judge(LAST, snap(7, 1795000123)), 'unchanged');
  assert.equal(judge(LAST, snap(7, 1795009999)), 'unchanged');
  assert.equal(accepts('unchanged'), false);
});

test('a lower seq with a newer savedAt is a reset (a wiped WTF folder), and kept', () => {
  assert.equal(judge(LAST, snap(1, 1795000124)), 'reset');
  assert.equal(accepts('reset'), true);
});

test('a lower seq with an older savedAt is stale and ignored', () => {
  assert.equal(judge(LAST, snap(6, 1795000000)), 'stale');
  assert.equal(accepts('stale'), false);
});

test('a lower seq saved in the same second is not newer: stale', () => {
  assert.equal(judge(LAST, snap(6, 1795000123)), 'stale');
});
