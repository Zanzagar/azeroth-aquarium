'use strict';
// "Use as screensaver" and "Remove screensaver" (asap-plan.md section 3.5). Windows takes the .scr extension for a
// screensaver and shows its file name, so the .scr is the app's own .exe under a second name in the same folder: an NTFS
// hard link, which needs no admin and no second 250 MB. Windows is told through its own dialog, as the Install verb of a
// .scr does it (screensaver-tech.md section 2.1).
//
// This module writes nothing itself. The Windows helper (native/placement.h) makes that one name, in one call on open files. It
// never takes a name that is in use, so one of two installers wins, and it keeps an older build's .scr until the new one has
// been read. The call ends before anything else here runs, so a second click, Quit and a removal request come before or
// after it. Nothing is ever written inside the WoW folder, so installation inside WoW is refused.
const nodeFs = require('node:fs');
const nodePath = require('node:path');
const { checkRemoval } = require('./removal.js');
const { observeHome, observeInstallation, unchanged } = require('./screensaver-files.js');
const { wowFolderAround } = require('./inside.js');

const EXE = 'AzerothAquarium.exe';
// No space in this name. When the player presses Apply, Windows puts a path with a space in quotes, and then it does not start
// that screensaver by itself: in 0 of 5 runs, but in every run without quotes (Windows 11, build 26300, 2026-12-25). It
// shortens the folders' names first, on a drive that has such 8.3 names, but a hard link has none.
const SCR = 'AzerothAquarium.scr';
// Where the helper keeps the older screensaver while it replaces it, and after a replacement it could not finish.
const EARLIER = `${SCR}.previous`;

// stop(outcome, why, cause) -> an error that carries what the status panel tells the player (renderer/status-text.js).
const stop = (outcome, why, cause) => Object.assign(new Error(why, { cause }), { outcome });

// One build has one size and time, whether linked or copied. Times are stored in units finer than a millisecond.
function sameBuild(a, b) {
  const difference = a.mtimeNs - b.mtimeNs;
  return a.size === b.size && difference > -1000000n && difference < 1000000n;
}

const sameFile = (a, b) => a.dev === b.dev && a.ino === b.ino;

function installation(execPath, path) {
  const folder = path.dirname(execPath);
  const scr = path.join(folder, SCR);
  const launcher = path.extname(execPath).toLowerCase() === '.scr' ? execPath : null;
  const exe = launcher ? path.join(folder, EXE) : execPath;
  return { folder, exe, scr, launcher };
}

// Capture both names before settings, Electron readiness and account discovery. A missing
// screensaver or an uncertain reading rules out automatic repair for this start.
function captureLaunch(options) {
  const { execPath, fs, path } = options;
  // Read the screensaver first. A file arriving or changing while we
  // inspect the app must never become the starting point for repair.
  const first = readRepairPair(options);
  const names = installation(execPath, path);
  const observed = first && observeInstallation({ ...names, fs, path });
  // One reading gives both references. A second one could find another folder behind the same launch path.
  const home = observed ? observed.home : observeHome({ ...names, fs, path });
  const stopped = { home, observed: null, repair: false };
  if (!first) return stopped;
  if (!observed || Boolean(first.installed) !== Boolean(observed.installed) ||
      (first.installed && (!unchanged(first.installed, observed.installed) || !unchanged(first.app, observed.app)))) {
    if (first.installed || observed?.installed) options.warn('skipping screensaver repair: launch files could not be confirmed');
    return stopped;
  }
  // A window running from the .scr cannot replace its own program.
  return { home, observed, repair: Boolean(first.installed) && !names.launcher };
}

// A confirmed absence still permits a later, read-only check. A failed
// lookup leaves neither repair nor removal with a trustworthy reference.
function readRepairPair({ execPath, fs, path, warn }) {
  const { exe, scr } = installation(execPath, path);
  try {
    const installed = fs.lstatSync(scr, { bigint: true, throwIfNoEntry: false });
    if (!installed) return { installed };
    const app = fs.lstatSync(exe, { bigint: true });
    if (!installed.isFile() || !app.isFile() || !installed.ino || !app.ino) {
      throw new Error('could not identify both files');
    }
    return { installed, app };
  } catch (err) {
    warn(`skipping screensaver repair: ${err.message}`);
    return null;
  }
}

// To open a file for reading and share it with nobody: libuv's UV_FS_O_EXLOCK (uv/win.h). Other systems ignore it.
const ALONE = 0x10000000;

// What the helper compares, as Windows counts it. Node gives a file number of 2^63 or more as a negative one.
const folderMarks = ({ dev, ino, birthtimeNs }) => [dev, BigInt.asUintN(64, ino), birthtimeNs];
const fileMarks = (file) => [...folderMarks(file), file.size, file.mtimeNs, file.ctimeNs];

