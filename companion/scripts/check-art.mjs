// The picture check of the desktop tank's look, in headless Electron. WebGL is drawn by the processor here, so its times say
// nothing about a real graphics card.
//   1. The reef alone, by day and by night, at the art study's size and at 2560x1440, each picture compared with what the
//      study's own code (art/moonbell-hd/) draws there. The look also has to refuse WebGL without a graphics card, and a lost
//      one has to give the 2D tank in the same frame.
//   2. Tanks with fish in the same four views, facing one way and the other: two fish, the study's twelve and a new player's.
//      The twelve are compared with the study's, fish for fish, and once caught half way round. Then every fish of the
//      catalogue alone, and one that nobody knows: each has to show.
//      Then one tank across two displays, by day and by night, with a fish on the line between them: the two halves, and both side
//      by side. At a smaller size they are compared with the same tank on one page.
//   3. The whole built app as it is for a player who picked no look, for pictures to look at: an empty save and one with two
//      fish, in the viewer by day and in the screensaver by night, at 960x600 and at 2560x1440. Each has to show the reef,
//      the standard look. In the viewer the reef is lost once, picked again in Status, closed to the tray and shown again. In
//      one more viewer every frame is late, and Status has to say that the PC is too slow. The screensaver has to end at once
//      on a key, a click and a mouse that moves, while the reef is loading, drawn, and after it failed. With a second
//      display, that one has to show the reef too, for a picture of its own, or 2D where only it has no graphics card; then
//      the input goes to that display. The same for one tank across both, which also has to go to 2D on both when one is lost.
//
// It needs companion/out/electron/ (npm run smoke unpacks it), or --electron with another unpacked Electron. The pictures go
// to companion/out/art/, or to --out. It takes about ten minutes, and longer beside other work.
//
// Usage: node scripts/check-art.mjs [--electron <binary>] [--out <folder>] (Linux only)
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { build } from 'esbuild';
import frames from '../test/helpers/frame.js';
import golden from '../test/helpers/golden.js';
import { sceneColors } from '../src/renderer/palette.js';
import { buildApp } from './build-app.mjs';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GRAPHICS = path.join(COMPANION, 'test', 'graphics');
// TUNABLE: once Electron has said nothing for so long, it hangs. A run of the app says something within 300 s (app.main.js), and the
// slowest of reef.main.js's checks took 164 s, with much other work on the computer.
const SILENCE_MS = 330000;
const CHECKS = 12; // reef.main.js's: four views of the reef, the same four with fish, the catalogue, and three of a tank across two displays
// The most a picture may differ from the study's: the mean over all colours, from 0 to 255, and the share of pixels more
// than 32 away. The port draws at the final size what the study enlarges or shrinks, so the edges differ a little.
const MOST = { mean: 2, far: 0.02 };
// The same for each of the study's twelve fish, over the pixels it covers. Ours bends in the shader, and the study's was bent
// before in eight poses, so an edge falls a little beside the study's.
const MOST_FISH = { mean: 3, far: 0.045 };
// TUNABLE: how far the two halves of a tank may be from the same tank on one page. They are drawn alike but for the last digits of
// where a piece is, which moves a smoothed edge by a shade. Measured: a mean of 0.0003, and three pixels in a million far away.
const MOST_JOINED = { mean: 0.1, far: 0.001 };
const LEAST_EDGE = 400; // TUNABLE: pixels of the fish on the line, on each side of it. The small picture has 3445 and 4795
const FISH = 42; // the catalogue's 41, and one that nobody knows
const LEAST_RIM = 100; // pixels of the rim's own colour, around the twelve's one Uncommon fish, but not over it
const LEAST_PIXELS = 400; // that a fish alone in a tank of 480x300 shows
const MOST_OFF = 2; // TUNABLE: how far, from 0 to 255, a colour of the 2D water may be from the gradient's own. It is rounded twice on its way
// The longest the screensaver may take to ask for its end after an input, and until all of it is gone, with the processor busy
// doing the graphics card's work.
const ASKS_MS = 200;
const ENDS_MS = 3000;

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
// Every frame takes three times as long as it should, by the page's own clock, so the look has to give up.
const SLOW_RUN = { mode: 'viewer', width: 480, height: 300, save: 'two-fish', stage: 'slow', frameMs: 100 };
// The tank, and beside it a display that shows the reef without fish, or 2D. With the empty save its text may be on the tank only.
const besideRun = (other, [width, height], save, input) => ({ mode: 'screensaver', width, height, save, stage: 'reef', input, other,
  ...(other === 'reef' && { name: `displays-${width}x${height}` }) });
