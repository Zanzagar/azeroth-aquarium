'use strict';
// The companion's own two files, settings.json and last-good.json, and the folders beside them that hold Chromium's data
// (asap-plan.md section 3.2). Only this module and install.js, which makes the .scr, write to the disk. This one writes
// those names only, and beside them their temporary copies and an empty file, settings.lock. It does so in the companion's
// own folder only, and refuses a folder that lies inside the WoW folder, links and junctions followed
// (companion-data-channel.md section 8.5). It deletes nothing: a failed or interrupted write can leave its temporary copy.
//
// Each write goes to a temporary file beside the target, is flushed, then published in one step, so a crash or a power
// cut leaves either the old file or the new one, never half of one. The calls are synchronous: the files are a few
// kilobytes and change rarely, and a write is then finished when the call returns, also while the app is quitting.
const nodeFs = require('node:fs');
const nodePath = require('node:path');
const { isInside, wowFolderAround, realPlace } = require('./inside.js');

const SETTINGS = 'settings.json';
const LAST_GOOD = 'last-good.json';
const LOCK = 'settings.lock';
const FILES = new Set([SETTINGS, LAST_GOOD]);
// One per mode (mode.js), because the viewer and the screensaver can run at the same time, and a Chromium data folder
// belongs to one process on one desktop (screensaver-tech.md section 2.5).
const FOLDERS = new Set(['viewer', 'settings', 'screensaver']);
// How long one copy of the app waits for another's change, which takes a few milliseconds: half a second at most.
const LOCK_TRIES = 50;
const LOCK_WAIT_MS = 10;
// To open a file and share it with nobody: libuv's UV_FS_O_EXLOCK (uv/win.h), as in install.js. Other systems ignore it.
const ALONE = 0x10000000;

const pause = (ms) => { Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms); };

