'use strict';
// The status panel's words (src/renderer/status-text.js) for everything main tells it (asap-plan.md section 3.1): the
// save, "As of 14:05 (save 12)", the export's state in plain words, whether WoW runs, and the addon's version.
// Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const load = () => import(path.resolve(__dirname, '..', '..', 'src', 'renderer', 'status-text.js'));

const FILE = 'C:\\WoW\\WTF\\Account\\KEEPER\\SavedVariables\\AzerothAquarium.lua';
const STATUS = {
  state: 'ok',
  stale: false,
  copy: { account: 'KEEPER', savedAt: 1795010703, clockOffset: 3, seq: 12 }, // the PC's clock read 1795010700, 14:05 UTC on 2026-11-18
  save: { account: 'KEEPER', file: FILE },
  saves: [{ account: 'KEEPER', file: FILE }],
  pinned: false,
  wowFolder: 'C:\\WoW',
  settingsFile: 'C:\\Users\\Keeper\\AppData\\Local\\AzerothAquarium\\settings.json',
  wow: true,
  addon: 'v0.1.0',
  options: { alwaysOnTop: false, borderless: true, noFocus: false },
  screensaver: { displays: [{ id: '5', name: 'Display, 1920 x 1080 (primary)', chosen: true }], folder: 'D:\\AzerothAquarium', outcome: null },
};
const TIMELESS = { ...STATUS.copy, savedAt: 8640000000001, clockOffset: 0 }; // a time no clock can show

test.before(() => { process.env.TZ = 'UTC'; });

test('"As of" is the PC\'s own clock at the save: the server\'s time less the offset between them', async () => {
  const { panelText } = await load();
  assert.equal(panelText(STATUS).asOf, 'As of 14:05 (save 12)');
  assert.equal(panelText({ ...STATUS, copy: { ...STATUS.copy, savedAt: 1795010700, clockOffset: -3600, seq: 1 } }).asOf, 'As of 15:05 (save 1)');
  process.env.TZ = 'Asia/Kolkata';
  assert.equal(panelText(STATUS).asOf, 'As of 19:35 (save 12)');
  process.env.TZ = 'UTC';
  assert.equal(panelText({ ...STATUS, copy: null }).asOf, 'No save read yet');
  assert.equal(panelText({ ...STATUS, copy: { ...TIMELESS, seq: 4 } }).asOf, 'Save 4', 'a time no clock can show is left out');
});

test('"As of" names the account of the copy on show when that is not the save being watched', async () => {
  const { panelText } = await load();
  const copy = { ...STATUS.copy, account: 'FIRST' };
  for (const save of [STATUS.save, null]) { // another account's save, or none at all
    assert.equal(panelText({ ...STATUS, save, copy }).asOf, 'As of 14:05 (save 12), from account FIRST');
    assert.equal(panelText({ ...STATUS, save, copy: { ...TIMELESS, account: 'FIRST' } }).asOf, 'Save 12, from account FIRST');
    assert.equal(panelText({ ...STATUS, save, copy: null }).asOf, 'No save read yet');
  }
});

test('every export status has its plain words', async () => {
  const { panelText } = await load();
  const words = (change) => panelText({ ...STATUS, ...change }).export;
  assert.equal(words({}), 'Up to date. It changes each time you log out or /reload.');
  assert.equal(words({ state: null, copy: null }), 'Reading the save...');
  assert.equal(words({ state: 'missing', copy: null }), 'No export yet: log out or /reload once with the new addon.');
  for (const change of [{}, { save: null, saves: [] }, { copy: { ...STATUS.copy, account: 'FIRST' } }]) { // whoever's copy is on show
    assert.equal(words({ ...change, state: 'missing' }), 'No export there now: keeping the copy from 14:05. Log out or /reload with the new addon to save again.');
  }
  assert.equal(words({ state: 'missing', copy: TIMELESS }),
    'No export there now: keeping the copy. Log out or /reload with the new addon to save again.');
  for (const state of ['torn', 'checksum', 'corrupt']) {
    assert.equal(words({ state }), 'Damaged: keeping the copy from 14:05.', state);
    assert.equal(words({ state, copy: null }), 'Damaged, and there is no earlier copy to show. Log out or /reload to save again.', state);
  }
  assert.equal(words({ state: 'newer' }), 'Made by a newer addon: update the companion.');
  assert.equal(words({ state: 'unreadable' }), 'The save cannot be opened: keeping the copy from 14:05.');
  assert.equal(words({ state: 'unreadable', copy: null }), 'The save cannot be opened. Another program may be using it.');
  assert.equal(words({ stale: true }), 'The save on disk is older than this copy, so this copy stays.');
});

