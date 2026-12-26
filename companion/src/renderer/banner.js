// The tank's status banner: "As of HH:MM" for a good export, else the plan's notices for the reader's other states
// (asap-plan.md section 3.2, "States"). draw.js draws it; the tone picks its colour there.

const DAMAGED = new Set(['torn', 'checksum', 'corrupt']);
const TELLS_NOTHING = new Set([...DAMAGED, 'unreadable', 'newer']); // there is a save, but not what is in the tank
const pad2 = (n) => String(n).padStart(2, '0');

// When a copy was saved, by the PC's own clock: savedAt is the game server's time, and clockOffset how far that is ahead
// of the PC's (asap-plan.md section 2.9).
export const savedOnPc = ({ savedAt, clockOffset }) => savedAt - clockOffset;

// localTime(epochSeconds) -> "HH:MM" in the PC's time zone, or null for a time past any date JavaScript can hold.
export function localTime(epochSeconds) {
  const d = new Date(epochSeconds * 1000);
  return Number.isFinite(d.getTime()) ? `${pad2(d.getHours())}:${pad2(d.getMinutes())}` : null;
}

// bannerFor(view, timeText) -> { text, tone } or null
//   view: { state, savedAt }: state is the reader's status for the export as last read (ok, missing, torn, checksum,
//   corrupt or newer), or unreadable for a save that cannot be opened; savedAt is the shown snapshot's save time, or
//   null when none is shown.
export function bannerFor(view, timeText = localTime) {
  if (!view) return null;
  const shown = Number.isFinite(view.savedAt);
  const at = shown ? timeText(view.savedAt) : null;
  const keeping = shown ? `: keeping the copy${at ? ` from ${at}` : ''}` : '';
  if (view.state === 'ok') return at ? { text: `As of ${at}`, tone: 'info' } : null;
  if (DAMAGED.has(view.state)) return { text: shown ? `Damaged${keeping}` : 'Damaged: no earlier copy to show', tone: 'error' };
  if (view.state === 'unreadable') return { text: `Cannot open the save${keeping}`, tone: 'error' };
  if (view.state === 'newer') return { text: 'Made by a newer addon: update the companion', tone: 'warn' };
  if (view.state === 'missing') return { text: 'Log out or /reload once with the new addon', tone: 'warn' };
  return null;
}

// tankView({ water, hosted, ready, failed, state, payload }) -> { waterOnly, banner }: what the tank page draws besides
// its water. water: the page was asked for water alone; hosted: a host will tell it about a save; ready and failed: its
// own sim runs, or could not start; state: the reader's status, null until a save has been read; payload: the AAQ 1
// payload on show, or null. A tank is never called empty before both the sim and the save have answered, nor when the save
// did not read and there is no copy to show.
export function tankView({ water, hosted, ready, failed, state, payload }) {
  if (water) return { waterOnly: true, banner: null };
  if (failed) return { waterOnly: true, banner: { text: 'The tank could not start', tone: 'error' } };
  const unread = state === null && payload === null;
  return {
    waterOnly: !ready || (hosted && unread) || (payload === null && TELLS_NOTHING.has(state)),
    banner: unread ? null : bannerFor({ state: state ?? 'ok', savedAt: payload ? savedOnPc(payload) : null }),
  };
}
