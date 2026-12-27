'use strict';
// last-good.json's text (src/main/last-good.js): the last good snapshot with the account it came from, checked again
// when it is read, so a damaged copy is no copy (asap-plan.md section 3.2). Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { parseCopy, formatCopy } = require('../../src/main/last-good.js');
const { VECTORS, G2 } = require('../helpers/golden.js');

test('a copy reads back as it was kept, every golden payload whole', () => {
  for (const { name, payload } of VECTORS) {
    const copy = { account: '123456789#1', payload };
    assert.deepEqual(parseCopy(formatCopy(copy)), copy, name);
  }
  assert.deepEqual(JSON.parse(formatCopy({ account: 'KEEPER', payload: G2.payload })), { v: 1, account: 'KEEPER', payload: G2.payload });
});

test('no file, a damaged one, or one that does not hold a tank is no copy', () => {
  const good = { v: 1, account: 'KEEPER', payload: G2.payload };
  assert.deepEqual(parseCopy(JSON.stringify(good)), { account: 'KEEPER', payload: G2.payload });
  const bad = [null, '', '{', 'null', '[]', '7', { ...good, v: 2 }, { ...good, v: undefined }, { ...good, account: undefined }, { ...good, account: 7 },
    { ...good, payload: undefined }, { ...good, payload: null }, { ...good, payload: { ...G2.payload, residents: {} } },
    { ...good, payload: { ...G2.payload, seq: 0 } }, { ...good, payload: { ...G2.payload, savedAt: '1795000123' } }];
  for (const text of bad) {
    assert.equal(parseCopy(text === null || typeof text === 'string' ? text : JSON.stringify(text)), null, JSON.stringify(text));
  }
});
