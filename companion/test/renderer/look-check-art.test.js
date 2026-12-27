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
const GOOD = { what: 'reef', width: 2560, height: 1440, night: false, refused: 'unsupported', times: '7 23 12', fallback: null,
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

test('the fish and the catalogue are judged too', async () => {
  const { judge } = await load();
  const near = Array.from({ length: 12 }, (_, i) => [6000 + i, 1.4, 0.02]);
  const fish = { what: 'fish', width: 1340, height: 650, night: true, near, rim: { shows: 900, without: 4, fish: 6000 } };
  const seen = Array.from({ length: 42 }, (_, i) => [6000 + i, 900]);
  for (const [good, wrong] of [[fish, [[{ near: near.with(3, [6003, 3.1, 0.02]) }, /fish 6003 is not the study's: mean 3.1, 2.00% far away/],
    [{ near: near.with(11, [6011, 1.4, 0.05]) }, /fish 6011 is not the study's: mean 1.4, 5.00% far away/],
    [{ near: near.with(0, [6000, null, null]) }, /fish 6000 is not the study's/], [{ near: near.slice(1) }, /11 fish compared, not 12/],
    [{ rim: { ...fish.rim, shows: 40 } }, /an Uncommon fish of 6000 pixels has a rim of 40, and 4 without one/],
    [{ rim: { ...fish.rim, without: 890 } }, /a rim of 900, and 890 without one/], [{ rim: { ...fish.rim, shows: 5900 } }, /a rim of 5900/]]],
  [{ what: 'catalogue', seen }, [[{ seen: seen.with(7, [6007, 12]) }, /item 6007 shows 12 pixels/], [{ seen: seen.slice(1) }, /41 fish, not 42/]]]]) {
    assert.deepEqual(judge(good), []);
    for (const [change, message] of wrong) {
      const problems = judge({ ...good, ...change });
      assert.equal(problems.length, 1, `${problems}`);
      assert.match(problems[0], message);
    }
  }
});

test('one tank across two displays is judged by its join: the two halves are the picture that one page of both would show', async () => {
  const { judge } = await load();
  const good = { what: 'panes', width: 1280, height: 720, night: false, fallbacks: [null, null, null], edge: [3000, 2800], near: { mean: 0.02, far: 0.0001 } };
  const large = { ...good, width: 2560, height: 1440, night: true, fallbacks: [null, null], near: undefined }; // a picture to look at
  for (const fine of [good, large]) assert.deepEqual(judge(fine), []);
  for (const [report, message] of [[{ ...good, near: { mean: 0.4, far: 0.0001 } }, /do not make one picture: mean 0.40, 0.01% far away/], [{ ...good, near: { mean: 0.02, far: 0.01 } }, /do not make one picture/],
    [{ ...good, near: undefined }, /were not compared/], [{ ...good, near: null }, /were not compared/], ...[[null, null], [0.02, null], [null, 0], [-1, 0]].map(([mean, far]) => [{ ...good, near: { mean, far } }, /do not make one picture/]),
    [{ ...good, fallbacks: [] }, /a page went to 2D or is missing/], [{ ...large, fallbacks: [null] }, /is missing/], [{ ...large, edge: [] }, /shows  pixels/], [{ ...large, fallbacks: [null, 'failed'] }, /a page went to 2D or is missing: ,failed/], [{ ...large, edge: [3000, 0] }, /the fish on the edge shows 3000 and 0 pixels/]]) {
    const problems = judge(report);
    assert.equal(problems.length, 1, `${problems}`);
    assert.match(problems[0], message);
  }
});

// As a good run of the viewer and one of the screensaver print them.
const VIEWER = { mode: 'viewer', width: 960, height: 600, size: [960, 600], qualities: [1, 2], fish: 2, held: [true, false, true, false, true],
  notes: ['The reef is still loading.', '', 'The reef stopped with an error.', 'The reef is still loading.', '', 'The reef is still loading.', ''] };
const SLOW = { ...VIEWER, stage: 'slow', held: [true, false], notes: ['The reef is still loading.', '', 'This PC is too slow for the reef.'] };
const SAVER = { mode: 'screensaver', width: 480, height: 300, size: [480, 300], qualities: [], fish: 0, stage: 'reef', input: 'key', reef: true, water: false, lost: false, askedMs: 12, endedMs: 800 };
const BESIDE = { ...SAVER, qualities: [1, 2], fish: 2, other: 'reef', beside: { size: [480, 300], reef: true, water: false, refused: false, open: false } };
const ALONE = { ...BESIDE, other: '2D', beside: { ...BESIDE.beside, reef: false, water: true, refused: true } };
// One tank across both displays, and the same after the look of one of them was lost.
const ONE = { ...BESIDE, one: true, perDisplay: [1, 1], beside: { ...BESIDE.beside, open: true } };
const ONE_LOST = { ...SAVER, qualities: [1, 2], fish: 2, one: true, perDisplay: [1, 1], stage: 'failed', reef: false, water: true, lost: true, other: '2D', beside: { ...BESIDE.beside, reef: false, water: true } };

test('a good run of the app passes, and every way it can be wrong is a problem of its own', async () => {
  const { judgeApp } = await load();
  for (const good of [VIEWER, SLOW, SAVER, { ...SAVER, stage: 'loading', reef: false, water: true }, { ...SAVER, stage: 'failed', reef: false, water: true, lost: true }, BESIDE, ALONE, ONE, ONE_LOST]) assert.deepEqual(judgeApp(good), []);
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
    [{ ...SAVER, stage: 'loading', reef: false, water: false }, /not loading when/],
    [{ ...SAVER, stage: 'failed', reef: false, water: true }, /not failed when/],
    [{ ...SAVER, stage: 'failed', reef: false, water: false, lost: true }, /not failed when/], // nothing at all on the canvas
    [{ ...SAVER, askedMs: 201 }, /201 ms to ask for its end, and ended after 800/],
    [{ ...SAVER, askedMs: undefined }, /undefined ms to ask/],
    [{ ...SAVER, endedMs: 3001 }, /ended after 3001/],
    [{ ...SAVER, endedMs: undefined }, /ended after undefined/],
    [{ ...SAVER, askedMs: -6640 }, /-6640 ms to ask/], // measured by a clock that was set back: nobody knows how long it took
    [{ ...SAVER, endedMs: -5113 }, /ended after -5113/],
    [{ ...BESIDE, beside: undefined }, /the other display was not looked at/],
    [{ ...BESIDE, beside: { ...BESIDE.beside, size: [1, 1] } }, /the other display is 1,1, not 480,300/],
    [{ ...BESIDE, beside: { ...ALONE.beside, refused: false } }, /the other display does not show the reef/],
    [{ ...ALONE, beside: { ...BESIDE.beside, refused: true } }, /the other display does not show 2D/],
    [{ ...ALONE, beside: { ...ALONE.beside, refused: false } }, /its page never asked for a graphics card/], // 2D, as every page starts
    [{ ...BESIDE, beside: { ...BESIDE.beside, reef: false } }, /the other display does not show the reef/], // nothing at all on the canvas
    [{ ...ALONE, beside: { ...ALONE.beside, water: false } }, /the other display does not show 2D/],
    [{ ...BESIDE, beside: { ...BESIDE.beside, open: true } }, /the other display's page still holds a graphics surface/],
    [{ ...ONE, beside: { ...ONE.beside, reef: false, water: true } }, /the other display does not show the reef/],
    [{ ...ONE, fish: 1 }, /1 fish in the picture, not 2/],
    [{ ...ONE, perDisplay: [] }, /the displays show  fish/],
    [{ ...ONE, perDisplay: [2, 0] }, /the displays show 2 and 0 fish/], // nothing of the tank came to the other page
    [{ ...ONE_LOST, beside: { ...ONE.beside, open: false } }, /the other display does not show 2D/],
    [{ ...ONE_LOST, perDisplay: [1, 0] }, /the displays show 1 and 0 fish/],
    [{ ...ONE_LOST, beside: { ...ONE_LOST.beside, open: true } }, /still holds a graphics surface/],
    [{ ...SLOW, notes: SLOW.notes.with(2, 'The reef stopped with an error.') }, /Status said/],
    [{ ...SLOW, notes: SLOW.notes.slice(0, 2) }, /Status said/],
    [{ ...SLOW, held: [true, true] }, /held canvases/],
  ];
  for (const [report, message] of wrong) {
    const problems = judgeApp(report);
    assert.equal(problems.length, 1, `${message}: ${problems}`);
    assert.match(problems[0], message);
  }
});

test('the whole app is run with both saves, by day and by night at both sizes, on every input at every stage, and with a second display', async () => {
  const { APP_RUNS } = await load();
  const named = APP_RUNS.filter(({ name }) => name);
  assert.deepEqual(named.map(({ name }) => name).toSorted(), ['960x600', '2560x1440'].flatMap((size) => ['day', 'night']
    .flatMap((light) => ['empty', 'two-fish'].map((save) => `tank-${size}-${light}-${save}`)).concat(`displays-${size}`)).concat('one-tank-960x600').toSorted());
  const beside = APP_RUNS.filter(({ other, one }) => other && !one);
  assert.deepEqual(APP_RUNS.filter(({ one }) => one).map(({ mode, stage, width, save, other, input }) => [mode, stage, width, save, other, input]),
    [['screensaver', 'reef', 960, 'two-fish', 'reef', 'key'], ['screensaver', 'failed', 480, 'two-fish', '2D', 'click']], 'one tank across both, drawn and lost');
  assert.deepEqual(beside.map(({ mode, stage, width, save, other }) => [mode, stage, width, save, other]), [['screensaver', 'reef', 960, 'two-fish', 'reef'],
    ['screensaver', 'reef', 2560, 'empty', 'reef'], ['screensaver', 'reef', 480, 'two-fish', '2D']]);
  assert.deepEqual(beside.map(({ input }) => input).toSorted(), ['click', 'key', 'move'], 'each input goes to the other display once');
  const inputs = new Set(APP_RUNS.filter(({ mode }) => mode === 'screensaver').map(({ stage, input }) => `${stage} ${input}`));
  assert.deepEqual(APP_RUNS.filter(({ mode, stage }) => mode === 'viewer' && stage).map(({ save, stage }) => [save, stage]), [['two-fish', 'slow']]);
  assert.deepEqual([...inputs].toSorted(), ['loading', 'reef', 'failed'].flatMap((stage) => ['key', 'click', 'move'].map((input) => `${stage} ${input}`)).toSorted());
});

test('the app on a real Electron finds every call that it makes of the display, the power and the tray in the check\'s stand-ins', () => {
  const read = (...file) => fs.readFileSync(path.resolve(__dirname, '../..', ...file), 'utf8');
  const main = path.resolve(__dirname, '../../src/main');
  const app = fs.readdirSync(main).filter((file) => file.endsWith('.js') && file !== 'smoke.js').map((file) => fs.readFileSync(path.join(main, file), 'utf8')).join('\n');
  const check = read('test', 'graphics', 'app.main.js');
  for (const [name, least] of [['screen', 5], ['powerMonitor', 3], ['tray', 3]]) {
    const asked = new Set([...app.matchAll(new RegExp(`\\b${name}\\.(\\w+)\\(`, 'g'))].map(([, call]) => call));
    const [, given] = new RegExp(`\\n  ${name === 'tray' ? 'Tray: class ' : `${name}: `}\\{((?:.|\\n(?!  \\w))*)`).exec(check);
    assert.ok(asked.size >= least, `${name}: ${[...asked]}`);
    for (const call of asked) assert.match(given, new RegExp(`\\b${call}(\\(|:)`), `${name}.${call}`);
  }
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
    assert.match(problems.join(), /after 0 of 12 checks/, folder);
    assert.match(problems.join(), /tank-960x600-day-empty: Electron ended with code/, folder);
    assert.deepEqual(fs.readdirSync(out, { recursive: true }).sort(), ['home', path.join('home', 'keep.txt'), 'page', path.join('page', 'keep.txt')], folder);
  }
});

test('an Electron that hangs is stopped once it has said nothing for too long, and one that is only slow is not', async (t) => {
  const { APP_RUNS, checkArt } = await load();
  const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'look-check-hangs-'));
  t.after(() => fs.rmSync(folder, { recursive: true, force: true }));
  // Three words with a pause after each, all in all far longer than the limit, and then the end, or silence. A helper of its own
  // lives on for a while and holds on to its output, as Electron's do.
  const electron = path.join(folder, 'electron');
  fs.writeFileSync(electron, `#!${process.execPath}
    require('node:child_process').spawn(process.execPath, ['-e', 'setTimeout(() => {}, 25000)'], { stdio: 'inherit' }).unref();
    setTimeout(() => process.exit(9), 25000); // whatever the check does
    let words = 0;
    setInterval(() => {
      if (words < 3) console.log(JSON.stringify({ what: 'catalogue', seen: [], mode: 'viewer', size: [], notes: [], qualities: [], word: words++ }));
      else if (!process.argv.some((arg) => arg.endsWith('reef.main.js'))) process.exit(3);
    }, 500);
  `, { mode: 0o755 });
  const said = [];
  const began = performance.now();
  const problems = await checkArt({ electron, out: folder, say: (line) => said.push(JSON.parse(line).word), runs: APP_RUNS.slice(0, 1), silenceMs: 1200 });
  assert.deepEqual(said, [0, 1, 2, 0, 1, 2], 'what it said before still counts');
  assert.match(problems.join('\n'), /Electron ended with code null after 3 of 12 checks\nIt was stopped, for it had said nothing for 1.2 s/);
  assert.match(problems.at(-1), /^tank-960x600-day-empty: Electron ended with code 3 and 3 reports\n$/, 'also when a helper of it stays');
  assert.ok(performance.now() - began < 25000);
});
