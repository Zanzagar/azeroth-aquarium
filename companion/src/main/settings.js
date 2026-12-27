'use strict';
// The companion's settings, kept in settings.json (store.js). Whatever the file holds, parseSettings returns a whole,
// valid set: each bad value becomes its default and the good ones stay. Pure.
//   wowFolder   the WoW Forever folder when it is not the default one (paths.js), else null. The app has no control for
//               it, so a player sets it by hand (the status panel says how; shell.js leaves the file there to edit).
//   account     the WTF\Account folder the player picked, else null for the newest save.
//   alwaysOnTop, borderless, noFocus: the viewer's three options (asap-plan.md section 3.1).
//   screensaverDisplay: the id of the display where the screensaver shows the tank, or 'all' for one tank across all of them,
//               else null for the primary (displays.js). A version from before 'all' takes it for null, and then saves it so.
//   look        the tank's look, by its name: 2d or moonbell. null, and not in the file, until the player picks one: such a
//               player gets DEFAULT_LOOK, also when a later version changes it.
//   window      the tank window's last display, and its bounds on each display (placement.js).
// `v` numbers the file's shape from the start, so a later change can be told apart.
const nodePath = require('node:path');
const { ALL } = require('./displays.js');

const VERSION = 1;
const OPTIONS = Object.freeze(['alwaysOnTop', 'borderless', 'noFocus']);
const LOOKS = Object.freeze(['2d', 'moonbell']);
// The look without a choice (docs/design/owner-forks.md#decided-moonbell-standard-2026-12-25). 2D is one that a player picks,
// and what the tank's page draws by itself where the reef cannot be (renderer/look/painter.js).
const DEFAULT_LOOK = 'moonbell';
// The tank window is never smaller than this.
const MIN_SIZE = Object.freeze({ width: 240, height: 160 });
const FARTHEST = 100000; // no desktop reaches this many pixels from its origin

const isObject = (x) => x !== null && typeof x === 'object' && !Array.isArray(x);
const get = (object, name) => (isObject(object) ? object[name] : undefined);
const hasControl = (text) => [...text].some((c) => c.codePointAt(0) < 32);
const isFolder = (x, path) => typeof x === 'string' && x.trim() !== '' && path.isAbsolute(x) && !hasControl(x);
// One folder name, as Windows allows them, so joining it to a path can never lead out of WTF\Account.
const isFolderName = (x) => typeof x === 'string' && x.length > 0 && x.length < 256 && !/^\.+$/.test(x)
  && !/[\\/:*?"<>|]/.test(x) && !hasControl(x);
const isDisplay = (x) => typeof x === 'string' && /^\d{1,20}$/.test(x);
const isTankPlace = (x) => x === ALL || isDisplay(x);

function boundsOf(value) {
  const [x, y, width, height] = ['x', 'y', 'width', 'height'].map((name) => get(value, name));
  if (![x, y, width, height].every((n) => Number.isInteger(n) && Math.abs(n) <= FARTHEST)) return null;
  return width >= MIN_SIZE.width && height >= MIN_SIZE.height ? { x, y, width, height } : null;
}

function windowOf(value) {
  const display = get(value, 'display');
  const bounds = {};
  for (const [id, rect] of Object.entries(get(value, 'bounds') ?? {})) {
    const good = isDisplay(id) ? boundsOf(rect) : null;
    if (good) bounds[id] = good;
  }
  return { display: isDisplay(display) ? display : null, bounds };
}

// What the text of the file says, whatever that is, or null when it is no JSON.
function jsonIn(text) {
  try {
    return JSON.parse(text.charCodeAt(0) === 0xFEFF ? text.slice(1) : text); // a byte-order mark, which some editors put first, goes too
  } catch {
    return null;
  }
}

// namedFolder(text) -> the WoW folder that the file names, or null. A file of another version says so too: this version uses
// none of its settings, and still writes nothing in that folder.
function namedFolder(text, path = nodePath) {
  const folder = get(jsonIn(text), 'wowFolder');
  return isFolder(folder, path) ? folder : null;
}

// parseSettings(text) -> the settings; text is the file's, or null when there is no file. When it holds no settings at
// all (a typing slip in a file changed by hand, say), return the supplied fallback (even null), or defaults when omitted.
function parseSettings(text, path = nodePath, known) {
  let file = jsonIn(text);
  // Files created by hand may omit v. Never downgrade another
  // version by rewriting the fields we happen to recognize.
  if (isObject(file) && file.v !== undefined && file.v !== VERSION) file = null;
  if (known !== undefined && !isObject(file)) return known;
  const settings = { v: VERSION, wowFolder: null, account: null };
  if (isFolder(get(file, 'wowFolder'), path)) settings.wowFolder = file.wowFolder;
  if (isFolderName(get(file, 'account'))) settings.account = file.account;
  for (const name of OPTIONS) settings[name] = get(file, name) === true;
  settings.screensaverDisplay = isTankPlace(get(file, 'screensaverDisplay')) ? file.screensaverDisplay : null;
  settings.look = LOOKS.includes(get(file, 'look')) ? file.look : null;
  settings.window = windowOf(get(file, 'window'));
  return settings;
}

const formatSettings = (settings) => `${JSON.stringify({ ...settings, look: settings.look ?? undefined }, null, 2)}\n`;

// The page's setOption may name one of the viewer's options and give it true or false, screensaverDisplay and give it a
// display's id or 'all', or look and give it a look's name. Anything else throws. Whether that display is there, or all of
// them can hold one tank, is for bridge.js to ask.
function checkOption(name, value) {
  if (name === 'screensaverDisplay') {
    if (!isTankPlace(value)) throw new TypeError('screensaverDisplay must be a display\'s id, or all');
    return;
  }
  if (name === 'look') {
    if (!LOOKS.includes(value)) throw new TypeError(`look must be ${LOOKS.join(' or ')}`);
    return;
  }
  if (!OPTIONS.includes(name)) throw new TypeError(`no such option: ${String(name)}`);
  if (typeof value !== 'boolean') throw new TypeError(`${name} must be true or false`);
}

// withOption(settings, name, value) -> new settings with that option changed.
function withOption(settings, name, value) {
  checkOption(name, value);
  return { ...settings, [name]: value };
}

const withAccount = (settings, account) => ({ ...settings, account });
const withWindow = (settings, window) => ({ ...settings, window });
// The name of the look to draw with.
const lookOf = (settings) => settings.look ?? DEFAULT_LOOK;
const optionsOf = (settings) => Object.fromEntries(OPTIONS.map((name) => [name, settings[name]]));

module.exports = { MIN_SIZE, namedFolder, parseSettings, formatSettings, checkOption, withOption, withAccount, withWindow, optionsOf, lookOf };
