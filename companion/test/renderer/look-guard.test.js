'use strict';
// The guard against slowness (src/renderer/look/guard.js): it says when the frames of a look have come late for some seconds,
// and never because the tank was not drawn for a while. It has no clock of its own: a test gives it the time each frame
// took. Evidence: WSL-verified logic, not a measurement of any graphics card.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const openGuard = async () => (await import(path.resolve(__dirname, '../../src/renderer/look/guard.js'))).createGuard();
const PLUGGED_IN = 1 / 30;
const BATTERY = 1 / 10;
// Frames that took these seconds each, over and over for so many seconds. Returns the seconds until the guard says slow, or
// null when it never does.
function after(guard, frames, seconds, due = PLUGGED_IN) {
  let time = 0;
  for (let i = 0; time < seconds; i++) {
    const passed = frames[i % frames.length];
    time += passed;
    if (guard.isSlow(passed, due)) return time;
  }
  return null;
}
const HOUR = 3600;

test('frames that come on time are never slow, on any display', async () => {
  // 60 Hz; 50, 48 and 40 Hz displays, which have no frame at a thirtieth of a second; and 24 Hz, as some televisions have.
  for (const passed of [1 / 30, 1 / 25, 1 / 24, 1 / 20]) assert.equal(after(await openGuard(), [passed], HOUR), null, `${passed}`);
  assert.equal(after(await openGuard(), [0.1, 0.108], HOUR, BATTERY), null, 'ten a second are all that battery asks for');
});

test('frames that stay late are slow after some seconds: not at once, and not only after a minute', async () => {
  for (const [passed, due] of [[1 / 15, PLUGGED_IN], [0.1, PLUGGED_IN], [0.5, PLUGGED_IN], [0.2, BATTERY], [1, BATTERY]]) {
    const guard = await openGuard();
    const [first, second] = [after(guard, [passed], 60, due), after(guard, [passed], 60, due)];
    assert.ok(first >= 5 && first <= 15, `${passed}: ${first} s`);
    assert.ok(second >= 5 && second <= 15, `${passed}: it starts over, ${second} s`);
  }
  // After an hour on time the PC is awake, and it takes only those seconds.
  const guard = await openGuard();
  assert.equal(after(guard, [1 / 30], HOUR), null);
  const later = after(guard, [0.1], 60);
  assert.ok(later >= 5 && later <= 7, `${later} s`);
  // Most frames late, some not, as when the graphics card is behind.
  const uneven = after(await openGuard(), [1 / 30, 0.2, 1 / 30, 0.15], 60);
  assert.ok(uneven >= 5 && uneven <= 20, `${uneven} s`);
});

test('a frame that takes seconds is slow too, when all of them do', async () => {
  for (const frames of [[3], [20], [1 / 30, 1 / 30, 3]]) {
    const guard = await openGuard();
    let count = 0;
    while (!guard.isSlow(frames[count % frames.length], PLUGGED_IN)) {
      count += 1;
      assert.ok(count < 60, `${frames}: never`);
    }
  }
});

test('a stutter now and then is not slow', async () => {
  assert.equal(after(await openGuard(), [...Array(5).fill(1 / 30), 0.15], HOUR), null);
  assert.equal(after(await openGuard(), [...Array(600).fill(1 / 30), ...Array(30).fill(0.1)], HOUR), null, 'three bad seconds in every 23');
});

test('a sleep is not slow, however long, nor are the seconds in which the PC wakes up', async () => {
  const guard = await openGuard();
  for (const sleep of [8 * HOUR, 30, 3]) {
    assert.equal(after(guard, [1 / 30], 90), null);
    assert.equal(guard.isSlow(sleep, PLUGGED_IN), false);
    assert.equal(after(guard, [0.2], 8), null, `after ${sleep} s of sleep`);
  }
  // Also soon after the start, whose own first seconds do not count either.
  const early = await openGuard();
  assert.equal(after(early, [0.1], 8), null);
  assert.equal(after(early, [1 / 30], 8), null);
  assert.equal(early.isSlow(30, PLUGGED_IN), false);
  assert.equal(after(early, [0.2], 8), null);
  // It sleeps and wakes again and again.
  const often = await openGuard();
  for (let i = 0; i < 100; i++) {
    assert.equal(often.isSlow(HOUR, PLUGGED_IN), false);
    assert.equal(after(often, [1 / 30], 4), null);
  }
});

