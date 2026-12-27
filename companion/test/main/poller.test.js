'use strict';
// The save poller (src/main/poller.js) against asap-plan.md section 3.2 and companion-data-channel.md section 7: look at
// the file's size and time every 2 s (K404); after a change wait for 1.5 s of quiet (K402), read it whole once, decode
// it and apply the snapshot rules; after a torn or checksum result try again every 1 s, up to 5 times; keep the last
// good snapshot whatever happens. Evidence: WSL-verified with fake time and an in-memory file. How the real client
// writes the file (its burst, its replace) is client-verified only by the owner's saves.
const test = require('node:test');
const assert = require('node:assert/strict');
const { createPoller } = require('../../src/main/poller.js');
const { createTime } = require('../helpers/fake-time.js');
const { createSaveFile } = require('../helpers/fake-save.js');
const { frame, clientFile } = require('../helpers/frame.js');
const { G2 } = require('../helpers/golden.js');

const FILE = 'C:\\WoW\\_forever_\\WTF\\Account\\KEEPER\\SavedVariables\\AzerothAquarium.lua';
const SAVE = { account: 'KEEPER', file: FILE };
const OTHER = { account: 'SECOND', file: 'C:\\WoW\\_forever_\\WTF\\Account\\SECOND\\SavedVariables\\AzerothAquarium.lua' };

// A client-shaped save holding this payload.
const fileOf = (payload) => clientFile(frame(JSON.stringify(payload)));
const payloadOf = (seq, savedAt, extra = {}) => ({ ...G2.payload, seq, savedAt, ...extra });

// With two, the other account has a save file of its own, second.
function setUp({ copy = null, save = SAVE, two = false, onSnapshot } = {}) {
  const time = createTime(1000000);
  const file = createSaveFile(FILE, time.clock);
  const second = createSaveFile(OTHER.file, time.clock);
  const of = (p) => (p === FILE ? file : second).fs;
  const snapshots = [];
  const states = [];
  const kept = [];
  const copies = { failing: false, tried: [], async save(c) { copies.tried.push(c); if (copies.failing) throw new Error('disk full'); kept.push(c); } };
  const warnings = [];
  const listener = { fails: false };
  const told = (list, what) => { if (listener.fails) throw new Error('the page is gone'); list.push(what); };
  const poller = createPoller({
    fs: two ? { stat: (p) => of(p).stat(p), readFile: (p) => of(p).readFile(p) } : file.fs,
    clock: time.clock,
    timers: time.timers,
    copies,
    copy,
    onSnapshot: onSnapshot ?? ((payload) => told(snapshots, payload)),
    onStatus: (view) => told(states, view),
    warn: (text) => warnings.push(text),
  });
  const start = () => poller.watch(save);
  return { time, file, second, snapshots, states, kept, copies, listener, warnings, poller, start, state: () => states.at(-1).state };
}

test('a save is read once it has been quiet for 1.5 s, not a moment before', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1499);
  assert.equal(t.file.reads(), 0);
  assert.deepEqual(t.snapshots, []);
  await t.time.advance(1);
  assert.equal(t.file.reads(), 1);
  assert.deepEqual(t.snapshots, [G2.payload]);
  assert.equal(t.state(), 'ok');
});

test('it looks every 2 s, and never reads a file again that has not changed', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  const before = t.file.stats();
  await t.time.advance(1999);
  assert.equal(t.file.stats(), before);
  await t.time.advance(1);
  assert.equal(t.file.stats(), before + 1);
  await t.time.advance(18000);
  assert.equal(t.file.stats(), before + 10);
  assert.equal(t.file.reads(), 1);
  assert.equal(t.snapshots.length, 1);
});

test('a new save is seen at the next look, read after its own 1.5 s of quiet, and shown', async () => {
  const t = setUp();
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  await t.time.advance(1500); // read; the next look is 2 s away
  t.file.write(fileOf(payloadOf(8, 1795000100)));
  await t.time.advance(2000 + 1499);
  assert.equal(t.file.reads(), 1);
  await t.time.advance(1);
  assert.equal(t.file.reads(), 2);
  assert.deepEqual(t.snapshots.map((p) => p.seq), [7, 8]);
});

