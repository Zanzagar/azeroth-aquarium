'use strict';
// One save file in memory, for the poller's tests. Its fs offers stat and readFile only: any other call fails the test,
// so the poller cannot open a handle, watch, or write. Every call is logged with the time it was made.

const error = (code) => Object.assign(new Error(`${code}: the fake save says so`), { code });

function createSaveFile(file, clock) {
  const log = [];
  let content = null; // null: no such file
  let mtimeMs = 0;
  let size = 0;
  let readError = null;
  let statError = null;
  let holdRead = null;
  let holdStat = null;
  const held = (set) => {
    let release;
    set(new Promise((resolve) => { release = resolve; }));
    return () => { set(null); release(); };
  };
  const api = {
    async stat(p) {
      log.push({ at: clock(), call: 'stat', file: p });
      if (holdStat) await holdStat;
      if (statError) throw error(statError);
      if (p !== file || content === null) throw error('ENOENT');
      return { isFile: () => true, size, mtimeMs };
    },
    async readFile(...args) {
      log.push({ at: clock(), call: 'readFile', file: args[0], args });
      if (holdRead) await holdRead;
      if (readError) throw error(readError);
      if (args[0] !== file || content === null) throw error('ENOENT');
      return Buffer.from(content);
    },
  };
  const fs = new Proxy(api, {
    get(target, name) {
      if (Object.hasOwn(target, name)) return target[name];
      throw new Error(`the poller used fs.${String(name)}: it may only stat and readFile`);
    },
  });
  return {
    fs,
    log,
    reads: () => log.filter((l) => l.call === 'readFile').length,
    stats: () => log.filter((l) => l.call === 'stat').length,
    // As the client saves: new bytes and a new modified time (now, unless given).
    write(text, at = clock()) { content = Buffer.from(text, 'latin1'); size = content.length; mtimeMs = at; },
    // New bytes that the size and time do not show yet, as while a writer still holds the file open.
    writeUnseen(text) { content = Buffer.from(text, 'latin1'); },
    remove() { content = null; },
    failReads(code) { readError = code; },
    failStats(code) { statError = code; },
    // Holds the next reads, or the next stats, until the returned function is called.
    hold: () => held((promise) => { holdRead = promise; }),
    holdStats: () => held((promise) => { holdStat = promise; }),
  };
}

module.exports = { createSaveFile };