const DISPLAY_RUNS = [besideRun('reef', SIZES[0], 'two-fish', 'key'), besideRun('reef', SIZES[1], 'empty', 'click'), besideRun('2D', [480, 300], 'two-fish', 'move')];
// One tank across both displays: as it is, and after the tank's display lost its look, which takes both to 2D.
const ONE_TANK_RUNS = [{ ...besideRun('reef', SIZES[0], 'two-fish', 'key'), one: true, name: 'one-tank-960x600' },
  { ...besideRun('2D', [480, 300], 'two-fish', 'click'), one: true, stage: 'failed' }];
export const APP_RUNS = [...pictureRuns('viewer'), SLOW_RUN, ...pictureRuns('screensaver'), ...inputRuns('loading'), ...inputRuns('failed'), ...DISPLAY_RUNS, ...ONE_TANK_RUNS];

const lookout = () => {
  const problems = [];
  return { problems, check: (good, problem) => { if (!good) problems.push(problem); } };
};

function judgeReef(report, { check }) {
  check(report.refused === 'unsupported', `WebGL without a graphics card gave "${report.refused}", not "unsupported"`);
  check(report.fallback === null, `the reef did not come: ${report.fallback} after ${report.times.split(' ').length} frames`);
  if (report.fallback !== null) return;
  check(report.near.mean <= MOST.mean && report.near.far <= MOST.far,
    `the picture is not the study's: mean ${report.near.mean.toFixed(2)}, ${(report.near.far * 100).toFixed(2)}% far away`);
  check(report.lost[0] === false && report.lost[1] === 'failed' && report.lost[2] === 0, `after a lost card: ${report.lost}`);
  check(report.open === 0, `${report.open} canvases stay open after a lost card`);
}
function judgeFish({ near, rim: { shows, without, fish } }, { check }) {
  check(shows >= LEAST_RIM && shows <= fish / 2 && without <= shows / 10,
    `an Uncommon fish of ${fish} pixels has a rim of ${shows}, and ${without} without one`);
  check(near.length === 12, `${near.length} fish compared, not 12`);
  for (const [item, mean, far] of near) {
    check(mean !== null && mean <= MOST_FISH.mean && far <= MOST_FISH.far, `fish ${item} is not the study's: mean ${mean}, ${(far * 100).toFixed(2)}% far away`);
  }
}
function judgeCatalogue({ seen }, { check }) {
  check(seen.length === FISH, `${seen.length} fish, not ${FISH}`);
  for (const [item, pixels] of seen) check(pixels >= LEAST_PIXELS, `item ${item} shows ${pixels} pixels`);
}
function judgePanes({ width, fallbacks, edge, near }, { check }) {
  const isCompared = width < 2560;
  check(fallbacks.length === (isCompared ? 3 : 2) && fallbacks.every((why) => why === null), `a page went to 2D or is missing: ${fallbacks}`);
  check(edge.length === 2 && edge.every((pixels) => pixels >= LEAST_EDGE), `the fish on the edge shows ${edge.join(' and ')} pixels`);
  if (isCompared) check(near, 'the halves were not compared');
  if (near) {
    const { mean, far } = near;
    const isWithin = (value, most) => Number.isFinite(value) && value >= 0 && value <= most; // null, where it was no number
    check(isWithin(mean, MOST_JOINED.mean) && isWithin(far, MOST_JOINED.far), `the halves do not make one picture: mean ${Number(mean).toFixed(2)}, ${(far * 100).toFixed(2)}% far away`);
  }
}
const JUDGES = { reef: judgeReef, fish: judgeFish, catalogue: judgeCatalogue, panes: judgePanes };

// judge(report) -> what is wrong with one check of reef.main.js, nothing for a good one.
export function judge(report) {
  const { problems, check } = lookout();
  JUDGES[report.what](report, { check });
  return problems;
}

// What Status has to say of the look, in this order, while app.main.js's viewer goes through its steps.
const NOTES = [/still loading/, /^$/, /stopped with an error/, /still loading/, /^$/, /still loading/, /^$/];
const SLOW_NOTES = [/still loading/, /^$/, /too slow/];

