// The headless smoke (asap-plan.md section 3.8): it runs the real app in a real Electron, packed as the shipped one is, and
// fails unless the tank page draws the fixture's two fish, again after an option has made its window anew, the status panel
// shows its save, and nothing leaves the app.
//   1. Fetch Electron's Linux build with @electron/get (kept in ~/.cache/electron) and unpack it into companion/out/electron/.
//   2. Build the app folder (build-app.mjs) and pack it into companion/out/smoke/app.asar.
//   3. Run Electron on that asar with no display to reach, on a save holding Appendix B's G2 line, with its home an
//      empty folder. The app's own part is src/main/smoke.js.
//   4. Judge what it printed, the two files it kept, Chromium's own network log, and where files appeared.
//
// Usage: npm run smoke (Linux x64 only)
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { isDeepStrictEqual } from 'node:util';
import { createPackage } from '@electron/asar';
import { downloadArtifact } from '@electron/get';
import { parseCopy } from '../src/main/last-good.js';
import { parseSettings } from '../src/main/settings.js';
import { decode } from '../src/shared/aaq1.js';
import { buildApp } from './build-app.mjs';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const OUT = path.join(COMPANION, 'out');
const SMOKE = path.join(OUT, 'smoke');
const SAVE = path.join(COMPANION, 'test', 'fixtures', 'sv-g2.lua');
const LONGEST_MS = 40000; // the app ends itself within 30 s

// What a good run shows. The calls are the preload's allowlist, and the answers main's to one change it allows and two
// that it must refuse.
const RESIDENTS = 2;
const CALLS = 'onSnapshot onStatus onScene showTank openStatus quit chooseSave openSaveFolder setOption installScreensaver removeScreensaver reportLook reportScene';
const ANSWERS = 'true false false';
const REMADE = 'app://aquarium/index.html?drag=1'; // the tank's window, made again by the change main allowed: borderless
const WATER = 'none, then drag'; // only a window with no title bar is dragged by its water
const KEPT = ['last-good.json', 'settings.json', 'settings.lock', 'viewer']; // its two files, the empty lock and the viewer's Chromium data: no half-written file
const PANEL = [/\bAs of \d\d:\d\d \(save 7\)/, /Not affiliated with or endorsed by Blizzard Entertainment\./];

const lineOf = (stdout, name) => stdout.split('\n').find((line) => line.startsWith(`${name}: `))?.slice(name.length + 2) ?? '';

// judge({ code, stdout, network, strays, kept, saved, asar }) -> the problems, none for a good run. network is networkUse's
// list, and strays the app's own files found outside companion/out/smoke/. kept is { names, settings, lastGood }: the names
// in the app's own folder there, and the texts of its two files, each null when it is missing. saved is the payload of
// the save it was given.
export function judge({ code, stdout, network, strays, kept, saved, asar }) {
  const problems = [];
  const check = (good, problem) => { if (!good) problems.push(problem); };
  check(code === 0, `the app ended with code ${code}`);
  const json = stdout.split('\n').filter((line) => line.startsWith('{'));
  check(json.length === 1, `the app printed ${json.length} lines that look like JSON, not one line of JSON`);
  if (json.length === 1) {
    const report = JSON.parse(json[0]);
    check(Object.keys(report).join() === 'status,residents,drawn,requests', 'the JSON does not hold exactly status, residents, drawn and requests');
    check(report.status === 'ok', `status is ${JSON.stringify(report.status)}, not "ok"`);
    check(report.residents === RESIDENTS, `the tank page holds ${JSON.stringify(report.residents)} residents, not ${RESIDENTS}`);
    check(report.drawn === RESIDENTS, `${report.drawn} of the fish are on the canvas, not ${RESIDENTS}`);
    check(report.requests.length > 0, 'no request was seen, so the filter saw nothing');
    const ours = ['app://aquarium/', `${pathToFileURL(asar).href}/`];
    const others = report.requests.filter((url) => !ours.some((start) => url.startsWith(start)));
    check(others.length === 0, `a page asked for something that is not the app's own: ${others.join(', ')}`);
    check(report.requests.length === 0 || report.requests.includes(REMADE), 'the tank\'s window was not made again when Borderless was turned on');
  }
  check(lineOf(stdout, 'calls') === CALLS, `the page has the calls "${lineOf(stdout, 'calls')}", not "${CALLS}"`);
  check(lineOf(stdout, 'answers') === ANSWERS, `main answered ${lineOf(stdout, 'answers')}, not ${ANSWERS}`);
  for (const words of PANEL) check(words.test(lineOf(stdout, 'panel')), `the panel does not say "${words.source.replace(/\\[bd]|\\/g, '')}"`);
  check(lineOf(stdout, 'water') === WATER, `a borderless window, and only that, must be dragged by its water: "${lineOf(stdout, 'water')}", not "${WATER}"`);
  check(kept.names.join() === KEPT.join(), `the app left ${kept.names.join(', ') || 'nothing'} in data/, not ${KEPT.join(', ')}`);
  // Both files are read as the app's next start would read them.
  check(parseSettings(kept.settings).borderless, 'settings.json does not hold the change that main allowed: borderless');
  check(isDeepStrictEqual(parseCopy(kept.lastGood), { account: 'smoke', payload: saved }), 'last-good.json does not hold the save that was on show');
  check(network.length === 0, `Chromium used the network: ${network.join(', ')}`);
  check(strays.length === 0, `the app left files outside companion/out/smoke/: ${strays.join(', ')}`);
  return problems;
}

