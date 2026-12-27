'use strict';
// The companion's own two files and its folders (src/main/store.js), the only place under src/ that writes: each file is
// written to a temporary file beside it and then renamed over it, in the companion's folder and nowhere else (asap-plan.md
// section 3.2; companion-data-channel.md sections 7 and 8.5). Evidence: WSL-verified, on a real folder here and against a
// recording fs. NTFS's own rename is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const { spawn, spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { Worker } = require('node:worker_threads');

const STORE = path.resolve(__dirname, '../../src/main/store.js');
const { createStore } = require(STORE);
const { ALONE, withWindowsOpen } = require('../helpers/windows-open.js');

const MAKE_ALONE = ALONE | fs.constants.O_CREAT; // how the store asks for its lock

function tempDir(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-store-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  return dir;
}

// Logs every call and passes it on. before(name, args) runs first, and may throw in its place.
function recording(real, before = () => {}) {
  const log = [];
  const api = new Proxy(real, {
    get(target, name) {
      if (typeof target[name] !== 'function') return target[name];
      const call = (real) => (...args) => {
        log.push([name, ...args.filter((a) => typeof a === 'string')]);
        before(name, args);
        return real(...args);
      };
      return Object.assign(call(target[name]), target[name].native && { native: call(target[name].native) });
    },
  });
  return { api, log };
}

// For recording: fails the named call, or only when it is about this path.
const failing = (step, target = null) => (name, args) => {
  if (name === step && (target === null || args[0] === target)) throw Object.assign(new Error(`EIO: ${name}`), { code: 'EIO' });
};

// For recording: the call is refused for this path, as Windows does with ERROR_ACCESS_DENIED.
const refusing = (step, target) => (name, args) => {
  if (name === step && args[0] === target) throw Object.assign(new Error(`EPERM: ${name}`), { code: 'EPERM' });
};

// The same fs, and the descriptors that are open.
function counting(fs) {
  const open = new Set();
  const api = Object.create(fs);
  api.openSync = (...args) => { const fd = fs.openSync(...args); open.add(fd); return fd; };
  api.closeSync = (fd) => { fs.closeSync(fd); open.delete(fd); };
  return { api, open };
}

const WOW = '/nowhere/World of Warcraft/_forever_';
const unexpected = (text) => assert.fail(`it warned: ${text}`);
const storeIn = (dir, rest = {}) => createStore({ dir, wowFolder: () => WOW, fs, path, pid: 4242, warn: unexpected, ...rest });
const keep = (store, text) => store.change('last-good.json', () => text); // stores this text as the backup, whatever is there
const seed = (dir, name, text) => fs.writeFileSync(path.join(dir, name), text); // a file from an earlier run

test('what is written reads back, in a folder made for it, and only the lock is left there besides', (t) => {
  const dir = path.join(tempDir(t), 'AzerothAquarium');
  const store = storeIn(dir);
  assert.equal(store.read('settings.json'), null);
  store.change('settings.json', () => '{"v":1}\n');
  keep(store, 'é');
  store.change('settings.json', () => '{"v":1,"a":2}\n');
  assert.equal(store.read('settings.json'), '{"v":1,"a":2}\n');
  assert.equal(store.read('last-good.json'), 'é');
  assert.deepEqual(fs.readdirSync(dir).sort(), ['last-good.json', 'settings.json', 'settings.lock']);
});

test('a backup goes under the lock to a temporary file in the same folder, which stays open until it has taken the old file\'s place in one step', (t) => {
  const dir = tempDir(t);
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api });
  const [file, temp, lock] = ['last-good.json', 'last-good.json.4242.0.tmp', 'settings.lock'].map((name) => path.join(dir, name));
  for (const text of ['new', 'newer']) {
    log.length = 0;
    keep(store, text);
    const changes = log.filter(([name, target]) => name !== 'realpathSync' && (name !== 'lstatSync' || target === temp));
    assert.deepEqual(changes, [['mkdirSync', dir], ['openSync', lock], ['readFileSync', file, 'utf8'],
      ['mkdirSync', dir], ['openSync', temp, 'wx'], ['lstatSync', temp], ['fstatSync'], ['ftruncateSync'], ['writeSync'], ['fsyncSync'], ['mkdirSync', dir], ['lstatSync', temp], ['fstatSync'],
      ['readFileSync', file, 'utf8'], ['renameSync', temp, file], ['closeSync'], ['closeSync']]);
  }
});

// What may stand at the name of a temporary file and not be this run's: put at temp, with another file elsewhere.
const PLANTS = {
  'a file': (temp, other) => fs.copyFileSync(other, temp),
  'a link to another file': (temp, other) => fs.symlinkSync(other, temp),
  'a second name of another file': (temp, other) => fs.linkSync(other, temp),
};

// The companion's folder, the player's file outside it, and what a store said.
function besideAnother(t) {
  const root = tempDir(t);
  const dir = path.join(root, 'AzerothAquarium');
  const other = path.join(root, 'AzerothAquarium.lua');
  fs.mkdirSync(dir);
  fs.writeFileSync(other, 'the player\'s save');
  const warnings = [];
  return { dir, other, temp: path.join(dir, 'last-good.json.4242.0.tmp'), warnings, warn: (text) => warnings.push(text) };
}

for (const [what, plant] of Object.entries(PLANTS)) {
  for (const late of [false, true]) {
    test(`${what} at the temporary file's name, ${late ? 'there in the last moment' : 'left there before'}, is neither removed nor written through: the write takes the next number`, (t) => {
      const { dir, other, temp, warnings, warn } = besideAnother(t);
      let planted;
      let armed = false;
      const put = () => { plant(temp, other); planted = fs.lstatSync(temp).ino; };
      const { api } = recording(fs, (name, [file]) => { if (armed && name === 'openSync' && file === temp && !planted) put(); });
      const store = storeIn(dir, { fs: api, warn });
      keep(store, 'old'); // this run had a file of that name before, and has published it
      if (!late) put();
      armed = true;
      keep(store, 'new');
      assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir)], ['new', ['last-good.json', 'last-good.json.4242.0.tmp', 'settings.lock']]);
      assert.ok(fs.lstatSync(path.join(dir, 'last-good.json')).isFile());
      assert.deepEqual([fs.lstatSync(temp).ino, fs.readFileSync(temp, 'utf8'), fs.readFileSync(other, 'utf8')], [planted, 'the player\'s save', 'the player\'s save']);
      keep(store, 'newer');
      assert.deepEqual([store.read('last-good.json'), warnings], ['newer', [`${temp} was there already and was left alone`]], 'said once');
    });
  }
}

// What can happen at the name of the temporary file while it is open: moved is another name in the same folder.
const SWAPS = {
  ...Object.fromEntries(Object.entries(PLANTS).map(([what, plant]) => [`${what} in its place`, (temp, other, moved) => { fs.renameSync(temp, moved); plant(temp, other); }])),
  'a link to that very file in its place': (temp, _other, moved) => { fs.renameSync(temp, moved); fs.symlinkSync(moved, temp); },
  'a folder in its place': (temp, _other, moved) => { fs.renameSync(temp, moved); fs.mkdirSync(temp); },
  'a new file after it was deleted': (temp) => { fs.rmSync(temp); fs.writeFileSync(temp, 'somebody else\'s'); },
  'nothing in its place': (temp) => fs.rmSync(temp),
};

for (const [what, swap] of Object.entries(SWAPS)) {
  for (const when of ['before the next write', 'as that flushes it']) {
    test(`${what} ${when}: nothing there is written to, published or removed, and the same write makes a new file and says so`, (t) => {
      const { dir, other, temp, warnings, warn } = besideAnother(t);
      const look = () => [temp, other].map((file) => {
        const entry = fs.lstatSync(file, { throwIfNoEntry: false });
        return entry && [entry.ino, entry.isSymbolicLink() ? fs.readlinkSync(file) : entry.isDirectory() || fs.readFileSync(file, 'utf8')];
      });
      let there = null;
      let step = null;
      const change = () => { step = null; swap(temp, other, path.join(dir, 'moved')); there = look(); };
      let refused = true;
      const { api, open } = counting(recording(fs, (name) => {
        if (refused) failing('renameSync')(name);
        if (name === step) change();
      }).api);
      const store = storeIn(dir, { warn, fs: api });
      assert.throws(() => keep(store, 'half'), /EIO/);
      refused = false;
      if (when === 'before the next write') change();
      else step = 'fsyncSync';
      keep(store, 'new');
      assert.deepEqual([store.read('last-good.json'), look(), open.size], ['new', there, 0]);
      assert.ok(fs.lstatSync(path.join(dir, 'last-good.json')).isFile());
      keep(store, 'newer');
      assert.deepEqual([store.read('last-good.json'), look(), warnings], ['newer', there, [`${temp} is no longer this run's file, so what is there was left alone`]], 'said once');
      assert.deepEqual(fs.readdirSync(dir).filter((name) => name.includes('.4242.')), there[0] ? ['last-good.json.4242.0.tmp'] : []);
    });
  }
}

test('a write whose new file is taken away as well fails, keeps the old backup and holds nothing open; one left in peace works', (t) => {
  const { dir, temp, warnings, warn } = besideAnother(t);
  let taking = false;
  const { api, open } = counting(recording(fs, (name) => {
    if (taking && name === 'fsyncSync') for (const file of fs.readdirSync(dir)) if (file.endsWith('.tmp')) fs.rmSync(path.join(dir, file));
  }).api);
  const store = storeIn(dir, { fs: api, warn });
  keep(store, 'old');
  taking = true;
  assert.throws(() => keep(store, 'new'), { message: `${temp.replace('.0.', '.1.')} is no longer this run's file, so what is there was left alone` });
  assert.deepEqual([store.read('last-good.json'), open.size, warnings.length], ['old', 0, 1]);
  taking = false;
  keep(store, 'new');
  assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size, warnings.length], ['new', ['last-good.json', 'settings.lock'], 0, 1]);
});

test('what has the temporary file\'s name is this run\'s own only as a file with the same volume and number, to the last digit', (t) => {
  const own = { dev: 2n ** 60n, ino: 2n ** 60n }; // Windows has numbers this long, and a double would round them
  for (const [what, differs] of [['itself', {}], ['another volume', { dev: own.dev + 1n }], ['another number', { ino: own.ino + 1n }], ['no file', { isFile: () => false }]]) {
    const { dir, temp, warnings, warn } = besideAnother(t);
    const numbers = (marks, options) => ({ ...marks, ...(options?.bigint ? {} : { dev: Number(marks.dev), ino: Number(marks.ino) }) });
    const api = Object.create(fs);
    api.fstatSync = (_fd, options) => numbers(own, options);
    api.lstatSync = (file, options) => {
      if (!file.endsWith('.tmp')) return fs.lstatSync(file, options);
      return numbers({ ...own, isFile: () => true, ...(file === temp ? differs : {}) }, options);
    };
    const store = storeIn(dir, { fs: api, warn });
    keep(store, 'new');
    const refused = what === 'itself' ? 0 : 1;
    assert.deepEqual([store.read('last-good.json'), warnings.length, fs.existsSync(temp)], ['new', refused, refused === 1], what);
  }
});