test('a file still being written is not read: each change starts the 1.5 s again', async () => {
  const t = setUp();
  const whole = fileOf(G2.payload);
  t.file.write(whole.slice(0, 40));
  t.start();
  for (const cut of [60, 80, 100]) {
    await t.time.advance(1000);
    t.file.write(whole.slice(0, cut));
    await t.time.advance(500);
  }
  t.file.write(whole);
  await t.time.advance(1499);
  assert.equal(t.file.reads(), 0);
  await t.time.advance(1500 + 1);
  assert.equal(t.file.reads(), 1);
  assert.equal(t.state(), 'ok');
});

test('a save that changes while it is being read waits for its own 1.5 s, and what was read is not used', async () => {
  const t = setUp();
  t.file.write('\r\nAzerothAquariumDB = {\r\n'); // the client has only begun: read now, it would say there is no export
  t.start();
  const release = t.file.hold();
  await t.time.advance(1500);
  t.file.write(fileOf(payloadOf(8, 1795000100)));
  release();
  await t.time.advance(1499);
  assert.deepEqual([t.snapshots, t.states.map((s) => s.state)], [[], [null]]);
  await t.time.advance(1);
  assert.deepEqual([t.snapshots.map((p) => p.seq), t.state(), t.file.reads()], [[8], 'ok', 2]);
});

test('a new size alone is a change, and so is a new time alone, even an earlier one', async () => {
  const t = setUp();
  t.file.write(fileOf(payloadOf(7, 1795000000)), 5000);
  t.start();
  await t.time.advance(1500);
  t.file.write(fileOf(payloadOf(8, 1795000100, { addon: 'a longer version name' })), 5000); // same time, longer
  await t.time.advance(3500);
  t.file.write(fileOf(payloadOf(9, 1795000200, { addon: 'a longer version name' })), 4000); // same length, earlier time
  await t.time.advance(3500);
  assert.deepEqual(t.snapshots.map((p) => p.seq), [7, 8, 9]);
});

const CUT = fileOf(payloadOf(8, 1795000100)).slice(0, -40); // torn: the export line has no end
const NO_EXPORT = '\r\nAzerothAquariumDB = {\r\n}\r\n';
const FLIPPED = clientFile(G2.line.replace(/!66d8390a$/, '!66d8390b')); // the checksum names other bytes

test('a torn save is tried again every 1 s, 5 times, and only then reads as damaged; the last good copy stays', async () => {
  for (const [state, text] of [['torn', CUT], ['checksum', FLIPPED]]) {
    const t = setUp();
    t.file.write(fileOf(payloadOf(7, 1795000000)));
    t.start();
    await t.time.advance(1500);
    t.file.write(text);
    await t.time.advance(3500); // the next look, its quiet wait, and the first read of the damaged save
    assert.equal(t.file.reads(), 2, state);
    for (let retry = 1; retry <= 5; retry += 1) {
      assert.equal(t.state(), 'ok', `${state}: still hoping before retry ${retry}`);
      await t.time.advance(999);
      assert.equal(t.file.reads(), 1 + retry, `${state}: retry ${retry} came early`);
      await t.time.advance(1);
      assert.equal(t.file.reads(), 2 + retry, `${state}: retry ${retry}`);
    }
    assert.equal(t.state(), state);
    assert.deepEqual(t.snapshots.map((p) => p.seq), [7], `${state}: the last good copy stays`);
    assert.equal(t.poller.view().copy.payload.seq, 7);
    await t.time.advance(20000);
    assert.equal(t.file.reads(), 7, `${state}: no sixth retry until the file changes`);
  }
});

test('a damaged save that changes gets its 1.5 s and its five retries again', async () => {
  const t = setUp();
  t.file.write(CUT);
  t.start();
  await t.time.advance(1500 + 5000 + 500); // read, retried five times, and said to be damaged
  assert.equal(t.file.reads(), 6);
  t.file.write(`${CUT.slice(0, -4)}`);
  await t.time.advance(2000 + 1500 + 5000);
  assert.equal(t.file.reads(), 12);
});

test('a save that was only half written is shown by a retry, and never called damaged', async () => {
  const t = setUp();
  t.file.write(CUT);
  t.start();
  await t.time.advance(1500 + 1000); // the first read and one retry, both torn
  assert.equal(t.file.reads(), 2);
  t.file.writeUnseen(fileOf(payloadOf(8, 1795000100)));
  await t.time.advance(1000);
  assert.deepEqual(t.snapshots.map((p) => p.seq), [8]);
  assert.ok(!t.states.some((s) => s.state === 'torn'), 'damaged was shown while a retry could still succeed');
});

