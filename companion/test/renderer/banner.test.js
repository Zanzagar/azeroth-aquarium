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
