'use strict';
// Check both Windows settings before and after confirming the local file.
// Only the player can change the selection or remove the file.
const { createSelection } = require('./selection.js');
const { unchanged } = require('./screensaver-files.js');

function sameEntry(a, b) {
  return a && b ? unchanged(a, b) : a === b;
}

async function checkRemoval({ observed, programs, tell }) {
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
  if (last.ours) {
    tell('selected');
    throw new Error('This copy is still selected in Windows');
  }
  if (last.file) tell('ready');
  else tell('absent');
}

module.exports = { checkRemoval };
