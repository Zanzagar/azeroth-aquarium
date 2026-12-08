'use strict';
// Anchors the test-side framer (helpers/frame.js) to Appendix B, so the inputs other tests build with it are real AAQ 1
// frames. Expected values are the golden lines themselves.
const test = require('node:test');
const assert = require('node:assert/strict');
const zlib = require('node:zlib');
const { frame, adler32hex } = require('./helpers/frame.js');
const { VECTORS } = require('./helpers/golden.js');

for (const g of VECTORS) {
  test(`the test framer reproduces ${g.name} byte for byte`, () => {
    assert.equal(frame(g.json), g.line);
  });
}

test('the test framer\'s Adler-32 matches the published check value for "Wikipedia"', () => {
  // Adler-32("Wikipedia") = 0x11E60398 (the worked example on Wikipedia's Adler-32 page).
  assert.equal(adler32hex(Buffer.from('Wikipedia', 'ascii')), '11e60398');
});

test('the test framer\'s Adler-32 matches zlib\'s on a long input, where both sums wrap', () => {
  // A zlib stream (RFC 1950) ends with the Adler-32 of its uncompressed bytes, big-endian: b then a, as AAQ 1 writes it.
  // 20,000 bytes of 0x80-0xFF push a past 65521 many times over, so a wrong modulus would show here.
  const bytes = Buffer.alloc(20000, 0).map((_, i) => 0x80 + (i % 128));
  assert.equal(adler32hex(bytes), zlib.deflateSync(bytes).subarray(-4).toString('hex'));
});