// Whether a window in 2D shows the water, and not only a colour: rows are what app.main.js found at some heights, from 0 at the top to
// 1, and draw.js's gradient has its own colour at each.
function judgeWater({ rows, isNight, whose }, { check }) {
  const { waterTop, waterBottom } = sceneColors(isNight);
  const [top, bottom] = [waterTop, waterBottom].map((hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16)));
  const isWater = ([at, ...colour]) => top.every((from, k) => Math.abs(colour[k] - (from + (bottom[k] - from) * at)) <= MOST_OFF);
  check(rows?.length === 3 && rows.every(isWater), `${whose} does not show the 2D water: ${JSON.stringify(rows)}`);
}

// What the display beside the tank's showed. Unless it has its part of the same tank, nothing in its picture may be alive, so its
// page has given back the surface that living things are drawn with. So has a page that went to 2D.
function judgeBeside({ one, other, width, height, beside }, { check }) {
  check(beside, 'the other display was not looked at');
  if (!beside) return;
  check(String(beside.size) === `${width},${height}`, `the other display is ${beside.size}, not ${width},${height}`);
  check(beside.reef === (other === 'reef') && beside.water === (other === '2D'), `the other display does not show ${other === 'reef' ? 'the reef' : other}`);
  if (beside.water) judgeWater({ rows: beside.rows, isNight: true, whose: 'the other display' }, { check });
  check(one || other === 'reef' || beside.refused, 'its page never asked for a graphics card, so nothing gave up there');
  check((one && other === 'reef') || !beside.open, 'the other display\'s page still holds a graphics surface');
}

// judgeApp(report) -> what is wrong with one run of app.main.js, nothing for a good one.
export function judgeApp(report) {
  const { problems, check } = lookout();
  if (report.problem) return [report.problem];
  check(String(report.size) === `${report.width},${report.height}`, `the tank is ${report.size}, not ${report.width},${report.height}`);
  if (report.stage !== 'loading') check(report.fish === report.qualities.length, `${report.fish} fish in the picture, not ${report.qualities.length}`);
  const isNight = report.mode === 'screensaver';
  if (!isNight || report.water) judgeWater({ rows: report.rows, isNight, whose: 'the tank' }, { check });
  if (report.mode === 'viewer') {
    const slow = report.stage === 'slow';
    const notes = slow ? SLOW_NOTES : NOTES;
    check(report.notes.length === notes.length && notes.every((words, i) => words.test(report.notes[i])), `Status said: ${JSON.stringify(report.notes)}`);
    // With the reef, then in 2D; and picked again, closed and shown.
    check(String(report.held) === (slow ? 'true,false' : 'true,false,true,false,true'), `the page held canvases: ${report.held}`);
  } else {
    check(report.reef === (report.stage === 'reef') && report.water === (report.stage !== 'reef') && report.lost === (report.stage === 'failed'),
      `it was not ${report.stage} when the input came`);
    const within = (ms, most) => ms >= 0 && ms <= most;
    if (report.other) judgeBeside(report, { check });
    if (report.one) check(report.perDisplay.length === 2 && report.perDisplay.every((count) => count === report.qualities.length / 2), `the displays show ${report.perDisplay.join(' and ')} fish`);
    check(within(report.askedMs, ASKS_MS) && within(report.endedMs, ENDS_MS), `it took ${report.askedMs} ms to ask for its end, and ended after ${report.endedMs}`);
  }
  return problems;
}

// Runs Electron with nothing of this user's within reach, and returns the lines of JSON it printed, with how it ended.
async function run({ electron, silenceMs }, home, args) {
  fs.rmSync(home, { recursive: true, force: true });
  fs.mkdirSync(home);
  const env = { ...process.env, HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home };
  for (const name of ['DISPLAY', 'WAYLAND_DISPLAY', 'XDG_SESSION_TYPE']) delete env[name];
  const child = spawn(electron, ['--ozone-platform=headless', '--no-sandbox', '--disable-background-networking',
    '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', `--user-data-dir=${home}`, ...args],
  { env, cwd: COMPANION, stdio: ['ignore', 'pipe', 'pipe'] });
  let [stdout, stderr, stopped, timer] = ['', '', '', null];
  function waitOn() {
    clearTimeout(timer);
    timer = setTimeout(() => {
      if (child.exitCode === null) stopped = `It was stopped, for it had said nothing for ${silenceMs / 1000} s`;
      child.kill('SIGKILL');
      for (const stream of [child.stdout, child.stderr]) stream.destroy(); // Electron's other processes may hold them open
    }, silenceMs);
  }
  waitOn();
  child.stdout.setEncoding('utf8').on('data', (text) => {
    stdout += text;
    waitOn();
  });
  child.stderr.setEncoding('utf8').on('data', (text) => { stderr += text; });
  const status = await new Promise((resolve, reject) => { child.once('error', reject).once('close', resolve); }).finally(() => clearTimeout(timer));
  const ended = Number(process.hrtime.bigint()) / 1e6; // as app.main.js has it
  const reports = stdout.split('\n').filter((line) => line.startsWith('{')).map((line) => JSON.parse(line));
  return { status, stderr: [stderr, stopped].filter(Boolean).join('\n'), reports, ended };
}

