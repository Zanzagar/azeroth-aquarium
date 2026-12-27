// The status panel's words (asap-plan.md section 3.1): what the save, the copy on show, WoW and the addon are doing, in
// plain English. Pure: status is what main tells the panel (src/main/shell.js, panelStatus).
import { localTime, savedOnPc } from './banner.js';

const DAMAGED = new Set(['torn', 'checksum', 'corrupt']);

// "HH:MM" of the copy's save, or null when there is no copy or no clock could show it.
const timeOf = (copy) => (copy ? localTime(savedOnPc(copy)) : null);

// Another account's copy may be on show until the save watched now has been read well once (main/poller.js). Then it says whose.
function asOf(copy, save) {
  if (!copy) return 'No save read yet';
  const time = timeOf(copy);
  const from = copy.account === save?.account ? '' : `, from account ${copy.account}`;
  return (time ? `As of ${time} (save ${copy.seq})` : `Save ${copy.seq}`) + from;
}

// How the export reads, and the tone that colours it: info, warn or error.
function exportText({ state, stale, copy }) {
  const time = timeOf(copy);
  const keeping = copy ? `: keeping the copy${time ? ` from ${time}` : ''}.` : '';
  if (state === null) return ['Reading the save...', 'info'];
  if (state === 'missing') {
    return [copy ? `No export there now${keeping} Log out or /reload with the new addon to save again.` : 'No export yet: log out or /reload once with the new addon.', 'warn'];
  }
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

// Said after those words while the last good copy could not be stored. The tank on show is right, but another start may not have it.
const NO_BACKUP = ' The backup of this tank (last-good.json) could not be stored yet. If the save cannot be read after a restart, an older tank may show, or none.';

// The ways to choose the save: the newest one, which has no file of its own here, or an account. The account watched is always
// among them, its file there or not. With one account there is a choice only when it was picked: the way back.
function accountsOf({ save, saves, pinned }) {
  const all = save && !saves.some((s) => s.file === save.file) ? [save, ...saves] : saves;
  if (!pinned && all.length < 2) return [];
  return [{ file: '', name: 'Newest save', chosen: !pinned },
    ...all.map(({ file, account }) => ({ file, name: account, chosen: pinned && file === save?.file }))];
}

// How "Use as screensaver" or "Remove screensaver" went, and what to do next.
const checkFolder = (folder) => `\n${folder}\n`
  + 'Check that this is the intended folder. Stop if it differs, if the file or selection changed, if policy applies or if you are unsure. '
  + 'In that case, leave files and the Windows selection unchanged and check again in Status.\n';

const noFile = (folder) => `No "AzerothAquarium.scr" was found in ${folder}.`;
const stopped = 'Removal stopped. ';
const keep = ' Leave files and the Windows selection unchanged.';
const retry = keep + ' Resolve the problem and check again in Status.';
const policyWarning = 'Windows policy may control the screensaver or could not be checked.' + keep + ' Ask your administrator before retrying.';
const uncertain = 'The Windows selection changed or could not be verified.' + retry;
const unreadable = 'Spyglass could not read the Windows screensaver setting.' + retry;

// A start replaces whatever is at the .scr name, which another program may have taken.
// Windows hides the extensions it knows unless told otherwise. Then this file and the app are both "AzerothAquarium", so a text
// that sends the player to either one first says to show them, unless only one can be there.
const lookFirst = 'Quit all copies. In File Explorer, show file name extensions, because the app and the screensaver differ only in those. First look at "AzerothAquarium.scr" in that folder. '
  + 'If it may not be from this app, move it to another folder, because starting AzerothAquarium.exe replaces it. ';

// Windows names a screensaver after its file.
const dialog = 'Windows\' own screensaver dialog is opening, with AzerothAquarium chosen. Set how long to wait there, then press OK. Its small '
  + 'preview stays blank.';

const WENT = {
  dialog: () => [dialog, 'info'],
  // The path has a space, so Windows may put it in quotes and then never start it by itself (main/install.js).
  dialogSpace: () => [dialog + ' If the screensaver does not start by itself, quit all copies, move the app to a folder without spaces in its path '
    + 'and press "Use as screensaver" there.', 'info'],
  noDialog: () => ['Windows could not open screensaver settings. '
    + 'Close screensaver settings and try "Use as screensaver" again in Status.', 'error'],
  installation: () => ['Spyglass could not verify this installation. '
    + 'Leave the files and Windows selection alone. Quit all copies. Startup can replace the screensaver. '
    + 'Show file name extensions in File Explorer. Before restarting, check that the screensaver belongs to this app. If unsure, stop.', 'error'],
  // It comes with settingsWarning (panelText), which says what to do.
  settings: () => ['Spyglass cannot make or update the screensaver while it cannot use settings.json, because that file says where WoW is, and Spyglass never writes there. '
    + 'Do what the settings warning at the top of Status says. Then try "Use as screensaver" again.', 'error'],
  folder: (folder) => [`Spyglass could not install the screensaver in ${folder}. `
    + 'Quit the app. Extract a fresh copy into an empty writable folder outside WoW, on an NTFS drive of this PC, with a short path. '
    + 'A folder that OneDrive or a similar service keeps in sync may not work. %LOCALAPPDATA%\\Programs does. Start it there and try again.', 'error'],
  occupied: (folder) => [`Another file got the name "AzerothAquarium.scr" in ${folder} first. This copy left it alone. `
    + 'Show file name extensions in File Explorer. If that file is not from another copy of this app, move only "AzerothAquarium.scr" to another folder. Then quit all copies, start AzerothAquarium.exe and try again.', 'warn'],
  held: () => ['Windows was not asked to use the screensaver yet. Another copy of the app may still be working on it, because '
    + '"AzerothAquarium.scr.previous" is in use or cannot be opened. Try "Use as screensaver" again in a moment.', 'warn'],
  inUse: (folder) => ['Nothing changed. The app\'s files are in use. The older screensaver or its settings may be open, or another program may be reading them. '
    + `Quit all copies and close screensaver settings. Then show file name extensions in File Explorer, start AzerothAquarium.exe in ${folder} and try "Use as screensaver" there.`, 'warn'],
  helper: () => ['Nothing changed. Windows did not load the part of Spyglass that installs the screensaver. '
    + 'Security software or a full temporary folder can cause this. Quit all copies, show file name extensions in File Explorer, start AzerothAquarium.exe and try again.', 'error'],
  restored: () => ['Spyglass could not put the new screensaver in place, so the older one was put back. Quit all copies, show file name extensions in File Explorer, start AzerothAquarium.exe and try again. '
    + 'If this repeats, Windows or your security software may refuse it in this folder. Extract a fresh copy into an empty folder under %LOCALAPPDATA%\\Programs and start it there.', 'error'],
  denied: () => ['Nothing changed. Windows did not let Spyglass write to the screensaver or the app. One of them may be read-only, or another Windows account may own them. '
    + 'If another account installed the app, it can give this one access to the folder. Then try again here. Otherwise quit all copies, show file name extensions in File Explorer and look at "AzerothAquarium.scr", if it is there. '
    + 'If it may not be from this app, move it to another folder. Clear "Read-only" in the properties of "AzerothAquarium.exe" and of a screensaver that is from this app. '
    + 'Then start AzerothAquarium.exe and try again. It replaces an older screensaver. If that does not help, Windows may not let you change this folder. '
    + 'Extract a fresh copy into an empty folder under %LOCALAPPDATA%\\Programs and start it there.', 'error'],
  blocked: () => ['Nothing changed. While Spyglass replaces a screensaver it needs the name "AzerothAquarium.scr.previous", and that name was taken or could not be checked. '
    + 'If no such file is there now, try "Use as screensaver" again.', 'warn'],
  backup: (folder) => [`Spyglass did not finish installing the screensaver in ${folder}. `
    + '"AzerothAquarium.scr" may be missing there, may be from another program or may not open. ' + lookFirst
    + 'Then start AzerothAquarium.exe and try "Use as screensaver" again.', 'error'],
  ready: (folder) => ['Spyglass verified this copy of "AzerothAquarium.scr". Windows did not have it selected at the time of the check.' + checkFolder(folder)
    + 'If the checks still agree, note the folder and file name. Then quit all copies and close screensaver settings. Use Quit in each tray menu. Without a tray icon, close every Status and tank window.\n'
    + 'In File Explorer, show file name extensions. Confirm the folder above and the exact name. If anything changed or you are unsure, stop. If other Windows accounts use this folder, stop. One of them may have this screensaver selected. Delete only "AzerothAquarium.scr". '
    + 'Leave the folder and all other files in place.', 'info'],
  selected: (folder) => ['Windows had this copy of "AzerothAquarium.scr" selected. The check left the selection and files unchanged.' + checkFolder(folder)
    + 'If the checks still agree, open Screen Saver Settings in Windows. If this copy is still selected, choose (None) or another screensaver and click OK. '
    + 'If it changed or you are unsure, leave the selection alone. Keep all files in place. Close Screen Saver Settings and retry Remove screensaver in Status.', 'warn'],
  absent: (folder) => [noFile(folder) + ' There is no screensaver file to delete here. Leave other copies and the Windows selection alone.', 'info'],
  gone: (folder) => [stopped + noFile(folder) + ' Spyglass found it earlier in this session.' + keep, 'warn'],
  missing: (folder) => [stopped + noFile(folder) + ' ' + uncertain, 'warn'],
  missingRegistry: (folder) => [stopped + noFile(folder) + ' ' + unreadable, 'error'],
  missingPolicy: (folder) => [stopped + noFile(folder) + ' ' + policyWarning, 'error'],
  policy: () => [stopped + policyWarning, 'error'],
  restart: () => [stopped + 'Spyglass could not verify the original app and folder.' + keep
    + ' Startup can replace an existing screensaver. Quit all copies. Show file name extensions in File Explorer. Verify the app, folder and any existing screensaver before restarting.', 'error'],
  localFile: (folder) => [stopped + `Spyglass could not verify that "AzerothAquarium.scr" in ${folder} belongs to this app.` + retry, 'error'],
  unverified: () => [stopped + uncertain, 'warn'],
  registry: () => [stopped + unreadable, 'error'],
  atWork: () => [stopped + 'Another copy of the app may be working on the screensaver, because "AzerothAquarium.scr.previous" is in use or cannot be opened.' + keep
    + ' Check again in Status in a moment. If that does not help, quit all copies, show file name extensions in File Explorer, start AzerothAquarium.exe and check once more. If it stays, this Windows account may not open that file. The account that installed the app can give it access. Then check again here.', 'warn'],
  outdated: (folder) => [`"AzerothAquarium.scr" in ${folder} changed after the check. Do not delete anything on the advice given before.` + keep + ' Press "Remove screensaver" to check again.', 'warn'],
  windowsOnly: () => ['Only the Windows app can be a screensaver.', 'error'],
};

// What stands at the name an update keeps the older screensaver under (main/install.js, earlier()). It is never ours to delete
// later: a new start cannot know whose file it is. The words must fit the result above them.
const EARLIER = '"AzerothAquarium.scr.previous"';
const makeRoom = `${lookFirst}Then move only ${EARLIER} to another folder, start AzerothAquarium.exe and press "Use as screensaver".`;
const KEPT = {
  checked: (folder) => `The screensaver in place was checked. Another file is beside it in ${folder} as ${EARLIER}. It may be your earlier screensaver. Spyglass cannot update the screensaver while it is there. `
    + 'If you know that file, quit all copies and delete only that one in File Explorer. If you are unsure, move it to another folder.',
  spare: (folder) => `Another file is beside the screensaver in ${folder} as ${EARLIER}. It may be your earlier screensaver. Spyglass cannot update the screensaver while it is there. `
    + 'If you want this screensaver, press "Use as screensaver", which checks it as well. Once that succeeds and you know the other file, quit all copies and delete only that one in File Explorer. '
    + 'If you are unsure, move it to another folder.',
  waiting: (folder) => `${EARLIER} in ${folder} keeps Spyglass from updating the screensaver. It may be your earlier screensaver. ${makeRoom}`,
  only: (folder) => `There is no "AzerothAquarium.scr" in ${folder}. An update may not have finished, or someone removed it. Another file is there as ${EARLIER}. It may be your earlier screensaver. `
    + 'To have the screensaver again, quit all copies, start AzerothAquarium.exe and press "Use as screensaver". If you removed it on purpose, you can delete the other file too, but only if you know it.',
  unknown: (folder) => `Something at ${EARLIER} in ${folder} keeps Spyglass from updating the screensaver, and Spyglass cannot tell what it is. If you are unsure, change nothing. ${makeRoom}`,
  unseen: (folder) => `A file ${EARLIER} is in ${folder}, but Spyglass could not look at "AzerothAquarium.scr" beside it. Leave both alone. Show file name extensions in File Explorer and make sure that this Windows account can open both files.`,
  unread: (folder) => `Spyglass could not find out whether there is a file ${EARLIER} in ${folder}. Make sure that this Windows account can open that folder. Until then Spyglass cannot update the screensaver.`,
};
const leaveIt = (folder) => `Leave ${EARLIER} in ${folder} alone as well.`;
const keepIt = (folder) => `Keep ${EARLIER} in ${folder} until "Use as screensaver" succeeds. It may be your earlier screensaver.`;
// An update needs that name, so there the file can only be kept somewhere else.
const moveIt = (folder) => `${EARLIER} in ${folder} may be your earlier screensaver, so keep it, but not there. ${makeRoom}`;
// Remove never looked at that file, so it has no advice about it.
const notChecked = (folder, earlier) => (earlier === 'unread' ? `Spyglass could not find out whether ${EARLIER} is also in ${folder}.`
  : `${EARLIER} is also in ${folder}. Spyglass did not check it. Leave it in place.`);
// This folder will not do, so nothing here is worth another try.
const elsewhere = (folder, earlier) => (earlier === 'unread' ? notChecked(folder, earlier)
  : earlier === 'unknown' ? `Spyglass cannot tell what ${EARLIER} in ${folder} is. Leave it alone.`
  : `${EARLIER} in ${folder} may be your earlier screensaver. Leave it there until the screensaver works in the new folder.`);
// When it stays in the way of the last check before the dialog.
const freeIt = `If that does not help, quit all copies, move ${EARLIER} to another folder, show file name extensions in File Explorer and start AzerothAquarium.exe again. If Windows does not let you, the account that installed the app can give this one access to the folder. Then try again here.`;
const afterFailure = { checked: keepIt, spare: keepIt, only: keepIt, waiting: moveIt, unknown: KEPT.unknown, unread: KEPT.unread, unseen: KEPT.unseen };
const NOTE_AFTER = {
  installation: (folder, earlier) => (earlier === 'unread' ? KEPT.unread : leaveIt)(folder), // its own words are to leave the files alone
  held: (folder, earlier) => (['unread', 'unseen', 'unknown'].includes(earlier) ? KEPT[earlier](folder) : freeIt),
  folder: elsewhere,
  ...Object.fromEntries(['backup', 'restored'].map((outcome) => [outcome, (folder, earlier) => afterFailure[earlier](folder)])),
  ...Object.fromEntries(['ready', 'absent', 'selected', 'gone', 'missing', 'missingRegistry', 'missingPolicy', 'policy', 'restart', 'localFile', 'unverified', 'registry', 'atWork', 'outdated']
    .map((outcome) => [outcome, notChecked])),
};

function screensaverText({ outcome, folder, earlier }) {
  const [text, tone] = outcome === null ? [null, 'info'] : WENT[outcome](folder);
  if (!earlier) return outcome === null ? null : { text, tone };
  const about = NOTE_AFTER[outcome] ?? KEPT[earlier];
  const note = about(folder, earlier);
  // The result of a removal check keeps its own tone: the guides ask for one without a warning.
  return { text: text === null ? note : `${text}\n${note}`, tone: tone === 'info' && about !== notChecked ? 'warn' : tone };
}

// Why the tank is in 2D instead of the reef (shell.js, panelLook). The reef is the standard look, so the player may never have
// picked it, and it is marked already: to try again takes a click on it.
const LOOK_PROBLEMS = {
  loading: 'The reef is still loading. The tank is in 2D until then.',
  unsupported: 'This PC\'s graphics cannot draw the reef, so the tank is in 2D.',
  slow: 'This PC is too slow for the reef, so the tank is in 2D. Choose 2D to keep it that way, or click Moonbell reef to try again.',
  failed: 'The reef stopped with an error, so the tank is in 2D. Click Moonbell reef to try again.',
};

// Said under the button that was to open the save's folder.
export const FOLDER_PROBLEM = 'Windows could not open this save\'s folder. It may not be there any more, or this Windows account may not open it.';

function saveText({ save, wowFolder, settingsFile, settingsReadOnly }) {
  if (save) return save.file;
  const missing = `None found in ${wowFolder}.`;
  if (settingsReadOnly) return missing;
  // A backslash in a JSON string would start an escape.
  return `${missing} If WoW Forever is somewhere else, quit the companion and set `
    + `"wowFolder" in ${settingsFile}, with forward slashes, such as "wowFolder": "D:/World of Warcraft/_forever_". Then show file name extensions in File Explorer and start AzerothAquarium.exe again.`;
}

// panelText(status) -> { settingsWarning, save, accounts, asOf, export, tone, wow, addon, lookProblem, displays, displaysNote,
// screensaver }. displays is empty when there is no choice, lookProblem when nothing is wrong, displaysNote when nothing is
// missing from displays, and screensaver null until something was asked.
export function panelText(status) {
  const [words, tone] = exportText(status);
  return {
    settingsWarning: status.settingsReadOnly
      ? `Settings unavailable at ${status.settingsFile}. Settings changes apply only to this session. Choose Quit in the viewer tray menu. Close all screensaver settings and tank windows. With no tray, close every Status and tank window. For a newer settings file, update Spyglass instead of changing its version. For a link, check the target. Repair the file or restore access. Then show file name extensions in File Explorer and restart with AzerothAquarium.exe. Use a UTF-8 JSON object with at most one leading byte-order mark. In a new file, omit "v" or use the number 1, without quotes.`
      : status.settingsPending
        ? 'Settings are not saved yet. Spyglass will retry within a minute. Until then the screensaver uses the last saved account, the last saved look or else the Moonbell reef, and the last saved display or else the primary display.'
        : '',
    save: saveText(status),
    accounts: accountsOf(status),
    asOf: asOf(status.copy, status.save),
    export: status.backupPending ? words + NO_BACKUP : words,
    tone: status.backupPending && tone === 'info' ? 'warn' : tone,
    wow: status.wow === null ? 'Unknown' : status.wow ? 'Running' : 'Not running',
    addon: status.addon ?? 'Not found',
    lookProblem: LOOK_PROBLEMS[status.look?.problem] ?? '',
    displays: status.screensaver.displays.length < 2 ? [] : status.screensaver.displays,
    displaysNote: status.screensaver.stacked ? 'One tank across all displays needs them side by side. In Windows, one of yours is above or below another.' : '',
    screensaver: screensaverText(status.screensaver),
  };
}
