'use strict';
// Starting Windows' own programs (src/main/programs.js), the only module that starts a process: tasklist.exe, by its
// full path in System32, on Windows only. WSL can start Windows programs too, so this box must never get that far.
// Evidence: WSL-verified against a stand-in; the real tasklist is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const { createRun } = require('../../src/main/programs.js');
const { TASKLIST, wowRunning } = require('../../src/main/wow.js');

function setUp({ platform = 'win32', env = { SystemRoot: 'C:\\Windows' }, answer = (done) => done(null, '"Wow.exe","1"\r\n', '') } = {}) {
  const started = [];
  const execFile = (file, args, options, done) => { started.push({ file, args, options }); answer(done); };
  return { started, run: createRun({ execFile, env, platform }) };
}

test('tasklist runs from System32 by its full path, with the arguments and options given, and may not hang', async () => {
  const { started, run } = setUp();
  assert.deepEqual(await run(TASKLIST.file, TASKLIST.args, { windowsHide: true }), { stdout: '"Wow.exe","1"\r\n' });
  assert.deepEqual(started, [{ file: 'C:\\Windows\\System32\\tasklist.exe', args: ['/FO', 'CSV', '/NH', '/FI', 'IMAGENAME eq Wow.exe'],
    options: { timeout: 15000, windowsHide: true } }]);
});

test('Windows elsewhere is found through SystemRoot, and the usual place is the fallback', async () => {
  for (const [env, file] of [[{ SystemRoot: 'D:\\WinNT' }, 'D:\\WinNT\\System32\\tasklist.exe'], [{}, 'C:\\Windows\\System32\\tasklist.exe'],
    [{ SystemRoot: 'relative' }, 'C:\\Windows\\System32\\tasklist.exe']]) {
    const { started, run } = setUp({ env });
    await run('tasklist.exe', [], {});
    assert.equal(started[0].file, file);
  }
});

test('no other program starts', async () => {
  const { started, run } = setUp();
  for (const file of ['cmd.exe', 'C:\\Windows\\System32\\tasklist.exe', '..\\tasklist.exe', 'TASKLIST.EXE', 'reg.exe', '', null]) {
    await assert.rejects(run(file, [], {}), /not a program the companion starts/, String(file));
  }
  assert.deepEqual(started, []);
});

test('off Windows nothing starts at all, so whether WoW runs is unknown', async () => {
  for (const platform of ['linux', 'darwin']) {
    const { started, run } = setUp({ platform });
    assert.equal(await wowRunning(run), null, platform);
    assert.deepEqual(started, [], platform);
  }
});

test('a tasklist that fails or hangs means unknown too', async () => {
  const { run } = setUp({ answer: (done) => done(new Error('timed out'), '', '') });
  assert.equal(await wowRunning(run), null);
  assert.equal(await wowRunning(setUp().run), true);
});
