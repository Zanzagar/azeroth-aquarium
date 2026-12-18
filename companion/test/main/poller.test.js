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

// A client-shaped save holding this payload.
const fileOf = (payload) => clientFile(frame(JSON.stringify(payload)));
const payloadOf = (seq, savedAt, extra = {}) => ({ ...G2.payload, seq, savedAt, ...extra });

function setUp({ copy = null, save = SAVE } = {}) {
  const time = createTime(1000000);
  const file = createSaveFile(FILE, time.clock);
  const snapshots = [];
  const states = [];
  const kept = [];
  const copies = { failing: false, async save(c) { if (copies.failing) throw new Error('disk full'); kept.push(c); } };
  const warnings = [];
  const listener = { fails: false };
  const poller = createPoller({
    fs: file.fs,
    clock: time.clock,
    timers: time.timers,
    copies,
    copy,
    onSnapshot: (payload) => { if (listener.fails) throw new Error('the page is gone'); snapshots.push(payload); },
    onStatus: (view) => states.push(view),
    warn: (text) => warnings.push(text),
  });
  const start = () => poller.watch(save);
  return { time, file, snapshots, states, kept, copies, listener, warnings, poller, start, state: () => states.at(-1).state };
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
  for (const [state, text] of [['corrupt', bad], ['newer', newer], ['missing', '\r\nAzerothAquariumDB = {\r\n}\r\n']]) {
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

const OTHER = { account: 'SECOND', file: 'C:\\WoW\\_forever_\\WTF\\Account\\SECOND\\SavedVariables\\AzerothAquarium.lua' };

test('another account starts clean: the first one\'s copy leaves the screen, and its seq decides nothing', async () => {
  const t = setUp();
  t.file.write(fileOf(payloadOf(500, 1795000000)));
  t.start();
  await t.time.advance(1500);
  const second = createSaveFile(OTHER.file, t.time.clock);
  const first = t.file.fs;
  const both = { stat: (p) => (p === FILE ? first : second.fs).stat(p), readFile: (p) => (p === FILE ? first : second.fs).readFile(p) };
  const u = { snapshots: [], states: [] };
  const poller = createPoller({ fs: both, clock: t.time.clock, timers: t.time.timers, copies: { save: async () => {} },
    copy: t.poller.view().copy, onSnapshot: (p) => u.snapshots.push(p), onStatus: (v) => u.states.push(v) });
  second.write(fileOf(payloadOf(3, 1794000000)));
  poller.watch(OTHER);
  assert.deepEqual(u.snapshots, [null], 'the other account\'s tank is taken down at once');
  assert.equal(u.states.at(-1).state, null, 'nothing is claimed about the new save before it is read');
  assert.equal(poller.view().copy, null);
  await t.time.advance(1500);
  assert.deepEqual(u.snapshots.map((p) => p && p.seq), [null, 3], 'a lower, older seq from another account still counts');
});

test('another save is watched from the start: nothing is said of it yet, and the first one\'s timer is gone', async () => {
  const t = setUp({ copy: { account: 'KEEPER', payload: payloadOf(9, 1795000900) } });
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.start();
  await t.time.advance(1500);
  assert.deepEqual([t.state(), t.states.at(-1).stale], ['ok', true]);
  t.poller.watch(OTHER);
  assert.deepEqual(t.states.at(-1), { save: OTHER, state: null, stale: false, copy: null });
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
  assert.deepEqual(t.poller.view(), { save: null, state: 'missing', stale: false, copy });
  assert.deepEqual(t.file.log, []);
  assert.equal(t.time.pending(), 0);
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

test('a listener that fails is reported, and the next save is still found', async () => {
  const t = setUp();
  t.file.write(fileOf(payloadOf(7, 1795000000)));
  t.listener.fails = true;
  t.start();
  await t.time.advance(1500);
  assert.deepEqual(t.warnings, ['a look at the save failed: the page is gone']);
  t.listener.fails = false;
  t.file.write(fileOf(payloadOf(8, 1795000100)));
  await t.time.advance(3500);
  assert.deepEqual(t.snapshots.map((p) => p.seq), [8]);
  t.listener.fails = true;
  assert.throws(() => t.poller.watch(OTHER), /the page is gone/); // told at once that the first account's tank is taken down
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
  assert.deepEqual(t.states.at(-1), { save: SAVE, state: 'ok', stale: false, copy: { account: 'KEEPER', payload: G2.payload } });
  assert.deepEqual(t.poller.view(), t.states.at(-1));
});

test('account discovery can distinguish a successful look at unchanged bytes from a missing file', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload), 42);
  t.start();
  await t.time.advance(1500);
  const first = t.poller.lastSeen();
  assert.deepEqual(first, { at: t.time.clock(), mtimeMs: 42 });
  await t.time.advance(2000);
  const second = t.poller.lastSeen();
  assert.deepEqual(second, { at: t.time.clock(), mtimeMs: 42 });
  assert.equal(t.file.reads(), 1);
  t.file.remove();
  await t.time.advance(4000);
  assert.deepEqual(t.poller.lastSeen(), second);
  assert.equal(t.state(), 'missing');
  t.file.write(fileOf(G2.payload), 45);
  await t.time.advance(1500);
  assert.deepEqual(t.poller.lastSeen(), { at: t.time.clock(), mtimeMs: 45 });
  t.poller.stop();
  assert.equal(t.poller.lastSeen(), null);
});

test('a change observed after a read reaches discovery before the next quiet interval', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload), 42);
  const release = t.file.hold();
  t.start();
  await t.time.advance(1600);
  t.file.write(fileOf(G2.payload), 46);
  release();
  await t.time.settle();
  assert.deepEqual(t.poller.lastSeen(), { at: t.time.clock(), mtimeMs: 46 });
  assert.deepEqual(t.snapshots, []);
});

