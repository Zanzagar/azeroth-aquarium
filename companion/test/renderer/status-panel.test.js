'use strict';
// The status panel's page (src/renderer/status.html, status.css, status.js and status-panel.js): what it shows of each
// status, and which call of the preload's bridge each control makes (asap-plan.md section 3.1). The controls run on a
// stand-in for the document; a static test ties their ids to the HTML, and the headless smoke opens the real page.
// Evidence: WSL-verified; how it looks on Windows is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const RENDERER = path.resolve(__dirname, '..', '..', 'src', 'renderer');
const read = (name) => fs.readFileSync(path.join(RENDERER, name), 'utf8');
const load = () => import(path.join(RENDERER, 'status-panel.js'));

const FILE = 'C:\\WoW\\WTF\\Account\\KEEPER\\SavedVariables\\AzerothAquarium.lua';
const SECOND = FILE.replace('KEEPER', 'SECOND');
const STATUS = { state: 'ok', stale: false, copy: { account: 'KEEPER', savedAt: 1795010703, clockOffset: 3, seq: 12 }, save: { account: 'KEEPER', file: FILE },
  saves: [{ account: 'KEEPER', file: FILE }], pinned: false, wowFolder: 'C:\\WoW', settingsFile: 'C:\\settings.json', wow: false, addon: 'dev',
  options: { alwaysOnTop: true, borderless: false, noFocus: false },
  screensaver: { displays: [{ id: '5', name: 'Display, 1920 x 1080 (primary)', chosen: true }], folder: 'C:\\Apps', outcome: null } };
const SEVERAL = { ...STATUS, saves: [{ account: 'SECOND', file: SECOND }, { account: 'KEEPER', file: FILE }] };
const TWO_DISPLAYS = [{ id: '1', name: 'DELL S2721DGF, 2560 x 1440', chosen: false }, { id: '5', name: 'Display, 1920 x 1080 (primary)', chosen: true }];

class FakeElement {
  constructor(tag) { Object.assign(this, { tag, textContent: '', hidden: false, disabled: false, checked: false, value: '', selected: false,
    dataset: {}, children: [], listeners: {}, rebuilt: 0, broughtIntoView: 0, style: { set: {}, setProperty(name, value) { this.set[name] = value; } } }); }

  addEventListener(name, listener) { this.listeners[name] = listener; }
  scrollIntoView() { this.broughtIntoView += 1; }
  replaceChildren(...children) { this.children = children; this.rebuilt += 1; this.value = children.find((c) => c.selected)?.value ?? ''; }
  fire(name) { return this.listeners[name]({ target: this }); }
}

async function setUp({ answer = true, answers = {} } = {}) {
  process.env.TZ = 'UTC';
  const ids = new Map();
  const document = {
    documentElement: new FakeElement('html'),
    getElementById: (id) => { if (!ids.has(id)) ids.set(id, new FakeElement(id)); return ids.get(id); },
    createElement: (tag) => new FakeElement(tag),
  };
  const calls = [];
  let onStatus;
  const host = { onStatus: (cb) => { onStatus = cb; } };
  for (const name of ['showTank', 'openStatus', 'quit', 'chooseSave', 'openSaveFolder', 'setOption', 'installScreensaver', 'removeScreensaver']) {
    host[name] = async (...args) => { calls.push([name, ...args]); return name in answers ? answers[name]() : answer; };
  }
  const { createPanel } = await load();
  createPanel(document, host);
  return { get: document.getElementById, root: document.documentElement, ids, calls, show: (status) => onStatus(status) };
}

test('a status fills every line of the panel', async () => {
  const { get, show } = await setUp();
  show(STATUS);
  assert.equal(get('as-of').textContent, 'As of 14:05 (save 12)');
  assert.equal(get('export').textContent, 'Up to date. It changes each time you log out or /reload.');
  assert.deepEqual(get('export').dataset, { state: 'ok', tone: 'info' });
  assert.equal(get('save').textContent, FILE);
  assert.equal(get('wow').textContent, 'Not running');
  assert.equal(get('addon').textContent, 'dev');
  assert.deepEqual(['alwaysOnTop', 'borderless', 'noFocus'].map((id) => get(id).checked), [true, false, false]);
  assert.equal(get('open-folder').disabled, false);
  show({ ...STATUS, state: 'torn', save: null, saves: [], copy: null, options: { alwaysOnTop: false, borderless: true, noFocus: true } });
  assert.deepEqual(get('export').dataset, { state: 'torn', tone: 'error' });
  assert.deepEqual(['alwaysOnTop', 'borderless', 'noFocus'].map((id) => get(id).checked), [false, true, true]);
  assert.equal(get('open-folder').disabled, true, 'there is no folder to open');
});

