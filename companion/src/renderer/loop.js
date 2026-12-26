// The tank page's frame loop: it draws at most `fps` frames a second (K401, 30 fps; asap-plan.md section 3.5 lowers it
// to 10 on battery), and nothing while the page is hidden. Pure: the display's frame callback, the page's visibility
// and the frame itself are given to it.

// fpsFor(status) -> the rate for what main told the page last (src/main/preload.js, onStatus).
export const fpsFor = (status) => (status && status.battery ? 10 : 30);

// Frame timestamps jitter a little around the display's beat: a frame this many milliseconds before its deadline still
// counts as due, so a 60 Hz display gives 30 frames a second rather than dropping to 20. Deadlines stay on a fixed grid,
// one interval apart, so the allowance never adds up: no display gets more than `fps` frames a second.
const TOLERANCE_MS = 1.5;
// The longest step one frame may take, Sim/Motion's own cap (AzerothAquarium/Sim/Motion.lua:21, MAX_DT), so a stall
// or a slow frame never makes the bubbles jump either.
const MAX_STEP_S = 0.25;

// createLoop({ fps, requestFrame, cancelFrame, isHidden, frame }) -> { start, stop, setFps, visibilityChanged }
//   requestFrame(cb) -> handle, and cancelFrame(handle): the display's frame callback (requestAnimationFrame);
//   isHidden() -> whether the page is hidden (document.hidden);
//   frame(dt, passed, due) draws one frame, dt seconds after the last. The first frame after a start or a show has dt 0.
//     passed is the same without the limit on a step: how long the last frame really was on the screen. due is how long it
//     should have been, at the rate it was timed with.
// Call visibilityChanged() whenever the page is hidden or shown. setFps(fps) changes the rate, also while it runs.
export function createLoop({ fps = 30, requestFrame, cancelFrame, isHidden, frame }) {
  let interval = 1000 / fps;
  let running = false;
  let handle = null;
  let last = null;
  let due = interval; // of the frame that is on its way
  let deadline = 0;

  function schedule() {
    if (handle === null) handle = requestFrame(tick);
  }

  function unschedule() {
    if (handle !== null) cancelFrame(handle);
    handle = null;
  }

  // The next frame is scheduled before this one draws, so one frame that throws cannot stop the tank for good.
  function tick(t) {
    handle = null;
    if (!running || isHidden()) {
      last = null;
      return;
    }
    schedule();
    if (last === null) {
      last = t;
      deadline = t + interval;
      due = interval;
      frame(0, 0, due / 1000);
    } else if (t >= deadline - TOLERANCE_MS) {
      const passed = (t - last) / 1000;
      last = t;
      deadline += interval;
      // Far behind (a stall, or a display slower than fps): a new grid from now, never a burst of frames.
      if (deadline - TOLERANCE_MS <= t) deadline = t + interval;
      const should = due / 1000;
      due = interval;
      frame(Math.min(passed, MAX_STEP_S), passed, should);
    }
  }

  return {
    start() {
      running = true;
      last = null;
      if (!isHidden()) schedule();
    },
    stop() {
      running = false;
      unschedule();
    },
    setFps(next) {
      interval = 1000 / next;
    },
    visibilityChanged() {
      if (!running) return;
      if (isHidden()) {
        unschedule();
        last = null;
      } else {
        schedule();
      }
    },
  };
}
