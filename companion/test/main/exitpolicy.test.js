'use strict';
// When the running screensaver ends (src/main/exitpolicy.js; asap-plan.md section 3.5): a key, a click, the wheel or a
// touch, a mouse that moved more than 12 px, and input that none of its windows saw, told by the system's idle time. The
// events are Electron's, with the mouse's place on the desktop (main/screensaver.js, onDesktop). Evidence: WSL-verified logic; that Windows sends these
// events to these windows is desktop-verified only by the owner.
const test = require('node:test');
const assert = require('node:assert/strict');
const { createExitPolicy } = require('../../src/main/exitpolicy.js');

const START = 5000000;
const setUp = () => {
  const policy = createExitPolicy({ startedAt: START });
  return {
    input: (type, ms, rest = {}) => policy.sawInput({ type, ...rest }, START + ms),
    move: (x, y, ms = 100) => policy.sawInput({ type: 'mouseMove', x, y }, START + ms),
    idle: (seconds, ms) => policy.sawIdle(seconds, START + ms),
    rest: policy.sawRest,
  };
};

// The readings Windows would give, looked at every 500 ms: whole seconds since the last input, by a clock of its own, which
// may lag by some milliseconds and drift. inputs are times in ms, the first before the start; jitter is small moves that a
// window sees; first is when the first look comes. Returns when the policy ended the screensaver, or null.
function watch({ inputs, until, jitter = [], first = 500, lag = 0, drift = 0, policy = setUp() }) {
  for (let ms = first; ms <= until; ms += 500) {
    for (const at of jitter) if (at > ms - 500 && at <= ms) assert.equal(policy.move(100 + (at % 5), 100, at), false, `a small move at ${at}`);
    const last = Math.max(...inputs.filter((at) => at <= ms), ...jitter.filter((at) => at <= ms));
    if (policy.idle(Math.max(0, Math.floor(((ms - last) * (1 + drift) - lag) / 1000)), ms)) return ms;
  }
  return null;
}

test('a key, a click, the wheel or a touch ends it at once, from the first moment', () => {
  for (const type of ['rawKeyDown', 'keyDown', 'mouseDown', 'mouseWheel', 'touchStart', 'pointerDown']) {
    assert.equal(setUp().input(type, 1), true, type);
    assert.equal(setUp().input(type, 3600000), true, type);
  }
});

test('letting go of what started it does not end it, nor does the mouse entering or leaving a window', () => {
  for (const type of ['keyUp', 'mouseUp', 'mouseEnter', 'mouseLeave', 'touchEnd', 'pointerUp', 'gestureScrollEnd', 'undefined']) {
    assert.equal(setUp().input(type, 100, { x: 900, y: 900 }), false, type);
  }
});

test('a mouse within 12 px of where it first was is jitter, and further than that, any way, ends it', () => {
  for (const [x, y, ends] of [[100, 100, false], [112, 100, false], [88, 100, false], [100, 112, false], [100, 88, false], [108, 108, false],
    [113, 100, true], [87, 100, true], [100, 113, true], [100, 87, true], [109, 109, true]]) {
    const { move } = setUp();
    assert.equal(move(100, 100), false, 'where it lies is no move');
    assert.equal(move(x, y), ends, `${x}, ${y}`);
  }
});

test('the 12 px are from the first position, not the last, so a slow hand ends it too', () => {
  const { move } = setUp();
  const ends = [];
  for (let x = 100; x <= 113; x += 1) ends.push(move(x, 100, x * 10));
  assert.deepEqual(ends.indexOf(true), 13);
});

test('a move without a place, for there was no display, is no start: the 12 px are from the first place that is known', () => {
  const { input, move } = setUp();
  assert.deepEqual([input('mouseMove', 100), move(500, 500), move(512, 500), move(513, 500)], [false, false, false, true]);
});

