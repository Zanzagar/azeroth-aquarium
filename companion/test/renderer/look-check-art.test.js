'use strict';
// The judges of the look's picture check (scripts/check-art.mjs): they must fail for each thing that can be wrong with a
// picture or with a run of the app. The pictures themselves need Electron, so the suite does not draw them. Evidence: WSL-verified logic.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const load = () => import(path.resolve(__dirname, '../../scripts/check-art.mjs'));

// As a good run printed it on 2026-12-25.
const GOOD = { width: 2560, height: 1440, night: false, refused: 'unsupported', times: '7 23 12', fallback: null,
  near: { mean: 1.51, far: 0.0102 }, lost: [false, 'failed', 0], open: 0 };

test('a good picture passes', async () => {
  const { judge } = await load();
  assert.deepEqual(judge(GOOD), []);
});

test('every way a picture can be wrong is a problem of its own', async () => {
  const { judge } = await load();
  const wrong = {
    'software WebGL let through': [{ refused: 'loading' }, /not "unsupported"/],
    'a reef that never came': [{ fallback: 'failed', near: undefined, lost: undefined, open: undefined }, /did not come: failed after 3 frames/],
    'other colours': [{ near: { mean: 2.1, far: 0.01 } }, /not the study's/],
    'something missing': [{ near: { mean: 1.5, far: 0.021 } }, /not the study's/],
    'the look still drawing after its card is lost': [{ lost: [true, 'failed', 0] }, /lost card/],
    'a loss that counts as loading': [{ lost: [false, 'loading', 0] }, /lost card/],
    'half a reef behind the 2D tank': [{ lost: [false, 'failed', 0.4] }, /lost card/],
    'a canvas left open': [{ open: 1 }, /1 canvases stay open/],
  };
  for (const [what, [change, message]] of Object.entries(wrong)) {
    const problems = judge({ ...GOOD, ...change });
    assert.equal(problems.length, 1, `${what}: ${problems}`);
    assert.match(problems[0], message, what);
  }
});

// As a good run of the viewer and one of the screensaver print them.
const VIEWER = { mode: 'viewer', width: 960, height: 600, size: [960, 600], qualities: [1, 2], fish: 2, held: [true, false, true, false, true],
  notes: ['The reef is still loading.', '', 'The reef stopped with an error.', 'The reef is still loading.', '', 'The reef is still loading.', ''] };
const SAVER = { mode: 'screensaver', width: 480, height: 300, size: [480, 300], qualities: [], fish: 0, stage: 'reef', input: 'key', reef: true, lost: false, endedMs: 12 };

test('a good run of the app passes, and every way it can be wrong is a problem of its own', async () => {
  const { judgeApp } = await load();
  for (const good of [VIEWER, SAVER, { ...SAVER, stage: 'loading', reef: false }, { ...SAVER, stage: 'failed', reef: false, lost: true }]) assert.deepEqual(judgeApp(good), []);
  const wrong = [
    [{ ...VIEWER, problem: 'it took too long' }, /^it took too long$/],
    [{ ...VIEWER, size: [1, 1] }, /the tank is 1,1, not 960,600/],
    [{ ...VIEWER, fish: 0 }, /0 fish in the picture, not 2/],
    [{ ...VIEWER, notes: VIEWER.notes.slice(1) }, /Status said/],
    [{ ...VIEWER, notes: [...VIEWER.notes, 'The reef is still loading.'] }, /Status said/],
    [{ ...VIEWER, notes: VIEWER.notes.with(2, 'The reef is still loading.') }, /Status said/],
    [{ ...VIEWER, held: [true, false, true, true, true] }, /held canvases/],
    [{ ...SAVER, reef: false }, /not reef when the input came/],
    [{ ...SAVER, stage: 'loading' }, /not loading when/],
    [{ ...SAVER, stage: 'failed', reef: false }, /not failed when/],
    [{ ...SAVER, endedMs: 1001 }, /1001 ms to end/],
    [{ ...SAVER, endedMs: undefined }, /undefined ms to end/],
  ];
  for (const [report, message] of wrong) {
    const problems = judgeApp(report);
    assert.equal(problems.length, 1, `${message}: ${problems}`);
    assert.match(problems[0], message);
  }
});

test('the whole app is run with both saves, by day and by night at both sizes, and on every input at every stage', async () => {
  const { APP_RUNS } = await load();
  const named = APP_RUNS.filter(({ name }) => name);
  assert.deepEqual(named.map(({ name }) => name).toSorted(), ['960x600', '2560x1440'].flatMap((size) => ['day', 'night']
    .flatMap((light) => ['empty', 'two-fish'].map((save) => `tank-${size}-${light}-${save}`))).toSorted());
  const inputs = new Set(APP_RUNS.filter(({ mode }) => mode === 'screensaver').map(({ stage, input }) => `${stage} ${input}`));
  assert.deepEqual([...inputs].toSorted(), ['loading', 'reef', 'failed'].flatMap((stage) => ['key', 'click', 'move'].map((input) => `${stage} ${input}`)).toSorted());
});

test('a run keeps whatever else is in the pictures\' folder, and takes its own work away also when it fails', async (t) => {
  const { APP_RUNS, checkArt } = await load();
  const out = fs.mkdtempSync(path.join(os.tmpdir(), 'look-check-art-'));
  t.after(() => fs.rmSync(out, { recursive: true, force: true }));
  for (const name of ['home', 'page']) {
    fs.mkdirSync(path.join(out, name));
    fs.writeFileSync(path.join(out, name, 'keep.txt'), 'mine');
  }
  // Node in Electron's place refuses Electron's options, so no picture comes.
  // The folder may be given as seen from where the caller is, which need not be companion/.
  const from = process.cwd();
  t.after(() => process.chdir(from));
  process.chdir(os.tmpdir());
  for (const folder of [out, path.relative(process.cwd(), out)]) {
    const problems = await checkArt({ electron: process.execPath, out: folder, say() {}, runs: APP_RUNS.slice(0, 1) });
    assert.match(problems.join(), /after 0 of 4 pictures/, folder);
    assert.match(problems.join(), /tank-960x600-day-empty: Electron ended with code/, folder);
    assert.deepEqual(fs.readdirSync(out, { recursive: true }).sort(), ['home', path.join('home', 'keep.txt'), 'page', path.join('page', 'keep.txt')], folder);
  }
});
