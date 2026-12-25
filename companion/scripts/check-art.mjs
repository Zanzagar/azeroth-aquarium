// The picture check of the desktop tank's look, in headless Electron. WebGL is drawn by the processor here, so its times say
// nothing about a real graphics card.
//   1. The reef alone, by day and by night, at the art study's size and at 2560x1440, each picture compared with what the
//      study's own code (art/moonbell-hd/) draws there. The look also has to refuse WebGL without a graphics card, and a lost
//      one has to give the 2D tank in the same frame.
//   2. The whole built app with the look on, for pictures to look at: an empty save and one with two fish, in the viewer by
//      day and in the screensaver by night, at 960x600 and at 2560x1440. In the viewer the reef is lost once, picked again in
//      Status, closed to the tray and shown again. The screensaver has to end at once on a key, a click and a mouse that moves,
//      while the reef is loading, drawn, and after it failed.
//
// It needs companion/out/electron/ (npm run smoke unpacks it), or --electron with another unpacked Electron. The pictures go
// to companion/out/art/, or to --out. It takes a few minutes.
//
// Usage: node scripts/check-art.mjs [--electron <binary>] [--out <folder>] (Linux only)
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { build } from 'esbuild';
import frames from '../test/helpers/frame.js';
import golden from '../test/helpers/golden.js';
import { buildApp } from './build-app.mjs';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GRAPHICS = path.join(COMPANION, 'test', 'graphics');
const LONGEST_MS = 180000;
const PICTURES = 4; // reef.main.js's views
// The most a picture may differ from the study's: the mean over all colours, from 0 to 255, and the share of pixels more
// than 32 away. The port draws at the final size what the study enlarges or shrinks, so the edges differ a little.
const MOST = { mean: 2, far: 0.02 };
// The longest the screensaver may take to end, with the processor busy doing the graphics card's work.
const ENDS_MS = 1000;

const SAVES = { empty: golden.G1, 'two-fish': golden.G2 };
const SIZES = [[960, 600], [2560, 1440]];
const INPUTS = ['key', 'click', 'move'];
// Each a plan for app.main.js, with a name when it is for a picture.
function pictureRuns(mode) {
  const viewer = mode === 'viewer';
  const runs = SIZES.flatMap(([width, height]) => Object.keys(SAVES).map((save) => ({ mode, width, height, save,
    name: `tank-${width}x${height}-${viewer ? 'day' : 'night'}-${save}` })));
  return runs.map((run, i) => ({ ...run, ...(viewer ? { status: i === 0 } : { stage: 'reef', input: INPUTS[i % INPUTS.length] }) }));
}
// The input alone needs no large picture, so these tanks are small.
const inputRuns = (stage) => INPUTS.map((input) => ({ mode: 'screensaver', width: 480, height: 300, save: 'empty', stage, input }));
export const APP_RUNS = [...pictureRuns('viewer'), ...pictureRuns('screensaver'), ...inputRuns('loading'), ...inputRuns('failed')];

const lookout = () => {
  const problems = [];
  return { problems, check: (good, problem) => { if (!good) problems.push(problem); } };
};

// judge(report) -> what is wrong with one picture of reef.page.js, nothing for a good one.
export function judge(report) {
  const { problems, check } = lookout();
  check(report.refused === 'unsupported', `WebGL without a graphics card gave "${report.refused}", not "unsupported"`);
  check(report.fallback === null, `the reef did not come: ${report.fallback} after ${report.times.split(' ').length} frames`);
  if (report.fallback !== null) return problems;
  check(report.near.mean <= MOST.mean && report.near.far <= MOST.far,
    `the picture is not the study's: mean ${report.near.mean.toFixed(2)}, ${(report.near.far * 100).toFixed(2)}% far away`);
  check(report.lost[0] === false && report.lost[1] === 'failed' && report.lost[2] === 0, `after a lost card: ${report.lost}`);
  check(report.open === 0, `${report.open} canvases stay open after a lost card`);
  return problems;
}

// What Status has to say of the look, in this order, while app.main.js's viewer goes through its steps.
const NOTES = [/still loading/, /^$/, /stopped with an error/, /still loading/, /^$/, /still loading/, /^$/];

// judgeApp(report) -> what is wrong with one run of app.main.js, nothing for a good one.
export function judgeApp(report) {
  const { problems, check } = lookout();
  if (report.problem) return [report.problem];
  check(String(report.size) === `${report.width},${report.height}`, `the tank is ${report.size}, not ${report.width},${report.height}`);
  if (report.stage !== 'loading') check(report.fish === report.qualities.length, `${report.fish} fish in the picture, not ${report.qualities.length}`);
  if (report.mode === 'viewer') {
    check(report.notes.length === NOTES.length && NOTES.every((words, i) => words.test(report.notes[i])), `Status said: ${JSON.stringify(report.notes)}`);
    check(String(report.held) === 'true,false,true,false,true', `with the reef, lost, again, closed and shown the page held canvases: ${report.held}`);
  } else {
    check(report.reef === (report.stage === 'reef') && report.lost === (report.stage === 'failed'), `it was not ${report.stage} when the input came`);
    check(report.endedMs <= ENDS_MS, `it took ${report.endedMs} ms to end`);
  }
  return problems;
}

