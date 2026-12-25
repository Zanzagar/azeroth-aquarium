'use strict';
// WSL-verified against simulated reg.exe replies. The Windows registry and console need desktop verification.
const test = require('node:test');
const assert = require('node:assert/strict');
const { createSelection } = require('../../src/main/selection.js');

const DESKTOP = 'HKCU\\Control Panel\\Desktop';
const POLICY = 'HKCU\\Software\\Policies\\Microsoft\\Windows\\Control Panel\\Desktop';
const listing = (key, row) => '\r\n' + key.replace('HKCU', 'HKEY_CURRENT_USER') + '\r\n' + row + '\r\n\r\n';
const setting = (value, type = 'REG_SZ') => listing(DESKTOP, '    ScrnSave.Exe    ' + type + '    ' + value);
const failure = (code) => Object.assign(new Error('Registry read failed'), { code });

function setUp(...replies) {
  const calls = [];
  const run = async (...args) => {
    calls.push(args);
    const stdout = replies.shift();
    if (stdout instanceof Error) throw stdout;
    return { stdout };
  };
  return { calls, ...createSelection({ run }) };
}

test('the ordinary setting retains the path exactly as printed', async () => {
  const path = ' C:\\Apps\\Fish Tank.scr ';
  const { current, calls } = setUp(Buffer.from(setting(path, 'reg_sz')));
  assert.deepEqual(await current(), { type: 'REG_SZ', value: path });
  assert.deepEqual(calls, [['reg.exe', ['query', DESKTOP, '/v', 'SCRNSAVE.EXE'], { windowsHide: true }]]);
});

// Both spellings as measured on Windows 11 on 2026-12-25 (src/main/selection.js), with another account name.
test('the path is the same with and without the quotes that Windows adds on Apply', async () => {
  const path = 'C:\\Users\\Player\\AppData\\Local\\Programs\\AAQ-SP~1\\AZEROT~1\\Azeroth Aquarium.scr';
  const { current } = setUp(Buffer.from(setting(path)), Buffer.from(setting(`"${path}"`)), Buffer.from(setting(`" ${path} "`)));
  assert.deepEqual([await current(), await current(), await current()],
    [{ type: 'REG_SZ', value: path }, { type: 'REG_SZ', value: path }, { type: 'REG_SZ', value: ` ${path} ` }]);
});

test('any quote but one pair around the whole value leaves the selection uncertain', async () => {
  for (const value of ['"C:\\Fish.scr', 'C:\\Fish.scr"', 'C:\\Fi"sh.scr', '"C:\\Fi"sh.scr"', '""C:\\Fish.scr""', '"C:\\Fish.scr" "C:\\Fish.scr"',
    ' "C:\\Fish.scr"', '"C:\\Fish.scr" ', '"C:\\Fish.scr" /s', '""', '"']) {
    assert.equal(await setUp(setting(value)).current(), null, value);
  }
  for (const value of ['"%WinDir%\\Mystify.scr"', '"C:\\Fish.scr"', '""']) {
    assert.equal(await setUp(setting(value, 'REG_EXPAND_SZ')).current(), null, value);
  }
});

test('an expandable selection is uncertain unless it is empty', async () => {
  const { current } = setUp(setting('%WinDir%\\Mystify.scr', 'REG_EXPAND_SZ'), setting('', 'REG_EXPAND_SZ'), setting(''));
  assert.deepEqual([await current(), await current(), await current()], [
    null, { type: 'REG_EXPAND_SZ', value: '' }, { type: 'REG_SZ', value: '' },
  ]);
});

test('lossy or malformed registry output cannot identify the selection', async () => {
  for (const reply of [
    Buffer.from(setting('C:\\café.scr'), 'latin1'), Buffer.from(setting('C:\\魚.scr')),
    setting('C:\\caf?.scr'), setting('C:\\caf\uFFFD.scr'), setting('a\0b'), setting('a\r\nb'),
    [setting('')], setting('', 'REG_BINARY'), setting('').trimEnd(), setting('').replace('Desktop', 'Other'),
  ]) {
    await assert.rejects(setUp(reply).current(), /SCRNSAVE/);
  }
});

test('a complete Desktop listing with non-ASCII wallpaper can establish absence', async () => {
  const row = '    WallPaper    REG_SZ    C:\\café.jpg';
  const { calls, current } = setUp(failure(1), Buffer.from(listing(DESKTOP, row), 'latin1'));
  assert.deepEqual(await current(), { type: null, value: '' });
  assert.deepEqual(calls.at(-1), ['reg.exe', ['query', DESKTOP], { windowsHide: true }]);
});

