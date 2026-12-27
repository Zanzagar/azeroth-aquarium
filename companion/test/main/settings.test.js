'use strict';
// settings.json (src/main/settings.js): whatever the file holds, the app gets a whole, valid set of settings, each bad
// value replaced by its default and the good ones kept; and the page can change exactly the viewer's three options, to
// true or false only, and the screensaver's display (asap-plan.md sections 3.1 and 3.5). Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32, posix } = require('node:path');
const { parseSettings, formatSettings, withOption, withAccount, withWindow, optionsOf, lookOf } = require('../../src/main/settings.js');

const DEFAULTS = { v: 1, wowFolder: null, account: null, alwaysOnTop: false, borderless: false, noFocus: false,
  screensaverDisplay: null, look: null, window: { display: null, bounds: {} } };
const parse = (value, path = win32) => parseSettings(typeof value === 'string' || value === null ? value : JSON.stringify(value), path);

test('no file, a damaged file or a file of the wrong shape gives the defaults', () => {
  for (const text of [null, '', '{', 'null', '[]', '"x"', '7', '[{"alwaysOnTop":true}]']) {
    assert.deepEqual(parse(text), DEFAULTS, String(text));
  }
});

test('a damaged file can give way to settings already known, instead of the defaults', () => {
  const known = { ...DEFAULTS, noFocus: true, account: 'KEEPER' };
  for (const text of [null, '', '{', '[]', 'null', '7']) assert.deepEqual(parseSettings(text, win32, known), known, String(text));
  assert.deepEqual(parseSettings('{}', win32, known), DEFAULTS, 'a file that reads is the one that counts');
});

test('a whole settings file reads back as written', () => {
  const all = { v: 1, wowFolder: 'D:\\Games\\World of Warcraft\\_forever_', account: '123456789#1', alwaysOnTop: true,
    borderless: true, noFocus: true, screensaverDisplay: '1', look: 'moonbell', window: { display: '2528732444', bounds: { 2528732444: { x: -2560, y: 226, width: 960, height: 600 } } } };
  assert.deepEqual(parse(all), all);
  assert.deepEqual(parse(formatSettings(all)), all);
  assert.match(formatSettings(all), /\n$/);
});

test('a file saved by an editor that puts a byte-order mark first reads the same', () => {
  assert.equal(parse('\uFEFF{"wowFolder":"D:/World of Warcraft/_forever_"}\r\n').wowFolder, 'D:/World of Warcraft/_forever_');
});

test('an option that is not true or false is off, and does not spoil the others', () => {
  for (const bad of ['true', 1, 0, null, {}, []]) {
    assert.deepEqual(parse({ alwaysOnTop: bad, borderless: true, noFocus: bad }), { ...DEFAULTS, borderless: true }, JSON.stringify(bad));
  }
});

test('the screensaver\'s display is an id as the app writes it, or the default, which is the primary display', () => {
  for (const bad of [7, 'left', '', null, '-1', '1; 2', ' 1', true, ['1'], '1'.repeat(21)]) {
    assert.equal(parse({ screensaverDisplay: bad }).screensaverDisplay, null, JSON.stringify(bad));
  }
  assert.equal(parse({ screensaverDisplay: '2528732444' }).screensaverDisplay, '2528732444');
});