// networkUse(text) -> every address, host name and connection in a Chromium network log (--log-net-log), once each, with
// what it was for. Requests the browser makes for itself never reach the app's filter, so this is where they show. The
// pages' own app:// files do not go through the network, so they are not in it.
export function networkUse(text) {
  let log = null;
  for (const whole of [text, `${text.trimEnd().replace(/,$/, '')}]}`]) { // Chromium may not get to close the list
    try {
      log ??= JSON.parse(whole);
    } catch {
      // Try the next form.
    }
  }
  if (!log?.constants?.logEventTypes || !Array.isArray(log.events)) throw new Error('this is not a network log');
  const nameOf = new Map(Object.entries(log.constants.logEventTypes).map(([name, number]) => [number, name]));
  const found = log.events.flatMap(({ type, params }) => ['url', 'host', 'address', 'address_list'].filter((key) => params?.[key])
    .map((key) => `${nameOf.get(type)} ${typeof params[key] === 'string' ? params[key] : JSON.stringify(params[key])}`));
  return [...new Set(found)];
}

// look() or, for what is gone by now or not ours to read, other. The folders searched are full of other programs' files.
function orElse(other, look) {
  try {
    return look();
  } catch {
    return other;
  }
}

// The app's own files by name: its two, their temporary ones, the lock, and a data folder that carries its name.
function isOwn(full, entry) {
  if (entry.isDirectory()) return /^azeroth[ -]?aquarium(?:-companion)?$/i.test(entry.name);
  if (/^(?:last-good|settings)\.json\.\d+(?:\.\d+)?\.tmp$/.test(entry.name) || ['last-good.json', 'settings.lock'].includes(entry.name)) return true;
  return entry.name === 'settings.json' && entry.isFile() && orElse('', () => fs.readFileSync(full, 'utf8')).includes('"noFocus"');
}

const entriesOf = (dir) => orElse([], () => fs.readdirSync(dir, { withFileTypes: true }));

// Every file under a folder, by its full path, but for those in the folder except.
const allFiles = (dir, except) => entriesOf(dir).flatMap((entry) => {
  const full = path.join(dir, entry.name);
  if (full === except) return [];
  return entry.isDirectory() ? allFiles(full, except) : [full];
});

// ownFiles(roots) -> a Map from each of the app's own files under these folders to its size and time. It looks three levels
// deep, and all the way down a data folder of the app's: writing over a file in there does not change the folder itself.
// A checkout below one of them can have the app's own name too. So such a folder is listed without run, where the smoke's files
// belong. A root inside run is searched all the same.
export function ownFiles(roots, run = SMOKE) {
  const found = new Map();
  const note = (full) => {
    const entry = orElse(null, () => fs.lstatSync(full));
    if (entry) found.set(full, `${entry.size} ${entry.mtimeMs}`);
  };
  const walk = (dir, depth) => {
    for (const entry of entriesOf(dir)) {
      const full = path.join(dir, entry.name);
      if (isOwn(full, entry)) {
        note(full);
        if (entry.isDirectory()) allFiles(full, run).forEach(note);
      } else if (entry.isDirectory() && depth > 1 && entry.name !== 'node_modules') walk(full, depth - 1);
    }
  };
  for (const root of roots) walk(orElse(root, () => fs.realpathSync(root)), 3); // written as run is: the way to a root can be a link
  return found;
}