test('a missing ordinary value needs a readable and unambiguous listing', async () => {
  const row = '    WallPaper    REG_SZ    C:\\café.jpg';
  const good = listing(DESKTOP, row);
  for (const reply of [
    failure(1), listing(DESKTOP, ''), good.slice(0, -2), good.replace('Desktop', 'Hidden'),
    listing(DESKTOP, row + '\r\n    ScrnSave.Exe    REG_SZ    C:\\fish.scr'),
    listing(DESKTOP, row + '\r\n    SCRNSAVE.EXE    broken    REG_SZ    path'),
    listing(DESKTOP, row + '\r\nunexpected'), listing(DESKTOP, row + '\0'),
    listing(DESKTOP, '    SCRNSAVE.EX?    REG_SZ    path'),
    Buffer.from(listing(DESKTOP, '    straße    REG_SZ    path'), 'latin1'),
  ]) {
    await assert.rejects(setUp(failure(1), reply).current(), /Registry read failed/);
  }
  await assert.rejects(setUp(failure('EACCES'), good).current(), { code: 'EACCES' });
});

test('policy requires a listing of the override key with no screensaver value', async () => {
  const clear = listing(POLICY, '    ScreenSaveActive    REG_SZ    1');
  const { calls, checkPolicy } = setUp(clear);
  await checkPolicy();
  assert.deepEqual(calls, [['reg.exe', ['query', POLICY], { windowsHide: true }]]);
  for (const reply of [listing(POLICY, '    ScrnSave.EXE    REG_SZ    '), listing(POLICY, ''), setting('')]) {
    await assert.rejects(setUp(reply).checkPolicy(), /policy/);
  }
  await assert.rejects(setUp(failure('EACCES'), clear).checkPolicy(), { code: 'EACCES' });
});

test('the nearest readable policy parent must exclude the missing child', async () => {
  const windows = 'HKCU\\Software\\Policies\\Microsoft\\Windows';
  const prefix = '\r\nHKEY_CURRENT_USER\\Software\\Policies\\Microsoft\\Windows\\';
  const { checkPolicy, calls } = setUp(failure(1), failure(1), prefix + 'Explorer\r\n');
  await checkPolicy();
  assert.deepEqual(calls.map(([, args]) => args[1]), [POLICY, windows + '\\Control Panel', windows]);
  for (const entry of ['CONTROL PANEL', 'System\\Desktop', '', 'Unknown?', 'Explorer\r\nunexpected']) {
    await assert.rejects(setUp(failure(1), failure(1), prefix + entry + '\r\n').checkPolicy(), /policy/);
  }
});

test('a listing may also include immediate subkeys below the values', async () => {
  const row = '    SCRNSAVE.EXE.bak    REG_SZ    path';
  const reply = listing(DESKTOP, row) + 'HKEY_CURRENT_USER\\Control Panel\\Desktop\\Colors\r\n';
  assert.deepEqual(await setUp(failure(1), reply).current(), { type: null, value: '' });
});

test('a mixed listing cannot hide an incomplete value section', async () => {
  const row = '    WallPaper    REG_SZ    C:\\background.jpg';
  const subkey = 'HKEY_CURRENT_USER\\Control Panel\\Desktop\\Colors\r\n';
  const values = listing(DESKTOP, row);
  for (const reply of [
    values.slice(0, -2) + subkey, // missing the blank line after values
    values + '\r\n' + subkey, values + subkey + '\r\n' + subkey,
    values + subkey + '    Name    REG_SZ    data\r\n',
  ]) {
    await assert.rejects(setUp(failure(1), reply).current(), /Registry read failed/);
  }
});

test('a mixed policy parent listing must exclude the inaccessible child', async () => {
  const parent = 'HKCU\\Software\\Policies\\Microsoft\\Windows\\Control Panel';
  const prefix = parent.replace('HKCU', 'HKEY_CURRENT_USER') + '\\';
  const row = '    Display    REG_DWORD    0x0';
  const values = listing(parent, row);
  const other = prefix + 'Personalization\r\n';
  await setUp(failure(1), values + other).checkPolicy();
  for (const reply of [
    values + other + prefix + 'dESKTOP\r\n', values + prefix + 'Desktop \r\n',
    values + other + prefix + 'PERSONALIZATION\r\n', listing(parent, row + '\r\n' + row.toUpperCase()),
  ]) {
    await assert.rejects(setUp(failure(1), reply).checkPolicy(), /policy/);
  }
});
