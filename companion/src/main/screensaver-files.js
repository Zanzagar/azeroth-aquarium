'use strict';
// Read-only checks for Remove screensaver (asap-plan.md section 3.5).
const marks = { bigint: true };

function identified(info) {
  return typeof info.dev === 'bigint' && typeof info.ino === 'bigint' && info.ino !== 0n &&
    typeof info.birthtimeNs === 'bigint' && typeof info.mtimeNs === 'bigint' &&
    typeof info.ctimeNs === 'bigint' && typeof info.size === 'bigint';
}

function sameIdentity(a, b) {
  return a.dev === b.dev && a.ino === b.ino && a.birthtimeNs === b.birthtimeNs;
}

// The same file with the same size and time of writing, whatever its creation and change times say.
function sameData(a, b) {
  return a.dev === b.dev && a.ino === b.ino && a.size === b.size && a.mtimeNs === b.mtimeNs;
}

function sameBuild(a, b) {
  return sameIdentity(a, b) && a.size === b.size && a.mtimeNs === b.mtimeNs;
}

function unchanged(a, b) {
  return sameBuild(a, b) && a.ctimeNs === b.ctimeNs;
}

// The app and its folder as they are now, by their physical names. It throws when they cannot be told for certain.
function findApplication({ folder, exe, fs, path }) {
  const location = fs.realpathSync.native(folder);
  const directory = fs.lstatSync(location, marks);
  const app = fs.lstatSync(exe, marks);
  const executable = fs.realpathSync.native(exe);
  if (!directory.isDirectory() || !identified(directory) || !app.isFile() || !identified(app) ||
      path.dirname(executable) !== location) throw new Error('Could not identify the application');
  // A replacement during realpath can leave the spelling unchanged.
  // Compare the physical file even when the launch name was already long.
  const physical = fs.lstatSync(executable, marks);
  if (!physical.isFile() || !unchanged(app, physical)) throw new Error('Ambiguous application path');
  if (executable !== exe && !unchanged(app, fs.lstatSync(exe, marks))) throw new Error('Launch path changed');
  return { location, executable, directory, app };
}

// Where the app was started, from one such reading.
function homeOf({ location, executable, directory }, { scr, fs, path }) {
  return {
    location, executable, directory, target: path.join(location, path.basename(scr)),
    // Whether that folder is still at its physical place.
    isHere() {
      try {
        return sameIdentity(directory, fs.lstatSync(location, marks));
      } catch {
        return false;
      }
    },
  };
}

// For a start at which the .scr could not be told. null when the app and its folder could not be told either.
function observeHome(names) {
  try {
    return homeOf(findApplication(names), names);
  } catch {
    return null;
  }
}

