'use strict';
// The page's frame loop (src/renderer/loop.js): at most 30 frames a second (K401, desktop-companion.md's constants
// table; asap-plan.md section 3.5), and nothing at all while the page is hidden. The display's frame callbacks and the
// page's visibility are simulated. Evidence: WSL-verified logic; real frame rates are desktop-measured (section 3.8).
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const loadLoop = () => import(path.resolve(__dirname, '..', '..', 'src', 'renderer', 'loop.js'));

// A simulated display: frame callbacks at `hz`, with an optional jitter pattern in milliseconds.
function display({ hz, jitter = [0] }) {
  let pending = new Map();
  let nextId = 1;
  let hidden = false;
  let tick = 0;
  return {
    requestFrame(cb) { const id = nextId++; pending.set(id, cb); return id; },
    cancelFrame(id) { pending.delete(id); },
    isHidden: () => hidden,
    setHidden(h) { hidden = h; },
    pendingCount: () => pending.size,
    // Lets `ms` milliseconds pass with no frame callback at all (a busy main thread).
    stall(ms) { tick += Math.round((ms * hz) / 1000); },
    // Runs the display for `ms` milliseconds of frames.
    run(ms) {
      const frames = Math.round((ms * hz) / 1000);
      for (let i = 0; i < frames; i += 1) {
        tick += 1;
        const t = (tick * 1000) / hz + jitter[tick % jitter.length];
        const due = pending;
        pending = new Map();
        for (const cb of due.values()) cb(t);
      }
    },
  };
}

async function looped(d, fps) {
  const { createLoop } = await loadLoop();
  const frames = [];
  const loop = createLoop({ fps, requestFrame: d.requestFrame, cancelFrame: d.cancelFrame, isHidden: d.isHidden,
    frame: (dt) => frames.push(dt) });
  return { loop, frames };
}

test('on a 60 Hz display it draws 30 frames a second, each step about 1/30 s', async () => {
  const d = display({ hz: 60, jitter: [0, 0.4, -0.3, 0.2] });
  const { loop, frames } = await looped(d, 30);
  loop.start();
  d.run(10000);
  assert.ok(frames.length >= 295 && frames.length <= 301, `${frames.length} frames in 10 s`);
  assert.equal(frames[0], 0, 'the first frame steps nothing');
  for (const dt of frames.slice(1)) assert.ok(Math.abs(dt - 1 / 30) < 0.002, `a step of ${dt} s`);
});

test('each frame hears how long the last one should have been on the screen, at the rate that it was timed with', async () => {
  const { createLoop } = await loadLoop();
  const d = display({ hz: 60 });
  const seen = [];
  const loop = createLoop({ fps: 30, requestFrame: d.requestFrame, cancelFrame: d.cancelFrame, isHidden: d.isHidden, frame: (dt, passed, due) => seen.push(due) });
  loop.start();
  d.run(200);
  assert.deepEqual(new Set(seen), new Set([1 / 30]));
  for (const [fps, before] of [[10, 30], [30, 10]]) {
    loop.setFps(fps);
    seen.length = 0;
    d.run(1000);
    assert.deepEqual([seen[0], new Set(seen.slice(1))], [1 / before, new Set([1 / fps])], 'the frame that was on its way kept its own time');
  }
});

test('on faster displays it still draws at most 30 frames a second', async () => {
  // 62 and 93 Hz: two and three of their frames fall just inside the jitter allowance (Codex review pass 1).
  for (const hz of [62, 75, 93, 100, 120, 144, 165, 240]) {
    const d = display({ hz });
    const { loop, frames } = await looped(d, 30);
    loop.start();
    d.run(60000);
    assert.ok(frames.length <= 1801, `${hz} Hz: ${frames.length} frames in 60 s`);
    assert.ok(frames.length >= 1440, `${hz} Hz: only ${frames.length} frames in 60 s`);
  }
});

test('a frame hears how long it really has been too, however far a step may go', async () => {
  const { createLoop } = await loadLoop();
  const d = display({ hz: 60 });
  const frames = [];
  const loop = createLoop({ requestFrame: d.requestFrame, cancelFrame: d.cancelFrame, isHidden: d.isHidden, frame: (dt, passed) => frames.push([dt, passed]) });
  loop.start();
  d.run(17);
  d.stall(2000);
  d.run(17);
  assert.deepEqual(frames[0], [0, 0]);
  assert.equal(frames[1][0], 0.25);
  assert.ok(Math.abs(frames[1][1] - 2) < 0.05, `${frames[1][1]} s`);
  d.setHidden(true);
  loop.visibilityChanged();
  d.stall(60000);
  d.setHidden(false);
  loop.visibilityChanged();
  d.run(17);
  assert.deepEqual(frames[2], [0, 0], 'the time it was hidden does not count');
});

