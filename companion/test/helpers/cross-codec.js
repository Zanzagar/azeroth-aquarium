'use strict';
// Whether test/cross-codec.test.js runs, skips or fails. It may skip only while the addon's codec is absent (this
// branch before W1's Core/Codec.lua merges). Once the codec exists the check must run: a missing Lua 5.1 then fails,
// so the merge gate cannot pass on a skip (Codex review pass 1).

// crossCodecPlan({ codec, lua, exists }) -> { skip, fail }: skip is the skip message or false; fail is the failure
// message or false. exists(path) says whether a path exists (fs.existsSync in the test).
function crossCodecPlan({ codec, lua, exists }) {
  const luaThere = exists(lua);
  if (!exists(codec)) {
    const missing = [`the addon's codec ${codec}`];
    if (!luaThere) missing.push(`a Lua 5.1 binary at ${lua}`);
    return { skip: `cross-codec check SKIPPED, missing ${missing.join(' and ')}`, fail: false };
  }
  if (!luaThere) {
    return {
      skip: false,
      fail: `${codec} exists, so the cross-codec check must run, but there is no Lua 5.1 binary at ${lua}: `
        + 'set LUA51 to its absolute path (make LUA=<absolute path to lua> companion-test)',
    };
  }
  return { skip: false, fail: false };
}

module.exports = { crossCodecPlan };
