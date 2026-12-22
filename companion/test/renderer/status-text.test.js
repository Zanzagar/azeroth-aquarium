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
  copy: { savedAt: 1795010703, clockOffset: 3, seq: 12 }, // the PC's clock read 1795010700, 14:05 UTC on 2026-11-18
  save: { account: 'KEEPER', file: FILE },
  saves: [{ account: 'KEEPER', file: FILE }],
  wowFolder: 'C:\\WoW',
  settingsFile: 'C:\\Users\\Keeper\\AppData\\Local\\AzerothAquarium\\settings.json',
  wow: true,
  addon: 'v0.1.0',
  options: { alwaysOnTop: false, borderless: true, noFocus: false },
  screensaver: { displays: [{ id: '5', name: 'Display, 1920 x 1080 (primary)', chosen: true }], folder: 'D:\\AzerothAquarium', outcome: null },
};

test.before(() => { process.env.TZ = 'UTC'; });

test('"As of" is the PC\'s own clock at the save: the server\'s time less the offset between them', async () => {
  const { panelText } = await load();
  assert.equal(panelText(STATUS).asOf, 'As of 14:05 (save 12)');
  assert.equal(panelText({ ...STATUS, copy: { savedAt: 1795010700, clockOffset: -3600, seq: 1 } }).asOf, 'As of 15:05 (save 1)');
  process.env.TZ = 'Asia/Kolkata';
  assert.equal(panelText(STATUS).asOf, 'As of 19:35 (save 12)');
  process.env.TZ = 'UTC';
  assert.equal(panelText({ ...STATUS, copy: null }).asOf, 'No save read yet');
  assert.equal(panelText({ ...STATUS, copy: { savedAt: 8640000000001, clockOffset: 0, seq: 4 } }).asOf, 'Save 4', 'a time no clock can show is left out');
});

test('every export status has its plain words', async () => {
  const { panelText } = await load();
  const words = (change) => panelText({ ...STATUS, ...change }).export;
  assert.equal(words({}), 'Up to date. It changes each time you log out or /reload.');
  assert.equal(words({ state: null, copy: null }), 'Reading the save...');
  assert.equal(words({ state: 'missing', copy: null }), 'No export yet: log out or /reload once with the new addon.');
  assert.equal(words({ state: 'missing' }), 'No export yet: log out or /reload once with the new addon.');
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
});

test('the save file is named in full, or where it was looked for and how to look elsewhere', async () => {
  const { panelText } = await load();
  assert.equal(panelText(STATUS).save, FILE);
  assert.equal(panelText({ ...STATUS, save: null, saves: [] }).save, 'None found in C:\\WoW. If WoW Forever is somewhere else, quit the companion, set '
    + '"wowFolder" in C:\\Users\\Keeper\\AppData\\Local\\AzerothAquarium\\settings.json, with forward slashes, such as '
    + '"wowFolder": "D:/World of Warcraft/_forever_", and start it again.');
});

test('the account picker shows when there is a choice: several saves, or one that is not the save shown', async () => {
  const { panelText } = await load();
  const other = { account: 'SECOND', file: FILE.replace('KEEPER', 'SECOND') };
  assert.deepEqual(panelText(STATUS).accounts, []);
  assert.deepEqual(panelText({ ...STATUS, saves: [other, STATUS.save] }).accounts,
    [{ file: other.file, name: 'SECOND', chosen: false }, { file: FILE, name: 'KEEPER', chosen: true }]);
  assert.deepEqual(panelText({ ...STATUS, saves: [other] }).accounts,
    [{ file: FILE, name: 'KEEPER', chosen: true }, { file: other.file, name: 'SECOND', chosen: false }], 'the one shown has no save file now');
  assert.deepEqual(panelText({ ...STATUS, save: null, saves: [] }).accounts, []);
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

test('how the screensaver went has its plain words, and what to do next; before anything was asked there are none', async () => {
  const { panelText } = await load();
  const went = (outcome) => panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome } }).screensaver;
  assert.equal(went(null), null);
  assert.deepEqual(went('dialog'), { tone: 'info', text: 'Windows\' own screensaver dialog is opening, with Azeroth Aquarium chosen. Set how long to wait there, '
    + 'then press OK. Its small preview stays blank.' });
  assert.deepEqual(went('noDialog'), { tone: 'error', text: 'Windows could not open screensaver settings. '
    + 'Close screensaver settings and try "Use as screensaver" again in Status.' });
  assert.deepEqual(went('installation'), { tone: 'error', text: 'Spyglass could not verify this installation. '
    + 'Leave the files and Windows selection alone. Quit all copies. Startup can replace the screensaver. '
    + 'Before restarting, check that it belongs to this app. If unsure, stop.' });
  assert.deepEqual(went('folder'), { tone: 'error', text: 'Spyglass could not install the screensaver in D:\\AzerothAquarium. '
    + 'Quit the app. Extract a fresh copy into an empty writable folder outside WoW. Start it there and try again.' });
  assert.deepEqual(went('occupied'), { tone: 'warn', text: 'Installation stopped because a file already exists. '
    + 'Leave all files in place. Try "Use as screensaver" again when other installations have finished.' });
  assert.deepEqual(went('staging'), { tone: 'error', text: 'Installation stopped. Spyglass could not verify the temporary screensaver file. '
    + 'Leave all files and the Windows selection unchanged. Check folder access before trying again.' });
  assert.deepEqual(went('windowsOnly'), { tone: 'error', text: 'Only the Windows app can be a screensaver.' });
});

