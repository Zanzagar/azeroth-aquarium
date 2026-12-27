'use strict';
// Which native Lua 5.1 the sim's comparisons run (helpers/lua51.js): $LUA51 when that path exists, else the repo's
// tools/lua51/bin/lua, else none, and then those tests skip, naming both places. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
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

test('make companion-test gives the tests the Lua of its own checkout, or the one it is told, seen from there; the paths may have spaces', (t) => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq a checkout-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const at = (...names) => path.join(root, ...names);
  for (const folder of ['bin', 'companion', 'tools/lua51/bin']) fs.mkdirSync(at(folder), { recursive: true });
  fs.copyFileSync(path.resolve(__dirname, '..', '..', 'Makefile'), at('Makefile'));
  fs.writeFileSync(at('tools', 'lua51', 'bin', 'lua'), '');
  // Each npm step says where it runs and which Lua it was given.
  fs.writeFileSync(at('bin', 'npm'), '#!/bin/sh\nprintf \'%s|%s|%s\\n\' "$1" "$PWD" "$LUA51"\n', { mode: 0o755 });
  const { MAKEFLAGS, MFLAGS, MAKELEVEL, LUA51, ...env } = process.env; // of the make that may be running this very test
  for (const [told, lua] of [[[], at('tools', 'lua51', 'bin', 'lua')], [['LUA=/opt/lua'], '/opt/lua'], [['LUA=/opt/my lua/lua'], '/opt/my lua/lua'], [['LUA=other/lua'], at('other/lua')],
    [['LUA=../my own/lua /5.1'], at('../my own/lua /5.1')], [['LUA='], '']]) {
    const { status, stdout, stderr } = spawnSync('make', ['-s', ...told, 'companion-test'], { cwd: root, encoding: 'utf8', env: { ...env, PATH: `${at('bin')}:${env.PATH}` } });
    const [ci, tests, ...more] = stdout.trim().split('\n').map((line) => line.split('|'));
    assert.deepEqual([status, ci, tests.slice(0, 2), tests[2] && path.resolve(tests[2]), more], [0, ['ci', at('companion'), ''], ['test', at('companion')], lua, []], `${told}: ${stderr}`);
  }
});
