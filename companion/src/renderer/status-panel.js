// The status panel's controls: each status from main fills the page, and each control makes its one call on the bridge
// (src/main/preload.js). The words are status-text.js's, the colours palette.js's.
import { FONT_COLORS, WATER } from './palette.js';
import { FOLDER_PROBLEM, panelText } from './status-text.js';

const COLOURS = {
  '--gold': FONT_COLORS.normal,
  '--text': FONT_COLORS.highlight,
  '--red': FONT_COLORS.red,
  '--water-top': WATER.day.top,
  '--water-bottom': WATER.day.bottom,
};
const OPTIONS = ['alwaysOnTop', 'borderless', 'noFocus'];
const LOOKS = ['2d', 'moonbell'];

// createPanel(document, host): host is the bridge, window.aaq.
export function createPanel(document, host) {
  const get = (id) => document.getElementById(id);
  let last = null; // the last status shown

  // A picker, and the line it is on, which hides when there is no choice. An unchanged list is left alone, so that an open
  // picker does not close.
  function createPicker(id, line) {
    let shown = null;
    return {
      show(choices) {
        const list = JSON.stringify(choices);
        if (list === shown) return;
        shown = list;
        get(line).hidden = choices.length === 0;
        get(id).replaceChildren(...choices.map(({ value, name, chosen }) => {
          const option = document.createElement('option');
          option.value = value;
          option.textContent = name;
          option.selected = chosen;
          return option;
        }));
      },
      forget() { shown = null; },
    };
  }

  const accounts = createPicker('account', 'accounts');
  const displays = createPicker('screensaverDisplay', 'displays');

  function showScreensaver(went) {
    const note = get('screensaver-note');
    const text = went ? went.text : '';
    note.hidden = went === null;
    if (text === note.textContent) return;
    note.textContent = text;
    note.dataset.tone = went ? went.tone : 'info';
    if (went) note.scrollIntoView({ block: 'nearest' });
  }

  const remove = get('remove-screensaver');

  // Whether the save's folder opened, the last time it was asked for.
  function showFolder(opened) {
    get('folder-note').textContent = opened ? '' : FOLDER_PROBLEM;
    get('folder-note').hidden = opened;
  }

  function show(status) {
    if (status.save?.file !== last?.save?.file) showFolder(true); // what was said was of another one
    // A failed save can leave a pending selection in an otherwise unchanged list.
    if (status.settingsReadOnly && !last?.settingsReadOnly) displays.forget();
    last = status;
    const words = panelText(status);
    get('as-of').textContent = words.asOf;
    get('export').textContent = words.export;
    Object.assign(get('export').dataset, { state: String(status.state), tone: words.tone });
    get('settings-note').textContent = words.settingsWarning;
    get('settings-note').hidden = !words.settingsWarning;
    get('save').textContent = words.save;
    get('wow').textContent = words.wow;
    get('addon').textContent = words.addon;
    get('open-folder').disabled = status.save === null;
    accounts.show(words.accounts.map(({ file, name, chosen }) => ({ value: file, name, chosen })));
    // The screensaver runs separately and can only read a saved choice.
    get('screensaverDisplay').disabled = !!status.settingsReadOnly;
    displays.show(words.displays.map(({ id, name, chosen }) => ({ value: id, name, chosen })));
    get('displays-note').textContent = words.displaysNote;
    get('displays-note').hidden = !words.displaysNote;
    remove.disabled = Boolean(status.screensaver.repairPending);
    remove.textContent = remove.disabled ? 'Remove screensaver (waiting for startup)' : 'Remove screensaver';
    showScreensaver(words.screensaver);
    const trayNote = get('tray-note');
    trayNote.hidden = !status.noTray;
    for (const name of ['borderless', 'noFocus']) {
      get(name).disabled = Boolean(status.noTray && status.settingsReadOnly);
    }
    if (status.noTray) {
      trayNote.textContent = status.settingsReadOnly
        ? 'Borderless and Do not take focus are unavailable without a tray icon. This window keeps its close button.'
        : 'This window keeps its close button. Saved choices for Borderless and Do not take focus apply next time the viewer has a tray icon.';
    }
    for (const name of OPTIONS) get(name).checked = status.options[name];
    // With 2D main says nothing of looks. That is a pick of the player's: without one it names the standard look.
    for (const name of LOOKS) get(`look-${name}`).checked = name === (status.look?.chosen ?? '2d');
    get('look-note').textContent = words.lookProblem;
    get('look-note').hidden = !words.lookProblem;
  }

  // main answers true when it made the change, and sends the new status. When it refuses, the control goes back.
  async function ask(answer) {
    if (await answer || last === null) return;
    accounts.forget();
    displays.forget();
    show(last);
  }

  for (const [name, colour] of Object.entries(COLOURS)) document.documentElement.style.setProperty(name, colour);
  get('show-tank').addEventListener('click', () => host.showTank());
  let folderAsks = 0;
  get('open-folder').addEventListener('click', async () => {
    const mine = ++folderAsks;
    const asked = last?.save?.file;
    const opened = await host.openSaveFolder();
    // The answer to the latest click counts, and only for the save that it was about.
    if (mine === folderAsks && last?.save?.file === asked) showFolder(opened);
  });
  get('account').addEventListener('change', ({ target }) => ask(host.chooseSave(target.value || null))); // '' is Newest save
  for (const name of OPTIONS) get(name).addEventListener('change', ({ target }) => ask(host.setOption(name, target.checked)));
  // A click, not a change: choosing the look that is chosen already is how a player tries it again after an error. The keys
  // that move between the two give a click as well.
  for (const name of LOOKS) get(`look-${name}`).addEventListener('click', () => ask(host.setOption('look', name)));
  get('screensaverDisplay').addEventListener('change', ({ target }) => ask(host.setOption('screensaverDisplay', target.value)));
  get('use-screensaver').addEventListener('click', () => host.installScreensaver());
  remove.addEventListener('click', () => {
    if (last && !remove.disabled) return host.removeScreensaver();
  });
  host.onStatus(show);
}
