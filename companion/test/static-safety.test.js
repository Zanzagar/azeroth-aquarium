'use strict';
// A static scan of everything under companion/src for the companion's hard rules (companion-data-channel.md sections 6
// and 8.5; asap-plan.md section 3.2): nothing evaluates code (eval, new Function, vm and their kin), nothing runs a
// child process with file content, nothing requires a data path (every require or import names a literal module from
// the allowlist below, or a .js file inside src/), nothing writes files (so nothing can write inside the WoW folder),
// and nothing reaches the network. Each rule rejects the capability's name wherever it appears (called, aliased,
// destructured or looked up), not only a direct call. The patterns are deliberately broad: a false alarm costs an
// allowlist line with its reason; a miss could put game data in a code path. The planted cases at the end prove each
// rule can fail. A text scan raises the bar and forces review; it cannot prove that no capability is reachable.
//
// Later slices that need more add it here, each with its reason:
//   ALLOWED_PACKAGES: each package with the files that may import it: 'wasmoon-lua5.1' for the page's entry (slice 2,
//     added), 'electron' for the shell (slice 3).
//   CHILD_PROCESS_FILES: the one main-process module that starts tasklist.exe or rundll32.exe. Such a file may not
//     use exec, execSync, fork or shell: true, and may not read files itself.
//   WRITER_FILES: the modules that write the companion's own files (userData, the app's folder). Each must refuse a
//     target inside the WoW folder.
//   LUA_RUNNER_FILES: the page module that runs the addon's bundled pure Lua in wasmoon (slice 2, added). It runs only
//     those bundled files: never the save file, nor any text read from it.
//   BUNDLED_LUA: the one page module that imports the addon's six pure Lua files, as text, from the build copy in
//     companion/lua/ (slice 2, added). esbuild's text loader puts them inside the bundle, so the page reads no file.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const SRC = path.resolve(__dirname, '..', 'src');

// A destructuring pattern naming one of `names` (a regex alternation), shorthand or as a key, at any depth, wherever
// a pattern can stand: { rm } = fs, { promises: { rm: remove } } = fs, ({ rm }) => ..., for (const { rm } of list).
const destructured = (names) =>
  new RegExp(`\\{[^{}]*\\b(?:${names})\\b[^{}]*\\}(?:\\s*\\})*\\s*(?:=|\\)|,|\\bof\\b|\\bin\\b)`);

const ALLOWED_BUILTINS = new Set(['fs', 'path']);
// wasmoon-lua5.1: PUC Lua 5.1 in WASM. Only the page's entry imports it, and gives it to the sim with the bundled WASM.
const ALLOWED_PACKAGES = new Map([['wasmoon-lua5.1', new Set(['renderer/tank.js'])]]);
const CHILD_PROCESS_FILES = new Set([]);
const WRITER_FILES = new Set([]);
// renderer/sim.js runs its own driver text and the six files its caller hands it (renderer/tank.js: the bundled copies).
const LUA_RUNNER_FILES = new Set(['renderer/sim.js']);
// The six files of renderer/lua-files.js, each by its one exact specifier, and only from renderer/tank.js.
const BUNDLED_LUA = new Map([['renderer/tank.js', new Set(['Core/Init.lua', 'Core/Util.lua', 'Sim/Motion.lua',
  'Data/ModelCandidates.lua', 'Data/Catalog.lua', 'Data/Visuals.lua'].map((f) => `../../lua/${f}`))]]);