test('each status is calm, a warning or an error, so colour never speaks alone', async () => {
  const { panelText } = await load();
  const tones = { ok: 'info', missing: 'warn', newer: 'warn', unreadable: 'error', torn: 'error', checksum: 'error', corrupt: 'error' };
  for (const [state, tone] of Object.entries(tones)) assert.equal(panelText({ ...STATUS, state }).tone, tone, state);
  assert.equal(panelText({ ...STATUS, state: null }).tone, 'info');
  assert.equal(panelText({ ...STATUS, state: 'missing', copy: null }).tone, 'warn');
});

test('a backup that could not be stored is said after the export\'s own words, and is never calm', async () => {
  const { panelText } = await load();
  const said = ' The backup of this tank (last-good.json) could not be stored yet. If the save cannot be read after a restart, an older tank may show, or none.';
  for (const [change, tone] of [[{}, 'warn'], [{ state: null }, 'warn'], [{ stale: true }, 'warn'], [{ state: 'missing' }, 'warn'], [{ state: 'newer' }, 'warn'], [{ state: 'torn' }, 'error'],
    [{ state: 'unreadable' }, 'error']]) {
    const plain = panelText({ ...STATUS, ...change });
    assert.deepEqual(panelText({ ...STATUS, ...change, backupPending: true }), { ...plain, export: plain.export + said, tone }, JSON.stringify(change));
    assert.deepEqual(panelText({ ...STATUS, ...change, backupPending: false }), plain, JSON.stringify(change));
  }
});

test('the save file is named in full, or where it was looked for and how to look elsewhere', async () => {
  const { panelText } = await load();
  assert.equal(panelText(STATUS).save, FILE);
  assert.equal(panelText({ ...STATUS, save: null, saves: [] }).save, 'None found in C:\\WoW. If WoW Forever is somewhere else, quit the companion and set '
    + '"wowFolder" in C:\\Users\\Keeper\\AppData\\Local\\AzerothAquarium\\settings.json, with forward slashes, such as '
    + '"wowFolder": "D:/World of Warcraft/_forever_". Then show file name extensions in File Explorer and start AzerothAquarium.exe again.');
});

test('the account picker starts with Newest save, chosen until the player picks an account; then that account is the chosen one', async () => {
  const { panelText } = await load();
  const other = { account: 'SECOND', file: FILE.replace('KEEPER', 'SECOND') };
  const saves = [other, STATUS.save];
  assert.deepEqual(panelText({ ...STATUS, saves }).accounts, [{ file: '', name: 'Newest save', chosen: true },
    { file: other.file, name: 'SECOND', chosen: false }, { file: FILE, name: 'KEEPER', chosen: false }], 'the account that is followed is not marked as picked');
  assert.equal(panelText({ ...STATUS, saves }).save, FILE, 'the line "Save file" names it');
  assert.deepEqual(panelText({ ...STATUS, saves, pinned: true }).accounts, [{ file: '', name: 'Newest save', chosen: false },
    { file: other.file, name: 'SECOND', chosen: false }, { file: FILE, name: 'KEEPER', chosen: true }]);
  assert.deepEqual(panelText({ ...STATUS, saves: [other], pinned: true }).accounts, [{ file: '', name: 'Newest save', chosen: false },
    { file: FILE, name: 'KEEPER', chosen: true }, { file: other.file, name: 'SECOND', chosen: false }], 'the picked one has no save file now');
});

