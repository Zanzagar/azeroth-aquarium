// The picture check of the desktop tank's look: it draws the Moonbell reef, empty, by day and by night, at the art study's
// size and at 2560x1440, in headless Electron, and compares each picture with what the study's own code (art/moonbell-hd/)
// draws there. It also checks that the look refuses WebGL without a graphics card, and that a lost one gives the 2D tank in
// the same frame. WebGL is drawn by the processor here, so its times say nothing about a real graphics card.
//
// It needs companion/out/electron/ (npm run smoke unpacks it), or --electron with another unpacked Electron. The pictures go
// to companion/out/art/, or to --out.
//
// Usage: node scripts/check-art.mjs [--electron <binary>] [--out <folder>] (Linux only)
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseArgs } from 'node:util';
import { build } from 'esbuild';

const COMPANION = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const GRAPHICS = path.join(COMPANION, 'test', 'graphics');
const LONGEST_MS = 180000;
const PICTURES = 4; // reef.main.js's views
// The most a picture may differ from the study's: the mean over all colours, from 0 to 255, and the share of pixels more
// than 32 away. The port draws at the final size what the study enlarges or shrinks, so the edges differ a little.
const MOST = { mean: 2, far: 0.02 };

// judge(report) -> what is wrong with one picture of reef.page.js, nothing for a good one.
export function judge(report) {
  const problems = [];
  const check = (good, problem) => { if (!good) problems.push(problem); };
  check(report.refused === 'unsupported', `WebGL without a graphics card gave "${report.refused}", not "unsupported"`);
  check(report.fallback === null, `the reef did not come: ${report.fallback} after ${report.times.split(' ').length} frames`);
  if (report.fallback !== null) return problems;
  check(report.near.mean <= MOST.mean && report.near.far <= MOST.far,
    `the picture is not the study's: mean ${report.near.mean.toFixed(2)}, ${(report.near.far * 100).toFixed(2)}% far away`);
  check(report.lost[0] === false && report.lost[1] === 'failed' && report.lost[2] === 0, `after a lost card: ${report.lost}`);
  check(report.open === 0, `${report.open} canvases stay open after a lost card`);
  return problems;
}

// checkArt({ electron, out, say }) -> the problems of all four pictures, which it puts into out. It touches nothing else there.
export async function checkArt({ electron, out, say }) {
  if (!fs.existsSync(electron)) throw new Error(`${electron} is not there: run npm run smoke once, or give --electron`);
  fs.mkdirSync(out, { recursive: true });
  const work = fs.mkdtempSync(path.join(out, 'work-')); // the page, and an empty home for Electron
  const [page, home] = ['page', 'home'].map((name) => path.join(work, name));
  try {
    fs.mkdirSync(home);
    await build({ absWorkingDir: COMPANION, entryPoints: [path.join(GRAPHICS, 'reef.page.js')], outdir: page, bundle: true, format: 'iife' });
    fs.copyFileSync(path.join(GRAPHICS, 'reef.html'), path.join(page, 'reef.html'));
    const env = { ...process.env, HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home };
    for (const name of ['DISPLAY', 'WAYLAND_DISPLAY', 'XDG_SESSION_TYPE']) delete env[name];
    const { status, stdout, stderr, error } = spawnSync(electron, ['--ozone-platform=headless', '--no-sandbox',
      '--disable-background-networking', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
      `--user-data-dir=${home}`, path.join(GRAPHICS, 'reef.main.js'), path.join(page, 'reef.html'), out],
    { env, cwd: COMPANION, encoding: 'utf8', timeout: LONGEST_MS, killSignal: 'SIGKILL' });
    if (error) throw error;
    const reports = stdout.split('\n').filter((line) => line.startsWith('{')).map((line) => JSON.parse(line));
    for (const report of reports) say(JSON.stringify(report));
    const problems = reports.flatMap((report) => judge(report)
      .map((problem) => `${report.width}x${report.height} ${report.night ? 'night' : 'day'}: ${problem}`));
    if (status !== 0 || reports.length !== PICTURES) {
      problems.push(`Electron ended with code ${status} after ${reports.length} of ${PICTURES} pictures\n${stderr}`);
    }
    return problems;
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