// Code from text: eval and the Function constructor (by name, so an alias is caught too); `constructor` (the route to
// Function from any function value): every mention that is not a call, every property access (also across lines),
// and every call that is not a method definition, so a class's `constructor(options) {` is the one form let through;
// string timers; computed or reflective lookups on the global object and on process; and the native loaders
// (process.dlopen, _linkedBinding, binding) however they are reached.
const EVAL_LIKE = [
  /\beval\b/, /\bFunction\b/, /\bconstructor\b(?!\s*\()/, /\.\s*constructor\b/, /\bconstructor\s*\((?![^()]*\)\s*\{)/,
  /\bexecScript\b/,
  /\bset(?:Timeout|Interval|Immediate)\s*\(\s*['"`]/, /\b(?:globalThis|global|window|self|process)\s*\[/, /\bReflect\b/,
  /\b(?:dlopen|_linkedBinding)\b/, /\.\s*binding\b/, destructured('binding'),
  /\bcreateRequire\b/, /\brequire\s*\.\s*extensions\b/,
  /\bModule\s*\.\s*_load\b/, /\bWebAssembly\b/,
  // An escape that can spell a name this scan looks for: \u in an identifier or string, \x or an octal escape in a
  // string. The backslash must not itself be escaped, so 'C:\\users' is fine.
  /(?<!\\)(?:\\\\)*\\u/, /(?<!\\)(?:\\\\)*\\x[0-9A-Fa-f]{2}/, /(?<!\\)(?:\\\\)*\\(?:[1-7]|0[0-7])/,
];
// Running Lua (wasmoon's runners, and Lua's own loaders named from JS), outside LUA_RUNNER_FILES.
const LUA_RUNNERS = /\b(?:doString|doStringSync|doFile|doFileSync|loadString|loadstring|dostring|dofile|loadfile)\b/;
// Module loaders other than a literal require or import: Node's process.getBuiltinModule (by name, so destructuring is
// caught), module.require and process.mainModule.
const OTHER_LOADERS = [/\bgetBuiltinModule\b/, /\bmodule\s*\.\s*(?:require|constructor|paths)\b/, /\bmainModule\b/];
// fs writes. Distinctive names are rejected wherever they appear. The generic ones (open, rm, cp, link, rename,
// truncate) are rejected when called, read as a property (fsp.rm or fs['rm']), or destructured (see destructured).
const FS_WRITE_NAMES = /\b(?:writeFile|writeFileSync|appendFile|appendFileSync|createWriteStream|mkdir|mkdirSync|mkdtemp|mkdtempSync|rmSync|rmdir|rmdirSync|unlink|unlinkSync|renameSync|copyFile|copyFileSync|cpSync|symlink|symlinkSync|linkSync|truncateSync|ftruncate|ftruncateSync|chmod|chmodSync|lchmod|chown|chownSync|lchown|utimes|utimesSync|lutimes|futimes|openSync|writeSync|writev|writevSync|writeShortcutLink|trashItem|moveItemToTrash|savePage|downloadURL|startLogging|setPath|setAppLogsPath|setDownloadPath|fchmod|fchmodSync|fchown|fchownSync|lchmodSync|lchownSync|lutimesSync|futimesSync|mkdtempDisposable|mkdtempDisposableSync)\b/;
const FS_GENERIC = '(?:open|rm|cp|link|rename|truncate)';
const FS_WRITES = [
  FS_WRITE_NAMES,
  new RegExp(`\\b${FS_GENERIC}\\s*\\(`),
  new RegExp(`\\.\\s*${FS_GENERIC}\\b`),
  new RegExp(`\\[\\s*(['"\`])${FS_GENERIC}\\1\\s*\\]`),
  destructured(FS_GENERIC),
];
// The network: fetch and the browser's socket APIs by name, Electron's net module however it is reached, and any
// remote URL literal.
const NETWORK = [
  /\bfetch\b/, /\bXMLHttpRequest\b/, /\bWebSocket\b/, /\bEventSource\b/, /\bsendBeacon\b/, /\bRTCPeerConnection\b/,
  /\bWebTransport\b/, /\bopenExternal\b/, /\bautoUpdater\b/, /\bserviceWorker\b/,
  /\.\s*net\b/, /\[\s*(['"`])net\1\s*\]/, /\bnet\s*\.\s*(?:request|fetch)\b/, destructured('net'),
  /['"`](?:https?|wss?|ftp):\/\//i,
];
// child_process named anywhere as a string (a require, getBuiltinModule, or a name kept for later).
const CHILD_PROCESS_NAME = /['"`](?:node:)?child_process['"`]/;
const SHELL_EXEC = [/\bexec\s*\(/, /\bexecSync\s*\(/, /\bfork\s*\(/, /\bshell\s*:\s*true\b/];
const FS_READS = /\b(?:readFile|readFileSync|createReadStream|readSync)\b/;

// Every module specifier in a file: require('x'), import('x'), import ... from 'x', import 'x', export ... from 'x',
// wherever they sit on a line. A require or import() whose argument is not one string literal is reported as dynamic,
// and so is any import token, or re-export (export * or export { ... } before from), that none of these forms parses
// (a comment inside one, for example).
function specifiers(text) {
  const found = [];
  const dynamic = [];
  const parsed = new Set();
  const take = (m, spec) => { found.push({ spec, index: m.index }); parsed.add(m.index); };
  for (const m of text.matchAll(/\b(require|import)\s*\(([^)]*)\)/g)) {
    const literal = /^\s*(['"])([^'"`]+)\1\s*$/.exec(m[2]);
    if (literal) take(m, literal[2]);
    else dynamic.push({ text: m[0], index: m.index });
  }
  for (const m of text.matchAll(/\b(?:import|export)\b[^'"`;]*?\bfrom\s*(['"])([^'"`]+)\1/g)) take(m, m[2]);
  for (const m of text.matchAll(/\bimport\s*(['"])([^'"`]+)\1/g)) take(m, m[2]);
  for (const m of text.matchAll(/\bimport\b|\bexport\s*(?:\*|\{)[^;'"`]*?\bfrom\b/g)) {
    if (!parsed.has(m.index) && !dynamic.some((d) => d.index === m.index)) dynamic.push({ text: m[0], index: m.index });
  }
  // require used as a value (aliased, passed around) rather than called: only require.main is allowed.
  for (const m of text.matchAll(/\brequire\b(?!\s*\(|\s*\.\s*main\b)/g)) dynamic.push({ text: 'require', index: m.index });
  return { found, dynamic };
}

const builtinName = (spec) => spec.replace(/^node:/, '');

// violations(rel, text) -> [{ rule, line, text }], rel being the file's path under src/ with forward slashes.
function violations(rel, text) {
  const out = [];
  const lineOf = (index) => text.slice(0, index).split('\n').length;
  const add = (rule, index, what) => out.push({ rule, line: lineOf(index), text: what });
  const scan = (rule, pattern) => {
    const re = new RegExp(pattern.source, pattern.flags.includes('g') ? pattern.flags : `${pattern.flags}g`);
    for (const m of text.matchAll(re)) add(rule, m.index, m[0]);
  };

  for (const pattern of EVAL_LIKE) scan('eval', pattern);
  if (!LUA_RUNNER_FILES.has(rel)) scan('eval', LUA_RUNNERS);

  const { found, dynamic } = specifiers(text);
  for (const d of dynamic) add('require', d.index, `not a literal module: ${d.text}`);
  for (const pattern of OTHER_LOADERS) scan('require', pattern);
  if (!CHILD_PROCESS_FILES.has(rel)) scan('child_process', CHILD_PROCESS_NAME);
  let usesChildProcess = false;
  for (const { spec, index } of found) {
    if (BUNDLED_LUA.has(rel) && BUNDLED_LUA.get(rel).has(spec)) {
      // One of the six copied Lua files, imported as text into the bundle.
    } else if (spec.startsWith('./') || spec.startsWith('../')) {
      const target = path.resolve(SRC, path.dirname(rel), spec);
      const inside = target.startsWith(SRC + path.sep);
      if (!inside || !/\.c?js$/.test(spec)) add('require', index, `not a .js file inside src/: ${spec}`);
    } else if (builtinName(spec) === 'child_process') {
      usesChildProcess = true;
      if (!CHILD_PROCESS_FILES.has(rel)) add('child_process', index, `child_process outside the allowlist: ${spec}`);
    } else if (!ALLOWED_BUILTINS.has(builtinName(spec)) && !(ALLOWED_PACKAGES.get(spec)?.has(rel))) {
      add('require', index, `a module outside the allowlist: ${spec}`);
    }
  }
  if (usesChildProcess && CHILD_PROCESS_FILES.has(rel)) {
    for (const pattern of SHELL_EXEC) scan('child_process', pattern);
    scan('child_process', FS_READS);
  }

  if (!WRITER_FILES.has(rel)) for (const pattern of FS_WRITES) scan('write', pattern);
  for (const pattern of NETWORK) scan('network', pattern);
  return out;
}

function sourceFiles(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
    const full = path.join(dir, e.name);
    if (e.isDirectory()) return sourceFiles(full);
    return /\.(?:c|m)?js$/.test(e.name) ? [full] : [];
  });
}

const FILES = sourceFiles(SRC).map((full) => ({
  rel: path.relative(SRC, full).split(path.sep).join('/'),
  text: fs.readFileSync(full, 'utf8'),
}));

test('the scan reads every source file this slice adds', () => {
  const rels = FILES.map((f) => f.rel);
  for (const rel of ['shared/aaq1.js', 'shared/snapshot.js', 'main/mode.js', 'main/paths.js', 'main/wow.js', 'cli/read-export.js',
    'renderer/lua-files.js', 'renderer/sim.js', 'renderer/palette.js', 'renderer/draw.js', 'renderer/loop.js',
    'renderer/banner.js', 'renderer/tank.js', 'renderer/lodash-shim.js']) {
    assert.ok(rels.includes(rel), `the scan missed ${rel}`);
  }
});

for (const rule of ['eval', 'require', 'child_process', 'write', 'network']) {
  test(`nothing under src/ breaks the ${rule} rule`, () => {
    const found = FILES.flatMap((f) => violations(f.rel, f.text).filter((v) => v.rule === rule)
      .map((v) => `src/${f.rel}:${v.line}: ${v.text}`));
    assert.deepEqual(found, []);
  });
}

// Planted cases: each rule catches what it must, and lets the companion's ordinary code through.
const rulesOf = (text, rel = 'main/planted.js') => [...new Set(violations(rel, text).map((v) => v.rule))];

// Each rule rejects a capability however it is reached: called, aliased, destructured or looked up by name (Codex
// review pass 1 planted the aliased and destructured cases, and process.getBuiltinModule).
const PLANTED = {
  eval: ['eval(text)', 'const run = eval; run(text)', "globalThis['ev' + 'al']; eval", 'new Function("return 1")',
    'Function("return 1")()', '(() => {}).constructor("return 1")', "setTimeout('alert(1)', 10)",
    "process.binding('fs')", 'process.dlopen(m, f)', 'const r = createRequire(file)', "require.extensions['.lua'] = f",
    "const F = Function; new F('return 1')", "globalThis[name]('1')", "window['Func' + 'tion']",
    "Reflect.get(globalThis, key)", 'const { constructor: run } = () => {}; run(text)();',
    "(() => {})['constructor'](text)()", 'const {\n  constructor: run\n} = () => {};', "const key = 'constructor';",
    "process['binding']('fs')", 'await WebAssembly.instantiate(bytes)', 'await lua.doString(text)',
    'lua.doFileSync(savePath)', "lua.global.get('loadstring')(text)", 'const run = lua.doStringSync;',
    '\\u0065val(text)', '\\u{65}val(text)', "obj['\\x63onstructor']", "obj['\\143onstructor']",
    '(() => {}).\nconstructor(text)()', '(() => {})?.constructor(text)', 'constructor(text)();',
    'const { dlopen: load } = process; load(module, savePath)', 'const { _linkedBinding: b } = process;',
    "const { binding: b } = process; b('fs')", "const get = process.binding; get('fs')",
    'const run = fn.constructor(code)\n{ }', 'const load = ({ binding }) => binding;', 'execScript(text)',
    'Module._load(file, null, true)'],
  require: ['require(savePath)', "require('../../../AzerothAquarium/Core/Codec.lua')", "require('./data.json')",
    "require('../../package.json')", "require('vm')", "require('node:vm')", "require('node:worker_threads')",
    "require('http')", "require('node:https')", "require('ffi-napi')", "import('./x.js' + n)",
    "import vm from 'node:vm';", "import 'node:net';", 'const r = require; r(x)', "require('./native.node')",
    "process.getBuiltinModule('node:vm')", "const { getBuiltinModule: load } = process; load('fs')",
    'module.require(file)', 'process.mainModule.require(file)', 'module.paths.unshift(saveFolder);',
    "const x = 1; import { runInNewContext } from 'node:vm';", "import /* comment */ ('node:vm')",
    "import vm from /* comment */ 'node:vm';", "const y = 1; export * from 'node:vm';",
    "export * from /* comment */ 'node:vm';"],
  child_process: ["require('child_process')", "require('node:child_process')", "import cp from 'node:child_process';",
    "process.getBuiltinModule('child_process').execFile('cmd.exe')", "const name = 'node:child_process';"],
  write: ["fs.writeFileSync(file, '')", 'fs.promises.writeFile(file, data)', 'fs.appendFile(file, s, cb)',
    'fs.createWriteStream(file)', "fs.openSync(file, 'w')", 'fs.mkdirSync(dir)', 'fs.renameSync(a, b)',
    'fs.copyFileSync(a, b)', 'fs.rmSync(dir)', 'fs.unlinkSync(file)', 'fs.symlinkSync(a, b)', 'fs.linkSync(a, b)',
    'fs.truncateSync(file)', 'fs.utimesSync(file, t, t)', 'shell.writeShortcutLink(p, o)',
    "const { writeFileSync: save } = require('node:fs'); save(wowPath, data);",
    "const { promises: { writeFile } } = require('node:fs');", 'const { rm } = fs; const remove = rm; remove(dir);',
    'const { rename: move } = deps.fs;', 'const remove = fsp.rm; remove(dir);', 'await fsp.rename(a, b);',
    "deps.fs.open(file, 'w')", "fs['open'](file, 'w', cb)", "fs['rm'](dir, cb)", 'fs[`rename`](a, b)',
    "fsp?.['truncate'](file)", "fs[ \"link\" ](a, b)",
    "const { promises: { open: acquire } } = fs; acquire(file, 'w')", 'const { promises: { rm } } = fs; rm(dir)',
    'fs.fchmodSync(fd, 0o777)', 'fs.fchownSync(fd, 0, 0)', 'fs.lutimesSync(p, t, t)', 'fs.futimesSync(fd, t, t)',
    'fs.lchownSync(p, 0, 0)', 'fs.mkdtempDisposableSync(prefix)', 'function grab({ open }) { return open; }',
    'const take = ({ rm: remove }) => remove;', 'for (const { rename: mv } of [fs]) mv(a, b);', "win.webContents.savePage(file, 'HTMLComplete')",
    'win.webContents.downloadURL(u)', 'netLog.startLogging(file)', "app.setPath('userData', dir)",
    'app.setAppLogsPath(dir)', 'session.setDownloadPath(dir)'],
  network: ["fetch('https://example.com')", 'new XMLHttpRequest()', "new WebSocket('ws://x')",
    "net.request('https://x')", "const url = 'http://example.com/latest'", 'const get = fetch; get(url);',
    'const { fetch: get } = globalThis;', "const { app, net } = require('electron');", 'electron.net.request(u)',
    "require('electron')['net'].request(u)", 'shell.openExternal(link)', 'autoUpdater.checkForUpdates()',
    'new RTCPeerConnection(config)', 'new WebTransport(u)', "navigator.serviceWorker.register('sw.js')",
    'const pick = ({ net: n }) => n;', "new EventSource('/stream')", 'navigator.sendBeacon(u, data)'],
};

for (const [rule, snippets] of Object.entries(PLANTED)) {
  test(`the ${rule} rule catches every planted case`, () => {
    for (const snippet of snippets) assert.ok(rulesOf(snippet).includes(rule), `missed: ${snippet}`);
  });
}

test('the rules let ordinary companion code through', () => {
  const clean = [
    "const fs = require('node:fs');", "const path = require('path');", "const { decode } = require('../shared/aaq1.js');",
    "if (require.main === module) main();", 'out.write(text);', 'const evaluated = isFunction(x);',
    'fs.readFileSync(file);', 'await fs.readdir(dir);', 'await fs.stat(file);', 'setTimeout(tick, 2000);',
    '// it never evaluates the file', "shell.openPath(folder);", 'const reopened = 1;',
    "const { readdir, stat } = fs.promises;", "const opened = isOpen(x);", "const style = 'net-like';",
    'class Poller {\n  constructor(options) {\n    this.options = options;\n  }\n}',
    "const policy = details.responseHeaders['Content-Security-Policy'];", "const flag = state['opened'];",
    "const dir = 'C:\\\\users\\\\xab\\\\12';", "const tab = '\\t', nul = '\\0';",
    "const a = 1; import path from 'node:path';", "export { decode } from './aaq1.js';",
    'export function f(list) {\n  return Array.from(list);\n}',
  ];
  for (const snippet of clean) assert.deepEqual(rulesOf(snippet, 'shared/planted.js'), [], `false alarm: ${snippet}`);
});

test('an allowlisted child_process file still may not use a shell, fork, or read files', () => {
  CHILD_PROCESS_FILES.add('main/planted.js');
  try {
    const head = "const cp = require('node:child_process');\n";
    assert.deepEqual(rulesOf(`${head}cp.execFile('tasklist.exe', args);`), []);
    for (const body of ["cp.exec('tasklist')", "cp.execSync('dir')", "cp.fork('x.js')", "cp.spawn('x', [], { shell: true })",
      "cp.execFile('x', [fs.readFileSync(save, 'utf8')])"]) {
      assert.ok(rulesOf(head + body).includes('child_process'), `missed: ${body}`);
    }
  } finally {
    CHILD_PROCESS_FILES.delete('main/planted.js');
  }
});

// Slice 2's three allowances stay as narrow as their reasons.
test('only renderer/tank.js may import the six copied Lua files, and only by their exact specifiers', () => {
  for (const f of ['Core/Init.lua', 'Data/Catalog.lua', 'Data/Visuals.lua']) {
    assert.deepEqual(rulesOf(`import text from '../../lua/${f}';`, 'renderer/tank.js'), [], f);
  }
  for (const spec of ['../../lua/Core/Codec.lua', '../../lua/Core/../Core/Init.lua', '../../lua/core/init.lua',
    '../../lua/../AzerothAquarium/Core/Init.lua', '../../../AzerothAquarium/Core/Init.lua', '../../lua/Data/Catalog.json']) {
    assert.ok(rulesOf(`import text from '${spec}';`, 'renderer/tank.js').includes('require'), `missed: ${spec}`);
  }
  for (const rel of ['renderer/draw.js', 'renderer/sim.js', 'main/planted.js']) {
    assert.ok(rulesOf("import text from '../../lua/Core/Init.lua';", rel).includes('require'), `missed in ${rel}`);
  }
});

test('only the page\'s entry may import wasmoon-lua5.1, and nothing else from node_modules', () => {
  assert.deepEqual(rulesOf("import { Lua } from 'wasmoon-lua5.1';", 'renderer/tank.js'), []);
  for (const spec of ['lodash', 'wasmoon-lua5.1/dist/index.mjs', 'wasmoon', 'esbuild', 'electron']) {
    assert.ok(rulesOf(`import x from '${spec}';`, 'renderer/tank.js').includes('require'), `missed: ${spec}`);
  }
  // Elsewhere it could start a VM without the bundled WASM, which makes wasmoon load its own (Codex review pass 1).
  for (const rel of ['renderer/banner.js', 'renderer/sim.js', 'renderer/draw.js', 'shared/aaq1.js', 'main/planted.js']) {
    assert.ok(rulesOf("import { Lua } from 'wasmoon-lua5.1';", rel).includes('require'), `missed in ${rel}`);
  }
});

test('only renderer/sim.js may run Lua', () => {
  assert.deepEqual(rulesOf('await lua.doString(DRIVER_LUA);', 'renderer/sim.js'), []);
  for (const rel of ['renderer/tank.js', 'renderer/draw.js', 'shared/aaq1.js']) {
    assert.ok(rulesOf('await lua.doString(text);', rel).includes('eval'), `missed in ${rel}`);
  }
});
