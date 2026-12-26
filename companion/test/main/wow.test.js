'use strict';
// Whether WoW is running (src/main/wow.js): the status panel's line, from the process list only (curator-standalone-
// client.md section 6: Curator's app runs tasklist /FO CSV /NH and matches names; companion-data-channel.md section
// 8.3: the process list reads no memory). Evidence: WSL-verified against tasklist-shaped text; the real tasklist output
// on the owner's PC is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const { TASKLIST, parseTasklist, wowRunning } = require('../../src/main/wow.js');

const ROW = '"Wow.exe","23456","Console","1","2,412,344 K"';

test('a Wow.exe row means WoW is running', () => {
  assert.equal(parseTasklist(`${ROW}\r\n`), true);
});

test('the image name matches in any case, and the memory column\'s separators do not matter', () => {
  assert.equal(parseTasklist('"WOW.EXE","23456","Console","1","2 412 344 K"\r\n'), true);
});

test('two clients running (two rows) still mean running', () => {
  assert.equal(parseTasklist(`${ROW}\r\n"Wow.exe","31337","Console","1","1,024 K"\r\n`), true);
});

test('a row after a leading blank line still counts', () => {
  assert.equal(parseTasklist(`\r\n${ROW}\r\n`), true);
});

test('a message that quotes the name is not a row', () => {
  assert.equal(parseTasklist('INFO: no task matches "Wow.exe".\r\n'), false);
});

test('tasklist\'s "no tasks" message means not running, in any language', () => {
  assert.equal(parseTasklist('INFO: No tasks are running which match the specified criteria.\r\n'), false);
  assert.equal(parseTasklist('INFORMATION: Es werden keine Aufgaben mit den angegebenen Kriterien ausgeführt.\r\n'), false);
  assert.equal(parseTasklist(''), false);
});

test('only an image named exactly Wow.exe counts', () => {
  assert.equal(parseTasklist('"WowClassic.exe","23456","Console","1","2,412,344 K"\r\n'), false);
  assert.equal(parseTasklist('"Wow.exe.bak","23456","Console","1","1 K"\r\n'), false);
  assert.equal(parseTasklist('"Notepad.exe","1","Console","1","1 K","Wow.exe"\r\n'), false);
});

test('the check runs tasklist with exactly the documented arguments, hidden', async () => {
  const calls = [];
  const execFile = async (file, args, options) => {
    calls.push({ file, args, windowsHide: options.windowsHide });
    return { stdout: `${ROW}\r\n`, stderr: '' };
  };
  assert.equal(await wowRunning(execFile), true);
  assert.deepEqual(calls, [{ file: 'tasklist.exe', args: ['/FO', 'CSV', '/NH', '/FI', 'IMAGENAME eq Wow.exe'], windowsHide: true }]);
  assert.deepEqual(TASKLIST, { file: 'tasklist.exe', args: ['/FO', 'CSV', '/NH', '/FI', 'IMAGENAME eq Wow.exe'] });
});

test('no matching row from tasklist means not running', async () => {
  const execFile = async () => ({ stdout: 'INFO: No tasks are running which match the specified criteria.\r\n', stderr: '' });
  assert.equal(await wowRunning(execFile), false);
});

test('when tasklist cannot run, whether WoW runs is unknown: null', async () => {
  const execFile = async () => { throw Object.assign(new Error('spawn tasklist.exe ENOENT'), { code: 'ENOENT' }); };
  assert.equal(await wowRunning(execFile), null);
});