test('Status explains the tray fallback without hiding the saved window choices', async () => {
  const { get, show } = await setUp();
  const note = get('tray-note');
  show(STATUS);
  assert.equal(note.hidden, true);
  show({ ...STATUS, noTray: true });
  assert.equal(note.hidden, false);
  assert.match(note.textContent, /Borderless.*Do not take focus.*next.*tray/i);
  show({ ...STATUS, noTray: true, settingsReadOnly: true });
  assert.match(note.textContent, /unavailable.*tray/i);
  assert.doesNotMatch(note.textContent, /next/i);
  show({ ...STATUS, noTray: true, settingsPending: true });
  assert.match(note.textContent, /saved/i);
});

test('the panel explains session-only settings with and without a WoW save', async () => {
  const { get, show } = await setUp();
  const note = get('settings-note');
  for (const save of [STATUS.save, null]) {
    show({ ...STATUS, save, settingsReadOnly: true });
    assert.equal(note.hidden, false);
    assert.match(note.textContent, /C:\\settings\.json.*only to this session.*repair.*restart/i);
    assert.ok(note.textContent.includes('In a new file, omit "v" or use the number 1, without quotes.'));
    assert.ok(note.textContent.includes('For a newer settings file, update Spyglass instead of changing its version.'));
    assert.match(note.textContent, /UTF-8 JSON object.*one leading byte-order mark/);
    assert.match(note.textContent, /Quit.*tray.*tank window/i);
    assert.doesNotMatch(note.textContent, /hard link|\{\}/i); // a drive without them saves as any other
    assert.match(note.textContent, /no tray.*Status.*tank/i);
    assert.match(note.textContent, /quit.*viewer.*screensaver settings.*link.*target/i);
    assert.equal(get('screensaverDisplay').disabled, true);
    assert.equal(get('save').textContent, save ? FILE : 'None found in C:\\WoW.');
    assert.equal(get('export').dataset.tone, 'info');
  }
  show(STATUS);
  assert.equal(note.hidden, true);
  assert.equal(get('screensaverDisplay').disabled, false);
  assert.equal(note.textContent, '');
});

// The names in the account picker, and the entries marked as chosen. The stand-in's value is '' both for Newest save and when nothing
// is marked, so the marks are what counts.
const accountsIn = (get) => get('account').children.map((o) => o.textContent);
const chosenIn = (get) => get('account').children.filter((o) => o.selected).map((o) => o.textContent);

test('the account picker is hidden until there is a choice, then has Newest save and every account, with the chosen one picked', async () => {
  const { get, show } = await setUp();
  show(STATUS);
  assert.equal(get('accounts').hidden, true);
  show(SEVERAL);
  assert.equal(get('accounts').hidden, false);
  assert.deepEqual(get('account').children.map((o) => [o.tag, o.value, o.textContent, o.selected]),
    [['option', '', 'Newest save', true], ['option', SECOND, 'SECOND', false], ['option', FILE, 'KEEPER', false]]);
  const { rebuilt } = get('account');
  show({ ...SEVERAL, wow: true });
  show({ ...SEVERAL, save: { account: 'SECOND', file: SECOND } });
  assert.equal(get('account').rebuilt, rebuilt, 'an unchanged list is left alone, so an open picker does not close');
  show({ ...SEVERAL, pinned: true });
  assert.deepEqual([get('account').rebuilt, chosenIn(get)], [rebuilt + 1, ['KEEPER']]);
});

test('a lone picked account keeps the picker on show, with the way back to Newest save', async () => {
  const { get, show } = await setUp();
  for (const saves of [STATUS.saves, []]) { // its file there or not
    show({ ...STATUS, saves, pinned: true });
    assert.deepEqual([get('accounts').hidden, accountsIn(get), chosenIn(get)], [false, ['Newest save', 'KEEPER'], ['KEEPER']]);
  }
  show(STATUS);
  assert.equal(get('accounts').hidden, true);
});