test('a corrupt, newer or missing export reads once and says so at once: the same bytes cannot read better', async () => {
  const bad = clientFile(frame('{"v":1}'));
  const newer = clientFile(G2.line.replace('!AAQ:1!', '!AAQ:2!'));
  for (const [state, text] of [['corrupt', bad], ['newer', newer], ['missing', NO_EXPORT]]) {
    const t = setUp();
    t.file.write(text);
    t.start();
    await t.time.advance(1500);
    assert.equal(t.state(), state);
    await t.time.advance(20000);
    assert.equal(t.file.reads(), 1, state);
    assert.deepEqual(t.snapshots, [], state);
  }
});

test('the snapshot rules decide: the same seq changes nothing, a reset starts again, an older save is ignored', async () => {
  const t = setUp();
  const save = async (payload) => { t.file.write(fileOf(payload)); await t.time.advance(3500); };
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  await t.time.advance(1500);
  await save(payloadOf(7, 1795000000, { addon: 'the same save, another file time' }));
  assert.deepEqual(t.snapshots.map((p) => p.seq), [7]);
  assert.equal(t.states.at(-1).stale, false);
  await save(payloadOf(3, 1795000500)); // a lower seq saved later: a wiped or reinstalled WTF folder
  assert.deepEqual(t.snapshots.map((p) => p.seq), [7, 3]);
  await save(payloadOf(2, 1795000400)); // lower and older: a backup put back
  assert.deepEqual(t.snapshots.map((p) => p.seq), [7, 3]);
  assert.equal(t.state(), 'ok');
  assert.equal(t.states.at(-1).stale, true, 'the panel can say that the save is older than the copy shown');
  assert.equal(t.poller.view().copy.payload.seq, 3);
  await save(payloadOf(4, 1795000600));
  assert.equal(t.states.at(-1).stale, false);
});

test('every accepted snapshot is kept as the last good copy, with its account; a damaged or ignored one is not', async () => {
  const t = setUp();
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  await t.time.advance(1500);
  t.file.write(CUT);
  await t.time.advance(20000);
  t.file.write(fileOf(payloadOf(6, 1794999999)));
  await t.time.advance(3500);
  assert.deepEqual(t.kept, [{ account: 'KEEPER', payload: payloadOf(7, 1795000000) }]);
});

test('a copy that could not be kept is tried again at the next look, and the tank shows it meanwhile', async () => {
  const t = setUp();
  t.copies.failing = true;
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500 + 4000);
  assert.deepEqual(t.snapshots, [G2.payload]);
  assert.deepEqual(t.kept, []);
  t.copies.failing = false;
  await t.time.advance(2000);
  assert.deepEqual(t.kept, [{ account: 'KEEPER', payload: G2.payload }]);
  await t.time.advance(20000);
  assert.equal(t.kept.length, 1);
});

test('the last good copy from an earlier run is there at once, and an unchanged save does not show it twice', async () => {
  const copy = { account: 'KEEPER', payload: payloadOf(7, 1795000000) };
  const t = setUp({ copy });
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  assert.deepEqual(t.poller.view().copy, copy);
  t.start();
  await t.time.advance(1500);
  assert.equal(t.state(), 'ok');
  assert.deepEqual(t.snapshots, [], 'the same seq is not a new snapshot');
  assert.deepEqual(t.kept, []);
});

test('a torn save keeps the copy from an earlier run too', async () => {
  const copy = { account: 'KEEPER', payload: payloadOf(7, 1795000000) };
  const t = setUp({ copy });
  t.file.write(CUT);
  t.start();
  await t.time.advance(1500 + 5000);
  assert.equal(t.state(), 'torn');
  assert.deepEqual(t.poller.view().copy, copy);
});

test('no save file yet reads as missing after the same quiet wait, and the file is found when it appears', async () => {
  const t = setUp();
  t.start();
  await t.time.advance(1499);
  assert.ok(!t.states.some((s) => s.state === 'missing'), 'a file being replaced may be gone for a moment');
  await t.time.advance(1);
  assert.equal(t.state(), 'missing');
  assert.equal(t.file.reads(), 0);
  await t.time.advance(60000);
  t.file.write(fileOf(G2.payload));
  await t.time.advance(3500);
  assert.equal(t.state(), 'ok');
  assert.deepEqual(t.snapshots, [G2.payload]);
});

