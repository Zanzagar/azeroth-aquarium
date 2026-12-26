'use strict';
// Main's side of the bridge (src/main/bridge.js): it checks every call and every argument, so a page can ask only for
// what the eleven calls name (asap-plan.md section 3.5). A chosen save must be one that paths.js finds now; an option
// must exist and be true or false, and the screensaver's display one that is there now; no path or command a page sends is
// ever used. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { createCalls, registerBridge } = require('../../src/main/bridge.js');

const SAVES = [
  { account: 'KEEPER', file: 'C:\\WoW\\WTF\\Account\\KEEPER\\SavedVariables\\AzerothAquarium.lua', mtimeMs: 2, size: 10 },
  { account: 'SECOND', file: 'C:\\WoW\\WTF\\Account\\SECOND\\SavedVariables\\AzerothAquarium.lua', mtimeMs: 1, size: 10 },
];

// Electron's displays, of which only the id counts here.
const DISPLAYS = [{ id: 2528732444 }, { id: 1 }];

function setUp({ findSaves = async () => SAVES, checkSave } = {}) {
  const did = [];
  const shell = {
    showTank: (...args) => did.push(['showTank', ...args]),
    openStatus: (...args) => did.push(['openStatus', ...args]),
    quit: (...args) => did.push(['quit', ...args]),
    openSaveFolder: (...args) => did.push(['openSaveFolder', ...args]),
    findSaves,
    checkSave: checkSave ?? (async (save) => ({ isFile: () => SAVES.includes(save) })),
    findDisplays: () => DISPLAYS,
    installScreensaver: (...args) => did.push(['installScreensaver', ...args]),
    removeScreensaver: (...args) => did.push(['removeScreensaver', ...args]),
    chooseAccount: (...args) => did.push(['chooseAccount', ...args]),
    setOption: (...args) => did.push(['setOption', ...args]),
    sawLook: (...args) => did.push(['sawLook', ...args]),
  };
  const handlers = new Map();
  const warnings = [];
  const ipcMain = { handle: (channel, handler) => { assert.ok(!handlers.has(channel)); handlers.set(channel, handler); } };
  registerBridge(ipcMain, createCalls(shell), (text) => warnings.push(text));
  const mainFrame = { url: 'app://aquarium/status.html' };
  const page = { senderFrame: mainFrame, sender: { mainFrame } };
  return { did, warnings, handlers, page, ask: (name, ...args) => handlers.get(`aaq:${name}`)(page, ...args) };
}

test('main answers the nine calls that ask for something, and no others', () => {
  const { handlers } = setUp();
  assert.deepEqual([...handlers.keys()], ['aaq:showTank', 'aaq:openStatus', 'aaq:quit', 'aaq:chooseSave', 'aaq:openSaveFolder', 'aaq:setOption',
    'aaq:installScreensaver', 'aaq:removeScreensaver', 'aaq:reportLook']);
});

test('the calls without arguments do their one thing, whatever a page sends along', async () => {
  const { did, ask } = setUp();
  const names = ['showTank', 'openStatus', 'quit', 'openSaveFolder', 'installScreensaver', 'removeScreensaver'];
  for (const name of names) assert.equal(await ask(name, 'C:\\Windows', { run: 'cmd.exe' }), true, name);
  assert.deepEqual(did, names.map((name) => [name]));
});

test('chooseSave takes a save that paths.js finds, and passes on its account, not the page\'s path', async () => {
  const { did, ask } = setUp();
  assert.equal(await ask('chooseSave', SAVES[1].file), true);
  assert.deepEqual(did, [['chooseAccount', 'SECOND']]);
});

test('chooseSave refuses any other path, and anything that is neither a path nor null', async () => {
  const { did, warnings, ask } = setUp();
  for (const bad of ['C:\\WoW\\WTF\\Account\\THIRD\\SavedVariables\\AzerothAquarium.lua', SAVES[0].file.toLowerCase(), `${SAVES[0].file} `,
    'C:\\WoW\\WTF\\Account\\KEEPER\\SavedVariables\\..\\SavedVariables\\AzerothAquarium.lua', 'KEEPER', '', undefined, 0, SAVES[0], [SAVES[0].file]]) {
    assert.equal(await ask('chooseSave', bad), false, JSON.stringify(bad));
  }
  assert.deepEqual(did, []);
  assert.equal(warnings.length, 10);
  assert.ok(warnings.every((w) => /chooseSave refused/.test(w)), warnings[0]);
});

