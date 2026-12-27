'use strict';
// The AAQ 1 reader (src/shared/aaq1.js) against asap-plan.md Appendix B and section 3.2. Evidence: WSL-verified
// (node --test on this box), against the spec's golden vectors; the client's own bytes are proved only by a capture (P36).
const test = require('node:test');
const assert = require('node:assert/strict');
const { decode } = require('../../src/shared/aaq1.js');
const { G1, G2, G3, VECTORS } = require('../helpers/golden.js');
const { clientFile, frame } = require('../helpers/frame.js');

function ok(payload) {
  return { status: 'ok', version: 1, payload, reason: null };
}

// A failed read carries no payload and says why in words; tests pin the status and version, never the wording.
function assertFails(result, status, version) {
  assert.equal(result.status, status);
  assert.equal(result.version, version);
  assert.equal(result.payload, null);
  assert.equal(typeof result.reason, 'string');
  assert.ok(result.reason.length > 0, 'a failed read says why');
}

const DB_ONLY = '\r\nAzerothAquariumDB = {\r\n["schema"] = 4,\r\n}\r\n';

test('G1, alone on a line, decodes to its exact payload', () => {
  assert.deepEqual(decode(`AzerothAquariumExport = "${G1.line}"`), ok(G1.payload));
});

test('G2, alone on a line, decodes to its exact payload', () => {
  assert.deepEqual(decode(`AzerothAquariumExport = "${G2.line}"`), ok(G2.payload));
});

test('G3 decodes to its exact payload: escapes, raw UTF-8, numbers past 2^31 and its extra tank keys', () => {
  assert.deepEqual(decode(`AzerothAquariumExport = "${G3.line}"`), ok(G3.payload));
});

for (const g of VECTORS) {
  test(`${g.name} decodes from a client-shaped file (CRLF, leading blank line, DB first, export last)`, () => {
    assert.deepEqual(decode(clientFile(g.line)), ok(g.payload));
  });
}

test('the export line decodes with LF line ends and with no newline after the last line', () => {
  assert.deepEqual(decode(clientFile(G2.line, { eol: '\n' })), ok(G2.payload));
  assert.deepEqual(decode(clientFile(G2.line, { trailingNewline: false })), ok(G2.payload));
});

test('a file with no export line reads missing', () => {
  assertFails(decode(DB_ONLY), 'missing', null);
});

test('an empty file reads missing', () => {
  assertFails(decode(''), 'missing', null);
});

test('an export that does not start its line reads missing (it is not on its own line)', () => {
  assertFails(decode(`${DB_ONLY}AzerothAquariumDB2 = {} AzerothAquariumExport = "${G1.line}"\r\n`), 'missing', null);
});

test('a longer variable name that starts with ours is not the export line', () => {
  assertFails(decode(`${DB_ONLY}AzerothAquariumExportOld = "${G1.line}"\r\n`), 'missing', null);
});

// Steps 2 and 3 of Appendix B's reading order: the version first, then (for AAQ 1 only) the whole frame.
const exportOf = (rest) => `${DB_ONLY}AzerothAquariumExport = ${rest}\r\n`;

test('a line torn inside the Base64 reads torn, after its version was read', () => {
  assertFails(decode(`${DB_ONLY}AzerothAquariumExport = "${G2.line.slice(0, 40)}`), 'torn', 1);
});

test('a line torn before its version is complete reads torn, with no version', () => {
  assertFails(decode(`${DB_ONLY}AzerothAquariumExport = "!AAQ:`), 'torn', null);
});

test('an export with text after its closing quote reads torn (it is not on its own line)', () => {
  assertFails(decode(exportOf(`"${G1.line}" AzerothAquariumDB2 = {}`)), 'torn', 1);
});

test('an export the client wrote as nil reads torn under Appendix B\'s reading order', () => {
  assertFails(decode(exportOf('nil')), 'torn', null);
});

test('an AAQ 1 checksum in upper case is not the v1 frame: torn', () => {
  const [head, sum] = [G1.line.slice(0, -8), G1.line.slice(-8)];
  assertFails(decode(exportOf(`"${head}${sum.toUpperCase()}"`)), 'torn', 1);
});

test('version 0 names no frame: torn', () => {
  assertFails(decode(exportOf(`"${G1.line.replace('!AAQ:1!', '!AAQ:0!')}"`)), 'torn', 0);
});

test('two export lines are not a file the client writes: torn', () => {
  assertFails(decode(`${exportOf(`"${G1.line}"`)}AzerothAquariumExport = "${G2.line}"\r\n`), 'torn', null);
});

test('an AAQ 2 line in the v1 frame reads newer, never damaged', () => {
  assertFails(decode(exportOf(`"${G1.line.replace('!AAQ:1!', '!AAQ:2!')}"`)), 'newer', 2);
});

test('an AAQ 2 line in a different frame (a 16-hex checksum) reads newer, never torn', () => {
  const body = G1.line.slice('!AAQ:1!'.length, -9);
  assertFails(decode(exportOf(`"!AAQ:2!${body}!0123456789abcdef"`)), 'newer', 2);
});

