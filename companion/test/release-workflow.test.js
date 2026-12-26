'use strict';
// The companion's job in .github/workflows/release.yml (asap-plan.md section 3.6): what it runs, in which order, and that
// only a pushed version tag uploads anything. Read as text, for the project has no YAML reader. The upload's own script runs
// here with a stand-in for gh. Evidence: WSL-verified; how GitHub runs it is seen in the first run by hand, which uploads nothing.
const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const WORKFLOW = fs.readFileSync(path.resolve(__dirname, '..', '..', '.github', 'workflows', 'release.yml'), 'utf8');
// The job: its lines, up to the next job. Its steps: each one's lines, comments left out.
const [, job = ''] = /^ {2}companion:\n((?: {4}.*\n|\n)*)/m.exec(WORKFLOW) ?? [];
const [head, ...steps] = job.replace(/^ *#.*\n/gm, '').split(/^ {6}- /m);
const valueOf = (step, key) => new RegExp(`^ *${key}: (.*?)(?: +#.*)?$`, 'm').exec(step)?.[1];
const only = (found) => { assert.equal(found.length, 1); return found[0]; };

test('it runs after the addon\'s job, which makes the release, on Linux', () => {
  assert.equal(valueOf(head, 'needs'), 'release');
  assert.equal(valueOf(head, 'runs-on'), 'ubuntu-latest');
});

test('every action in the workflow is pinned by its full commit, with its version beside it', () => {
  const uses = [...WORKFLOW.matchAll(/^.*\buses: (.*)$/gm)].map((m) => m[1]);
  assert.equal(uses.length, 6);
  for (const use of uses) assert.match(use, /^[\w-]+\/[\w-]+@[0-9a-f]{40} # v\d+\.\d+\.\d+$/);
});

test('it tests with Node 26 and a Lua 5.1 before installing the Windows compiler and runs no dependency scripts', () => {
  assert.equal(valueOf(only(steps.filter((step) => step.includes('actions/setup-node@'))), 'node-version'), '26');
  const runs = steps.map((step) => [valueOf(step, 'working-directory') ?? '.', valueOf(step, 'run')]).filter(([, run]) => run);
  assert.deepEqual(runs, [['.', './tools/setup-lua.sh'], ['companion', 'npm ci --ignore-scripts --no-audit --no-fund'], ['companion', 'npm test'],
    ['.', 'sudo apt-get update && sudo apt-get install -y --no-install-recommends gcc-mingw-w64-x86-64-posix'],
    ['companion', 'npm run package'], ['.', '|']]); // the last is the upload's script, which runs below
});

test('every run keeps the zip, and only a pushed version tag uploads it to the release, with the one token in the job', () => {
  const keep = only(steps.filter((step) => step.includes('actions/upload-artifact@')));
  assert.deepEqual([valueOf(keep, 'path'), valueOf(keep, 'if-no-files-found'), valueOf(keep, 'if')], ['companion/dist/*.zip', 'error', undefined]);
  const upload = only(steps.filter((step) => step.includes('gh release')));
  assert.equal(valueOf(upload, 'if'), 'github.event_name == \'push\' && startsWith(github.ref, \'refs/tags/v\')');
  assert.equal(valueOf(upload, 'GH_TOKEN'), '${{ github.token }}');
  assert.deepEqual([head, ...steps].filter((part) => /token|secret/i.test(part)), [upload]);
  assert.equal(valueOf(only(steps.filter((step) => step.includes('actions/checkout@'))), 'persist-credentials'), 'false');
});

// The upload's script, run as GitHub runs one without a shell of its own ("bash -e {0}"), beside a zip just built and on a
// release that holds the files in there. gh is a stand-in with the three calls the script may make, as gh 2.98.0's help has them.
const NAME = 'AzerothAquarium-Companion-0.1.0-win-x64.zip';
const GH = `#!/bin/sh
echo "$*" >> "$ROOT/calls"
case "$1 $2 $3" in
  'release view v0.1.0') [ "$*" = 'release view v0.1.0 --json assets --jq .assets[].name' ] && ls "$ROOT/release" ;;
  'release upload v0.1.0') [ $# = 4 ] && [ ! -e "$ROOT/release/$(basename "$4")" ] && cp "$4" "$ROOT/release" ;;
  'release download v0.1.0') [ $# = 7 ] && [ "$4 $6" = '--pattern --dir' ] && cp "$ROOT/release/$5" "$7/$5" ;;
  *) exit 64 ;;
esac
`;

const README = ['README-FIRST.txt', 'read me'];
const APP = ['AzerothAquarium/AzerothAquarium.exe', 'the app'];
const OTHER = [APP[0], 'an app'];

function attach(t, { release = {}, broken = '' } = {}) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-release-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  for (const dir of ['bin', 'release', 'companion/dist', 'temp']) fs.mkdirSync(path.join(root, dir), { recursive: true });
  fs.writeFileSync(path.join(root, 'bin', 'gh'), broken ? GH.replace(`'release ${broken} v0.1.0') `, "$&exit 1; ") : GH, { mode: 0o755 });
  // A zip of these files, [name, text] each, all of one year.
  const zip = (files, year) => {
    const file = path.join(root, 'temp', 'new.zip');
    const make = 'import json, sys, zipfile; z = zipfile.ZipFile(sys.argv[1], "w"); [z.writestr(zipfile.ZipInfo(name, (int(sys.argv[3]), 1, 1, 0, 0, 0)), text) for name, text in json.loads(sys.argv[2])]; z.close()';
    assert.equal(spawnSync('python3', ['-I', '-c', make, file, JSON.stringify(files), String(year)]).status, 0);
    return fs.readFileSync(file);
  };
  const built = zip([README, APP], 2027);
  fs.writeFileSync(path.join(root, 'companion', 'dist', NAME), built);
  for (const [name, holds] of Object.entries(release)) fs.writeFileSync(path.join(root, 'release', name), typeof holds === 'string' ? holds : zip(holds, 2026));
  const there = () => Object.fromEntries(fs.readdirSync(path.join(root, 'release')).map((name) => [name, fs.readFileSync(path.join(root, 'release', name))]));
  const before = there();
  const script = only(steps.filter((step) => step.includes('gh release'))).split(/^ *run: \|\n/m)[1].replace(/^ {10}/gm, '');
  fs.writeFileSync(path.join(root, 'step.sh'), script);
  const { status, stdout, stderr } = spawnSync('bash', ['--noprofile', '--norc', '-e', 'step.sh'], { cwd: root, encoding: 'utf8',
    env: { PATH: `${path.join(root, 'bin')}:${process.env.PATH}`, TMPDIR: path.join(root, 'temp'), ROOT: root, GITHUB_REF_NAME: 'v0.1.0' } });
  const calls = fs.readFileSync(path.join(root, 'calls'), 'utf8');
  return { status, said: stdout + stderr, built, before, after: there(), uploads: calls.split('\n').filter((call) => call.startsWith('release upload')).length };
}

test('the zip goes on the release when no file of its name is there, whatever else is', (t) => {
  for (const release of [{}, { 'AzerothAquarium-v0.1.0.zip': 'the addon', [`old-${NAME}`]: 'another' }]) {
    const { status, said, before, after, built, uploads } = attach(t, { release });
    assert.deepEqual([status, uploads, after], [0, 1, { ...before, [NAME]: built }], said);
  }
});

test('a second run for a tag finds the same files in another zip, and leaves the one that is there', (t) => {
  const { status, said, before, after, built, uploads } = attach(t, { release: { [NAME]: [README, APP] } });
  assert.ok(!before[NAME].equals(built), 'a build of another time is not the same zip, byte for byte');
  assert.deepEqual([status, uploads, after], [0, 0, before], said);
  assert.match(said, /^AzerothAquarium-Companion-0\.1\.0-win-x64\.zip is on the release already, with the same files in it\.$/m);
});

test('another file under the zip\'s name stops the job with a clear message, and stays', (t) => {
  for (const [why, holds, options] of [
    ['another app', [README, OTHER]],
    ['two apps under one name', [README, OTHER, APP]],
    ['a file too few', [README]],
    ['a file too many', [README, APP, ['extra.txt', '']]],
    ['no zip', 'half an upl'],
    ['one that cannot be fetched', 'nobody knows', { broken: 'download' }],
  ]) {
    const { status, said, before, after, uploads } = attach(t, { release: { [NAME]: holds }, ...options });
    assert.deepEqual([status, uploads, after], [1, 0, before], `${why}: ${said}`);
    assert.match(said, /^::error::.*AzerothAquarium-Companion-0\.1\.0-win-x64\.zip.*left alone/m, why);
  }
});

test('when GitHub does not say what the release holds, nothing is uploaded and the job fails', (t) => {
  const { status, uploads } = attach(t, { broken: 'view' });
  assert.deepEqual([status !== 0, uploads], [true, 0]);
});
