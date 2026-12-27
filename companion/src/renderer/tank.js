// The tank page: the sim, the art and the frame loop on one canvas (asap-plan.md sections 3.3-3.5). It stays
// host-agnostic: only the page's own canvas, frame callback and visibility, plus the host object window.aaq when there
// is one (slice 3's preload bridge). It uses five of the bridge's calls:
//   onSnapshot(cb): cb(payload), the AAQ 1 payload to show (the last good one), or null when there is none;
//   onStatus(cb):   cb({ state, battery, look, lookPick, asleep }), the reader's status for the export as last read, or null
//                   before the first read; whether the PC runs on battery, which lowers the frame rate (loop.js); the look to
//                   draw with, none for 2D, and a number that changes when the player picks one again; and, with a look,
//                   whether the PC sleeps. A tank across several displays has allReady and flat besides, see below;
//   reportLook(word): what the page draws now, where a look was chosen (src/main/bridge.js, DRAWN), at every change;
//   reportScene(scene) and onScene(cb) for a tank across several displays, see below.
// URL flags: ?night=1 draws the screensaver's night water and hides the pointer; ?water=1 is for its other displays, which
// show scenery only: 2D's water, or the look without anything that could be taken for a fish of the player's, and never a
// word, whatever the host says; ?drag=1 lets the water drag the window, for a host window with no title bar.
// For a tank across several displays of the screensaver, ?panes= and ?pane= say which part of it this page shows (look/panes.js).
// One of its pages runs the tank as any other page does, and tells the host in every frame how it is (reportScene, look/scene.js).
// The others have ?follow=1: the host passes that on to them (onScene), and each draws the last scene it got.
// All of them go to the reef in one and the same scene. For that a page that follows says moonbell as soon as it could draw the
// reef with every fish it has heard of, and loading while it could not. allReady tells the first page that all of them could.
// While it draws the reef already, a page that cannot yet shows 2D's water without fish, for in 2D they have other places.
// flat: the look of one page gave up, or the page of any display crashed, so all draw in 2D.
// The addon's six Lua files arrive inside the bundle as text (scripts/bundle.mjs), so the page reads no file itself.

import { Lua } from 'wasmoon-lua5.1';
import initLua from '../../lua/Core/Init.lua';
import utilLua from '../../lua/Core/Util.lua';
import motionLua from '../../lua/Sim/Motion.lua';
import modelCandidatesLua from '../../lua/Data/ModelCandidates.lua';
import catalogLua from '../../lua/Data/Catalog.lua';
import visualsLua from '../../lua/Data/Visuals.lua';
import { createSim } from './sim.js';
import { drawTank } from './draw.js';
import { createLoop, fpsFor } from './loop.js';
import { tankView } from './banner.js';
import { createPainter } from './look/painter.js';
import { openMoonbell } from './look/moonbell/index.js';
import { partFrom, spanOf } from './look/panes.js';
import { createRoam } from './look/roam.js';
import { readScene, writeScene } from './look/scene.js';

const LUA_TEXT = new Map([
  ['Core/Init.lua', initLua],
  ['Core/Util.lua', utilLua],
  ['Sim/Motion.lua', motionLua],
  ['Data/ModelCandidates.lua', modelCandidatesLua],
  ['Data/Catalog.lua', catalogLua],
  ['Data/Visuals.lua', visualsLua],
]);

// The looks besides 2D, by the names that settings.json holds.
const LOOKS = new Map([['moonbell', openMoonbell]]);

// With a look on, the empty tank's text fades from the screensaver after half a minute, so that it is not on the display all
// night, and only another save brings it back. The screensaver reads the save once, as it starts (screensaver.js), so there
// that is at its next start. In the viewer the text stays.
const MESSAGE_SECONDS = 30;
const FADE_SECONDS = 3; // TUNABLE: long enough not to look like a flicker
// TUNABLE: how long a page that follows another holds its last picture without news. Longer than any pause of a busy PC that is
// worth hiding, and short enough that nobody takes the fish for frozen.
const SILENCE_SECONDS = 2;
// TUNABLE: the most of it that one frame can be. A PC that slept has heard nothing for hours, and does so at once. Half a second
// is a frame of a display that draws two in a second, and the reef gives up on one that stays slower than that.
const SILENT_FRAME_SECONDS = 0.5;
// TUNABLE: how long the page that runs a tank waits in 2D for the others, once it has the reef ready itself. A display of 4K
// has it five frames after one of 1080p, and a page that never comes must not keep the reef away for good.
const WAIT_SECONDS = 10;
// For these the painter draws in 2D until the look is chosen again.
const GAVE_UP = ['unsupported', 'failed', 'slow'];
const messageAlphaAt = (seconds) => Math.min(1, Math.max(0, 1 - (seconds - MESSAGE_SECONDS) / FADE_SECONDS));

const canvas = document.getElementById('tank');
const ctx = canvas.getContext('2d');
const flags = new URLSearchParams(location.search);
const night = flags.get('night') === '1';
const sceneryOnly = flags.get('water') === '1';
const part = partFrom(flags); // of a tank across several displays, or null
const follows = flags.get('follow') === '1';
const host = window.aaq || null;
document.documentElement.classList.toggle('drag', flags.get('drag') === '1');
document.documentElement.classList.toggle('night', night);

