// Build step: the app folder, exactly what goes into app.asar (asap-plan.md section 3.6): the main process's modules, the
// bundled pages, the icon and a package.json that names the entry. The headless smoke packs it (smoke.mjs), and so does the
// Windows download (package.mjs). Nothing is installed in it: wasmoon travels inside the page's bundle, and the rest is our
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
// The main process takes the windows' colour from the palette. It is an ES module, which its package.json says.
const FROM_RENDERER = ['palette.js', 'package.json'];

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
  for (const folder of ['main', 'shared', 'renderer']) {
    const from = path.join(COMPANION, 'src', folder);
    const to = path.join(outDir, 'src', folder);
    fs.mkdirSync(to, { recursive: true });
    for (const file of folder === 'renderer' ? FROM_RENDERER : fs.readdirSync(from)) fs.copyFileSync(path.join(from, file), path.join(to, file));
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
