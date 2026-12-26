// Build step: the Windows download, companion/dist/AzerothAquarium-Companion-<version>-win-x64.zip (asap-plan.md section
// 3.6). It builds the app folder (build-app.mjs: the Lua copy, the pages, the icon), lets @electron/packager put it into
// Electron for Windows, sets the .exe's fuses, adds README-FIRST.txt and the licences, checks the result and zips it.
// Linux does all of it: the packager edits the .exe in plain JavaScript, so there is no wine (asap-plan.md S3). It takes
// about 0.9 GB of memory, MinGW-w64 for the placement helper and python3 for the zip.
//
// Usage: npm run package. With --dry-run it only lists what goes into the download beside Electron's own files.
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { extractFile, listPackage, statFile, uncache } from '@electron/asar';
import { flipFuses, FuseState, FuseV1Options, FuseVersion, getCurrentFuseWire } from '@electron/fuses';
import { packager } from '@electron/packager';
import { APP_DIR, buildApp } from './build-app.mjs';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const REPO = path.resolve(COMPANION, '..');
const OUT = path.join(COMPANION, 'out');
const BUILT = path.join(OUT, 'packager'); // where the packager works
const STAGE = path.join(OUT, 'package'); // what the zip holds
const DIST = path.join(COMPANION, 'dist');
const require = createRequire(path.join(COMPANION, 'package.json'));

const TITLE = 'Azeroth Aquarium';
const NAME = 'AzerothAquarium'; // the folder's and the .exe's: install.js looks for that one
const EXE = `${NAME}/${NAME}.exe`;
const ASAR = `${NAME}/resources/app.asar`;
const PLACEMENT = 'src/main/placement.node';
const README = 'README-FIRST.txt'; // beside the folder, so it is seen before the app's many files
const FROM_ELECTRON = [EXE, `${NAME}/LICENSE`, `${NAME}/LICENSES.chromium.html`];

const readText = (...names) => fs.readFileSync(path.join(...names), 'utf8');
const windowsLines = (text) => text.replace(/\r?\n/g, '\r\n');

// versionOf(env, packageVersion) -> the version to build: the tag's in a release run on GitHub, else package.json's.
export function versionOf({ GITHUB_REF_TYPE, GITHUB_REF_NAME }, packageVersion) {
  if (GITHUB_REF_TYPE !== 'tag') return packageVersion;
  const tag = /^v(\d+\.\d+\.\d+(?:-[0-9A-Za-z][0-9A-Za-z.]*)?)$/.exec(GITHUB_REF_NAME);
  if (!tag) throw new Error(`the tag ${GITHUB_REF_NAME} is not a version, such as v0.1.0 or v0.1.0-beta1`);
  return tag[1];
}

export const zipName = (version) => `AzerothAquarium-Companion-${version}-win-x64.zip`;

// texts() -> a Map of each text file in the download, by its path there. Electron's own licences come with Electron.
export function texts() {
  return new Map([
    [README, readText(COMPANION, README)],
    [`${NAME}/LICENSE-AzerothAquarium.txt`, readText(REPO, 'LICENSE')],
    [`${NAME}/LICENSE-wasmoon-lua5.1.txt`, readText(path.dirname(require.resolve('wasmoon-lua5.1')), '..', 'LICENSE')],
    [`${NAME}/LICENSE-Lua-5.1.txt`, readText(COMPANION, 'licenses', 'Lua-5.1.txt')],
  ].map(([name, text]) => [name, windowsLines(text)]));
}

const filesUnder = (dir) => fs.readdirSync(dir, { recursive: true, withFileTypes: true }).filter((entry) => !entry.isDirectory())
  .map((entry) => path.relative(dir, path.join(entry.parentPath, entry.name)).split(path.sep).join('/')).toSorted();

// List the files we add to Electron's. Build the portable app and reserve the Windows helper's name.
export async function dryRun({ outDir } = {}) {
  const app = filesUnder(await buildApp({ outDir }));
  return [...texts().keys(), ...app.map((file) => `${ASAR}/${file}`), `${ASAR}/${PLACEMENT}`];
}

// buildApp clears the previous output. Only a Windows build adds the freshly compiled helper.
export async function stageWindows({ outDir = APP_DIR } = {}) {
  const planned = await dryRun({ outDir });
  const output = path.resolve(outDir, PLACEMENT);
  const headers = path.resolve(path.dirname(process.execPath), '../include/node');
  // The linker uses the output name to choose the image base. Give it the same name in every checkout.
  const result = spawnSync('x86_64-w64-mingw32-gcc-posix', [
    '-std=gnu11', '-O2', '-shared', '-Wall', '-Wextra', '-Werror', '-fno-ident',
    '-Wl,--no-insert-timestamp', '-s', '-I', headers,
    path.join(COMPANION, 'native', 'placement.c'), '-lntdll', '-o', path.basename(output),
  ], { cwd: path.dirname(output), encoding: 'utf8' });
  if (result.error || result.status !== 0) {
    throw new Error(`Cannot build the Windows placement helper. Check MinGW-w64 and Node headers. ${result.error?.message ?? result.stderr}`);
  }
  return { planned, placement: fs.readFileSync(output) };
}

