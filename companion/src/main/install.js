'use strict';
// "Use as screensaver" and "Remove screensaver" (asap-plan.md section 3.5). Windows takes the .scr extension for a
// screensaver and shows its file name, so the .scr is the app's own .exe under a second name in the same folder: an NTFS
// hard link, which needs no admin and no second 250 MB [I], or a copy where the disk takes no links. Windows is told
// through its own dialog, as the Install verb of a .scr does it (screensaver-tech.md section 2.1).
//
// Beside store.js this is the only module that writes to the disk: that .scr, and the name it is made under. It never
// writes inside the WoW folder, so an app that was put there is asked to move.
const nodeFs = require('node:fs');
const nodePath = require('node:path');
const { leadsInside } = require('./inside.js');

const EXE = 'AzerothAquarium.exe';
const SCR = 'Azeroth Aquarium.scr';
// Where Windows keeps the current screensaver's path (screensaver-tech.md section 2.4).
const DESKTOP = 'HKCU\\Control Panel\\Desktop';
const VALUE = 'SCRNSAVE.EXE';

// One build has one size and time, whether linked or copied. Times are stored in units finer than a millisecond.
const sameBuild = (a, b) => a.size === b.size && Math.abs(a.mtimeMs - b.mtimeMs) < 1;

// createInstaller({ ... }) -> { install, remove, repair }
//   execPath   the running .exe, or the .scr when its settings are open;
//   wowFolder  () -> the WoW folder in use now;
//   programs   programs.js's { run, start };
//   tell       (outcome) what the player must hear of (renderer/status-text.js has the words): 'dialog', Windows' dialog is
//              opening; 'noDialog', it could not start; 'folder', the .scr cannot be made there; 'removed' or 'unverified' (check Windows manually); 'registry',
//              Windows' setting could not be read or cleared; 'inUse', the .scr is a copy that runs, so it stays;
//   warn       (text) for what the player need not hear.
// install() and remove() reject when they could not do it. repair() runs at each start, and makes a .scr that is there
// follow an .exe that changed.
function createInstaller({ execPath, wowFolder, programs, tell, warn, fs = nodeFs, path = nodePath }) {
  const folder = path.dirname(execPath);
  const scr = path.join(folder, SCR);
  const exe = path.extname(execPath).toLowerCase() === '.scr' ? path.join(folder, EXE) : execPath;
  const marksOfScr = () => fs.statSync(scr, { throwIfNoEntry: false });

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
  function place() {
    checkFolder();
    const want = fs.statSync(exe);
    const have = marksOfScr();
    if (have && sameBuild(have, want)) return;
    const part = `${scr}.new`;
    deleteName(part);
    try {
      linkOrCopy(part, want);
      fs.renameSync(part, scr);
    } catch (err) {
      deleteName(part);
      throw err;
    }
  }

  function linkOrCopy(part, { atime, mtime }) {
    try {
      fs.linkSync(exe, part);
    } catch {
      fs.copyFileSync(exe, part, nodeFs.constants.COPYFILE_EXCL);
      fs.utimesSync(part, atime, mtime); // or the next start would take the copy for another build
    }
  }

  function repair() {
    try {
      if (marksOfScr()) place();
    } catch (err) {
      warn(`the screensaver is still of another build: ${err.message}`);
    }
  }

  // Windows' dialog may stay open for as long as the player likes, also after the companion has ended. It is not opened
  // with windowsHide: libuv would then have rundll32 hide the dialog itself.
  async function install() {
    try {
      place();
    } catch (err) {
      if (!marksOfScr()) {
        tell('folder');
        throw err;
      }
      warn(`the screensaver is still of another build: ${err.message}`);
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

  const reg = (verb, ...rest) => programs.run('reg.exe', [verb, DESKTOP, '/v', VALUE, ...rest], { windowsHide: true });

  // reg.exe on Windows prints four spaces between fields, including before
  // an empty value. Keep the data exactly as printed, including whitespace.
  const header = /^\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n/i;
  const setting = /^    SCRNSAVE\.EXE    (REG_SZ|REG_EXPAND_SZ)    ([^\r\n]*)\r\n\r\n$/i;

  // Exit 1 covers a missing value and other failures. Only a successful
  // listing of the Desktop key without SCRNSAVE.EXE can confirm the former.
  function confirmsAbsence(stdout) {
    if (!header.test(stdout) || !stdout.endsWith('\r\n')) return false;
    const rows = stdout.replace(header, '').slice(0, -2).split('\r\n');
    const value = /^    (.+?)    REG_(?:SZ|EXPAND_SZ|MULTI_SZ|DWORD|QWORD|BINARY|NONE|LINK|DWORD_BIG_ENDIAN|RESOURCE_LIST|FULL_RESOURCE_DESCRIPTOR|RESOURCE_REQUIREMENTS_LIST)    .*$/i;
    for (const row of rows) {
      if (/^HKEY_CURRENT_USER\\Control Panel\\Desktop\\.+/i.test(row) || !row) continue;
      const entry = value.exec(row);
      if (!entry || entry[1].trim().toUpperCase() === VALUE) return false;
    }
    // A header alone cannot distinguish an empty key from a truncated listing.
    return rows.some(Boolean);
  }

  async function current() {
    let reply;
    try {
      reply = await reg('query');
    } catch (err) {
      if (err.code !== 1) throw err;
      const { stdout } = await programs.run('reg.exe', ['query', DESKTOP], { windowsHide: true });
      if (!confirmsAbsence(stdout)) throw err;
      return '';
    }
    const match = header.test(reply.stdout) && setting.exec(reply.stdout.replace(header, ''));
    if (!match) throw new Error('Unexpected SCRNSAVE.EXE reply');
    const value = match[2];
    // Expanding variables here could resolve to a different file in another environment.
    return match[1].toUpperCase() === 'REG_EXPAND_SZ' && value ? null : value;
  }

  // Windows may have stored the path in its 8.3 form or in other letters [I], so both are looked up as files.
  // An unresolved path leaves ownership unknown, even if its spelling matches.
  function isOurs(value) {
    if (value === '') return false;
    if (value === null) return null;
    // A bare name depends on the working folder. A Windows path with only
    // a leading slash still depends on the working drive.
    if (value !== value.trim() || !path.isAbsolute(value) || (path.sep === '\\' && path.parse(value).root.length === 1)) return null;
    const real = (file) => fs.realpathSync.native(file).toLowerCase();
    try {
      return real(value) === real(scr);
    } catch {
      return null;
    }
  }

  async function remove() {
    const orTell = async (outcome, step) => {
      try {
        await step();
      } catch (err) {
        tell(outcome);
        throw err;
      }
    };
    await orTell('folder', checkFolder);
    let ours;
    await orTell('registry', async () => {
      ours = isOurs(await current());
      if (ours) await reg('delete', '/f');
    });
    await orTell('inUse', () => deleteName(scr));
    if (ours === null) tell('unverified');
    else tell('removed');
  }

  return { install, remove, repair };
}

module.exports = { createInstaller };