test('picking an account asks for its save, and Newest save for none; the buttons ask for theirs', async () => {
  const { get, calls, show } = await setUp();
  show(SEVERAL);
  get('account').value = SECOND;
  await get('account').fire('change');
  show({ ...SEVERAL, pinned: true });
  get('account').value = '';
  await get('account').fire('change');
  await get('show-tank').fire('click');
  await get('open-folder').fire('click');
  assert.deepEqual(calls, [['chooseSave', SECOND], ['chooseSave', null], ['showTank'], ['openSaveFolder']]);
});

test('each option\'s box sends its own name and whether it is ticked', async () => {
  const { get, calls, show } = await setUp();
  show(STATUS);
  for (const [id, checked] of [['alwaysOnTop', false], ['borderless', true], ['noFocus', true]]) {
    get(id).checked = checked;
    await get(id).fire('change');
  }
  assert.deepEqual(calls, [['setOption', 'alwaysOnTop', false], ['setOption', 'borderless', true], ['setOption', 'noFocus', true]]);
});

test('the display picker is hidden until there is a choice, then names every display with the tank\'s one picked', async () => {
  const { get, show, calls } = await setUp();
  show(STATUS);
  assert.equal(get('displays').hidden, true);
  const two = { ...STATUS, screensaver: { ...STATUS.screensaver, displays: TWO_DISPLAYS } };
  show(two);
  assert.equal(get('displays').hidden, false);
  assert.deepEqual(get('screensaverDisplay').children.map((o) => [o.tag, o.value, o.textContent, o.selected]),
    [['option', '1', 'DELL S2721DGF, 2560 x 1440', false], ['option', '5', 'Display, 1920 x 1080 (primary)', true]]);
  const { rebuilt } = get('screensaverDisplay');
  show({ ...two, wow: true });
  assert.equal(get('screensaverDisplay').rebuilt, rebuilt, 'an unchanged list is left alone, so an open picker does not close');
  get('screensaverDisplay').value = '1';
  await get('screensaverDisplay').fire('change');
  assert.deepEqual(calls, [['setOption', 'screensaverDisplay', '1']]);
});

test('all displays as one tank is one more entry of the display picker, and where they are above one another a line says why it is missing', async () => {
  const { get, show, calls } = await setUp();
  const withDisplays = (displays, stacked) => ({ ...STATUS, screensaver: { ...STATUS.screensaver, displays, stacked } });
  show(withDisplays([...TWO_DISPLAYS, { id: 'all', name: 'Both displays, as one tank', chosen: false }], false));
  assert.deepEqual(get('screensaverDisplay').children.map((o) => [o.value, o.textContent]).at(-1), ['all', 'Both displays, as one tank']);
  assert.equal(get('displays-note').hidden, true);
  get('screensaverDisplay').value = 'all';
  await get('screensaverDisplay').fire('change');
  assert.deepEqual(calls, [['setOption', 'screensaverDisplay', 'all']]);
  show(withDisplays(TWO_DISPLAYS, true));
  assert.deepEqual([get('displays-note').hidden, /side by side/.test(get('displays-note').textContent)], [false, true]);
  show(STATUS);
  assert.deepEqual([get('displays-note').hidden, get('displays-note').textContent], [true, '']);
});

test('the screensaver\'s two buttons ask for theirs, and how it went shows under them, in colour and in words', async () => {
  const { get, show, calls } = await setUp();
  show(STATUS);
  assert.equal(get('screensaver-note').hidden, true);
  await get('use-screensaver').fire('click');
  await get('remove-screensaver').fire('click');
  assert.deepEqual(calls, [['installScreensaver'], ['removeScreensaver']]);
  for (const [outcome, tone, words] of [
    ['folder', 'error', /extract a fresh copy into an empty writable folder outside WoW/i],
    ['ready', 'info', /Stop if .*changed.*quit all copies.*File Explorer.*unsure, stop.*Delete only "AzerothAquarium\.scr"/s],
  ]) {
    show({ ...STATUS, screensaver: { ...STATUS.screensaver, outcome } });
    const note = get('screensaver-note');
    assert.deepEqual([note.hidden, note.dataset.tone], [false, tone]);
    assert.match(note.textContent, words);
  }
  assert.equal(get('screensaver-note').broughtIntoView, 2, 'on a small screen it would be below what shows');
  show({ ...STATUS, wow: true, screensaver: { ...STATUS.screensaver, outcome: 'ready' } });
  assert.equal(get('screensaver-note').broughtIntoView, 2, 'once: a later status does not take the page from the player');
  show(STATUS);
  assert.deepEqual([get('screensaver-note').hidden, get('screensaver-note').textContent, get('screensaver-note').broughtIntoView], [true, '', 2]);
});