test('a save that goes away keeps the last good copy and says missing', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  t.file.remove();
  await t.time.advance(3500);
  assert.equal(t.state(), 'missing');
  assert.deepEqual(t.poller.view().copy.payload, G2.payload);
  assert.deepEqual(t.snapshots, [G2.payload], 'nothing blanks the tank');
});

test('a save that cannot be opened is tried like a torn one, then at every look, until it opens', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.file.failReads('EBUSY');
  t.start();
  await t.time.advance(1500 + 4999);
  assert.ok(!t.states.some((s) => s.state === 'unreadable'));
  await t.time.advance(1);
  assert.equal(t.state(), 'unreadable');
  assert.equal(t.file.reads(), 6);
  await t.time.advance(2000);
  assert.equal(t.file.reads(), 7);
  t.file.failReads(null);
  await t.time.advance(2000);
  assert.equal(t.state(), 'ok');
  assert.deepEqual(t.snapshots, [G2.payload]);
});

test('a save whose time and size cannot be read is unreadable, not missing', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.file.failStats('EPERM');
  t.file.failReads('EPERM');
  t.start();
  await t.time.advance(20000);
  assert.equal(t.state(), 'unreadable');
  t.file.failStats(null);
  t.file.failReads(null);
  await t.time.advance(3500);
  assert.equal(t.state(), 'ok');
});

test('another account\'s tank stays on show until the new save has been read, and its seq decides nothing', async () => {
  const t = setUp({ two: true });
  t.file.write(fileOf(payloadOf(500, 1795000000)));
  t.start();
  await t.time.advance(1500);
  t.snapshots.length = 0;
  t.second.write(fileOf(payloadOf(3, 1794000000)));
  t.poller.watch(OTHER);
  assert.equal(t.state(), null, 'nothing is claimed about the new save before it is read');
  await t.time.advance(1499);
  assert.deepEqual(t.snapshots, [], 'the tank on show is not taken down');
  assert.deepEqual(t.poller.view().copy, { account: 'KEEPER', payload: payloadOf(500, 1795000000) });
  await t.time.advance(1);
  assert.deepEqual(t.snapshots.map((p) => p.seq), [3], 'a lower, older seq from another account still counts');
  assert.deepEqual(t.poller.view(), { save: OTHER, state: 'ok', stale: false, copy: { account: 'SECOND', payload: payloadOf(3, 1794000000) }, backupPending: false });
});

test('the same seq and time in two accounts are two saves: the other account\'s fish are shown and kept', async () => {
  const other = payloadOf(7, 1795000000, { residents: G2.payload.residents.slice(0, 1) });
  const t = setUp({ two: true });
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  await t.time.advance(1500);
  t.second.write(fileOf(other));
  t.poller.watch(OTHER);
  await t.time.advance(1500);
  assert.deepEqual([t.snapshots.at(-1), t.kept.at(-1)], [other, { account: 'SECOND', payload: other }]);
});

test('an account whose folder is spelled in other letters, large or small, is the same one: an older save there is older', async () => {
  const copy = { account: 'keeper', payload: payloadOf(7, 1795000007) };
  const t = setUp({ copy });
  t.file.write(fileOf(payloadOf(6, 1795000006)));
  t.start();
  await t.time.advance(1500);
  assert.deepEqual([t.poller.view(), t.snapshots, t.kept], [{ save: SAVE, state: 'ok', stale: true, copy, backupPending: false }, [], []]);
});

test('another account\'s save that does not read keeps the tank on show and stores nothing; a later good one replaces it', async () => {
  const copy = { account: 'KEEPER', payload: payloadOf(500, 1795000000) };
  const good = payloadOf(3, 1794000000);
  for (const [state, text, readError] of [['torn', CUT], ['missing', NO_EXPORT], ['missing', null], ['unreadable', fileOf(good), 'EBUSY']]) {
    const t = setUp({ two: true, copy });
    if (text) t.second.write(text);
    t.second.failReads(readError);
    t.poller.watch(OTHER);
    await t.time.advance(1500 + 5000);
    assert.deepEqual(t.poller.view(), { save: OTHER, state, stale: false, copy, backupPending: false });
    assert.deepEqual([t.snapshots, t.kept], [[], []], state);
    t.second.failReads(null);
    t.second.write(fileOf(good));
    await t.time.advance(3500);
    assert.deepEqual([t.state(), t.snapshots, t.kept], ['ok', [good], [{ account: 'SECOND', payload: good }]], `after ${state}`);
  }
});