export const added = (before, after) => [...after].filter(([file, marks]) => before.get(file) !== marks).map(([file]) => file);

export function commandLine({ electron, asar, save, netlog }) {
  return ['env', '-u', 'DISPLAY', '-u', 'WAYLAND_DISPLAY', '-u', 'XDG_SESSION_TYPE', electron, '--ozone-platform=headless', '--no-sandbox',
    '--disable-gpu', `--log-net-log=${netlog}`, asar, `--smoke=${save}`];
}

// Electron's Linux build, unpacked once per version. Its zip is checked against the checksums in the electron package.
async function electronBinary() {
  if (process.platform !== 'linux' || process.arch !== 'x64') throw new Error('the smoke runs on Linux x64 only');
  const require = createRequire(path.join(COMPANION, 'package.json'));
  const { version } = require('electron/package.json');
  const dir = path.join(OUT, 'electron');
  const binary = path.join(dir, 'electron');
  const has = (file, text) => fs.existsSync(file) && fs.readFileSync(file, 'utf8').trim() === text;
  if (has(path.join(dir, 'version'), version) && fs.existsSync(binary)) return binary;
  const zip = await downloadArtifact({ version, platform: 'linux', arch: 'x64', artifactName: 'electron', checksums: require('electron/checksums.json') });
  // The unzipper Electron's own installer uses, found from Electron's folder.
  const unzipper = createRequire(require.resolve('electron/package.json')).resolve('@electron-internal/extract-zip');
  const { extract } = await import(pathToFileURL(unzipper).href);
  const part = `${dir}.part`;
  for (const old of [part, dir]) fs.rmSync(old, { recursive: true, force: true });
  await extract(zip, { dir: part });
  fs.renameSync(part, dir);
  return binary;
}

export async function smoke(say) {
  const electron = await electronBinary();
  fs.rmSync(SMOKE, { recursive: true, force: true });
  const [asar, home, netlog] = ['app.asar', 'home', 'netlog.json'].map((name) => path.join(SMOKE, name));
  fs.mkdirSync(home, { recursive: true });
  await createPackage(await buildApp(), asar);

  // Where a mistake would put them: this user's own folders, the temporary one, the folder it runs in, and the empty home.
  const around = [...['.config', '.cache', path.join('.local', 'share')].map((name) => path.join(os.homedir(), name)), os.tmpdir(), COMPANION, home];
  const before = ownFiles(around);
  const [program, ...args] = commandLine({ electron, asar, save: SAVE, netlog });
  say(`$ ${[program, ...args].join(' ')}`);
  const { status: code, stdout, stderr } = spawnSync(program, args, {
    cwd: COMPANION, env: { ...process.env, HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home }, encoding: 'utf8', timeout: LONGEST_MS, killSignal: 'SIGKILL',
  });
  say(stdout.trimEnd());
  if (stderr.trim()) say(`(stderr) ${stderr.trimEnd()}`);
  const data = path.join(SMOKE, 'data');
  const textOf = (file) => (fs.existsSync(file) ? fs.readFileSync(file, 'utf8') : null);
  const kept = { names: fs.existsSync(data) ? fs.readdirSync(data).sort() : [], settings: textOf(path.join(data, 'settings.json')),
    lastGood: textOf(path.join(data, 'last-good.json')) };
  const log = textOf(netlog);
  const problems = judge({ code, stdout, asar, kept, saved: decode(fs.readFileSync(SAVE)).payload, strays: added(before, ownFiles(around)),
    network: log ? networkUse(log) : ['there is no network log to read'] });
  say(`the app's own files: data/ holds ${kept.names.join(', ') || 'nothing'}`);
  say(`Chromium's own files in the empty home: ${allFiles(home).map((file) => path.relative(home, file)).join(', ') || 'none'}`);
  return problems;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const problems = await smoke((line) => process.stdout.write(`${line}\n`));
    for (const problem of problems) process.stderr.write(`smoke: ${problem}\n`);
    process.stdout.write(problems.length === 0 ? 'smoke: ok\n' : 'smoke: FAILED\n');
    if (problems.length > 0) process.exitCode = 1;
  } catch (err) {
    process.stderr.write(`smoke: ${err.message}\n`);
    process.exitCode = 1;
  }
}
