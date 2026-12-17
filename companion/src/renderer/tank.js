// The tank page: the sim, the art and the frame loop on one canvas (asap-plan.md sections 3.3-3.5). It stays
// host-agnostic: only the page's own canvas, frame callback and visibility, plus the host object window.aaq when there
// is one (slice 3's preload bridge). It uses two of the bridge's calls:
//   onSnapshot(cb): cb(payload), the AAQ 1 payload to show (the last good one), or null when there is none;
//   onStatus(cb):   cb({ state, battery }), the reader's status for the export as last read, or null before the first
//                   read, and whether the PC runs on battery, which lowers the frame rate (loop.js).
// URL flags: ?night=1 draws the screensaver's night water and hides the pointer; ?water=1 draws water only (its other
// monitors); ?drag=1 lets the water drag the window, for a host window with no title bar.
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

const LUA_TEXT = new Map([
  ['Core/Init.lua', initLua],
  ['Core/Util.lua', utilLua],
  ['Sim/Motion.lua', motionLua],
  ['Data/ModelCandidates.lua', modelCandidatesLua],
  ['Data/Catalog.lua', catalogLua],
  ['Data/Visuals.lua', visualsLua],
]);

const canvas = document.getElementById('tank');
const ctx = canvas.getContext('2d');
const flags = new URLSearchParams(location.search);
const night = flags.get('night') === '1';
const waterOnly = flags.get('water') === '1';
const host = window.aaq || null;
document.documentElement.classList.toggle('drag', flags.get('drag') === '1');
document.documentElement.classList.toggle('night', night);

let size = { width: 0, height: 0, ratio: 0 };
let sim = null;
let failure = null;
let payload = null;
let state = null;
let residents = [];
let positions = new Float64Array(0);
let time = 0;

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

function frame(dt) {
  time += dt;
  if (sim && residents.length > 0) positions = sim.step(dt);
  measure();
  ctx.setTransform(size.ratio, 0, 0, size.ratio, 0, 0);
  drawTank(ctx, { width: size.width, height: size.height, night, time, residents, positions,
    ...tankView({ water: waterOnly, hosted: host !== null, ready: sim !== null, failed: failure !== null, state, payload }) });
}

// Shows a snapshot's residents once the sim is ready; until then the latest one waits.
function show(next) {
  payload = next && Array.isArray(next.residents) ? next : null;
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
document.addEventListener('visibilitychange', () => loop.visibilityChanged());
loop.start();

if (host && typeof host.onSnapshot === 'function') host.onSnapshot((next) => show(next));
if (host && typeof host.onStatus === 'function') {
  host.onStatus((status) => {
    state = status ? status.state : null;
    loop.setFps(fpsFor(status));
  });
}

// Water alone needs no Lua. scripts/bundle.mjs puts liblua5.1.wasm beside index.html.
if (!waterOnly) {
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
