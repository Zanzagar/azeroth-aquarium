'use strict';
// The preload (src/main/preload.js): the pages reach main through exactly these eleven calls: the ten of asap-plan.md section 3.5's list, and
// reportLook, by which the tank page says what it draws.
// The first test reads the one contextBridge call in the source; the others run the file on a stand-in for Electron and
// watch what each call sends. Evidence: WSL-verified; the headless smoke runs it in a real sandboxed page.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const FILE = path.join(__dirname, '..', '..', 'src', 'main', 'preload.js');
const SOURCE = fs.readFileSync(FILE, 'utf8');
const ALLOWED = ['onSnapshot', 'onStatus', 'showTank', 'openStatus', 'quit', 'chooseSave', 'openSaveFolder', 'setOption', 'installScreensaver',
  'removeScreensaver', 'reportLook'];

test('the source makes one contextBridge call, which names exactly the allowed calls', () => {
  const calls = [...SOURCE.matchAll(/contextBridge\s*\.\s*(\w+)\s*\(/g)].map((m) => m[1]);
  assert.deepEqual(calls, ['exposeInMainWorld']);
  const body = /contextBridge\.exposeInMainWorld\('aaq', \{\n([\s\S]*?)\n\}\);/.exec(SOURCE);
  assert.ok(body, 'the call is exposeInMainWorld(\'aaq\', { ... })');
  const names = body[1].split('\n').map((line) => /^  (\w+): /.exec(line)?.[1]);
  assert.deepEqual(names, ALLOWED, 'one call per line, each by its name');
  const code = SOURCE.replace(/^\s*\/\/.*$/gm, '');
  assert.deepEqual([...code.matchAll(/\brequire\(([^)]*)\)/g)].map((m) => m[1]), ["'electron'"]);
  assert.doesNotMatch(code, /\b(?:window|globalThis|webFrame)\b/, 'nothing reaches the page another way');
});

// Runs the preload with a stand-in for Electron, as its sandbox does: require gives electron and nothing else.
function load() {
  const exposed = {};
  const sent = [];
  const listeners = new Map();
  const electron = {
    contextBridge: { exposeInMainWorld: (name, api) => { assert.ok(!(name in exposed), `${name} exposed twice`); exposed[name] = api; } },
    ipcRenderer: {
      invoke: (...args) => { sent.push(args); return Promise.resolve('main\'s answer'); },
      on: (channel, listener) => { assert.ok(!listeners.has(channel)); listeners.set(channel, listener); },
    },
  };
  const requires = (name) => { assert.equal(name, 'electron', 'a sandboxed preload can require electron only'); return electron; };
  vm.runInThisContext(`(function (require) {${SOURCE}\n})`, { filename: FILE })(requires);
  return { exposed, sent, listeners };
}

test('the page gets one object, aaq, with exactly those calls', () => {
  const { exposed, sent } = load();
  assert.deepEqual(Object.keys(exposed), ['aaq']);
  assert.deepEqual(Object.keys(exposed.aaq), ALLOWED);
  assert.ok(Object.values(exposed.aaq).every((call) => typeof call === 'function'));
  assert.deepEqual(sent, [], 'loading the page sends nothing');
});

test('each call goes to its own channel with its own arguments, and extra ones are left behind', async () => {
  const { exposed: { aaq }, sent } = load();
  assert.equal(await aaq.showTank('x'), 'main\'s answer');
  aaq.openStatus('x');
  aaq.quit('x');
  aaq.chooseSave('C:\\a.lua', 'x');
  aaq.openSaveFolder('x');
  aaq.setOption('noFocus', true, 'x');
  aaq.installScreensaver('C:\\evil.scr');
  aaq.removeScreensaver('C:\\a.lua');
  aaq.reportLook('loading', 'x');
  assert.deepEqual(sent, [['aaq:showTank'], ['aaq:openStatus'], ['aaq:quit'], ['aaq:chooseSave', 'C:\\a.lua'], ['aaq:openSaveFolder'],
    ['aaq:setOption', 'noFocus', true], ['aaq:installScreensaver'], ['aaq:removeScreensaver'], ['aaq:reportLook', 'loading']]);
});

test('onSnapshot and onStatus hand the page the value alone, never Electron\'s event', () => {
  const { exposed: { aaq }, listeners } = load();
  const got = [];
  assert.equal(aaq.onSnapshot((...args) => got.push(['snapshot', args])), undefined);
  assert.equal(aaq.onStatus((...args) => got.push(['status', args])), undefined);
  assert.deepEqual([...listeners.keys()], ['aaq:snapshot', 'aaq:status']);
  listeners.get('aaq:snapshot')({ sender: 'ipcRenderer' }, { v: 1 });
  listeners.get('aaq:status')({ sender: 'ipcRenderer' }, { state: 'ok' });
  assert.deepEqual(got, [['snapshot', [{ v: 1 }]], ['status', [{ state: 'ok' }]]]);
});

test('onSnapshot and onStatus take a function only', () => {
  const { exposed: { aaq }, listeners } = load();
  for (const bad of [undefined, null, 'f', {}]) {
    assert.throws(() => aaq.onSnapshot(bad), /takes a function/);
    assert.throws(() => aaq.onStatus(bad), /takes a function/);
  }
  assert.equal(listeners.size, 0);
});
