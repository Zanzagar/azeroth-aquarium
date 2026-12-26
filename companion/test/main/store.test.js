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
const { withWindowsOpen } = require('../helpers/windows-open.js');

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

test('what is written reads back, in a folder made for it, and nothing else is left there', (t) => {
  const dir = path.join(tempDir(t), 'AzerothAquarium');
  const store = storeIn(dir);
  assert.equal(store.read('settings.json'), null);
  store.write('settings.json', '{"v":1}\n');
  store.write('last-good.json', 'é');
  store.write('settings.json', '{"v":1,"a":2}\n');
  assert.equal(store.read('settings.json'), '{"v":1,"a":2}\n');
  assert.equal(store.read('last-good.json'), 'é');
  assert.deepEqual(fs.readdirSync(dir).sort(), ['last-good.json', 'settings.json']);
});

test('a write goes to a temporary file in the same folder, which stays open until it has taken the old file\'s place in one step', (t) => {
  const dir = tempDir(t);
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api });
  const temp = path.join(dir, 'last-good.json.4242.0.tmp');
  for (const text of ['new', 'newer']) {
    log.length = 0;
    store.write('last-good.json', text);
    const changes = log.filter(([name, file]) => name !== 'realpathSync' && (name !== 'lstatSync' || file === temp));
    assert.deepEqual(changes, [['mkdirSync', dir], ['openSync', temp, 'wx'], ['ftruncateSync'], ['writeSync'], ['fsyncSync'], ['mkdirSync', dir], ['lstatSync', temp], ['fstatSync'],
      ['renameSync', temp, path.join(dir, 'last-good.json')], ['closeSync']]);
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
      const { api } = recording(fs, (name) => { if (armed && name === 'openSync' && !planted) put(); });
      const store = storeIn(dir, { fs: api, warn });
      store.write('last-good.json', 'old'); // this run had a file of that name before, and has published it
      if (!late) put();
      armed = true;
      store.write('last-good.json', 'new');
      assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir)], ['new', ['last-good.json', 'last-good.json.4242.0.tmp']]);
      assert.ok(fs.lstatSync(path.join(dir, 'last-good.json')).isFile());
      assert.deepEqual([fs.lstatSync(temp).ino, fs.readFileSync(temp, 'utf8'), fs.readFileSync(other, 'utf8')], [planted, 'the player\'s save', 'the player\'s save']);
      store.write('last-good.json', 'newer');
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
      assert.throws(() => store.write('last-good.json', 'half'), /EIO/);
      refused = false;
      if (when === 'before the next write') change();
      else step = 'fsyncSync';
      store.write('last-good.json', 'new');
      assert.deepEqual([store.read('last-good.json'), look(), open.size], ['new', there, 0]);
      assert.ok(fs.lstatSync(path.join(dir, 'last-good.json')).isFile());
      store.write('last-good.json', 'newer');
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
  store.write('last-good.json', 'old');
  taking = true;
  assert.throws(() => store.write('last-good.json', 'new'), { message: `${temp.replace('.0.', '.1.')} is no longer this run's file, so what is there was left alone` });
  assert.deepEqual([store.read('last-good.json'), open.size, warnings.length], ['old', 0, 1]);
  taking = false;
  store.write('last-good.json', 'new');
  assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size, warnings.length], ['new', ['last-good.json'], 0, 1]);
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
    store.write('last-good.json', 'new');
    const refused = what === 'itself' ? 0 : 1;
    assert.deepEqual([store.read('last-good.json'), warnings.length, fs.existsSync(temp)], ['new', refused, refused === 1], what);
  }
});

test('a change is made to the file as it is at that moment, and no other copy of the app gets in between', async (t) => {
  const dir = path.join(tempDir(t), 'AzerothAquarium');
  // Three copies at once, each adding 1 twenty times. Without a lock about half of the sixty are lost. A copy that had to
  // give up tries again, as the app does.
  const script = `const { createStore } = require(${JSON.stringify(STORE)});
    const store = createStore({ dir: ${JSON.stringify(dir)}, wowFolder: () => ${JSON.stringify(WOW)} });
    for (let made = 0; made < 20;) {
      try {
        store.change('settings.json', (text) => JSON.stringify({ n: (text === null ? 0 : JSON.parse(text).n) + 1 }));
        made += 1;
      } catch (err) {
        if (!/another copy/.test(err.message) || performance.now() > 20000) throw err;
      }
    }`;
  const codes = await Promise.all([1, 2, 3].map(() => new Promise((resolve) => {
    spawn(process.execPath, ['-e', script], { stdio: 'inherit' }).on('close', resolve);
  })));
  assert.deepEqual(codes, [0, 0, 0]);
  assert.deepEqual(JSON.parse(fs.readFileSync(path.join(dir, 'settings.json'), 'utf8')), { n: 60 });
  assert.deepEqual(fs.readdirSync(dir), ['settings.json'], 'no lock is left');
});

// Another copy's lock, with its file in it, and that copy's end of a change.
function lockOf(dir, pid) {
  const lock = path.join(dir, 'settings.json.lock');
  fs.mkdirSync(lock);
  fs.writeFileSync(path.join(lock, `${pid}.tmp`), 'half of');
  return () => fs.rmSync(lock, { recursive: true });
}

test('a lock that is given back during the wait, or just before acquisition, is taken, and the change goes on', (t) => {
  const dir = tempDir(t);
  let waits = 0;
  let give = lockOf(dir, 99);
  storeIn(dir, { sleep: () => { waits += 1; if (waits === 3) give(); } }).change('settings.json', () => 'one');
  assert.deepEqual([storeIn(dir).read('settings.json'), waits, fs.readdirSync(dir)], ['one', 3, ['settings.json']]);
  give = lockOf(dir, 99);
  const look = (name, [file]) => { if (name === 'mkdirSync' && file.endsWith('.lock') && give) { give(); give = null; } };
  storeIn(dir, { fs: recording(fs, look).api, sleep: () => {} }).change('settings.json', () => 'two');
  assert.deepEqual([storeIn(dir).read('settings.json'), fs.readdirSync(dir)], ['two', ['settings.json']]);
});

