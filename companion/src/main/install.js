'use strict';
// "Use as screensaver" and "Remove screensaver" (asap-plan.md section 3.5). Windows takes the .scr extension for a
// screensaver and shows its file name, so the .scr is the app's own .exe under a second name in the same folder: an NTFS
// hard link, which needs no admin and no second 250 MB [I], or a copy where the disk takes no links. Windows is told
// through its own dialog, as the Install verb of a .scr does it (screensaver-tech.md section 2.1).
//
// Beside store.js this is the only module that writes to the disk: that .scr, and the name it is made under. It never
// writes inside the WoW folder, so installation inside WoW is refused.
const nodeFs = require('node:fs');
const nodePath = require('node:path');
const { checkRemoval } = require('./removal.js');
const { observeInstallation, unchanged } = require('./screensaver-files.js');
const { leadsInside } = require('./inside.js');

const EXE = 'AzerothAquarium.exe';
const SCR = 'Azeroth Aquarium.scr';
let attempt = 0;

class StagingError extends Error {}
class InstallationError extends Error {}

// An uncertain new file must neither be published nor removed by name.
// Never offer an existing screensaver to Windows after this check fails.
function preparedFile(fs, part, want, linked) {
  try {
    const file = fs.lstatSync(part, { bigint: true });
    if (!file.isFile() || !file.ino || !sameBuild(file, want) ||
        (linked && (file.dev !== want.dev || file.ino !== want.ino))) {
      throw new Error('The temporary file changed');
    }
    return file;
  } catch (cause) {
    throw new StagingError('Could not verify the temporary screensaver file', { cause });
  }
}

// One build has one size and time, whether linked or copied. Times are stored in units finer than a millisecond.
function sameBuild(a, b) {
  const difference = a.mtimeNs - b.mtimeNs;
  return a.size === b.size && difference > -1000000n && difference < 1000000n;
}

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
  const stopped = { observed: null, repairFiles: null };
  if (!first) return stopped;
  const observed = observeInstallation({ ...installation(execPath, path), fs, path });
  if (!observed || Boolean(first.installed) !== Boolean(observed.installed) ||
      (first.installed && (!unchanged(first.installed, observed.installed) || !unchanged(first.app, observed.app)))) {
    if (first.installed || observed?.installed) options.warn('skipping screensaver repair: launch files could not be confirmed');
    return stopped;
  }
  return { observed, repairFiles: first.installed ? first : null };
}