// Game art, sound, models and fonts, whoever made them, and anything that came from the WoW folder: none of it ever ships
// (AGENTS.md, IP). refused(files) -> those of them that are.
const NEVER = [/\.(?:blp|m2|skin|anim|ogg|mp3|wav|tga|ttf|otf)$/i, /(?:^|[\\/])(?:Interface|WTF)[\\/]/i];
export const refused = (files) => files.filter((file) => NEVER.some((kind) => kind.test(file)));

// List the finished package, including the asar. Its directory alone cannot tell us whether the helper is inside.
export function filesIn(stage, placement) {
  if (!fs.lstatSync(path.join(stage, ASAR)).isFile()) throw new Error('Expected a regular app archive');
  return filesUnder(stage).flatMap((file) => {
    if (file !== ASAR) return [file];
    const asar = path.join(stage, file);
    uncache(asar); // the library remembers an asar by its path
    const entries = listPackage(asar, { isPack: false }).map((entry) => entry.replace(/^[\\/]/, '').replaceAll('\\', '/'));
    if (entries.includes(PLACEMENT)) {
      const entry = statFile(asar, PLACEMENT, false);
      if (entry.unpacked || entry.link !== undefined || !entry.size || entry.offset === undefined) {
        throw new Error(`${PLACEMENT} is not packed as a regular file`);
      }
      if (!extractFile(asar, PLACEMENT).equals(placement)) throw new Error(`${PLACEMENT} differs from the build`);
    }
    return entries.filter((entry) => !entries.some((other) => other.startsWith(`${entry}/`))).map((entry) => `${ASAR}/${entry}`);
  });
}

// problemsWith(files, planned) -> what is wrong with a finished package, where planned is a dry run's list.
export function problemsWith(files, planned) {
  return [
    ...[...planned, ...FROM_ELECTRON].filter((file) => !files.includes(file)).map((file) => `missing: ${file}`),
    ...files.filter((file) => file.startsWith(`${ASAR}/`) && !planned.includes(file)).map((file) => `not planned: ${file}`),
    ...files.filter((file) => /\.node$/i.test(file) && file !== `${ASAR}/${PLACEMENT}`).map((file) => `unexpected native module: ${file}`),
    ...refused(files).map((file) => `never ships: ${file}`),
  ];
}

export function packagerOptions({ appDir, out, version }) {
  const { author } = JSON.parse(readText(COMPANION, 'package.json'));
  const [appCopyright] = /^Copyright .*$/m.exec(readText(REPO, 'LICENSE'));
  return {
    dir: appDir,
    out,
    overwrite: true,
    tmpdir: out,
    quiet: true,
    prune: false, // nothing is installed in the app folder
    platform: 'win32',
    arch: 'x64',
    electronVersion: require('electron/package.json').version,
    // The hashes in the electron package, which package-lock.json pins, not those beside the download.
    download: { checksums: require('electron/checksums.json') },
    asar: {}, // The boolean shorthand unpacks every .node beside the archive.
    name: NAME,
    icon: path.join(appDir, 'assets', 'icon.ico'),
    appVersion: version,
    appCopyright,
    // Whatever is left out stays Electron's, GitHub's name as the maker among it.
    win32metadata: { CompanyName: author, ProductName: TITLE, FileDescription: TITLE },
  };
}

// The fuses that keep the .exe our app and nothing else (asap-plan.md section 3.5): it is no Node to run other scripts
// with, takes no debugger, and loads its code from the asar alone. The asar's integrity check and the cookies' encryption
// stay as Electron has them until a build with them has started on a real desktop.
const FUSES = {
  [FuseV1Options.RunAsNode]: false,
  [FuseV1Options.EnableNodeOptionsEnvironmentVariable]: false,
  [FuseV1Options.EnableNodeCliInspectArguments]: false,
  [FuseV1Options.OnlyLoadAppFromAsar]: true,
};

// Every fuse of the .exe by its name, on or off.
async function readFuses(exe) {
  const { version: _version, ...wire } = await getCurrentFuseWire(exe);
  const words = { [FuseState.ENABLE]: 'on', [FuseState.DISABLE]: 'off' };
  return Object.fromEntries(Object.entries(wire).map(([fuse, state]) => [FuseV1Options[fuse] ?? `fuse ${fuse}`, words[state] ?? 'removed']));
}

