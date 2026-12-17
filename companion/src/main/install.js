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
//              opening; 'noDialog', it could not start; 'folder', the .scr cannot be made there; 'removed'; 'registry',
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

  // The path Windows has for its screensaver, or ''. reg.exe ends with 1 when there is none. It prints in the PC's old
  // code page, so a path with letters outside ASCII comes out garbled and leads nowhere: then it is left as it is.
  async function current() {
    try {
      const { stdout } = await reg('query');
      return /^[ \t]+SCRNSAVE\.EXE[ \t]+REG_\w+[ \t]*(.*?)[ \t]*$/im.exec(stdout)?.[1] ?? '';
    } catch (err) {
      if (err.code === 1) return '';
      throw err;
    }
  }

  // Windows may have stored the path in its 8.3 form or in other letters [I], so both are looked up as files.
  function isOurs(value) {
    const real = (file) => fs.realpathSync.native(file).toLowerCase();
    try {
      return value !== '' && real(value) === real(scr);
    } catch {
      return false;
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
    await orTell('registry', async () => { if (isOurs(await current())) await reg('delete', '/f'); });
    await orTell('inUse', () => deleteName(scr));
    tell('removed');
  }

  return { install, remove, repair };
}

module.exports = { createInstaller };