test('a previous account cannot supply the next account’s observation', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload), 42);
  const release = t.file.holdStats();
  t.start();
  await t.time.advance(100);
  t.poller.watch({ account: 'SECOND', file: FILE + '.second' });
  release();
  await t.time.settle();
  assert.equal(t.poller.lastSeen(), null);
});

test('a directory or denied stat does not count as seeing the save', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  const stat = t.file.fs.stat;
  t.file.fs.stat = async (file) => ({ ...await stat(file), isFile: () => false });
  t.start();
  await t.time.advance(100);
  assert.equal(t.poller.lastSeen(), null);
  t.file.failStats('EPERM');
  await t.time.advance(2000);
  assert.equal(t.poller.lastSeen(), null);
});

test('a denied look interrupts an absence even when the save stays missing', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload), 42);
  t.start();
  await t.time.advance(1500);
  const success = t.poller.lastSeen();
  t.file.failStats('EACCES');
  await t.time.advance(2000);
  assert.equal(t.poller.lastAccessError(), t.time.clock());
  await t.time.advance(1500); // Still denied when the new marks settle.
  const denied = t.time.clock();
  assert.equal(t.poller.lastAccessError(), denied);
  assert.deepEqual(t.poller.lastSeen(), success);
  t.file.failStats(null);
  t.file.remove();
  await t.time.advance(3500);
  assert.equal(t.poller.lastAccessError(), denied);
  t.file.write(fileOf(G2.payload), 43);
  await t.time.advance(3500);
  assert.equal(t.poller.lastAccessError(), denied);
  t.poller.stop();
  assert.equal(t.poller.lastAccessError(), null);
});

test('a new watch starts with no access errors, including after a late failure', async () => {
  const t = setUp();
  let fail;
  t.file.fs.stat = () => new Promise((_, reject) => { fail = reject; });
  t.start();
  const old = fail;
  t.poller.watch({ account: 'SECOND', file: FILE + '.second' });
  old(Object.assign(new Error('denied'), { code: 'EACCES' }));
  await t.time.settle();
  assert.equal(t.poller.lastAccessError(), null);
  fail(Object.assign(new Error('busy'), { code: 'EBUSY' }));
  await t.time.settle();
  assert.equal(t.poller.lastAccessError(), t.time.clock());
});

test('a read denied after a successful stat records when it failed', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  let fail;
  t.file.fs.readFile = () => new Promise((_, reject) => { fail = reject; });
  t.start();
  await t.time.advance(2100);
  fail(Object.assign(new Error('denied'), { code: 'EPERM' }));
  await t.time.settle();
  assert.equal(t.poller.lastAccessError(), t.time.clock());
  assert.equal(t.state(), null); // The usual retries still precede a visible warning.
});

test('a late read failure belongs to the previous watch even for the same save', async () => {
  const t = setUp();
  t.file.write(fileOf(G2.payload));
  let fail;
  t.file.fs.readFile = () => new Promise((_, reject) => { fail = reject; });
  t.start();
  await t.time.advance(1500);
  t.start();
  fail(Object.assign(new Error('denied'), { code: 'EPERM' }));
  await t.time.settle();
  assert.equal(t.poller.lastAccessError(), null);
});

test('a missing save does not manufacture an access error', async () => {
  const t = setUp();
  t.start();
  await t.time.advance(1500);
  assert.equal(t.poller.lastAccessError(), null);
  assert.equal(t.state(), 'missing');
});

test('a save disappearing between stat and read is still a missing path', async () => {
  for (const code of ['ENOENT', 'ENOTDIR']) {
    const t = setUp();
    t.file.write(fileOf(G2.payload));
    t.file.failReads(code);
    t.start();
    await t.time.advance(1500);
    assert.equal(t.poller.lastAccessError(), null);
    t.file.failStats(code);
    await t.time.advance(3000);
    assert.equal(t.poller.lastAccessError(), null);
    assert.equal(t.state(), 'missing');
  }
});