// --- The lock of a change: settings.lock, opened alone. Windows shares it with nobody, and closes it when the program that
// has it ends (owner-forks.md#decided-spyglass-lock-2026-12-25). Linux ignores that flag, so here the rule comes from the
// helpers.
const LOCKED = ['settings.json', 'settings.lock']; // what a change leaves in the folder
const never = () => assert.fail('it waited');

for (const first of [true, false]) {
  for (const [when, step, stored] of [['at the flush', 'fsyncSync', false], ['before the rename', 'renameSync', false], ['right after the rename', 'closeSync', true]]) {
    test(`a program ended ${when} of ${first ? 'a first' : 'a later'} save blocks nothing: the next copy saves at once`, () => {
      const { createMemoryFs, unknownCalls } = require('../helpers/memory-fs.js');
      const memory = createMemoryFs(() => 0);
      const [dir, file] = ['C:\\AzerothAquarium', 'C:\\AzerothAquarium\\settings.json'];
      const copy = (disk, pid) => storeIn(dir, { fs: disk, path: path.win32, wowFolder: () => 'C:\\WoW', pid, sleep: never, warn: () => {} });
      if (!first) memory.put(file, 'old');
      const program = memory.program();
      let held = false;
      const { api } = recording(program.fs, (name) => {
        if (name !== step || held) return;
        assert.throws(() => copy(memory.fs, 2).change('settings.json', () => null, first), /it waited/);
        held = true;
        program.end();
      });
      try { copy(api, 1).change('settings.json', () => 'half', first); } catch (err) { assert.equal(err.code, 'ENDED'); }
      const before = stored ? 'half' : first ? null : 'old';
      assert.deepEqual([held, memory.text(file)], [true, before]);
      assert.equal(copy(memory.fs, 2).change('settings.json', (text) => `${text} and new`, first), true);
      assert.equal(memory.text(file), `${before} and new`);
      assert.deepEqual(memory.list(), [...(stored ? [] : [`${file}.1.0.tmp`]), file, `${dir}\\settings.lock`].sort());
      assert.deepEqual(unknownCalls(), []);
    });
  }
}

test('the lock folder of an older version, with a file in it, neither blocks a save nor is touched', (t) => {
  const dir = tempDir(t);
  const old = path.join(dir, 'settings.json.lock');
  fs.mkdirSync(old);
  fs.writeFileSync(path.join(old, '99.tmp'), 'half of');
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api, sleep: never });
  assert.equal(store.change('settings.json', () => 'one', true), true);
  assert.equal(store.change('settings.json', (text) => `${text} two`, false), true);
  assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir), fs.readFileSync(path.join(old, '99.tmp'), 'utf8')], ['one two', ['settings.json', 'settings.json.lock', 'settings.lock'], 'half of']);
  assert.deepEqual(log.filter(([, target]) => target?.startsWith(old)), []);
});

test('while one copy changes the settings, another waits half a second at most and stores nothing; its next try works', (t) => {
  const dir = tempDir(t);
  const drive = withWindowsOpen(fs);
  let waited = 0;
  const [slow, quick] = [1, 2].map((pid) => storeIn(dir, { fs: drive, pid, sleep: (ms) => { waited += ms; } }));
  for (const first of [true, false]) {
    waited = 0;
    const before = slow.read('settings.json');
    assert.equal(slow.change('settings.json', (text) => {
      assert.throws(() => quick.change('settings.json', never, first), { message: 'settings.lock is open in another copy of the app', busy: true });
      assert.deepEqual([slow.read('settings.json'), waited], [before, 500]);
      return `${text} slow`;
    }, first), true);
    assert.equal(quick.change('settings.json', (text) => `${text} quick`, false), true);
    assert.deepEqual([slow.read('settings.json'), waited, fs.readdirSync(dir)], [`${before} slow quick`, 500, LOCKED]);
  }
});

for (const call of ['openSync', 'lstatSync']) {
  test(`a lock that is given back during the wait is taken, and the change goes on: busy at ${call}`, (t) => {
    const dir = tempDir(t);
    const lock = path.join(dir, 'settings.lock');
    let waits = 0;
    const busy = (name, [target]) => { if (name === call && target === lock && waits < 50) throw Object.assign(new Error('EBUSY'), { code: 'EBUSY' }); };
    const store = storeIn(dir, { fs: recording(fs, busy).api, sleep: () => { waits += 1; } });
    assert.equal(store.change('settings.json', () => 'new', true), true);
    assert.deepEqual([waits, store.read('settings.json'), fs.readdirSync(dir)], [50, 'new', LOCKED]);
  });
}

test('the lock is one empty file, never written, that stays; and no change removes or links anything', (t) => {
  const dir = tempDir(t);
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api });
  const look = () => { const { ino, size } = fs.lstatSync(path.join(dir, 'settings.lock')); return [ino, size]; };
  store.change('settings.json', () => 'one', true);
  const made = look();
  assert.equal(made[1], 0);
  store.change('settings.json', (text) => `${text} two`, false);
  assert.deepEqual([look(), store.read('settings.json'), fs.readdirSync(dir)], [made, 'one two', LOCKED]);
  fs.writeFileSync(path.join(dir, 'settings.lock'), 'somebody\'s');
  store.change('settings.json', (text) => `${text} three`, false);
  assert.deepEqual([store.read('settings.json'), fs.readFileSync(path.join(dir, 'settings.lock'), 'utf8')], ['one two three', 'somebody\'s']);
  assert.deepEqual(log.filter(([name]) => /^(?:rm|unlink|link)/.test(name)), []);
});

// What may stand at the name of the lock and not be a lock, and how the save is refused then.
const OBSTACLES = {
  'a folder': [(lock) => { fs.mkdirSync(lock); fs.writeFileSync(path.join(lock, 'keep.txt'), 'theirs'); }, /settings\.lock is not a file, and was left alone$/],
  'a link to a file': [(lock, other) => fs.symlinkSync(other, lock), /settings\.lock is not a file, and was left alone$/],
  'a link to a folder': [(lock, other) => fs.symlinkSync(path.dirname(other), lock), /settings\.lock is not a file, and was left alone$/],
  'a link that leads nowhere': [(lock, other) => fs.symlinkSync(`${other}.gone`, lock), /settings\.lock is not a file, and was left alone$/],
  'a file that may not be opened': [(lock) => fs.writeFileSync(lock, 'theirs'), { code: 'EPERM' }],
};
for (const [what, [put, error]] of Object.entries(OBSTACLES)) {
  test(`${what} at the name of the lock: a save fails at once and leaves it as it is, and works once it is gone`, (t) => {
    const { dir, other, warn } = besideAnother(t);
    const lock = path.join(dir, 'settings.lock');
    seed(dir, 'settings.json', 'old');
    put(lock, other);
    const look = () => [fs.lstatSync(lock).ino, fs.lstatSync(lock).isFile() ? fs.readFileSync(lock, 'utf8') : fs.lstatSync(lock).isDirectory() ? fs.readdirSync(lock) : fs.readlinkSync(lock)];
    const there = [look(), fs.readdirSync(path.dirname(dir)), fs.readFileSync(other, 'utf8')];
    const { api } = recording(withWindowsOpen(fs), (name, args) => { if (what.includes('may not') && fs.existsSync(lock)) refusing('openSync', lock)(name, args); });
    const store = storeIn(dir, { fs: api, warn, sleep: never });
    assert.throws(() => store.change('settings.json', never, false), error);
    assert.deepEqual([[look(), fs.readdirSync(path.dirname(dir)), fs.readFileSync(other, 'utf8')], store.read('settings.json'), fs.readdirSync(dir)], [there, 'old', LOCKED]);
    fs.rmSync(lock, { recursive: true });
    assert.equal(store.change('settings.json', (text) => `${text} and new`, false), true);
    assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir)], ['old and new', LOCKED]);
  });
}

test('a lock that cannot be closed is reported once, and the change it was for is stored and not made again', (t) => {
  const dir = tempDir(t);
  const warnings = [];
  const api = Object.create(fs);
  let lock = null;
  api.openSync = (name, ...rest) => { const fd = fs.openSync(name, ...rest); if (name.endsWith('.lock')) lock = fd; return fd; };
  api.closeSync = (fd) => { fs.closeSync(fd); if (fd === lock) throw new Error('EIO: closeSync'); };
  const store = storeIn(dir, { fs: api, warn: (text) => warnings.push(text) });
  let edits = 0;
  assert.equal(store.change('settings.json', () => { edits += 1; return 'new'; }, true), true);
  assert.deepEqual([edits, store.read('settings.json'), warnings], [1, 'new', ['settings.lock could not be closed: EIO: closeSync']]);
});

test('a folder that starts to lead into the WoW folder while a change waits for the lock: nothing is made there', (t) => {
  const root = tempDir(t);
  const [dir, own, wow] = ['AzerothAquarium', 'Own', '_forever_'].map((name) => path.join(root, name));
  for (const folder of [own, wow]) fs.mkdirSync(folder);
  fs.symlinkSync(own, dir);
  const drive = withWindowsOpen(fs);
  const held = drive.openSync(path.join(dir, 'settings.lock'), MAKE_ALONE);
  const store = storeIn(dir, { fs: drive, wowFolder: () => wow, sleep: () => { fs.unlinkSync(dir); fs.symlinkSync(wow, dir); } });
  assert.throws(() => store.change('settings.json', never, true), /inside the WoW folder/);
  assert.deepEqual(fs.readdirSync(wow), []);
  drive.closeSync(held);
});

test('a folder that starts to lead into the WoW folder while that one is looked up: nothing is made there, not even the lock', (t) => {
  const root = tempDir(t);
  const [dir, own, wow] = ['AzerothAquarium', 'Own', 'Game'].map((name) => path.join(root, name));
  for (const folder of [own, wow]) fs.mkdirSync(folder);
  fs.symlinkSync(own, dir);
  const api = Object.create(fs);
  let switched = false;
  api.realpathSync = { native(target) {
    if (target === wow && !switched) {
      switched = true;
      fs.unlinkSync(dir);
      fs.symlinkSync(wow, dir);
    }
    return fs.realpathSync.native(target);
  } };
  assert.throws(() => keep(storeIn(dir, { fs: api, wowFolder: () => [own + '.gone', wow] }), 'new'), /inside the WoW folder/);
  assert.deepEqual([fs.readdirSync(wow), fs.readdirSync(own)], [[], []]);
});

