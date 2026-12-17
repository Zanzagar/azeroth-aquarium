// The status panel's controls: each status from main fills the page, and each control makes its one call on the bridge
// (src/main/preload.js). The words are status-text.js's, the colours palette.js's.
import { FONT_COLORS, WATER } from './palette.js';
import { panelText } from './status-text.js';

const COLOURS = {
  '--gold': FONT_COLORS.normal,
  '--text': FONT_COLORS.highlight,
  '--red': FONT_COLORS.red,
  '--water-top': WATER.day.top,
  '--water-bottom': WATER.day.bottom,
};
const OPTIONS = ['alwaysOnTop', 'borderless', 'noFocus'];

// createPanel(document, host): host is the bridge, window.aaq.
export function createPanel(document, host) {
  const get = (id) => document.getElementById(id);
  let last = null; // the last status shown
  let accountsShown = null;

  function showAccounts(accounts) {
    const list = JSON.stringify(accounts);
    if (list === accountsShown) return;
    accountsShown = list;
    get('accounts').hidden = accounts.length === 0;
    get('account').replaceChildren(...accounts.map(({ file, name, chosen }) => {
      const option = document.createElement('option');
      option.value = file;
      option.textContent = name;
      option.selected = chosen;
      return option;
    }));
  }

  function show(status) {
    last = status;
    const words = panelText(status);
    get('as-of').textContent = words.asOf;
    get('export').textContent = words.export;
    Object.assign(get('export').dataset, { state: String(status.state), tone: words.tone });
    get('save').textContent = words.save;
    get('wow').textContent = words.wow;
    get('addon').textContent = words.addon;
    get('open-folder').disabled = status.save === null;
    showAccounts(words.accounts);
    for (const name of OPTIONS) get(name).checked = status.options[name];
  }

  // main answers true when it made the change, and sends the new status. When it refuses, the control goes back.
  async function ask(answer) {
    if (await answer || last === null) return;
    accountsShown = null;
    show(last);
  }

  for (const [name, colour] of Object.entries(COLOURS)) document.documentElement.style.setProperty(name, colour);
  get('show-tank').addEventListener('click', () => host.showTank());
  get('open-folder').addEventListener('click', () => host.openSaveFolder());
  get('account').addEventListener('change', ({ target }) => ask(host.chooseSave(target.value)));
  for (const name of OPTIONS) get(name).addEventListener('change', ({ target }) => ask(host.setOption(name, target.checked)));
  host.onStatus(show);
}