test('when Windows does not open the save folder, a line under the buttons says so, until it does or another save is watched', async () => {
  let opens = false;
  const { get, show } = await setUp({ answers: { openSaveFolder: () => opens } });
  const note = get('folder-note');
  const said = () => [note.hidden, note.textContent];
  const WORDS = 'Windows could not open this save\'s folder. It may not be there any more, or this Windows account may not open it.';
  show(STATUS);
  assert.match(read('status.html'), /<button type="button" id="open-folder">Open save folder<\/button><\/p>\n<p id="folder-note" role="status" hidden><\/p>/);
  await get('open-folder').fire('click');
  assert.deepEqual(said(), [false, WORDS]);
  show({ ...STATUS, wow: true });
  assert.deepEqual(said(), [false, WORDS], 'other news leaves it');
  opens = true;
  await get('open-folder').fire('click');
  assert.deepEqual(said(), [true, '']);
  opens = false;
  await get('open-folder').fire('click');
  assert.deepEqual(said(), [false, WORDS]);
  show({ ...STATUS, save: { account: 'SECOND', file: SECOND } });
  assert.deepEqual(said(), [true, '']);
  // An answer about the one save that comes when another is watched already says nothing of that.
  let answer;
  opens = new Promise((resolve) => { answer = resolve; });
  const click = get('open-folder').fire('click');
  show(STATUS);
  answer(false);
  await click;
  assert.deepEqual(said(), [true, '']);
  // Nor does an answer to an earlier click that comes after the one to a later click, whatever each says.
  for (const [earlier, later, shows] of [[false, true, [true, '']], [true, false, [false, WORDS]]]) {
    const answers = [];
    const clicks = [0, 1].map(() => {
      opens = new Promise((resolve) => { answers.push(resolve); });
      return get('open-folder').fire('click');
    });
    answers[1](later);
    await clicks[1];
    assert.deepEqual(said(), shows);
    answers[0](earlier);
    await clicks[0];
    assert.deepEqual(said(), shows);
  }
});

test('a change that main refuses is put back as it was', async () => {
  const { get, show } = await setUp({ answer: false });
  show(SEVERAL);
  get('borderless').checked = true;
  await get('borderless').fire('change');
  assert.equal(get('borderless').checked, false);
  Object.assign(get('look-moonbell'), { checked: true });
  Object.assign(get('look-2d'), { checked: false }); // as the browser does for one of a group
  await get('look-moonbell').fire('click');
  assert.deepEqual([get('look-2d').checked, get('look-moonbell').checked], [true, false]);
  // What the player picks is marked until the list is built again.
  const pick = async (name) => {
    for (const option of get('account').children) option.selected = option.textContent === name;
    get('account').value = get('account').children.find((o) => o.selected).value;
    await get('account').fire('change');
  };
  await pick('SECOND');
  assert.deepEqual([get('account').value, chosenIn(get)], ['', ['Newest save']]);
  show({ ...SEVERAL, pinned: true });
  for (const name of ['SECOND', 'Newest save']) {
    await pick(name);
    assert.deepEqual([get('account').value, chosenIn(get)], [FILE, ['KEEPER']], name);
  }
  show({ ...STATUS, screensaver: { ...STATUS.screensaver, displays: TWO_DISPLAYS } });
  get('screensaverDisplay').value = '1';
  await get('screensaverDisplay').fire('change');
  assert.equal(get('screensaverDisplay').value, '5');
});

test('the page has exactly the elements the code fills, each once', async () => {
  const { ids, show } = await setUp();
  show(STATUS);
  const inPage = [...read('status.html').matchAll(/\bid="([^"]+)"/g)].map((m) => m[1]);
  assert.deepEqual(inPage.toSorted(), [...ids.keys()].toSorted());
  assert.equal(new Set(inPage).size, inPage.length);
});