test('a folder that leads elsewhere by the time a change is written: the lock counts only where it was taken, so nothing is replaced there', (t) => {
  const root = tempDir(t);
  const [dir, own, other] = ['AzerothAquarium', 'Own', 'Other'].map((name) => path.join(root, name));
  for (const folder of [own, other]) { fs.mkdirSync(folder); fs.writeFileSync(path.join(folder, 'settings.json'), 'the same'); }
  fs.symlinkSync(own, dir);
  let switched = false;
  const { api } = recording(withWindowsOpen(fs), (name) => {
    if (name !== 'fsyncSync' || switched) return;
    switched = true;
    fs.unlinkSync(dir);
    fs.symlinkSync(other, dir);
  });
  const store = storeIn(dir, { fs: api, warn: () => {}, sleep: never });
  const save = () => store.change('settings.json', (text) => `${text} and mine`, false);
  assert.throws(save, { message: `${dir} leads to another folder than when the change began` });
  assert.deepEqual([own, other].map((folder) => fs.readFileSync(path.join(folder, 'settings.json'), 'utf8')), ['the same', 'the same']);
  assert.equal(save(), true, 'the next try has the lock of that folder');
  assert.equal(fs.readFileSync(path.join(other, 'settings.json'), 'utf8'), 'the same and mine');
});

for (const name of ['last-good.json', 'settings.json']) {
  const save = (store, text) => store.change(name, () => text);
  for (const place of [name, 'another.json']) {
    test(`the temporary file of ${name} that somebody renamed to ${place} between two writes is not written to any more`, (t) => {
      const dir = tempDir(t);
      const moved = path.join(dir, place);
      let step = 'renameSync';
      const { api, open } = counting(recording(fs, (call) => failing(step)(call)).api);
      const store = storeIn(dir, { fs: api, warn: () => {} });
      assert.throws(() => save(store, 'half'), /EIO/);
      fs.renameSync(path.join(dir, `${name}.4242.0.tmp`), moved);
      step = 'writeSync'; // as on a full disk: by then the file that is written to has been emptied
      assert.throws(() => save(store, 'new'), /EIO/);
      assert.equal(fs.readFileSync(moved, 'utf8'), 'half');
      step = null;
      save(store, 'newer');
      assert.deepEqual([store.read(name), fs.readFileSync(moved, 'utf8'), open.size], ['newer', place === name ? 'newer' : 'half', 0]);
    });
  }
}

for (const name of ['last-good.json', 'settings.json']) {
  test(`a folder that leads elsewhere right after the lock was taken: ${name} there is not replaced, and the next try has the lock of that folder`, (t) => {
    const root = tempDir(t);
    const [dir, own, other] = ['AzerothAquarium', 'Own', 'Other'].map((folder) => path.join(root, folder));
    for (const folder of [own, other]) { fs.mkdirSync(folder); fs.writeFileSync(path.join(folder, name), 'theirs'); }
    fs.symlinkSync(own, dir);
    const api = Object.create(fs);
    api.openSync = (file, ...rest) => {
      const fd = fs.openSync(file, ...rest);
      if (file.endsWith('.lock') && fs.readlinkSync(dir) === own) { fs.unlinkSync(dir); fs.symlinkSync(other, dir); }
      return fd;
    };
    const store = storeIn(dir, { fs: api });
    assert.throws(() => store.change(name, () => 'mine'), { message: `${dir} leads to another folder than when the change began` });
    assert.deepEqual([own, other].map((folder) => fs.readFileSync(path.join(folder, name), 'utf8')), ['theirs', 'theirs']);
    assert.equal(store.change(name, (text) => `${text} and mine`), true);
    assert.deepEqual([own, other].map((folder) => fs.readFileSync(path.join(folder, name), 'utf8')), ['theirs', 'theirs and mine']);
  });
}

test('a folder that leads elsewhere right after the lock was taken: what is there cannot make a change unnecessary', (t) => {
  const root = tempDir(t);
  const [dir, own, other] = ['AzerothAquarium', 'Own', 'Other'].map((folder) => path.join(root, folder));
  for (const [folder, text] of [[own, '7'], [other, '9']]) { fs.mkdirSync(folder); fs.writeFileSync(path.join(folder, 'last-good.json'), text); }
  fs.symlinkSync(own, dir);
  const api = Object.create(fs);
  api.openSync = (file, ...rest) => {
    const fd = fs.openSync(file, ...rest);
    if (file.endsWith('.lock') && fs.readlinkSync(dir) === own) { fs.unlinkSync(dir); fs.symlinkSync(other, dir); }
    return fd;
  };
  const store = storeIn(dir, { fs: api });
  assert.throws(() => store.change('last-good.json', (text) => (text === '9' ? null : '8')), { message: `${dir} leads to another folder than when the change began` });
});

test('a folder that leads into the WoW folder by the last look at the file: nothing there is replaced, whatever has the same names', (t) => {
  const root = tempDir(t);
  const [dir, own, wow] = ['AzerothAquarium', 'Own', 'Game'].map((folder) => path.join(root, folder));
  for (const folder of [own, wow]) { fs.mkdirSync(folder); fs.writeFileSync(path.join(folder, 'last-good.json'), 'old'); }
  const temp = path.join(wow, 'last-good.json.4242.0.tmp');
  fs.writeFileSync(temp, 'theirs');
  fs.symlinkSync(own, dir);
  const api = Object.create(fs);
  let reads = 0;
  api.readFileSync = (...args) => {
    const text = fs.readFileSync(...args);
    if (++reads === 2) { fs.unlinkSync(dir); fs.symlinkSync(wow, dir); }
    return text;
  };
  const { api: counted, open } = counting(api);
  t.after(() => { for (const fd of open) fs.closeSync(fd); });
  assert.throws(() => keep(storeIn(dir, { fs: counted, wowFolder: () => wow }), 'new'), { message: `${dir} leads to another folder than when the change began` });
  assert.deepEqual([fs.readFileSync(path.join(wow, 'last-good.json'), 'utf8'), fs.readFileSync(temp, 'utf8')], ['old', 'theirs']);
});

for (const when of ['while the lock is waited for', 'between the look at the lock and its opening']) test(`a folder that leads elsewhere only ${when}: no lock is taken there, and nothing is replaced under it`, (t) => {
  const root = tempDir(t);
  const [dir, own, other] = ['AzerothAquarium', 'Own', 'Other'].map((folder) => path.join(root, folder));
  for (const folder of [own, other]) { fs.mkdirSync(folder); fs.writeFileSync(path.join(folder, 'last-good.json'), 'theirs'); }
  const lead = (folder) => { fs.rmSync(dir, { force: true }); fs.symlinkSync(folder, dir); };
  lead(own);
  const drive = withWindowsOpen(fs);
  const held = drive.openSync(path.join(own, 'settings.lock'), MAKE_ALONE); // by another copy, all the time
  const api = Object.create(drive);
  api.openSync = (file, ...rest) => { const fd = drive.openSync(file, ...rest); if (file.endsWith('.lock')) lead(own); return fd; };
  if (when.startsWith('between')) api.lstatSync = (file, ...rest) => { if (file.endsWith('.lock')) lead(other); return fs.lstatSync(file, ...rest); };
  const store = storeIn(dir, { fs: api, sleep: () => lead(other) });
  assert.throws(() => keep(store, 'mine'), { message: `${dir} leads to another folder than when the change began` });
  assert.deepEqual([fs.readFileSync(path.join(own, 'last-good.json'), 'utf8'), fs.readdirSync(other)], ['theirs', ['last-good.json']]);
  drive.closeSync(held);
});

// The shell protects the settings it was told of, for the whole session. A folder that cannot be looked at for a moment must
// not hide what the last read has just seen, or the next try could find a repaired file and write over it.
test('a file that changed during the flush is reported, also when the folder cannot be looked at right after', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  fs.writeFileSync(file, 'old');
  let flushed = false, seen = false;
  const { api } = recording(fs, (name, args) => {
    if (name === 'renameSync') assert.fail('nothing may be published');
    if (name === 'fsyncSync' && !flushed) { flushed = true; fs.writeFileSync(file, 'newer'); }
    if (flushed && name === 'readFileSync' && args[0] === file) seen = true;
    if (seen && name === 'realpathSync') throw Object.assign(new Error('EACCES: realpath'), { code: 'EACCES' });
  });
  const asked = [];
  const store = storeIn(dir, { fs: api, warn: () => {} });
  assert.equal(store.change('settings.json', () => 'mine', false, (text) => { asked.push(text); return text === 'old'; }), false);
  assert.equal(asked.at(-1), 'newer');
  assert.equal(fs.readFileSync(file, 'utf8'), 'newer');
});

// Real threads, each a copy of the app. In each round they start together, and each tries once to add 1 to the number in the
// file. Gives each round's [changes made, the number, what is left in the folder].
async function race(t, { copies, rounds, wait }) {
  const dir = tempDir(t);
  const script = `
    const fs = require('node:fs');
    const { parentPort, workerData: { copy, shared } } = require('node:worker_threads');
    const { createStore } = require(${JSON.stringify(STORE)});
    const [HERE, STARTS, MADE, HELD] = [0, 1, 2, 3];
    const dir = ${JSON.stringify(dir)};
    // Only the no-wait stress test overrides the store's normal lock delays.
    const sleep = ${wait} ? undefined : () => {};
    // Windows opens the lock for one copy at a time. Linux ignores that flag, so a number the threads share plays it.
    let lock = null;
    const disk = Object.assign(Object.create(fs), {
      openSync(name, flags) {
        if (!(flags & ${ALONE})) return fs.openSync(name, flags);
        if (Atomics.compareExchange(shared, HELD, 0, 1) !== 0) throw Object.assign(new Error('EBUSY'), { code: 'EBUSY' });
        lock = fs.openSync(name, flags);
        return lock;
      },
      closeSync(fd) {
        fs.closeSync(fd);
        if (fd !== lock) return;
        lock = null;
        Atomics.store(shared, HELD, 0);
      },
    });
    // The stress test does not flush either: that takes longer than all of its tries for the lock.
    if (!${wait}) disk.fsyncSync = () => {};
    const store = createStore({ dir, wowFolder: () => ${JSON.stringify(WOW)}, pid: copy, sleep, fs: disk });
    function together() { // waits until every copy is here
      const start = Atomics.load(shared, STARTS);
      if (Atomics.add(shared, HERE, 1) === ${copies - 1}) {
        Atomics.store(shared, HERE, 0);
        Atomics.add(shared, STARTS, 1);
        Atomics.notify(shared, STARTS);
      }
      while (Atomics.load(shared, STARTS) === start) Atomics.wait(shared, STARTS, start); // a late call may wake it too early
    }
    for (let round = 0; round < ${rounds}; round += 1) {
      if (copy === 0) {
        Atomics.store(shared, MADE, 0);
        fs.writeFileSync(dir + '/settings.json', '0');
      }
      together();
      try {
        const saved = store.change('settings.json', (text) => {
          // Hold the first edit long enough to exercise the other writers' wait.
          if (${wait} && round === 0 && text === '0') Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 100);
          return String(Number(text) + 1);
        });
        if (saved !== true) throw new Error('The concurrent edit was refused');
        Atomics.add(shared, MADE, 1);
      } catch (err) {
        if (!/another copy/.test(err.message)) throw err;
      }
      together();
      if (copy === 0) parentPort.postMessage([Atomics.load(shared, MADE), Number(store.read('settings.json')), fs.readdirSync(dir)]);
    }`;
  const shared = new Int32Array(new SharedArrayBuffer(16));
  const threads = Array.from({ length: copies }, (_, copy) => new Worker(script, { eval: true, workerData: { copy, shared } }));
  t.after(() => Promise.all(threads.map((thread) => thread.terminate()))); // or, when one fails, the rest would wait for it for ever
  const seen = [];
  threads[0].on('message', (round) => seen.push(round));
  await Promise.all(threads.map((thread) => new Promise((resolve, reject) => { thread.on('error', reject).on('exit', resolve); })));
  assert.equal(seen.length, rounds);
  return seen;
}