test('a lone picked account keeps the picker, its file there or not; without a pick one account is no choice', async () => {
  const { panelText } = await load();
  for (const saves of [STATUS.saves, []]) {
    assert.deepEqual(panelText({ ...STATUS, saves, pinned: true }).accounts,
      [{ file: '', name: 'Newest save', chosen: false }, { file: FILE, name: 'KEEPER', chosen: true }], `${saves.length} saves found`);
    assert.deepEqual(panelText({ ...STATUS, saves }).accounts, [], `${saves.length} saves found`);
  }
  assert.deepEqual(panelText({ ...STATUS, save: null, saves: [] }).accounts, []);
  // Before the picked save is watched the way back is there too.
  assert.deepEqual(panelText({ ...STATUS, save: null, saves: [], pinned: true }).accounts, [{ file: '', name: 'Newest save', chosen: false }]);
  assert.deepEqual(panelText({ ...STATUS, save: null, pinned: true }).accounts,
    [{ file: '', name: 'Newest save', chosen: false }, { file: FILE, name: 'KEEPER', chosen: false }]);
});

test('while a settings save is pending, Status says what the separate screensaver goes by: the last saved account, look and display', async () => {
  const { panelText } = await load();
  assert.equal(panelText({ ...STATUS, settingsPending: true }).settingsWarning, 'Settings are not saved yet. Spyglass will retry within a minute. '
    + 'Until then the screensaver uses the last saved account, the last saved look or else the Moonbell reef, and the last saved display or else the primary display.');
  assert.equal(panelText({ ...STATUS, settingsPending: false }).settingsWarning, '');
});

test('WoW running, not running or unknown, and the addon\'s version, dev or not found', async () => {
  const { panelText } = await load();
  assert.deepEqual([true, false, null].map((wow) => panelText({ ...STATUS, wow }).wow), ['Running', 'Not running', 'Unknown']);
  assert.deepEqual(['v0.1.0', 'dev', null].map((addon) => panelText({ ...STATUS, addon }).addon), ['v0.1.0', 'dev', 'Not found']);
});

test('the display picker shows when there is a choice of displays', async () => {
  const { panelText } = await load();
  const displays = [{ id: '1', name: 'DELL S2721DGF, 2560 x 1440', chosen: true }, { id: '5', name: 'Display, 1920 x 1080 (primary)', chosen: false }];
  assert.deepEqual(panelText(STATUS).displays, []);
  assert.deepEqual(panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, displays } }).displays, displays);
});

test('one line says why one tank across the displays is not offered, only where they are above one another', async () => {
  const { panelText } = await load();
  const displays = [{ id: '1', name: 'One', chosen: true }, { id: '5', name: 'Two', chosen: false }];
  const noteFor = (more) => panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, displays, ...more } }).displaysNote;
  assert.equal(noteFor({ stacked: true }), 'One tank across all displays needs them side by side. In Windows, one of yours is above or below another.');
  assert.deepEqual([noteFor({ stacked: false }), panelText(STATUS).displaysNote], ['', '']);
});