function captureRepairFiles(options) {
  const pair = readRepairPair(options);
  return pair?.installed ? pair : null;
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

// In the packaged app, launch.js supplies the initial observation and repair files.
// A standalone installer observes its installation at creation. An explicit null
// always means verification failed. Do not take a fresh reference on a later click.
// Only install() and repair() write. Removal reports its result in Status.
function createInstaller({
  execPath, wowFolder, programs, tell: report, begin, warn, fs = nodeFs, path = nodePath,
  observed = observeInstallation({ ...installation(execPath, path), fs, path }), repairFiles = null,
}) {
  const { folder, exe, scr } = installation(execPath, path);

  // A late answer cannot restore advice after another action or a panel close.
  let request = 0;
  function cancel() { request++; }
  function start() {
    const id = ++request;
    begin?.();
    return (outcome) => { if (id === request) report(outcome); };
  }

  function checkFolder() {
    if (leadsInside(wowFolder(), folder, { fs, path })) throw new Error(`${folder} is inside the WoW folder, where the companion never writes`);
  }

  // Deletes one name of a file, if it is there. It must be unlinkSync: the app runs meanwhile, and the .scr is a second name
  // of its own program. unlinkSync asks Windows to delete in the newer way, which is refused for the last name only, from
  // Windows 10 1709 on [L] (libuv 1.52.1, src/win/fs.c; OSR's test of both ways, github.com/OSRDrivers/deleteex). Node's
  // other call asks in the older way in Electron (libc++'s remove), which is refused for every name of a program that runs.
  function deleteName(file) {
    try {
      fs.unlinkSync(file);
    } catch (err) {
      if (err.code !== 'ENOENT') throw err;
    }
  }

  // Makes the .scr, unless it is there and of this build. The old one stays until the new one is whole.
  function place(expected) {
    checkFolder();
    let want, have;
    if (expected) {
      // Use these same readings for the build comparison and any copy timestamps.
      // A separate lookup could see a temporary replacement during startup.
      const now = captureRepairFiles({ execPath, fs, path, warn });
      if (!now) return;
      if (!unchanged(expected.app, now.app) || !unchanged(expected.installed, now.installed)) {
        warn('skipping screensaver repair because the files changed during startup');
        return;
      }
      want = now.app;
      have = now.installed;
    } else {
      // Keep the launch reference. A later click cannot authorize replacing
      // a different app, a redirected folder or a newly arrived screensaver.
      try {
        if (!observed) throw new Error('No launch reference');
        ({ app: want, file: have } = observed.snapshot());
      } catch (cause) {
        throw new InstallationError('Could not verify this installation', { cause });
      }
      if (!observed.installed && have && !sameBuild(have, want)) {
        throw new InstallationError('A screensaver appeared after startup');
      }
    }
    if (have && sameBuild(have, want)) return;
    // Names vary across processes and retries. An earlier process can
    // leave a file behind even after its process number has been reused.
    // Create exclusively before entering the cleanup path.
    const part = `${scr}.${process.pid}.${++attempt}.new`;
    const linked = linkOrCopy(part);
    try {
      if (!linked) {
        // BigInt stats truncate the Date to milliseconds. Round instead so that another
        // fraction lost when storing the time cannot put the copy a millisecond out.
        const modified = new Date(Math.round(Number(want.mtimeNs) / 1e6));
        fs.utimesSync(part, want.atime, modified);
      }
      const prepared = preparedFile(fs, part, want, linked);
      fs.renameSync(part, scr);
      observed?.placed(want, prepared);
    } catch (err) {
      if (!(err instanceof StagingError)) deleteName(part);
      throw err;
    }
  }

  function linkOrCopy(part) {
    try {
      fs.linkSync(exe, part);
      return true;
    } catch (err) {
      if (err.code === 'EEXIST') throw err;
      fs.copyFileSync(exe, part, nodeFs.constants.COPYFILE_EXCL);
      return false;
    }
  }

  function repair() {
    try {
      if (repairFiles) place(repairFiles);
    } catch (err) {
      warn(`the screensaver is still of another build: ${err.message}`);
    }
  }

  // Windows' dialog may stay open for as long as the player likes, also after the companion has ended. It is not opened
  // with windowsHide: libuv would then have rundll32 hide the dialog itself.
  async function install() {
    const tell = start();
    const id = request;
    try {
      place();
    } catch (err) {
      if (err instanceof StagingError) {
        tell('staging');
        throw err;
      }
      if (err.code === 'EEXIST') {
        tell('occupied');
        throw err;
      }
      if (err instanceof InstallationError) tell('installation');
      else tell('folder');
      throw err;
    }

    // A matching timestamp can skip a redundant write. It cannot prove
    // the bytes Windows would run. Check even an existing installation.
    try {
      const before = observed.snapshot();
      if (!await observed.verifyInstallation(before)) throw new Error('Screensaver does not match the app');
      // snapshot requires both files and the folder to match the retained reference.
      observed.snapshot();
      if (id !== request) throw new Error('Screensaver request cancelled');
    } catch (err) {
      tell('installation');
      throw err;
    }
    try {
      // The verb passes the path without quotes, so the argument must stay as it stands: Node would quote its space.
      await programs.start('rundll32.exe', [`desk.cpl,InstallScreenSaver ${scr}`], { windowsVerbatimArguments: true });
    } catch (err) {
      tell('noDialog');
      throw err;
    }
    tell('dialog');
  }

  async function remove() {
    // A first account search can still be waiting to start automatic repair.
    repairFiles = null;
    return checkRemoval({ observed, programs, tell: start() });
  }

  return { install, remove, repair, cancel, launchFolder: observed?.location };
}

module.exports = { captureLaunch, captureRepairFiles, createInstaller };