test('chooseSave takes null for the newest save: there is no file to look for or to check', async () => {
  const looked = [];
  const { did, warnings, ask } = setUp({ findSaves: async () => { looked.push('findSaves'); return SAVES; },
    checkSave: async () => { looked.push('checkSave'); return { isFile: () => true }; } });
  assert.equal(await ask('chooseSave', null), true);
  assert.deepEqual([did, looked, warnings], [[['chooseAccount', null]], [], []]);
});

for (const waiting of ['listing', 'last check']) {
  test('Newest save holds against a pick still waiting for its ' + waiting + ', and a pick made after it wins', async () => {
    const pending = [];
    const wait = (result) => new Promise((resolve) => { pending.push(() => resolve(result)); });
    const { did, warnings, ask } = setUp(waiting === 'listing' ? { findSaves: () => wait(SAVES) } : { checkSave: () => wait({ isFile: () => true }) });
    const settle = () => new Promise(setImmediate);
    const answers = [ask('chooseSave', SAVES[1].file)];
    await settle();
    answers.push(ask('chooseSave', null));
    await settle();
    assert.deepEqual([pending.length, did], [1, [['chooseAccount', null]]], 'Newest save itself waits for nothing');
    pending[0]();
    await settle();
    assert.deepEqual(did, [['chooseAccount', null]]);
    answers.push(ask('chooseSave', SAVES[0].file));
    await settle();
    pending[1]();
    await settle();
    assert.deepEqual(did, [['chooseAccount', null], ['chooseAccount', 'KEEPER']]);
    assert.deepEqual([await Promise.all(answers), warnings], [[true, true, true], []], 'the older pick is no refusal');
  });
}

test('of two saves chosen one after the other, the later holds, whichever is looked up first; the earlier is no refusal', async () => {
  for (const order of [[0, 1], [1, 0]]) {
    const lookups = [];
    const { did, warnings, ask } = setUp({ findSaves: () => new Promise((resolve) => { lookups.push(() => resolve(SAVES)); }) });
    const answers = [ask('chooseSave', SAVES[1].file), ask('chooseSave', SAVES[0].file)];
    for (const i of order) { lookups[i](); await answers[i]; }
    assert.deepEqual([did, await Promise.all(answers), warnings], [[['chooseAccount', 'KEEPER']], [true, true], []], order.join());
  }
});

test('setOption passes on one of the viewer\'s three options with true or false', async () => {
  const { did, ask } = setUp();
  assert.equal(await ask('setOption', 'alwaysOnTop', true), true);
  assert.equal(await ask('setOption', 'borderless', false), true);
  assert.equal(await ask('setOption', 'noFocus', true), true);
  assert.deepEqual(did, [['setOption', 'alwaysOnTop', true], ['setOption', 'borderless', false], ['setOption', 'noFocus', true]]);
});

test('setOption takes a display that is there for the screensaver, by its id as a number or in words, and passes on main\'s own id', async () => {
  const { did, ask } = setUp();
  for (const id of ['1', 1, '2528732444', 2528732444]) assert.equal(await ask('setOption', 'screensaverDisplay', id), true, String(id));
  assert.deepEqual(did, ['1', '1', '2528732444', '2528732444'].map((id) => ['setOption', 'screensaverDisplay', id]));
});

test('setOption refuses a display that is not there, and anything that is no display', async () => {
  const { did, ask } = setUp();
  for (const id of ['77', 77, '', null, undefined, true, '1 ', '01', ['1'], { id: 1 }, -1, 1.5]) {
    assert.equal(await ask('setOption', 'screensaverDisplay', id), false, JSON.stringify(id));
  }
  assert.deepEqual(did, []);
});

test('setOption refuses an unknown name and a wrong-typed value', async () => {
  const { did, ask } = setUp();
  for (const [name, value] of [['account', true], ['wowFolder', true], ['__proto__', true], ['constructor', true], ['ALWAYSONTOP', true], ['', true],
    [undefined, true], [['noFocus'], true], [{ toString: () => 'noFocus' }, true], ['noFocus', 'true'], ['noFocus', 1], ['noFocus', null], ['noFocus', undefined],
    ['screensaverDisplay', true]]) {
    assert.equal(await ask('setOption', name, value), false, JSON.stringify([name, value]));
  }
  assert.deepEqual(did, []);
});

