// Build step: the portable part of app.asar (asap-plan.md section 3.6): the main process's modules, the
// bundled pages, the icon and a package.json that names the entry. The headless smoke packs it (smoke.mjs), and so does the
// Windows download (package.mjs) after adding the native placement helper. Nothing is installed in it: wasmoon travels inside the page's bundle, and the rest is our
// own code.
// The output folder is companion/out/app/ (gitignored).
//
// Usage: node scripts/build-app.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { bundlePage } from './bundle.mjs';
import { makeIcon } from './make-icon.mjs';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const APP_DIR = path.join(COMPANION, 'out', 'app');
// The package may be built from a checkout with extra local files.
const SOURCES = {
  main: [
    'addon-version.js', 'app-protocol.js', 'bridge.js', 'dirs.js', 'displays.js', 'exitpolicy.js', 'inside.js',
    'install.js', 'last-good.js', 'launch.js', 'main.js', 'mode.js', 'paths.js', 'placement.js', 'poller.js',
    'preload.js', 'programs.js', 'removal.js', 'request-filter.js', 'screensaver.js',
    'screensaver-files.js', 'selection.js', 'settings.js', 'shell.js', 'smoke.js',
    'store.js', 'tank-window.js', 'windows.js', 'wow.js',
  ],
  shared: ['aaq1.js', 'snapshot.js'],
  // The main process imports this palette as an ES module.
  renderer: ['palette.js', 'package.json'],
};

const readPackage = (dir) => JSON.parse(fs.readFileSync(path.join(dir, 'package.json'), 'utf8'));

// Empties the folder, but only when an earlier run of this script made it.
function clean(outDir, name) {
  if (!fs.existsSync(outDir) || fs.readdirSync(outDir).length === 0) return;
  let found = null;
  try {
    found = readPackage(outDir).name;
  } catch {
    // No package.json, or not one: not ours.
  }
  if (found !== name) throw new Error(`${outDir} is not an app this script built: remove it first`);
  fs.rmSync(outDir, { recursive: true });
}

// buildApp({ outDir }) -> outDir, holding the whole app.
export async function buildApp({ outDir = APP_DIR } = {}) {
  const { name, version, description, author, license } = readPackage(COMPANION);
  clean(outDir, name);
  // First, so a build that stops half way is still known as ours the next time.
  fs.mkdirSync(outDir, { recursive: true });
  fs.writeFileSync(path.join(outDir, 'package.json'),
    `${JSON.stringify({ name, productName: 'Azeroth Aquarium', version, description, author, license, main: 'src/main/main.js' }, null, 2)}\n`);
  for (const [folder, files] of Object.entries(SOURCES)) {
    const from = path.join(COMPANION, 'src', folder);
    const to = path.join(outDir, 'src', folder);
    fs.mkdirSync(to, { recursive: true });
    for (const file of files) fs.copyFileSync(path.join(from, file), path.join(to, file));
  }
  await bundlePage({ outDir: path.join(outDir, 'page') });
  makeIcon({ outDir: path.join(outDir, 'assets') });
  return outDir;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    process.stdout.write(`built the app in ${await buildApp()}\n`);
  } catch (err) {
    process.stderr.write(`build-app: ${err.message}\n`);
    process.exitCode = 1;
  }
}