// setFuses(exe) -> the fuses as they read back.
export async function setFuses(exe) {
  await flipFuses(exe, { version: FuseVersion.V1, ...FUSES });
  const fuses = await readFuses(exe);
  for (const [fuse, on] of Object.entries(FUSES)) {
    if (fuses[FuseV1Options[fuse]] !== (on ? 'on' : 'off')) throw new Error(`the fuse ${FuseV1Options[fuse]} did not take`);
  }
  return fuses;
}

// checkProgram(bytes) -> what kind of program this is, in words. Throws unless it is a 64-bit Windows one with a window
// (the PE format: MZ, the PE header's place at 0x3C, the machine, then the optional header's magic and subsystem).
export function checkProgram(bytes) {
  const at = bytes.length >= 0x40 ? bytes.readUInt32LE(0x3C) : 0;
  const whole = bytes.length >= at + 96 && bytes.toString('latin1', 0, 2) === 'MZ' && bytes.toString('latin1', at, at + 4) === 'PE\0\0';
  const [machine, magic, subsystem] = whole ? [at + 4, at + 24, at + 24 + 68].map((place) => bytes.readUInt16LE(place)) : [];
  if (machine !== 0x8664 || magic !== 0x20B || subsystem !== 2) throw new Error(`not a 64-bit Windows program with a window: ${[machine, magic, subsystem]}`);
  return 'PE32+, machine 0x8664 (x64), subsystem 2 (Windows GUI)';
}

function headOf(file, length) {
  const fd = fs.openSync(file, 'r');
  try {
    const bytes = Buffer.alloc(length);
    return bytes.subarray(0, fs.readSync(fd, bytes, 0, length, 0));
  } finally {
    fs.closeSync(fd);
  }
}

// zipUp(stage, zip) puts all that the stage holds into the zip, with python3's zipfile, and has it read every file back.
// The zip takes its name only once it is whole.
export function zipUp(stage, zip) {
  const part = `${zip}.part`;
  const python = (...args) => {
    const { status, stdout, stderr, error } = spawnSync('python3', ['-I', ...args], { cwd: stage, encoding: 'utf8' });
    if (status !== 0) throw new Error(`python3 could not make the zip: ${error ? error.message : stderr || stdout}`);
  };
  const names = fs.readdirSync(stage).toSorted();
  fs.mkdirSync(path.dirname(zip), { recursive: true });
  fs.rmSync(part, { force: true });
  try {
    python('-m', 'zipfile', '-c', part, ...names);
    // Not zipfile's own -t, which says that a file is bad and still ends with 0.
    python('-c', 'import sys, zipfile; sys.exit(zipfile.ZipFile(sys.argv[1]).testzip())', part);
    fs.renameSync(part, zip);
  } finally {
    fs.rmSync(part, { force: true });
  }
}

export async function packageApp(say, env = process.env) {
  const version = versionOf(env, JSON.parse(readText(COMPANION, 'package.json')).version);
  for (const old of [BUILT, STAGE]) fs.rmSync(old, { recursive: true, force: true });
  const { planned, placement } = await stageWindows();
  const [built] = await packager(packagerOptions({ appDir: APP_DIR, out: BUILT, version }));
  fs.mkdirSync(STAGE, { recursive: true });
  fs.renameSync(built, path.join(STAGE, NAME));
  for (const [name, text] of texts()) fs.writeFileSync(path.join(STAGE, name), text);

  const exe = path.join(STAGE, EXE);
  const fuses = await setFuses(exe);
  const program = checkProgram(headOf(exe, 4096));
  const files = filesIn(STAGE, placement);
  const problems = problemsWith(files, planned);
  if (problems.length > 0) throw new Error(`the package is wrong:\n  ${problems.join('\n  ')}`);

  const zip = path.join(DIST, zipName(version));
  zipUp(STAGE, zip);
  say(`version: ${version}`);
  say(`${NAME}.exe: ${fs.statSync(exe).size} bytes, ${program}`);
  say(`fuses: ${Object.entries(fuses).map(([fuse, state]) => `${fuse} ${state}`).join(', ')}`);
  say(`files: ${files.length}, ${planned.length} of them ours, none of a kind that never ships`);
  say(`${zip}: ${fs.statSync(zip).size} bytes`);
  return zip;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const say = (line) => process.stdout.write(`${line}\n`);
  try {
    const args = process.argv.slice(2);
    if (args.length > 1 || (args.length === 1 && args[0] !== '--dry-run')) throw new Error('usage: node scripts/package.mjs [--dry-run]');
    if (args.length === 1) (await dryRun()).forEach(say);
    else await packageApp(say);
  } catch (err) {
    process.stderr.write(`package: ${err.message}\n`);
    process.exitCode = 1;
  }
}
