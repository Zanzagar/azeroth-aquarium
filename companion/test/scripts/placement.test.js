'use strict';
// The Windows helper (native/placement.h), compiled for this system against a simulated NTFS (test/native/windows.h) and run
// under real Node-API. Evidence: WSL-verified logic. Only a Windows run can show what NTFS does.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');

const native = path.resolve(__dirname, '../native');
let helper;
test.before(() => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'placement-'));
  helper = path.join(dir, 'placement.node');
  const headers = path.resolve(path.dirname(process.execPath), '../include/node');
  const build = spawnSync('gcc', ['-std=gnu11', '-Wall', '-Wextra', '-Werror', '-shared', '-fPIC', '-fshort-wchar',
    '-I', native, '-I', headers, path.resolve(__dirname, '../../native/placement.c'), '-o', helper, '-ldl'], { encoding: 'utf8' });
  assert.equal(build.status, 0, build.error?.message ?? build.stderr);
});
test.after(() => fs.rmSync(path.dirname(helper), { recursive: true, force: true }));

function run(scenario) {
  const log = path.join(path.dirname(helper), `${scenario}.log`);
  const out = fs.openSync(log, 'w');
  try {
    const { status, stdout, error } = spawnSync(process.execPath, [path.join(native, 'place.js'), helper, log, scenario], { encoding: 'utf8', stdio: ['ignore', 'pipe', out] });
    assert.equal(status, 0, error?.message ?? fs.readFileSync(log, 'utf8').slice(-2000));
    return stdout;
  } finally {
    fs.closeSync(out);
  }
}

for (const [scenario, title] of [
  ['update', 'one call gives the program the .scr name and deletes the older file'],
  ['refusals', 'a running, read-only, linked or changed file, another disk and a taken backup name change nothing'],
  ['failures', 'each failure after the first move puts the older file back, or keeps it and says so'],
  ['first', 'a first screensaver goes to an empty name only, and stays once it is there, read or not'],
  ['look', 'a check needs a file that can be read and started, and changes nothing'],
  ['arguments', 'every number and the path must be exactly those of the files'],
]) test(title, () => { run(scenario); });

test('whatever two calls fail and whoever comes in between, the answer is true and no other program\'s file is touched', () => {
  const [runs, words] = run('faults').split(' ');
  assert.ok(Number(runs) > 10000, runs);
  assert.deepEqual(words.split(','), ['backup', 'denied', 'done', 'kept', 'restored', 'unchanged']);
});
