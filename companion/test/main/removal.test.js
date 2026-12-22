'use strict';
// Real temporary files, with both Windows registry keys simulated.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { observeInstallation } = require('../../src/main/screensaver-files.js');
const { checkRemoval } = require('../../src/main/removal.js');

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
  const programs = {
    async run(tool, [verb, key]) {
      const policy = key.startsWith('HKCU\\Software');
      queries.push(tool === 'reg.exe' && verb === 'query' ? (policy ? 'policy' : 'desktop') : 'write');
      const header = key.replace('HKCU', 'HKEY_CURRENT_USER');
      const row = policy && !windows.policy() ? 'ScreenSaveActive    REG_SZ    1'
        : 'SCRNSAVE.EXE    REG_SZ    ' + windows.selection();
      return { stdout: '\r\n' + header + '\r\n    ' + row + '\r\n\r\n' };
    },
  };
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
