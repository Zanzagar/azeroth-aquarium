'use strict';
// The companion's own two files, settings.json and last-good.json, and the folders beside them that hold Chromium's data
// (asap-plan.md section 3.2). Only this module and install.js, which makes the .scr, write to the disk. This one writes
// those names only, and beside a file, while it is written, its temporary copy and its lock. It does so in the companion's
// own folder only, and refuses a folder that lies inside the WoW folder, links and junctions followed
// (companion-data-channel.md section 8.5). A failed or interrupted write can leave its temporary copy.
//
// Each write goes to a temporary file beside the target, is flushed, then published in one step, so a crash or a power
// cut leaves either the old file or the new one, never half of one. The calls are synchronous: the files are a few
// kilobytes and change rarely, and a write is then finished when the call returns, also while the app is quitting.
const nodeFs = require('node:fs');
const nodePath = require('node:path');
const { isInside, leadsInside, realPlace } = require('./inside.js');

const SETTINGS = 'settings.json';
const LAST_GOOD = 'last-good.json';
const FILES = new Set([SETTINGS, LAST_GOOD]);
// One per mode (mode.js), because the viewer and the screensaver can run at the same time, and a Chromium data folder
// belongs to one process on one desktop (screensaver-tech.md section 2.5).
const FOLDERS = new Set(['viewer', 'settings', 'screensaver']);
// How long one copy of the app waits for another's change, which takes a few milliseconds: half a second, twice at most.
const LOCK_TRIES = 50;
const LOCK_WAIT_MS = 10;

const pause = (ms) => { Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms); };