test('the frame rate can be lower, such as 10 frames a second on battery (asap-plan.md section 3.5)', async () => {
  const d = display({ hz: 60 });
  const { loop, frames } = await looped(d, 10);
  loop.start();
  d.run(10000);
  assert.ok(frames.length >= 98 && frames.length <= 101, `${frames.length} frames in 10 s`);
});

test('the rate can change while it runs, as when the plug is pulled: 30 frames a second, then 10, then 30 again', async () => {
  const d = display({ hz: 60 });
  const { loop, frames } = await looped(d, 30);
  loop.start();
  d.run(10000);
  const plugged = frames.length;
  loop.setFps(10);
  d.run(10000);
  const battery = frames.length - plugged;
  loop.setFps(30);
  d.run(10000);
  const again = frames.length - plugged - battery;
  assert.ok(plugged >= 295 && plugged <= 301, `${plugged} frames in 10 s`);
  assert.ok(battery >= 99 && battery <= 102, `${battery} frames in 10 s on battery`);
  assert.ok(again >= 297 && again <= 301, `${again} frames in 10 s, plugged in again`);
  const total = frames.reduce((sum, dt) => sum + dt, 0);
  assert.ok(Math.abs(total - 30) < 0.2, `the fish swam ${total} s in 30 s, whatever the rate`);
});

test('main tells the page when the PC is on battery, and only then are there fewer frames', async () => {
  const { fpsFor } = await loadLoop();
  assert.equal(fpsFor({ state: 'ok', battery: false }), 30);
  assert.equal(fpsFor({ state: 'ok', battery: true }), 10);
  for (const status of [null, undefined, {}, { state: null }]) assert.equal(fpsFor(status), 30, JSON.stringify(status));
});

test('a long stall steps at most a quarter of a second, as Sim/Motion caps it', async () => {
  const d = display({ hz: 60 });
  const { loop, frames } = await looped(d, 30);
  loop.start();
  d.run(500);
  d.stall(2000);
  d.run(500);
  assert.ok(Math.max(...frames) <= 0.25, `a step of ${Math.max(...frames)} s`);
  assert.ok(frames.includes(0.25), 'the first frame after the stall steps the quarter second');
  // 15 frames in each half second, before and after: no burst of frames to catch up after the stall.
  assert.ok(frames.length >= 29 && frames.length <= 31, `${frames.length} frames`);
});

test('while the page is hidden nothing is drawn or scheduled, and it starts again when shown', async () => {
  const d = display({ hz: 60 });
  const { loop, frames } = await looped(d, 30);
  loop.start();
  d.run(1000);
  const shown = frames.length;
  d.setHidden(true);
  loop.visibilityChanged();
  assert.equal(d.pendingCount(), 0, 'no frame is left scheduled while hidden');
  d.run(5000);
  assert.equal(frames.length, shown, 'no frame drawn while hidden');
  d.setHidden(false);
  loop.visibilityChanged();
  d.run(1000);
  assert.ok(frames.length - shown >= 29 && frames.length - shown <= 31, `${frames.length - shown} frames after showing`);
  assert.equal(frames[shown], 0, 'the first frame after showing steps nothing, so no fish jumps');
});

test('a page hidden without a visibility event stops at the next frame callback', async () => {
  const d = display({ hz: 60 });
  const { loop, frames } = await looped(d, 30);
  loop.start();
  d.run(500);
  const shown = frames.length;
  d.setHidden(true);
  d.run(2000);
  assert.ok(frames.length <= shown, 'drew while hidden');
  assert.equal(d.pendingCount(), 0, 'kept scheduling while hidden');
});

test('stop ends the loop, and starting a hidden page waits until it is shown', async () => {
  const d = display({ hz: 60 });
  const { loop, frames } = await looped(d, 30);
  d.setHidden(true);
  loop.start();
  assert.equal(d.pendingCount(), 0);
  d.setHidden(false);
  loop.visibilityChanged();
  d.run(1000);
  assert.ok(frames.length >= 29);
  loop.stop();
  assert.equal(d.pendingCount(), 0);
  const stopped = frames.length;
  d.run(1000);
  loop.visibilityChanged();
  d.run(1000);
  assert.equal(frames.length, stopped);
});

test('a frame that throws does not stop the loop: the next frame is already scheduled', async () => {
  const d = display({ hz: 60 });
  const { createLoop } = await loadLoop();
  let calls = 0;
  const loop = createLoop({ fps: 30, requestFrame: d.requestFrame, cancelFrame: d.cancelFrame, isHidden: d.isHidden,
    frame: () => { calls += 1; if (calls === 3) throw new Error('one bad frame'); } });
  loop.start();
  assert.throws(() => d.run(1000), /one bad frame/);
  assert.equal(d.pendingCount(), 1, 'the loop scheduled its next frame before drawing this one');
  d.run(1000);
  assert.ok(calls >= 30, `${calls} frames`);
});
