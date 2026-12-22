'use strict';
// The companion's job in .github/workflows/release.yml (asap-plan.md section 3.6): what it runs, in which order, and that
// only a pushed version tag uploads anything. Read as text, for the project has no YAML reader. Evidence: WSL-verified; how
// GitHub runs it is seen in the first run by hand, which uploads nothing.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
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
    ['companion', 'npm run package'], ['.', 'gh release upload "$GITHUB_REF_NAME" companion/dist/*.zip']]);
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