test('however many copies are at it at once, and however often one overtakes another, every change made is in the file, and no other', async (t) => {
  const seen = await race(t, { copies: 4, rounds: 100, wait: false }); // with no waiting, they overtake each other all the time
  for (const [made, number, left] of seen) assert.deepEqual([number, left], [made, LOCKED]);
  assert.ok(seen.reduce((sum, [made]) => sum + made, 0) > seen.length, 'most of the time somebody gets in');
});

test('with normal lock delays all four copies save, though the first edit is slow', async (t) => {
  assert.deepEqual(await race(t, { copies: 4, rounds: 5, wait: true }), Array(5).fill([4, 4, LOCKED]));
});

test('only a busy lock is waited for: any other refusal is an error at once', (t) => {
  const dir = tempDir(t);
  const at = (name) => path.join(dir, name);
  const temp = 'settings.json.4242.0.tmp';
  const change = (store) => store.change('settings.json', () => 'new');
  for (const [call, target, act, left] of [
    ['realpathSync', dir, change, ['settings.json']],
    ['mkdirSync', dir, change, ['settings.json']],
    ['lstatSync', at('settings.lock'), change, ['settings.json']],
    ['openSync', at('settings.lock'), change, ['settings.json']],
    ['openSync', at(temp), change, LOCKED],
    ['renameSync', at(temp), change, ['settings.json', temp, 'settings.lock']],
    ['realpathSync', at('viewer'), (store) => store.makeFolder('viewer'), ['settings.json', temp, 'settings.lock']],
  ]) {
    seed(dir, 'settings.json', 'old');
    const store = storeIn(dir, { fs: recording(fs, refusing(call, target)).api, sleep: never });
    assert.throws(() => act(store), { code: 'EPERM' }, `${call} ${target}`);
    assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir)], ['old', left], `${call} ${target}`);
  }
});

test('a change that fails gives the lock back, and the file is as it was', (t) => {
  const dir = tempDir(t);
  const drive = withWindowsOpen(fs);
  const [store, other] = [4242, 99].map((pid) => storeIn(dir, { pid, fs: drive, sleep: never }));
  seed(dir, 'settings.json', 'old');
  assert.throws(() => store.change('settings.json', () => { throw new Error('no'); }), /no/);
  assert.equal(store.read('settings.json'), 'old');
  other.change('settings.json', (text) => `${text} and new`);
  assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir)], ['old and new', LOCKED]);
});

// The backup of the tank is retried at every look at a save for as long as it fails, and what it leaves is never removed by its name
// (owner-forks.md#decided-spyglass-cleanup-handle-2026-12-18).
for (const step of ['ftruncateSync', 'writeSync', 'fsyncSync', 'lstatSync', 'fstatSync', 'renameSync']) {
  test(`a write whose ${step} fails keeps the old file whole and one temporary file, however often; the next good one uses that up`, (t) => {
    const dir = tempDir(t);
    seed(dir, 'last-good.json', 'the last good copy');
    let full = true;
    const recorded = recording(fs, (name, [target, bytes]) => {
      if (!full || name !== step || (name === 'lstatSync' && !target.endsWith('.tmp'))) return;
      if (name === 'writeSync') fs.writeSync(target, bytes, 0, 9, 0); // the part that still fits
      throw Object.assign(new Error(`ENOSPC: ${name}`), { code: 'ENOSPC' });
    });
    const { api, open } = counting(recorded.api);
    const store = storeIn(dir, { fs: api });
    for (let tries = 0; tries < 5; tries += 1) {
      assert.throws(() => keep(store, 'half of a newer one'), { code: 'ENOSPC' });
      assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size],
        ['the last good copy', ['last-good.json', 'last-good.json.4242.0.tmp', 'settings.lock'], 1]);
    }
    full = false;
    keep(store, 'short');
    assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size], ['short', ['last-good.json', 'settings.lock'], 0]);
    assert.deepEqual(recorded.log.filter(([name]) => /^(?:rm|unlink)/.test(name)), [], 'nothing was removed by its name');
  });
}

test('a temporary file that cannot be made is an error, and nothing is left or open', (t) => {
  const dir = tempDir(t);
  let refused = true;
  const temp = path.join(dir, 'last-good.json.4242.0.tmp');
  const { api, open } = counting(recording(fs, (name, args) => { if (refused) failing('openSync', temp)(name, args); }).api);
  const store = storeIn(dir, { fs: api });
  assert.throws(() => keep(store, 'new'), /EIO: openSync/);
  assert.deepEqual([fs.readdirSync(dir), open.size], [['settings.lock'], 0]);
  refused = false;
  keep(store, 'new');
  assert.equal(store.read('last-good.json'), 'new');
});

test('a file that is published is stored, also when closing it fails: it says so, and the next write makes a new one', (t) => {
  const { dir, temp, warnings, warn } = besideAnother(t);
  const api = Object.create(fs);
  let fails = true;
  api.closeSync = (fd) => { fs.closeSync(fd); if (fails) throw new Error('EIO: closeSync'); };
  const store = storeIn(dir, { fs: api, warn });
  assert.equal(keep(store, 'new'), true);
  assert.deepEqual([store.read('last-good.json'), warnings], ['new', [temp, 'settings.lock'].map((file) => `${file} could not be closed: EIO: closeSync`)]);
  fails = false;
  keep(store, 'newer');
  assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), warnings.length], ['newer', ['last-good.json', 'settings.lock'], 2]);
});

// 0 and all ones stand for no number (MS-FSCC, 64-bit file ID). Node reads the second one as -1n.
test('on a drive that gives its files no number nothing is published, because a file put in its place could not be told from it', (t) => {
  // Told of the open file and of the name, or of one of them only: the two do not come from the same Windows call.
  for (const [own, named] of [[0n, 0n], [-1n, -1n], [0n, null], [-1n, null], [null, 0n], [null, -1n]]) {
    const { dir, other, temp } = besideAnother(t);
    seed(dir, 'last-good.json', 'old');
    const { api, open } = counting(fs);
    t.after(() => { for (const fd of open) fs.closeSync(fd); });
    const numbered = (entry, ino) => (entry && ino !== null ? Object.assign(entry, { ino }) : entry);
    api.fstatSync = (...args) => numbered(fs.fstatSync(...args), own);
    api.lstatSync = (...args) => numbered(fs.lstatSync(...args), named);
    const store = storeIn(dir, { fs: api });
    for (const put of [() => {}, () => { fs.rmSync(temp); fs.copyFileSync(other, temp); }, () => {}]) {
      put();
      assert.throws(() => keep(store, 'new'), { message: `${temp} cannot be told from other files on this drive` });
      assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size], ['old', ['last-good.json', 'last-good.json.4242.0.tmp', 'settings.lock'], 1]);
    }
    assert.equal(fs.readFileSync(temp, 'utf8'), 'the player\'s save');
  }
});

test('the temporary file of one name never becomes another', (t) => {
  const dir = tempDir(t);
  let refused = true;
  const store = storeIn(dir, { fs: recording(fs, (name) => { if (refused) failing('renameSync')(name); }).api });
  assert.throws(() => keep(store, 'a tank'), /EIO/);
  refused = false;
  store.change('settings.json', () => '{}');
  assert.deepEqual([store.read('settings.json'), fs.readFileSync(path.join(dir, 'last-good.json.4242.0.tmp'), 'utf8')], ['{}', 'a tank']);
  keep(store, 'a tank');
  assert.deepEqual([store.read('settings.json'), store.read('last-good.json'), fs.readdirSync(dir)], ['{}', 'a tank', ['last-good.json', ...LOCKED]]);
});

test('only the companion\'s own two files can be named', (t) => {
  const dir = tempDir(t);
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api });
  for (const name of ['../settings.json', 'other.json', '', 'SETTINGS.JSON', 'settings.json.tmp', '/etc/passwd', 'toString', null]) {
    assert.throws(() => store.read(name), /not one of the companion's files/, String(name));
    assert.throws(() => store.change(name, () => 'x'), /not one of the companion's files/, String(name));
  }
  assert.deepEqual(log, []);
});

