// The tank page: the sim, the art and the frame loop on one canvas (asap-plan.md sections 3.3-3.5). It stays
// host-agnostic: only the page's own canvas, frame callback and visibility, plus the host object window.aaq when there
// is one (slice 3's preload bridge). It uses three of the bridge's calls:
//   onSnapshot(cb): cb(payload), the AAQ 1 payload to show (the last good one), or null when there is none;
//   onStatus(cb):   cb({ state, battery, look, lookPick, asleep }), the reader's status for the export as last read, or null
//                   before the first read; whether the PC runs on battery, which lowers the frame rate (loop.js); the look to
//                   draw with, none for 2D, and a number that changes when the player picks one again; and, with a look,
//                   whether the PC sleeps;
//   reportLook(word): what the page draws now, where a look was chosen (src/main/bridge.js, DRAWN), at every change.
// URL flags: ?night=1 draws the screensaver's night water and hides the pointer; ?water=1 is for its other displays, which
// show scenery only: 2D's water, or the look without anything that could be taken for a fish of the player's, and never a
// word, whatever the host says; ?drag=1 lets the water drag the window, for a host window with no title bar.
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
const messageAlphaAt = (seconds) => Math.min(1, Math.max(0, 1 - (seconds - MESSAGE_SECONDS) / FADE_SECONDS));

const canvas = document.getElementById('tank');
const ctx = canvas.getContext('2d');
const flags = new URLSearchParams(location.search);
const night = flags.get('night') === '1';
const sceneryOnly = flags.get('water') === '1';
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
// Whether, at any time since the last frame that could be seen, the fish were still to come, and the tank stood still.
let waited = false;
let stood = false;
let reported = '2d'; // what the host last heard of it, and takes a new page to draw

const painter = createPainter({
  openLook() {
    // A page that ends gives back the graphics card's memory at once. The same function is never added twice.
    window.addEventListener('pagehide', painter.close);
    return LOOKS.get(look)({ sceneryOnly });
  },
  drawFrame: drawTank,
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
const waiting = () => !sceneryOnly && failure === null && (sim === null || (host !== null && (state === null || withdrawn)));

function frame(dt, passed, due) {
  time += dt;
  if (sim && residents.length > 0) positions = sim.step(dt);
  measure();
  ctx.setTransform(size.ratio, 0, 0, size.ratio, 0, 0);
  const view = tankView({ water: sceneryOnly, hosted: host !== null, ready: sim !== null, failed: failure !== null, state, payload });
  if (messageShown) messageTime += passed; // passed is how long that last frame was on the screen
  messageShown = !view.waterOnly && residents.length === 0;
  const messageAlpha = night && look !== null ? messageAlphaAt(messageTime) : 1;
  waited ||= waiting();
  const drawn = stood ? 0 : passed; // how long the last frame took to draw, of which a sleep says nothing
  const drew = painter.paint(ctx, { ...size, night, time, residents, positions, messageAlpha, passed: drawn, due, waiting: waited, ...view }, look !== null);
  const seen = size.width > 0 && size.height > 0; // a window that is just shown again may have no size yet
  waited &&= !seen;
  stood = asleep || !seen;
  report(drew ? look : painter.fallback() ?? 'hidden'); // a window without a size gives no reason
}

// Tells the host what is on the screen, when that changes. The screensaver's host answers no call.
function report(word) {
  const now = look === null ? '2d' : word;
  if (now === reported || night) return;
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
  positions = sim.step(0);
  canvas.dataset.residents = String(residents.length); // how many fish it draws, for a host to check
}

const loop = createLoop({
  fps: fpsFor(null),
  requestFrame: (cb) => requestAnimationFrame(cb),
  cancelFrame: (handle) => cancelAnimationFrame(handle),
  isHidden: () => document.hidden,
  frame,
});
document.addEventListener('visibilitychange', () => {
  loop.visibilityChanged();
  if (document.hidden) report('hidden');
});
loop.start();

if (host && typeof host.onSnapshot === 'function') host.onSnapshot((next) => show(next));
if (host && typeof host.onStatus === 'function') {
  host.onStatus((status) => {
    state = status ? status.state : null;
    waited ||= waiting();
    withdrawn = false;
    loop.setFps(fpsFor(status));
    asleep = status?.asleep === true;
    stood ||= asleep;
    follow(status?.look, status?.lookPick);
  });
}

// Scenery needs no Lua. scripts/bundle.mjs puts liblua5.1.wasm beside index.html.
if (!sceneryOnly) {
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
