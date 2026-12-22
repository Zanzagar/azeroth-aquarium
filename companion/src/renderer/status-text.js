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

// How "Use as screensaver" or "Remove screensaver" went (src/main/install.js), and what to do next.
const WENT = {
  dialog: () => ['Windows\' own screensaver dialog is opening, with Azeroth Aquarium chosen. Set how long to wait there, then press OK. Its small '
    + 'preview stays blank.', 'info'],
  noDialog: (folder) => [`Windows' own screensaver dialog did not open. In ${folder}, right-click "Azeroth Aquarium.scr" and choose Install instead.`, 'error'],
  folder: (folder) => [`The screensaver cannot be kept in the app's own folder, ${folder}. Quit the app, move that folder to `
    + '%LOCALAPPDATA%\\Programs\\AzerothAquarium, start it there and try again.', 'error'],
  occupied: () => ['Installation stopped because a file already exists. '
    + 'Leave all files in place. Try "Use as screensaver" again when other installations have finished.', 'warn'],
  removed: () => ['Removed. This copy of Azeroth Aquarium no longer provides a screensaver.', 'info'],
  unverified: (folder) => ['The local screensaver file is gone. The Windows setting could not be verified and was left unchanged. '
    + `In Windows Screen Saver Settings, choose (None) and click OK only if the selected screensaver belongs to this copy in ${folder}. Otherwise leave the selection unchanged.`, 'warn'],
  registry: () => ['The Windows screensaver setting could not be read or changed. '
    + 'Nothing was removed. Leave the selection alone and try again later.', 'error'],
  inUse: () => ['"Azeroth Aquarium.scr" is running, so it could not be deleted. Close its settings window, start AzerothAquarium.exe, and '
    + 'press Remove screensaver there.', 'error'],
  windowsOnly: () => ['Only the Windows app can be a screensaver.', 'error'],
};

function screensaverText({ outcome, folder }) {
  if (outcome === null) return null;
  const [text, tone] = WENT[outcome](folder);
  return { text, tone };
}

function saveText({ save, wowFolder, settingsFile, settingsReadOnly }) {
  if (save) return save.file;
  const missing = `None found in ${wowFolder}.`;
  if (settingsReadOnly) return missing;
  // A backslash in a JSON string would start an escape.
  return `${missing} If WoW Forever is somewhere else, quit the companion, set `
    + `"wowFolder" in ${settingsFile}, with forward slashes, such as "wowFolder": "D:/World of Warcraft/_forever_", and start it again.`;
}

// panelText(status) -> { save, accounts, asOf, export, tone, wow, addon, displays, screensaver }. displays is empty when
// there is no choice, and screensaver null until something was asked.
export function panelText(status) {
  const [words, tone] = exportText(status);
  return {
    settingsWarning: status.settingsReadOnly
      ? `Settings unavailable at ${status.settingsFile}. Settings changes apply only to this session. Choose Quit in the viewer tray menu. Close all screensaver settings and tank windows. With no tray, close every Status and tank window. For a newer settings file, update Spyglass instead of changing its version. For a link, check the target. Repair the file or restore access, then restart. Use a UTF-8 JSON object with at most one leading byte-order mark. In a new file, omit "v" or use the number 1, without quotes. If the drive lacks hard links and the file is missing, create it with {}.`
      : status.settingsPending
        ? 'Settings are not saved yet. Spyglass will retry within a minute. The screensaver uses the last saved display or the primary display.'
        : '',
    save: saveText(status),
    accounts: accountsOf(status),
    asOf: asOf(status.copy),
    export: words,
    tone,
    wow: status.wow === null ? 'Unknown' : status.wow ? 'Running' : 'Not running',
    addon: status.addon ?? 'Not found',
    displays: status.screensaver.displays.length < 2 ? [] : status.screensaver.displays,
    screensaver: screensaverText(status.screensaver),
  };
}
