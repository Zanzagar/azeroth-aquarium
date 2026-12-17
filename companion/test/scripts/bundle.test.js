'use strict';
// The two pages and their build (src/renderer/index.html, tank.js, status.html, lodash-shim.js; scripts/bundle.mjs;
// asap-plan.md sections 3.1, 3.4 and 3.5, Appendix A S9). Evidence: WSL-verified build output; the pages run for real in
// the headless Electron smoke (scripts/smoke.mjs). status.html's own policy is checked in status-panel.test.js.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const COMPANION = path.resolve(__dirname, '..', '..');
const RENDERER = path.join(COMPANION, 'src', 'renderer');
const ADDON = path.resolve(COMPANION, '..', 'AzerothAquarium');
const WASM = require.resolve('wasmoon-lua5.1/dist/liblua5.1.wasm', { paths: [COMPANION] });
const WASMOON_ESM = require.resolve('wasmoon-lua5.1', { paths: [COMPANION] }).replace(/index\.js$/, 'index.mjs');

const PAGE_FILES = ['index.html', 'liblua5.1.wasm', 'status.css', 'status.html', 'status.js', 'tank.css', 'tank.js'];

const CSP = "default-src 'self'; script-src 'self' 'wasm-unsafe-eval'; connect-src 'self'; img-src 'self' data:";

test('index.html carries the page\'s CSP and loads only its own script and stylesheet', () => {
  const html = fs.readFileSync(path.join(RENDERER, 'index.html'), 'utf8');
  const csp = [...html.matchAll(/<meta\s+http-equiv="Content-Security-Policy"\s+content="([^"]*)"\s*\/?>/gi)].map((m) => m[1]);
  assert.deepEqual(csp, [CSP]);
  assert.deepEqual([...html.matchAll(/<script\b[^>]*>/gi)].map((m) => m[0]), ['<script type="module" src="tank.js">']);
  assert.match(html, /<script type="module" src="tank\.js"><\/script>/);
  assert.deepEqual([...html.matchAll(/<link\b[^>]*>/gi)].map((m) => m[0]), ['<link rel="stylesheet" href="tank.css">']);
  assert.doesNotMatch(html, /<style\b|\sstyle=|\son[a-z]+=|javascript:/i);
  assert.doesNotMatch(html, /(?:https?:|wss?:|ftp:)?\/\/|\bsrc="(?!tank\.js")|\bhref="(?!tank\.css")/i);
  assert.match(html, /<canvas id="tank"/);
});