// Chromium's data is never shared between two modes: they can run at the same time, and on different desktops
// (screensaver-tech.md section 2.5).
test('each mode gets a folder of its own in the companion\'s, made when it is asked for; no other name is a mode', (t) => {
  const dir = path.join(tempDir(t), 'AzerothAquarium');
  const store = storeIn(dir);
  for (const mode of ['viewer', 'settings', 'screensaver', 'viewer']) {
    assert.equal(store.makeFolder(mode), path.join(dir, mode));
    assert.ok(fs.statSync(path.join(dir, mode)).isDirectory(), mode);
  }
  for (const name of ['preview', '..', '../viewer', '', 'settings.json', '/etc', 'toString', null]) {
    assert.throws(() => store.makeFolder(name), /not one of the companion's folders/, String(name));
  }
  assert.deepEqual(fs.readdirSync(dir).sort(), ['screensaver', 'settings', 'viewer']);
});

test('a folder inside the WoW folder is refused before anything is made there', (t) => {
  const wow = path.join(tempDir(t), '_forever_');
  fs.mkdirSync(path.join(wow, 'Interface', 'AddOns'), { recursive: true });
  for (const dir of [path.join(wow, 'Interface', 'AddOns', 'AzerothAquarium'), wow]) {
    const { api, log } = recording(fs);
    const store = storeIn(dir, { wowFolder: () => wow, fs: api });
    for (const make of [() => keep(store, '{}'), () => store.change('settings.json', () => '{}'), () => store.makeFolder('viewer')]) {
      assert.throws(make, (err) => err.message.includes('is inside the WoW folder') && err.message.includes(`(${wow})`));
    }
    assert.ok(log.every(([name]) => name === 'realpathSync' || name === 'lstatSync'), JSON.stringify(log));
  }
  assert.deepEqual(fs.readdirSync(wow), ['Interface']);
  assert.deepEqual(fs.readdirSync(path.join(wow, 'Interface', 'AddOns')), []);
});

test('one of Blizzard\'s client folders is refused whatever WoW folder is set, and so is each of several that are known', (t) => {
  const root = tempDir(t);
  const [ptr, moved, game] = ['_ptr_', 'Moved', 'Game'].map((name) => path.join(root, name));
  for (const [dir, wow, around] of [[path.join(ptr, 'x'), WOW, ptr], [path.join(game, 'x'), [moved, game], game], [path.join(moved, 'x'), [moved, game], moved]]) {
    const store = storeIn(dir, { wowFolder: () => wow });
    for (const make of [() => keep(store, '{}'), () => store.makeFolder('viewer')]) assert.throws(make, (err) => err.message.includes(`is inside the WoW folder (${around})`));
  }
  assert.deepEqual(fs.readdirSync(root), []);
});

test('a link that leads into the WoW folder is refused too', (t) => {
  const root = tempDir(t);
  const wow = path.join(root, '_forever_');
  fs.mkdirSync(path.join(wow, 'WTF'), { recursive: true });
  fs.symlinkSync(path.join(wow, 'WTF'), path.join(root, 'AzerothAquarium'));
  for (const dir of [path.join(root, 'AzerothAquarium'), path.join(root, 'AzerothAquarium', 'deeper', 'still')]) {
    assert.throws(() => keep(storeIn(dir, { wowFolder: () => wow }), '{}'), /inside the WoW folder/, dir);
    assert.throws(() => storeIn(dir, { wowFolder: () => wow }).makeFolder('viewer'), /inside the WoW folder/, dir);
  }
  const own = path.join(root, 'Own');
  fs.mkdirSync(own);
  fs.symlinkSync(path.join(wow, 'WTF'), path.join(own, 'viewer'));
  assert.throws(() => storeIn(own, { wowFolder: () => wow }).makeFolder('viewer'), /leads out of/, 'one mode\'s folder alone is the link');
  assert.deepEqual(fs.readdirSync(path.join(wow, 'WTF')), []);
});

test('a temporary file that lies in the WoW folder by the next try, because another one was found, is not written to', (t) => {
  const dir = tempDir(t);
  let wow = WOW;
  let refused = true;
  const { api, open } = counting(recording(fs, (name) => { if (refused) failing('renameSync')(name); }).api);
  t.after(() => { for (const fd of open) fs.closeSync(fd); });
  const store = storeIn(dir, { fs: api, wowFolder: () => wow });
  assert.throws(() => keep(store, 'half'), /EIO/);
  refused = false;
  wow = path.dirname(dir);
  assert.throws(() => keep(store, 'new'), /inside the WoW folder/);
  assert.deepEqual([fs.readdirSync(dir), fs.readFileSync(path.join(dir, 'last-good.json.4242.0.tmp'), 'utf8')], [['last-good.json.4242.0.tmp', 'settings.lock'], 'half']);
  wow = WOW;
  keep(store, 'new');
  assert.deepEqual([fs.readdirSync(dir), store.read('last-good.json')], [['last-good.json', 'settings.lock'], 'new']);
});

// A link put in the place of the folder, by when: what the write is about to do, with which file, and what else happens then.
for (const [when, step, file, more = () => {}] of [
  ['after a taken name', 'openSync', 'last-good.json.4242.0.tmp', ({ own }) => fs.writeFileSync(path.join(own, 'last-good.json.4242.0.tmp'), 'theirs')],
  ['while the text is written', 'fsyncSync'],
  ['while the text is written, with the temporary file moved there', 'fsyncSync', undefined, ({ own, wow }) => fs.renameSync(path.join(own, 'last-good.json.4242.0.tmp'), path.join(wow, 'last-good.json.4242.0.tmp'))]]) {
  test(`a folder that starts to lead into the WoW folder ${when}: nothing is made or replaced there`, (t) => {
    const root = tempDir(t);
    const [dir, own, wow] = ['AzerothAquarium', 'Own', '_forever_'].map((name) => path.join(root, name));
    for (const folder of [own, wow]) fs.mkdirSync(folder);
    fs.writeFileSync(path.join(wow, 'last-good.json'), 'the game\'s');
    fs.symlinkSync(own, dir);
    const { api, open } = counting(fs);
    const call = api[step];
    let there = null;
    api[step] = (...args) => { // the call itself still meets the folder as it was
      if (there || (file && args[0] !== path.join(dir, file))) return call(...args);
      more({ own, wow });
      there = fs.readdirSync(wow);
      try { return call(...args); } finally { fs.unlinkSync(dir); fs.symlinkSync(wow, dir); }
    };
    const store = storeIn(dir, { wowFolder: () => wow, fs: api, warn: () => {} });
    t.after(() => { for (const fd of open) fs.closeSync(fd); });
    assert.throws(() => keep(store, 'new'), /inside the WoW folder/);
    assert.deepEqual([fs.readdirSync(wow), fs.readFileSync(path.join(wow, 'last-good.json'), 'utf8')], [there, 'the game\'s']);
  });
}

test('a mode\'s folder that leads out of the companion\'s is refused, wherever to; the whole folder may be a link', (t) => {
  const root = tempDir(t);
  const [own, other, link] = ['Own', 'Other', 'Link'].map((name) => path.join(root, name));
  fs.mkdirSync(own);
  fs.mkdirSync(other);
  fs.symlinkSync(other, path.join(own, 'viewer'));
  assert.throws(() => storeIn(own).makeFolder('viewer'), /leads out of the companion's folder/);
  fs.symlinkSync(other, link); // a player who keeps it all on another disk
  assert.equal(storeIn(link).makeFolder('settings'), path.join(link, 'settings'));
  assert.deepEqual(fs.readdirSync(other), ['settings']);
});

test('a file that is there but cannot be read is an error, not an empty one', (t) => {
  const dir = tempDir(t);
  fs.mkdirSync(path.join(dir, 'settings.json'));
  assert.throws(() => storeIn(dir).read('settings.json'), /EISDIR/);
});

test('a dangling settings link is a failed read, never a first run', (t) => {
  const dir = tempDir(t);
  const name = 'settings.json';
  fs.symlinkSync('missing.json', path.join(dir, name));
  assert.throws(() => storeIn(dir).read(name), { code: 'ENOENT' });
});

test('a first-run save reports success after publishing the complete file', (t) => {
  const store = storeIn(tempDir(t));
  assert.equal(store.change('settings.json', () => '{}', true), true);
  assert.equal(store.read('settings.json'), '{}');
});

// WSL-verified against the measured rule in helpers/windows-open.js, on this disk.
test('where Windows refuses to empty a file it may not make, settings are created and saved all the same', (t) => {
  const dir = tempDir(t);
  const store = storeIn(dir, { fs: withWindowsOpen(fs) });
  assert.equal(store.change('settings.json', () => '{"v":1,"account":"A"}', true), true);
  assert.equal(store.read('settings.json'), '{"v":1,"account":"A"}');
  assert.equal(store.change('settings.json', (text) => text.replace('"A"', '"é"'), false), true);
  assert.equal(store.read('settings.json'), '{"v":1,"account":"é"}');
  assert.deepEqual(fs.readdirSync(dir), LOCKED);
});

test('where Windows opens files that way, a retry with less to write leaves no old tail', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const store = storeIn(dir, { fs: withWindowsOpen(fs) });
  store.change('settings.json', (text) => {
    if (text !== null) return '{"account":"B"}';
    fs.writeFileSync(file, '{"account":"B","noFocus":true}');
    return '{"account":"A much longer name"}';
  }, true);
  assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir)], ['{"account":"B"}', LOCKED]);
});

for (const first of [true, false]) {
  for (const step of ['ftruncateSync', 'writeSync', 'fsyncSync', 'lstatSync', 'fstatSync', 'renameSync']) {
    test(`${first ? 'a first' : 'a later'} save whose ${step} fails stores nothing, gives the lock back and leaves one temporary file, however often; the next good one uses that up`, (t) => {
      const dir = tempDir(t);
      if (!first) seed(dir, 'settings.json', 'old');
      let full = true;
      const recorded = recording(withWindowsOpen(fs), (name, [target, bytes]) => {
        if (!full || name !== step || (name === 'lstatSync' && !target.endsWith('.tmp'))) return;
        if (name === 'writeSync') fs.writeSync(target, bytes, 0, 9, 0); // the part that still fits
        throw Object.assign(new Error(`ENOSPC: ${name}`), { code: 'ENOSPC' });
      });
      const { api, open } = counting(recorded.api);
      const store = storeIn(dir, { fs: api, sleep: never });
      const before = first ? null : 'old';
      for (let tries = 0; tries < 3; tries += 1) {
        assert.throws(() => store.change('settings.json', () => 'half of a longer text', first), { code: 'ENOSPC' });
        assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir), open.size],
          [before, [...(first ? [] : ['settings.json']), 'settings.json.4242.0.tmp', 'settings.lock'], 1], 'only the temporary file is still open');
      }
      full = false;
      assert.equal(store.change('settings.json', (text) => `${text} new`, first), true);
      assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir), open.size], [`${before} new`, LOCKED, 0]);
      assert.deepEqual(recorded.log.filter(([name]) => /^(?:rm|unlink)/.test(name)), [], 'nothing was removed by its name');
    });
  }
}

test('another file at the name of the temporary one, between two saves or during one, is left alone, and the save succeeds', (t) => {
  for (const when of ['between', 'during']) {
    const { dir, other, warnings, warn } = besideAnother(t);
    const temp = path.join(dir, 'settings.json.4242.0.tmp');
    let step = 'renameSync';
    const act = { renameSync() { throw new Error('refused'); }, fsyncSync: () => swap() };
    const swap = () => { step = null; fs.rmSync(temp); fs.copyFileSync(other, temp); };
    const { api, open } = counting(recording(fs, (name) => { if (name === step) act[step](); }).api);
    const store = storeIn(dir, { fs: api, warn });
    assert.throws(() => store.change('settings.json', () => 'one', true), /refused/);
    if (when === 'between') swap(); else step = 'fsyncSync';
    assert.equal(store.change('settings.json', () => 'two', true), true, when);
    assert.deepEqual([store.read('settings.json'), fs.readFileSync(temp, 'utf8'), fs.readdirSync(dir), open.size],
      ['two', 'the player\'s save', ['settings.json', 'settings.json.4242.0.tmp', 'settings.lock'], 0], when);
    assert.deepEqual(warnings, [`${temp} is no longer this run's file, so what is there was left alone`], when);
  }
});