// createStore({ dir, wowFolder, warn }) -> { read, change, makeFolder }
//   dir        the companion's folder. The first write makes it.
//   wowFolder  () -> the WoW folder, or a list of all that are known.
//   warn       (text) told of a temporary name whose file was left alone, a file or the lock that could not be closed, and
//              settings that could not be read.
//   pid        goes into the temporary names, so two copies of the app never share one.
//   sleep      (ms) waits without giving way, as everything here does.
// read(name) -> text (empty for malformed settings bytes), or null when missing.
// change(name, edit, starting, canMerge) stores edit(text) or throws on a failed write. The error has busy = true when another
// copy of the app had the lock all the time.
// Pass starting = false for settings already seen, true for the first
// save. A generic edit may create a missing file.
// Check each intervening edit with canMerge, even when out of retries.
// If supplied, canMerge also checks a competing creator and the fresh
// input on retry. Without it, only generic edits may retry a changed
// file after the flush. The first-run editor can handle a new file.
// If edit returns null, leave that file untouched. If a file appears before a
// first save is published, repeat the edit on its contents. A settings read
// failure returns false so the shell can protect the file for this run.
// makeFolder(mode) -> the path of that mode's folder, which then exists.
function createStore({ dir, wowFolder, warn, fs = nodeFs, path = nodePath, pid = process.pid, sleep = pause }) {
  function fileOf(name) {
    if (!FILES.has(name)) throw new Error(`${name} is not one of the companion's files`);
    return path.join(dir, name);
  }

  // Every folder the companion makes is made here.
  function makeOutsideWow(folder) {
    const wow = wowFolderAround(wowFolder(), folder, { fs, path });
    if (wow !== null) {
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

  // The temporary files: name -> { fd, temp }. Each stays open from the moment it is made until it is published, and one
  // that was not published is used by the next change of that name, through that descriptor. So nothing is opened
  // by a name that may be another file's by then, and nothing has to be removed by one
  // (owner-forks.md#decided-spyglass-cleanup-handle-2026-12-18). A run leaves one for each name at most, unless somebody
  // moves it or the folder, or Windows makes one and has no file handle left for it (EMFILE).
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

  // Puts the text in this name's temporary file, and on the disk. That file is there under its own name before and after:
  // one that was kept from an earlier try can have been moved, even to the name it was made for.
  function fillDraft(name, text) {
    let tries = 2; // a file that is lost gets one more in the same call
    for (;;) {
      makeOutsideWow(dir);
      const draft = drafts.get(name) ?? openDraft(name);
      if (draft === null) continue;
      if (isOwn(draft)) {
        fill(draft.fd, text);
        makeOutsideWow(dir); // looked at again, because by now it can be a link to another folder
        if (isOwn(draft)) return;
      }
      forget(name);
      number += 1;
      tries -= 1;
      const lost = `${draft.temp} is no longer this run's file, so what is there was left alone`;
      if (tries === 0) throw new Error(lost);
      warn(lost);
    }
  }

  function forget(name) {
    const { fd, temp } = drafts.get(name);
    drafts.delete(name);
    try {
      fs.closeSync(fd);
    } catch (err) {
      warn(`${temp} could not be closed: ${err.message}`); // what was published is stored all the same
    }
  }

  // Gives the filled temporary file the name itself. Windows renames a file that is open here, because libuv opens it with
  // "share = FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE;" (v1.52.1, src/win/fs.c, fs__open). Measured with small
  // files on 2026-12-25, also after a rename that another program had blocked
  // (owner-forks.md#decided-spyglass-lock-2026-12-25). Such a refusal is thrown here, and the file stays open for the next try.
  function publish(name, file) {
    fs.renameSync(drafts.get(name).temp, file);
    forget(name);
  }

  function change(name, edit, starting = null, canMerge = null) {
    const file = fileOf(name);
    const established = name === SETTINGS && starting === false;
    const place = realPlace(dir, { fs, path }); // looked up before the lock, which counts only there
    const lock = hold(place);
    try {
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
        stayIn(place); // before a no as well, or the file of another folder could give it
        if (next === null) return true;
        fillDraft(name, next);
        // Editors do not use our lock. Check again after flushing,
        // while there is still time to abandon the replacement.
        let latest;
        try {
          latest = read(name, current === null, true);
        } catch (err) {
          warn(`${name} could not be rechecked: ${err.message}`);
          return false;
        }
        if (latest === current) {
          stayIn(place); // not sooner: a change that was seen has to reach the rules below
          publish(name, file);
          return true;
        }
        if (latest === null) return false;
        // The next read may see a repair. Protect the exact version we saw. Without
        // canMerge, a file that has just appeared still gets one fresh locked read.
        if (canMerge ? !canMerge(latest) : current !== null && starting !== null) return false;
        if (attempt) throw new Error(`${name} changed again during the save`);
      }
    } finally {
      try {
        fs.closeSync(lock);
      } catch (err) {
        warn(`${LOCK} could not be closed: ${err.message}`); // the change is made all the same
      }
    }
  }

  // A lock counts only in the folder where it was taken. Elsewhere another copy can have one.
  function stayIn(place) {
    if (realPlace(dir, { fs, path }) !== place) throw new Error(`${dir} leads to another folder than when the change began`);
  }

  // Two copies of the app can change a file at the same moment (the viewer, and the .scr's settings), and the second
  // would then undo the first. So a change has settings.lock open alone from the read to the rename, and this gives its
  // descriptor. Windows shares it with nobody, and closes it when the program ends, also when that is killed. So a lock is
  // never left behind, and nothing has to be deleted. The file is empty, is never written, and stays for good.
  // Measured with small files on 2026-12-25 (owner-forks.md#decided-spyglass-lock-2026-12-25): a folder opens like a file
  // there, so what has the name is looked at first.
  function hold(place) {
    const lock = path.join(place, LOCK);
    for (let tries = 0; ; tries += 1) {
      makeOutsideWow(dir); // both at every try, because during a wait it can become a link to another folder
      stayIn(place);
      try {
        const entry = fs.lstatSync(lock, { throwIfNoEntry: false });
        if (entry && !entry.isFile()) throw new Error(`${lock} is not a file, and was left alone`);
        return fs.openSync(lock, nodeFs.constants.O_CREAT | ALONE);
      } catch (err) {
        if (err.code !== 'EBUSY') throw err;
        if (tries === LOCK_TRIES) throw Object.assign(new Error(`${LOCK} is open in another copy of the app`), { busy: true });
        sleep(LOCK_WAIT_MS);
      }
    }
  }

  function inOwnFolder(name) {
    const folder = path.join(dir, name);
    const files = { fs, path };
    if (!isInside(realPlace(dir, files), realPlace(folder, files), path)) throw new Error(`${folder} leads out of the companion's folder`);
    return folder;
  }

  function makeFolder(mode) {
    if (!FOLDERS.has(mode)) throw new Error(`${mode} is not one of the companion's folders`);
    const folder = inOwnFolder(mode);
    makeOutsideWow(folder);
    return folder;
  }

  return { read, change, makeFolder };
}

module.exports = { SETTINGS, LAST_GOOD, createStore };