test('an empty lock left behind is reclaimed after waiting', (t) => {
  const dir = tempDir(t);
  const waits = [];
  fs.mkdirSync(path.join(dir, 'settings.json.lock'));
  storeIn(dir, { sleep: (ms) => waits.push(ms) }).change('settings.json', () => 'new');
  const waited = waits.reduce((sum, ms) => sum + ms, 0);
  assert.ok(waited >= 500 && waited <= 1000, `waited ${waited} ms`);
  assert.deepEqual(fs.readdirSync(dir), ['settings.json']);
  assert.equal(storeIn(dir).read('settings.json'), 'new');
});

for (const name of ['keep.txt', '99.tmp', '4242.tmp']) {
  test('an occupied lock survives the wait and a later retry succeeds, ' + name, (t) => {
    const dir = tempDir(t);
    const lock = path.join(dir, 'settings.json.lock');
    fs.mkdirSync(lock);
    const entry = path.join(lock, name);
    fs.writeFileSync(entry, 'unrelated');
    const { api, log } = recording(fs);
    let waited = 0;
    const store = storeIn(dir, { fs: api, sleep: (ms) => { waited += ms; } });
    store.write('settings.json', 'original');
    const update = () => store.change('settings.json', (text) => text + ' edit');
    assert.throws(update, /another copy/);
    assert.ok(waited >= 500 && waited <= 1000);
    assert.equal(fs.readFileSync(entry, 'utf8'), 'unrelated');
    assert.equal(store.read('settings.json'), 'original');
    const removed = log.some(([op, target]) =>
      (op === 'rmdirSync' && target === lock) || (op === 'rmSync' && target === entry));
    assert.equal(removed, false);
    fs.unlinkSync(entry);
    update();
    assert.equal(store.read('settings.json'), 'original edit');
  });
}

test('a redirected lock inside the data folder leaves the link and its contents alone', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  const backup = path.join(dir, 'backup');
  fs.mkdirSync(backup);
  fs.writeFileSync(path.join(backup, '99.tmp'), 'backup');
  fs.symlinkSync(backup, lock);
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api, sleep() {} });
  assert.throws(() => store.change('settings.json', () => 'new'), /another copy/);
  assert.equal(log.some(([call]) => call === 'rmdirSync' || call === 'rmSync'), false);
  assert.equal(fs.readFileSync(path.join(lock, '99.tmp'), 'utf8'), 'backup');
});

test('a lock that passes from one copy to another during the wait is left to that one: nothing is changed, and it says so', (t) => {
  const dir = tempDir(t);
  const give = lockOf(dir, 98);
  let waits = 0;
  const store = storeIn(dir, { sleep: (ms) => { waits += ms; if (waits === 30) { give(); lockOf(dir, 99); } } });
  store.write('settings.json', 'old');
  assert.throws(() => store.change('settings.json', () => 'new'), /another copy of the app is changing settings\.json/);
  assert.ok(waits <= 1000, `waited ${waits} ms, while nothing else in the app could happen`);
  assert.deepEqual([store.read('settings.json'), fs.readdirSync(path.join(dir, 'settings.json.lock'))], ['old', ['99.tmp']]);
});

test('a slow writer keeps its lock until it finishes, then the other copy retries', (t) => {
  const dir = tempDir(t);
  const [slow, quick] = [1, 2].map((pid) => storeIn(dir, { pid, sleep: () => {} }));
  slow.write('settings.json', 'old');
  const competing = () => quick.change('settings.json', (now) => now + ', quick');
  slow.change('settings.json', (text) => {
    assert.throws(competing, /another copy/);
    return text + ', slow';
  });
  competing();
  assert.deepEqual([slow.read('settings.json'), fs.readdirSync(dir)], ['old, slow, quick', ['settings.json']]);
});

test('a writer whose lock was replaced leaves the new lock intact', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  const store = storeIn(dir);
  store.write('settings.json', 'old');
  assert.throws(() => store.change('settings.json', () => {
    fs.rmSync(lock, { recursive: true });
    lockOf(dir, 99);
    return 'new';
  }), /may have lost the lock for settings\.json/);
  assert.deepEqual([store.read('settings.json'), fs.readdirSync(lock)], ['old', ['99.tmp']]);
});

test('a copy whose new lock is taken for one left behind, before it has looked what is in it, has not got the lock, and waits', (t) => {
  // At which of its calls the other copy comes, and whether that one has made a lock of its own by then.
  for (const [call, other, waited] of [['writeFileSync', false, 1], ['writeFileSync', true, 3], ['readdirSync', true, 3]]) {
    const dir = tempDir(t);
    const lock = path.join(dir, 'settings.json.lock');
    let give = null;
    let waits = 0;
    const before = (name) => {
      if (name !== call || give || !fs.existsSync(lock)) return;
      fs.rmSync(lock, { recursive: true });
      give = other ? lockOf(dir, 99) : () => {};
    };
    const store = storeIn(dir, { fs: recording(fs, before).api, sleep: () => { waits += 1; if (waits === 3) give(); } });
    store.change('settings.json', () => 'new');
    assert.deepEqual([waits, store.read('settings.json'), fs.readdirSync(dir)], [waited, 'new', ['settings.json']], call);
  }
});

