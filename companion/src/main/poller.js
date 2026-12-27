'use strict';
// Watches the player's save and keeps the last good snapshot of the tank (asap-plan.md section 3.2; the reader rules of
// companion-data-channel.md section 7). It looks at the file's size and time every 2 s. After a change it waits until
// the file has been quiet for 1.5 s, reads it whole once with readFile, which opens and closes it, and decodes the
// export line. It never keeps the file open, never runs any part of it, and writes nothing itself: `copies` stores the
// last good copy in the companion's own folder (store.js). fs, the clock and the timers are injected.
const { decode } = require('../shared/aaq1.js');
const { judge, accepts } = require('../shared/snapshot.js');
const { sameAccount } = require('./paths.js');

const POLL_MS = 2000; // K404: how often it looks
const QUIET_MS = 1500; // K402: how long the file must have stayed the same before it is read
const RETRY_MS = 1000; // after a read that may have caught the client still writing
const RETRIES = 5;

// Results another read can improve: a file caught half written, or one that another program holds for a moment. The same
// bytes cannot read better as corrupt, newer or missing.
const RETRIED = new Set(['torn', 'checksum', 'unreadable']);

const GONE = 'gone';

// createPoller({ fs, clock, timers, copies, copy, onSnapshot, onStatus, warn }) -> { watch, stop, view }
//   fs          { stat, readFile }, as fs.promises;
//   clock       () -> milliseconds, never going back (performance.now);
//   timers      { setTimeout, clearTimeout };
//   copies      { save(copy) } -> a promise. A copy that could not be kept is tried again at every look, every 2 s with no
//               save to watch, and once more by stop(). An error with busy = true says that another copy of the app was in
//               the way: then backupPending waits for the next try, and becomes true when that one fails too;
//   copy        the last good copy from an earlier run, { account, payload }, or null;
//   onSnapshot  (payload) called when the tank to show changes, with its AAQ 1 payload. No tank is ever taken down here;
//   onStatus    (view) called after every read, also when onSnapshot threw, whenever another save is watched, and when
//               backupPending changes;
//   warn        (text) told when a look failed for a reason of our own, such as a listener that threw, and when backupPending
//               becomes true.
// watch(save, none) watches { account, file }, or nothing when null. none is the state to tell of then: 'missing' unless the
// caller knows better. The copy stays, whichever account it is of, until the save watched now has been read well once. seq
// counts saves within one account, so only that account's copy is compared with it.
// stop() ends it all, for Quit: a copies.save that does not wait has made its last try by the time it returns.
// view() -> { save, state, stale, copy, backupPending }: state is aaq1.js's status for the save as last read, plus
// 'unreadable', or null before the first read. stale says the save on disk is older than the copy shown (snapshot.js).
// backupPending says that copies.save could not store the copy shown yet, whichever save is watched since.
function createPoller({ fs, clock, timers, copies, copy: firstCopy = null, onSnapshot, onStatus, warn }) {
  // The watch under way, with save = null when there is none to watch. Each watch() makes a new one, and work still in
  // flight for an old one is dropped.
  let run = null;
  let copy = firstCopy;
  let toKeep = null; // the accepted copy that copies.save has not stored yet
  let saving = null; // the copy that copies.save is at now
  let backupPending = false;
  let excused = null; // the backup whose last try met another copy of the app at work, once and without a word
  let state = null;
  let stale = false;

  const view = () => ({ save: run && run.save, state, stale, copy, backupPending });

  // What tells one state of the file from another: its size and time, or why they cannot be read.
  async function marksOf(mine) {
    try {
      const { size, mtimeMs } = await fs.stat(mine.save.file);
      return `${size} bytes at ${mtimeMs}`;
    } catch (err) {
      return err?.code === 'ENOENT' || err?.code === 'ENOTDIR' ? GONE : `error ${err?.code}`;
    }
  }

  async function read(mine) {
    let bytes;
    try {
      bytes = await fs.readFile(mine.save.file);
    } catch {
      return { status: 'unreadable' };
    }
    return decode(bytes);
  }

  function apply(result, account) {
    const own = copy && sameAccount(copy.account, account) ? copy.payload : null;
    const verdict = result.status === 'ok' ? judge(own, result.payload) : null;
    state = result.status;
    stale = verdict === 'stale';
    try {
      if (accepts(verdict)) {
        copy = { account, payload: result.payload };
        toKeep = copy;
        onSnapshot(copy.payload);
      }
    } finally {
      onStatus(view());
    }
  }

  async function keep() {
    const mine = toKeep;
    if (mine === null || mine === saving) return;
    saving = mine;
    let problem;
    try {
      await copies.save(mine);
      if (mine === toKeep) toKeep = null;
    } catch (err) {
      problem = err;
    }
    if (mine === saving) saving = null;
    if (mine !== copy) return; // a newer one came meanwhile, and its own attempt decides
    // Another copy of the app needs the files for a few milliseconds. Only when the next try fails too is there
    // something to say.
    if (problem?.busy && excused !== mine && !backupPending) {
      excused = mine;
      return;
    }
    const pending = toKeep !== null;
    if (pending === backupPending) return;
    backupPending = pending;
    if (pending) warn(`the last good copy could not be stored yet: ${problem?.message}`);
    if (run) onStatus(view()); // after stop() nobody is told any more
  }

  // One look at the file. Returns how long to wait before the next.
  async function look(mine) {
    const marks = await marksOf(mine);
    if (mine !== run) return 0;
    if (marks !== mine.marks) Object.assign(mine, { marks, changedAt: clock(), settled: false, retries: 0 });
    if (mine.settled) return POLL_MS;
    const quiet = clock() - mine.changedAt;
    if (quiet < QUIET_MS) return QUIET_MS - quiet;
    const result = marks === GONE ? { status: 'missing' } : await read(mine);
    if (mine !== run) return 0;
    // Changed while it was being read: the next look sees that, and the wait starts again.
    const after = await marksOf(mine);
    if (mine !== run || after !== marks) return 0;
    if (RETRIED.has(result.status) && mine.retries < RETRIES) {
      mine.retries += 1;
      return RETRY_MS;
    }
    // A file that will not open may do so without changing, so it is tried again at every look.
    mine.settled = result.status !== 'unreadable';
    apply(result, mine.save.account);
    return POLL_MS;
  }

  // Whatever goes wrong in one look, there is a next one.
  async function step(mine) {
    let wait = POLL_MS;
    try {
      try {
        if (mine.save) wait = await look(mine);
      } finally {
        if (mine === run) await keep(); // also when a listener threw: the copy it was told of is still to be stored
      }
    } catch (err) {
      warn(`a look at the save failed: ${err.message}`);
    }
    // With no save to watch, only a copy that is still to be stored needs a next step.
    if (mine === run && (mine.save || toKeep)) mine.timer = timers.setTimeout(() => step(mine), wait);
  }

  function leave() {
    if (run) timers.clearTimeout(run.timer);
    run = null;
  }

  function stop() {
    leave();
    keep();
  }

  function watch(save, none = 'missing') {
    leave();
    state = save ? null : none;
    stale = false;
    run = { save };
    step(run); // its first look is under way before anyone is told, so no listener can stop it
    onStatus(view());
  }

  return { watch, stop, view };
}

module.exports = { POLL_MS, createPoller };
