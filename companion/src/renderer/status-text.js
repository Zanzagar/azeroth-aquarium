// The status panel's words (asap-plan.md section 3.1): what the save, the copy on show, WoW and the addon are doing, in
// plain English. Pure: status is what main tells the panel (src/main/shell.js, panelStatus).
import { localTime, savedOnPc } from './banner.js';

const DAMAGED = new Set(['torn', 'checksum', 'corrupt']);

// "HH:MM" of the copy's save, or null when there is no copy or no clock could show it.
const timeOf = (copy) => (copy ? localTime(savedOnPc(copy)) : null);

function asOf(copy) {
  if (!copy) return 'No save read yet';
  const time = timeOf(copy);
  return time ? `As of ${time} (save ${copy.seq})` : `Save ${copy.seq}`;
}

// How the export reads, and the tone that colours it: info, warn or error.
function exportText({ state, stale, copy }) {
  const time = timeOf(copy);
  const keeping = copy ? `: keeping the copy${time ? ` from ${time}` : ''}.` : '';
  if (state === null) return ['Reading the save...', 'info'];
  if (state === 'missing') return ['No export yet: log out or /reload once with the new addon.', 'warn'];
  if (state === 'newer') return ['Made by a newer addon: update the companion.', 'warn'];
  if (DAMAGED.has(state)) {
    return [copy ? `Damaged${keeping}` : 'Damaged, and there is no earlier copy to show. Log out or /reload to save again.', 'error'];
  }
  if (state === 'unreadable') {
    return [copy ? `The save cannot be opened${keeping}` : 'The save cannot be opened. Another program may be using it.', 'error'];
  }
  if (stale) return ['The save on disk is older than this copy, so this copy stays.', 'info'];
  return ['Up to date. It changes each time you log out or /reload.', 'info'];
}

// The accounts to choose from, when there is a choice. The save on show is always among them, its file there or not.
function accountsOf({ save, saves }) {
  const all = save && !saves.some((s) => s.file === save.file) ? [save, ...saves] : saves;
  return all.length < 2 ? [] : all.map(({ file, account }) => ({ file, name: account, chosen: Boolean(save) && file === save.file }));
}

// panelText(status) -> { save, accounts, asOf, export, tone, wow, addon }
export function panelText(status) {
  const [words, tone] = exportText(status);
  return {
    // Forward slashes, because JSON reads a single backslash as the start of an escape.
    save: status.save ? status.save.file : `None found in ${status.wowFolder}. If WoW Forever is somewhere else, quit the companion, set `
      + `"wowFolder" in ${status.settingsFile}, with forward slashes, such as "wowFolder": "D:/World of Warcraft/_forever_", and start it again.`,
    accounts: accountsOf(status),
    asOf: asOf(status.copy),
    export: words,
    tone,
    wow: status.wow === null ? 'Unknown' : status.wow ? 'Running' : 'Not running',
    addon: status.addon ?? 'Not found',
  };
}
