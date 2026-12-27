'use strict';
// Fake time for the shell's tests: a clock and one-shot timers that move only when a test advances them. advance(ms)
// runs every timer due by then, in order, and lets each one's promises finish before the next.

const settle = () => new Promise((resolve) => { setImmediate(resolve); });

function createTime(start = 0) {
  const due = new Map();
  let now = start;
  let lastId = 0;
  const timers = {
    setTimeout(fn, ms) {
      lastId += 1;
      due.set(lastId, { at: now + Math.max(0, ms), fn });
      return lastId;
    },
    clearTimeout(id) { due.delete(id); },
  };
  async function advance(ms) {
    const end = now + ms;
    for (;;) {
      await settle();
      const [next] = [...due].filter(([, timer]) => timer.at <= end).sort(([a, x], [b, y]) => x.at - y.at || a - b);
      if (!next) break;
      const [id, timer] = next;
      due.delete(id);
      now = timer.at;
      timer.fn();
    }
    now = end;
    await settle();
  }
  return { timers, clock: () => now, advance, settle, pending: () => due.size };
}

module.exports = { createTime, settle };