test('where the desktop says that the mouse lies counts after 2 s without input, unless a window saw the mouse before, and is asked once', () => {
  let asked = 0;
  const place = () => { asked += 1; return { x: 100, y: 100 }; };
  for (const [seconds, ends] of [[0, false], [1, false], [2, true], [60, true]]) {
    const { rest, move } = setUp();
    rest(seconds, place);
    assert.equal(move(145, 100), ends, `${seconds} s of rest`);
  }
  const { rest, move } = setUp();
  move(145, 100);
  asked = 0;
  rest(60, place);
  assert.deepEqual([move(150, 100), asked], [false, 0]);
  const again = setUp();
  again.rest(60, place);
  again.rest(61, place);
  assert.equal(asked, 1);
});

test('input elsewhere, at any moment after the grace, ends it at the next look: the idle time drops', () => {
  for (let at = 2001; at < 5000; at += 37) {
    const ended = watch({ inputs: [-60000, at], until: 10000 });
    assert.ok(ended >= at && ended < at + 500, `input at ${at} ended it at ${ended}`);
  }
});

test('in the first 2 s the idle time says nothing: whatever started it may still be going on', () => {
  for (const readings of [[60, 60, 0], [3, 0, 0], [0, 0, 0]]) {
    const { idle } = setUp();
    readings.forEach((seconds, i) => assert.equal(idle(seconds, 500 + i * 500), false, `${readings} at ${500 + i * 500}`));
    assert.equal(idle(readings[2], 1999), false);
  }
});

test('the click or the mouse that started a preview, before a window could see it, does not end it afterwards', () => {
  for (const first of [500, 407, 93]) {
    for (let last = -1500; last <= 2000; last += 50) {
      assert.equal(watch({ inputs: [-60000, last], until: 20000, first }), null, `last input at ${last}, first look at ${first}`);
    }
  }
});

test('input elsewhere that never pauses ends it too, though the idle time then has nothing to drop from', () => {
  const typing = Array.from({ length: 200 }, (_, i) => -3000 + i * 90);
  const ended = watch({ inputs: typing, until: 10000 });
  assert.ok(ended > 2000 && ended <= 3500, `ended at ${ended}`);
});

test('a small move that one of its windows saw is not input elsewhere, though it resets the idle time all the same', () => {
  for (const at of [2100, 2499, 2500, 2501, 2999, 7250]) assert.equal(watch({ inputs: [-60000], jitter: [at], until: 20000 }), null, `a move at ${at}`);
  assert.equal(watch({ inputs: [-60000], jitter: [4000, 4200, 4400, 4600, 4800, 5000, 5200, 5400, 5600, 5800, 6000], until: 20000 }), null);
  const ended = watch({ inputs: [-60000, 9100], jitter: [4100], until: 20000 });
  assert.equal(ended, 9500, 'real input elsewhere, later, still ends it');
  const soon = watch({ inputs: [-60000, 4600], jitter: [4100], until: 20000 });
  assert.ok(soon > 4600 && soon <= 6000, `and so does input elsewhere half a second later: ${soon}`);
});

test('one key elsewhere in the half second after a small move cannot be told from that move, by whole seconds; the next one ends it', () => {
  assert.equal(watch({ inputs: [-60000, 4300], jitter: [4100], until: 20000 }), null);
  assert.equal(watch({ inputs: [-60000, 4300, 7200], jitter: [4100], until: 20000 }), 7500);
});

test('a small move in the same millisecond as a look, but after it, is still one that a window saw', () => {
  const { move, idle } = setUp();
  assert.equal(idle(60, 2500), false);
  assert.equal(move(100, 100, 2500), false);
  assert.equal(idle(0, 3000), false);
});

test('Windows\' idle clock, which runs in steps and a little behind ours, makes no small move look like input elsewhere', () => {
  for (const lag of [0, 16, 90]) {
    for (let at = 4900; at <= 5100; at += 5) assert.equal(watch({ inputs: [-60000], jitter: [at], until: 20000, lag }), null, `a move at ${at}, ${lag} ms behind`);
  }
});

test('left alone it runs all night, also after a small move, while the two clocks drift apart', () => {
  for (const drift of [-0.0001, 0, 0.0001]) {
    for (const last of [-60000, -60250, -60999, -2000]) {
      for (const jitter of [[], [2600]]) {
        assert.equal(watch({ inputs: [last], jitter, until: 10 * 3600 * 1000, drift }), null, `last input at ${last}, moves at ${jitter}, drift ${drift}`);
      }
    }
  }
});
