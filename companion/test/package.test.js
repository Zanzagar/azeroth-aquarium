'use strict';
// The companion's package manifest and lockfile against the slice brief: exact pins (no ranges), the quoted test glob
// (asap-plan.md S11: a bare `node --test test/` fails on Node 26.3.1), Node 22.12.0 or later, private and MIT. Evidence:
// WSL-verified (reads the committed files).
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const ROOT = path.resolve(__dirname, '..');
const pkg = JSON.parse(fs.readFileSync(path.join(ROOT, 'package.json'), 'utf8'));
const lock = JSON.parse(fs.readFileSync(path.join(ROOT, 'package-lock.json'), 'utf8'));

const DEPENDENCIES = { 'wasmoon-lua5.1': '1.18.13' };
const DEV_DEPENDENCIES = {
  '@electron/asar': '4.3.4',
  '@electron/fuses': '2.1.3',
  '@electron/get': '5.1.0',
  '@electron/packager': '20.3.1',
  electron: '45.6.1',
  esbuild: '0.28.2',
};

test('the package is private and MIT', () => {
  assert.equal(pkg.private, true);
  assert.equal(pkg.license, 'MIT');
});

test('it needs Node 22.12.0 or later (pinned Electron tools)', () => {
  assert.deepEqual(pkg.engines, { node: '>=22.12.0' });
  assert.deepEqual(lock.packages[''].engines, pkg.engines);
  assert.match(fs.readFileSync(path.join(ROOT, 'README.md'), 'utf8'), /You need Node 22\.12\.0 or later/);
});

test('npm test runs node --test over the quoted glob', () => {
  assert.equal(pkg.scripts.test, 'node --test "test/**/*.test.js"');
});

test('npm run smoke runs the headless smoke', () => {
  assert.equal(pkg.scripts.smoke, 'node scripts/smoke.mjs');
  assert.ok(fs.existsSync(path.join(ROOT, 'scripts', 'smoke.mjs')));
});

test('npm run package builds the Windows download', () => {
  assert.equal(pkg.scripts.package, 'node scripts/package.mjs');
  assert.ok(fs.existsSync(path.join(ROOT, 'scripts', 'package.mjs')));
});

test('every dependency is pinned to the brief\'s exact version', () => {
  assert.deepEqual(pkg.dependencies, DEPENDENCIES);
  assert.deepEqual(pkg.devDependencies, DEV_DEPENDENCIES);
});

test('the lockfile records the same pins and resolves each to that version', () => {
  assert.equal(lock.lockfileVersion, 3);
  assert.deepEqual(lock.packages[''].dependencies, DEPENDENCIES);
  assert.deepEqual(lock.packages[''].devDependencies, DEV_DEPENDENCIES);
  for (const [name, version] of Object.entries({ ...DEPENDENCIES, ...DEV_DEPENDENCIES })) {
    assert.equal(lock.packages[`node_modules/${name}`].version, version, name);
  }
});

test('every test-runner file under test/ is named *.test.js, so the glob cannot skip one', () => {
  const misnamed = [];
  const walk = (dir) => {
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
      const full = path.join(dir, e.name);
      if (e.isDirectory()) walk(full);
      else if (e.name.endsWith('.js') && !e.name.endsWith('.test.js') && /require\(['"]node:test['"]\)/.test(fs.readFileSync(full, 'utf8'))) {
        misnamed.push(path.relative(ROOT, full));
      }
    }
  };
  walk(path.join(ROOT, 'test'));
  assert.deepEqual(misnamed, []);
});
