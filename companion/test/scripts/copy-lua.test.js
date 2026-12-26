'use strict';
// The build copy of the addon's pure Lua (scripts/copy-lua.mjs; asap-plan.md section 3.4): six files copied unchanged,
// in the order the addon's TOC loads them, so the page runs exactly the code the client runs. Evidence: WSL-verified
// (byte comparison of the script's real output with the addon's files on this box).
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const COMPANION = path.resolve(__dirname, '..', '..');
const ADDON = path.resolve(COMPANION, '..', 'AzerothAquarium');
const SCRIPT = path.join(COMPANION, 'scripts', 'copy-lua.mjs');
const LUA_FILES_MODULE = path.join(COMPANION, 'src', 'renderer', 'lua-files.js');

// The brief's six files, written out here rather than read from the code under test.
const SIX = ['Core/Init.lua', 'Core/Util.lua', 'Sim/Motion.lua', 'Data/ModelCandidates.lua', 'Data/Catalog.lua',
  'Data/Visuals.lua'];

// The TOC's load order: every line naming a .lua file, with the client's backslashes turned into slashes.
function tocOrder(addonDir) {
  return fs.readFileSync(path.join(addonDir, 'AzerothAquarium.toc'), 'utf8').split(/\r?\n/)
    .map((line) => line.trim()).filter((line) => /^[^#].*\.lua$/.test(line)).map((line) => line.replace(/\\/g, '/'));
}

function tempDir(t, label) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), `aaq-${label}-`));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  return dir;
}

function runCopy(args) {
  return spawnSync(process.execPath, [SCRIPT, ...args], { encoding: 'utf8' });
}

function listFiles(dir, prefix = '') {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => (e.isDirectory()
    ? listFiles(path.join(dir, e.name), `${prefix}${e.name}/`) : [`${prefix}${e.name}`]));
}

test('the page loads the brief\'s six files, in the order the addon\'s TOC lists them', async () => {
  const { LUA_FILES } = await import(LUA_FILES_MODULE);
  assert.deepEqual(LUA_FILES, SIX);
  assert.deepEqual(tocOrder(ADDON).filter((f) => SIX.includes(f)), SIX);
});

test('copy-lua copies each of the six files byte for byte, and nothing else', (t) => {
  const out = tempDir(t, 'copy-lua');
  const r = runCopy(['--out', out]);
  assert.equal(r.status, 0, r.stderr);
  assert.deepEqual(listFiles(out).sort(), [...SIX].sort());
  for (const f of SIX) {
    const copy = fs.readFileSync(path.join(out, f));
    const original = fs.readFileSync(path.join(ADDON, f));
    assert.equal(Buffer.compare(copy, original), 0, `${f} differs from the addon's file`);
  }
});

// A fake addon folder: the six files, and a TOC listing `order`.
function fakeAddon(t, order) {
  const dir = tempDir(t, 'fake-addon');
  for (const f of SIX) {
    fs.mkdirSync(path.dirname(path.join(dir, f)), { recursive: true });
    fs.writeFileSync(path.join(dir, f), `-- ${f}\n`);
  }
  fs.writeFileSync(path.join(dir, 'AzerothAquarium.toc'), `## Interface: 16001\n${order.map((f) => f.replace(/\//g, '\\')).join('\n')}\n`);
  return dir;
}

test('copy-lua refuses an addon whose TOC no longer lists one of the six', (t) => {
  const addon = fakeAddon(t, SIX.filter((f) => f !== 'Data/Catalog.lua'));
  const r = runCopy(['--addon', addon, '--out', tempDir(t, 'copy-out')]);
  assert.notEqual(r.status, 0);
  assert.match(r.stderr, /Data\/Catalog\.lua/);
});

test('copy-lua refuses an addon whose TOC loads the six in another order', (t) => {
  const swapped = [...SIX];
  [swapped[4], swapped[5]] = [swapped[5], swapped[4]];
  const r = runCopy(['--addon', fakeAddon(t, swapped), '--out', tempDir(t, 'copy-out')]);
  assert.notEqual(r.status, 0);
  assert.match(r.stderr, /order/);
});

test('a copy takes the old one\'s place whole, so a build reading it at that moment never sees half a file', async (t) => {
  const out = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-lua-'));
  t.after(() => fs.rmSync(out, { recursive: true, force: true }));
  const { copyLua } = await import(path.join(COMPANION, 'scripts', 'copy-lua.mjs'));
  const [first] = copyLua({ outDir: out });
  fs.writeFileSync(first, 'the copy another build is reading');
  const reading = fs.openSync(first, 'r');
  t.after(() => fs.closeSync(reading));
  const written = copyLua({ outDir: out });
  assert.equal(fs.readFileSync(reading, 'utf8'), 'the copy another build is reading');
  assert.notEqual(fs.readFileSync(first, 'utf8'), 'the copy another build is reading');
  assert.deepEqual(fs.readdirSync(out, { recursive: true, withFileTypes: true }).filter((e) => e.isFile()).length, written.length, 'nothing else is left behind');
});