test('the page says what it must, under a policy that lets it load its own script and style and nothing else', () => {
  const html = read('status.html');
  assert.match(html, />\s*Not affiliated with or endorsed by Blizzard Entertainment\.\s*</);
  for (const words of ['Show tank', 'Open save folder', 'Always on top', 'Borderless', 'Do not take focus', 'Use as screensaver', 'Remove screensaver',
    '2D', 'Moonbell reef']) {
    assert.ok(html.includes(words), words);
  }
  const policies = [...html.matchAll(/<meta\s+http-equiv="Content-Security-Policy"\s+content="([^"]*)"\s*\/?>/gi)].map((m) => m[1]);
  assert.deepEqual(policies, ["default-src 'none'; script-src 'self'; style-src 'self'; base-uri 'none'; form-action 'none'"]);
  assert.deepEqual([...html.matchAll(/<script\b[^>]*>/gi)].map((m) => m[0]), ['<script type="module" src="status.js">']);
  assert.deepEqual([...html.matchAll(/<link\b[^>]*>/gi)].map((m) => m[0]), ['<link rel="stylesheet" href="status.css">']);
  assert.doesNotMatch(html, /preview/i, 'the reef is the standard look');
  assert.doesNotMatch(html, /<style\b|\sstyle=|\son[a-z]+=|javascript:|https?:|<img\b/i);
});

