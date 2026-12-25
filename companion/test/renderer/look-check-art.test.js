'use strict';
// The judge of the reef's picture check (scripts/check-art.mjs): it must fail for each thing that can be wrong with a
// picture. The pictures themselves need Electron, so the suite does not draw them. Evidence: WSL-verified logic.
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

test('a run keeps whatever else is in the pictures\' folder, and takes its own work away also when it fails', async (t) => {
  const { checkArt } = await load();
  const out = fs.mkdtempSync(path.join(os.tmpdir(), 'look-check-art-'));
  t.after(() => fs.rmSync(out, { recursive: true, force: true }));
  for (const name of ['home', 'page']) {
    fs.mkdirSync(path.join(out, name));
    fs.writeFileSync(path.join(out, name, 'keep.txt'), 'mine');
  }
  // Node in Electron's place refuses Electron's options, so no picture comes.
  const problems = await checkArt({ electron: process.execPath, out, say() {} });
  assert.match(problems.join(), /after 0 of 4 pictures/);
  assert.deepEqual(fs.readdirSync(out, { recursive: true }).sort(), ['home', path.join('home', 'keep.txt'), 'page', path.join('page', 'keep.txt')]);
});