test('a newer version reads newer whatever follows it, even a torn line', () => {
  assertFails(decode(`${DB_ONLY}AzerothAquariumExport = "!AAQ:2!not|a*v1~frame`), 'newer', 2);
  assertFails(decode(exportOf('"!AAQ:10!x"')), 'newer', 10);
});

// After the frame: Base64, then the Adler-32 of the decoded bytes, then UTF-8 and JSON. Each damaged input below would
// pass a lenient decoder (Node's Buffer.from(s, 'base64') or toString('utf8')) with its checksum intact, so only a
// strict reader says corrupt.
const bodyOf = (line) => line.slice('!AAQ:1!'.length, -9);
const sumOf = (line) => line.slice(-8);
const withBody = (body, sum) => exportOf(`"!AAQ:1!${body}!${sum}"`);

test('Base64 with text after its padding reads corrupt', () => {
  assertFails(decode(withBody(`${bodyOf(G1.line)}A`, sumOf(G1.line))), 'corrupt', 1);
});

test('Base64 whose padding was dropped reads corrupt', () => {
  assertFails(decode(withBody(bodyOf(G1.line).slice(0, -1), sumOf(G1.line))), 'corrupt', 1);
});

test('Base64 with its unused tail bits set reads corrupt, though it decodes to the same bytes', () => {
  const body = bodyOf(G1.line);
  assert.equal(body.slice(-4), 'MX0=');
  assertFails(decode(withBody(`${body.slice(0, -4)}MX1=`, sumOf(G1.line))), 'corrupt', 1);
});

test('Base64 with padding inside it reads corrupt', () => {
  const body = bodyOf(G1.line);
  assertFails(decode(withBody(`${body.slice(0, 8)}=${body.slice(8)}`, sumOf(G1.line))), 'corrupt', 1);
});

test('a flipped Base64 byte in mid-line reads checksum', () => {
  const body = bodyOf(G2.line);
  const i = 30;
  const flipped = body.slice(0, i) + (body[i] === 'A' ? 'B' : 'A') + body.slice(i + 1);
  assertFails(decode(withBody(flipped, sumOf(G2.line))), 'checksum', 1);
});

test('a wrong checksum reads checksum', () => {
  assertFails(decode(withBody(bodyOf(G1.line), '00000000')), 'checksum', 1);
});

const V1_WITH_ADDON = (addonBytes) => Buffer.concat([
  Buffer.from('{"addon":"'), Buffer.from(addonBytes),
  Buffer.from('","clockOffset":0,"residents":[],"savedAt":1795000000,"seq":1,"tank":{"capacity":12},"v":1}'),
]);

test('the frame test inputs are well-formed apart from the one flaw each test plants', () => {
  assert.deepEqual(decode(exportOf(`"${frame(V1_WITH_ADDON(Buffer.from('dev')))}"`)), ok(G1.payload));
});

test('a payload that is not UTF-8 reads corrupt, though its checksum is right', () => {
  assertFails(decode(exportOf(`"${frame(V1_WITH_ADDON([0xff]))}"`)), 'corrupt', 1);
});

test('an overlong UTF-8 sequence reads corrupt', () => {
  assertFails(decode(exportOf(`"${frame(V1_WITH_ADDON([0xc0, 0xaf]))}"`)), 'corrupt', 1);
});

test('a byte-order mark before the JSON reads corrupt', () => {
  const bytes = Buffer.concat([Buffer.from([0xef, 0xbb, 0xbf]), Buffer.from(G1.json)]);
  assertFails(decode(exportOf(`"${frame(bytes)}"`)), 'corrupt', 1);
});

test('a payload that is not JSON reads corrupt, though its checksum is right', () => {
  assertFails(decode(exportOf(`"${frame('{"v":1,')}"`)), 'corrupt', 1);
});

test('an empty payload with its right checksum reads corrupt', () => {
  assert.equal(frame(''), '!AAQ:1!!00000001');
  assertFails(decode(exportOf('"!AAQ:1!!00000001"')), 'corrupt', 1);
});

test('a full 123-resident tank with later rungs\' extra fields decodes whole (a line of about 12 KB)', () => {
  const styles = ['midwater', 'darter', 'bottom', 'surface'];
  const residents = Array.from({ length: 123 }, (_, i) => ({
    item: 6000 + i, q: i % 6, style: styles[i % 4], grade: 'B', weight: 1234 + i, name: `Fish ${i} éè`,
  }));
  const payload = { v: 1, seq: 41, savedAt: 1795000999, clockOffset: 2, addon: 'v1.0.0', tank: { capacity: 123 }, residents };
  const line = frame(JSON.stringify(payload));
  assert.ok(line.length > 12000, `the line is ${line.length} bytes`);
  assert.deepEqual(decode(clientFile(line)), ok(payload));
});