// createStore({ dir, wowFolder, warn }) -> { read, write, change, makeFolder }
//   dir        the companion's folder. The first write makes it.
//   wowFolder  () -> the WoW folder in use now.
//   warn       (text) told of a lock that could not be removed, a temporary name whose file was left alone or could not be
//              closed, and settings that could not be read or created.
//   pid        goes into the temporary names, so two copies of the app never share one.
//   sleep      (ms) waits without giving way, as everything here does.
// read(name) -> text (empty for malformed settings bytes), or null when missing. write(name, text) throws when it could not be stored.
// change(name, edit, starting, canMerge) stores edit(text) or throws on a failed write.
// Pass starting = false for settings already seen, true for the first
// save. A generic edit may create a missing file.
// Check each intervening edit with canMerge, even when out of retries.
// If supplied, canMerge also checks a competing creator and the fresh
// input on retry. Without it, only generic edits may retry a changed
// file after the flush. The first-run editor can handle a new file.
// If edit returns null, leave that file untouched. If another writer creates
// the file first, repeat the edit on the new contents. A settings read
// failure returns false so the shell can protect the file for this run.
// makeFolder(mode) -> the path of that mode's folder, which then exists.
function createStore({ dir, wowFolder, warn, fs = nodeFs, path = nodePath, pid = process.pid, sleep = pause }) {
  function fileOf(name) {
    if (!FILES.has(name)) throw new Error(`${name} is not one of the companion's files`);
    return path.join(dir, name);
  }

  // Every folder the companion makes is made here.
  function makeOutsideWow(folder) {
    const wow = wowFolder();
    if (leadsInside(wow, folder, { fs, path })) {
      throw new Error(`${folder} is inside the WoW folder (${wow}), where the companion never writes`);
    }
    fs.mkdirSync(folder, { recursive: true });
  }

  function read(name, retry = true, strict = false, onCreator) {
    const file = fileOf(name);
    try {
      if (name !== SETTINGS) return fs.readFileSync(file, 'utf8');
      // Decoding first could silently change a damaged account or folder name.
      // Leave an optional leading byte-order mark for the JSON parser.
      const bytes = fs.readFileSync(file);
      try {
        return new TextDecoder('utf-8', { fatal: true, ignoreBOM: true }).decode(bytes);
      } catch (err) {
        // As with an empty file, there is no usable JSON. The caller
        // protects it for the rest of the session.
        if (!strict && err instanceof TypeError) return '';
        throw err;
      }
    } catch (err) {
      // ENOENT also means a link whose target is missing. A first-run
      // write in that case would replace the link itself.
      if (err.code === 'ENOENT') {
        if (name !== SETTINGS) return null;
        const entry = fs.lstatSync(file, { throwIfNoEntry: false });
        if (!entry) return null;
        // Only an initial lookup without an established file can accept one that appeared
        // after ENOENT. Losing that file again is a failed read.
        if (retry && entry.isFile()) {
          onCreator?.();
          const fresh = read(name, false, strict);
          if (fresh !== null) return fresh;
        }
      }
      throw err;
    }
  }

  // Puts the text, and nothing else, in the file with this descriptor and on the disk. The file is emptied once it is
  // open: Windows refuses O_TRUNC without O_CREAT with EINVAL (measured with Node v24.22.1 on 2026-12-25). Each part is
  // written at its own place in the file, because an earlier text may have gone through the same descriptor.
  function fill(fd, text) {
    const bytes = Buffer.from(text);
    fs.ftruncateSync(fd, 0);
    for (let at = 0; at < bytes.length;) at += fs.writeSync(fd, bytes, at, bytes.length - at, at);
    fs.fsyncSync(fd);
  }

  // The temporary files of write(): name -> { fd, temp }. Each stays open from the moment it is made until it is published,
  // and a write that failed is tried again through that descriptor. So nothing is opened by a name that may be another
  // file's by then, and nothing has to be removed by one (owner-forks.md#decided-spyglass-cleanup-handle-2026-12-18). A run
  // leaves one for each name at most, unless somebody moves it or the folder, or Windows makes one and has no file handle
  // left for it (EMFILE). change() closes its file before the rename instead. That one lies in this copy's own lock, is made
  // anew for every change, and goes with the lock.
  const drafts = new Map();
  let number = 0; // of the next one. A name found taken is not tried again

  // A new one, or null when its name was taken.
  function openDraft(name) {
    const temp = `${fileOf(name)}.${pid}.${number}.tmp`;
    try {
      // Makes a new file or fails. Written through a link, the text would land wherever that leads.
      const draft = { fd: fs.openSync(temp, 'wx'), temp };
      drafts.set(name, draft);
      return draft;
    } catch (err) {
      if (err.code !== 'EEXIST') throw err;
      number += 1;
      warn(`${temp} was there already and was left alone`);
      return null;
    }
  }

  // Whether the draft's name still is that of the open file. No other file can get its number while it is open.
  function isOwn({ fd, temp }) {
    const entry = fs.lstatSync(temp, { bigint: true, throwIfNoEntry: false });
    const own = fs.fstatSync(fd, { bigint: true });
    if (entry === undefined) return false;
    // Windows gives 0 or all ones where a file has no number of its own (MS-FSCC, 64-bit file ID).
    if ([0n, -1n].some((none) => own.ino === none || entry.ino === none)) throw new Error(`${temp} cannot be told from other files on this drive`);
    return entry.isFile() && entry.dev === own.dev && entry.ino === own.ino;
  }

  function write(name, text) {
    const file = fileOf(name);
    let tries = 2; // a file that is lost gets one more in the same call
    for (;;) {
      makeOutsideWow(dir);
      const draft = drafts.get(name) ?? openDraft(name);
      if (draft === null) continue;
      fill(draft.fd, text);
      makeOutsideWow(dir); // looked at again, because by now it can be a link to another folder
      const own = isOwn(draft);
      // Windows renames a file that is open here, because libuv opens it with "share = FILE_SHARE_READ | FILE_SHARE_WRITE |
      // FILE_SHARE_DELETE;" (v1.52.1, src/win/fs.c, fs__open). Measured with small files on 2026-12-25, also after a rename
      // that another program had blocked (owner-forks.md#decided-spyglass-lock-2026-12-25). Such a refusal is thrown here,
      // and the draft stays open for the next try.
      if (own) fs.renameSync(draft.temp, file);
      drafts.delete(name);
      try {
        fs.closeSync(draft.fd);
      } catch (err) {
        warn(`${draft.temp} could not be closed: ${err.message}`); // what was published is stored all the same
      }
      if (own) return;
      number += 1;
      tries -= 1;
      const lost = `${draft.temp} is no longer this run's file, so what is there was left alone`;
      if (tries === 0) throw new Error(lost);
      warn(lost);
    }
  }

  // Two copies of the app can change a file at the same moment (the viewer, and the .scr's settings), and the second
  // would then undo the first. So a change holds a lock from the read to the rename: a folder beside the file, where this
  // copy's temporary file lies, and no other's. The rename takes it out of there. So a copy that was stalled, and whose
  // lock was taken over meanwhile, finds its file gone and changes nothing, however long it was.
  function change(name, edit, starting = null, canMerge = null) {
    const file = fileOf(name);
    const established = name === SETTINGS && starting === false;
    makeOutsideWow(dir);
    const mine = `${pid}.tmp`;
    const lock = hold(name, mine);
    try {
      const temp = path.join(lock, mine);
      for (let attempt = 0; attempt < 2; attempt += 1) {
        let current;
        let competing = starting || attempt > 0;
        try {
          current = read(name, starting !== false && attempt === 0, true, () => { competing = true; });
        } catch (err) {
          if (name !== SETTINGS) throw err;
          warn(`${name} could not be read: ${err.message}`);
          return false; // No safe starting point for edits.
        }
        // A retry means we have already seen another file at this name.
        if ((established || attempt) && current === null) return false;
        // A creator may have beaten us, or another version may have
        // arrived since we approved the contents seen during the flush.
        if (competing && current !== null && canMerge && !canMerge(current)) return false;
        const next = edit(current);
        if (next === null) return true;
        try {
          // r+ makes no file, so a takeover leaves the old writer none.
          const fd = fs.openSync(temp, 'r+');
          try {
            fill(fd, next);
          } finally {
            fs.closeSync(fd);
          }
          if (current !== null) {
            // Editors do not use our lock. Check again after flushing,
            // while there is still time to abandon the replacement.
            let latest;
            try {
              latest = read(name, false, true);
            } catch (err) {
              warn(`${name} could not be rechecked: ${err.message}`);
              return false;
            }
            if (latest === null) return false;
            if (latest !== current) {
              // The next read may see a repair. Protect the exact version we saw.
              if (canMerge ? !canMerge(latest) : starting !== null) return false;
              if (attempt) throw new Error(`${name} changed again during the save`);
              continue;
            }
            fs.renameSync(temp, file);
            return true;
          }
          // A rename could overwrite an editor's file. Link the finished
          // contents only if the name is still free, then remove the temp
          // in clear(). A competing creator gets one fresh locked read.
          try {
            fs.linkSync(temp, file);
            return true;
          } catch (err) {
            // EISDIR is FAT32 and exFAT on Windows: CreateHardLinkW fails there with ERROR_INVALID_FUNCTION, which libuv
            // reports so (v1.52.1, src/win/error.c).
            if (starting && ['ENOTSUP', 'EOPNOTSUPP', 'ENOSYS', 'EXDEV', 'EPERM', 'EACCES', 'EISDIR'].includes(err.code)) {
              warn(`${name} could not be created: ${err.message}`);
              return false;
            }
            if (err.code !== 'EEXIST' || attempt) throw err;
          }
        } catch (err) {
          if (err.code === 'ENOENT') err.message = `This copy may have lost the lock for ${name} to another copy or a cleanup. ${err.message}`;
          throw err;
        }
      }
    } finally {
      clear(lock, [mine]);
    }
  }

  // A mounted volume can look like an ordinary directory. Check the
  // entry without following a link and compare exact device numbers.
  function lockEntry(lock) {
    const entry = fs.lstatSync(lock, { bigint: true, throwIfNoEntry: false });
    if (entry && (!entry.isDirectory?.() || entry.isSymbolicLink?.() ||
        entry.dev !== fs.statSync(dir, { bigint: true }).dev)) {
      throw new Error(`another copy may own the lock at ${lock}`);
    }
    return entry;
  }

  function inspectLock(lock) {
    const entry = lockEntry(lock);
    if (!entry) return;
    // Some junctions present as ordinary directories even to lstat.
    // Resolve both paths so a redirected data folder is handled too.
    const expected = path.join(fs.realpathSync.native(dir), path.basename(lock));
    try {
      if (fs.realpathSync.native(lock) !== expected) throw new Error(`another copy may own the redirected lock at ${lock}`);
      return entry;
    } catch (err) {
      // Released during lookup. Only a fresh acquisition is safe.
      if (err.code !== 'ENOENT') throw err;
    }
  }

  // Takes the lock for this file and gives its path. Another copy may be removing it at that moment. Windows keeps a deleted
  // folder's name until the last handle on it closes, and until then refuses to make, open or resolve it with
  // ERROR_ACCESS_DENIED, which libuv reports as EPERM (v1.52.1, src/win/error.c). So that is worth a wait and a fresh look.
  // A lock that is really forbidden gives it every time. When the path refused is the companion's own folder, or one above
  // it, no lock is going, and there is nothing to wait for.
  function hold(name, mine) {
    waits = 2 * LOCK_TRIES;
    for (let refused = 0; ; refused += 1) {
      try {
        const lock = inOwnFolder(`${name}.lock`, { lock: true });
        if (!take(lock, mine)) throw new Error(`another copy of the app is changing ${name}`);
        return lock;
      } catch (err) {
        if (err.code !== 'EPERM' || (err.path && isInside(err.path, dir, path)) || refused === LOCK_TRIES || !wait()) throw err;
      }
    }
  }

  // A timeout says nothing about ownership. Only an empty directory
  // may be reclaimed. Removing it fails if another writer has arrived.
  function take(lock, mine) {
    inspectLock(lock);
    if (waitFor(lock, mine)) return true;
    const before = inspectLock(lock);
    // A missing listing is not an empty one. A new directory at the
    // same path cannot inherit the previous directory's listing.
    const empty = before && filesIn(lock)?.length === 0;
    const after = inspectLock(lock);
    // A changed timestamp invalidates the listing. Equal timestamps
    // can miss a new writer, so removal must still be nonrecursive.
    if (empty && after && before.dev === after.dev && before.ino === after.ino &&
        before.mtimeNs === after.mtimeNs) {
      clear(lock, []);
    }
    return waitFor(lock, mine);
  }

  function waitFor(lock, mine) {
    for (let tries = 0; tries < LOCK_TRIES; tries += 1) {
      if (enter(lock, mine)) return true;
      if (!wait()) return false;
    }
    return false;
  }

  let waits = 0; // still allowed for the lock that is being taken
  function wait() {
    if (waits === 0) return false;
    waits -= 1;
    sleep(LOCK_WAIT_MS);
    return true;
  }

  // Makes the lock and puts this copy's file in it. Making a folder either works or fails when it is there. Another copy
  // may take the new folder for one left behind, remove it, and make its own: so the lock is this copy's only when its
  // file is in there, and no other.
  function enter(lock, mine) {
    try {
      fs.mkdirSync(lock);
    } catch (err) {
      if (err.code === 'EEXIST') return false;
      throw err;
    }
    let alone = false;
    try {
      fs.writeFileSync(path.join(lock, mine), '', { flag: 'wx' });
      alone = filesIn(lock)?.join() === mine;
    } catch (err) {
      if (err.code !== 'ENOENT') throw err;
    } finally {
      if (!alone) clear(lock, [mine]);
    }
    return alone;
  }

  function filesIn(lock) {
    try {
      return fs.readdirSync(lock);
    } catch (err) {
      if (err.code === 'ENOENT') return undefined;
      throw err;
    }
  }

  // Removes these files from the lock, and then the lock, which works only when no other copy's file is in it.
  function clear(lock, files) {
    try {
      for (const file of files) fs.rmSync(path.join(lock, file), { force: true });
      fs.rmdirSync(lock);
    } catch (err) {
      if (err.code !== 'ENOENT' && err.code !== 'ENOTEMPTY') warn(`${lock} could not be removed: ${err.message}`);
    }
  }

  function inOwnFolder(name, { lock = false } = {}) {
    const folder = path.join(dir, name);
    const base = realPlace(dir, { fs, path });
    const resolved = realPlace(folder, { fs, path }, lock ? lockEntry : undefined);
    if (!isInside(base, resolved, path)) throw new Error(`${folder} leads out of the companion's folder`);
    // A link can disappear before the next inspection. Even a redirect
    // within the data folder makes the lock unsafe to reclaim.
    if (lock && resolved !== path.join(base, name)) throw new Error(`another copy may own the redirected lock at ${folder}`);
    return folder;
  }

  function makeFolder(mode) {
    if (!FOLDERS.has(mode)) throw new Error(`${mode} is not one of the companion's folders`);
    const folder = inOwnFolder(mode);
    makeOutsideWow(folder);
    return folder;
  }

  return { read, write, change, makeFolder };
}

module.exports = { SETTINGS, LAST_GOOD, createStore };
