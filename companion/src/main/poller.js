'use strict';
// Watches the player's save and keeps the last good snapshot of the tank (asap-plan.md section 3.2; the reader rules of
// companion-data-channel.md section 7). It looks at the file's size and time every 2 s. After a change it waits until
// the file has been quiet for 1.5 s, reads it whole once with readFile, which opens and closes it, and decodes the
// export line. It never keeps the file open, never runs any part of it, and writes nothing itself: `copies` stores the
// last good copy in the companion's own folder (store.js). fs, the clock and the timers are injected.
const { decode } = require('../shared/aaq1.js');
const { judge, accepts } = require('../shared/snapshot.js');

const POLL_MS = 2000; // K404: how often it looks
const QUIET_MS = 1500; // K402: how long the file must have stayed the same before it is read
const RETRY_MS = 1000; // after a read that may have caught the client still writing
const RETRIES = 5;

// Results another read can improve: a file caught half written, or one that another program holds for a moment. The same
// bytes cannot read better as corrupt, newer or missing.
const RETRIED = new Set(['torn', 'checksum', 'unreadable']);

const GONE = 'gone';

// createPoller({ fs, clock, timers, copies, copy, onSnapshot, onStatus, warn }) -> { watch, stop, view, lastSeen, lastAccessError }
//   fs          { stat, readFile }, as fs.promises;
//   clock       () -> milliseconds, never going back (performance.now);
//   timers      { setTimeout, clearTimeout };
//   copies      { save(copy) } -> a promise. A copy that could not be kept is tried again at every look;
//   copy        the last good copy from an earlier run, { account, payload }, or null;
//   onSnapshot  (payload) called when the tank to show changes: an AAQ 1 payload, or null when it is taken down;
//   onStatus    (view) called after every read and whenever another save is watched;
//   warn        (text) told when a look failed for a reason of our own, such as a listener that threw.
// watch(save) watches { account, file }, or nothing when null. A copy belongs to one account: seq counts saves within an
// account, so another account's copy is dropped rather than compared.
// view() -> { save, state, stale, copy }: state is aaq1.js's status for the save as last read, plus 'unreadable', or
// null before the first read. stale says the save on disk is older than the copy shown (snapshot.js).
// lastSeen() gives account discovery the last successful stat of the current file,
// even when it did not change. Failed checks leave that observation intact.
// lastAccessError() gives the time of the last failed lookup or read
// for this watch, excluding missing paths. A later miss cannot erase it.
function createPoller({ fs, clock, timers, copies, copy: firstCopy = null, onSnapshot, onStatus, warn }) {
  let run = null; // the watch under way. Each watch() makes a new one, and work still in flight for an old one is dropped.
  let copy = firstCopy;
  let toKeep = null; // the accepted copy that copies.save has not stored yet
  let state = null;
  let stale = false;

  const view = () => ({ save: run && run.save, state, stale, copy });

  function recordFailure(mine, error) {
    if (error?.code === 'ENOENT' || error?.code === 'ENOTDIR') return true;
    mine.accessError = clock();
    return false;
  }

  // What tells one state of the file from another: its size and time, or why they cannot be read.
  async function marksOf(mine) {
    try {
      const stat = await fs.stat(mine.save.file);
      const { size, mtimeMs } = stat;
      if (stat.isFile()) mine.seen = { at: clock(), mtimeMs };
      return `${size} bytes at ${mtimeMs}`;
    } catch (err) {
      return recordFailure(mine, err) ? GONE : `error ${err?.code}`;
    }
  }

  async function read(mine) {
    let bytes;
    try {
      bytes = await fs.readFile(mine.save.file);
    } catch (err) {
      recordFailure(mine, err);
      return { status: 'unreadable' };
    }
    return decode(bytes);
  }

  function apply(result, account) {
    const verdict = result.status === 'ok' ? judge(copy && copy.payload, result.payload) : null;
    if (accepts(verdict)) {
      copy = { account, payload: result.payload };
      toKeep = copy;
      onSnapshot(copy.payload);
    }
    state = result.status;
    stale = verdict === 'stale';
    onStatus(view());
  }

  async function keep() {
    const mine = toKeep;
    if (mine === null) return;
    toKeep = null;
    try {
      await copies.save(mine);
    } catch {
      if (mine === copy) toKeep = mine;
    }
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
      wait = await look(mine);
      await keep();
    } catch (err) {
      warn(`a look at the save failed: ${err.message}`);
    }
    if (mine === run) mine.timer = timers.setTimeout(() => step(mine), wait);
  }

  function stop() {
    if (run) timers.clearTimeout(run.timer);
    run = null;
  }

  function watch(save) {
    stop();
    const another = Boolean(save && copy) && copy.account !== save.account;
    if (another) {
      copy = null;
      toKeep = null;
    }
    state = save ? null : 'missing';
    stale = false;
    if (save) run = { save };
    if (run) step(run); // its first look is under way before anyone is told, so no listener can stop it
    if (another) onSnapshot(null);
    onStatus(view());
  }

  const lastSeen = () => run?.seen ? { ...run.seen } : null;
  const lastAccessError = () => run?.accessError ?? null;
  return { watch, stop, view, lastSeen, lastAccessError };
}

module.exports = { POLL_MS, createPoller };