// Frames that together last so many seconds.
const lasting = (seconds, passed) => Array(Math.round(seconds / passed)).fill(passed);
// How many of these frames the guard needs to say slow, or Infinity.
async function framesUntilSlow(frames) {
  const guard = await openGuard();
  const at = frames.findIndex((passed) => guard.isSlow(passed, PLUGGED_IN));
  return at < 0 ? Infinity : at + 1;
}

test('a sleep never makes a tank slow sooner than it would have been, whatever came before it', async () => {
  // Nobody can tell a short sleep from a stall by the time that passed, so the page hears of a sleep, and then says 0 for its
  // frame (tank.js). More than a minute is a sleep in any case.
  const SLEEPS = [0, 61, HOUR];
  // A stall, ten seconds on time, and frames that are late for almost long enough: the sleep is not the rest of it.
  const almost = [3, ...lasting(10, 1 / 30), ...lasting(4.1, 0.1)];
  for (const sleep of SLEEPS) assert.equal(await framesUntilSlow([...almost, sleep, ...lasting(4, 0.1)]), Infinity, `${sleep} s`);
  // At any moment of tanks that are slow in the end.
  for (const frames of [lasting(30, 0.1), [...lasting(8, 1 / 30), ...lasting(3, 0.2), ...lasting(1, 1 / 30), ...lasting(20, 0.2)], Array(9).fill(3),
    Array(20).fill([3, ...lasting(1, 1 / 30)]).flat(), Array(9).fill([3, ...lasting(2.1, 1 / 30), ...lasting(4.5, 0.5)]).flat()]) {
    const awake = await framesUntilSlow(frames);
    assert.ok(awake < Infinity);
    for (const sleep of SLEEPS) {
      for (let at = 0; at < awake; at++) {
        const asleep = await framesUntilSlow(frames.toSpliced(at, 0, sleep)) - 1; // without the sleep's own frame
        assert.ok(asleep >= awake, `${sleep} s before frame ${at}: slow after ${asleep} frames, not ${awake}`);
      }
    }
  }
});

test('a sleep that nobody told of, with a busy PC after it, does nothing to a tank that is mostly on time, whatever stalls there were', async () => {
  const smooth = lasting(10, 1 / 30);
  const wakes = [...lasting(8, 0.2), ...smooth];
  for (const sleep of [3, 8, 30, 60]) {
    for (const before of [[], [3], [30], [3, ...smooth, 3], [3, ...smooth, 30], [30, ...smooth, 8], [3, 0, ...smooth, 3, 0], Array(6).fill([3, ...smooth]).flat()]) {
      assert.equal(await framesUntilSlow([...before, ...smooth, sleep, ...wakes]), Infinity, `${sleep} s after ${before.length} frames`);
    }
  }
  // Nor when a pause comes between stalls that would be enough without it.
  const stalls = Array(3).fill([30, ...lasting(1, 1 / 30)]).flat();
  assert.ok(await framesUntilSlow([...stalls, 30]) < Infinity);
  assert.equal(await framesUntilSlow([...stalls, 0, ...smooth, 30, ...smooth]), Infinity);
  // Nor does the time lost before a pause belong to the stalls after it, which time on time has made up for.
  const few = Array(3).fill([3, ...lasting(4, 1 / 30)]).flat();
  assert.ok(await framesUntilSlow([...stalls, ...few, 30]) < Infinity);
  assert.equal(await framesUntilSlow([...stalls, 0, ...few, 30, ...smooth]), Infinity);
});

