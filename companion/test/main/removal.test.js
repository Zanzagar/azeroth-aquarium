'use strict';
// Real temporary files, with both Windows registry keys simulated.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { observeInstallation } = require('../../src/main/screensaver-files.js');
const { checkRemoval } = require('../../src/main/removal.js');

// reg.exe with what windows holds at the time of each query.
function registry(windows, queries) {
  return {
    async run(tool, [verb, key]) {
      const policy = key.startsWith('HKCU\\Software');
      queries.push(tool === 'reg.exe' && verb === 'query' ? (policy ? 'policy' : 'desktop') : 'write');
      const header = key.replace('HKCU', 'HKEY_CURRENT_USER');
      const row = policy && !windows.policy() ? 'ScreenSaveActive    REG_SZ    1'
        : 'SCRNSAVE.EXE    REG_SZ    ' + windows.selection();
      return { stdout: '\r\n' + header + '\r\n    ' + row + '\r\n\r\n' };
    },
  };
}

function setup(t, contents = 'build', available = true, api = fs, prepare) {
  const folder = fs.realpathSync.native(fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-remove-')));
  t.after(() => fs.rmSync(folder, { recursive: true, force: true }));
  const exe = path.join(folder, 'AzerothAquarium.exe');
  const scr = path.join(folder, 'Azeroth Aquarium.scr');
  fs.writeFileSync(exe, 'build');
  if (contents !== null) fs.writeFileSync(scr, contents);
  prepare?.(folder, exe, scr);
  const queries = [];
  const answers = [];
  const windows = { selection: () => scr, policy: () => false };
  const programs = registry(windows, queries);
  const tell = (answer) => answers.push(answer);
  const observed = available ? observeInstallation({ folder, exe, scr, fs: api, path }) : null;
  const request = () => checkRemoval({ observed, programs, tell });
  const ask = async () => {
    const completed = await request().then(() => true, () => false);
    return [completed, answers, queries, fs.existsSync(scr) && fs.readFileSync(scr, 'utf8')];
  };
  return { folder, exe, scr, ask, windows };
}

const twice = ['policy', 'desktop', 'policy', 'desktop'];

test('selected copy stays put through both reads and a later retry', async (t) => {
  const { ask, windows } = setup(t);
  assert.deepEqual(await ask(), [false, ['selected'], twice, 'build']);
  windows.selection = () => '';
  assert.deepEqual(await ask(), [true, ['selected', 'ready'], [...twice, ...twice], 'build']);
});

// Windows' dialog puts the same path in one pair of double quotes when the player presses Apply (src/main/selection.js).
const quoted = (name) => '"' + name + '"';

test('our own copy in the quotes that Windows adds on Apply is selected, and Status says so', async (t) => {
  const { ask, folder, scr, windows } = setup(t);
  windows.selection = () => quoted(scr);
  const [completed, answers, queries, contents] = await ask();
  assert.deepEqual([completed, answers, queries, contents], [false, ['selected'], twice, 'build']);
  const { panelText } = await import('../../src/renderer/status-text.js');
  const status = { copy: null, state: null, save: null, saves: [], wow: false, addon: null,
    screensaver: { displays: [], outcome: answers[0], folder, earlier: null } };
  assert.match(panelText(status).screensaver.text, /^Windows had this copy of "Azeroth Aquarium\.scr" selected\./);
});

test('a quoted path is judged as the same path without quotes', async (t) => {
  for (const spell of [(name) => name, quoted]) {
    const { ask, folder, windows } = setup(t);
    const other = path.join(folder, 'Another Program.scr');
    fs.writeFileSync(other, 'other');
    windows.selection = () => spell(other);
    assert.deepEqual(await ask(), [true, ['ready'], twice, 'build'], spell(other));
    fs.unlinkSync(other);
    assert.deepEqual(await ask(), [false, ['ready', 'unverified'], [...twice, ...twice.slice(0, 2)], 'build'], spell(other));
    const gone = setup(t, null);
    gone.windows.selection = () => spell(gone.scr);
    assert.deepEqual(await gone.ask(), [false, ['missing'], twice.slice(0, 2), false], spell(gone.scr));
  }
});

test('Apply between the two readings changes the spelling and not the selection', async (t) => {
  for (const spellings of [[(name) => name, quoted], [quoted, (name) => name]]) {
    for (const [name, answer] of [['Azeroth Aquarium.scr', 'selected'], ['Another Program.scr', 'ready']]) {
      const { ask, folder, windows } = setup(t);
      const chosen = path.join(folder, name);
      if (answer === 'ready') fs.writeFileSync(chosen, 'other');
      let count = 0;
      windows.selection = () => spellings[count++](chosen);
      assert.deepEqual(await ask(), [answer === 'ready', [answer], twice, 'build'], spellings[0](chosen));
    }
  }
});

// Windows' own names, on a disk that takes any text with our file's name in it for our file. So only this app can refuse one.
// The .scr is a second name of the program, as "Use as screensaver" makes it.
const SHORT = 'C:\\Users\\Player\\AppData\\Local\\Programs\\AAQ-SP~1\\AZEROT~1\\Azeroth Aquarium.scr';
async function askWindows(...selections) {
  const folder = 'C:\\Users\\Player\\AppData\\Local\\Programs\\AAQ-Spyglass\\Azeroth Aquarium';
  const exe = folder + '\\AzerothAquarium.exe';
  const scr = folder + '\\Azeroth Aquarium.scr';
  const lookedUp = new Set();
  const read = (name) => {
    if (![folder, exe, scr].includes(name)) lookedUp.add(name);
    return { dev: 1n, ino: name === folder ? 1n : 2n, mtimeNs: 1n, birthtimeNs: 1n, ctimeNs: 1n, size: 1n,
      isDirectory: () => name === folder, isFile: () => name !== folder };
  };
  const disk = { lstatSync: read, statSync: read, realpathSync: { native(name) {
    read(name);
    return name.includes('Azeroth Aquarium.scr') ? scr : name;
  } } };
  const answers = [];
  const programs = registry({ selection: () => selections.shift(), policy: () => false }, []);
  const observed = observeInstallation({ folder, exe, scr, fs: disk, path: path.win32 });
  await checkRemoval({ observed, programs, tell: (answer) => answers.push(answer) }).catch(() => {});
  return [answers, [...lookedUp]];
}

test('short folder names select our copy in both spellings', async () => {
  for (const [first, last] of [[SHORT, SHORT], [quoted(SHORT), quoted(SHORT)], [SHORT, quoted(SHORT)], [quoted(SHORT), SHORT]]) {
    assert.deepEqual(await askWindows(first, last), [['selected'], [SHORT]], first + ' then ' + last);
  }
});

for (const [name, value] of [
  ['a quote at the start only', '"' + SHORT],
  ['a quote at the end only', SHORT + '"'],
  ['a quote inside', SHORT.replace('AAQ', 'A"Q')],
  ['a quote inside the quotes', quoted(SHORT.replace('AAQ', 'A"Q'))],
  ['two pairs', quoted(quoted(SHORT))],
  ['two quoted paths', quoted(SHORT) + ' ' + quoted(SHORT)],
  ['white space before the quotes', ' ' + quoted(SHORT)],
  ['white space after the quotes', quoted(SHORT) + ' '],
  ['white space at the start inside', quoted(' ' + SHORT)],
  ['white space at the end inside', quoted(SHORT + ' ')],
  ['an argument after the quotes', quoted(SHORT) + ' /s'],
  ['an empty pair', '""'],
  ['one quote alone', '"'],
  ['only white space in the quotes', '" "'],
  ['a quoted share', quoted('\\\\server\\share\\Azeroth Aquarium.scr')],
  ['a quoted name without a folder', quoted('Azeroth Aquarium.scr')],
  ['a quoted name on the current drive', quoted('C:Azeroth Aquarium.scr')],
]) {
  test('the selection stays uncertain, and nothing is looked up, with ' + name, async () => {
    assert.deepEqual(await askWindows(value, value), [['unverified'], []]);
    // Nor is it the same selection as the path itself.
    assert.deepEqual(await askWindows(SHORT, value), [['unverified'], [SHORT]]);
  });
}

test('selection changes between two valid answers stop the check', async (t) => {
  const { ask, windows, scr } = setup(t);
  let count = 0;
  windows.selection = () => ++count === 1 ? scr : '';
  assert.deepEqual(await ask(), [false, ['unverified'], twice, 'build']);
});

test('a policy introduced at the last check stops before reading the ordinary value again', async (t) => {
  const { ask, windows } = setup(t);
  let count = 0;
  windows.policy = () => ++count === 2;
  windows.selection = () => '';
  assert.deepEqual(await ask(), [false, ['policy'], twice.slice(0, 3), 'build']);
});

test('a previously observed file that disappears during a query stops the request', async (t) => {
  const { ask, windows, scr } = setup(t);
  windows.selection = () => { fs.unlinkSync(scr); return ''; };
  assert.deepEqual(await ask(), [false, ['gone'], twice.slice(0, 2), false]);
});

test('a selected file with the right size and different bytes is not identified as this app', async (t) => {
  const { ask } = setup(t, 'other');
  assert.deepEqual(await ask(), [false, ['localFile'], twice.slice(0, 2), 'other']);
});

test('changing the other selected file at the second query prevents a ready answer', async (t) => {
  const { ask, folder, windows } = setup(t);
  const other = path.join(folder, 'Elsewhere.scr');
  fs.writeFileSync(other, 'other');
  let count = 0;
  windows.selection = () => {
    if (++count === 2) fs.appendFileSync(other, ' file');
    return other;
  };
  assert.deepEqual(await ask(), [false, ['unverified'], twice, 'build']);
});

test('a local file replaced during the last read cannot qualify for manual removal', async (t) => {
  const { ask, scr, windows } = setup(t);
  let count = 0;
  windows.selection = () => {
    if (++count === 2) fs.writeFileSync(scr, 'replacement');
    return '';
  };
  assert.deepEqual(await ask(), [false, ['localFile'], twice, 'replacement']);
});

test('a missing file requires two confirmed selections too', async (t) => {
  const { ask, windows } = setup(t, null);
  windows.selection = () => '';
  assert.deepEqual(await ask(), [true, ['absent'], twice, false]);
});

test('a launch without a trustworthy app stops before the first Windows query', async (t) => {
  const { ask } = setup(t, 'build', false);
  assert.deepEqual(await ask(), [false, ['restart'], [], 'build']);
});

test('an unreadable ordinary selection at the final query prevents a ready answer', async (t) => {
  const { ask, windows } = setup(t);
  let count = 0;
  windows.selection = () => {
    if (++count === 2) throw new Error('access denied');
    return '';
  };
  assert.deepEqual(await ask(), [false, ['registry'], twice, 'build']);
});

test('a case-only change of the resolved path between checks stops removal even with identical file IDs', async (t) => {
  const { ask, folder, windows } = setup(t);
  const selected = path.join(folder, 'Selected.scr');
  const first = path.join(folder, 'A', 'Other.scr');
  const last = path.join(folder, 'a', 'Other.scr');
  fs.mkdirSync(path.dirname(first));
  fs.mkdirSync(path.dirname(last));
  fs.writeFileSync(first, 'other');
  fs.linkSync(first, last);
  fs.symlinkSync(first, selected);
  let count = 0;
  windows.selection = () => {
    if (++count === 2) {
      fs.unlinkSync(selected);
      fs.symlinkSync(last, selected);
    }
    return selected;
  };
  assert.deepEqual(await ask(), [false, ['unverified'], twice, 'build']);
});

for (const target of ['screensaver', 'app']) {
  test('a replacement while resolving the final ' + target + ' name prevents manual removal', async (t) => {
    const api = Object.create(fs);
    const { ask, exe, scr, windows } = setup(t, 'build', true, api);
    const selected = target === 'app' ? exe : scr;
    let queries = 0;
    let readings = 0;
    windows.selection = () => { queries++; return ''; };
    api.realpathSync = { native(name) {
      if (queries === 2 && name === selected && ++readings === 2) {
        fs.renameSync(selected, selected + '.previous');
        fs.writeFileSync(selected, 'unrelated');
      }
      return fs.realpathSync.native(name);
    } };
    assert.deepEqual([await ask(), fs.readFileSync(selected, 'utf8')],
      [[false, [target === 'app' ? 'restart' : 'localFile'], twice, target === 'app' ? 'build' : 'unrelated'], 'unrelated']);
  });
}

test('a replacement folder with the same hard-linked files cannot earn a ready answer', async (t) => {
  const api = Object.create(fs);
  const { ask, folder, exe, windows } = setup(t, 'build', true, api, (dir, app, file) => {
    const staging = path.join(dir, 'second');
    fs.mkdirSync(staging);
    for (const name of [app, file]) fs.linkSync(name, path.join(staging, path.basename(name)));
  });
  let queries = 0;
  let readings = 0;
  windows.selection = () => { queries++; return ''; };
  api.realpathSync = { native(name) {
    if (queries === 2 && name === exe && ++readings === 2) {
      const previous = folder + '.previous';
      fs.renameSync(folder, previous);
      t.after(() => fs.rmSync(previous, { recursive: true, force: true }));
      fs.renameSync(path.join(previous, 'second'), folder);
    }
    return fs.realpathSync.native(name);
  } };
  assert.deepEqual([await ask(), readings], [[false, ['restart'], twice, 'build'], 2]);
});
