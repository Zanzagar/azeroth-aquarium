// The tank's status banner: "As of HH:MM" for a good export, else the plan's notices for the reader's other states
// (asap-plan.md section 3.2, "States"). draw.js draws it; the tone picks its colour there.

const DAMAGED = new Set(['torn', 'checksum', 'corrupt']);
const pad2 = (n) => String(n).padStart(2, '0');

// localTime(epochSeconds) -> "HH:MM" on the PC's own clock. savedAt is GetServerTime() at the save (asap-plan.md 2.9).
export function localTime(epochSeconds) {
  const d = new Date(epochSeconds * 1000);
  return `${pad2(d.getHours())}:${pad2(d.getMinutes())}`;
}

// bannerFor(view, timeText) -> { text, tone } or null
//   view: { state, savedAt }: state is the reader's status for the export as last read (ok, missing, torn, checksum,
//   corrupt or newer); savedAt is the shown snapshot's save time, or null when none is shown.
export function bannerFor(view, timeText = localTime) {
  if (!view) return null;
  const at = Number.isFinite(view.savedAt) ? timeText(view.savedAt) : null;
  if (view.state === 'ok') return at ? { text: `As of ${at}`, tone: 'info' } : null;
  if (DAMAGED.has(view.state)) {
    return { text: at ? `Damaged: keeping the copy from ${at}` : 'Damaged: no earlier copy to show', tone: 'error' };
  }
  if (view.state === 'newer') return { text: 'Made by a newer addon: update the companion', tone: 'warn' };
  if (view.state === 'missing') return { text: 'Log out or /reload once with the new addon', tone: 'warn' };
  return null;
}
