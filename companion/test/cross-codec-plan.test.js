'use strict';
// When the cross-codec check runs, skips or fails (helpers/cross-codec.js). It may skip only while the addon's codec is
// absent (this branch before W1 merges). Once the codec exists it must run, so a missing Lua 5.1 fails rather than
// skips, and the merge gate cannot pass vacuously (Codex review pass 1). Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { crossCodecPlan } = require('./helpers/cross-codec.js');

const CODEC = '/repo/AzerothAquarium/Core/Codec.lua';
const LUA = '/repo/tools/lua51/bin/lua';
const plan = (present) => crossCodecPlan({ codec: CODEC, lua: LUA, exists: (p) => present.includes(p) });

test('with no codec yet, the check skips, naming the codec', () => {
  const p = plan([LUA]);
  assert.equal(p.fail, false);
  assert.match(p.skip, /SKIPPED/);
  assert.ok(p.skip.includes(CODEC), p.skip);
  assert.ok(!p.skip.includes(LUA), p.skip);
});

test('with neither codec nor Lua, the check skips, naming both', () => {
  const p = plan([]);
  assert.equal(p.fail, false);
  assert.ok(p.skip.includes(CODEC) && p.skip.includes(LUA), p.skip);
});

test('once the codec exists, a missing Lua fails the check instead of skipping it, and says how to fix it', () => {
  const p = plan([CODEC]);
  assert.equal(p.skip, false);
  assert.ok(p.fail.includes(LUA), p.fail);
  assert.match(p.fail, /LUA51/);
});

test('with the codec and Lua both there, the check runs', () => {
  assert.deepEqual(plan([CODEC, LUA]), { skip: false, fail: false });
});