test('how the screensaver went has its plain words, and what to do next; before anything was asked there are none', async () => {
  const { panelText } = await load();
  const went = (outcome) => panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome } }).screensaver;
  assert.equal(went(null), null);
  assert.deepEqual(went('dialog'), { tone: 'info', text: 'Windows\' own screensaver dialog is opening, with AzerothAquarium chosen. Set how long to wait there, '
    + 'then press OK. Its small preview stays blank.' });
  assert.deepEqual(went('dialogSpace'), { tone: 'info', text: went('dialog').text + ' If the screensaver does not start by itself, quit all copies, '
    + 'move the app to a folder without spaces in its path and press "Use as screensaver" there.' });
  assert.deepEqual(went('noDialog'), { tone: 'error', text: 'Windows could not open screensaver settings. '
    + 'Close screensaver settings and try "Use as screensaver" again in Status.' });
  assert.deepEqual(went('installation'), { tone: 'error', text: 'Spyglass could not verify this installation. '
    + 'Leave the files and Windows selection alone. Quit all copies. Startup can replace the screensaver. '
    + 'Show file name extensions in File Explorer. Before restarting, check that the screensaver belongs to this app. If unsure, stop.' });
  assert.deepEqual(went('settings'), { tone: 'error', text: 'Spyglass cannot make or update the screensaver while it cannot use settings.json, because that file says '
    + 'where WoW is, and Spyglass never writes there. Do what the settings warning at the top of Status says. Then try "Use as screensaver" again.' });
  assert.deepEqual(went('folder'), { tone: 'error', text: 'Spyglass could not install the screensaver in D:\\AzerothAquarium. '
    + 'Quit the app. Extract a fresh copy into an empty writable folder outside WoW, on an NTFS drive of this PC, with a short path. '
    + 'A folder that OneDrive or a similar service keeps in sync may not work. %LOCALAPPDATA%\\Programs does. Start it there and try again.' });
  assert.deepEqual(went('occupied'), { tone: 'warn', text: 'Another file got the name "AzerothAquarium.scr" in D:\\AzerothAquarium first. This copy left it alone. '
    + 'Show file name extensions in File Explorer. If that file is not from another copy of this app, move only "AzerothAquarium.scr" to another folder. Then quit all copies, start AzerothAquarium.exe and try again.' });
  assert.deepEqual(went('held'), { tone: 'warn', text: 'Windows was not asked to use the screensaver yet. Another copy of the app may still be working on it, because '
    + '"AzerothAquarium.scr.previous" is in use or cannot be opened. Try "Use as screensaver" again in a moment.' });
  assert.deepEqual(went('inUse'), { tone: 'warn', text: 'Nothing changed. The app\'s files are in use. The older screensaver or its settings may be open, or another program may be reading them. '
    + 'Quit all copies and close screensaver settings. Then show file name extensions in File Explorer, start AzerothAquarium.exe in D:\\AzerothAquarium and try "Use as screensaver" there.' });
  assert.deepEqual(went('helper'), { tone: 'error', text: 'Nothing changed. Windows did not load the part of Spyglass that installs the screensaver. '
    + 'Security software or a full temporary folder can cause this. Quit all copies, show file name extensions in File Explorer, start AzerothAquarium.exe and try again.' });
  assert.deepEqual(went('restored'), { tone: 'error', text: 'Spyglass could not put the new screensaver in place, so the older one was put back. Quit all copies, show file name extensions in File Explorer, start AzerothAquarium.exe and try again. '
    + 'If this repeats, Windows or your security software may refuse it in this folder. Extract a fresh copy into an empty folder under %LOCALAPPDATA%\\Programs and start it there.' });
  assert.deepEqual(went('denied'), { tone: 'error', text: 'Nothing changed. Windows did not let Spyglass write to the screensaver or the app. One of them may be read-only, or another Windows account may own them. '
    + 'If another account installed the app, it can give this one access to the folder. Then try again here. Otherwise quit all copies, show file name extensions in File Explorer and look at "AzerothAquarium.scr", if it is there. '
    + 'If it may not be from this app, move it to another folder. Clear "Read-only" in the properties of "AzerothAquarium.exe" and of a screensaver that is from this app. '
    + 'Then start AzerothAquarium.exe and try again. It replaces an older screensaver. If that does not help, Windows may not let you change this folder. '
    + 'Extract a fresh copy into an empty folder under %LOCALAPPDATA%\\Programs and start it there.' });
  assert.deepEqual(went('blocked'), { tone: 'warn', text: 'Nothing changed. While Spyglass replaces a screensaver it needs the name "AzerothAquarium.scr.previous", and that name was taken or could not be checked. '
    + 'If no such file is there now, try "Use as screensaver" again.' });
  assert.deepEqual(went('backup'), { tone: 'error', text: 'Spyglass did not finish installing the screensaver in D:\\AzerothAquarium. '
    + '"AzerothAquarium.scr" may be missing there, may be from another program or may not open. Quit all copies. '
    + 'In File Explorer, show file name extensions, because the app and the screensaver differ only in those. First look at "AzerothAquarium.scr" in that folder. If it may not be from this app, move it to another folder, because starting AzerothAquarium.exe replaces it. '
    + 'Then start AzerothAquarium.exe and try "Use as screensaver" again.' });
  assert.deepEqual(went('windowsOnly'), { tone: 'error', text: 'Only the Windows app can be a screensaver.' });
});