test('a disk that takes only part of the text gets no settings published', (t) => {
  const dir = tempDir(t);
  seed(dir, 'settings.json', 'old');
  // With a limit on the size of a file the system takes the part that fits, and refuses the rest.
  const script = `const { createStore } = require(${JSON.stringify(STORE)});
    const store = createStore({ dir: ${JSON.stringify(dir)}, wowFolder: () => ${JSON.stringify(WOW)}, pid: 4242 });
    try { store.change('settings.json', () => 'x'.repeat(5000), false); console.log('stored'); } catch (err) { console.log(err.code); }`;
  const { stdout } = spawnSync('sh', ['-c', 'ulimit -f 2; exec "$0" -e "$1"', process.execPath, script], { encoding: 'utf8' });
  assert.deepEqual([stdout, storeIn(dir).read('settings.json'), fs.readdirSync(dir)], ['EFBIG\n', 'old', ['settings.json', 'settings.json.4242.0.tmp', 'settings.lock']]);
});

test('a save is on the disk before it is published, or a power cut could leave an empty file in its place', (t) => {
  const dir = tempDir(t);
  const saves = [
    ['last-good.json', (store) => keep(store, 'new')],
    ['settings.json', (store) => store.change('settings.json', () => 'first', true)],
    ['settings.json', (store) => store.change('settings.json', () => 'second', false)],
  ];
  for (const [name, save] of saves) {
    const steps = [];
    let written; // which file was written to, and which one was flushed, by number
    const { api } = recording(fs, (call, [target]) => {
      if (call === 'writeSync') written = fs.fstatSync(target).ino;
      if (call === 'fsyncSync') steps.push([call, fs.fstatSync(target).ino === written]);
      if (call === 'renameSync') steps.push([call, target.endsWith('.tmp')]);
    });
    save(storeIn(dir, { fs: withWindowsOpen(api) }));
    assert.deepEqual(steps, [['fsyncSync', true], ['renameSync', true]], name);
  }
});

test('publishing defaults never replaces an intervening file, even after the locked read', (t) => {
  const dir = tempDir(t);
  const name = 'settings.json';
  const file = path.join(dir, name);
  const store = storeIn(dir);
  assert.equal(store.change(name, (text) => {
    if (text !== null) return null;
    fs.writeFileSync(file, '{edited');
    return '{}';
  }, true), true);
  assert.equal(store.read(name), '{edited');
  assert.deepEqual(fs.readdirSync(dir), [name, `${name}.4242.0.tmp`, 'settings.lock']);
});

test('a shorter merge after another writer creates settings has no trailing bytes', (t) => {
  const dir = tempDir(t);
  const store = storeIn(dir);
  assert.equal(store.change('settings.json', (text) => {
    if (text !== null) return '{"account":"B"}';
    fs.writeFileSync(path.join(dir, 'settings.json'), '{"account":"B","noFocus":true}');
    return '{"account":"A much longer name"}';
  }, true), true);
  assert.equal(store.read('settings.json'), '{"account":"B"}');
});

test('a regular settings file created during the absence check gets one fresh read', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const late = (name) => { if (name === 'lstatSync') fs.writeFileSync(file, '{"account":"FIRST"}'); };
  assert.equal(storeIn(dir, { fs: recording(fs, late).api }).read('settings.json'), '{"account":"FIRST"}');
});

test('a first save needs no hard link: a drive without them stores it like any other', (t) => {
  const dir = tempDir(t);
  const refuse = (name) => { if (name === 'linkSync') throw Object.assign(new Error('EISDIR'), { code: 'EISDIR' }); }; // as FAT32 and exFAT do on Windows
  const store = storeIn(dir, { fs: recording(fs, refuse).api });
  assert.equal(store.change('settings.json', () => '{}', true), true);
  assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir)], ['{}', LOCKED]);
});

test('a broken settings link during an edit reports the read error and releases the lock', (t) => {
  const dir = tempDir(t);
  fs.symlinkSync('missing.json', path.join(dir, 'settings.json'));
  const warnings = [];
  const drive = withWindowsOpen(fs);
  const store = storeIn(dir, { fs: drive, warn: (text) => warnings.push(text) });
  assert.equal(store.change('settings.json', () => assert.fail('edited unreadable settings')), false);
  assert.match(warnings[0], /ENOENT/);
  drive.closeSync(drive.openSync(path.join(dir, 'settings.lock'), MAKE_ALONE));
  assert.deepEqual(fs.readdirSync(dir), LOCKED);
});

test('a missing read racing a regular file is retried at most once', (t) => {
  const dir = tempDir(t);
  fs.writeFileSync(path.join(dir, 'settings.json'), '{}');
  let reads = 0;
  const missing = (name) => {
    if (name === 'readFileSync') throw Object.assign(new Error('read'), { code: ++reads <= 2 ? 'ENOENT' : 'EIO' });
  };
  assert.throws(() => storeIn(dir, { fs: recording(fs, missing).api }).read('settings.json'), { code: 'ENOENT' });
  assert.equal(reads, 2);
});

test('settings decoding preserves every leading byte-order mark and rejects invalid UTF-8', (t) => {
  const dir = tempDir(t);
  const store = storeIn(dir);
  const file = path.join(dir, 'settings.json');
  fs.writeFileSync(file, Buffer.from([0xFF]));
  assert.equal(store.read('settings.json'), '');
  for (const text of ['\uFEFF{}', '\uFEFF\uFEFF{}']) {
    fs.writeFileSync(file, text);
    assert.equal(store.read('settings.json'), text);
  }
});

test('a denied startup read releases the lock without editing or reporting a save', (t) => {
  const dir = tempDir(t);
  const drive = withWindowsOpen(fs);
  const again = () => drive.closeSync(drive.openSync(path.join(dir, 'settings.lock'), MAKE_ALONE));
  let owned = false;
  const deny = (name) => {
    if (name !== 'readFileSync') return;
    assert.throws(again, { code: 'EBUSY' });
    owned = true;
    throw Object.assign(new Error('denied'), { code: 'EACCES' });
  };
  const store = storeIn(dir, { fs: recording(drive, deny).api, warn: () => {} });
  assert.equal(store.change('settings.json', () => assert.fail('edited unreadable settings'), true), false);
  assert.equal(owned, true);
  again();
  assert.deepEqual(fs.readdirSync(dir), ['settings.lock']);
});

test('the Windows test drive also refuses startup settings over a folder', () => {
  const { createMemoryFs, unknownCalls } = require('../helpers/memory-fs.js');
  const memory = createMemoryFs(() => 0);
  const dir = 'C:\\AzerothAquarium';
  const file = path.win32.join(dir, 'settings.json');
  memory.fs.mkdirSync(file, { recursive: true });
  const store = storeIn(dir, { fs: memory.fs, path: path.win32, wowFolder: () => 'C:\\WoW', warn: () => {} });
  assert.throws(() => store.read('settings.json'), { code: 'EISDIR' });
  assert.equal(store.change('settings.json', () => '{}', true), false);
  assert.equal(memory.text(file), null);
  assert.deepEqual(unknownCalls(), []);
});

test('the Windows test drive treats a folder as an occupied name during a settings save', () => {
  const { createMemoryFs, unknownCalls } = require('../helpers/memory-fs.js');
  const memory = createMemoryFs(() => 0);
  const file = 'C:\\AzerothAquarium\\settings.json';
  const temp = file + '.tmp';
  memory.put(temp, '{}');
  memory.fs.mkdirSync(file + '\\');
  assert.throws(() => memory.fs.readFileSync(file), { code: 'EISDIR' });
  assert.equal(memory.fs.statSync(file, { throwIfNoEntry: false })?.isDirectory(), true);
  memory.fail('statSync', 'EACCES');
  assert.throws(() => memory.fs.statSync(file), { code: 'EACCES' });
  const entry = memory.fs.lstatSync(file, { throwIfNoEntry: false });
  assert.equal(entry?.isFile(), false);
  assert.equal(entry?.isDirectory(), true);
  assert.throws(() => memory.fs.linkSync(temp, file), { code: 'EEXIST' });
  assert.throws(() => memory.fs.renameSync(temp, file), { code: 'EISDIR' });
  assert.equal(memory.text(temp), '{}');
  assert.equal(memory.text(file), null);
  assert.equal(memory.hasFolder(file), true);
  assert.deepEqual(unknownCalls(), []);
});

test('the Windows test drive writes to the file that was opened, over what is there, and makes none at a taken name', () => {
  const { createMemoryFs } = require('../helpers/memory-fs.js');
  const { fs: drive, put, text } = createMemoryFs(() => 0);
  const [file, moved] = ['C:\\Own\\settings.json', 'C:\\Own\\old.json'];
  put(file, 'longer');
  const fd = drive.openSync(file, 'r+');
  drive.renameSync(file, moved);
  put(file, 'theirs');
  drive.writeSync(fd, Buffer.from('new'), 0, 3, 0);
  assert.deepEqual([text(moved), text(file)], ['newger', 'theirs']);
  drive.ftruncateSync(fd, 3);
  assert.equal(text(moved), 'new');
  drive.mkdirSync('C:\\Own\\folder');
  for (const taken of [file, 'C:\\Own\\folder']) {
    assert.throws(() => drive.openSync(taken, 'wx'), { code: 'EEXIST' });
  }
  assert.throws(() => drive.openSync('C:\\Own\\missing', 'r+'), { code: 'ENOENT' });
  const { O_RDWR, O_TRUNC, O_WRONLY } = fs.constants;
  for (const flags of [O_WRONLY | O_TRUNC, O_RDWR | O_TRUNC]) {
    assert.throws(() => drive.openSync(file, flags), { code: 'EINVAL' });
  }
});

test('the Windows test drive looks at the file that was opened, whatever has its name by then', () => {
  const { createMemoryFs } = require('../helpers/memory-fs.js');
  const { fs: drive, put } = createMemoryFs(() => 0);
  const [file, moved] = ['C:\\Own\\settings.json', 'C:\\Own\\old.json'];
  const numberOf = (name) => drive.statSync(name, { bigint: true }).ino;
  put(file, 'ours');
  const ours = numberOf(file);
  const fd = drive.openSync(file, 'r+');
  const seen = () => [drive.fstatSync(fd, { bigint: true }).ino, drive.fstatSync(fd).size];
  drive.renameSync(file, moved);
  put(file, 'their longer one');
  assert.notEqual(numberOf(file), ours);
  assert.deepEqual(seen(), [ours, 4]);
  drive.renameSync(file, moved);
  assert.deepEqual(seen(), [ours, 4], 'also when it has no name left');
});