// Runs Electron with nothing of this user's within reach, and returns the lines of JSON it printed, with how it ended.
function run(electron, home, args) {
  fs.rmSync(home, { recursive: true, force: true });
  fs.mkdirSync(home);
  const env = { ...process.env, HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home };
  for (const name of ['DISPLAY', 'WAYLAND_DISPLAY', 'XDG_SESSION_TYPE']) delete env[name];
  const { status, stdout, stderr, error } = spawnSync(electron, ['--ozone-platform=headless', '--no-sandbox', '--disable-background-networking',
    '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', `--user-data-dir=${home}`, ...args],
  { env, cwd: COMPANION, encoding: 'utf8', timeout: LONGEST_MS, killSignal: 'SIGKILL' });
  if (error) throw error;
  return { status, stderr, reports: stdout.split('\n').filter((line) => line.startsWith('{')).map((line) => JSON.parse(line)) };
}

async function checkReef({ electron, out, say }, work, home) {
  const page = path.join(work, 'page');
  await build({ absWorkingDir: COMPANION, entryPoints: [path.join(GRAPHICS, 'reef.page.js')], outdir: page, bundle: true, format: 'iife' });
  fs.copyFileSync(path.join(GRAPHICS, 'reef.html'), path.join(page, 'reef.html'));
  const { status, stderr, reports } = run(electron, home, [path.join(GRAPHICS, 'reef.main.js'), path.join(page, 'reef.html'), out]);
  for (const report of reports) say(JSON.stringify(report));
  const problems = reports.flatMap((report) => judge(report)
    .map((problem) => `${report.width}x${report.height} ${report.night ? 'night' : 'day'}: ${problem}`));
  if (status !== 0 || reports.length !== PICTURES) {
    problems.push(`Electron ended with code ${status} after ${reports.length} of ${PICTURES} pictures\n${stderr}`);
  }
  return problems;
}

async function checkApp({ electron, out, say, runs }, work, home) {
  const app = await buildApp({ outDir: path.join(work, 'app') });
  fs.copyFileSync(path.join(GRAPHICS, 'app.main.js'), path.join(app, 'check.main.js'));
  const about = JSON.parse(fs.readFileSync(path.join(app, 'package.json'), 'utf8'));
  fs.writeFileSync(path.join(app, 'package.json'), JSON.stringify({ ...about, main: 'check.main.js' }));
  const [wow, data] = ['wow', 'data'].map((name) => path.join(work, name));
  const [account, own] = [path.join(wow, 'WTF', 'Account', 'KEEPER', 'SavedVariables'), path.join(data, 'AzerothAquarium')];
  fs.mkdirSync(account, { recursive: true });
  const problems = [];
  for (const { save, name, status: withStatus, ...plan } of runs) {
    fs.writeFileSync(path.join(account, 'AzerothAquarium.lua'), frames.clientFile(SAVES[save].line));
    fs.rmSync(data, { recursive: true, force: true });
    fs.mkdirSync(own, { recursive: true });
    const { width, height } = plan;
    fs.writeFileSync(path.join(own, 'settings.json'), JSON.stringify({ v: 1, wowFolder: wow, borderless: true, look: 'moonbell',
      window: { display: '1', bounds: { 1: { x: 0, y: 0, width, height } } } }));
    const pictures = { ...(name && { picture: path.join(out, `${name}.png`) }), ...(withStatus && { statusPicture: path.join(out, 'status.png') }) };
    const { status, stderr, reports } = run(electron, home,
      [`--ozone-override-screen-size=${width},${height}`, app, JSON.stringify({ ...plan, qualities: SAVES[save].payload.residents.map(({ q }) => q), ...pictures, data })]);
    const what = name ?? `screensaver, ${plan.stage}, ${plan.input}`;
    for (const { data: _, picture, statusPicture, ...report } of reports) {
      say(JSON.stringify(report));
      problems.push(...judgeApp(report).map((problem) => `${what}: ${problem}`));
    }
    if (status !== 0 || reports.length !== 1) problems.push(`${what}: Electron ended with code ${status} and ${reports.length} reports\n${stderr}`);
  }
  return problems;
}

// checkArt({ electron, out, say, runs }) -> the problems of all of it, the pictures being in out. It touches nothing else
// there. runs are the plans for the whole app: all of them, unless a caller wants fewer.
export async function checkArt({ electron, out: folder, say, runs = APP_RUNS }) {
  if (!fs.existsSync(electron)) throw new Error(`${electron} is not there: run npm run smoke once, or give --electron`);
  const out = path.resolve(folder); // the tools below run in folders of their own
  fs.mkdirSync(out, { recursive: true });
  const work = fs.mkdtempSync(path.join(out, 'work-')); // the pages, the app, its saves, and an empty home for Electron
  const home = path.join(work, 'home');
  try {
    return [...await checkReef({ electron, out, say }, work, home), ...await checkApp({ electron, out, say, runs }, work, home)];
  } finally {
    fs.rmSync(work, { recursive: true, force: true });
  }
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const { values } = parseArgs({ options: { electron: { type: 'string' }, out: { type: 'string' } } });
    const electron = path.resolve(values.electron ?? path.join(COMPANION, 'out', 'electron', 'electron'));
    const out = path.resolve(values.out ?? path.join(COMPANION, 'out', 'art'));
    const problems = await checkArt({ electron, out, say: (line) => process.stdout.write(`${line}\n`) });
    for (const problem of problems) process.stderr.write(`check-art: ${problem}\n`);
    process.stdout.write(problems.length === 0 ? `check-art: ok, pictures in ${out}\n` : 'check-art: FAILED\n');
    if (problems.length > 0) process.exitCode = 1;
  } catch (err) {
    process.stderr.write(`check-art: ${err.message}\n`);
    process.exitCode = 1;
  }
}