test('a kept older screensaver is named, with advice that fits what is beside it and what was just said', async () => {
  const { panelText } = await load();
  const went = (outcome, earlier) => panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome, earlier } }).screensaver;
  assert.equal(went(null, null), null);
  const file = '"AzerothAquarium.scr.previous"';
  const makeRoom = 'Quit all copies. In File Explorer, show file name extensions, because the app and the screensaver differ only in those. First look at "AzerothAquarium.scr" in that folder. If it may not be from this app, move it to another folder, because starting AzerothAquarium.exe replaces it. '
    + `Then move only ${file} to another folder, start AzerothAquarium.exe and press "Use as screensaver".`;
  const notes = {
    checked: `The screensaver in place was checked. Another file is beside it in D:\\AzerothAquarium as ${file}. It may be your earlier screensaver. Spyglass cannot update the screensaver while it is there. `
      + 'If you know that file, quit all copies and delete only that one in File Explorer. If you are unsure, move it to another folder.',
    spare: `Another file is beside the screensaver in D:\\AzerothAquarium as ${file}. It may be your earlier screensaver. Spyglass cannot update the screensaver while it is there. `
      + 'If you want this screensaver, press "Use as screensaver", which checks it as well. Once that succeeds and you know the other file, quit all copies and delete only that one in File Explorer. '
      + 'If you are unsure, move it to another folder.',
    waiting: `${file} in D:\\AzerothAquarium keeps Spyglass from updating the screensaver. It may be your earlier screensaver. ${makeRoom}`,
    only: `There is no "AzerothAquarium.scr" in D:\\AzerothAquarium. An update may not have finished, or someone removed it. Another file is there as ${file}. It may be your earlier screensaver. `
      + 'To have the screensaver again, quit all copies, start AzerothAquarium.exe and press "Use as screensaver". If you removed it on purpose, you can delete the other file too, but only if you know it.',
    unknown: `Something at ${file} in D:\\AzerothAquarium keeps Spyglass from updating the screensaver, and Spyglass cannot tell what it is. If you are unsure, change nothing. ${makeRoom}`,
    unseen: `A file ${file} is in D:\\AzerothAquarium, but Spyglass could not look at "AzerothAquarium.scr" beside it. Leave both alone. Show file name extensions in File Explorer and make sure that this Windows account can open both files.`,
    unread: `Spyglass could not find out whether there is a file ${file} in D:\\AzerothAquarium. Make sure that this Windows account can open that folder. Until then Spyglass cannot update the screensaver.`,
  };
  const joined = (outcome, note) => {
    const { text, tone } = went(outcome, null);
    return { text: `${text}\n${note}`, tone: tone === 'info' ? 'warn' : tone };
  };
  for (const [earlier, note] of Object.entries(notes)) {
    assert.deepEqual(went(null, earlier), { text: note, tone: 'warn' });
    for (const outcome of ['dialog', 'dialogSpace', 'noDialog', 'settings', 'occupied', 'inUse', 'helper', 'denied', 'blocked']) assert.deepEqual(went(outcome, earlier), joined(outcome, note), outcome);
    // After a failed check nobody is told to delete what may be the only screensaver that works.
    const keep = ['unknown', 'unread', 'unseen'].includes(earlier) ? note : earlier === 'waiting'
      ? `${file} in D:\\AzerothAquarium may be your earlier screensaver, so keep it, but not there. ${makeRoom}`
      : `Keep ${file} in D:\\AzerothAquarium until "Use as screensaver" succeeds. It may be your earlier screensaver.`;
    assert.deepEqual(went('installation', earlier), joined('installation', earlier === 'unread' ? note : `Leave ${file} in D:\\AzerothAquarium alone as well.`));
    assert.deepEqual(went('held', earlier), joined('held', ['unknown', 'unread', 'unseen'].includes(earlier) ? note
      : `If that does not help, quit all copies, move ${file} to another folder, show file name extensions in File Explorer and start AzerothAquarium.exe again. If Windows does not let you, the account that installed the app can give this one access to the folder. Then try again here.`));
    assert.deepEqual(went('folder', earlier), joined('folder', earlier === 'unread' ? `Spyglass could not find out whether ${file} is also in D:\\AzerothAquarium.`
      : earlier === 'unknown' ? `Spyglass cannot tell what ${file} in D:\\AzerothAquarium is. Leave it alone.`
      : `${file} in D:\\AzerothAquarium may be your earlier screensaver. Leave it there until the screensaver works in the new folder.`));
    for (const outcome of ['backup', 'restored']) {
      assert.deepEqual(went(outcome, earlier), joined(outcome, keep), outcome);
    }
    // Remove never looked at that file, so its results come with no advice about it.
    for (const outcome of ['ready', 'absent', 'selected', 'gone', 'missing', 'missingRegistry', 'missingPolicy', 'policy', 'restart', 'localFile', 'unverified', 'registry', 'atWork', 'outdated']) {
      const { text, tone } = went(outcome, null);
      assert.deepEqual(went(outcome, earlier), { tone, text: `${text}\n${earlier === 'unread' ? `Spyglass could not find out whether ${file} is also in D:\\AzerothAquarium.` : `${file} is also in D:\\AzerothAquarium. Spyglass did not check it. Leave it in place.`}` }, outcome);
    }
  }
});

