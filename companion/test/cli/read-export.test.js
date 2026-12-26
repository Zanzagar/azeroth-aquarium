'use strict';
// The read-export tool (src/cli/read-export.js): what the main session runs on a pulled capture for P36. Evidence:
// WSL-verified. The fixture test/fixtures/sv-g2.lua is a client-shaped file (LF line ends) holding G2's golden line.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { main } = require('../../src/cli/read-export.js');
const { G2 } = require('../helpers/golden.js');
const { clientFile } = require('../helpers/frame.js');

const CLI = path.join(__dirname, '..', '..', 'src', 'cli', 'read-export.js');
const FIXTURE = path.join(__dirname, '..', 'fixtures', 'sv-g2.lua');
// The payload as the wire carries it: the golden JSON text's own key order (byte-sorted), pretty-printed.
const PRINTED_G2 = JSON.stringify(JSON.parse(G2.json), null, 2);

function run(argv, files) {
  let out = '';
  let err = '';
  const readFile = (p) => {
    if (!(p in files)) throw Object.assign(new Error(`ENOENT: no such file, open '${p}'`), { code: 'ENOENT' });
    return Buffer.from(files[p], 'latin1');
  };
  const code = main(argv, { readFile, out: { write: (s) => { out += s; } }, err: { write: (s) => { err += s; } } });
  return { code, out, err };
}

test('an ok export prints its status, version and payload, and exits 0', () => {
  const r = run(['AzerothAquarium.lua'], { 'AzerothAquarium.lua': clientFile(G2.line) });
  assert.equal(r.code, 0);
  assert.equal(r.err, '');
  assert.equal(r.out, `status: ok\nversion: 1\npayload:\n${PRINTED_G2}\n`);
});

test('a damaged export prints its status, version and reason, and exits 1', () => {
  const r = run(['AzerothAquarium.lua'], { 'AzerothAquarium.lua': clientFile(G2.line.slice(0, 30)) });
  assert.equal(r.code, 1);
  assert.match(r.out, /^status: torn\nversion: 1\nreason: .+\n$/);
});

test('a file with no export prints missing with no version, and exits 1', () => {
  const r = run(['AzerothAquarium.lua'], { 'AzerothAquarium.lua': '\r\nAzerothAquariumDB = {\r\n}\r\n' });
  assert.equal(r.code, 1);
  assert.match(r.out, /^status: missing\nversion: none\nreason: .+\n$/);
});

test('no file, or more than one, prints the usage and exits 2', () => {
  for (const argv of [[], ['a.lua', 'b.lua']]) {
    const r = run(argv, {});
    assert.equal(r.code, 2);
    assert.equal(r.out, '');
    assert.match(r.err, /^usage: node companion\/src\/cli\/read-export\.js <SavedVariables file>\n$/);
  }
});

test('a file that cannot be read says so and exits 2', () => {
  const r = run(['nowhere.lua'], {});
  assert.equal(r.code, 2);
  assert.equal(r.out, '');
  assert.match(r.err, /^cannot read nowhere\.lua: ENOENT/);
});

test('run as a program on a real file, it reads the fixture and exits 0', () => {
  const r = spawnSync(process.execPath, [CLI, FIXTURE], { encoding: 'utf8' });
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stdout, `status: ok\nversion: 1\npayload:\n${PRINTED_G2}\n`);
});

test('run as a program on a missing file, it exits 2', () => {
  const r = spawnSync(process.execPath, [CLI, path.join(__dirname, 'no-such-file.lua')], { encoding: 'utf8' });
  assert.equal(r.status, 2);
  assert.match(r.stderr, /^cannot read /);
});