// In the packaged app, launch.js supplies the initial observation and whether to repair.
// A standalone installer observes its installation at creation. An explicit null
// always means verification failed. Do not take a fresh reference on a later click.
// Only install() and repair() write. Removal reports its result in Status.
// wowFolder() -> the WoW folder, or a list of all that are known, or null while nobody can say which it is. Then neither writes.
function createInstaller({
  execPath, wowFolder, programs, tell: report, begin, warn, fs = nodeFs, path = nodePath,
  observed = observeInstallation({ ...installation(execPath, path), fs, path }),
  home = observed ? observed.home : observeHome({ ...installation(execPath, path), fs, path }), repair: mayRepair = false,
  loadHelper = () => require('./placement.node'),
}) {
  const { folder, scr, launcher } = installation(execPath, path);

  let found = null; // the .scr as it was when this session last found it good
  let advised = null; // { file } while Remove's advice is about that .scr, or about none

  // A late answer cannot restore advice after another action or a panel close.
  let request = 0;
  function cancel() { request++; }
  function start() {
    const id = ++request;
    begin?.();
    return (outcome) => { if (id === request) report(outcome); };
  }

  // What stands at the name the helper keeps the older screensaver under, for the note in Status. null: nothing, or the folder
  // is no longer the one of this launch. checked: the .scr beside it is untouched since this session found it good. spare: it
  // looks like this app. waiting: it is something else. only: there is no .scr. unknown: not a plain file.
  // unread: Windows did not say. unseen: there is a file, but Windows did not say what the .scr is.
  function earlier() {
    if (!home?.isHere()) return null;
    const read = (name) => fs.lstatSync(name, { bigint: true, throwIfNoEntry: false });
    let kept;
    try {
      kept = read(path.join(home.location, EARLIER));
    } catch {
      return 'unread';
    }
    if (!kept) return null;
    if (!kept.isFile()) return 'unknown';
    try {
      const file = read(home.target);
      if (!file) return 'only';
      if (found && unchanged(found, file)) return 'checked';
      const app = fs.lstatSync(home.executable, { bigint: true });
      return sameFile(file, app) || sameBuild(file, app) ? 'spare' : 'waiting';
    } catch {
      return 'unseen';
    }
  }

  // Both files as they were at launch, or with a .scr that has become this very program since.
  function installed() {
    try {
      if (!observed) throw new Error('No launch reference');
      observed.adoptLink();
      return observed.snapshot();
    } catch (cause) {
      throw stop('installation', 'Could not verify this installation', cause);
    }
  }

  // The helper's answer, in one word (native/placement.h). Only an answer it knows how to give says what became of the disk.
  function ask(verb, ...files) {
    let helper;
    try {
      helper = loadHelper();
      if (typeof helper !== 'function') throw new Error('It is not a function');
    } catch (cause) {
      throw stop('helper', `The screensaver helper did not load: ${cause.message}`, cause);
    }
    try {
      return helper(verb, home.target, ...folderMarks(home.directory), ...files.flatMap(fileMarks));
    } catch (cause) {
      throw stop('backup', `The screensaver helper failed: ${cause.message}`, cause);
    }
  }

  // Makes the .scr, unless it is there and of this build. An older one stays until the new one has been read. -> whether it
  // was made here. Then the helper has read it to its end, and the older one is gone.
  function place() {
    const { app, file } = installed();
    if (file && sameBuild(file, app)) return false;
    checkFolder();
    if (file) {
      // Keep the launch reference. A later click cannot authorize replacing a newly arrived screensaver.
      if (!observed.installed) throw stop('installation', 'A screensaver appeared after startup');
      if (launcher) throw stop('inUse', 'This window runs from the older screensaver');
      if (earlier()) throw stop('blocked', `${EARLIER} is in the way`);
    }
    const word = file ? ask('replace', app, file) : ask('make', app);
    // kept: the new screensaver is right, and the panel shows that the older one is still there.
    if (word === 'done' || word === 'kept') {
      observed.adoptLink();
      return true;
    }
    if (word === 'restored') throw stop('restored', 'The new screensaver could not be put in place');
    if (word === 'unsupported') throw stop('folder', 'This disk or path is not supported');
    // Any other answer than these three may have come after a change.
    if (word !== 'busy' && word !== 'denied' && word !== 'unchanged') throw stop('backup', `The placement did not finish: ${word}`);
    // Another copy of the app may have been first, between our look and the call. Then the screensaver is what we wanted, and
    // is checked like any other that was there.
    const taken = earlier(); // asked first, so that the look at both files is the last one and the answer fits it
    const now = installed();
    if (now.file && sameFile(now.file, now.app)) return false;
    if (!file && now.file) throw stop('occupied', 'Another file got the name first');
    if (file && taken) throw stop('blocked', `${EARLIER} came in the way`);
    if (word === 'busy') throw stop('inUse', 'Windows did not let go of a file');
    if (word === 'denied') throw stop('denied', 'Windows did not let us write to these files');
    throw stop('folder', 'The helper refused this folder');
  }

  // A screensaver that was there already. A matching time can skip a write, but it cannot prove the bytes Windows would run,
  // nor that Windows can start them.
  async function check() {
    const now = installed();
    if (!await observed.verifyInstallation(now)) throw stop('installation', 'Screensaver does not match the app');
    const word = ask('check', now.file);
    if (word === 'unsupported') throw stop('folder', 'This disk or path is not supported');
    if (word !== 'done') throw stop('installation', `Windows cannot open the screensaver: ${word}`);
  }

  // The helper writes in the physical folder of the launch. The path it was started by may lead elsewhere by now.
  function checkFolder() {
    const wow = wowFolder();
    if (wow === null) throw stop('installation', 'The settings do not say where WoW is, so this folder could be its own');
    try {
      for (const place of [home.location, folder]) {
        if (wowFolderAround(wow, place, { fs, path })) throw new Error(`${place} is inside the WoW folder, where the companion never writes`);
      }
    } catch (cause) {
      throw stop('folder', cause.message, cause);
    }
  }

  // Another copy of the app may be at it right now, and may still take the new .scr back. While it is, it holds the older file
  // it keeps, open to change it, so nobody can open that file without sharing it for the same. Any other answer than yes or a
  // missing file leaves the question open.
  function mayBeReplaced() {
    const kept = path.join(home.location, EARLIER);
    try {
      const file = fs.lstatSync(kept, { throwIfNoEntry: false });
      if (!file || !file.isFile()) return false; // the helper keeps a plain file only
      fs.closeSync(fs.openSync(kept, ALONE));
      return false;
    } catch (err) {
      return err.code !== 'ENOENT';
    }
  }

  // At a start, before Status offers Remove. It opens nothing, and speaks only when it could not do what it set out to.
  function repair() {
    if (!mayRepair) return;
    try {
      place();
    } catch (err) {
      warn(`the screensaver is still of another build: ${err.message}`);
      const outcome = err.outcome ?? 'installation';
      if (outcome !== 'installation') report(outcome);
    }
  }

  // Windows' dialog may stay open for as long as the player likes, also after the companion has ended. It is not opened
  // with windowsHide: libuv would then have rundll32 hide the dialog itself.
  async function install() {
    const tell = start();
    const id = request;
    // This does all that a repair still waiting for the account search would do, and Status reports on this one.
    mayRepair = false;
    found = null;
    try {
      // Also when the screensaver is there already: nothing inside the WoW folder is offered to Windows.
      installed();
      checkFolder();
      if (!place()) await check();
      if (id !== request) throw new Error('Screensaver request cancelled');
      if (mayBeReplaced()) throw stop('held', 'Another copy may be replacing the screensaver');
      // The check takes a while, and the WoW folder can lead here by now. Nothing from here to the dialog waits.
      checkFolder();
      // snapshot requires both files and the folder to match the retained reference.
      const { file } = observed.snapshot();
      found = file;
    } catch (err) {
      tell(err.outcome ?? 'installation');
      throw err;
    }
    try {
      // The verb passes the path without quotes, so the argument must stay as it stands: Node would quote one with a space.
      await programs.start('rundll32.exe', [`desk.cpl,InstallScreenSaver ${scr}`], { windowsVerbatimArguments: true });
    } catch (err) {
      tell('noDialog');
      throw err;
    }
    // On a drive without 8.3 names, a space in the folder's path gets the quotes that SCR avoids.
    if (scr.includes(' ')) tell('dialogSpace');
    else tell('dialog');
  }

  async function remove() {
    // A first account search can still be waiting to start automatic repair.
    mayRepair = false;
    advised = null;
    return checkRemoval({ observed, programs, tell: start(), atWork: mayBeReplaced, confirm: (file) => { advised = { file }; } });
  }

  // Whether Remove's advice is about a .scr that is no longer there, or not the same. Once it is, it stays so until the next
  // request: a file that reads as before says nothing about what Windows has selected since.
  function isOutdated() {
    if (!advised || advised.outdated) return Boolean(advised);
    try {
      const file = fs.lstatSync(home.target, { bigint: true, throwIfNoEntry: false });
      advised.outdated = !home.isHere() || (file && advised.file ? !unchanged(advised.file, file) : file !== advised.file);
    } catch {
      advised.outdated = true;
    }
    return advised.outdated;
  }

  return { install, remove, repair, cancel, earlier, isOutdated, launchFolder: home?.location };
}

module.exports = { captureLaunch, createInstaller };