test('the screensaver warning uses the same gold as the export warning', () => {
  const css = read('status.css');
  assert.match(css, /#export\[data-tone="warn"\],\s*#screensaver-note\[data-tone="warn"\]\s*\{\s*color:\s*var\(--gold\);/);
});

test('the style holds no colour and no font file: the colours are palette.js\'s, set by name, and the fonts the system\'s', async () => {
  const css = read('status.css').replace(/\/\*[\s\S]*?\*\//g, '');
  assert.doesNotMatch(css, /#[0-9a-f]{3,8}\b|\b(?:rgba?|hsla?|hwb|lab|lch|color|color-mix)\(|url\(|@import|@font-face/i);
  const { root } = await setUp();
  const { FONT_COLORS, WATER } = await import(path.join(RENDERER, 'palette.js'));
  assert.deepEqual(root.style.set, { '--gold': FONT_COLORS.normal, '--text': FONT_COLORS.highlight, '--red': FONT_COLORS.red,
    '--water-top': WATER.day.top, '--water-bottom': WATER.day.bottom });
  const used = new Set([...css.matchAll(/var\((--[\w-]+)\)/g)].map((m) => m[1]));
  assert.deepEqual([...used].toSorted(), Object.keys(root.style.set).toSorted());
  for (const [, property, value] of css.matchAll(/([\w-]*color|background|border(?!-radius)(?:-\w+)?|outline)\s*:\s*([^;]+);/g)) {
    assert.match(value.trim(), /^(?:var\(--[\w-]+\)|(?:\d+px solid )var\(--[\w-]+\)|dark|inherit|none|0)$/, `${property}: ${value}`);
  }
  assert.match(css, /font(?:-family)?:[^;]*system-ui/);
});

test('a save failure resets the disabled picker even when the available displays are unchanged', async () => {
  const { get, show } = await setUp();
  const two = { ...STATUS, screensaver: { ...STATUS.screensaver, displays: TWO_DISPLAYS } };
  show(two);
  const picker = get('screensaverDisplay');
  picker.value = '1';
  await picker.fire('change');
  show({ ...two, settingsReadOnly: true });
  assert.equal(picker.disabled, true);
  assert.equal(picker.value, '5');
});

test('a pending save shows the retry and screensaver warning until settings are saved', async () => {
  const { get, show } = await setUp();
  show({ ...STATUS, settingsPending: true });
  const note = get('settings-note');
  assert.equal(note.hidden, false);
  assert.match(note.textContent, /settings.*not saved.*retry.*minute.*screensaver.*saved display/i);
  assert.equal(get('screensaverDisplay').disabled, false);
  show(STATUS);
  assert.equal(note.hidden, true);
  assert.equal(note.textContent, '');
});

test('window preferences stay visible and editable whenever they can apply now or later', async () => {
  const { get, show } = await setUp();
  const choices = ['borderless', 'noFocus'];
  for (const [noTray, settingsReadOnly] of [[true, false], [true, true], [false, true], [false, false]]) {
    show({ ...STATUS, noTray, settingsReadOnly, options: { ...STATUS.options, borderless: true, noFocus: true } });
    assert.deepEqual(choices.map((id) => get(id).checked), [true, true]);
    assert.deepEqual(choices.map((id) => get(id).disabled), choices.map(() => noTray && settingsReadOnly));
    assert.equal(get('alwaysOnTop').disabled, false);
  }
});

test('the screensaver instructions preserve spaces in the exact folder name', () => {
  assert.match(read('status.css'), /#screensaver-note\s*\{[^}]*white-space:\s*pre-wrap;/);
});

test('Remove cannot send a click before the first status or during startup repair', async () => {
  const { get, calls, show } = await setUp();
  const remove = get('remove-screensaver');
  assert.match(read('status.html'), /id="remove-screensaver" disabled/);
  await remove.fire('click');
  show({ ...STATUS, screensaver: { ...STATUS.screensaver, repairPending: true } });
  await remove.fire('click');
  assert.deepEqual([remove.disabled, remove.textContent, calls],
    [true, 'Remove screensaver (waiting for startup)', []]);
  show({ ...STATUS, screensaver: { ...STATUS.screensaver, repairPending: false } });
  await remove.fire('click');
  assert.deepEqual([remove.disabled, remove.textContent, calls],
    [false, 'Remove screensaver', [['removeScreensaver']]]);
});

test('the look shows which one is chosen, 2D where main names none, and a click asks for one, also for the one that is chosen already', async () => {
  const { get, calls, show } = await setUp();
  const chosen = () => ['2d', 'moonbell'].map((look) => get(`look-${look}`).checked);
  show(STATUS);
  assert.deepEqual(chosen(), [true, false]);
  show({ ...STATUS, look: { chosen: 'moonbell', problem: null } });
  assert.deepEqual(chosen(), [false, true]);
  await get('look-2d').fire('click');
  await get('look-moonbell').fire('click');
  await get('look-moonbell').fire('click');
  assert.deepEqual(calls, [['setOption', 'look', '2d'], ['setOption', 'look', 'moonbell'], ['setOption', 'look', 'moonbell']]);
});

test('when the reef is not on the screen, Status says why in plain words, and nothing otherwise', async () => {
  const { get, show } = await setUp();
  const note = get('look-note');
  show(STATUS);
  assert.deepEqual([note.hidden, note.textContent], [true, '']);
  for (const [problem, words] of [
    ['loading', /^The reef is still loading\. The tank is in 2D until then\.$/],
    ['unsupported', /^This PC's graphics cannot draw the reef, so the tank is in 2D\.$/],
    // For a player who may never have picked a look, and finds the reef marked already.
    ['slow', /^This PC is too slow for the reef, so the tank is in 2D\. Choose 2D to keep it that way, or click Moonbell reef to try again\.$/],
    ['failed', /^The reef stopped with an error, so the tank is in 2D\. Click Moonbell reef to try again\.$/],
  ]) {
    show({ ...STATUS, look: { chosen: 'moonbell', problem } });
    assert.equal(note.hidden, false, problem);
    assert.match(note.textContent, words);
  }
  show({ ...STATUS, look: { chosen: 'moonbell', problem: null } });
  assert.deepEqual([note.hidden, note.textContent], [true, '']);
});

test('the look is chosen in the box of the tank window, between two of one group, with a line on what 2D is for and one on what is the player\'s own', () => {
  const box = /<h2>Tank window<\/h2>([\s\S]*?)<\/section>/.exec(read('status.html'))[1];
  assert.match(box, /<p role="radiogroup" aria-label="Look">Look/);
  assert.deepEqual([...box.matchAll(/<label><input type="radio" name="(\w+)" id="([\w-]+)"> ([^<]+)<\/label>/g)].map((m) => m.slice(1)),
    [['look', 'look-2d', '2D'], ['look', 'look-moonbell', 'Moonbell reef']]);
  assert.ok(box.includes('<p>2D is the choice for a slow PC. Spyglass also goes back to it by itself when this PC cannot draw the reef or is too slow for it.</p>'), box);
  assert.ok(box.includes('<p>The fish come from your save. The reef, its ornaments and its jellyfish are scenery.</p>'), box);
});