test('a PC whose late frames take more than half of the time is slow, however they and the others follow each other', async () => {
  for (const onTime of [0, 0.5, 1.5, 2.1, 2.5, 5, 8, 20, 50]) {
    for (const stall of [0, 2.1, 3, 6, 7.8, 30, 59]) {
      for (const [late, each] of [[0, 1], [0.8, 0.1], [1, 0.1], [4.5, 0.5], [7, 0.1]]) {
        const frames = [...lasting(onTime, 1 / 30), ...(stall ? [stall] : []), ...lasting(late, each)];
        if (stall + late < onTime + 0.4) continue;
        const seconds = after(await openGuard(), frames, 600);
        assert.ok(seconds !== null, `${onTime} s on time, a stall of ${stall} s and ${late} s of ${each} s each: never`);
      }
    }
  }
  assert.ok(after(await openGuard(), [43, 54, ...lasting(63, 1 / 30)], 1200) !== null, 'two long ones and then a minute on time');
  assert.ok(after(await openGuard(), [59, 59, 59, 59, ...lasting(121, 1 / 30)], 1200) !== null, 'four long ones and then two minutes on time');
  assert.equal(after(await openGuard(), [...lasting(5, 1 / 30), 3], HOUR), null, 'but a stall now and then is not');
  // Exactly half of the time is not most of it, however the seconds add up in a computer.
  assert.equal(after(await openGuard(), [6, ...lasting(6, 0.1)], HOUR, BATTERY), null);
  assert.equal(after(await openGuard(), [...lasting(125, 1 / 30), 59, 59], HOUR), null, 'nor two long ones now and then');
  // Once it has said so it starts over, for the look has made its drawing easier.
  const guard = await openGuard();
  const freezes = [30, ...lasting(5, 1 / 30)];
  const [first, second] = [after(guard, freezes, 600), after(guard, freezes, 600)];
  assert.ok(first > 90 && second > 90, `${first} s and ${second} s`);
  // An evening on time, after one stall, does not make up for what comes later.
  const evening = await openGuard();
  assert.equal(after(evening, [...lasting(300, 1 / 30), 3, ...lasting(HOUR, 1 / 30)], HOUR + 200), null);
  const later = after(evening, freezes, 600);
  assert.ok(later !== null && later < 300, `${later} s`);
});

test('so it is when the time on time comes between a stall and the other late frames, and makes up for the stall alone', async () => {
  for (const stall of [2.1, 3, 6, 30]) {
    for (const [late, each] of [[1.5, 0.1], [2.7, 0.1], [4.5, 0.1], [7.6, 0.2]]) {
      for (const [before, behind] of [[0.1, 0], [0.1, 0.5], [1, 0.4]]) { // seconds on time, more than the stall took, and before the next one
        if (late < before + behind + 0.4) continue; // too close to half of the time
        const seconds = after(await openGuard(), [stall, ...lasting(stall + before, 1 / 30), ...lasting(late, each), ...lasting(behind, 1 / 30)], 3600);
        assert.ok(seconds !== null, `a stall of ${stall} s, ${stall + before} s on time, ${late} s of ${each} s each and ${behind} s on time: never`);
      }
    }
  }
});

test('stalls that time on time has made up for are forgotten, with that time: they do not hide a tank that gets slow later', async () => {
  const fresh = after(await openGuard(), [3], 600);
  assert.ok(fresh !== null && fresh < 30, `${fresh} s`);
  for (const [stall, onTime] of [[3, 60], [3, 3.1], [30, 40], [59, 119]]) {
    const guard = await openGuard();
    for (let i = 0; i < 60; i++) assert.equal(after(guard, [stall, ...lasting(onTime, 1 / 30)], stall + onTime - 0.02), null, `${stall} s and ${onTime} s`);
    assert.equal(after(guard, [3], 600), fresh, `after an hour of ${stall} s and ${onTime} s on time`);
  }
});

test('a loop that stood still, as in a hidden window, starts the count anew', async () => {
  const guard = await openGuard();
  for (let i = 0; i < 50; i++) {
    assert.equal(guard.isSlow(0, PLUGGED_IN), false); // loop.js: the first frame after a pause
    assert.equal(after(guard, [0.1], 8), null);
  }
  assert.ok(after(guard, [0.1], 8) !== null, 'but the count goes on when nothing stood still');
  for (let i = 0; i < 50; i++) {
    assert.equal(guard.isSlow(0, PLUGGED_IN), false);
    assert.equal(after(guard, [3], 9), null, 'nor do stalls add up over it');
  }
  // The same when the look itself was busy, or says nothing of the time.
  for (let i = 0; i < 50; i++) {
    guard.rest();
    assert.equal(after(guard, [0.1], 8), null);
  }
  assert.equal(guard.isSlow(undefined, undefined), false);
  assert.equal(after(guard, [0.1], 8), null);
});