test('the Windows test drive lists what was done to a file before a write to it failed', () => {
  const { createMemoryFs } = require('../helpers/memory-fs.js');
  const { fs: drive, put, text, changes, fail } = createMemoryFs(() => 0);
  const [old, made] = ['C:\\Own\\settings.json', 'C:\\Own\\made.tmp'];
  put(old, 'old');
  fail('writeSync', 'ENOSPC');
  drive.openSync(made, 'wx');
  assert.throws(() => drive.openSync(made, 'wx'), { code: 'EEXIST' });
  const fd = drive.openSync(old, 'r+');
  drive.ftruncateSync(fd, 0);
  assert.throws(() => drive.writeSync(fd, Buffer.from('new'), 0, 3, 0), { code: 'ENOSPC' });
  assert.deepEqual([text(made), text(old)], ['', '']);
  assert.deepEqual(changes, [['create', made], ['truncate', old]]);
});

test('the Windows test drive lists a change under the name the file has by then', () => {
  const { createMemoryFs } = require('../helpers/memory-fs.js');
  const { fs: drive, put, changes } = createMemoryFs(() => 0);
  const [file, moved] = ['C:\\Own\\settings.json', 'C:\\Own\\old.json'];
  const [replaced, renamed] = ['first', 'second'].map((text) => {
    put(file, text);
    return drive.openSync(file, 'r+');
  });
  drive.renameSync(file, moved);
  drive.ftruncateSync(renamed, 0);
  drive.writeSync(renamed, Buffer.from('new'), 0, 3, 0);
  drive.ftruncateSync(replaced, 0);
  assert.deepEqual(changes, [['rename', moved], ['truncate', moved], ['write', moved], ['truncate', file]]);
});

test('the Windows test drive shares a file opened alone with nobody, and opens none alone that somebody has open', async () => {
  const { createMemoryFs } = require('../helpers/memory-fs.js');
  const { fs: drive, put, changes } = createMemoryFs(() => 0);
  const [file, folder] = ['C:\\Own\\settings.lock', 'C:\\Own\\folder'];
  const busy = { code: 'EBUSY' };
  const held = drive.openSync(file, MAKE_ALONE, 0o666, put('C:\\Own\\other', '')); // the folder is there first
  assert.deepEqual([drive.lstatSync(file).size, changes], [0, [['create', file]]]);
  for (const flags of [MAKE_ALONE, ALONE, 'r+']) assert.throws(() => drive.openSync(file, flags), busy, String(flags));
  assert.throws(() => drive.readFileSync(file), busy);
  assert.throws(() => drive.createReadStream(file), busy);
  await assert.rejects(drive.promises.readFile(file), busy);
  drive.closeSync(held);
  const shared = [drive.openSync(file, 'r+'), drive.openSync(file, 'r+')];
  for (const fd of shared) {
    assert.throws(() => drive.openSync(file, MAKE_ALONE), busy);
    drive.closeSync(fd);
  }
  drive.closeSync(drive.openSync(file, MAKE_ALONE));
  assert.equal(changes.length, 1, 'it is made once');
  drive.mkdirSync(folder);
  drive.closeSync(drive.openSync(folder, MAKE_ALONE)); // measured: a folder opens like a file there
  assert.throws(() => drive.openSync(file, MAKE_ALONE | fs.constants.O_RDWR), /is not in test/);
});

test('the Windows test drive counts a file as open for as long as it is read to its end', async () => {
  const { createMemoryFs } = require('../helpers/memory-fs.js');
  const { fs: drive, put } = createMemoryFs(() => 0);
  const file = 'C:\\Own\\AzerothAquarium.scr';
  put(file, 'the app');
  const stream = drive.createReadStream(file);
  assert.throws(() => drive.openSync(file, ALONE), { code: 'EBUSY' });
  for await (const chunk of stream) assert.equal(String(chunk), 'the app');
  drive.closeSync(drive.openSync(file, ALONE));
});

test('a program of the Windows test drive that is ended leaves nothing open, and does nothing more', async () => {
  const { createMemoryFs } = require('../helpers/memory-fs.js');
  const memory = createMemoryFs(() => 0);
  const file = 'C:\\Own\\settings.lock';
  memory.put(file, '');
  const [killed, other] = [memory.program(), memory.program()];
  const { closeSync } = killed.fs;
  const fd = killed.fs.openSync(file, ALONE);
  assert.throws(() => other.fs.openSync(file, ALONE), { code: 'EBUSY' });
  assert.equal(killed.fs.realpathSync.native(file), file);
  memory.put('C:\\Own\\kept', '');
  const kept = other.fs.openSync('C:\\Own\\kept', ALONE);
  killed.end();
  const theirs = other.fs.openSync(file, ALONE);
  assert.throws(() => closeSync(fd), { code: 'ENDED' }, 'also a call it had at hand');
  for (const call of [() => killed.fs.readFileSync(file), () => killed.fs.realpathSync.native(file), () => killed.fs.promises.readFile(file)]) assert.throws(call, { code: 'ENDED' });
  assert.throws(() => memory.fs.openSync('C:\\Own\\kept', ALONE), { code: 'EBUSY' }, 'the other one still holds what it had');
  other.fs.closeSync(kept);
  other.fs.closeSync(theirs);
  memory.put('C:\\Own\\big', 'the app');
  const reader = memory.program();
  reader.fs.createReadStream('C:\\Own\\big');
  assert.throws(() => memory.fs.openSync('C:\\Own\\big', ALONE), { code: 'EBUSY' });
  reader.end();
  memory.fs.closeSync(memory.fs.openSync('C:\\Own\\big', ALONE));
});

test('the rule of Windows on a real disk: a file opened alone is shared with nobody', (t) => {
  const dir = tempDir(t);
  const [file, link] = [path.join(dir, 'settings.lock'), path.join(dir, 'link')];
  const busy = { code: 'EBUSY' };
  const drive = withWindowsOpen(fs);
  const held = drive.openSync(file, MAKE_ALONE);
  fs.symlinkSync(file, link);
  for (const name of [file, link]) {
    for (const flags of [MAKE_ALONE, 'r+', 'w']) assert.throws(() => drive.openSync(name, flags), busy);
    assert.throws(() => drive.readFileSync(name), busy);
    assert.throws(() => drive.writeFileSync(name, ''), busy);
  }
  assert.ok(drive.lstatSync(file).isFile());
  drive.closeSync(held);
  const shared = [drive.openSync(file, 'r'), drive.openSync(file, 'r')];
  for (const fd of shared) {
    assert.throws(() => drive.openSync(file, MAKE_ALONE), busy);
    drive.closeSync(fd);
  }
  drive.closeSync(drive.openSync(file, MAKE_ALONE));
  drive.closeSync(drive.openSync(dir, MAKE_ALONE)); // measured: a folder opens like a file there
  assert.throws(() => drive.openSync(dir, 'r+'), { code: 'EISDIR' });
});

test('a change cannot recreate a file removed or upgraded while the edit runs', (t) => {
  for (const newer of [null, '{"v":2}']) {
    const dir = tempDir(t);
    const file = path.join(dir, 'settings.json');
    fs.writeFileSync(file, '{}');
    const store = storeIn(dir, { warn() {} });
    const result = store.change('settings.json', (text) => {
      if (text !== '{}') return null;
      if (newer === null) fs.unlinkSync(file);
      else fs.writeFileSync(file, newer);
      return '{"v":1}';
    }, false, (text) => JSON.parse(text).v === 1);
    assert.equal(result, false);
    assert.equal(store.read('settings.json'), newer);
  }
});

test('a change merges once into a file edited during the flush and refuses another race', (t) => {
  for (const twice of [false, true]) {
    const dir = tempDir(t);
    const file = path.join(dir, 'settings.json');
    fs.writeFileSync(file, 'one');
    let edits = 0;
    const api = Object.create(fs);
    api.fsyncSync = (fd) => {
      fs.fsyncSync(fd);
      if (edits === 1 || twice) fs.writeFileSync(file, edits === 1 ? 'two' : 'three');
    };
    const publish = () => storeIn(dir, { fs: api }).change('settings.json', (text) => {
      edits += 1;
      return text + ' edit';
    });
    if (twice) assert.throws(publish, /changed again/);
    else publish();
    assert.deepEqual([edits, fs.readFileSync(file, 'utf8')], [2, twice ? 'three' : 'two edit']);
  }
});

test('a read failure after flushing settings protects the file for this session', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  fs.writeFileSync(file, 'old');
  let reads = 0;
  const { api } = recording(fs, (name, [target]) => {
    if (name === 'readFileSync' && target === file && ++reads > 1) throw new Error('denied');
  });
  const warnings = [];
  const store = storeIn(dir, { fs: api, warn: (message) => warnings.push(message) });
  assert.equal(store.change('settings.json', () => 'new'), false);
  assert.deepEqual([fs.readFileSync(file, 'utf8'), fs.readdirSync(dir)], ['old', ['settings.json', 'settings.json.4242.0.tmp', 'settings.lock']]);
  assert.match(warnings[0], /denied/);
});

test('a file seen during the absence check cannot disappear into a first run', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  let checks = 0;
  const { api } = recording(fs, (name) => {
    if (name === 'lstatSync' && ++checks === 1) fs.writeFileSync(file, '{}');
    if (name === 'readFileSync' && checks) fs.unlinkSync(file);
  });
  assert.throws(() => storeIn(dir, { fs: api }).read('settings.json'), { code: 'ENOENT' });
});

// For recording: does this at the readings of the settings, by number. In a first save the second is the one right before the
// rename, and the third the fresh one after a file has appeared.
const atReads = (file, acts) => {
  let reads = 0;
  return (name, [target]) => { if (name === 'readFileSync' && target === file) acts[reads += 1]?.(); };
};

test('a competing creator that disappears before the fresh read ends first-run creation', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const store = storeIn(dir, { fs: recording(fs, atReads(file, { 2: () => fs.writeFileSync(file, '{}'), 3: () => fs.unlinkSync(file) })).api });
  assert.equal(store.change('settings.json', () => '{}', true), false);
  assert.deepEqual(fs.readdirSync(dir), ['settings.json.4242.0.tmp', 'settings.lock']);
});

