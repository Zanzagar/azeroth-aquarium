'use strict';
// The native PUC Lua 5.1 that test/renderer/sim.test.js compares the page's Lua against: $LUA51 when that path exists,
// else the repo's ../tools/lua51/bin/lua (make companion-test passes LUA51 from the Makefile's LUA, so a worktree,
// which lacks the gitignored tools/lua51, still runs the comparison). null when neither exists.

const path = require('node:path');

// findLua51({ env, repo, exists }) -> { lua, tried }: lua is the binary to run, or null; tried lists the paths looked at.
function findLua51({ env, repo, exists }) {
  const tried = [];
  if (env.LUA51) tried.push(path.resolve(env.LUA51));
  tried.push(path.join(repo, 'tools', 'lua51', 'bin', 'lua'));
  return { lua: tried.find((p) => exists(p)) || null, tried };
}

module.exports = { findLua51 };