test('a copy that could not be kept is tried again after a switch too, until a newer one takes its place', async () => {
  const first = { account: 'KEEPER', payload: payloadOf(500, 1795000000) };
  const newer = { account: 'SECOND', payload: payloadOf(3, 1794000000) };
  // A busy save never settles, and the first copy may not wait for that.
  for (const [text, kept, readError = null] of [[CUT, first], [fileOf(newer.payload), first, 'EBUSY'], [fileOf(newer.payload), newer]]) {
    const t = setUp({ two: true });
    t.copies.failing = true;
    t.file.write(fileOf(first.payload));
    t.start();
    await t.time.advance(1500);
    t.copies.tried.length = 0;
    t.second.write(text);
    t.second.failReads(readError);
    t.poller.watch(OTHER);
    await t.time.advance(1500 + 5000);
    assert.deepEqual(t.copies.tried.at(-1), kept, 'tried since the switch too, though it cannot be kept yet');
    t.copies.failing = false;
    await t.time.advance(20000);
    assert.deepEqual(t.kept, [kept]);
  }
});

test('a backup that cannot be stored is said once, stays true through newer saves and other accounts, and is taken back once the newest is stored', async () => {
  const t = setUp({ two: true });
  const pending = () => t.states.map((s) => s.backupPending);
  t.copies.failing = true;
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  await t.time.advance(1500);
  assert.deepEqual([pending(), t.warnings], [[false, false, true], ['the last good copy could not be stored yet: disk full']], 'watched, read, not stored');
  await t.time.advance(20000);
  assert.deepEqual([t.copies.tried.length, pending().length, t.warnings.length], [11, 3, 1], 'tried at every look, and said once');
  t.file.write(fileOf(payloadOf(8, 1795000100)));
  await t.time.advance(3500);
  assert.deepEqual([t.poller.view().copy.payload.seq, pending().slice(3)], [8, [true]], 'a newer save on show does not store the older one');
  t.poller.watch(OTHER);
  await t.time.advance(20000);
  t.poller.watch(null);
  await t.time.advance(20000);
  assert.deepEqual([t.poller.view().backupPending, pending().includes(false, 3), t.warnings.length], [true, false, 1]);
  t.poller.watch(SAVE);
  await t.time.advance(3500);
  const before = pending().length;
  t.copies.failing = false;
  await t.time.advance(20000);
  assert.deepEqual([t.kept.map((c) => c.payload.seq), pending().slice(before), t.poller.view().backupPending, t.warnings.length], [[8], [false], false, 1]);
});

test('a backup that another copy of the app is in the way of is said when it is the second time in a row, and never takes back what was said', async () => {
  const busy = () => Promise.reject(Object.assign(new Error('another copy'), { busy: true }));
  const full = () => Promise.reject(new Error('disk full'));
  // What each look at the save meets, and whether Status says after it that the backup is still to be stored.
  for (const [meets, says] of [
    [[busy, null], [false, false]],
    [[busy, busy, null], [false, true, false]],
    [[busy, full, null], [false, true, false]],
    [[full, busy, busy, null], [true, true, true, false]],
  ]) {
    const t = setUp();
    const { save } = t.copies;
    t.file.write(fileOf(G2.payload));
    t.start();
    await t.time.advance(1499);
    for (const [at, meet] of meets.entries()) {
      t.copies.save = meet ?? save;
      await t.time.advance(at === 0 ? 1 : 2000);
      assert.equal(t.poller.view().backupPending, says[at], `${at + 1} of ${meets.length}`);
    }
    assert.deepEqual([t.kept.length, t.warnings.filter((text) => /could not be stored yet/.test(text)).length], [1, says.includes(true) ? 1 : 0]);
  }
});

test('a newer save is excused once too when another copy of the app is in the way', async () => {
  const t = setUp();
  const { save } = t.copies;
  const busy = async () => { throw Object.assign(new Error('another copy'), { busy: true }); };
  for (const seq of [7, 8]) {
    t.copies.save = busy;
    t.file.write(fileOf(payloadOf(seq, 1795000000 + seq)));
    if (seq === 7) t.start();
    await t.time.advance(seq === 7 ? 1500 : 3500);
    assert.deepEqual([t.poller.view().copy.payload.seq, t.poller.view().backupPending], [seq, false]);
    t.copies.save = save;
    await t.time.advance(2000);
    assert.equal(t.kept.at(-1).payload.seq, seq);
  }
  assert.equal(t.states.some((s) => s.backupPending), false);
});

