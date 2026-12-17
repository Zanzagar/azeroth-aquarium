'use strict';
// The status panel's words (src/renderer/status-text.js) for everything main tells it (asap-plan.md section 3.1): the
// save, "As of 14:05 (save 12)", the export's state in plain words, whether WoW runs, and the addon's version.
// Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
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
