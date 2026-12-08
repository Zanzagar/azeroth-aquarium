'use strict';
// Cross-codec check: the addon's real encoder (W1's AzerothAquarium/Core/Codec.lua, run by test/drivers/aaq1-encode.lua)
// against this reader, on asap-plan.md Appendix B's golden vectors. The Lua 5.1 binary is $LUA51 when set, else
// ../tools/lua51/bin/lua (make companion-test passes LUA51 from the Makefile's LUA); a path that does not exist counts as
// absent. While the codec is absent, every test here skips, naming what is missing. Once the codec exists the check
// must run: a missing Lua or a driver error fails the tests, never skips them (helpers/cross-codec.js). Paths are
// resolved from this file, not from the working directory. Evidence when it runs: WSL-verified agreement with the
// addon's real encoder on this box; the client's own bytes are proved only by the owner's capture (P36).
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { decode } = require('../src/shared/aaq1.js');
const { VECTORS } = require('./helpers/golden.js');
const { clientFile } = require('./helpers/frame.js');
const { crossCodecPlan } = require('./helpers/cross-codec.js');

const REPO = path.resolve(__dirname, '..', '..');
const CODEC = path.join(REPO, 'AzerothAquarium', 'Core', 'Codec.lua');
const LUA = process.env.LUA51 ? path.resolve(process.env.LUA51) : path.join(REPO, 'tools', 'lua51', 'bin', 'lua');
const DRIVER = path.join(__dirname, 'drivers', 'aaq1-encode.lua');

const { skip, fail } = crossCodecPlan({ codec: CODEC, lua: LUA, exists: fs.existsSync });
if (skip) process.stderr.write(`\n*** ${skip} ***\n\n`);

let frames;
function framesFromAddon() {
  if (fail) assert.fail(fail);
  if (!frames) {
    const r = spawnSync(LUA, [DRIVER, REPO], { encoding: 'utf8' });
    assert.equal(r.status, 0, `the Lua driver failed: ${r.error ? r.error.message : r.stderr}`);
    frames = new Map(r.stdout.trim().split(/\r?\n/).map((line) => line.split('\t')));
  }
  return frames;
}

for (const g of VECTORS) {
  const id = g.name.slice(0, 2);
  test(`the addon's encoder writes ${g.name} byte for byte`, { skip }, () => {
    assert.equal(framesFromAddon().get(id), g.line);
  });
  test(`the reader decodes the addon's own ${g.name} to its exact payload`, { skip }, () => {
    const decoded = decode(clientFile(framesFromAddon().get(id)));
    assert.deepEqual(decoded, { status: 'ok', version: 1, payload: g.payload, reason: null });
  });
}
