'use strict';
// The built tank page (scripts/bundle.mjs), run in Node on stand-ins for the browser: canvases that record what is drawn
// (look-canvas.js), a display whose frames a test asks for one at a time, and a host in place of the preload's bridge. The
// addon's Lua is the real one, in the page's own wasmoon.
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { createCanvases } = require('./look-canvas.js');

const COMPANION = path.resolve(__dirname, '..', '..');

// buildTankPage(t) -> the folder of the built page, gone when the test t ends.
async function buildTankPage(t) {
  const out = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-tank-page-'));
  t.after(() => fs.rmSync(out, { recursive: true, force: true }));
  const { bundlePage } = await import(path.join(COMPANION, 'scripts', 'bundle.mjs'));
  await bundlePage({ outDir: out });
  fs.writeFileSync(path.join(out, 'package.json'), '{"type":"module"}'); // the browser loads tank.js as a module; so must Node
  return out;
}

let opened = 0;
const FAKED = ['document', 'window', 'location', 'requestAnimationFrame', 'cancelAnimationFrame', 'fetch'];
const REAL = new Map(FAKED.map((name) => [name, Object.getOwnPropertyDescriptor(globalThis, name)])); // also when a test opens two pages
const realError = console.error;

// openTankPage(t, out, { search, width, height, ratio, gl, answer, answerScene }) -> the running page. One at a time: it lives in
// this process's own globals until the test t ends. gl is createCanvases's; answer is what the host's reportLook gives back, and
// answerScene what its reportScene does.
async function openTankPage(t, out, { search = '', width = 960, height = 600, ratio = 1, gl = {}, answer = async () => true, answerScene = async () => true } = {}) {
  const canvases = createCanvases({ gl });
  const tank = Object.assign(createCanvases().create(), { clientWidth: width, clientHeight: height, dataset: {} });
  const listeners = new Map();
  const listen = (type, listener) => { listeners.set(type, [...(listeners.get(type) ?? []).filter((l) => l !== listener), listener]); };
  const said = []; // what the page reported of its look
  const scenes = []; // and of the tank, for the pages of other displays
  const errors = [];
  let onSnapshot;
  let onStatus;
  let onScene;
  let tick = null;
  let now = 0;
  const classes = new Set();
  const page = {
    document: { documentElement: { classList: { toggle: (name, on) => { if (on) classes.add(name); else classes.delete(name); } } }, hidden: false,
      baseURI: pathToFileURL(`${out}/`).href, getElementById: () => tank, createElement: () => canvases.create(), addEventListener: listen },
    window: { devicePixelRatio: ratio, addEventListener: listen, aaq: {
      onSnapshot(cb) { onSnapshot = cb; },
      onStatus(cb) { onStatus = cb; },
      onScene(cb) { onScene = cb; },
      reportLook(word) { said.push(word); return answer(word); },
      reportScene(scene) { scenes.push(scene); return answerScene(scene); },
    } },
    location: { search },
    requestAnimationFrame(cb) { tick = cb; return 1; },
    cancelAnimationFrame() { tick = null; },
    // The page asks for its WASM by address, as a browser does.
    fetch: async (url) => new Response(fs.readFileSync(new URL(url)), { headers: { 'content-type': 'application/wasm' } }),
  };
  t.after(() => {
    for (const [name, was] of REAL) if (was) Object.defineProperty(globalThis, name, was); else delete globalThis[name];
    console.error = realError;
  });
  for (const name of FAKED) Object.defineProperty(globalThis, name, { value: page[name], configurable: true, writable: true });
  console.error = (...args) => { errors.push(args); };
  opened += 1;
  await import(`${pathToFileURL(path.join(out, 'tank.js')).href}?${opened}`);

  // One frame of a display with fps of them a second: what the page drew in it, or null for nothing, as when it is hidden, or
  // in two of three frames on battery.
  function frame(fps = 30) {
    const next = tick;
    tick = null;
    now += 1000 / fps;
    tank.marks.length = 0;
    next?.(now);
    return tank.marks.length > 0 ? shown() : null;
  }
  function shown() {
    const { marks } = tank;
    return { marks: [...marks], reef: marks.some((m) => m.op === 'image'), texts: marks.filter((m) => m.op === 'text').map(({ text, alpha }) => [text, alpha]),
      water: marks[0].op === 'rect' && marks[0].style.kind === 'linear' };
  }
  const fire = (type) => { for (const listener of listeners.get(type) ?? []) listener({ type }); };
  return {
    tank, canvases, said, scenes, errors, classes, frame, fire,
    listening: (type) => (listeners.get(type) ?? []).length,
    // Returns what was drawn last.
    run(seconds, fps = 30) {
      let last = null;
      for (let i = 0; i < Math.round(seconds * fps); i++) last = frame(fps) ?? last;
      return last;
    },
    snapshot: (payload) => onSnapshot(payload),
    status: (status) => onStatus(status),
    scene: (scene) => onScene(scene),
    hide(hidden) {
      page.document.hidden = hidden;
      fire('visibilitychange');
    },
    resize(w, h) { Object.assign(tank, { clientWidth: w, clientHeight: h }); },
    // Until the Lua runs: until then the page says nothing of an empty tank, and shows no fish.
    async ready() {
      for (let i = 0; i < 500 && tank.dataset.residents === undefined; i++) await new Promise((resolve) => { setTimeout(resolve, 10); });
      if (tank.dataset.residents === undefined) throw new Error(`the Lua never came: ${JSON.stringify(errors)}`);
    },
  };
}

module.exports = { buildTankPage, openTankPage };