let size = { width: 0, height: 0, ratio: 0 };
let sim = null;
let failure = null;
let withdrawn = false; // whether the host took the last snapshot away, and has not said yet what the save is like now
let payload = null;
let state = null;
let residents = [];
let positions = new Float64Array(0);
let time = 0;
let messageShown = false; // whether the last frame had the empty tank's text in it
let messageTime = 0; // seconds that it has been on show for this save
let look = null; // the name of the look to draw with, or null for 2D
let lookPick; // the number that came with it
let asleep = false; // the PC, as the host says
// Whether, at any time since the last frame that could be seen, the fish were still to come.
let waited = false;
// Whether the time since the last frame says nothing of how fast the look draws: the tank stood still, or was held in 2D.
let stood = false;
let reported = '2d'; // what the host last heard of it, and takes a new page to draw
let fps = fpsFor(null);
// Of a page that runs a tank across several displays: how its fish swim through all of it.
const roam = part && !follows ? createRoam({ spread: spanOf(part, { width: 1, height: 1 }).spread, random: () => Math.random() }) : null;
let allReady = false; // the other pages, for the look
let waitedForAll = 0; // seconds
// Of a page that follows it: the scene it heard last, or null for none, whether that is still to be drawn, the seconds since the
// last news and since the last frame it drew, and the longest that its own display took for one frame since then.
let heard = null;
let isNews = false;
let silence = 0;
let undrawn = 0;
let longest = 0;
let isComplete = false; // whether it could draw the look with every fish of these scenes
let isChanged = false; // what it is to draw with, since its last frame
// Of both: whether the host asked for 2D because the look of one page gave up.
let flat = false;

const painter = createPainter({
  openLook() {
    // A page that ends gives back the graphics card's memory at once. The same function is never added twice.
    window.addEventListener('pagehide', painter.close);
    return LOOKS.get(look)({ sceneryOnly });
  },
  // A scene of another page has poses when that one drew it in the reef. 2D would show those fish elsewhere, and one could be seen on two
  // displays, so there it shows none.
  drawFrame: (context, scene, layers) => drawTank(context, !layers && scene.poses ? { ...scene, waterOnly: true } : scene, layers),
});

// The canvas backing store follows its CSS size and the display's pixel ratio.
function measure() {
  const ratio = window.devicePixelRatio || 1;
  const width = canvas.clientWidth;
  const height = canvas.clientHeight;
  if (width !== size.width || height !== size.height || ratio !== size.ratio) {
    canvas.width = Math.max(1, Math.round(width * ratio));
    canvas.height = Math.max(1, Math.round(height * ratio));
    size = { width, height, ratio };
  }
}

// Whether the fish are still to come: the Lua does not run yet, or the host has not read the save, though it may already show
// the last good copy.
function waiting() {
  if (follows) return heard?.waiting ?? silence < SILENCE_SECONDS;
  return !sceneryOnly && failure === null && (sim === null || (host !== null && (state === null || withdrawn)));
}

function frame(dt, passed, due) {
  if (follows) {
    followFrame(dt, passed);
    return;
  }
  time += dt;
  if (sim && residents.length > 0) positions = inTank(sim.step(dt));
  const { waterOnly, banner } = tankView({ water: sceneryOnly, hosted: host !== null, ready: sim !== null, failed: failure !== null, state, payload });
  if (messageShown) messageTime += passed; // passed is how long that last frame was on the screen
  messageShown = !waterOnly && residents.length === 0;
  const messageAlpha = night && look !== null ? messageAlphaAt(messageTime) : 1;
  waited ||= waiting();
  const scene = { time, residents, positions, waterOnly, waiting: waited };
  if (painter.isReady()) waitedForAll += passed;
  report(paint({ ...scene, messageAlpha, banner }, passed, due, part !== null && !allReady && waitedForAll < WAIT_SECONDS));
  if (part) host?.reportScene?.(writeScene({ ...scene, poses: painter.poses() }));
}

// The simulation's places in a tank across several displays; in any other tank they are what they are.
const inTank = (places) => roam?.follow(places) ?? places;

// A frame of a page that follows another. It draws the last scene it heard of, once, and without news it leaves its picture as it is.
// After a long silence it shows the reef without fish, by its own clock.
function followFrame(dt, passed) {
  undrawn += passed;
  longest = Math.max(longest, passed);
  silence = isNews ? 0 : silence + Math.min(passed, SILENT_FRAME_SECONDS);
  if (silence >= SILENCE_SECONDS && heard) {
    heard = null;
    keepPace();
  }
  if (heard && !isNews && !isChanged) return;
  [isNews, isChanged] = [false, false];
  time = heard ? heard.time : time + dt;
  waited ||= waiting();
  const nobody = { residents, positions, waterOnly: true, sceneryOnly: silence >= SILENCE_SECONDS }; // the last fish it heard of, out of sight
  // In 2D where the page that runs the tank drew this scene in 2D, and until every fish of it is there. The time spent on waiting for
  // a scene is not this page's: when they come late, the other one is slow, and says so itself.
  const due = 1 / fps;
  const word = paint({ ...(heard ?? nobody), time, waiting: waited, messageAlpha: 0, banner: null }, Math.max(longest, Math.min(undrawn, due)), due,
    heard !== null && (heard.poses === null || !isComplete));
  [undrawn, longest] = [0, 0];
  isComplete ||= heard !== null && painter.isReady();
  report(GAVE_UP.includes(word) ? word : isComplete ? look : 'loading');
}

