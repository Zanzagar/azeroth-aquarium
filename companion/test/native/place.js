// Run under real Node-API with simulated handles. The fixture records
// every attempted move and disposition separately on stderr.
'use strict';
const assert = require('node:assert/strict');
const place = require(process.argv[2]);
assert.equal(typeof place, 'function');
const scr = 'C:\\Links\\Tank\\Azeroth Aquarium.scr';
const mark = n => [12n, 8589934593n + n, 1700000000000000000n + n * 100n, 4294967326n + n, 1700000000100000000n + n * 100n, 1700000000200000000n];
const folder = mark(0n).slice(0, 3);
const held = [...folder, ...mark(1n).slice(0, 3)], fresh = mark(4n), old = mark(2n);
let checked = 0;
function check(expect, args, fault = '') {
  process.env.PLACEMENT_FAULT = fault;
  assert.equal(place(...args), expect, [fault, ...args].join(' ').slice(0, 180));
  checked++;
}
const moved = 1700000000200000200n;
const publish = ['publish', scr, ...held, ...fresh];
const discard = ['discard', scr, ...held, ...old, ...fresh];
if (process.argv[3] === 'moved-stage') {
  check(false, publish, 'other-folder');
  check(false, ['finish', scr, ...held], 'other-folder');
  return;
}
if (process.argv[3] === 'retarget') {
  check(moved, ['reserve', scr, ...held, ...old], 'retarget');
  check(moved, publish, 'retarget');
  return;
}
if (process.argv[3] === 'mapped') {
  process.env.PLACEMENT_FAULT = 'mapped';
  console.log(place('clean', scr, ...held, ...fresh), place('retire', scr, ...held, ...fresh, ...old));
  return;
}
check(true, ['ready', scr, ...folder]);
check(false, ['ready', scr]);
check(false, ['ready', scr, ...folder], 'other-folder');
check(moved, ['reserve', scr, ...held, ...old]);
check(moved, publish);
check(false, ['withdraw', scr, ...held, ...fresh], 'published');
check(false, ['withdraw', scr, ...held, ...fresh, ...fresh], 'published');
check(moved, ['withdraw', scr, ...held, ...fresh, ...old], 'published');
check(moved, ['reinstate', scr, ...held, ...old]);
check(true, discard, 'published');
check(true, ['retire', scr, ...held, ...fresh, ...old]);
check(true, ['clean', scr, ...held, ...fresh]);
check(true, ['finish', scr, ...held]);
check(false, publish, 'occupied');
check(false, publish, 'close');
check(false, publish, 'change');
check(false, publish, 'after-move');
check(false, publish, 'pending-open');
check(false, publish, 'pending-move');
check(false, ['clean', scr, ...held, ...fresh], 'unsupported');
for (const fault of ['parent', 'stage', 'link', 'dir', 'missing', 'no-stage', 'volume', 'refs', 'pipe', 'query', 'third']) {
  check(false, publish, fault);
}
for (let i = 2; i < discard.length; i++) {
  const args = discard.slice();
  args[i] += [4, 7, 10, 12, 13, 16, 18, 19].includes(i) ? 100n : 1n;
  check(false, args, 'published');
}
for (const [i, value] of [
  [0, 'remove'], [0, 'publish\0'], [0, null], [1, scr + '.exe'], [1, scr + '\0'],
  [1, scr.slice(3)], [1, 'C:\\Links\\Tank\\..\\Tank\\Azeroth Aquarium.scr'], [1, 'x'.repeat(32768)],
  [2, 12], [2, 12n + (1n << 64n)], [3, -1n], [4, held[2] + 1n], [7, held[5] + 1n], [10, fresh[2] + 1n], [12, fresh[4] + 1n], [13, fresh[5] + 1n],
]) {
  const args = publish.slice();
  args[i] = value;
  check(false, args);
}
check(false, [...discard, 0n], 'published');
check(false, discard.slice(0, -1), 'published');
check(false, discard.slice(0, 14), 'published');
check(false, [...publish, ...old]);
check(false, ['finish', scr, ...held, ...old]);
check(false, ['ready', scr, ...held]);
// Invalid spellings must be rejected before attempting a Windows lookup.
for (const file of [
  scr.toLowerCase(), scr + '.exe', scr + '\0', scr + ':other', scr.slice(3),
  '1' + scr.slice(1), scr.replace('Tank', 'Tank.'), scr.replace('Tank', 'Tank '),
  scr.replace('Tank', 'Tank\\..\\Tank'), scr.replace('Tank', 'Tank\\\\Tank'),
  scr.replace('Tank', 'Tank/dir'), scr.replace('Tank', 'Tank:dir'),
  scr.replace('Tank', 'x'.repeat(218)),
]) check(false, ['ready', file, ...folder], 'no-open');
console.log(checked);
