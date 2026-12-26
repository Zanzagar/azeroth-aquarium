'use strict';
// The tank's status banner (src/renderer/banner.js): "As of HH:MM", or the plan's damaged, newer and missing notices
// (asap-plan.md section 3.2, "States"). Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');

const loadBanner = () => import(path.resolve(__dirname, '..', '..', 'src', 'renderer', 'banner.js'));
const at = (s) => `T${s}`; // a stand-in clock, so these tests do not depend on the time zone

test('an ok export reads "As of" its save time', async () => {
  const { bannerFor } = await loadBanner();
  assert.deepEqual(bannerFor({ state: 'ok', savedAt: 1795010700 }, at), { text: 'As of T1795010700', tone: 'info' });
});

test('a torn, checksum or corrupt export reads damaged, naming the kept copy\'s time when there is one', async () => {
  const { bannerFor } = await loadBanner();
  for (const state of ['torn', 'checksum', 'corrupt']) {
    assert.deepEqual(bannerFor({ state, savedAt: 1795000000 }, at), { text: 'Damaged: keeping the copy from T1795000000', tone: 'error' });
    assert.deepEqual(bannerFor({ state, savedAt: null }, at), { text: 'Damaged: no earlier copy to show', tone: 'error' });
  }
});

test('a newer export asks for a companion update, and a missing one for a logout or /reload', async () => {
  const { bannerFor } = await loadBanner();
  assert.deepEqual(bannerFor({ state: 'newer', savedAt: 1795000000 }, at), { text: 'Made by a newer addon: update the companion', tone: 'warn' });
  assert.deepEqual(bannerFor({ state: 'missing', savedAt: null }, at), { text: 'Log out or /reload once with the new addon', tone: 'warn' });
});

test('no banner before anything has been read, for an ok export with no time, or for a state it does not know', async () => {
  const { bannerFor } = await loadBanner();
  for (const view of [null, undefined, { state: 'ok', savedAt: null }, { state: 'ok' }, { state: 'toString', savedAt: 1 }]) {
    assert.equal(bannerFor(view, at), null, JSON.stringify(view));
  }
});

test('the save time reads as HH:MM on the PC\'s own clock', async () => {
  const { localTime } = await loadBanner();
  process.env.TZ = 'UTC';
  assert.equal(localTime(1795010700), '14:05'); // 2026-11-18 14:05 UTC
  assert.equal(localTime(1794992820), '09:07');
  process.env.TZ = 'Asia/Kolkata';
  assert.equal(localTime(1795010700), '19:35'); // UTC+05:30
});

test('a save time past any date reads as no time, never "NaN:NaN"', async () => {
  // Slice 2's open finding (Codex pass 3 there): JavaScript dates end at 8,640,000,000,000 s.
  const { bannerFor, localTime } = await loadBanner();
  for (const savedAt of [8640000000001, -8640000000001, Number.MAX_SAFE_INTEGER]) {
    assert.equal(localTime(savedAt), null);
    assert.equal(bannerFor({ state: 'ok', savedAt }), null);
    assert.deepEqual(bannerFor({ state: 'torn', savedAt }), { text: 'Damaged: keeping the copy', tone: 'error' });
  }
});

test('a save that cannot be opened says so, and keeps its copy', async () => {
  const { bannerFor } = await loadBanner();
  assert.deepEqual(bannerFor({ state: 'unreadable', savedAt: 1795000000 }, at), { text: 'Cannot open the save: keeping the copy from T1795000000', tone: 'error' });
  assert.deepEqual(bannerFor({ state: 'unreadable', savedAt: null }, at), { text: 'Cannot open the save', tone: 'error' });
});

// What the page knows once its sim runs and a host has told it something.
const READY = { water: false, hosted: true, ready: true, failed: false };

test('the tank\'s banner tells the save\'s time as the PC\'s clock showed it, the same time as the status panel', async () => {
  const { tankView } = await loadBanner();
  const { panelText } = await import(path.resolve(__dirname, '..', '..', 'src', 'renderer', 'status-text.js'));
  process.env.TZ = 'UTC';
  const payload = { seq: 12, savedAt: 1795010820, clockOffset: 120 }; // the server's clock ran 2 minutes ahead of the PC's
  assert.deepEqual(tankView({ ...READY, state: 'ok', payload }), { waterOnly: false, banner: { text: 'As of 14:05', tone: 'info' } });
  assert.deepEqual(tankView({ ...READY, state: 'torn', payload }).banner, { text: 'Damaged: keeping the copy from 14:05', tone: 'error' });
  assert.deepEqual(tankView({ ...READY, state: null, payload }).banner, { text: 'As of 14:05', tone: 'info' }, 'the last good copy, before the save is read');
  const status = { state: 'ok', stale: false, copy: { account: 'KEEPER', ...payload }, save: { account: 'KEEPER', file: '' }, saves: [], wowFolder: '', settingsFile: '', wow: null, addon: null,
    screensaver: { displays: [], folder: '', outcome: null } };
  assert.equal(panelText(status).asOf, 'As of 14:05 (save 12)');
});

test('the page never calls a tank empty before it knows: only water until the sim runs and the save has been read', async () => {
  const { tankView } = await loadBanner();
  const payload = { seq: 12, savedAt: 1795010700, clockOffset: 0 };
  assert.deepEqual(tankView({ ...READY, state: null, payload: null }), { waterOnly: true, banner: null }, 'nothing read yet');
  assert.equal(tankView({ ...READY, ready: false, state: 'ok', payload }).waterOnly, true, 'the fish are still being made');
  assert.deepEqual(tankView({ ...READY, state: 'missing', payload: null }),
    { waterOnly: false, banner: { text: 'Log out or /reload once with the new addon', tone: 'warn' } }, 'read, and there is no tank');
  assert.deepEqual(tankView({ ...READY, hosted: false, state: null, payload: null }), { waterOnly: false, banner: null }, 'a page with no host');
});

test('a save that did not read, with no copy to show, gives water and its notice, and nothing about an empty tank', async () => {
  const { tankView } = await loadBanner();
  const empty = { seq: 1, savedAt: 1795010700, clockOffset: 0, residents: [] };
  for (const [state, text, tone] of [['torn', 'Damaged: no earlier copy to show', 'error'], ['checksum', 'Damaged: no earlier copy to show', 'error'],
    ['corrupt', 'Damaged: no earlier copy to show', 'error'], ['unreadable', 'Cannot open the save', 'error'],
    ['newer', 'Made by a newer addon: update the companion', 'warn']]) {
    assert.deepEqual(tankView({ ...READY, state, payload: null }), { waterOnly: true, banner: { text, tone } }, state);
    assert.equal(tankView({ ...READY, state, payload: empty }).waterOnly, false, `${state}, and the copy on show is of an empty tank`);
  }
  assert.equal(tankView({ ...READY, state: 'ok', payload: empty }).waterOnly, false, 'a save of an empty tank');
});

test('a page whose sim could not start says so over its water, and a water-only page shows nothing else', async () => {
  const { tankView } = await loadBanner();
  const payload = { seq: 12, savedAt: 1795010700, clockOffset: 0 };
  assert.deepEqual(tankView({ ...READY, ready: false, failed: true, state: 'ok', payload }),
    { waterOnly: true, banner: { text: 'The tank could not start', tone: 'error' } });
  assert.deepEqual(tankView({ ...READY, water: true, state: 'torn', payload }), { waterOnly: true, banner: null });
  assert.deepEqual(tankView({ ...READY, water: true, failed: true, state: null, payload: null }), { waterOnly: true, banner: null });
});