// The v1 shape (Appendix B; the brief's list): v = 1; seq a whole number >= 1; savedAt and clockOffset whole numbers;
// addon a string (W1's writer always writes the addon version); tank.capacity a whole number; residents an array of
// { item: whole, q: 0-5, style: string }; extra fields allowed. "Whole" means a safe integer (|n| < 2^53), the range the
// reference encoder accepts. Each case plants one flaw in G2's payload behind a correct checksum.
function framedPayload(change) {
  const p = structuredClone(G2.payload);
  change(p);
  return exportOf(`"${frame(JSON.stringify(p))}"`);
}

const SHAPE_FLAWS = [
  ['v is 2', (p) => { p.v = 2; }],
  ['v is the string "1"', (p) => { p.v = '1'; }],
  ['v is missing', (p) => { delete p.v; }],
  ['seq is 0', (p) => { p.seq = 0; }],
  ['seq is 1.5', (p) => { p.seq = 1.5; }],
  ['seq is the string "7"', (p) => { p.seq = '7'; }],
  ['seq is 2^53, past the safe integers', (p) => { p.seq = 2 ** 53; }],
  ['seq is missing', (p) => { delete p.seq; }],
  ['savedAt is 1.5', (p) => { p.savedAt = 1.5; }],
  ['savedAt is missing', (p) => { delete p.savedAt; }],
  ['clockOffset is -0.5', (p) => { p.clockOffset = -0.5; }],
  ['clockOffset is null', (p) => { p.clockOffset = null; }],
  ['addon is missing', (p) => { delete p.addon; }],
  ['addon is 7', (p) => { p.addon = 7; }],
  ['addon is an object', (p) => { p.addon = {}; }],
  ['addon is null', (p) => { p.addon = null; }],
  ['addon is true', (p) => { p.addon = true; }],
  ['addon is an array', (p) => { p.addon = []; }],
  ['addon is 1.5', (p) => { p.addon = 1.5; }],
  ['tank is missing', (p) => { delete p.tank; }],
  ['tank is an array', (p) => { p.tank = [12]; }],
  ['tank.capacity is 12.5', (p) => { p.tank.capacity = 12.5; }],
  ['tank.capacity is missing', (p) => { delete p.tank.capacity; }],
  ['residents is missing', (p) => { delete p.residents; }],
  ['residents is an object', (p) => { p.residents = { 1: p.residents[0] }; }],
  ['a resident is a number', (p) => { p.residents[1] = 6358; }],
  ['a resident is an array', (p) => { p.residents[1] = [6358, 2, 'darter']; }],
  ['a resident is null', (p) => { p.residents[1] = null; }],
  ['an item is 1.5', (p) => { p.residents[1].item = 1.5; }],
  ['an item is the string "6358"', (p) => { p.residents[1].item = '6358'; }],
  ['an item is missing', (p) => { delete p.residents[1].item; }],
  ['a q is 6', (p) => { p.residents[1].q = 6; }],
  ['a q is -1', (p) => { p.residents[1].q = -1; }],
  ['a q is 1.5', (p) => { p.residents[1].q = 1.5; }],
  ['a q is the string "<secret>"', (p) => { p.residents[1].q = '<secret>'; }],
  ['a style is 5', (p) => { p.residents[1].style = 5; }],
  ['a style is missing', (p) => { delete p.residents[1].style; }],
];

for (const [flaw, change] of SHAPE_FLAWS) {
  test(`a payload whose ${flaw} reads corrupt`, () => {
    assertFails(decode(framedPayload(change)), 'corrupt', 1);
  });
}

test('payloads that are not JSON objects read corrupt', () => {
  for (const json of ['[]', '[1]', '"tank"', 'null', '7', 'true']) {
    assertFails(decode(exportOf(`"${frame(json)}"`)), 'corrupt', 1);
  }
});

test('q 0 and q 5 are in range', () => {
  const text = framedPayload((p) => { p.residents[0].q = 0; p.residents[1].q = 5; });
  assert.deepEqual(decode(text).payload.residents.map((r) => r.q), [0, 5]);
});

test('extra fields, top-level and per resident, are allowed and returned as written', () => {
  const text = framedPayload((p) => { p.night = { preset: 'moon' }; p.residents[0].grade = 'A'; });
  const expected = structuredClone(G2.payload);
  expected.night = { preset: 'moon' };
  expected.residents[0].grade = 'A';
  assert.deepEqual(decode(text), ok(expected));
});

test('the shape check asks only what Appendix B lists: an empty addon, item 0 and capacity 0 still read ok', () => {
  const text = framedPayload((p) => { p.addon = ''; p.residents[0].item = 0; p.tank.capacity = 0; });
  assert.equal(decode(text).status, 'ok');
});

test('the file\'s raw bytes decode as its text does, whatever bytes other lines hold', () => {
  const text = clientFile(G2.line).replace('a \\"quoted\\" string', 'café ÿ');
  assert.deepEqual(decode(Buffer.from(text, 'latin1')), ok(G2.payload));
  assert.deepEqual(decode(new Uint8Array(Buffer.from(text, 'utf8'))), ok(G2.payload));
});

test('anything but text or bytes is a caller\'s mistake: a TypeError', () => {
  assert.throws(() => decode(undefined), TypeError);
  assert.throws(() => decode({ text: 'AzerothAquariumExport' }), TypeError);
});
