'use strict';
// The snapshot rules: whether a freshly decoded export replaces the last good one (companion-data-channel.md section 7,
// step 4; asap-plan.md section 3.2). Pure. Both arguments are AAQ 1 payloads that decoded ok; `last` is null when the
// companion has no good snapshot yet (null or undefined). seq decides first; savedAt (server time) only tells a reset
// from a stale file.

// judge(last, next) -> 'new' | 'unchanged' | 'reset' | 'stale'
function judge(last, next) {
  if (last == null || next.seq > last.seq) return 'new';
  // A failed export leaves the old line, and its seq, in place: nothing changed.
  if (next.seq === last.seq) return 'unchanged';
  // A lower seq saved later means the save started again (a wiped or reinstalled WTF folder).
  return next.savedAt > last.savedAt ? 'reset' : 'stale';
}

// The verdicts that replace the last good snapshot.
function accepts(verdict) {
  return verdict === 'new' || verdict === 'reset';
}

module.exports = { judge, accepts };
