'use strict';
// The app folder (scripts/build-app.mjs): what goes into app.asar, for the headless smoke now and for the Windows package
// in slice 4 (asap-plan.md section 3.6). Evidence: WSL-verified; make companion-smoke runs the packed result in a real
// Electron.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

const COMPANION = path.resolve(__dirname, '..', '..');
const load = () => import(path.join(COMPANION, 'scripts', 'build-app.mjs'));

function tempDir(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-app-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  return dir;
}

function filesIn(dir, base = dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const full = path.join(dir, e.name);
    return e.isDirectory() ? filesIn(full, base) : [path.relative(base, full).split(path.sep).join('/')];
  }).sort();
}

const MAIN = [
  'addon-version', 'app-protocol', 'bridge', 'dirs', 'displays', 'exitpolicy', 'inside', 'install', 'last-good', 'launch',
  'main', 'mode', 'paths', 'placement', 'poller', 'preload', 'programs', 'removal', 'request-filter', 'screensaver',
  'screensaver-files', 'selection', 'settings',
  'shell', 'smoke', 'store', 'tank-window', 'windows', 'wow',
].map((name) => `src/main/${name}.js`);

const INVENTORY = ['assets/icon.ico', 'assets/icon.png', 'package.json',
  ...['index.html', 'liblua5.1.wasm', 'status.css', 'status.html', 'status.js', 'tank.css', 'tank.js'].map((name) => `page/${name}`),
  ...MAIN, 'src/shared/aaq1.js', 'src/shared/snapshot.js', 'src/renderer/package.json', 'src/renderer/palette.js'].sort();

test('the app is its main process, the two pages, the icon and a package.json, and nothing else', async (t) => {
  const outDir = path.join(tempDir(t), 'app');
  const { buildApp } = await load();
  assert.equal(await buildApp({ outDir }), outDir);
  assert.deepEqual(filesIn(outDir), INVENTORY);
  for (const file of filesIn(outDir).filter((name) => name.startsWith('src/'))) {
    assert.equal(Buffer.compare(fs.readFileSync(path.join(outDir, file)), fs.readFileSync(path.join(COMPANION, file))), 0, file);
  }
});

test('an unrelated file alongside either group of sources stays out of the app', (t) => {
  // Use a private checkout under out so the build finds the installed dependencies.
  const out = path.join(COMPANION, 'out');
  fs.mkdirSync(out, { recursive: true });
  const root = fs.mkdtempSync(path.join(out, 'extra-files-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  for (const file of ['AzerothAquarium', 'companion/package.json', 'companion/scripts', 'companion/src']) {
    fs.cpSync(path.join(COMPANION, '..', file), path.join(root, file), {
      recursive: true,
      filter: (entry) => !fs.lstatSync(entry).isSymbolicLink() && !['notes.json', 'debug.js'].includes(path.basename(entry)),
    });
  }
  for (const part of ['main', 'shared']) {
    const folder = path.join(root, 'companion', 'src', part);
    fs.writeFileSync(path.join(folder, 'debug.js'), '// local helper', { flag: 'wx' });
    fs.writeFileSync(path.join(folder, 'notes.json'), '{}', { flag: 'wx' });
  }
  const cwd = path.join(root, 'companion');
  execFileSync(process.execPath, ['scripts/build-app.mjs'], { cwd });
  const outDir = path.join(cwd, 'out', 'app');
  assert.deepEqual(filesIn(outDir), INVENTORY);
});

test('its package.json names the app and its entry, and carries no dependency or script', async (t) => {
  const outDir = path.join(tempDir(t), 'app');
  await (await load()).buildApp({ outDir });
  const { version } = JSON.parse(fs.readFileSync(path.join(COMPANION, 'package.json'), 'utf8'));
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(outDir, 'package.json'), 'utf8')), {
    name: 'azeroth-aquarium-companion',
    productName: 'Azeroth Aquarium',
    version,
    description: 'The Azeroth Aquarium desktop companion: shows your tank from the addon\'s export line, as a window and a screensaver.',
    author: 'Zanzagar',
    license: 'MIT',
    main: 'src/main/main.js',
  });
});

test('every module the app can reach from its entry is in the folder, and the only outside one is Electron', async (t) => {
  const outDir = path.join(tempDir(t), 'app');
  await (await load()).buildApp({ outDir });
  const { main } = JSON.parse(fs.readFileSync(path.join(outDir, 'package.json'), 'utf8'));
  const outside = new Set();
  const native = new Set();
  const seen = new Set();
  const visit = (file) => {
    if (seen.has(file)) return;
    seen.add(file);
    const text = fs.readFileSync(path.join(outDir, file), 'utf8');
    for (const [, , spec] of text.matchAll(/\b(?:require|import)\(\s*(['"])([^'"]+)\1\s*\)/g)) {
      if (spec === './placement.node') native.add(file); // compiled for the Windows download only (package.mjs)
      else if (spec.startsWith('.')) visit(path.posix.join(path.posix.dirname(file), spec));
      else if (!spec.startsWith('node:')) outside.add(spec);
    }
  };
  visit(main);
  visit('src/main/preload.js');
  assert.deepEqual([...outside], ['electron']);
  assert.deepEqual([...native], ['src/main/install.js']);
  assert.deepEqual(MAIN.filter((file) => !seen.has(file)), [], 'a module the app never uses');
  assert.ok(seen.has('src/renderer/palette.js') && seen.has('src/shared/aaq1.js'));
});

test('building again starts clean, but a folder that is not a built app is refused and left alone', async (t) => {
  const { buildApp } = await load();
  const outDir = path.join(tempDir(t), 'app');
  await buildApp({ outDir });
  fs.writeFileSync(path.join(outDir, 'src', 'main', 'old.js'), 'left from an earlier build');
  await buildApp({ outDir });
  assert.ok(!fs.existsSync(path.join(outDir, 'src', 'main', 'old.js')));
  const other = tempDir(t);
  fs.writeFileSync(path.join(other, 'package.json'), '{"name":"someone-elses"}');
  await assert.rejects(buildApp({ outDir: other }), /not an app this script built/);
  assert.deepEqual(filesIn(other), ['package.json']);
});