test('setOption passes on a look by its name, and refuses one that is not there', async () => {
  const { did, ask } = setUp();
  for (const look of ['2d', 'moonbell']) assert.equal(await ask('setOption', 'look', look), true);
  for (const bad of ['prism', '', null, undefined, true, ['moonbell'], { toString: () => 'moonbell' }]) {
    assert.equal(await ask('setOption', 'look', bad), false, JSON.stringify(bad));
  }
  assert.deepEqual(did, [['setOption', 'look', '2d'], ['setOption', 'look', 'moonbell']]);
});

test('reportLook passes on one of the words for what the tank page draws, and nothing else', async () => {
  const { did, warnings, ask } = setUp();
  const words = ['2d', 'moonbell', 'loading', 'unsupported', 'failed', 'slow', 'hidden'];
  for (const word of words) assert.equal(await ask('reportLook', word, 'x'), true, word);
  assert.deepEqual(did, words.map((word) => ['sawLook', word]));
  for (const bad of ['', 'Loading', 'x'.repeat(9999), null, undefined, true, 1, ['failed'], { toString: () => 'failed' }, 'constructor']) {
    assert.equal(await ask('reportLook', bad), false, JSON.stringify(bad)?.slice(0, 40));
  }
  assert.equal(did.length, words.length);
  assert.ok(warnings.every((w) => w.length < 100), 'a page cannot fill the log');
});

test('only our own pages\' top frames are answered', async () => {
  const { did, handlers } = setUp();
  const ours = { url: 'app://aquarium/index.html' };
  for (const event of [{ senderFrame: { url: 'https://example.com/' }, sender: {} }, { senderFrame: { url: 'app://aquarium.example.com/' }, sender: {} },
    { senderFrame: { url: 'app://elsewhere/index.html' }, sender: {} }, { senderFrame: null, sender: { mainFrame: null } }, { senderFrame: ours, sender: { mainFrame: {} } }]) {
    if (event.senderFrame && event.senderFrame !== ours) event.sender.mainFrame = event.senderFrame;
    assert.equal(await handlers.get('aaq:quit')(event), false, JSON.stringify(event.senderFrame));
  }
  assert.deepEqual(did, []);
  assert.equal(await handlers.get('aaq:quit')({ senderFrame: ours, sender: { mainFrame: ours } }), true);
});

test('a call that fails inside main answers false, and the page learns nothing else', async () => {
  const warnings = [];
  const handlers = new Map();
  const shell = { openSaveFolder: () => { throw new Error('C:\\Users\\Keeper is secret'); } };
  registerBridge({ handle: (channel, handler) => handlers.set(channel, handler) }, createCalls(shell), (text) => warnings.push(text));
  const mainFrame = { url: 'app://aquarium/status.html' };
  assert.equal(await handlers.get('aaq:openSaveFolder')({ senderFrame: mainFrame, sender: { mainFrame } }), false);
  assert.equal(warnings.length, 1);
});

for (const result of ['missing', 'failed', 'found']) {
  test('a superseded ' + result + ' listing cannot reject or recheck the old selection', async () => {
    const pending = [];
    const checked = [];
    const { ask, did, warnings } = setUp({
      findSaves: () => new Promise((resolve, reject) => pending.push({ resolve, reject })),
      checkSave: async (save) => {
        checked.push(save.account);
        return { isFile: () => true };
      },
    });
    const old = ask('chooseSave', SAVES[1].file);
    const current = ask('chooseSave', SAVES[0].file);
    pending[1].resolve(SAVES);
    assert.equal(await current, true);
    if (result === 'failed') pending[0].reject(new Error('stale listing failed'));
    else pending[0].resolve(result === 'found' ? SAVES : []);
    assert.deepEqual([await old, warnings, checked, did], [true, [], ['KEEPER'], [['chooseAccount', 'KEEPER']]]);
  });
}

test('a current listing failure still tells Status to restore its selection', async () => {
  const { ask, did, warnings } = setUp({ findSaves: async () => { throw new Error('listing failed'); } });
  assert.equal(await ask('chooseSave', SAVES[0].file), false);
  assert.deepEqual([warnings, did], [['chooseSave refused: listing failed'], []]);
});