// Puts one frame on the canvas: scene is all of it but the page's size and hour. passed is how long the last one was there, and
// due how long it should have been. isHeld: in 2D, while the look gets ready. Returns what is on the screen then, by report's words.
function paint(scene, passed, due, isHeld = false) {
  measure();
  ctx.setTransform(size.ratio, 0, 0, size.ratio, 0, 0);
  const span = part && spanOf(part, size);
  const drawn = stood ? 0 : passed; // how long the last frame took to draw, of which a sleep says nothing
  const drew = painter.paint(ctx, { ...size, ...(span && { width: span.width, span }), night, ...scene, passed: drawn, due }, look !== null && !flat, isHeld);
  const seen = size.width > 0 && size.height > 0; // a window that is just shown again may have no size yet
  waited &&= !seen;
  stood = asleep || !seen || isHeld;
  return drew ? look : painter.fallback() ?? 'hidden'; // a window without a size gives no reason
}

// Tells the host what is on the screen, when that changes. The screensaver's host wants to hear it only where the pages show one
// tank, until all of them draw in 2D. There nobody can hide a page.
function report(word) {
  const now = look === null ? '2d' : word;
  if (now === reported || (night && (part === null || flat || now === 'hidden'))) return;
  reported = now;
  host?.reportLook?.(now);
}

// Draws with the look of this name from the next frame on. While the window is hidden no frame comes, so what cannot wait for
// one is done here: letting go of the old look, and saying that nothing is on the screen.
function follow(name, pick) {
  const next = LOOKS.has(name) ? name : null;
  if (next !== look) painter.close();
  else if (pick !== lookPick) painter.retry();
  look = next;
  lookPick = pick;
  if (document.hidden) report('hidden');
}

// Shows a snapshot's residents once the sim is ready; until then the latest one waits.
function show(next) {
  const old = payload;
  payload = next && Array.isArray(next.residents) ? next : null;
  withdrawn = old !== null && payload === null;
  if (payload?.seq !== old?.seq || payload?.savedAt !== old?.savedAt) {
    messageShown = false;
    messageTime = 0;
  }
  if (!sim) return;
  residents = payload ? sim.setResidents(payload.residents) : sim.setResidents([]);
  positions = roam?.start(sim.step(0)) ?? sim.step(0);
  canvas.dataset.residents = String(residents.length); // how many fish it draws, for a host to check
}

const loop = createLoop({
  fps,
  requestFrame: (cb) => requestAnimationFrame(cb),
  cancelFrame: (handle) => cancelAnimationFrame(handle),
  isHidden: () => document.hidden,
  frame,
});
document.addEventListener('visibilitychange', () => {
  loop.visibilityChanged();
  if (!document.hidden) return;
  stood = true;
  report('hidden');
});
loop.start();

// A page that hears of another's frames looks for them twice as often as they come. Its display may beat a little beside the
// other one, and so it still draws each of them, and only them.
function keepPace() {
  loop.setFps(heard ? 2 * fps : fps);
}

// How another page says that the tank is.
function hear(message) {
  heard = readScene(message, residents);
  if (heard.waiting || heard.residents !== residents) isComplete = false;
  ({ residents, positions } = heard);
  isNews = true;
  keepPace();
}

if (host && typeof host.onSnapshot === 'function') host.onSnapshot(show);
if (follows && host && typeof host.onScene === 'function') host.onScene(hear);
if (host && typeof host.onStatus === 'function') {
  host.onStatus((status) => {
    state = status ? status.state : null;
    waited ||= waiting();
    withdrawn = false;
    fps = fpsFor(status);
    keepPace();
    asleep = status?.asleep === true;
    stood ||= asleep;
    if (allReady && status?.allReady !== true) waitedForAll = 0; // a page that has to begin again gets as long as the others did
    allReady = status?.allReady === true;
    isChanged ||= flat !== (status?.flat === true) || look !== (status?.look ?? null);
    flat = status?.flat === true;
    follow(status?.look, status?.lookPick);
  });
}

// Scenery needs no Lua, nor does a page that follows another. scripts/bundle.mjs puts liblua5.1.wasm beside index.html.
if (!sceneryOnly && !follows) {
  createSim({
    Lua,
    wasmUri: new URL('liblua5.1.wasm', document.baseURI).href,
    readLua: (name) => LUA_TEXT.get(name),
    seed: (Date.now() % 2147483646) + 1,
  }).then((ready) => {
    sim = ready;
    show(payload);
  }, (err) => {
    failure = err;
    console.error('The tank could not start:', err);
  });
}