test('tank.css loads nothing either: no url() or @import; only ?drag=1 makes the water drag the window, and only ?night=1 hides the pointer', () => {
  const css = fs.readFileSync(path.join(RENDERER, 'tank.css'), 'utf8');
  const rulesWith = (property) => [...css.matchAll(/([^{}]+)\{([^{}]*)\}/g)].filter((m) => property.test(m[2])).map((m) => m[1].trim().split('\n').at(-1));
  assert.deepEqual(rulesWith(/-webkit-app-region:\s*drag;/), ['.drag canvas']);
  assert.deepEqual(rulesWith(/\bcursor:\s*none;/), ['.night']);
  assert.doesNotMatch(css, /url\(|@import|@font-face/i);
});

test('wasmoon-lua5.1 takes only isArray and isPlainObject from lodash, and the shim answers both as lodash does', async () => {
  const dist = fs.readFileSync(WASMOON_ESM, 'utf8');
  assert.match(dist, /^import lodash from "lodash";$/m);
  assert.deepEqual([...new Set([...dist.matchAll(/\blodash\.(\w+)/g)].map((m) => m[1]))].sort(), ['isArray', 'isPlainObject']);
  const shim = (await import(path.join(RENDERER, 'lodash-shim.js'))).default;
  const lodash = require(require.resolve('lodash', { paths: [path.dirname(WASMOON_ESM)] }));
  class Box { constructor() { this.v = 1; } }
  const values = [{}, { a: 1 }, Object.create(null), [], [1, 2], null, undefined, 0, 'x', true, new Date(0), new Box(),
    new Map(), () => 1, Object.create({}), new Proxy({}, {}), new Proxy([], {}), Float64Array.of(1), /x/, Math, JSON,
    Reflect];
  for (const v of values) {
    assert.equal(shim.isArray(v), lodash.isArray(v), `isArray(${Object.prototype.toString.call(v)})`);
    assert.equal(shim.isPlainObject(v), lodash.isPlainObject(v), `isPlainObject(${Object.prototype.toString.call(v)})`);
  }
});

// URLs, as these tests find them in text.
const urlsIn = (text) => new Set([...text.matchAll(/(?:https?|wss?|ftp):\/\/[^\s"'`)\\]+/gi)].map((m) => m[0]));

async function buildPage(t) {
  const out = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-page-'));
  t.after(() => fs.rmSync(out, { recursive: true, force: true }));
  const { bundlePage } = await import(path.join(COMPANION, 'scripts', 'bundle.mjs'));
  return { out, result: await bundlePage({ outDir: out }) };
}

// Boot the built page on a simulated 60 Hz display. The secondary monitor draws
// water without needing a Lua VM. Count actual backgrounds painted by drawTank.
test('the bundled screensaver hides the pointer and follows battery changes', async (t) => {
  const { createMockContext } = require('../helpers/mock-canvas.js');
  const { pathToFileURL } = require('node:url');
  const { out } = await buildPage(t);
  const { ctx, record } = createMockContext();
  const canvas = { clientWidth: 640, clientHeight: 400, getContext: () => ctx };
  const classes = new Set();
  const classList = { toggle(name, on) { if (on) classes.add(name); else classes.delete(name); } };
  let status;
  let tick;
  const browser = {
    document: { documentElement: { classList }, getElementById: () => canvas, addEventListener() {}, hidden: false },
    window: { aaq: { onStatus(cb) { status = cb; } } },
    location: { search: '?night=1&water=1' },
    requestAnimationFrame(cb) { tick = cb; return 1; },
  };
  for (const [key, value] of Object.entries(browser)) {
    t.after(() => { delete globalThis[key]; });
    globalThis[key] = value;
  }
  // The browser loads tank.js as a module even when the temporary directory
  // sits inside a CommonJS package. Give Node that same instruction.
  fs.writeFileSync(path.join(out, 'package.json'), '{"type":"module"}');
  await import(pathToFileURL(path.join(out, 'tank.js')).href);
  assert.ok(classes.has('night'), 'the night class hides the pointer');
  const { sceneColors } = await import(path.join(RENDERER, 'palette.js'));
  const { bubbleRim } = sceneColors(true);
  let frame = 0;
  function second(battery) {
    status({ battery, state: null });
    record.inks.length = 0;
    for (let i = 0; i < 60; i += 1) {
      const next = tick;
      tick = null;
      next?.(frame++ * 1000 / 60);
    }
    // The first bubble starts at the bottom and rises throughout this short run.
    const tops = record.inks.filter(({ style }) => style === bubbleRim).map(({ box }) => box[1]);
    const paints = record.inks.filter(({ op }) => op === 'fillRect').length;
    assert.ok(tops[tops.length / paints] < tops[0], 'the first bubble rose between paints');
    return paints;
  }
  assert.deepEqual([second(false), second(true), second(false)], [30, 10, 30]);
  // The same page without the night flag must leave the pointer visible.
  location.search = '?water=1';
  await import(pathToFileURL(path.join(out, 'tank.js')).href + '?day');
  assert.equal(classes.has('night'), false);
});

test('bundle.mjs builds both pages, each with its style and script, and the bundled liblua5.1.wasm, and nothing else', async (t) => {
  const { out } = await buildPage(t);
  assert.deepEqual(fs.readdirSync(out).sort(), PAGE_FILES);
  for (const built of ['index.html', 'tank.css', 'status.html', 'status.css']) {
    assert.equal(Buffer.compare(fs.readFileSync(path.join(out, built)), fs.readFileSync(path.join(RENDERER, built))), 0, built);
  }
  assert.equal(Buffer.compare(fs.readFileSync(path.join(out, 'liblua5.1.wasm')), fs.readFileSync(WASM)), 0);
});

test('the status page\'s script is its own few modules: no Lua, no WASM and no remote address', async (t) => {
  const { out, result } = await buildPage(t);
  const [output] = Object.values(result.metafile.outputs).filter((o) => o.entryPoint === 'src/renderer/status.js');
  assert.deepEqual(Object.keys(output.inputs).sort(), ['src/renderer/banner.js', 'src/renderer/palette.js', 'src/renderer/status-panel.js',
    'src/renderer/status-text.js', 'src/renderer/status.js']);
  assert.deepEqual(output.imports, []);
  assert.deepEqual([...urlsIn(fs.readFileSync(path.join(out, 'status.js'), 'utf8'))], []);
});

test('bundle.mjs rebuilds over its own files, but refuses a folder holding anything else, and leaves it alone', async (t) => {
  // An old file kept in the output would ship beside the page (Codex review pass 1). Deleting what it did not write
  // could delete the wrong folder's files, so the build stops instead.
  const { out } = await buildPage(t);
  const { bundlePage } = await import(path.join(COMPANION, 'scripts', 'bundle.mjs'));
  await bundlePage({ outDir: out });
  assert.deepEqual(fs.readdirSync(out).sort(), PAGE_FILES);
  fs.writeFileSync(path.join(out, 'stale.png'), 'old');
  fs.mkdirSync(path.join(out, 'old'));
  await assert.rejects(bundlePage({ outDir: out }), /stale\.png/);
  assert.equal(fs.readFileSync(path.join(out, 'stale.png'), 'utf8'), 'old');
  assert.ok(fs.statSync(path.join(out, 'old')).isDirectory());
});

test('the bundle carries the six copied Lua files and the lodash shim, keeps node: imports out, and has no lodash', async (t) => {
  const { result } = await buildPage(t);
  const inputs = Object.entries(result.metafile.inputs);
  const lua = inputs.filter(([p]) => p.startsWith('lua/'));
  assert.deepEqual(lua.map(([p]) => p).sort(), ['lua/Core/Init.lua', 'lua/Core/Util.lua', 'lua/Data/Catalog.lua',
    'lua/Data/ModelCandidates.lua', 'lua/Data/Visuals.lua', 'lua/Sim/Motion.lua']);
  for (const [p, info] of lua) assert.equal(info.bytes, fs.statSync(path.join(ADDON, p.slice(4))).size, p);
  assert.ok(inputs.some(([p]) => p === 'src/renderer/lodash-shim.js'), 'the shim is bundled');
  assert.ok(!inputs.some(([p]) => p.includes('node_modules/lodash/')), 'lodash itself is bundled');
  assert.ok(inputs.some(([p]) => p.endsWith('node_modules/wasmoon-lua5.1/dist/index.mjs')), 'wasmoon\'s ES module build is bundled');
  const [output] = Object.values(result.metafile.outputs).filter((o) => o.entryPoint === 'src/renderer/tank.js');
  const external = output.imports.filter((i) => i.external).map((i) => i.path);
  assert.ok(external.length > 0 && external.every((p) => p.startsWith('node:')), `external imports: ${external}`);
});

test('the bundle names no remote address but wasmoon\'s own two and those quoted in the addon\'s Lua comments', async (t) => {
  const { out } = await buildPage(t);
  const { LUA_FILES } = await import(path.join(RENDERER, 'lua-files.js'));
  // Text only, never requested: the Lua travels as strings, and Data/Catalog.lua's header cites its wago.tools sources.
  const quoted = new Set(LUA_FILES.flatMap((f) => [...urlsIn(fs.readFileSync(path.join(ADDON, f), 'utf8'))]));
  // wasmoon's unpkg default, which createSim never lets it use (test/renderer/sim.test.js), and an error message's link.
  const wasmoon = ['https://emscripten.org/docs/getting_started/FAQ.html#how-do-i-run-a-local-webserver-for-testing-why-does-my-program-stall-in-downloading-or-preparing',
    'https://unpkg.com/wasmoon-lua5.1@${version}/dist/liblua5.1.wasm'];
  const found = [...urlsIn(fs.readFileSync(path.join(out, 'tank.js'), 'utf8'))].filter((u) => !quoted.has(u)).sort();
  assert.deepEqual(found, wasmoon);
  assert.ok(quoted.size > 0, 'the Lua comments quote their sources');
});