// Every outcome there is. The last test compares this list with the code that tells of them.
const OUTCOMES = ['absent', 'atWork', 'backup', 'blocked', 'denied', 'dialog', 'dialogSpace', 'folder', 'gone', 'held', 'helper', 'inUse', 'installation', 'localFile', 'missing',
  'missingPolicy', 'missingRegistry', 'noDialog', 'occupied', 'outdated', 'policy', 'ready', 'registry', 'restart', 'restored', 'selected', 'settings', 'unverified', 'windowsOnly'];

test('what is not a plain file, or could not be looked at, is never called an earlier screensaver, whatever was just said', async () => {
  const { panelText } = await load();
  const file = '"AzerothAquarium.scr.previous"';
  const inTheWay = `Something at ${file} in D:\\AzerothAquarium keeps Spyglass from updating the screensaver, and Spyglass cannot tell what it is. If you are unsure, change nothing. `
    + 'Quit all copies. In File Explorer, show file name extensions, because the app and the screensaver differ only in those. First look at "AzerothAquarium.scr" in that folder. If it may not be from this app, move it to another folder, because starting AzerothAquarium.exe replaces it. '
    + `Then move only ${file} to another folder, start AzerothAquarium.exe and press "Use as screensaver".`;
  const noAnswer = `Spyglass could not find out whether there is a file ${file} in D:\\AzerothAquarium. Make sure that this Windows account can open that folder. Until then Spyglass cannot update the screensaver.`;
  const notLooked = [`${file} is also in D:\\AzerothAquarium. Spyglass did not check it. Leave it in place.`, `Spyglass could not find out whether ${file} is also in D:\\AzerothAquarium.`];
  const removal = ['ready', 'absent', 'selected', 'gone', 'missing', 'missingRegistry', 'missingPolicy', 'policy', 'restart', 'localFile', 'unverified', 'registry', 'atWork', 'outdated'];
  // [unknown, unread]
  const notes = {
    ...Object.fromEntries(OUTCOMES.map((outcome) => [outcome, removal.includes(outcome) ? notLooked : [inTheWay, noAnswer]])),
    installation: [`Leave ${file} in D:\\AzerothAquarium alone as well.`, noAnswer],
    folder: [`Spyglass cannot tell what ${file} in D:\\AzerothAquarium is. Leave it alone.`, notLooked[1]],
  };
  for (const [outcome, expected] of Object.entries(notes)) {
    const went = (earlier) => panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome, earlier } }).screensaver.text;
    const alone = went(null);
    assert.deepEqual(['unknown', 'unread'].map(went), expected.map((note) => `${alone}\n${note}`), outcome);
  }
});