test('a copy refused without a reason is still a copy that could not be stored: tried again, and the warning stays', async () => {
  const t = setUp();
  const { save } = t.copies;
  t.file.write(fileOf(G2.payload));
  t.start();
  // Refused so from the start, and after a refusal that gave its reason.
  for (const refuse of [() => Promise.reject(), () => Promise.reject(new Error('disk full')), () => Promise.reject()]) {
    t.copies.save = refuse;
    await t.time.advance(2000);
    assert.deepEqual([t.poller.view().backupPending, t.warnings.length, t.states.length], [true, 1, 3]);
  }
  t.copies.save = save;
  await t.time.advance(2000);
  assert.deepEqual([t.poller.view().backupPending, t.kept.length, t.states.length], [false, 1, 4]);
});

test('an attempt that ends when a newer copy is on show already says nothing: the newer one\'s own attempt does', async () => {
  for (const problem of [null, new Error('disk full')]) {
    const t = setUp({ two: true });
    t.copies.failing = true;
    t.file.write(fileOf(payloadOf(7, 1795000000)));
    t.start();
    await t.time.advance(1500);
    const attempts = [];
    t.copies.save = (copy) => new Promise((resolve, reject) => { attempts.push({ copy, resolve, reject }); });
    await t.time.advance(2000);
    t.second.write(fileOf(payloadOf(3, 1794000000)));
    t.poller.watch(OTHER);
    await t.time.advance(1500);
    assert.deepEqual(attempts.map((a) => a.copy.account), ['KEEPER', 'SECOND']);
    const said = () => [t.poller.view().backupPending, t.states.length, t.warnings.length];
    const before = said();
    if (problem) attempts[0].reject(problem);
    else attempts[0].resolve();
    await t.time.settle();
    assert.deepEqual([said(), before[0]], [before, true]);
    attempts[1].resolve();
    await t.time.settle();
    assert.equal(t.poller.view().backupPending, false);
  }
});

test('a page that cannot be told of a new save costs no backup, and Status can still say that there is none', async () => {
  for (const failing of [false, true]) {
    const t = setUp();
    t.copies.failing = failing;
    t.file.write(fileOf(G2.payload));
    t.start();
    t.listener.fails = true;
    await t.time.advance(1500);
    t.listener.fails = false;
    t.poller.watch(null);
    assert.deepEqual([t.copies.tried.length, t.kept.length, t.poller.view().backupPending], failing ? [2, 0, true] : [1, 1, false]); // watch() tries at once
  }
});

test('Status is told how the save reads now, also when the page could not be told of the tank', async () => {
  const t = setUp();
  t.start();
  await t.time.advance(4000);
  assert.equal(t.state(), 'missing');
  t.copies.save = async () => { t.listener.fails = false; throw new Error('disk full'); };
  t.file.write(fileOf(G2.payload));
  t.listener.fails = true;
  await t.time.advance(3500);
  assert.deepEqual(t.states.at(-1), { save: SAVE, state: 'ok', stale: false, copy: { account: 'KEEPER', payload: G2.payload }, backupPending: true });
});

test('Status is told of a new save although the tank could not be, whether the backup of it was stored or not', async () => {
  for (const failing of [false, true]) {
    const t = setUp({ onSnapshot: () => { throw new Error('the page is gone'); } });
    t.copies.failing = failing;
    t.start();
    await t.time.advance(4000);
    assert.equal(t.state(), 'missing');
    t.file.write(fileOf(G2.payload));
    await t.time.advance(3500);
    assert.deepEqual(t.states.at(-1), { save: SAVE, state: 'ok', stale: false, copy: { account: 'KEEPER', payload: G2.payload }, backupPending: failing });
    assert.ok(t.warnings.includes('a look at the save failed: the page is gone'));
  }
});

test('another save is watched from the start: nothing is said of it yet, and the first one\'s timer is gone', async () => {
  const copy = { account: 'KEEPER', payload: payloadOf(9, 1795000900) };
  const t = setUp({ copy });
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  await t.time.advance(1500);
  assert.deepEqual([t.state(), t.states.at(-1).stale], ['ok', true]);
  t.poller.watch(OTHER);
  assert.deepEqual(t.states.at(-1), { save: OTHER, state: null, stale: false, copy, backupPending: false });
  await t.time.settle();
  assert.equal(t.time.pending(), 1);
});

