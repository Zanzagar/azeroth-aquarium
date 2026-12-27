'use strict';
// When the running screensaver ends (asap-plan.md section 3.5; screensaver-tech.md section 2.2): on a key, a click, the
// wheel or a touch in any of its windows, on a mouse that moved more than 12 px from where it lay when they were shown, and
// on input elsewhere. Pure: the caller passes the time, the input events its windows get, and the system's idle time.
//
// Input elsewhere is what no window of ours saw, such as a key typed into a program that kept the focus. Only the
// system's idle time tells of it, and that also starts again for a small move that our windows did see, and rightly let
// pass. So it counts only when nothing they saw explains it. Electron gives whole seconds, so a key very close to a small move
// can look like the move itself.
const GRACE_MS = 2000; // the idle time says nothing before this: the click that started a preview may be that young
const LOOK_MS = 500; // maximum interval between requests
// Use the first three whole-second readings. Two slow power checks can delay
// an observable change until the idle clock reads 2. Over longer intervals
// the clocks can drift apart, so rely on actual drops instead.
const LAST_LOW_SECOND = 2;
const JITTER_PX = 12;
const GRAIN_MS = 100; // more than the idle clock and ours can differ by in a few seconds

// Electron's names for input events (its InputEvent structure) that end it at once.
const ENDS = new Set(['rawKeyDown', 'keyDown', 'mouseDown', 'mouseWheel', 'touchStart', 'pointerDown']);

// createExitPolicy({ startedAt }) -> { sawInput, sawIdle, sawRest, sawDisplays, nextDelay }. sawInput and sawIdle say when to
// end. Times are in milliseconds on one clock.
//   sawInput(event, at)   Electron's input event in any window. For a mouseMove, x and y are the mouse's place on the desktop
//                         in real pixels, for a window's own place starts anew on each display. Without a place it only counts
//                         as input that a window saw.
//   sawIdle(seconds, at)  powerMonitor.getSystemIdleTime(), the whole seconds since the last input anywhere.
//   sawRest(seconds, place)  the same seconds. place() asks the desktop for the mouse, in the same pixels as x and y.
//   sawDisplays()         a display came, went or moved.
function createExitPolicy({ startedAt }) {
  let first = null; // where the mouse was before it moved, as far as we can know
  let seenAt = -Infinity; // when a window of ours last saw any input
  let before = null; // the idle time at the last look

  function sawInput({ type, x, y }, at) {
    seenAt = at;
    if (type !== 'mouseMove' || x === undefined) return ENDS.has(type);
    first ??= { x, y };
    return Math.hypot(x - first.x, y - first.y) > JITTER_PX;
  }

  // To ask the desktop is no input, so seenAt stays. After a click on Windows' Preview button the hand may go on for a moment.
  // So the answer counts only once nothing was touched for as long as the grace. Until then the start is where a window of ours
  // first sees the mouse, however far the hand has come by then.
  function sawRest(seconds, place) {
    if (first === null && seconds * 1000 >= GRACE_MS) first = place();
  }

  // Windows takes the mouse off a display that goes away, and counts the desktop's pixels from another corner once another display
  // is the primary one [I]. Neither is a hand's move, so the mouse starts anew from where it is seen next.
  function sawDisplays() {
    first = null;
  }

  function sawIdle(seconds, at) {
    const graceEnd = startedAt + GRACE_MS;
    if (at < graceEnd) return false;
    const last = before;
    before = { seconds, at };
    // It drops only when there was input since the last look.
    if (last !== null && seconds < last.seconds && seenAt < last.at) return true;
    // While it is low, it tells when the last input came: less than a second before `seconds` ago. This finds input that
    // never pauses, which leaves the idle time nothing to drop from.
    const lastInputAfter = at - (seconds + 1) * 1000;
    return seconds <= LAST_LOW_SECOND && lastInputAfter > Math.max(seenAt, graceEnd) + GRAIN_MS;
  }

  // Aim for the grace boundary even after startup delays. If the idle clock
  // is low, sample again as soon as the same reading would prove input after
  // both grace and the last mouse jitter. Input too close to the boundary can
  // still look like a preview click.
  function nextDelay(at) {
    const boundary = startedAt + GRACE_MS;
    if (at < boundary) return Math.min(LOOK_MS, Math.ceil(boundary - at));
    if (!before || before.seconds > LAST_LOW_SECOND) return LOOK_MS;
    const target = Math.max(boundary, seenAt) + (before.seconds + 1) * 1000 + GRAIN_MS + 1;
    return Math.min(LOOK_MS, Math.max(1, Math.ceil(target - at)));
  }

  return { sawInput, sawIdle, sawRest, sawDisplays, nextDelay };
}

module.exports = { LOOK_MS, createExitPolicy };