// Windows hides the extensions it knows unless told otherwise. Then the app and the screensaver are both "AzerothAquarium", and
// the player can start, move or delete the wrong one. .previous is not one of those.
const EITHER_FILE = /AzerothAquarium\.exe|"AzerothAquarium\.scr"|\bstart it\b|\brestart|\bcheck once more\b|\bpress "Use as screensaver" there|\bcan open (?:them|both)\b|\b(?:check|verify)\b[^.]* screensaver\b/i;
// The sentences about either file that need no hint: what they say, and how the rest of the line shows it.
const NO_HINT = [
  // They tell what is so, and nothing to do.
  [/^Another file got the name "AzerothAquarium\.scr"/, /./],
  [/^"AzerothAquarium\.scr" (?:may be missing there|in D:\\AzerothAquarium changed after the check)/, /./],
  [/^(?:Spyglass verified|Windows had) this copy of "AzerothAquarium\.scr"/, /./],
  [/^(?:No "AzerothAquarium\.scr" was found|There is no "AzerothAquarium\.scr") in D:\\AzerothAquarium\.$/, /./],
  [/^Spyglass could not verify that "AzerothAquarium\.scr"/, /./],
  [/could not look at "AzerothAquarium\.scr" beside it\.$/, /Leave both alone\./],
  // Only the app can be there.
  [/^To have the screensaver again, quit all copies, start AzerothAquarium\.exe/, /There is no "AzerothAquarium\.scr" in/],
  [/\bstart it there\b/i, /Extract a fresh copy into an empty /],
  // Both can be there, so this one still lacks the hint. main/shell.test.js quotes it too, and the two have to change together.
  [/^If the screensaver does not start by itself, quit all copies, move the app to a folder without spaces/, /./],
];
test('whoever is to start, look at, move or delete the app or the screensaver file is first told to show file name extensions, unless only one can be there', async () => {
  const { panelText } = await load();
  // Each line has to do without what another one says: a note comes after any of the results.
  const texts = [['no save', panelText({ ...STATUS, save: null, saves: [] }).save], ['settings', panelText({ ...STATUS, settingsReadOnly: true }).settingsWarning]];
  for (const outcome of [null, ...OUTCOMES]) for (const earlier of [null, 'checked', 'spare', 'waiting', 'only', 'unknown', 'unread', 'unseen']) {
    if (outcome ?? earlier) texts.push([`${outcome} ${earlier}`, panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome, earlier } }).screensaver.text]);
  }
  const [without, needed] = [new Set(), new Set()];
  for (const [name, line] of texts.flatMap(([name, text]) => text.split('\n').map((line) => [name, line]))) {
    let told = false;
    for (const sentence of line.split(/(?<=\.)\s+/)) {
      const [hint, file] = [/show file name extensions/i, EITHER_FILE].map((words) => sentence.search(words));
      const known = NO_HINT.find(([says, shown]) => says.test(sentence) && shown.test(line));
      if (known) needed.add(known);
      else if (file >= 0 && !told && !(hint >= 0 && hint < file)) without.add(`${name}: ${sentence}`);
      // After "If" it is only for those who are to do what that sentence says.
      if (hint >= 0 && !sentence.startsWith('If ')) told = true;
    }
  }
  assert.deepEqual([...without], []);
  assert.deepEqual(NO_HINT.filter((known) => !needed.has(known)), [], 'no exception is left over');
});