test('watching the same account again keeps its copy on screen', async () => {
  const t = setUp({ copy: { account: 'KEEPER', payload: G2.payload } });
  t.start();
  assert.deepEqual(t.snapshots, []);
  assert.deepEqual(t.poller.view().copy.payload, G2.payload);
});

test('a read still under way when another save is chosen is thrown away', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  const release = t.file.hold();
  await t.time.advance(1500);
  assert.equal(t.file.reads(), 1);
  t.poller.watch(OTHER);
  release();
  await t.time.advance(1499);
  assert.deepEqual(t.snapshots, []);
  assert.deepEqual(t.kept, []);
  assert.equal(t.state(), null);
  await t.time.advance(1);
  assert.equal(t.state(), 'missing', 'the new save has its own quiet wait');
  const before = t.file.log.length;
  await t.time.advance(10000);
  assert.ok(t.file.log.slice(before).every((l) => l.file === OTHER.file), 'the first save is no longer looked at');
  assert.equal(t.time.pending(), 1, 'one timer, not one per save');
});

test('a save that was read, but whose last check is under way when another is chosen, is thrown away too', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  const read = t.file.hold();
  await t.time.advance(1500);
  const checked = t.file.holdStats();
  read();
  await t.time.settle();
  assert.equal(t.file.log.at(-1).call, 'stat', 'the check after the read');
  t.poller.watch(OTHER);
  checked();
  await t.time.settle();
  assert.deepEqual([t.snapshots, t.state(), t.poller.view().copy], [[], null, null]);
});

test('with no save to watch, it says missing, keeps the last good copy and looks at nothing', async () => {
  const copy = { account: 'KEEPER', payload: G2.payload };
  const t = setUp({ copy, save: null });
  t.start();
  await t.time.advance(60000);
  assert.equal(t.state(), 'missing');
  assert.deepEqual(t.poller.view(), { save: null, state: 'missing', stale: false, copy, backupPending: false });
  assert.deepEqual(t.file.log, []);
  assert.equal(t.time.pending(), 0);
});

test('with no save to watch any more, a backup that could not be stored is tried again every 2 s by one timer, until it is stored', async () => {
  const t = setUp();
  t.copies.failing = true;
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  t.poller.watch(null);
  await t.time.settle();
  const [looks, tried] = [t.file.log.length, t.copies.tried.length];
  await t.time.advance(20000);
  assert.deepEqual([t.copies.tried.length - tried, t.file.log.length, t.time.pending(), t.poller.view().backupPending], [10, looks, 1, true]);
  t.copies.failing = false;
  await t.time.advance(2000);
  assert.deepEqual([t.kept, t.time.pending(), t.states.at(-1)], [[{ account: 'KEEPER', payload: G2.payload }], 0,
    { save: null, state: 'missing', stale: false, copy: { account: 'KEEPER', payload: G2.payload }, backupPending: false }]);
});

test('the next save to watch takes over from the retries without one: one timer again, and the backup is still stored', async () => {
  const t = setUp();
  t.copies.failing = true;
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  t.poller.watch(null);
  await t.time.advance(3000);
  t.poller.watch(OTHER);
  for (const wait of [0, 3000]) {
    await t.time.advance(wait);
    assert.equal(t.time.pending(), 1);
  }
  t.copies.failing = false;
  await t.time.advance(2000);
  assert.deepEqual([t.kept.length, t.time.pending(), t.poller.view().backupPending], [1, 1, false]);
});

test('an attempt still under way when the save goes is not made twice, and one that fails then is tried again', async () => {
  for (const fails of [false, true]) {
    const t = setUp();
    const { save } = t.copies;
    const attempts = [];
    t.copies.save = (copy) => new Promise((resolve, reject) => { attempts.push({ copy, resolve, reject }); });
    t.file.write(fileOf(G2.payload));
    t.start();
    await t.time.advance(1500);
    t.poller.watch(null);
    await t.time.advance(3000);
    assert.equal(attempts.length, 1);
    if (fails) attempts[0].reject(new Error('disk full')); else attempts[0].resolve();
    t.copies.save = save;
    await t.time.advance(2000);
    assert.deepEqual([t.kept.length, t.time.pending(), t.poller.view().backupPending], [fails ? 1 : 0, 0, false]);
  }
});

