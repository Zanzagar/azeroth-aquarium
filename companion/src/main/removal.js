'use strict';
// Check both Windows settings before and after confirming the local file.
// Only the player can change the selection or remove the file.
const { createSelection } = require('./selection.js');
const { unchanged } = require('./screensaver-files.js');

function sameEntry(a, b) {
  return a && b ? unchanged(a, b) : a === b;
}

// atWork() -> whether another copy of the app may be replacing the .scr, and may yet put an older file back.
// confirm(file) hears which .scr, or undefined for none, the advice that follows is about.
async function checkRemoval({ observed, programs, tell, atWork = () => false, confirm = () => {} }) {
  const restart = () => {
    tell('restart');
    throw new Error('Could not verify the original application and folder');
  };
  const localProblem = () => {
    tell('localFile');
    throw new Error('Could not verify the local screensaver');
  };
  if (!observed) return restart();
  function inspect(selection) {
    try {
      return observed.snapshot(selection);
    } catch (err) {
      if (err.code === 'gone') {
        tell('gone');
        throw err;
      }
      if (err.code === 'restart') return restart();
      return localProblem();
    }
  }

  const before = inspect();
  function recheck(selection) {
    const now = inspect(selection);
    if (!unchanged(before.app, now.app) || !sameEntry(before.file, now.file)) return localProblem();
    return now;
  }
  function uncertain() {
    if (before.file) tell('unverified');
    else tell('missing');
    throw new Error('Could not verify the Windows screensaver selection');
  }
  const { checkPolicy, current } = createSelection(programs);
  async function readSelection() {
    try {
      await checkPolicy();
    } catch (err) {
      if (recheck().file) tell('policy');
      else tell('missingPolicy');
      throw err;
    }
    let choice;
    try {
      choice = await current();
    } catch (err) {
      if (recheck().file) tell('registry');
      else tell('missingRegistry');
      throw err;
    }
    const now = recheck(choice ?? undefined);
    if (!choice || now.unknown) return uncertain();
    return { ...choice, ...now };
  }

  const first = await readSelection();
  if (first.file) {
    // Verify even a selected copy. A familiar file name alone cannot identify this app.
    let verified;
    try {
      verified = await observed.verifyInstallation(first);
    } catch {
      return localProblem();
    }
    if (!verified) return localProblem();
  }
  const last = await readSelection();
  if (last.type !== first.type || last.value !== first.value || last.ours !== first.ours ||
      last.selected !== first.selected || !sameEntry(first.other, last.other)) return uncertain();
  // Whatever the selection, advice about this file must wait until no other copy can still change it.
  if (atWork()) {
    tell('atWork');
    throw new Error('Another copy may be replacing the screensaver');
  }
  // It may have ended just now, with another file at that name.
  recheck();
  if (last.ours) {
    tell('selected');
    throw new Error('This copy is still selected in Windows');
  }
  confirm(last.file);
  if (last.file) tell('ready');
  else tell('absent');
}

module.exports = { checkRemoval };
