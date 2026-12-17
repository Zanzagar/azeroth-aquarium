// Build step: copy the addon's six pure Lua files, unchanged, into companion/lua/ (gitignored), where the page bundle
// picks them up (scripts/bundle.mjs; asap-plan.md section 3.4). It refuses to copy when the addon's TOC no longer lists
// one of them, or loads them in another order, because the page would then run code the client does not.
//
// Usage: node scripts/copy-lua.mjs [--addon <AzerothAquarium folder>] [--out <folder>]
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { LUA_FILES } from '../src/renderer/lua-files.js';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
export const ADDON_DIR = path.resolve(COMPANION, '..', 'AzerothAquarium');
export const LUA_DIR = path.join(COMPANION, 'lua');

// The .lua files a TOC loads, in its order, with the client's backslashes turned into slashes.
function tocFiles(tocText) {
  return tocText.split(/\r?\n/).map((line) => line.trim())
    .filter((line) => !line.startsWith('#') && /\.lua$/i.test(line)).map((line) => line.replace(/\\/g, '/'));
}

// checkTocOrder(tocText) throws unless the TOC lists every file of LUA_FILES, in LUA_FILES' order.
export function checkTocOrder(tocText) {
  const toc = tocFiles(tocText);
  const missing = LUA_FILES.filter((f) => !toc.includes(f));
  if (missing.length > 0) throw new Error(`the addon's TOC does not list ${missing.join(', ')}`);
  const listed = toc.filter((f) => LUA_FILES.includes(f));
  if (listed.join('\n') !== LUA_FILES.join('\n')) {
    throw new Error(`the addon's TOC loads these files in another order: ${listed.join(', ')}`);
  }
}

// copyLua({ addonDir, outDir }) copies the six files byte for byte and returns the paths written. Each copy is made
// beside its target and then renamed over it, so two builds at once (the tests run several) never read half a file.
export function copyLua({ addonDir = ADDON_DIR, outDir = LUA_DIR } = {}) {
  checkTocOrder(fs.readFileSync(path.join(addonDir, 'AzerothAquarium.toc'), 'utf8'));
  return LUA_FILES.map((f) => {
    const target = path.join(outDir, f);
    const part = `${target}.${process.pid}.part`;
    fs.mkdirSync(path.dirname(target), { recursive: true });
    fs.copyFileSync(path.join(addonDir, f), part);
    fs.renameSync(part, target);
    return target;
  });
}

function parseArgs(argv) {
  const options = {};
  for (let i = 0; i < argv.length; i += 2) {
    const [flag, value] = [argv[i], argv[i + 1]];
    if ((flag !== '--addon' && flag !== '--out') || value === undefined) {
      throw new Error('usage: node scripts/copy-lua.mjs [--addon <AzerothAquarium folder>] [--out <folder>]');
    }
    options[flag === '--addon' ? 'addonDir' : 'outDir'] = path.resolve(value);
  }
  return options;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const written = copyLua(parseArgs(process.argv.slice(2)));
    process.stdout.write(`copied ${written.length} Lua files\n`);
  } catch (err) {
    process.stderr.write(`copy-lua: ${err.message}\n`);
    process.exitCode = 1;
  }
}