test('stop() tries a backup that is not stored yet once more, with a save to watch or without, and then never again', async () => {
  for (const [save, failing] of [[SAVE, false], [SAVE, true], [null, false], [null, true]]) {
    const t = setUp();
    t.copies.failing = true;
    t.file.write(fileOf(G2.payload));
    t.start();
    await t.time.advance(1500);
    if (!save) t.poller.watch(null);
    await t.time.settle();
    t.copies.failing = failing;
    const [tried, told] = [t.copies.tried.length, t.states.length];
    t.poller.stop();
    assert.equal(t.copies.tried.length, tried + 1, 'at once, because the app is on its way out');
    await t.time.advance(60000);
    assert.deepEqual([t.copies.tried.length, t.kept.length, t.time.pending(), t.states.length], [tried + 1, failing ? 0 : 1, 0, told]);
  }
});

test('a backup that another copy of the app was in the way of, on Quit too, is not lost without a word: the log says it', async () => {
  const t = setUp();
  t.copies.save = () => Promise.reject(Object.assign(new Error('another copy'), { busy: true }));
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  assert.deepEqual([t.poller.view().copy.payload, t.warnings], [G2.payload, []]);
  t.poller.stop();
  await t.time.settle();
  assert.deepEqual(t.warnings, ['the last good copy could not be stored yet: another copy']);
});

test('stop() between two looks leaves no timer', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  assert.equal(t.time.pending(), 1);
  t.poller.stop();
  assert.equal(t.time.pending(), 0);
});

test('stop() ends it: no timer, no look, and nothing from a read still under way', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  const release = t.file.hold();
  await t.time.advance(1500);
  t.poller.stop();
  release();
  const calls = t.file.log.length;
  await t.time.advance(60000);
  assert.equal(t.file.log.length, calls);
  assert.equal(t.time.pending(), 0);
  assert.deepEqual(t.snapshots, []);
});

test('after stop() a look still under way tries no backup of its own and tells nobody', async () => {
  const t = setUp();
  t.copies.failing = true;
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  const release = t.file.holdStats();
  await t.time.advance(2000);
  const before = [t.copies.tried.length + 1, t.states.length]; // the last try is stop()'s
  t.poller.stop();
  t.copies.failing = false;
  release();
  await t.time.settle();
  assert.deepEqual([t.copies.tried.length, t.states.length], before);
  assert.equal(t.poller.view().backupPending, true);
  t.poller.watch(SAVE);
  await t.time.advance(1500);
  assert.deepEqual([t.poller.view().backupPending, t.kept.length], [false, 1], 'the next watch does');
});

test('a listener that fails is reported, and the next save is still found', async () => {
  const t = setUp();
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  t.listener.fails = true;
  await t.time.advance(1500);
  assert.deepEqual(t.warnings, ['a look at the save failed: the page is gone']);
  t.listener.fails = false;
  t.file.write(fileOf(payloadOf(8, 1795000100)));
  await t.time.advance(3500);
  assert.deepEqual(t.snapshots.map((p) => p.seq), [8]);
  t.listener.fails = true;
  assert.throws(() => t.poller.watch(OTHER), /the page is gone/); // told at once that another save is watched
  t.listener.fails = false;
  await t.time.advance(1500);
  assert.deepEqual([t.poller.view().save, t.poller.view().state], [OTHER, 'missing'], 'and another account is watched all the same');
});

test('it only ever stats and reads the save, whole, by its path: no handle is kept and nothing is written', async () => {
  // The fake save's fs throws on any other call (test/helpers/fake-save.js).
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  t.file.write(CUT);
  await t.time.advance(20000);
  assert.deepEqual([...new Set(t.file.log.map((l) => l.call))].sort(), ['readFile', 'stat']);
  for (const { args } of t.file.log.filter((l) => l.call === 'readFile')) assert.deepEqual(args, [FILE]);
});

test('the view says which save is watched', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  t.start();
  await t.time.advance(1500);
  assert.deepEqual(t.states.at(-1), { save: SAVE, state: 'ok', stale: false, copy: { account: 'KEEPER', payload: G2.payload }, backupPending: false });
  assert.deepEqual(t.poller.view(), t.states.at(-1));
});

test('a save disappearing between stat and read is still a missing path', async () => {
  for (const code of ['ENOENT', 'ENOTDIR']) {
    const t = setUp();
    t.file.write(fileOf(G2.payload));
    t.file.failReads(code);
    t.start();
    await t.time.advance(1500);
    t.file.failStats(code);
    await t.time.advance(3000);
    assert.deepEqual(t.states.map((s) => s.state), [null, 'missing'], `${code}: never called unreadable`);
  }
});
