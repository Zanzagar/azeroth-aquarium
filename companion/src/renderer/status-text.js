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

// How "Use as screensaver" or "Remove screensaver" went, and what to do next.
const checkFolder = (folder) => `\n${folder}\n`
  + 'Check that this is the intended folder. Stop if it differs, if the file or selection changed, if policy applies or if you are unsure. '
  + 'In that case, leave files and the Windows selection unchanged and check again in Status.\n';

const noFile = (folder) => `No "Azeroth Aquarium.scr" was found in ${folder}.`;
const stopped = 'Removal stopped. ';
const keep = ' Leave files and the Windows selection unchanged.';
const retry = keep + ' Resolve the problem and check again in Status.';
const policyWarning = 'Windows policy may control the screensaver or could not be checked.' + keep + ' Ask your administrator before retrying.';
const uncertain = 'The Windows selection changed or could not be verified.' + retry;
const unreadable = 'Spyglass could not read the Windows screensaver setting.' + retry;

const WENT = {
  dialog: () => ['Windows\' own screensaver dialog is opening, with Azeroth Aquarium chosen. Set how long to wait there, then press OK. Its small '
    + 'preview stays blank.', 'info'],
  noDialog: () => ['Windows could not open screensaver settings. '
    + 'Close screensaver settings and try "Use as screensaver" again in Status.', 'error'],
  installation: () => ['Spyglass could not verify this installation. '
    + 'Leave the files and Windows selection alone. Quit all copies. Startup can replace the screensaver. '
    + 'Before restarting, check that it belongs to this app. If unsure, stop.', 'error'],
  folder: (folder) => [`Spyglass could not install the screensaver in ${folder}. `
    + 'Quit the app. Extract a fresh copy into an empty writable folder outside WoW. Start it there and try again.', 'error'],
  staging: () => ['Installation stopped. Spyglass could not verify the temporary screensaver file. '
    + 'Leave all files and the Windows selection unchanged. Check folder access before trying again.', 'error'],
  occupied: () => ['Installation stopped because a file already exists. '
    + 'Leave all files in place. Try "Use as screensaver" again when other installations have finished.', 'warn'],
  ready: (folder) => ['Spyglass verified this copy of "Azeroth Aquarium.scr". Windows did not have it selected at the time of the check.' + checkFolder(folder)
    + 'If the checks still agree, note the folder and file name. Then quit all copies and close screensaver settings. Use Quit in each tray menu. Without a tray icon, close every Status and tank window.\n'
    + 'In File Explorer, show file name extensions. Confirm the folder above and the exact name. If anything changed or you are unsure, stop. Delete only "Azeroth Aquarium.scr". '
    + 'Leave the folder and all other files in place.', 'info'],
  selected: (folder) => ['Windows had this copy of "Azeroth Aquarium.scr" selected. The check left the selection and files unchanged.' + checkFolder(folder)
    + 'If the checks still agree, open Screen Saver Settings in Windows. If this copy is still selected, choose (None) or another screensaver and click OK. '
    + 'If it changed or you are unsure, leave the selection alone. Keep all files in place. Close Screen Saver Settings and retry Remove screensaver in Status.', 'warn'],
  absent: (folder) => [noFile(folder) + ' There is no screensaver file to delete here. Leave other copies and the Windows selection alone.', 'info'],
  gone: (folder) => [stopped + noFile(folder) + ' Spyglass found it earlier in this session.' + keep, 'warn'],
  missing: (folder) => [stopped + noFile(folder) + ' ' + uncertain, 'warn'],
  missingRegistry: (folder) => [stopped + noFile(folder) + ' ' + unreadable, 'error'],
  missingPolicy: (folder) => [stopped + noFile(folder) + ' ' + policyWarning, 'error'],
  policy: () => [stopped + policyWarning, 'error'],
  restart: () => [stopped + 'Spyglass could not verify the original app and folder.' + keep
    + ' Startup can replace an existing screensaver. Quit all copies. Verify the app, folder and any existing screensaver before restarting.', 'error'],
  localFile: (folder) => [stopped + `Spyglass could not verify that "Azeroth Aquarium.scr" in ${folder} belongs to this app.` + retry, 'error'],
  unverified: () => [stopped + uncertain, 'warn'],
  registry: () => [stopped + unreadable, 'error'],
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
