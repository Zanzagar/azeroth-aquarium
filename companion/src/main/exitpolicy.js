'use strict';
// When the running screensaver ends (asap-plan.md section 3.5; screensaver-tech.md section 2.2): on a key, a click, the
// wheel or a touch in any of its windows, on a mouse that moved more than 12 px from where that window first saw it, and
// on input elsewhere. Pure: the caller passes the time, the input events its windows get, and the system's idle time.
//
// Input elsewhere is what no window of ours saw, such as a key typed into a program that kept the focus. Only the
// system's idle time tells of it, and that also starts again for a small move that our windows did see, and rightly let
// pass. So it counts only when nothing they saw explains it. Electron gives whole seconds, so a single key elsewhere within
// half a second of such a move looks like the move; the next input ends it.
const GRACE_MS = 2000; // the idle time says nothing before this: the click that started a preview may be that young
const LOOK_MS = 500; // how often the caller looks at the idle time
const JITTER_PX = 12;
const GRAIN_MS = 100; // more than the idle clock and ours can differ by in a few seconds

// Electron's names for input events (its InputEvent structure) that end it at once.
const ENDS = new Set(['rawKeyDown', 'keyDown', 'mouseDown', 'mouseWheel', 'touchStart', 'pointerDown']);

// createExitPolicy({ startedAt }) -> { sawInput, sawIdle }, each returning whether the screensaver must end now. Times
// are in milliseconds on one clock.
//   sawInput(window, event, at)  window: any name for the window that got Electron's input event.
//   sawIdle(seconds, at)         powerMonitor.getSystemIdleTime(), the whole seconds since the last input anywhere.
function createExitPolicy({ startedAt }) {
  const firstSeen = new Map(); // where each window first saw the mouse
  let seenAt = -Infinity; // when a window of ours last saw any input
  let before = null; // the idle time at the last look

  function sawInput(window, { type, x, y }, at) {
    seenAt = at;
    if (type !== 'mouseMove') return ENDS.has(type);
    if (!firstSeen.has(window)) firstSeen.set(window, { x, y });
    const first = firstSeen.get(window);
    return Math.hypot(x - first.x, y - first.y) > JITTER_PX;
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
    return seconds * 1000 < GRACE_MS && lastInputAfter > Math.max(seenAt, graceEnd) + GRAIN_MS;
  }

  return { sawInput, sawIdle };
}

module.exports = { LOOK_MS, createExitPolicy };