test('only a verified unselected copy gets instructions to delete the exact file', async () => {
  const { panelText } = await load();
  const went = (outcome) => panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome } }).screensaver;
  const check = '\nD:\\AzerothAquarium\n'
    + 'Check that this is the intended folder. Stop if it differs, if the file or selection changed, if policy applies or if you are unsure. '
    + 'In that case, leave files and the Windows selection unchanged and check again in Status.\n';
  assert.deepEqual(went('ready'), { tone: 'info', text: 'Spyglass verified this copy of "AzerothAquarium.scr". Windows did not have it selected at the time of the check.' + check
    + 'If the checks still agree, note the folder and file name. Then quit all copies and close screensaver settings. Use Quit in each tray menu. Without a tray icon, close every Status and tank window.\n'
    + 'In File Explorer, show file name extensions. Confirm the folder above and the exact name. If anything changed or you are unsure, stop. If other Windows accounts use this folder, stop. One of them may have this screensaver selected. Delete only "AzerothAquarium.scr". '
    + 'Leave the folder and all other files in place.' });
  assert.deepEqual(went('selected'), { tone: 'warn', text: 'Windows had this copy of "AzerothAquarium.scr" selected. The check left the selection and files unchanged.' + check
    + 'If the checks still agree, open Screen Saver Settings in Windows. If this copy is still selected, choose (None) or another screensaver and click OK. '
    + 'If it changed or you are unsure, leave the selection alone. Keep all files in place. Close Screen Saver Settings and retry Remove screensaver in Status.' });
  assert.deepEqual(went('absent'), { tone: 'info', text: 'No "AzerothAquarium.scr" was found in D:\\AzerothAquarium. '
    + 'There is no screensaver file to delete here. Leave other copies and the Windows selection alone.' });
  const stop = ' Leave files and the Windows selection unchanged.';
  const retry = stop + ' Resolve the problem and check again in Status.';
  const missing = 'Removal stopped. No "AzerothAquarium.scr" was found in D:\\AzerothAquarium. ';
  const policy = 'Windows policy may control the screensaver or could not be checked.' + stop + ' Ask your administrator before retrying.';
  assert.deepEqual(went('gone'), { tone: 'warn', text: missing + 'Spyglass found it earlier in this session.' + stop });
  assert.deepEqual(went('missing'), { tone: 'warn', text: missing + 'The Windows selection changed or could not be verified.' + retry });
  assert.deepEqual(went('missingRegistry'), { tone: 'error', text: missing + 'Spyglass could not read the Windows screensaver setting.' + retry });
  assert.deepEqual(went('missingPolicy'), { tone: 'error', text: missing + policy });
  assert.deepEqual(went('policy'), { tone: 'error', text: 'Removal stopped. ' + policy });
  assert.deepEqual(went('restart'), { tone: 'error', text: 'Removal stopped. Spyglass could not verify the original app and folder.' + stop
    + ' Startup can replace an existing screensaver. Quit all copies. Show file name extensions in File Explorer. Verify the app, folder and any existing screensaver before restarting.' });
  assert.deepEqual(went('localFile'), { tone: 'error', text: 'Removal stopped. Spyglass could not verify that "AzerothAquarium.scr" '
    + 'in D:\\AzerothAquarium belongs to this app.' + retry });
  assert.deepEqual(went('unverified'), { tone: 'warn', text: 'Removal stopped. The Windows selection changed or could not be verified.' + retry });
  assert.deepEqual(went('atWork'), { tone: 'warn', text: 'Removal stopped. Another copy of the app may be working on the screensaver, because "AzerothAquarium.scr.previous" is in use or cannot be opened.' + stop
    + ' Check again in Status in a moment. If that does not help, quit all copies, show file name extensions in File Explorer, start AzerothAquarium.exe and check once more. If it stays, this Windows account may not open that file. The account that installed the app can give it access. Then check again here.' });
  assert.deepEqual(went('outdated'), { tone: 'warn', text: '"AzerothAquarium.scr" in D:\\AzerothAquarium changed after the check. Do not delete anything on the advice given before.' + stop
    + ' Press "Remove screensaver" to check again.' });
  assert.deepEqual(went('registry'), { tone: 'error', text: 'Removal stopped. Spyglass could not read the Windows screensaver setting.' + retry });
});

test('there are words for every outcome that the installer, removal check and shell can tell of', async () => {
  const { panelText } = await load();
  const sources = ['install.js', 'removal.js', 'shell.js'].map((name) => fs.readFileSync(path.resolve(__dirname, '..', '..', 'src', 'main', name), 'utf8'));
  const outcomes = sources.flatMap((text) => [...text.matchAll(/\b(?:(?:tell|stop|screensaverWent)\(|isOutdated\(\) \? )'(\w+)'/g)].map((m) => m[1]));
  assert.deepEqual([...new Set(outcomes)].toSorted(), OUTCOMES);
  for (const outcome of outcomes) assert.ok(panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome } }).screensaver.text, outcome);
});