function observeInstallation({ folder, exe, scr, launcher, fs, path }) {
  const application = () => findApplication({ folder, exe, fs, path });

  let launch;
  try {
    launch = application();
  } catch {
    return null;
  }
  const { location, app } = launch;

  // For an installation only: the .scr may since have become a second name of this very program, made here or by another copy
  // of the app that was first. That moves the program's change time. It can also give it the creation time of a file that had
  // the .scr name seconds ago (NTFS tunneling, Microsoft KB 172190). Nothing else may differ, and one new name must explain
  // it. A removal keeps its first reading instead, so that a changed file always stops it.
  function adoptLink() {
    try {
      const now = application().app;
      if (!sameData(expectedApp, now) || now.nlink !== expectedApp.nlink + 1n || (expectedFile && sameData(expectedFile, now))) return;
      const file = screensaver();
      if (!file || !unchanged(now, file)) return;
      expectedApp = now;
      expectedFile = file;
    } catch { /* The next look will stop. */ }
  }

  let expectedApp = app;
  function currentApp() {
    try {
      const now = application();
      if (now.location !== location || now.executable !== launch.executable || !sameIdentity(launch.directory, now.directory) ||
          !unchanged(expectedApp, now.app)) throw new Error('Application or folder changed');
      return now.app;
    } catch (cause) {
      throw Object.assign(new Error('Restart to verify the application', { cause }), { code: 'restart' });
    }
  }

  const canonical = path.join(location, path.basename(scr));
  const local = canonical.toLowerCase();

  function localName(resolved) {
    if (resolved === canonical) return true;
    if (resolved.toLowerCase() !== local) return false;
    // Windows can preserve the caller's casing. Check both parent identity
    // and the directory entries before treating different spellings as one.
    const parent = fs.statSync(path.dirname(resolved), marks);
    if (!parent.isDirectory() || !sameIdentity(launch.directory, parent)) return false;
    const expected = path.basename(scr);
    return path.basename(resolved) === expected ||
      fs.readdirSync(location).filter((name) => name.toLowerCase() === expected.toLowerCase()).length === 1;
  }

  function screensaver() {
    try {
      const file = fs.lstatSync(scr, { bigint: true, throwIfNoEntry: false });
      if (file && (!file.isFile() || !identified(file) || !localName(fs.realpathSync.native(scr)) ||
          !unchanged(file, fs.lstatSync(scr, marks)))) {
        throw new Error('Unidentified screensaver');
      }
      return file;
    } catch (cause) {
      throw Object.assign(new Error('Could not verify the screensaver', { cause }), { code: 'localFile' });
    }
  }

  // A settings window can run from the .scr itself. Keep that launch
  // reference even when a removal request cancels pending repair.
  function isLauncher(file) {
    if (!file) return false;
    if (launcher === scr) return true;
    const actual = fs.lstatSync(launcher, marks);
    return actual.isFile() && unchanged(file, actual) && localName(fs.realpathSync.native(launcher)) &&
      unchanged(actual, fs.lstatSync(launcher, marks));
  }

  let installed;
  try {
    installed = screensaver();
    if (launcher && !isLauncher(installed)) return null;
  } catch {
    return null;
  }

  let expectedFile = installed;
  function currentFile() {
    const file = screensaver();
    if (expectedFile && !file) {
      throw Object.assign(new Error('Previously observed screensaver missing'), { code: 'gone' });
    }
    if (launcher) {
      try {
        if (isLauncher(file) && unchanged(installed, file)) return file;
      } catch { /* The launching screensaver is no longer identifiable. */ }
      throw Object.assign(new Error('Restart to verify the launcher'), { code: 'restart' });
    }
    if (expectedFile && !unchanged(expectedFile, file)) {
      throw Object.assign(new Error('The installed screensaver changed'), { code: 'localFile' });
    }
    // A second instance may install a copy after this viewer launched.
    // Keep the first reading across the player's switch in Windows and retry.
    expectedFile ??= file;
    return file;
  }

  // Do not start a lookup of a UNC share or use a drive-relative name.
  // A mapped drive or junction can still involve the Windows redirector.
  function absolutePath(name) {
    return path.sep === '\\' ? /^[a-z]:[\\/]/i.test(name) : path.isAbsolute(name);
  }

  function resolveSelection(selection, file) {
    if (selection === undefined || selection?.value === '') return { ours: false, unknown: false };
    const uncertain = { ours: false, unknown: true };
    const { type, value } = selection ?? {};
    // Never guess the expansion, working directory or current drive.
    if (type !== 'REG_SZ' || typeof value !== 'string' || value !== value.trim() ||
        !absolutePath(value)) return uncertain;
    try {
      const selected = fs.realpathSync.native(value);
      if (!absolutePath(selected) || path.extname(selected).toLowerCase() !== '.scr') return uncertain;
      const chosen = fs.statSync(selected, marks);
      if (!chosen.isFile() || !identified(chosen)) return uncertain;
      // Check the original Windows path in case an alias or junction moved.
      // A renamed parent or a second hard link can preserve the file ID.
      // Keep the exact resolved spelling for the next snapshot too.
      if (fs.realpathSync.native(value) !== selected) return uncertain;
      const original = fs.statSync(value, marks);
      if (!original.isFile() || !unchanged(chosen, original)) return uncertain;
      // Distinct directories can differ only in case. Conversely a
      // hard link may name our file through a different path.
      if (selected.toLowerCase() === local) {
        if (!file || !unchanged(file, chosen) || !localName(selected)) return uncertain;
        return { selected, ours: true, unknown: false };
      }
      if (file && file.dev === chosen.dev && file.ino === chosen.ino) return uncertain;
      return { selected, ours: false, unknown: false, other: chosen };
    } catch {
      return uncertain;
    }
  }

  function snapshot(selection) {
    const app = currentApp();
    const file = currentFile();
    const choice = resolveSelection(selection, file);
    // Resolving another installation may itself take time. Do not
    // report an earlier local reading after a change during lookup.
    if (selection) {
      const now = currentApp();
      const after = currentFile();
      if (!unchanged(app, now) || (file && after ? !unchanged(file, after) : file !== after)) {
        throw Object.assign(new Error('Installation changed during lookup'), { code: 'localFile' });
      }
    }
    // Two directories can contain hard links to both of the same files.
    // Recheck the folder itself after resolving both entries.
    try {
      if (fs.realpathSync.native(folder) !== location ||
          !sameIdentity(launch.directory, fs.lstatSync(location, marks))) throw new Error('Folder changed');
    } catch (cause) {
      throw Object.assign(new Error('Restart to verify the folder', { cause }), { code: 'restart' });
    }
    return { app, file, ...choice };
  }

  async function verifyInstallation({ app, file }) {
    if (!file || app.size !== file.size) return false;
    if (app.dev === file.dev && app.ino === file.ino) return unchanged(app, file);
    const left = blocks(fs, exe, app);
    const right = blocks(fs, scr, file);
    let total = 0n;
    try {
      for (;;) {
        const [a, b] = await Promise.all([left.next(), right.next()]);
        if (a.done || b.done) return a.done && b.done && total === app.size;
        if (!a.value.equals(b.value)) return false;
        total += BigInt(a.value.length);
        if (total > app.size) return false;
      }
    } finally {
      await Promise.all([left.return(), right.return()]);
    }
  }

  return { home: homeOf(launch, { scr, fs, path }), location, app, installed, snapshot, verifyInstallation, adoptLink };
}

// Copies may be hundreds of MB. Compare in bounded, equal-sized
// blocks even when one stream delivers shorter reads.
async function* blocks(fs, name, expected) {
  const size = 64 * 1024;
  const stream = fs.createReadStream(name, { highWaterMark: size });
  // A junction could redirect just the open, then return to its
  // original destination. Check the actual source of the bytes.
  stream.once('open', (fd) => {
    try {
      if (!unchanged(expected, fs.fstatSync(fd, marks))) throw new Error('File changed while opening it');
    } catch (error) {
      stream.destroy(error);
    }
  });
  let tail;
  for await (const chunk of stream) {
    const bytes = tail ? Buffer.concat([tail, chunk]) : chunk;
    let offset = 0;
    while (offset + size <= bytes.length) {
      yield bytes.subarray(offset, offset + size);
      offset += size;
    }
    tail = offset < bytes.length ? bytes.subarray(offset) : null;
  }
  if (tail) yield tail;
}

module.exports = { observeHome, observeInstallation, unchanged };
