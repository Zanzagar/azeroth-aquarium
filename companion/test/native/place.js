// Runs the placement helper under real Node-API, on the simulated disk of windows.h. Each call starts from the same disk:
// the older .scr (1) at its name unless it is gone, the program (2) at its own, and nothing at .previous.
'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const [NOTHING, OLD, APP, THEIRS, EARLIER] = [-1, 1, 2, 3, 4];

const place = require(process.argv[2]);
const scr = 'C:\\Links\\Tank\\Azeroth Aquarium.scr';
const marks = (n) => [12n, 8589934593n + n, 1700000000000000000n + n * 100n, 100000n + n, 1700000000100000000n + n * 100n, 1700000000200000000n + n * 100n];
const folder = marks(0n).slice(0, 3);
const first = ['make', scr, ...folder, ...marks(2n)];
const good = ['replace', scr, ...folder, ...marks(2n), ...marks(1n)];
const look = ['check', scr, ...folder, ...marks(1n)]; // of the older file, which is as good as any

// The double writes one line to stderr as the folder closes. Read it back from a file.
const log = process.argv[3];
let read = 0;
let failedQuery = false; // in the last call
function call(state, args = good) {
  process.env.PLACEMENT = state;
  const word = place(...args);
  const text = fs.readFileSync(log, 'utf8').slice(read);
  read += text.length;
  const lines = text.split('\n').filter(Boolean);
  assert.ok(lines.length <= 1, text);
  const [calls, saver, previous, program, landed, queried] = lines.length ? lines[0].split(' ').map(Number) : [0, OLD, NOTHING, APP, 0, 0];
  failedQuery = queried === 1;
  return { word, calls, saver, previous, program, landed };
}
const CASES = {
  update() {
    for (const file of [scr, 'C:\\Azeroth Aquarium.scr']) {
      for (const [state, args] of [['', good], ['gone', first], ['no-tunnel', good], ['tunnel-links', good], ['tunnel-links gone', first]]) {
        const { calls, landed, ...rest } = call(state, args.with(1, file));
        assert.ok(calls > 6);
        assert.deepEqual(rest, { word: 'done', saver: APP, previous: NOTHING, program: APP }, `${state} ${file}`);
      }
    }
  },
  refusals() {
    for (const [state, word] of [['running', 'busy'], ['readonly', 'denied'], ['readonly-app', 'denied'], ['foreign-app', 'denied'], ['held-app', 'busy'],
      ['dir', 'unchanged'], ['gone', 'unchanged'], ['pipe', 'unchanged'], ['junction', 'unchanged'],
      ['refs', 'unsupported'], ['fat32', 'unsupported'], ['exfat', 'unsupported'], ['link', 'unchanged'], ['leftover', 'unchanged'],
      ['other-folder', 'unchanged'], ['other-old', 'unchanged'], ['other-app', 'unchanged']]) {
      const { calls, landed, ...rest } = call(state);
      assert.deepEqual(rest, { word, saver: state === 'gone' ? NOTHING : OLD, previous: state === 'leftover' ? EARLIER : NOTHING, program: APP }, state);
    }
  },
  // What went wrong decides what is left, and the word says which.
  failures() {
    for (const [state, word, saver, previous] of [
      ['unlinkable', 'restored', OLD, NOTHING], ['unlinkable away=3', 'restored', OLD, NOTHING], ['unlinkable away=99', 'backup', NOTHING, OLD],
      ['unreadable', 'restored', OLD, NOTHING], ['unreadable stuck', 'backup', APP, OLD], ['unreadable away=99', 'backup', NOTHING, OLD],
      ['unread', 'restored', OLD, NOTHING], ['unread-late', 'restored', OLD, NOTHING], ['cut-short', 'restored', OLD, NOTHING], ['unread stuck', 'backup', APP, OLD], ['unstartable', 'restored', OLD, NOTHING], ['unclosed', 'kept', APP, OLD], ['unreads=2', 'done', APP, NOTHING], ['unreads=3', 'restored', OLD, NOTHING],
      ['scan=3', 'done', APP, NOTHING], ['scanner scan=3', 'done', APP, NOTHING], ['scanner unreadable', 'restored', OLD, NOTHING],
    ]) {
      const { calls, landed, ...rest } = call(state);
      assert.deepEqual(rest, { word, saver, previous, program: APP }, state);
    }
    // Another program's file in the gap, or over our link, is left alone at once.
    const { calls } = call('');
    const words = new Set();
    for (let intruder = 1; intruder <= calls; intruder++) {
      const { word, saver, previous, landed, calls: made } = call(`intruder=${intruder}`);
      if (!landed) continue;
      words.add(word);
      assert.ok(made <= calls + 2, `${intruder}: ${made} calls`);
      assert.deepEqual([saver, previous], [THEIRS, word === 'backup' ? OLD : NOTHING], `${intruder}: ${word}`);
    }
    assert.deepEqual([...words].sort(), ['backup', 'unchanged'], 'nobody gets in once the new one is there');
    // Our unreadable link can be replaced by theirs just before we take it away.
    const left = new Set();
    for (let intruder = calls; intruder <= 90; intruder++) {
      const { word, saver, previous, landed } = call(`unreadable intruder=${intruder}`);
      if (landed) left.add(`${word} ${saver} ${previous}`);
    }
    assert.deepEqual([...left], [`backup ${THEIRS} ${OLD}`]);
    // Or it can be taken away by someone else. Then nothing proves that the name is ours to give back.
    const removed = new Set();
    for (let remover = calls; remover <= 90; remover++) {
      const { word, saver, previous, landed } = call(`unreadable remover=${remover}`);
      if (landed) removed.add(`${word} ${saver} ${previous}`);
    }
    assert.deepEqual([...removed], [`backup ${NOTHING} ${OLD}`]);
    // Whoever takes the new .scr away, at any moment of the call, never leaves the player without both files.
    for (const who of ['intruder', 'remover']) for (let at = 1; at <= calls + 4; at++) {
      const { word, saver, previous } = call(`${who}=${at}`);
      assert.ok(previous === OLD || saver === OLD || (word === 'done' && saver === APP) || word === 'unchanged', `${who}=${at}: ${word} ${saver} ${previous}`);
    }
    // Another copy of the app may link the same program in the gap. That is the screensaver we wanted.
    let others = 0;
    for (let rival = 1; rival <= calls; rival++) {
      const { landed, calls: _, ...rest } = call(`rival=${rival}`);
      assert.deepEqual(rest, { word: 'done', saver: APP, previous: NOTHING, program: APP }, `rival=${rival}`);
      // It is theirs, though, and stays even if we cannot read it.
      const { word, saver, previous, landed: theirs } = call(`unreadable rival=${rival}`);
      const linked = theirs === 2;
      others += linked;
      assert.deepEqual([word, saver, previous], linked ? ['backup', APP, OLD] : ['restored', OLD, NOTHING], `unreadable rival=${rival}`);
    }
    assert.equal(others, 1, 'the name is free for one call only');
    // Nobody can take the program's own name away before the call ends, so our link is never its last one.
    for (const running of ['', ' stopped']) {
      const ends = new Set();
      for (let deleter = 1; deleter <= 80; deleter++) {
        const { saver, previous, program, word } = call(`unreadable${running} deleter=${deleter}`);
        ends.add(`${word} ${saver} ${previous} ${program}`);
      }
      assert.deepEqual([...ends], [`restored ${OLD} ${NOTHING} ${APP}`], running);
    }
  },
  // With no older file there is nothing to keep. A name that is taken is left alone.
  first() {
    for (const [state, word, saver] of [
      ['gone unlinkable', 'denied', NOTHING], // Another copy may count on the link as soon as it is there, and may have deleted the older file for it. It stays.
      ['gone unreadable', 'backup', APP], ['gone unread', 'backup', APP], ['gone unread-late', 'backup', APP], ['gone unstartable', 'backup', APP],
      ['gone scan=3', 'done', APP], ['gone leftover', 'done', APP], ['gone readonly-app', 'denied', NOTHING], ['gone foreign-app', 'denied', NOTHING], ['gone held-app', 'busy', NOTHING],
      ['gone refs', 'unsupported', NOTHING], ['gone fat32', 'unsupported', NOTHING], ['gone exfat', 'unsupported', NOTHING], ['gone other-folder', 'unchanged', NOTHING], ['gone other-app', 'unchanged', NOTHING], ['', 'unchanged', OLD], ['running', 'unchanged', OLD],
    ]) {
      const { calls, landed, ...rest } = call(state, first);
      assert.deepEqual(rest, { word, saver, previous: state.includes('leftover') ? EARLIER : NOTHING, program: APP }, `first: ${state}`);
    }
    // Half an older file is no older file. It must not pass for a first install.
    for (const args of [first.slice(0, -1), [...first, 0n], good.slice(0, -1), [...good, 0n]]) {
      const { calls: _, landed, ...rest } = call('gone', args);
      assert.deepEqual(rest, { word: 'unchanged', saver: OLD, previous: NOTHING, program: APP }, `${args.length} arguments`);
    }
    const { calls } = call('gone', first);
    for (let at = 1; at <= calls + 25; at++) for (let fail = 0; fail <= calls + 25; fail++) {
      for (const who of ['intruder', 'rival']) for (const how of ['', ' unread']) {
        const state = `gone${how} ${who}=${at} fail=${fail}`;
        const { word, saver, previous, landed } = call(state, first);
        const seen = `${state}: ${word} ${saver} ${landed}`;
        assert.equal(previous, NOTHING, seen);
        if (landed === 1) assert.equal(saver, THEIRS, seen);
        if (landed === 2) assert.equal(saver, APP, seen);
        assert.ok({ done: saver === APP && !how, backup: saver === APP || saver === THEIRS, unchanged: saver !== APP || landed === 2, denied: saver !== APP || landed === 2 }[word], seen);
      }
    }
  },
  // A look at what is there. It changes nothing, whatever it finds.
  look() {
    for (const [state, word] of [['', 'done'], ['running', 'done'], ['readonly', 'done'], ['leftover', 'done'], ['gone', 'unchanged'], ['link', 'unchanged'], ['dir', 'unchanged'],
      ['refs', 'unsupported'], ['fat32', 'unsupported'], ['exfat', 'unsupported'], ['pipe', 'unchanged'], ['junction', 'unchanged'], ['other-folder', 'unchanged'], ['other-old', 'unchanged'], ['old-refused', 'denied'], ['old-shared', 'busy'], ['old-unread', 'denied'], ['old-unstartable', 'denied']]) {
      const { calls, landed, ...rest } = call(state, look);
      assert.deepEqual(rest, { word, saver: state === 'gone' ? NOTHING : OLD, previous: state === 'leftover' ? EARLIER : NOTHING, program: APP }, `look: ${state}`);
    }
    // Only a replacement needs room for the longer name.
    const at = (length) => `C:\\${'x'.repeat(length - 4 - 'Azeroth Aquarium.scr'.length)}\\Azeroth Aquarium.scr`;
    for (const [args, state, longest] of [[look, 'long', 259], [first, 'long gone', 259], [good, 'long', 250]]) {
      assert.equal(at(longest).length, longest);
      assert.equal(call(state, args.with(1, at(longest))).word, 'done', `${args[0]} ${longest}`);
      assert.equal(call(state, args.with(1, at(longest + 1))).word, 'unsupported', `${args[0]} ${longest + 1}`);
    }
    // Its times count as well: this is the very file the caller compared.
    for (let i = 2; i < look.length; i++) assert.equal(call('', look.with(i, look[i] + 100n)).word, 'unchanged', `mark ${i}`);
    // Another disk is told apart before any file is opened: the folder is asked for its kind, and no more.
    for (const kind of ['refs', 'fat32', 'exfat']) for (const [args, state] of [[look, ''], [first, 'gone '], [good, '']]) {
      assert.equal(call(`${state}${kind}`, args).calls, call(`${state}pipe`, args).calls + 1, `${kind} ${args[0]}`);
    }
    for (let fail = 1; fail <= 30; fail++) {
      const { word, saver, previous } = call(`fail=${fail}`, look);
      if (failedQuery) assert.equal(word, 'unchanged', `fail=${fail}`);
      assert.ok(['done', 'unchanged', 'denied'].includes(word) && saver === OLD && previous === NOTHING, `fail=${fail}: ${word}`);
    }
  },
  arguments() {
    const same = { word: 'unchanged', saver: OLD, previous: NOTHING, program: APP };
    const check = (args, why) => { const { calls, landed, ...rest } = call('', args); assert.deepEqual(rest, same, why); };
    for (let i = 2; i < good.length; i++) {
      for (const by of [1n, 100n, -100n, 1n << 32n, -(1n << 32n)]) check(good.with(i, good[i] + by), `mark ${i} off by ${by}`);
      for (const value of [0n, -1n, good[i] + (1n << 64n), Number(good[i]), undefined]) check(good.with(i, value), `mark ${i} is ${value}`);
    }
    for (const args of [[], good.slice(0, -1), [...good, 0n], good.with(0, null), good.with(0, 'make'), good.with(0, 'check'), first.with(0, 'replace'), good.with(0, 'Replace'), good.with(0, 'remove'),
      good.with(0, 'replace\0'), good.slice(1), first.slice(0, -1), first.slice(0, 5), ['replace', scr], ['make']]) check(args, `${args.length} arguments`);
    for (const file of [scr.toLowerCase(), scr + '.exe', scr + '\0', scr + ':other', scr.slice(3), '', null, 'x'.repeat(32768),
      '1' + scr.slice(1), scr.replace('Tank', 'Tank.'), scr.replace('Tank', 'Tank '), scr.replace('Tank', 'Tank\\..\\Tank'),
      scr.replace('Tank', 'Tank\\\\Tank'), scr.replace('Tank', 'Tank/dir'), scr.replace('Tank', 'Tank:dir'), scr.replace('Tank', 'x'.repeat(222))]) {
      assert.deepEqual([place(...good.with(1, file)), fs.readFileSync(log, 'utf8').length], ['unsupported', read], String(file).slice(0, 60));
    }
  },
  // Up to two calls fail, and another program may put its own file at the .scr name before any call.
  faults() {
    const { calls } = call('');
    const seen = new Set();
    let runs = 0;
    for (let intruder = 0; intruder <= calls + 4; intruder++) for (let first = 0; first <= calls + 4; first++) for (let second = first; second <= calls + 25; second++) {
      const state = `intruder=${intruder} fail=${first} fail2=${second}`;
      const { word, saver, previous, program, landed } = call(state);
      const at = `${state}: ${word} ${saver} ${previous}`;
      runs++;
      seen.add(word);
      assert.equal(program, APP, at);
      // A question that failed says nothing about rights, and never that all is well.
      if (first === second && failedQuery) assert.ok(!['denied', 'done', 'kept'].includes(word), at);
      const is = {
        // Theirs can only have come before the older file was opened, or it could not have replaced it.
        unchanged: saver !== APP && saver !== NOTHING && previous === NOTHING, busy: saver !== APP && saver !== NOTHING && previous === NOTHING,
        denied: saver !== APP && saver !== NOTHING && previous === NOTHING,
        done: saver === APP && previous === NOTHING, kept: saver === APP && previous === OLD,
        restored: saver === OLD && previous === NOTHING, backup: previous === OLD && saver !== OLD,
      };
      assert.ok(is[word], at);
      assert.equal(saver === THEIRS, landed === 1, `another program's file must stay: ${at}`);
    }
    process.stdout.write(`${runs} ${[...seen].sort()}`);
  },
};
CASES[process.argv[4]]();