test('a lock that leads out of the companion\'s folder is refused, and nothing goes from where it leads', (t) => {
  const root = tempDir(t);
  const [dir, other] = ['Own', 'Other'].map((name) => path.join(root, name));
  fs.mkdirSync(dir);
  fs.mkdirSync(other);
  fs.writeFileSync(path.join(other, 'AzerothAquarium.lua'), 'the player\'s save');
  fs.symlinkSync(other, path.join(dir, 'settings.json.lock'));
  assert.throws(() => storeIn(dir).change('settings.json', () => 'new'), /leads out of the companion's folder/);
  assert.equal(fs.readFileSync(path.join(other, 'AzerothAquarium.lua'), 'utf8'), 'the player\'s save');
});

// Real threads, each a copy of the app. In each round they all find the same lock left behind, start together, and each tries
// once to add 1 to the number in the file. Gives each round's [changes made, the number, what is left in the folder].
async function race(t, { copies, rounds, wait }) {
  const lock = path.join(tempDir(t), 'settings.json.lock');
  const script = `
    const fs = require('node:fs');
    const path = require('node:path');
    const { parentPort, workerData: { copy, shared } } = require('node:worker_threads');
    const { createStore } = require(${JSON.stringify(STORE)});
    const [HERE, STARTS, MADE] = [0, 1, 2];
    const lock = ${JSON.stringify(lock)};
    const dir = path.dirname(lock);
    // Only the no-wait stress test overrides the store's normal lock delays.
    const sleep = ${wait} ? undefined : () => {};
    // It does not flush either: that takes longer than all of its tries for the lock.
    const disk = ${wait} ? fs : Object.assign(Object.create(fs), { fsyncSync() {} });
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
        store.write('settings.json', '0');
        fs.mkdirSync(lock);
        // Only an empty lock may be reclaimed. Occupied locks are tested separately.
      }
      together();
      try {
        const saved = store.change('settings.json', (text) => {
          // Hold the first edit long enough to exercise the other writers' wait.
          if (${wait} && round === 0 && text === '0') Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 180);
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
  const shared = new Int32Array(new SharedArrayBuffer(12));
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
  for (const [made, number, left] of seen) assert.deepEqual([number, left], [made, ['settings.json']]);
  assert.ok(seen.reduce((sum, [made]) => sum + made, 0) > seen.length, 'most of the time somebody gets in');
});

test('with normal lock delays all four copies save after a stale lock and a slow edit', async (t) => {
  assert.deepEqual(await race(t, { copies: 4, rounds: 5, wait: true }), Array(5).fill([4, 4, ['settings.json']]));
});

test('a lock that cannot be made for another reason says that reason at once, and leaves nothing behind', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  for (const fails of [failing('mkdirSync', lock), failing('writeFileSync', path.join(lock, '4242.tmp')), failing('readdirSync', lock)]) {
    const store = storeIn(dir, { fs: recording(fs, fails).api, sleep: () => assert.fail('it waited') });
    assert.throws(() => store.change('settings.json', () => 'new'), /EIO/);
    assert.deepEqual(fs.readdirSync(dir), []);
  }
});

// While the last handle on a deleted folder is open, Windows keeps its name, and refuses to make, open or resolve it with
// ERROR_ACCESS_DENIED: EPERM in Node. For recording: so refused, from this call on and that many times.
const refusing = (step, target, times = Infinity) => (name, args) => {
  if (name !== step || args[0] !== target || times === 0) return;
  times -= 1;
  throw Object.assign(new Error(`EPERM: ${name}`), { code: 'EPERM', path: target });
};

for (const [call, inside = ''] of [['mkdirSync'], ['realpathSync'], ['lstatSync'], ['writeFileSync', '4242.tmp'], ['readdirSync']]) {
  test(`a lock that another copy is removing at that moment is waited for, met by ${call}`, (t) => {
    const dir = tempDir(t);
    const refuse = refusing(call, path.join(dir, 'settings.json.lock', inside), 1);
    let waits = 0;
    const store = storeIn(dir, { fs: recording(fs, refuse).api, sleep: () => { waits += 1; } });
    store.change('settings.json', () => 'new');
    assert.deepEqual([waits, store.read('settings.json'), fs.readdirSync(dir)], [1, 'new', ['settings.json']]);
  });

  test(`a lock that is really forbidden still says so, after half a second, met by ${call}`, (t) => {
    const dir = tempDir(t);
    const refuse = refusing(call, path.join(dir, 'settings.json.lock', inside));
    let waited = 0;
    const store = storeIn(dir, { fs: recording(fs, refuse).api, sleep: (ms) => { waited += ms; } });
    assert.throws(() => store.change('settings.json', () => 'new'), { code: 'EPERM' });
    assert.deepEqual([waited, fs.readdirSync(dir)], [500, []]);
  });
}

test('a lock that changes hands all the time, and is refused in between, is waited for no longer than half a second twice', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  lockOf(dir, 99);
  let tries = 0;
  let waited = 0;
  const refuse = (name, args) => { if (name === 'mkdirSync' && args[0] === lock && ++tries % 40 === 0) refusing(name, lock)(name, args); };
  const store = storeIn(dir, { fs: recording(fs, refuse).api, sleep: (ms) => { waited += ms; } });
  assert.throws(() => store.change('settings.json', () => 'new'), /another copy of the app is changing settings\.json/);
  assert.deepEqual([waited, fs.readdirSync(lock)], [1000, ['99.tmp']]);
});

test('while the lock is taken, one refusal of the companion\'s own folder is not waited for either', (t) => {
  for (const call of ['statSync', 'realpathSync']) {
    const dir = tempDir(t);
    storeIn(dir).write('settings.json', 'old');
    lockOf(dir, 99);
    const refuse = refusing(call, dir, 1);
    let made = false; // the store has looked at its folder by then, and moves on to the lock
    const before = (name, args) => {
      if (made) refuse(name, args);
      made ||= name === 'mkdirSync' && args[0] === dir;
    };
    const store = storeIn(dir, { fs: recording(fs, before).api, sleep: () => assert.fail('it waited') });
    assert.throws(() => store.change('settings.json', () => 'new'), { code: 'EPERM' }, call);
    assert.deepEqual([store.read('settings.json'), fs.readdirSync(path.join(dir, 'settings.json.lock'))], ['old', ['99.tmp']], call);
  }
});

test('a refusal that has nothing to do with the lock is not waited for', (t) => {
  const dir = tempDir(t);
  const at = (...names) => path.join(dir, ...names);
  const change = (store) => store.change('settings.json', () => 'new');
  for (const [call, target, act] of [
    ['mkdirSync', dir, change],
    ['openSync', at('settings.json.lock', '4242.tmp'), change],
    ['renameSync', at('settings.json.lock', '4242.tmp'), change],
    ['realpathSync', at('viewer'), (store) => store.makeFolder('viewer')],
  ]) {
    storeIn(dir).write('settings.json', 'old');
    const store = storeIn(dir, { fs: recording(fs, refusing(call, target)).api, sleep: () => assert.fail('it waited') });
    assert.throws(() => act(store), { code: 'EPERM' }, call);
    assert.deepEqual([store.read('settings.json'), fs.readdirSync(dir)], ['old', ['settings.json']], call);
  }
});

test('a lock that cannot be removed is reported, and the change is made all the same; one that is gone already is no news', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  const warnings = [];
  const warn = (text) => warnings.push(text);
  const gone = (name) => { if (name === 'rmdirSync') fs.rmdirSync(lock); };
  storeIn(dir, { warn, fs: recording(fs, gone).api }).change('settings.json', () => 'one');
  assert.deepEqual([storeIn(dir).read('settings.json'), warnings], ['one', []]);
  storeIn(dir, { warn, fs: recording(fs, failing('rmdirSync')).api }).change('settings.json', () => 'two');
  assert.deepEqual([storeIn(dir).read('settings.json'), warnings], ['two', [`${lock} could not be removed: EIO: rmdirSync`]]);
});

test('a change that fails gives the lock back, and the file is as it was', (t) => {
  const dir = tempDir(t);
  const store = storeIn(dir, { sleep: () => assert.fail('it had to wait') });
  store.write('settings.json', 'old');
  assert.throws(() => store.change('settings.json', () => { throw new Error('no'); }), /no/);
  assert.throws(() => storeIn(dir, { fs: recording(fs, failing('renameSync')).api }).change('settings.json', () => 'new'), /EIO/);
  assert.equal(store.read('settings.json'), 'old');
  store.change('settings.json', (text) => `${text} and new`);
  assert.equal(store.read('settings.json'), 'old and new');
  assert.deepEqual(fs.readdirSync(dir), ['settings.json']);
});

// The backup of the tank is retried at every look at a save for as long as it fails, and what it leaves is never removed by its name
// (owner-forks.md#decided-spyglass-cleanup-handle-2026-12-18).
for (const step of ['ftruncateSync', 'writeSync', 'fsyncSync', 'lstatSync', 'fstatSync', 'renameSync']) {
  test(`a write whose ${step} fails keeps the old file whole and one temporary file, however often; the next good one uses that up`, (t) => {
    const dir = tempDir(t);
    storeIn(dir).write('last-good.json', 'the last good copy');
    let full = true;
    const recorded = recording(fs, (name, [target, bytes]) => {
      if (!full || name !== step || (name === 'lstatSync' && !target.endsWith('.tmp'))) return;
      if (name === 'writeSync') fs.writeSync(target, bytes, 0, 9, 0); // the part that still fits
      throw Object.assign(new Error(`ENOSPC: ${name}`), { code: 'ENOSPC' });
    });
    const { api, open } = counting(recorded.api);
    const store = storeIn(dir, { fs: api });
    for (let tries = 0; tries < 5; tries += 1) {
      assert.throws(() => store.write('last-good.json', 'half of a newer one'), { code: 'ENOSPC' });
      assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size], ['the last good copy', ['last-good.json', 'last-good.json.4242.0.tmp'], 1]);
    }
    full = false;
    store.write('last-good.json', 'short');
    assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size], ['short', ['last-good.json'], 0]);
    assert.deepEqual(recorded.log.filter(([name]) => /^(?:rm|unlink)/.test(name)), [], 'nothing was removed by its name');
  });
}

test('a temporary file that cannot be made is an error, and nothing is left or open', (t) => {
  const dir = tempDir(t);
  let refused = true;
  const { api, open } = counting(recording(fs, (name) => { if (refused) failing('openSync')(name); }).api);
  const store = storeIn(dir, { fs: api });
  assert.throws(() => store.write('last-good.json', 'new'), /EIO: openSync/);
  assert.deepEqual([fs.readdirSync(dir), open.size], [[], 0]);
  refused = false;
  store.write('last-good.json', 'new');
  assert.equal(store.read('last-good.json'), 'new');
});

test('a file that is published is stored, also when closing it fails: it says so, and the next write makes a new one', (t) => {
  const { dir, temp, warnings, warn } = besideAnother(t);
  const api = Object.create(fs);
  let fails = true;
  api.closeSync = (fd) => { fs.closeSync(fd); if (fails) throw new Error('EIO: closeSync'); };
  const store = storeIn(dir, { fs: api, warn });
  store.write('last-good.json', 'new');
  assert.deepEqual([store.read('last-good.json'), warnings], ['new', [`${temp} could not be closed: EIO: closeSync`]]);
  fails = false;
  store.write('last-good.json', 'newer');
  assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), warnings.length], ['newer', ['last-good.json'], 1]);
});

// 0 and all ones stand for no number (MS-FSCC, 64-bit file ID). Node reads the second one as -1n.
test('on a drive that gives its files no number nothing is published, because a file put in its place could not be told from it', (t) => {
  // Told of the open file and of the name, or of one of them only: the two do not come from the same Windows call.
  for (const [own, named] of [[0n, 0n], [-1n, -1n], [0n, null], [-1n, null], [null, 0n], [null, -1n]]) {
    const { dir, other, temp } = besideAnother(t);
    storeIn(dir).write('last-good.json', 'old');
    const { api, open } = counting(fs);
    t.after(() => { for (const fd of open) fs.closeSync(fd); });
    const numbered = (entry, ino) => (entry && ino !== null ? Object.assign(entry, { ino }) : entry);
    api.fstatSync = (...args) => numbered(fs.fstatSync(...args), own);
    api.lstatSync = (...args) => numbered(fs.lstatSync(...args), named);
    const store = storeIn(dir, { fs: api });
    for (const put of [() => {}, () => { fs.rmSync(temp); fs.copyFileSync(other, temp); }, () => {}]) {
      put();
      assert.throws(() => store.write('last-good.json', 'new'), { message: `${temp} cannot be told from other files on this drive` });
      assert.deepEqual([store.read('last-good.json'), fs.readdirSync(dir), open.size], ['old', ['last-good.json', 'last-good.json.4242.0.tmp'], 1]);
    }
    assert.equal(fs.readFileSync(temp, 'utf8'), 'the player\'s save');
  }
});

test('the temporary file of one name never becomes another', (t) => {
  const dir = tempDir(t);
  let refused = true;
  const store = storeIn(dir, { fs: recording(fs, (name) => { if (refused) failing('renameSync')(name); }).api });
  assert.throws(() => store.write('last-good.json', 'a tank'), /EIO/);
  refused = false;
  store.write('settings.json', '{}');
  assert.deepEqual([store.read('settings.json'), fs.readFileSync(path.join(dir, 'last-good.json.4242.0.tmp'), 'utf8')], ['{}', 'a tank']);
  store.write('last-good.json', 'a tank');
  assert.deepEqual([store.read('settings.json'), store.read('last-good.json'), fs.readdirSync(dir)], ['{}', 'a tank', ['last-good.json', 'settings.json']]);
});

test('only the companion\'s own two files can be named', (t) => {
  const dir = tempDir(t);
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api });
  for (const name of ['../settings.json', 'other.json', '', 'SETTINGS.JSON', 'settings.json.tmp', '/etc/passwd', 'toString', null]) {
    assert.throws(() => store.write(name, 'x'), /not one of the companion's files/, String(name));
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
    for (const make of [() => store.write('settings.json', '{}'), () => store.change('settings.json', () => '{}'), () => store.makeFolder('viewer')]) {
      assert.throws(make, (err) => err.message.includes('is inside the WoW folder') && err.message.includes(`(${wow})`));
    }
    assert.ok(log.every(([name]) => name === 'realpathSync' || name === 'lstatSync'), JSON.stringify(log));
  }
  assert.deepEqual(fs.readdirSync(wow), ['Interface']);
  assert.deepEqual(fs.readdirSync(path.join(wow, 'Interface', 'AddOns')), []);
});

test('a link that leads into the WoW folder is refused too', (t) => {
  const root = tempDir(t);
  const wow = path.join(root, '_forever_');
  fs.mkdirSync(path.join(wow, 'WTF'), { recursive: true });
  fs.symlinkSync(path.join(wow, 'WTF'), path.join(root, 'AzerothAquarium'));
  for (const dir of [path.join(root, 'AzerothAquarium'), path.join(root, 'AzerothAquarium', 'deeper', 'still')]) {
    assert.throws(() => storeIn(dir, { wowFolder: () => wow }).write('last-good.json', '{}'), /inside the WoW folder/, dir);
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
  assert.throws(() => store.write('last-good.json', 'half'), /EIO/);
  refused = false;
  wow = path.dirname(dir);
  assert.throws(() => store.write('last-good.json', 'new'), /inside the WoW folder/);
  assert.deepEqual([fs.readdirSync(dir), fs.readFileSync(path.join(dir, 'last-good.json.4242.0.tmp'), 'utf8')], [['last-good.json.4242.0.tmp'], 'half']);
  wow = WOW;
  store.write('last-good.json', 'new');
  assert.deepEqual([fs.readdirSync(dir), store.read('last-good.json')], [['last-good.json'], 'new']);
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
    assert.throws(() => store.write('last-good.json', 'new'), /inside the WoW folder/);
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
  assert.deepEqual(fs.readdirSync(dir), ['settings.json']);
});

test('where Windows opens files that way, a retry with less to write leaves no old tail, and a lost lock stores nothing', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const lock = `${file}.lock`;
  const store = storeIn(dir, { fs: withWindowsOpen(fs) });
  store.change('settings.json', (text) => {
    if (text !== null) return '{"account":"B"}';
    fs.writeFileSync(file, '{"account":"B","noFocus":true}');
    return '{"account":"A much longer name"}';
  }, true);
  assert.equal(store.read('settings.json'), '{"account":"B"}');
  assert.throws(() => store.change('settings.json', () => {
    fs.rmSync(lock, { recursive: true });
    lockOf(dir, 99);
    return 'new';
  }), { code: 'ENOENT', message: /^This copy may have lost the lock for settings\.json to another copy or a cleanup\. ENOENT/ });
  assert.deepEqual([store.read('settings.json'), fs.readdirSync(lock)], ['{"account":"B"}', ['99.tmp']]);
});

test('a save that fails at any step closes its file and stores nothing', (t) => {
  for (const step of ['ftruncateSync', 'writeSync', 'fsyncSync', 'closeSync']) {
    for (const first of [true, false]) {
      const dir = tempDir(t);
      if (!first) storeIn(dir).write('settings.json', 'old');
      const { api, open } = counting(fs);
      const real = api[step];
      api[step] = (target, ...rest) => {
        real(target, ...rest);
        if (typeof target === 'number') throw Object.assign(new Error(`ENOSPC: ${step}`), { code: 'ENOSPC' });
      };
      assert.throws(() => storeIn(dir, { fs: api }).change('settings.json', () => 'new', first), { code: 'ENOSPC' }, step);
      assert.equal(open.size, 0, `${step} left the file open`);
      assert.deepEqual([storeIn(dir).read('settings.json'), fs.readdirSync(dir)], first ? [null, []] : ['old', ['settings.json']], step);
    }
  }
});

test('a disk that takes only part of the text gets no settings published', (t) => {
  const dir = tempDir(t);
  storeIn(dir).write('settings.json', 'old');
  // With a limit on the size of a file the system takes the part that fits, and refuses the rest.
  const script = `const { createStore } = require(${JSON.stringify(STORE)});
    const store = createStore({ dir: ${JSON.stringify(dir)}, wowFolder: () => ${JSON.stringify(WOW)} });
    try { store.change('settings.json', () => 'x'.repeat(5000), false); console.log('stored'); } catch (err) { console.log(err.code); }`;
  const { stdout } = spawnSync('sh', ['-c', 'ulimit -f 2; exec "$0" -e "$1"', process.execPath, script], { encoding: 'utf8' });
  assert.deepEqual([stdout, storeIn(dir).read('settings.json'), fs.readdirSync(dir)], ['EFBIG\n', 'old', ['settings.json']]);
});

test('a save is on the disk before it is published, or a power cut could leave an empty file in its place', (t) => {
  const dir = tempDir(t);
  const saves = [
    ['last-good.json', 'renameSync', (store) => store.write('last-good.json', 'new')],
    ['settings.json', 'linkSync', (store) => store.change('settings.json', () => 'first', true)],
    ['settings.json', 'renameSync', (store) => store.change('settings.json', () => 'second', false)],
  ];
  for (const [name, publish, save] of saves) {
    const steps = [];
    let written; // which file was written to, and which one was flushed, by number
    const { api } = recording(fs, (call, [target]) => {
      if (call === 'writeSync') written = fs.fstatSync(target).ino;
      if (call === 'fsyncSync') steps.push([call, fs.fstatSync(target).ino === written]);
      if (call === publish) steps.push([call, target.endsWith('.tmp')]);
    });
    save(storeIn(dir, { fs: withWindowsOpen(api) }));
    assert.deepEqual(steps, [['fsyncSync', true], [publish, true]], `${name} ${publish}`);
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
  assert.deepEqual(fs.readdirSync(dir), [name]);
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

test('a drive refusing first-run publication reports session-only settings', (t) => {
  for (const code of ['ENOTSUP', 'EPERM', 'EACCES', 'EISDIR']) { // EISDIR is what FAT32 and exFAT come to on Windows
    const dir = tempDir(t);
    const refuse = (name) => { if (name === 'linkSync') throw Object.assign(new Error(code), { code }); };
    const store = storeIn(dir, { fs: recording(fs, refuse).api, warn: () => {} });
    assert.equal(store.change('settings.json', () => '{}', true), false, code);
    assert.deepEqual(fs.readdirSync(dir), []);
  }
});

test('a broken settings link during an edit reports the read error and releases the lock', (t) => {
  const dir = tempDir(t);
  fs.symlinkSync('missing.json', path.join(dir, 'settings.json'));
  const warnings = [];
  const store = storeIn(dir, { warn: (text) => warnings.push(text) });
  assert.equal(store.change('settings.json', () => assert.fail('edited unreadable settings')), false);
  assert.match(warnings[0], /ENOENT/);
  assert.deepEqual(fs.readdirSync(dir), ['settings.json']);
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

test('a missing temporary file does not prove that someone else changed settings', (t) => {
  const dir = tempDir(t);
  const remove = (name, [temp]) => { if (name === 'linkSync') fs.unlinkSync(temp); };
  const store = storeIn(dir, { fs: recording(fs, remove).api });
  assert.throws(() => store.change('settings.json', () => '{}', true), {
    code: 'ENOENT', message: /may have lost the lock for settings\.json/,
  });
  assert.deepEqual(fs.readdirSync(dir), []);
});

test('a denied startup read releases the lock without editing or reporting a save', (t) => {
  const dir = tempDir(t);
  let owned;
  const deny = (name) => {
    if (name !== 'readFileSync') return;
    owned = fs.existsSync(path.join(dir, 'settings.json.lock', '4242.tmp'));
    throw Object.assign(new Error('denied'), { code: 'EACCES' });
  };
  const store = storeIn(dir, { fs: recording(fs, deny).api, warn: () => {} });
  assert.equal(store.change('settings.json', () => assert.fail('edited unreadable settings'), true), false);
  assert.equal(owned, true);
  assert.deepEqual(fs.readdirSync(dir), []);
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
    assert.throws(() => drive.writeFileSync(taken, '', { flag: 'wx' }), { code: 'EEXIST' });
  }
  assert.throws(() => drive.openSync('C:\\Own\\missing', 'r+'), { code: 'ENOENT' });
  const { O_RDWR, O_TRUNC, O_WRONLY } = fs.constants;
  for (const flags of [O_WRONLY | O_TRUNC, O_RDWR | O_TRUNC]) {
    assert.throws(() => drive.openSync(file, flags), { code: 'EINVAL' });
    assert.throws(() => drive.writeFileSync(file, '', { flag: flags }), { code: 'EINVAL' });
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
  assert.deepEqual([fs.readFileSync(file, 'utf8'), fs.readdirSync(dir)], ['old', ['settings.json']]);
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

test('a competing creator that disappears before the fresh read ends first-run creation', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  let collided = false;
  const { api } = recording(fs, (name) => {
    if (name === 'linkSync' && !collided) {
      collided = true;
      fs.writeFileSync(file, '{}');
    }
    if (name === 'readFileSync' && collided) fs.unlinkSync(file);
  });
  const store = storeIn(dir, { fs: api });
  assert.equal(store.change('settings.json', () => '{}', true), false);
  assert.deepEqual(fs.readdirSync(dir), []);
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
  let collided = false;
  const { api } = recording(fs, (name, [target]) => {
    if (name === 'linkSync' && !collided) {
      collided = true;
      fs.writeFileSync(file, '{}');
    } else if (target === file && collided) {
      if (name === 'readFileSync' && fs.readFileSync(file, 'utf8') === '{}') fs.unlinkSync(file);
      if (name === 'lstatSync') fs.writeFileSync(file, '{"v":1}');
    }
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
  assert.deepEqual([changed, edited, fs.readdirSync(dir)], [false, false, []]);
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

test('an inaccessible lock link stops cleanup before it touches the other directory', (t) => {
  const root = tempDir(t);
  const dir = path.join(root, 'app');
  const other = path.join(root, 'other');
  const file = path.join(other, 'keep.txt');
  const lock = path.join(dir, 'settings.json.lock');
  fs.mkdirSync(dir);
  fs.mkdirSync(other);
  fs.writeFileSync(file, 'keep');
  fs.symlinkSync(other, lock);
  const { api } = recording(fs, (name, [target]) => {
    if (name === 'realpathSync' && target === lock) throw Object.assign(new Error('cannot resolve'), { code: 'EACCES' });
  });
  const store = storeIn(dir, { fs: api, sleep() {}, warn() {} });
  try {
    assert.throws(() => store.change('settings.json', () => 'mine'), { code: 'EACCES' });
  } finally {
    assert.equal(fs.existsSync(file) && fs.readFileSync(file, 'utf8'), 'keep');
  }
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
  assert.doesNotThrow(() => storeIn(dir, { fs: api }).write('last-good.json', 'first'));
  // Two for the folder that was missing at first, and one before the file is published.
  assert.deepEqual([lookups, fs.readFileSync(path.join(dir, 'last-good.json'), 'utf8')], [3, 'first']);
});

test('a settings lock on a different volume is retryable without entering it', (t) => {
  const dir = tempDir(t);
  const file = path.join(dir, 'settings.json');
  const lock = file + '.lock';
  fs.writeFileSync(file, 'old');
  fs.mkdirSync(lock);
  const marker = path.join(lock, 'keep');
  fs.writeFileSync(marker, 'other');
  // Model a mounted folder reported as a directory by lstat. The
  // device numbers differ by one above Number's exact integer range.
  const { api, log } = recording(fs);
  const volume = 2n ** 54n;
  const drive = Object.create(api);
  for (const method of ['statSync', 'lstatSync']) {
    drive[method] = (target, options) => {
      const info = api[method](target, options);
      if (!info) return info;
      const dev = target === lock ? volume + 1n : volume;
      info.dev = options?.bigint ? dev : Number(dev);
      return info;
    };
  }
  const store = storeIn(dir, { fs: drive, sleep() {} });
  try {
    assert.throws(() => store.change('settings.json', () => 'mine', false), /another copy/);
  } finally {
    const access = log.filter(([op, target]) => ['mkdirSync', 'rmdirSync', 'readdirSync', 'rmSync'].includes(op) &&
      (target === lock || target === marker));
    assert.deepEqual([access, store.read('settings.json'), fs.existsSync(marker) && fs.readFileSync(marker, 'utf8')],
      [[], 'old', 'other']);
  }
});

test('a lock redirected during the wait cannot be reclaimed', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  const other = path.join(dir, 'other');
  fs.mkdirSync(lock);
  fs.mkdirSync(other);
  let switched = false;
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api, warn() {}, sleep() {
    if (switched) return;
    switched = true;
    fs.rmdirSync(lock);
    fs.symlinkSync(other, lock);
  } });
  assert.throws(() => store.change('settings.json', () => 'mine'), /another copy/);
  const touched = log.some(([op, target]) => target === lock && (op === 'readdirSync' || op === 'rmdirSync'));
  assert.deepEqual([switched, fs.readlinkSync(lock), touched], [true, other, false]);
});

test('waiting on a lock with a nested folder never attempts removal', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  const child = path.join(lock, 'other');
  fs.mkdirSync(child, { recursive: true });
  const { api, log } = recording(fs);
  const store = storeIn(dir, { fs: api, sleep() {} });
  assert.throws(() => store.change('settings.json', () => 'new'), /another copy/);
  const attempts = log.filter(([name]) => name === 'rmSync' || name === 'rmdirSync');
  assert.deepEqual([attempts, fs.readdirSync(lock)], [[], ['other']]);
});

test('a different volume detected after listing stops all further lock attempts', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  fs.mkdirSync(lock);
  const { api, log } = recording(fs);
  const drive = Object.create(api);
  let listed = false;
  drive.readdirSync = (target) => {
    const files = api.readdirSync(target);
    if (target === lock) listed = true;
    return files;
  };
  drive.lstatSync = (target, options) => {
    const info = api.lstatSync(target, options);
    if (listed && target === lock) info.dev += 1n;
    return info;
  };
  const store = storeIn(dir, { fs: drive, sleep() {} });
  assert.throws(() => store.change('settings.json', () => 'new'), /another copy/);
  const after = log.slice(log.findIndex(([call]) => call === 'readdirSync') + 1);
  const attempts = after.filter(([call]) => call === 'mkdirSync' || call === 'rmdirSync');
  assert.deepEqual([listed, attempts.length], [true, 0]);
});

test('a lock missing during listing does not authorize removing a new lock', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  fs.mkdirSync(lock);
  fs.utimesSync(lock, 1, 1);
  const marker = path.join(lock, '99.tmp');
  const { api, log } = recording(fs, (call, [target]) => {
    if (call !== 'readdirSync' || target !== lock || fs.existsSync(marker)) return;
    // Model a missed lookup and a new writer with the same directory
    // identity and timestamp. Only the failed listing distinguishes it.
    fs.writeFileSync(marker, 'new lock');
    fs.utimesSync(lock, 1, 1);
    throw Object.assign(new Error('lock disappeared'), { code: 'ENOENT' });
  });
  const store = storeIn(dir, { fs: api, sleep() {} });
  assert.throws(() => store.change('settings.json', () => 'new'), /another copy/);
  const attempts = log.filter(([call]) => call === 'rmdirSync' || call === 'rmSync');
  assert.deepEqual([fs.readFileSync(marker, 'utf8'), attempts.length], ['new lock', 0]);
});

test('an empty listing cannot authorize removal after the lock directory changes', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  const old = path.join(dir, 'old');
  fs.mkdirSync(lock);
  fs.utimesSync(lock, 1, 1); // A replacement can share this timestamp.
  const { api, log } = recording(fs);
  const drive = Object.create(api);
  drive.readdirSync = (target) => {
    const files = api.readdirSync(target);
    if (target === lock && !fs.existsSync(old)) {
      fs.renameSync(lock, old);
      fs.mkdirSync(lock);
      fs.writeFileSync(path.join(lock, '99.tmp'), 'new');
      fs.utimesSync(lock, 1, 1);
    }
    return files;
  };
  const store = storeIn(dir, { fs: drive, sleep() {} });
  assert.throws(() => store.change('settings.json', () => 'new'), /another copy/);
  assert.deepEqual([fs.existsSync(old), log.some(([op]) => op === 'rmdirSync')], [true, false]);
});

for (const phase of ['during the wait', 'after listing']) {
  test('a same-volume redirect ' + phase + ' stops lock takeover', (t) => {
    const dir = tempDir(t);
    const lock = path.join(dir, 'settings.json.lock');
    const other = path.join(dir, 'backup');
    fs.mkdirSync(lock);
    fs.mkdirSync(other);
    // Model a junction where lstat reports an ordinary directory on the
    // same device, but native resolution follows it to a different path.
    let redirected = false;
    let detected = false;
    const attempts = [];
    const { api } = recording(fs, (op, [target]) => {
      if (target !== lock) return;
      if (redirected && ['readdirSync', 'rmdirSync'].includes(op)) attempts.push(op);
      // The wait may continue until the first lookup sees the redirect.
      if (detected && op === 'mkdirSync') attempts.push(op);
      if (op === 'readdirSync' && phase === 'after listing') redirected = true;
    });
    const drive = Object.create(api);
    drive.realpathSync = { native(target) {
      if (target === lock && redirected) {
        detected = true;
        return fs.realpathSync.native(other);
      }
      return fs.realpathSync.native(target);
    } };
    const store = storeIn(dir, { fs: drive, sleep() {
      if (phase === 'during the wait') redirected = true;
    } });
    try {
      assert.throws(() => store.change('settings.json', () => 'new'), /another copy/);
    } finally {
      assert.deepEqual([detected, attempts, fs.existsSync(lock)], [true, [], true]);
    }
  });
}

test('a lock released during native resolution allows a fresh acquisition', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  fs.mkdirSync(lock);
  let waiting = false;
  let released = false;
  const { api } = recording(fs, (call, [target]) => {
    if (call === 'realpathSync' && target === lock && waiting && !released) {
      fs.rmdirSync(lock);
      released = true;
    }
  });
  const store = storeIn(dir, { fs: api, sleep() { waiting = true; } });
  store.change('settings.json', () => 'saved');
  assert.deepEqual([released, store.read('settings.json'), fs.readdirSync(dir)], [true, 'saved', ['settings.json']]);
});

for (const lookup of ['initial lookup', 'retry after a miss']) {
  test('a lock redirect on the ' + lookup + ' still blocks takeover after the link is gone', (t) => {
    const dir = tempDir(t);
    const lock = path.join(dir, 'settings.json.lock');
    const backup = path.join(dir, 'backup');
    fs.mkdirSync(backup);
    if (lookup === 'initial lookup') fs.symlinkSync(backup, lock);
    const { api, log } = recording(fs);
    const drive = Object.create(api);
    let retry = false;
    drive.realpathSync = { native(target) {
      if (target !== lock || !fs.existsSync(backup)) return api.realpathSync.native(target);
      if (lookup === 'retry after a miss' && !retry) {
        // A concurrent creator supplies a directory, triggering a second lookup.
        fs.mkdirSync(lock);
        retry = true;
        throw Object.assign(new Error('missing lock'), { code: 'ENOENT' });
      }
      if (retry) {
        fs.rmdirSync(lock);
        fs.symlinkSync(backup, lock);
      }
      const resolved = api.realpathSync.native(lock);
      fs.unlinkSync(lock);
      fs.renameSync(backup, lock);
      return resolved;
    } };
    const store = storeIn(dir, { fs: drive, sleep() {} });
    store.write('settings.json', 'old');
    const save = () => store.change('settings.json', () => 'new');
    try {
      assert.throws(save, /another copy/);
    } finally {
      const touched = log.some(([op, file]) => file === lock && ['mkdirSync', 'readdirSync', 'rmdirSync'].includes(op));
      assert.deepEqual([touched, fs.existsSync(backup), fs.existsSync(lock), store.read('settings.json')],
        [false, false, true, 'old']);
    }
    fs.rmdirSync(lock);
    save();
    assert.equal(store.read('settings.json'), 'new');
  });
}

test('a different volume seen only on the first lock miss stops takeover', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  fs.mkdirSync(lock);
  const { api, log } = recording(fs);
  const drive = Object.create(api);
  let missed = false;
  let mounted = false;
  drive.realpathSync = { native(target) {
    if (target === lock && !missed) {
      missed = true;
      throw Object.assign(new Error('missing lock'), { code: 'ENOENT' });
    }
    return api.realpathSync.native(target);
  } };
  drive.lstatSync = (target, options) => {
    const info = api.lstatSync(target, options);
    // Only the fallback inspection sees the mount. Every later
    // lookup sees the original empty directory on the local volume.
    if (target === lock && missed && !mounted) {
      mounted = true;
      info.dev += options?.bigint ? 1n : 1;
    }
    return info;
  };
  const store = storeIn(dir, { fs: drive, sleep() {} });
  try {
    assert.throws(() => store.change('settings.json', () => 'new'), /another copy/);
  } finally {
    const touched = log.some(([op, file]) => file === lock && ['mkdirSync', 'readdirSync', 'rmdirSync'].includes(op));
    assert.deepEqual([mounted, touched, fs.existsSync(lock), store.read('settings.json')], [true, false, true, null]);
  }
});

test('a writer changing the empty directory after listing prevents a removal attempt', (t) => {
  const dir = tempDir(t);
  const lock = path.join(dir, 'settings.json.lock');
  const marker = path.join(lock, '99.tmp');
  fs.mkdirSync(lock);
  fs.utimesSync(lock, 1, 1); // Distinguish the edit even on a coarse clock.
  const { api, log } = recording(fs);
  const drive = Object.create(api);
  drive.readdirSync = (target) => {
    const files = api.readdirSync(target);
    if (target === lock) fs.writeFileSync(marker, 'active');
    return files;
  };
  const store = storeIn(dir, { fs: drive, sleep() {} });
  assert.throws(() => store.change('settings.json', () => 'mine'), /another copy/);
  const removed = log.some(([op]) => op === 'rmdirSync' || op === 'rmSync');
  assert.deepEqual([removed, fs.readFileSync(marker, 'utf8')], [false, 'active']);
});
