'use strict';
// The companion's own two files, settings.json and last-good.json, and the folders beside them that hold Chromium's data
// (asap-plan.md section 3.2). This is the only module under src/ that writes to the disk. It writes those names only, and
// beside a file, while it is written, its temporary copy and its lock. It does so in the companion's own folder only, and
// refuses a folder that lies inside the WoW folder, links and junctions followed (companion-data-channel.md section 8.5).
//
// Each write goes to a temporary file beside the target, is flushed, and is then renamed over it, so a crash or a power
// cut leaves either the old file or the new one, never half of one. The calls are synchronous: the files are a few
// kilobytes and change rarely, and a write is then finished when the call returns, also while the app is quitting.
const nodeFs = require('node:fs');
const nodePath = require('node:path');
const { isInside } = require('./inside.js');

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
//   warn       (text) told of a lock that could not be removed.
//   pid        goes into the temporary names, so two copies of the app never share one.
//   sleep      (ms) waits without giving way, as everything here does.
// read(name) -> the file's text, or null when there is none. write(name, text) throws when it could not be stored.
// change(name, edit) stores edit(text), given the file's text at that moment, and throws when it could not.
// makeFolder(mode) -> the path of that mode's folder, which then exists.
function createStore({ dir, wowFolder, warn, fs = nodeFs, path = nodePath, pid = process.pid, sleep = pause }) {
  function fileOf(name) {
    if (!FILES.has(name)) throw new Error(`${name} is not one of the companion's files`);
    return path.join(dir, name);
  }

  // Where a path really leads. The part that does not exist yet is taken as written.
  function realPlace(target) {
    try {
      return fs.realpathSync.native(target);
    } catch {
      const up = path.dirname(target);
      return up === target ? target : path.join(realPlace(up), path.basename(target));
    }
  }

  // Every folder the companion makes is made here.
  function makeOutsideWow(folder) {
    const wow = wowFolder();
    if (isInside(realPlace(wow), realPlace(folder), path)) {
      throw new Error(`${folder} is inside the WoW folder (${wow}), where the companion never writes`);
    }
    fs.mkdirSync(folder, { recursive: true });
  }

  function read(name) {
    const file = fileOf(name);
    try {
      return fs.readFileSync(file, 'utf8');
    } catch (err) {
      if (err.code === 'ENOENT') return null;
      throw err;
    }
  }

  // Writes the text to the temporary file, and puts that in the old file's place.
  function put(text, temp, file, flag) {
    fs.writeFileSync(temp, text, { encoding: 'utf8', flag, flush: true });
    fs.renameSync(temp, file);
  }

  function write(name, text) {
    const file = fileOf(name);
    makeOutsideWow(dir);
    const temp = `${file}.${pid}.tmp`;
    // Whatever has that name already goes first, and wx makes a new file or fails: written through a link, the text would
    // land wherever the link leads.
    fs.rmSync(temp, { force: true });
    try {
      put(text, temp, file, 'wx');
    } catch (err) {
      fs.rmSync(temp, { force: true });
      throw err;
    }
  }

  // Two copies of the app can change a file at the same moment (the viewer, and the .scr's settings), and the second
  // would then undo the first. So a change holds a lock from the read to the rename: a folder beside the file, where this
  // copy's temporary file lies, and no other's. The rename takes it out of there. So a copy that was stalled, and whose
  // lock was taken over meanwhile, finds its file gone and changes nothing, however long it was.
  function change(name, edit) {
    const file = fileOf(name);
    makeOutsideWow(dir);
    const lock = inOwnFolder(`${name}.lock`);
    const mine = `${pid}.tmp`;
    if (!take(lock, mine)) throw new Error(`another copy of the app is changing ${name}`);
    try {
      put(edit(read(name)), path.join(lock, mine), file, 'r+'); // r+ opens a file that is there, and never makes one
    } catch (err) {
      throw err.code === 'ENOENT' ? new Error(`another copy of the app took over, and changed ${name}`) : err;
    } finally {
      clear(lock, [mine]);
    }
  }

  // Whether this copy has the lock now. It waits a little for another one. A copy that kept it all that time was ended at
  // its work, or is stalled, and loses it. Then this copy waits once more, because others may have seen the same.
  function take(lock, mine) {
    const found = filesIn(lock);
    if (waitFor(lock, mine)) return true;
    clear(lock, found);
    return waitFor(lock, mine);
  }

  function waitFor(lock, mine) {
    for (let tries = 0; tries < LOCK_TRIES; tries += 1) {
      if (enter(lock, mine)) return true;
      sleep(LOCK_WAIT_MS);
    }
    return false;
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
      alone = filesIn(lock).join() === mine;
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
      if (err.code === 'ENOENT') return [];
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

  function inOwnFolder(name) {
    const folder = path.join(dir, name);
    if (!isInside(realPlace(dir), realPlace(folder), path)) throw new Error(`${folder} leads out of the companion's folder`);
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