async function checkPictures({ out, say, ...how }, work, home) {
  const page = path.join(work, 'page');
  await build({ absWorkingDir: COMPANION, entryPoints: ['reef.page.js', 'fish.page.js', 'panes.page.js'].map((name) => path.join(GRAPHICS, name)), outdir: page, bundle: true, format: 'iife' });
  fs.copyFileSync(path.join(GRAPHICS, 'reef.html'), path.join(page, 'reef.html'));
  const { status, stderr, reports } = await run(how, home, [path.join(GRAPHICS, 'reef.main.js'), path.join(page, 'reef.html'), out]);
  for (const report of reports) say(JSON.stringify(report));
  const problems = reports.flatMap((report) => judge(report)
    .map((problem) => `${report.what}${report.width ? `, ${report.width}x${report.height} ${report.night ? 'night' : 'day'}` : ''}: ${problem}`));
  if (status !== 0 || reports.length !== CHECKS) {
    problems.push(`Electron ended with code ${status} after ${reports.length} of ${CHECKS} checks\n${stderr}`);
  }
  return problems;
}

async function checkApp({ out, say, runs, ...how }, work, home) {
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
    fs.writeFileSync(path.join(own, 'settings.json'), JSON.stringify({ v: 1, wowFolder: wow, borderless: true, ...(plan.one && { screensaverDisplay: 'all' }),
      window: { display: '1', bounds: { 1: { x: 0, y: 0, width, height } } } }));
    const pictures = { ...(name && { picture: path.join(out, `${name}.png`) }), ...(withStatus && { statusPicture: path.join(out, 'status.png') }),
      ...(name && plan.other && { otherPicture: path.join(out, `${name}-other.png`) }) };
    const { status, stderr, reports, ended } = await run(how, home,
      [`--ozone-override-screen-size=${width},${height}`, app, JSON.stringify({ ...plan, qualities: SAVES[save].payload.residents.map(({ q }) => q), ...pictures, data })]);
    const what = name ?? [plan.mode, plan.stage, plan.input].filter(Boolean).join(', ');
    for (const { data: _, picture, otherPicture, statusPicture, sentAt, ...seen } of reports) {
      const report = { ...seen, ...(sentAt && { endedMs: ended - sentAt }) };
      say(JSON.stringify(report));
      problems.push(...judgeApp(report).map((problem) => `${what}: ${problem}`));
    }
    if (status !== 0 || reports.length !== 1) problems.push(`${what}: Electron ended with code ${status} and ${reports.length} reports\n${stderr}`);
  }
  return problems;
}

// checkArt({ electron, out, say, runs, silenceMs }) -> the problems of all of it, the pictures being in out. It touches nothing else
// there. runs are the plans for the whole app: all of them, unless a caller wants fewer.
export async function checkArt({ electron, out: folder, say, runs = APP_RUNS, silenceMs = SILENCE_MS }) {
  if (!fs.existsSync(electron)) throw new Error(`${electron} is not there: run npm run smoke once, or give --electron`);
  const out = path.resolve(folder); // the tools below run in folders of their own
  fs.mkdirSync(out, { recursive: true });
  const work = fs.mkdtempSync(path.join(out, 'work-')); // the pages, the app, its saves, and an empty home for Electron
  const home = path.join(work, 'home');
  try {
    return [...await checkPictures({ electron, silenceMs, out, say }, work, home), ...await checkApp({ electron, silenceMs, out, say, runs }, work, home)];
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
