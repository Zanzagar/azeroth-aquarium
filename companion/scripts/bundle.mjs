// Build step: the tank page and the status page, ready to load from the app's own files (asap-plan.md sections 3.4 and
// 3.6). It copies the addon's six Lua files (copy-lua.mjs), bundles src/renderer/tank.js and status.js with esbuild, and
// puts their HTML and CSS and wasmoon-lua5.1's own liblua5.1.wasm beside them. The output folder is companion/out/page/
// (gitignored).
//
// esbuild options, from the plan's spike S9: bundle as an ES module; point "lodash" at our two-helper shim; leave
// wasmoon's node: imports external (they run only under Node, never in the page); and read the copied .lua files as
// text, so the Lua travels inside tank.js and the page reads no file at run time.
//
// Usage: node scripts/bundle.mjs [--out <folder>]
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { build } from 'esbuild';
import { copyLua } from './copy-lua.mjs';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const RENDERER = path.join(COMPANION, 'src', 'renderer');
export const PAGE_DIR = path.join(COMPANION, 'out', 'page');
const SCRIPTS = ['tank.js', 'status.js'];
const COPIED = ['index.html', 'tank.css', 'status.html', 'status.css'];
const WASM = 'liblua5.1.wasm';
const OUTPUTS = [...SCRIPTS, ...COPIED, WASM];

// The pages are these files and nothing else. A folder holding anything more is refused, never cleaned: an old file
// would ship beside the page, and deleting what this script did not write could empty the wrong folder.
function checkOutDir(outDir) {
  if (!fs.existsSync(outDir)) return;
  const extra = fs.readdirSync(outDir).filter((name) => !OUTPUTS.includes(name));
  if (extra.length > 0) {
    throw new Error(`${outDir} holds ${extra.join(', ')}, which the pages do not: remove them, or the folder, first`);
  }
}

// bundlePage({ outDir }) -> { outDir, metafile }. Fails on any esbuild warning as well as on an error.
export async function bundlePage({ outDir = PAGE_DIR } = {}) {
  checkOutDir(outDir);
  copyLua();
  fs.mkdirSync(outDir, { recursive: true });
  const result = await build({
    absWorkingDir: COMPANION,
    entryPoints: SCRIPTS.map((name) => `src/renderer/${name}`),
    outdir: outDir,
    bundle: true,
    format: 'esm',
    platform: 'browser',
    alias: { lodash: './src/renderer/lodash-shim.js' },
    external: ['node:*'],
    loader: { '.lua': 'text' },
    metafile: true,
    logLevel: 'silent',
  });
  if (result.warnings.length > 0) {
    throw new Error(`esbuild warned: ${result.warnings.map((w) => w.text).join('; ')}`);
  }
  const wasm = createRequire(path.join(COMPANION, 'package.json')).resolve(`wasmoon-lua5.1/dist/${WASM}`);
  fs.copyFileSync(wasm, path.join(outDir, WASM));
  for (const file of COPIED) fs.copyFileSync(path.join(RENDERER, file), path.join(outDir, file));
  return { outDir, metafile: result.metafile };
}

function parseArgs(argv) {
  if (argv.length === 0) return {};
  if (argv.length === 2 && argv[0] === '--out') return { outDir: path.resolve(argv[1]) };
  throw new Error('usage: node scripts/bundle.mjs [--out <folder>]');
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const { outDir } = await bundlePage(parseArgs(process.argv.slice(2)));
    process.stdout.write(`built the pages in ${outDir}\n`);
  } catch (err) {
    process.stderr.write(`bundle: ${err.message}\n`);
    process.exitCode = 1;
  }
}