test('the screensaver\'s display can also be all of them, by that one word, and nowhere else is it a display', () => {
  const all = withOption(DEFAULTS, 'screensaverDisplay', 'all');
  assert.deepEqual(all, { ...DEFAULTS, screensaverDisplay: 'all' });
  assert.deepEqual(parse(formatSettings(all)), all);
  for (const bad of ['All', 'ALL', 'all ', 'both', ['all']]) {
    assert.equal(parse({ screensaverDisplay: bad }).screensaverDisplay, null, JSON.stringify(bad));
    assert.throws(() => withOption(DEFAULTS, 'screensaverDisplay', bad), /display's id/, JSON.stringify(bad));
  }
  const place = { x: 0, y: 0, width: 800, height: 500 };
  assert.deepEqual(parse({ window: { display: 'all', bounds: { all: place, 1: place } } }).window, { display: null, bounds: { 1: place } });
});

test('a settings.json from before the screensaver keeps all it holds, and gets the default display', () => {
  const { screensaverDisplay, ...older } = { ...DEFAULTS, account: 'KEEPER', noFocus: true, window: { display: '1', bounds: { 1: { x: 0, y: 0, width: 800, height: 500 } } } };
  assert.equal(screensaverDisplay, null);
  assert.deepEqual(parse(older), { ...older, screensaverDisplay: null });
});

test('the tank\'s look is one the app knows, by name; without a choice, or with a name it does not know, it is Moonbell', () => {
  for (const look of ['2d', 'moonbell']) {
    assert.equal(parse({ look }).look, look);
    assert.equal(lookOf(parse({ look })), look);
  }
  for (const unknown of ['prism', 'Moonbell', '2D', '', null, true, 1, ['moonbell'], { name: 'moonbell' }, '__proto__']) {
    assert.equal(parse({ look: unknown, noFocus: true }).look, null, JSON.stringify(unknown));
    assert.equal(parse({ look: unknown, noFocus: true }).noFocus, true, 'and the rest is kept');
    assert.equal(lookOf(parse({ look: unknown })), 'moonbell', JSON.stringify(unknown));
  }
  for (const text of [null, '{}', '{']) assert.equal(lookOf(parse(text)), 'moonbell', String(text));
});

test('the look reaches the file only once the player has picked one, 2D too; no other change writes it', () => {
  const written = (settings) => JSON.parse(formatSettings(settings));
  const moved = withWindow(withAccount(withOption(parse(null), 'borderless', true), 'KEEPER'), { display: '1', bounds: {} });
  assert.equal('look' in written(moved), false);
  assert.equal(parse(formatSettings(moved)).look, null, 'still never chosen');
  for (const look of ['2d', 'moonbell']) {
    const chosen = withOption(moved, 'look', look);
    assert.deepEqual(chosen, { ...moved, look });
    assert.equal(written(chosen).look, look);
    assert.equal(parse(formatSettings(withWindow(chosen, DEFAULTS.window))).look, look, 'and stays through other changes');
  }
});

test('setOption takes only the looks there are', () => {
  for (const value of ['prism', 'Moonbell', '2D', '', null, undefined, true, 1, ['moonbell'], { toString: () => 'moonbell' }]) {
    assert.throws(() => withOption(DEFAULTS, 'look', value), /look must be 2d or moonbell/, JSON.stringify(value));
  }
});

test('names the app does not know are dropped, __proto__ and constructor among them', () => {
  assert.deepEqual(parse('{"extra":1,"__proto__":{"alwaysOnTop":true},"constructor":{"noFocus":true}}'), DEFAULTS);
  assert.equal(({}).alwaysOnTop, undefined);
});

test('the WoW folder must be a full path', () => {
  for (const bad of ['', '   ', 'World of Warcraft\\_forever_', '..\\x', 7, null, ['C:\\x'], 'C:\\x\u0000y']) {
    assert.equal(parse({ wowFolder: bad }).wowFolder, null, JSON.stringify(bad));
  }
  assert.equal(parse({ wowFolder: 'E:\\WoW\\_forever_' }).wowFolder, 'E:\\WoW\\_forever_');
  assert.equal(parse({ wowFolder: '/games/wow' }, posix).wowFolder, '/games/wow');
});

test('an account must be one folder\'s name, so it can never lead anywhere else', () => {
  for (const bad of ['', '.', '..', '..\\..\\x', 'A/B', 'A\\B', 'C:', 'A\u0000', 'A\n', 'A?', 'A*', 'A|', '<A>', '"A"', 'x'.repeat(256), 7, {}]) {
    assert.equal(parse({ account: bad }).account, null, JSON.stringify(bad));
  }
  for (const good of ['123456789#1', 'KEEPER', 'SavedVariables', 'Ämter 2']) assert.equal(parse({ account: good }).account, good);
});

test('window bounds are whole numbers of a usable size, kept per display; a bad one goes alone', () => {
  const good = { x: -2560, y: 226, width: 960, height: 600 };
  const bounds = { 1: good, 2: { ...good, x: 1.5 }, 3: { ...good, width: 10 }, 4: { ...good, height: -1 }, 5: { ...good, y: null },
    6: { ...good, width: 1e9 }, 7: null, 8: [1, 2, 3, 4], 9: { ...good, extra: 'dropped' }, [`1${'0'.repeat(40)}`]: good, side: good };
  assert.deepEqual(parse({ window: { display: '1', bounds } }).window, { display: '1', bounds: { 1: good, 9: good } });
  for (const bad of [7, 'left', '', null, '1; 2']) assert.equal(parse({ window: { display: bad, bounds: {} } }).window.display, null, JSON.stringify(bad));
  for (const bad of [null, 7, []]) assert.deepEqual(parse({ window: bad }).window, DEFAULTS.window, JSON.stringify(bad));
});

test('setOption changes one of the three options and nothing else', () => {
  for (const name of ['alwaysOnTop', 'borderless', 'noFocus']) {
    const on = withOption(DEFAULTS, name, true);
    assert.deepEqual(on, { v: 1, wowFolder: null, account: null, alwaysOnTop: name === 'alwaysOnTop', borderless: name === 'borderless',
      noFocus: name === 'noFocus', screensaverDisplay: null, look: null, window: { display: null, bounds: {} } }, name);
    assert.equal(DEFAULTS[name], false, 'the settings passed in are left alone');
    assert.deepEqual(withOption(on, name, false), DEFAULTS, name);
  }
  assert.deepEqual(optionsOf({ ...DEFAULTS, noFocus: true }), { alwaysOnTop: false, borderless: false, noFocus: true });
});

test('setOption refuses a name that is not an option, and a value that is not true or false', () => {
  for (const name of ['account', 'wowFolder', 'window', 'v', 'AlwaysOnTop', '', '__proto__', 'constructor', 'toString', undefined, null, 7, {}, ['noFocus']]) {
    assert.throws(() => withOption(DEFAULTS, name, true), /no such option/, String(name));
  }
  for (const value of ['true', 1, 0, null, undefined, {}, []]) {
    assert.throws(() => withOption(DEFAULTS, 'noFocus', value), /must be true or false/, JSON.stringify(value));
  }
});

test('setOption changes the screensaver\'s display to another id, and refuses anything that is not one', () => {
  assert.deepEqual(withOption(DEFAULTS, 'screensaverDisplay', '1'), { ...DEFAULTS, screensaverDisplay: '1' });
  for (const value of [1, true, null, undefined, '', 'left', '-1', ['1'], { toString: () => '1' }]) {
    assert.throws(() => withOption(DEFAULTS, 'screensaverDisplay', value), /display's id/, JSON.stringify(value));
  }
});

test('the chosen account and the window\'s place are the app\'s own changes', () => {
  assert.equal(withAccount(DEFAULTS, 'SECOND').account, 'SECOND');
  const window = { display: '1', bounds: { 1: { x: 0, y: 0, width: 800, height: 500 } } };
  assert.deepEqual(withWindow(DEFAULTS, window), { ...DEFAULTS, window });
});

test('only unversioned and v1 settings may be edited', () => {
  for (const v of [2, 0, null, '1', true]) {
    const text = JSON.stringify({ v, noFocus: true });
    assert.equal(parseSettings(text, win32, null), null);
    assert.deepEqual(parse(text), DEFAULTS);
  }
  for (const v of [undefined, 1]) assert.equal(parseSettings(JSON.stringify({ v, noFocus: true }), win32, null).noFocus, true);
});
