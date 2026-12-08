'use strict';
// Which native Lua 5.1 the sim's comparisons run (helpers/lua51.js): $LUA51 when that path exists, else the repo's
// tools/lua51/bin/lua, else none, and then those tests skip, naming both places. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { findLua51 } = require('./helpers/lua51.js');

const REPO = '/repo';
const REPO_LUA = '/repo/tools/lua51/bin/lua';
const find = (env, present) => findLua51({ env, repo: REPO, exists: (p) => present.includes(p) });

test('$LUA51 wins when it exists', () => {
  assert.deepEqual(find({ LUA51: '/opt/lua51' }, ['/opt/lua51', REPO_LUA]), { lua: '/opt/lua51', tried: ['/opt/lua51', REPO_LUA] });
});

test('a $LUA51 that does not exist falls back to the repo\'s Lua', () => {
  assert.equal(find({ LUA51: '/opt/missing' }, [REPO_LUA]).lua, REPO_LUA);
});

test('with no $LUA51, the repo\'s Lua', () => {
  assert.deepEqual(find({}, [REPO_LUA]), { lua: REPO_LUA, tried: [REPO_LUA] });
});

test('with neither, no Lua, and the skip message can name every place tried', () => {
  assert.deepEqual(find({ LUA51: '/opt/missing' }, []), { lua: null, tried: ['/opt/missing', REPO_LUA] });
  assert.deepEqual(find({}, []), { lua: null, tried: [REPO_LUA] });
});
