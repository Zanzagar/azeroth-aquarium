// The guard against a look that is too much for this PC: it notices when frames stay late for some seconds. A look then makes its
// drawing easier, or gives up, and painter.js draws the 2D tank.
//
// It has no clock: whoever draws says how long each frame was on the screen. A tank that was not drawn for a while, because its
// window was hidden, the loop was stopped (loop.js) or the PC slept (tank.js), is not slow, and that frame is said to have
// taken 0. A sleep that nobody told of looks like a stall. So a stall is taken for one too, unless enough others came before it
// in the same row. A row begins with a late frame. It is over, and forgotten, when the frames on time have made up for all that
// was lost since then. So a tank that loses most of its time has a row that never ends, however its frames follow each other.
//
// Known limit: four sleeps in a row that nobody told of, with less drawing between them than they took, count as slow.
//
// All of these are TUNABLE: nobody has measured a real graphics card yet.
const LATE = 1.75; // times as long as it should. A 40 Hz display takes 1.5 times, and a 60 Hz one that skips a frame 2 times.
const SLOW_SECONDS = 5; // of late frames, less those on time since: longer than a stutter
const REST_SECONDS = 5; // that do not count after a pause or while work is going on, since a waking PC is busy
const STALL_SECONDS = 2; // a frame longer than this is a stall
const STALLS = 3; // in a row before one counts: more sleeps than anybody would miss
const PAUSE_SECONDS = 60; // a frame longer than this is no drawing at all

// createGuard() -> { isSlow, rest }
//   isSlow(passed, due): passed is how long the last frame was on the screen, in seconds, and 0 after a pause; due is how long
//     it should have been. Call it once for every frame. After it has said true it starts over.
//   rest(): the last frame says nothing about the speed, for the look was still getting something ready.
export function createGuard() {
  let late = 0;
  let resting = REST_SECONDS;
  let lost = 0; // seconds of late frames since the row began, less those on time. 0 when there is none
  let stalls = 0; // in the row

  function settle() {
    late = 0;
    resting = REST_SECONDS;
    return false;
  }
  function rest() {
    [stalls, lost] = [0, 0];
    return settle();
  }

  function isSlow(passed, due) {
    if (!(passed > 0) || passed > PAUSE_SECONDS) return rest();
    const isLate = passed > LATE * due;
    const isStall = passed > STALL_SECONDS;
    if (isStall) stalls += 1;
    lost += isLate ? passed : -passed;
    if (lost <= 1e-6) [stalls, lost] = [0, 0]; // a sum of many frames is not exact
    if (isStall && stalls <= STALLS) return settle();
    const seconds = Math.max(0, passed - resting); // what is left of this frame after the rest
    resting = Math.max(0, resting - passed);
    late = Math.max(0, late + (isLate ? seconds : -seconds));
    if (late < SLOW_SECONDS) return false;
    rest();
    return true;
  }

  return { isSlow, rest };
}
