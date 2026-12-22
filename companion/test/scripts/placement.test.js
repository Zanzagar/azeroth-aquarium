'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

function runBinding(t, scenario) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'placement-binding-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  const target = path.join(dir, 'placement.node');
  const headers = path.resolve(path.dirname(process.execPath), '../include/node');
  const native = path.resolve(__dirname, '../native');
  const source = path.resolve(__dirname, '../../native/placement.c');
  const build = spawnSync('gcc', ['-std=gnu11', '-Wall', '-Wextra', '-Werror', '-shared', '-fPIC',
    '-fshort-wchar', '-I', native, '-I', headers, source, '-o', target, '-ldl'], { encoding: 'utf8' });
  assert.equal(build.status, 0, build.error?.message ?? build.stderr);
  const run = spawnSync(process.execPath, [path.join(native, 'place.js'), target, scenario], { cwd: dir, encoding: 'utf8' });
  assert.equal(run.status, 0, run.error?.message ?? run.stderr);
  return run;
}

test('a stage moved to another app folder cannot publish or remove any entry', t => {
  const run = runBinding(t, 'moved-stage');
  assert.equal(run.stderr, '');
});

test('reserve and publish stay in the held directories when an ancestor junction changes', t => {
  const run = runBinding(t, 'retarget');
  assert.deepEqual(run.stderr.trim().split('\n'), ['move 2 3', 'move 4 2']);
});

test('clean and retire can release staged links to the mapped executable', t => {
  const run = runBinding(t, 'mapped');
  assert.equal(run.stdout.trim(), 'true true');
  assert.deepEqual(run.stderr.trim().split('\n'), ['dispose 4', 'dispose 5']);
});

test('compiled placement binding checks each receipt and acts only on verified handles', t => {
  const run = runBinding(t, 'receipts');
  assert.equal(run.stdout.trim(), '84');
  assert.deepEqual(run.stderr.trim().split('\n'), [
    'move 2 3', 'move 4 2', 'move 2 5', 'move 3 2',
    'dispose 3', 'dispose 5', 'dispose 4', 'dispose 1',
    'move 4 2', 'move 4 2', 'move 4 2', 'move 4 2', 'dispose 4',
  ]);
});
