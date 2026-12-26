'use strict';
// A small file system in memory, with Windows paths, for tests of the whole shell. It holds the calls these tests come to,
// and nothing more. Any other call throws, and is listed by unknownCalls(): a test file that uses this asks for the list
// after each test, or a catch in the code under test would hide the call. Every change is logged with the path it
// touched.
const assert = require('node:assert/strict');
const { win32 } = require('node:path');
const { Readable } = require('node:stream');
const { O_CREAT } = require('node:fs').constants;
const { ALONE, refuseFlags, refuseSharing } = require('./windows-open.js');

const fail = (code, p) => Object.assign(new Error(`${code}: ${p}`), { code });

const unknown = [];
// The calls made, since it was last asked, that are not here.
const unknownCalls = () => unknown.splice(0);

function createMemoryFs(clock, resolve = (name) => name) {
  const files = new Map(); // lower-cased path -> { path, file }, file being { bytes, mtimeMs, ino, moved }, shared by hard links
  let moves = 0n; // a change time of its own for every rename, link and deletion
  let nextInode = 0n;
  const folderIds = new Map();
  const folders = new Set(); // lower-cased paths
  const changes = [];
  const listings = []; // when a folder was listed
  const failing = new Map(); // call name -> { code, only }, only being the one path it fails for
  const descriptors = new Map(); // of the files opened: number -> { path, file, alone, by }
  let descriptor = 100;
  let running = null; // the program() whose call this is
  const key = (p) => {
    const name = win32.normalize(resolve(p)).toLowerCase();
    return name.endsWith(win32.sep) && name !== win32.parse(name).root ? name.slice(0, -1) : name;
  };
  const addFolders = (p) => {
    for (let d = win32.dirname(p); d !== win32.dirname(d); d = win32.dirname(d)) folders.add(key(d));
  };
  const put = (p, text) => {
    addFolders(p);
    files.set(key(p), { path: win32.normalize(p), file: { bytes: Buffer.from(text, 'utf8'), mtimeMs: clock(), ino: ++nextInode, moved: 0n } });
  };
  // As wx does: a new file, or none.
  const make = (p) => {
    if (!folders.has(key(win32.dirname(p)))) throw fail('ENOENT', p);
    if (files.has(key(p)) || folders.has(key(p))) throw fail('EEXIST', p);
    put(p, '');
    changes.push(['create', p]);
  };
  const take = (p) => {
    const entry = files.get(key(p));
    if (!entry) throw fail('ENOENT', p);
    return entry.file;
  };
  // Every look into a file opens it, if only for a moment.
  const opened = (p, alone = false) => {
    const file = alone && folders.has(key(p)) ? key(p) : take(p);
    refuseSharing(descriptors.values(), file, alone, p);
    return file;
  };
  const hold = (p, alone) => {
    descriptors.set(++descriptor, { path: p, file: opened(p, alone), alone, by: running });
    return descriptor;
  };
  const realpath = (p) => {
    if (!files.has(key(p)) && !folders.has(key(p))) throw fail('ENOENT', p);
    return win32.normalize(resolve(p));
  };
  const strict = (api, name) => new Proxy(api, {
    get(target, property) {
      if (failing.has(property)) {
        const { code, only } = failing.get(property);
        return (...args) => { if (only === undefined || args[0] === only) throw fail(code, property); return target[property](...args); };
      }
      if (Object.hasOwn(target, property)) return target[property];
      unknown.push(`${name}.${String(property)}`);
      throw new Error(`${name}.${String(property)} is not in test/helpers/memory-fs.js`);
    },
  });
  const namesIn = (p) => {
    if (!folders.has(key(p))) throw fail('ENOENT', p);
    const all = [...[...files.values()].map((f) => f.path), ...folders];
    return all.filter((q) => key(win32.dirname(q)) === key(p)).map((q) => win32.basename(q));
  };
  const promises = strict({
    async readdir(p) {
      listings.push(clock());
      return namesIn(p).map((name) => name.toUpperCase());
    },
    async stat(p) {
      const file = take(p);
      return { isFile: () => true, size: file.bytes.length, mtimeMs: file.mtimeMs };
    },
    async readFile(p, encoding) {
      const { bytes } = opened(p);
      return encoding ? bytes.toString(encoding) : Buffer.from(bytes);
    },
  }, 'fs.promises');
  function stat(p, { throwIfNoEntry = true, bigint = false } = {}) {
    if (folders.has(key(p))) {
      const name = key(p);
      if (!folderIds.has(name)) folderIds.set(name, ++nextInode);
      const marks = bigint ? { dev: 1n, ino: folderIds.get(name), size: 0n, mtimeNs: 1n, ctimeNs: 1n, birthtimeNs: 1n } : {};
      return { ...marks, isFile: () => false, isDirectory: () => true };
    }
    if (!throwIfNoEntry && !files.has(key(p))) return undefined;
    return statOf(take(p), { bigint });
  }
  function statOf({ bytes, mtimeMs, ino, moved }, { bigint = false } = {}) {
    const dates = { atime: new Date(mtimeMs), mtime: new Date(mtimeMs) };
    if (bigint) {
      const time = BigInt(Math.floor(mtimeMs * 1e6));
      return { ...dates, isFile: () => true, mode: 0o100666n, dev: 1n, ino, size: BigInt(bytes.length), birthtimeNs: time, mtimeNs: time, ctimeNs: time + moved,
        nlink: BigInt([...files.values()].filter((entry) => entry.file.ino === ino).length) };
    }
    return { isFile: () => true, size: bytes.length, mtimeMs, ...dates };
  }
  const fs = strict({
    promises,
    readFileSync(p, encoding) {
      if (folders.has(key(p))) throw fail('EISDIR', p);
      const { bytes } = opened(p);
      return encoding ? bytes.toString(encoding) : Buffer.from(bytes);
    },
    readdirSync: namesIn,
    mkdirSync(p, { recursive = false } = {}) {
      if (!recursive && (folders.has(key(p)) || files.has(key(p)))) throw fail('EEXIST', p);
      changes.push(['mkdir', p]);
      folders.add(key(p));
      addFolders(p);
    },
    rmdirSync(p) {
      if (namesIn(p).length > 0) throw fail('ENOTEMPTY', p);
      changes.push(['remove', p]);
      folders.delete(key(p));
      folderIds.delete(key(p));
    },
    writeSync(fd, bytes, offset, length, position) { // over what is there: what was longer keeps its end
      const { path, file } = descriptors.get(fd);
      if (position > file.bytes.length) throw new Error('writeSync past the end is not in test/helpers/memory-fs.js');
      const written = bytes.subarray(offset, offset + length);
      Object.assign(file, { bytes: Buffer.concat([file.bytes.subarray(0, position), written, file.bytes.subarray(position + length)]), mtimeMs: clock() });
      changes.push(['write', path]);
      return written.length;
    },
    ftruncateSync(fd, size) {
      const { path, file } = descriptors.get(fd);
      file.bytes = file.bytes.subarray(0, size);
      changes.push(['truncate', path]);
    },
    fsyncSync(fd) { assert.ok(descriptors.has(fd)); },
    renameSync(from, to) {
      if (folders.has(key(to))) throw fail('EISDIR', to);
      const file = take(from);
      changes.push(['rename', to]);
      files.delete(key(from));
      file.moved = ++moves;
      files.set(key(to), { path: win32.normalize(to), file }); // its time stays
      for (const open of descriptors.values()) if (open.file === file) open.path = to;
    },
    linkSync(from, to) {
      if (files.has(key(to)) || folders.has(key(to))) throw fail('EEXIST', to);
      const file = take(from);
      changes.push(['link', to]);
      file.moved = ++moves;
      files.set(key(to), { path: win32.normalize(to), file });
    },
    lstatSync: stat,
    statSync: stat,
    unlinkSync(p) { take(p).moved = ++moves; changes.push(['remove', p]); files.delete(key(p)); },
    createReadStream(p) {
      const fd = hold(p, false);
      const stream = Readable.from([take(p).bytes], { objectMode: false });
      process.nextTick(() => stream.emit('open', fd));
      return stream.once('close', () => descriptors.delete(fd));
    },
    openSync(p, flags) {
      refuseFlags(flags, p);
      if (![ALONE, O_CREAT | ALONE, 'r+', 'wx'].includes(flags)) throw new Error(`openSync with ${flags} is not in test/helpers/memory-fs.js`);
      if (flags === 'wx' || (flags === (O_CREAT | ALONE) && !files.has(key(p)) && !folders.has(key(p)))) make(p);
      return hold(p, typeof flags === 'number');
    },
    closeSync(fd) { descriptors.delete(fd); },
    fstatSync: (fd, options) => statOf(descriptors.get(fd).file, options), // the file opened, whatever has its name now
    realpathSync: Object.assign(realpath, { native: realpath }),
  }, 'fs');
  // Another program on this drive, with the same files. When it is ended, Windows closes what it had open, and nothing it
  // still asks for is done, because a program that is killed runs no finally block.
  function program() {
    const me = {};
    let ended = false;
    const live = (call) => (...args) => {
      if (ended) throw fail('ENDED', 'this program');
      running = me;
      try { return call(...args); } finally { running = null; }
    };
    const view = (api) => new Proxy(api, { get(target, name) {
      const call = target[name];
      return typeof call === 'function' ? Object.assign(live(call), call.native && { native: live(call.native) }) : view(call);
    } });
    return {
      fs: view(fs),
      end() { ended = true; for (const [fd, { by }] of descriptors) if (by === me) descriptors.delete(fd); },
    };
  }
  return {
    fs,
    program,
    changes,
    listings,
    put,
    remove: (p) => files.delete(key(p)),
    // Makes one call fail with this error code until told otherwise (null), for every path or for one.
    fail(call, code, only) { if (code) failing.set(call, { code, only }); else failing.delete(call); },
    text: (p) => (files.has(key(p)) ? take(p).bytes.toString('utf8') : null),
    list: () => [...files.values()].map((f) => f.path).sort(),
    hasFolder: (p) => folders.has(key(p)),
  };
}

module.exports = { createMemoryFs, unknownCalls };