test('only a verified unselected copy gets instructions to delete the exact file', async () => {
  const { panelText } = await load();
  const went = (outcome) => panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome } }).screensaver;
  const check = '\nD:\\AzerothAquarium\n'
    + 'Check that this is the intended folder. Stop if it differs, if the file or selection changed, if policy applies or if you are unsure. '
    + 'In that case, leave files and the Windows selection unchanged and check again in Status.\n';
  assert.deepEqual(went('ready'), { tone: 'info', text: 'Spyglass verified this copy of "Azeroth Aquarium.scr". Windows did not have it selected at the time of the check.' + check
    + 'If the checks still agree, note the folder and file name. Then quit all copies and close screensaver settings. Use Quit in each tray menu. Without a tray icon, close every Status and tank window.\n'
    + 'In File Explorer, show file name extensions. Confirm the folder above and the exact name. If anything changed or you are unsure, stop. Delete only "Azeroth Aquarium.scr". '
    + 'Leave the folder and all other files in place.' });
  assert.deepEqual(went('selected'), { tone: 'warn', text: 'Windows had this copy of "Azeroth Aquarium.scr" selected. The check left the selection and files unchanged.' + check
    + 'If the checks still agree, open Screen Saver Settings in Windows. If this copy is still selected, choose (None) or another screensaver and click OK. '
    + 'If it changed or you are unsure, leave the selection alone. Keep all files in place. Close Screen Saver Settings and retry Remove screensaver in Status.' });
  assert.deepEqual(went('absent'), { tone: 'info', text: 'No "Azeroth Aquarium.scr" was found in D:\\AzerothAquarium. '
    + 'There is no screensaver file to delete here. Leave other copies and the Windows selection alone.' });
  const stop = ' Leave files and the Windows selection unchanged.';
  const retry = stop + ' Resolve the problem and check again in Status.';
  const missing = 'Removal stopped. No "Azeroth Aquarium.scr" was found in D:\\AzerothAquarium. ';
  const policy = 'Windows policy may control the screensaver or could not be checked.' + stop + ' Ask your administrator before retrying.';
  assert.deepEqual(went('gone'), { tone: 'warn', text: missing + 'Spyglass found it earlier in this session.' + stop });
  assert.deepEqual(went('missing'), { tone: 'warn', text: missing + 'The Windows selection changed or could not be verified.' + retry });
  assert.deepEqual(went('missingRegistry'), { tone: 'error', text: missing + 'Spyglass could not read the Windows screensaver setting.' + retry });
  assert.deepEqual(went('missingPolicy'), { tone: 'error', text: missing + policy });
  assert.deepEqual(went('policy'), { tone: 'error', text: 'Removal stopped. ' + policy });
  assert.deepEqual(went('restart'), { tone: 'error', text: 'Removal stopped. Spyglass could not verify the original app and folder.' + stop
    + ' Startup can replace an existing screensaver. Quit all copies. Verify the app, folder and any existing screensaver before restarting.' });
  assert.deepEqual(went('localFile'), { tone: 'error', text: 'Removal stopped. Spyglass could not verify that "Azeroth Aquarium.scr" '
    + 'in D:\\AzerothAquarium belongs to this app.' + retry });
  assert.deepEqual(went('unverified'), { tone: 'warn', text: 'Removal stopped. The Windows selection changed or could not be verified.' + retry });
  assert.deepEqual(went('registry'), { tone: 'error', text: 'Removal stopped. Spyglass could not read the Windows screensaver setting.' + retry });
});

test('there are words for every outcome that the installer, removal check and shell can tell of', async () => {
  const { panelText } = await load();
  const sources = ['install.js', 'removal.js', 'shell.js'].map((name) => fs.readFileSync(path.resolve(__dirname, '..', '..', 'src', 'main', name), 'utf8'));
  const outcomes = sources.flatMap((text) => [...text.matchAll(/\b(?:tell|screensaverWent)\('(\w+)'/g)].map((m) => m[1]));
  assert.deepEqual([...new Set(outcomes)].toSorted(), ['absent', 'dialog', 'folder', 'gone', 'installation', 'localFile', 'missing',
    'missingPolicy', 'missingRegistry', 'noDialog', 'occupied', 'policy', 'ready', 'registry', 'restart', 'selected', 'staging', 'unverified', 'windowsOnly']);
  for (const outcome of outcomes) assert.ok(panelText({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome } }).screensaver.text, outcome);
});
