'use strict';
// Starting Windows' own programs (src/main/programs.js), the only module that starts a process: tasklist.exe, rundll32.exe
// and reg.exe, each by its full path in System32, on Windows only. WSL can start Windows programs too, so this box must
// never get that far. Evidence: WSL-verified against a stand-in; the real programs are desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const { EventEmitter } = require('node:events');
const { createPrograms } = require('../../src/main/programs.js');
const { TASKLIST, wowRunning } = require('../../src/main/wow.js');

// answer is what a program that is run says. starts tells how one that is only started begins, as Node tells it: 'spawn', or an
// error.
function setUp({ platform = 'win32', env = { SystemRoot: 'C:\\Windows' }, answer = (done) => done(null, '"Wow.exe","1"\r\n', ''),
  starts = (child) => child.emit('spawn') } = {}) {
  const started = [];
  const execFile = (file, args, options, done) => { started.push({ file, args, options }); answer(done); };
  const spawn = (file, args, options) => {
    started.push({ file, args, options });
    const child = new EventEmitter();
    process.nextTick(starts, child);
    return child;
  };
  return { started, ...createPrograms({ execFile, spawn, env, platform }) };
}

test('tasklist runs from System32 by its full path, with the arguments and options given, and may not hang', async () => {
  const { started, run } = setUp();
  assert.deepEqual(await run(TASKLIST.file, TASKLIST.args, { windowsHide: true }), { stdout: '"Wow.exe","1"\r\n' });
  assert.deepEqual(started, [{ file: 'C:\\Windows\\System32\\tasklist.exe', args: ['/FO', 'CSV', '/NH', '/FI', 'IMAGENAME eq Wow.exe'],
    options: { timeout: 15000, windowsHide: true } }]);
});

test('reg runs from System32 and preserves the original bytes of registry values', async () => {
  const bytes = Buffer.from([0x75, 0xe9, 0x00]);
  const { started, run } = setUp({ answer: (done) => done(null, bytes) });
  const args = ['query', 'HKCU\\Control Panel\\Desktop'];
  assert.deepEqual(await run('reg.exe', args, { windowsHide: true }), { stdout: bytes });
  assert.deepEqual(started, [{ file: 'C:\\Windows\\System32\\reg.exe', args, options: { timeout: 15000, windowsHide: true, encoding: 'buffer' } }]);
});

test('rundll32 is only started, also from System32 and with the caller\'s options: apart from the app, so its dialog outlives the app, and with no time limit', async () => {
  const { started, start } = setUp();
  await start('rundll32.exe', ['desk.cpl,InstallScreenSaver C:\\Apps\\Azeroth Aquarium.scr'], { windowsVerbatimArguments: true });
  assert.deepEqual(started, [{ file: 'C:\\Windows\\System32\\rundll32.exe', args: ['desk.cpl,InstallScreenSaver C:\\Apps\\Azeroth Aquarium.scr'],
    options: { windowsVerbatimArguments: true, detached: true, stdio: 'ignore' } }]);
});

test('starting a program is done once it has started, and fails when it cannot', async () => {
  let child;
  const { start } = setUp({ starts: (c) => { child = c; } });
  let done = false;
  const begun = start('rundll32.exe', [], {}).then(() => { done = true; });
  await new Promise((resolve) => { setImmediate(resolve); });
  assert.equal(done, false, 'not before it has started');
  child.emit('spawn');
  await begun;
  const refused = Object.assign(new Error('spawn EACCES'), { code: 'EACCES' });
  await assert.rejects(setUp({ starts: (c) => c.emit('error', refused) }).start('rundll32.exe', [], {}), refused);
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
  const { started, run, start } = setUp();
  for (const way of [run, start]) {
    for (const file of ['cmd.exe', 'C:\\Windows\\System32\\tasklist.exe', '..\\tasklist.exe', 'TASKLIST.EXE', 'regedit.exe', 'rundll32', '', null]) {
      await assert.rejects(way(file, [], {}), /not a program the companion starts/, String(file));
    }
  }
  assert.deepEqual(started, []);
});

test('off Windows nothing starts at all, so whether WoW runs is unknown', async () => {
  for (const platform of ['linux', 'darwin']) {
    const { started, run, start } = setUp({ platform });
    assert.equal(await wowRunning(run), null, platform);
    await assert.rejects(start('rundll32.exe', [], {}), /exists on Windows only/, platform);
    assert.deepEqual(started, [], platform);
  }
});

test('a tasklist that fails or hangs means unknown too', async () => {
  const { run } = setUp({ answer: (done) => done(new Error('timed out'), '', '') });
  assert.equal(await wowRunning(run), null);
  assert.equal(await wowRunning(setUp().run), true);
});

test('neither program launcher accepts a registry change or shell command', async () => {
  const { started, run, start } = setUp();
  for (const launch of [run, start]) {
    for (const action of ['delete', 'add', 'import']) {
      await assert.rejects(launch('reg.exe', [action, 'HKCU\\Control Panel\\Desktop']), /query/);
    }
    await assert.rejects(launch('reg.exe', ['query', 'HKCU'], { shell: true }), /query/);
  }
  assert.deepEqual(started, []);
});

test('a diagnostic on a successful registry query makes the reply uncertain', async () => {
  const { run } = setUp({ answer: (done) => done(null, Buffer.from('reply'), Buffer.from('warning')) });
  await assert.rejects(run('reg.exe', ['query', 'HKCU']), /registry/);
});