test('a file that appears in the last look before a first save is published is changed, not replaced', (t) => {
  for (const at of ['the reading', 'the look after it']) {
    const dir = tempDir(t);
    const file = path.join(dir, 'settings.json');
    const put = () => { if (!fs.existsSync(file)) fs.writeFileSync(file, 'theirs'); };
    let last = false;
    const late = atReads(file, { 2: () => { last = true; if (at === 'the reading') put(); } });
    const { api } = recording(fs, (name, args) => { late(name, args); if (last && name === 'lstatSync' && args[0] === file) put(); });
    const seen = [];
    assert.equal(storeIn(dir, { fs: api }).change('settings.json', (text) => { seen.push(text); return `${text} and mine`; }, true, () => true), true);
    assert.deepEqual([seen, fs.readFileSync(file, 'utf8'), fs.readdirSync(dir)], [[null, 'theirs'], 'theirs and mine', LOCKED], at);
  }
});

test('a last look before a first save that fails protects what may be there', (t) => {
  const dir = tempDir(t);
  const warnings = [];
  const denied = () => { throw new Error('denied'); };
  const store = storeIn(dir, { fs: recording(fs, atReads(path.join(dir, 'settings.json'), { 2: denied })).api, warn: (text) => warnings.push(text) });
  assert.equal(store.change('settings.json', () => '{}', true), false);
  assert.deepEqual([fs.readdirSync(dir), warnings], [['settings.json.4242.0.tmp', 'settings.lock'], ['settings.json could not be rechecked: denied']]);
});

test('a first save that meets a file and then another version of it is a failed save, and the next one uses the same temporary file', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const { api, open } = counting(recording(fs, atReads(file, { 2: () => fs.writeFileSync(file, 'one'), 4: () => fs.writeFileSync(file, 'two') })).api);
  const store = storeIn(dir, { fs: api });
  const save = () => store.change('settings.json', (text) => `${text} and mine`, true, () => true);
  assert.throws(save, { message: 'settings.json changed again during the save' });
  assert.deepEqual([fs.readFileSync(file, 'utf8'), fs.readdirSync(dir), open.size], ['two', ['settings.json', 'settings.json.4242.0.tmp', 'settings.lock'], 1]);
  assert.equal(save(), true);
  assert.deepEqual([fs.readFileSync(file, 'utf8'), fs.readdirSync(dir), open.size], ['two and mine', LOCKED, 0]);
});

for (const [index, phase] of ['initial edit', 'after flushing', 'merge retry'].entries()) {
  test('a repair during the absence check protects established settings at ' + phase, (t) => {
    const dir = tempDir(t);
    const file = path.join(dir, 'settings.json');
    const restored = '{"account":"SECOND"}';
    fs.writeFileSync(file, '{}');
    let reads = 0;
    const { api } = recording(fs, (name, [target]) => {
      if (target !== file) return;
      if (name === 'lstatSync' && !fs.existsSync(file)) fs.writeFileSync(file, restored);
      if (name !== 'readFileSync') return;
      reads += 1;
      if (phase === 'merge retry' && reads === 2) fs.writeFileSync(file, '{"account":"FIRST"}');
      if (reads === index + 1) fs.unlinkSync(file);
    });
    const store = storeIn(dir, { fs: api, warn() {} });
    assert.equal(store.change('settings.json', () => '{"v":1}', false, () => true), false);
    assert.equal(fs.readFileSync(file, 'utf8'), restored);
  });
}

test('a repair after a competing first publication stays protected', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  let gone = false;
  const acts = atReads(file, { 2: () => fs.writeFileSync(file, '{}'), 3: () => { fs.unlinkSync(file); gone = true; } });
  const { api } = recording(fs, (name, args) => {
    acts(name, args);
    if (gone && name === 'lstatSync' && args[0] === file) fs.writeFileSync(file, '{"v":1}');
  });
  const store = storeIn(dir, { fs: api, warn() {} });
  assert.equal(store.change('settings.json', () => '{}', true), false);
  assert.equal(fs.readFileSync(file, 'utf8'), '{"v":1}');
});

test('an established settings edit cannot create the file even with an unconditional editor', (t) => {
  const dir = tempDir(t);
  const store = storeIn(dir);
  let edited = false;
  const changed = store.change('settings.json', () => { edited = true; return '{}'; }, false);
  assert.deepEqual([changed, edited, fs.readdirSync(dir)], [false, false, ['settings.lock']]);
});

test('an established save requires permission to merge a change seen during the flush', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  fs.writeFileSync(file, '{}');
  const store = storeIn(dir);
  const result = store.change('settings.json', () => {
    fs.writeFileSync(file, '{"v":2}');
    return '{"v":1}';
  }, false);
  assert.deepEqual([result, store.read('settings.json')], [false, '{"v":2}']);
});

test('a second version on the merge retry needs its own approval before editing', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  fs.writeFileSync(file, 'one');
  const store = storeIn(dir);
  const seen = [];
  const edited = [];
  const result = store.change('settings.json', (current) => {
    edited.push(current);
    if (current === 'one') fs.writeFileSync(file, 'two');
    return 'my change';
  }, false, (text) => {
    seen.push(text);
    fs.writeFileSync(file, 'three');
    return text === 'two';
  });
  assert.deepEqual([result, store.read('settings.json'), seen, edited], [false, 'three', ['two', 'three'], ['one']]);
});

for (const phase of ['before locking', 'at publication']) {
  test('a competing creator needs merge approval ' + phase, (t) => {
    const dir = tempDir(t);
    const file = path.join(dir, 'settings.json');
    const store = storeIn(dir);
    if (phase === 'before locking') fs.writeFileSync(file, 'other');
    const seen = [];
    const result = store.change('settings.json', (current) => {
      if (current === null) fs.writeFileSync(file, 'other');
      return 'my change';
    }, true, (text) => { seen.push(text); return false; });
    assert.deepEqual([result, store.read('settings.json'), seen], [false, 'other', ['other']]);
  });
}

for (const initial of [true, false]) {
  test('malformed bytes cannot pass for an empty file ' + (initial ? 'before editing' : 'during a flush'), (t) => {
    const dir = tempDir(t);
    const file = path.join(dir, 'settings.json');
    const bad = Buffer.from([0xff]);
    fs.writeFileSync(file, initial ? bad : '');
    const store = storeIn(dir, { warn() {} });
    const result = store.change('settings.json', () => {
      assert.equal(initial, false, 'the editor must never see malformed input');
      fs.writeFileSync(file, bad);
      return 'new';
    }, false, () => true);
    assert.deepEqual([result, fs.readFileSync(file)], [false, bad]);
  });
}

test('a generic change can edit a regular file that appeared during its first absence check', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const { api } = recording(fs, (name, [target]) => {
    if (name === 'lstatSync' && target === file) fs.writeFileSync(file, 'other');
  });
  const store = storeIn(dir, { fs: api, warn() {} });
  assert.equal(store.change('settings.json', (text) => text + ' edit'), true);
  assert.equal(store.read('settings.json'), 'other edit');
});

test('a generic caller must approve a competing creator seen during the absence check', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const { api } = recording(fs, (name, [target]) => {
    if (name === 'lstatSync' && target === file) fs.writeFileSync(file, 'other');
  });
  const store = storeIn(dir, { fs: api });
  const seen = [];
  const result = store.change('settings.json', () => 'mine', null, (text) => { seen.push(text); return false; });
  assert.deepEqual([result, seen, store.read('settings.json')], [false, ['other'], 'other']);
});

test('a second intervening version still needs approval when no merge retries remain', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  fs.writeFileSync(file, 'first');
  const seen = [];
  const store = storeIn(dir);
  const result = store.change('settings.json', (text) => {
    fs.writeFileSync(file, text === 'first' ? 'second' : 'third');
    return 'my edit';
  }, false, (text) => { seen.push(text); return text !== 'third'; });
  assert.deepEqual([result, seen.at(-1), store.read('settings.json')], [false, 'third', 'third']);
});

for (const code of ['EACCES', 'ENOENT', 'ELOOP']) {
  test('a failed lookup of an existing WoW link stops the write on ' + code, (t) => {
    const root = tempDir(t);
    const wow = path.join(root, 'wow');
    const actual = path.join(root, 'game');
    fs.mkdirSync(actual);
    fs.symlinkSync(actual, wow);
    const unavailable = Object.create(fs);
    // Fail only the link lookup. A successful parent lookup cannot
    // establish where this link goes.
    unavailable.realpathSync = { native(target) {
      if (target === wow) throw Object.assign(new Error('lookup unavailable'), { code });
      return fs.realpathSync.native(target);
    } };
    const store = storeIn(path.join(actual, 'prefs'), { fs: unavailable, wowFolder: () => wow });
    assert.throws(() => store.change('settings.json', () => 'mine', true), { code });
    assert.deepEqual(fs.readdirSync(actual), []);
  });
}

for (const side of ['game', 'destination']) {
  test('a dangling link on the ' + side + ' path blocks directory creation', (t) => {
    const root = tempDir(t);
    const link = path.join(root, 'junction');
    const missing = path.join(root, 'missing');
    fs.symlinkSync(missing, link);
    const wow = side === 'game' ? link : path.join(root, 'game');
    const dir = path.join(side === 'game' ? missing : link, 'prefs');
    const { api, log } = recording(fs);
    const store = storeIn(dir, { fs: api, wowFolder: () => wow });
    assert.throws(() => store.change('settings.json', () => 'mine', true), { code: 'ENOENT' });
    assert.deepEqual([fs.existsSync(missing), log.some(([name]) => name === 'mkdirSync')], [false, false]);
  });
}

test('a dangling game link with trailing separators cannot be treated as a missing folder', (t) => {
  const root = tempDir(t);
  const link = path.join(root, 'wow');
  const missing = path.join(root, 'game');
  fs.symlinkSync(missing, link);
  const store = storeIn(path.join(missing, 'prefs'), { wowFolder: () => link + path.sep + path.sep });
  assert.throws(() => store.change('settings.json', () => 'mine', true), { code: 'ENOENT' });
  assert.equal(fs.existsSync(missing), false);
});

test('a directory supplied by another launch gets a fresh lookup before use', (t) => {
  const dir = path.join(tempDir(t), 'prefs');
  const api = Object.create(fs);
  let lookups = 0;
  api.realpathSync = { native(target) {
    if (target === dir && ++lookups === 1) {
      fs.mkdirSync(dir);
      throw Object.assign(new Error('new directory'), { code: 'ENOENT' });
    }
    return fs.realpathSync.native(target);
  } };
  assert.doesNotThrow(() => keep(storeIn(dir, { fs: api }), 'first'));
  // Two for the folder that was missing at first, two before the lock, and one for each step from there until the file is published.
  assert.deepEqual([lookups, fs.readFileSync(path.join(dir, 'last-good.json'), 'utf8')], [8, 'first']);
});
