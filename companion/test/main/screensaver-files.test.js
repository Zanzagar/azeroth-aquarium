'use strict';
// Real temporary files and Node streams. Windows names and replies are simulated on WSL.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { observeInstallation } = require('../../src/main/screensaver-files.js');

function setup(t) {
  const root = fs.realpathSync.native(fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-files-')));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const folder = path.join(root, 'Café');
  const exe = path.join(folder, 'AzerothAquarium.exe');
  const scr = path.join(folder, 'Azeroth Aquarium.scr');
  fs.mkdirSync(folder);
  fs.writeFileSync(exe, 'my app');
  return { folder, exe, scr, path, fs: Object.create(fs) };
}

test('the app has a launch identity before any screensaver is installed', (t) => {
  const files = setup(t);
  const launch = observeInstallation(files);
  const now = launch.snapshot();
  assert.deepEqual([launch.location, launch.app.ino, now.app.ino, now.file],
    [files.folder, fs.statSync(files.exe, { bigint: true }).ino, launch.app.ino, undefined]);
});

test('unavailable or ambiguous launch identities disable removal', (t) => {
  for (const change of ['missing', 'link', 'no app id', 'no folder id', 'redirect']) {
    const files = setup(t);
    const { exe, folder } = files;
    if (change === 'missing') fs.unlinkSync(exe);
    if (change === 'link') {
      fs.renameSync(exe, exe + '.old');
      fs.symlinkSync(exe + '.old', exe);
    }
    files.fs.lstatSync = (name, options) => {
      const info = fs.lstatSync(name, options);
      if (change === 'no app id' && name === exe || change === 'no folder id' && name === folder) info.ino = 0n;
      return info;
    };
    if (change === 'redirect') {
      files.fs.realpathSync = { native: (name) => name === exe ? exe + '.old' : fs.realpathSync.native(name) };
    }
    assert.equal(observeInstallation(files), null, change);
  }
});

test('a changed app requires restart with a missing or selected screensaver', (t) => {
  for (const selected of [false, true]) {
    for (const change of ['replace', 'modify', 'missing']) {
      const files = setup(t);
      const launch = observeInstallation(files);
      if (change === 'replace') {
        fs.renameSync(files.exe, files.exe + '.old');
        fs.copyFileSync(files.exe + '.old', files.exe);
      }
      if (change === 'modify') fs.utimesSync(files.exe, 1700000000, 1700000000);
      if (change === 'missing') fs.unlinkSync(files.exe);
      if (selected) fs.writeFileSync(files.scr, 'my app');
      const choice = selected ? { type: 'REG_SZ', value: files.scr } : undefined;
      assert.throws(() => launch.snapshot(choice), { code: 'restart' }, change);
    }
  }
});

test('a replaced or redirected launch folder requires restart even with the same app', (t) => {
  for (const change of ['replace', 'redirect']) {
    const files = setup(t);
    // Prepare both names first so linking cannot change the app's
    // metadata after launch and hide a missing folder check.
    const replacement = files.folder + '.next';
    fs.mkdirSync(replacement);
    fs.linkSync(files.exe, path.join(replacement, path.basename(files.exe)));
    const launch = observeInstallation(files);
    const old = files.folder + '.old';
    fs.renameSync(files.folder, old);
    if (change === 'replace') {
      fs.renameSync(replacement, files.folder);
    } else {
      fs.symlinkSync(old, files.folder, 'junction');
    }
    assert.throws(() => launch.snapshot(), { code: 'restart' }, change);
  }
});

test('a link, directory, failed lookup or redirected local file is never a verified copy', (t) => {
  for (const change of ['link', 'directory', 'denied', 'redirect', 'unknown']) {
    const files = setup(t);
    const { exe, scr } = files;
    const launch = observeInstallation(files);
    if (change === 'link') fs.symlinkSync(exe, scr);
    else if (change === 'directory') fs.mkdirSync(scr);
    else fs.copyFileSync(exe, scr);
    files.fs.lstatSync = (name, options) => {
      if (change === 'denied' && name === scr) throw new Error('Access denied');
      const info = fs.lstatSync(name, options);
      if (change === 'unknown' && name === scr) info.ino = 0n;
      return info;
    };
    if (change === 'redirect') {
      files.fs.realpathSync = { native: (name) => name === scr ? exe : fs.realpathSync.native(name) };
    }
    assert.throws(() => launch.snapshot(), { code: 'localFile' }, change);
  }
});

test('a resolved 8.3 name with mixed case and matching identity selects this installation', (t) => {
  const files = setup(t);
  const { exe, scr } = files;
  fs.linkSync(exe, scr);
  const launch = observeInstallation(files);
  const value = path.join(files.folder, 'AZEROT~1.SCR');
  const upper = scr.toUpperCase();
  files.fs.realpathSync = { native: (name) => name === value ? upper : fs.realpathSync.native(name) };
  files.fs.statSync = (name, options) => fs.statSync(name === upper || name === value ? scr : name === path.dirname(upper) ? files.folder : name, options);
  const now = launch.snapshot({ type: 'REG_SZ', value });
  assert.deepEqual([now.selected, now.ours, now.unknown, now.other, now.app.ino],
    [upper, true, false, undefined, now.file.ino]);
});

test('a different screensaver keeps its own identity and an empty selection has none', (t) => {
  const files = setup(t);
  const launch = observeInstallation(files);
  const other = path.join(files.folder, 'Other.scr');
  fs.copyFileSync(files.exe, other);
  const expected = fs.statSync(other, { bigint: true });
  for (const value of [other, '']) {
    const now = launch.snapshot({ type: 'REG_SZ', value });
    assert.deepEqual([now.unknown, now.ours, now.selected, now.other?.ino],
      [false, false, value ? other : undefined, value ? expected.ino : undefined]);
  }
});

test('disagreeing paths and identities, invalid choices and failed lookups stay unknown', (t) => {
  const files = setup(t);
  const { exe, folder, scr } = files;
  const launch = observeInstallation(files);
  fs.copyFileSync(exe, scr);
  const alias = path.join(folder, 'alias.scr');
  fs.linkSync(scr, alias);
  const directory = path.join(folder, 'folder.scr');
  fs.mkdirSync(directory);
  const twin = scr.toUpperCase();
  const padded = scr + ' ';
  const relative = path.basename(scr);
  files.fs.realpathSync = { native(name) {
    if (name === twin) return twin;
    if (name === padded || name === relative) return scr;
    return fs.realpathSync.native(name);
  } };
  files.fs.statSync = (name, options) => fs.statSync(name === twin ? exe : name, options);
  for (const value of [alias, twin, directory, exe, relative, padded, scr, path.join(folder, 'missing.scr')]) {
    const now = launch.snapshot({ type: value === scr ? 'REG_EXPAND_SZ' : 'REG_SZ', value });
    assert.deepEqual([now.unknown, now.ours], [true, false], value);
  }
});

test('a hard link installed after launch needs no second read', async (t) => {
  const files = setup(t);
  const launch = observeInstallation(files);
  fs.linkSync(files.exe, files.scr);
  launch.adoptLink();
  files.fs.createReadStream = () => { throw new Error('Unexpected copy comparison'); };
  assert.equal(await launch.verifyInstallation(launch.snapshot()), true);
});

// A change that puts the file's time back.
function keepTime(name, change) {
  fs.utimesSync(name, 1e9, 1e9);
  change();
  fs.utimesSync(name, 1e9, 1e9);
}

for (const [name, change, ok] of [
  ['one link more, the .scr', (f) => fs.linkSync(f.exe, f.scr), true],
  ['one link more, in place of an older .scr', (f) => { fs.unlinkSync(f.scr); fs.linkSync(f.exe, f.scr); }, true],
  ['a new creation time with it, as NTFS can give', (f) => { fs.linkSync(f.exe, f.scr); f.born = 1000n; }, true],
  ['a link elsewhere', (f) => fs.linkSync(f.exe, f.scr + '.other'), false],
  ['a link elsewhere beside a copy', (f) => { fs.linkSync(f.exe, f.scr + '.other'); fs.copyFileSync(f.exe, f.scr); }, false],
  ['two links more', (f) => { fs.linkSync(f.exe, f.scr); fs.linkSync(f.exe, f.scr + '.other'); }, false],
  ['other bytes with it', (f) => { keepTime(f.exe, () => fs.writeFileSync(f.exe, 'longer than before')); fs.linkSync(f.exe, f.scr); }, false],
  ['another time with it', (f) => { fs.utimesSync(f.exe, 1e9, 1e9); fs.linkSync(f.exe, f.scr); }, false],
  ['another program with it', (f) => {
    keepTime(f.exe, () => { fs.writeFileSync(f.exe + '.new', fs.readFileSync(f.exe)); fs.renameSync(f.exe + '.new', f.exe); });
    fs.linkSync(f.exe, f.scr);
  }, false],
]) {
  test('the app may change by becoming the screensaver and by nothing else: ' + name, (t) => {
    const files = setup(t);
    const lstat = fs.lstatSync;
    files.born = 0n;
    const { ino } = lstat(files.exe, { bigint: true });
    files.fs.lstatSync = (file, options) => {
      const entry = lstat(file, options);
      if (entry && options?.bigint && entry.ino === ino) entry.birthtimeNs += files.born;
      return entry;
    };
    if (name.includes('older')) fs.writeFileSync(files.scr, 'older');
    if (name.includes('with it')) fs.utimesSync(files.exe, 1e9, name.includes('time') ? 2e9 : 1e9);
    const launch = observeInstallation(files);
    launch.snapshot();
    change(files);
    // Nothing is adopted without an installation asking for it.
    assert.throws(() => launch.snapshot(), { code: 'restart' });
    launch.adoptLink();
    if (!ok) assert.throws(() => launch.snapshot(), { code: 'restart' });
    else {
      const { app, file } = launch.snapshot();
      assert.deepEqual([file.ino, file.ctimeNs], [app.ino, app.ctimeNs]);
      launch.snapshot();
      // Once it is the screensaver, one more name anywhere is not explained by that.
      fs.linkSync(files.exe, files.scr + '.later');
      launch.adoptLink();
      assert.throws(() => launch.snapshot(), { code: 'restart' });
    }
  });
}

test('copy comparison follows every byte across unequal read boundaries', async (t) => {
  const files = setup(t);
  const bytes = Buffer.alloc(150003, 11);
  fs.writeFileSync(files.exe, bytes);
  files.fs.createReadStream = (name, options) => fs.createReadStream(name, {
    ...options, highWaterMark: name === files.exe ? 65536 : 16381,
  });
  for (const change of ['none', 'short', 'tail', 'middle']) {
    const copy = Buffer.from(bytes);
    if (change === 'tail') copy[copy.length - 1]++;
    if (change === 'middle') copy[65535]++;
    fs.writeFileSync(files.scr, change === 'short' ? bytes.subarray(1) : copy);
    const launch = observeInstallation(files);
    assert.equal(await launch.verifyInstallation(launch.snapshot()), change === 'none', change);
  }
});

test('a temporary redirect at either open cannot supply matching bytes', async (t) => {
  const files = setup(t);
  fs.copyFileSync(files.exe, files.scr);
  const launch = observeInstallation(files);
  for (const target of [files.exe, files.scr]) {
    const substitute = target + '.old';
    fs.copyFileSync(target, substitute);
    files.fs.createReadStream = (name, options) => fs.createReadStream(name === target ? substitute : name, options);
    await assert.rejects(launch.verifyInstallation(launch.snapshot()), /changed/, target);
  }
});

test('a local change during selection lookup invalidates that snapshot', (t) => {
  for (const target of ['app', 'file']) {
    const files = setup(t);
    const other = path.join(files.folder, 'Another.scr');
    fs.copyFileSync(files.exe, other);
    const launch = observeInstallation(files);
    files.fs.statSync = (name, options) => {
      const info = fs.statSync(name, options);
      if (name === other) fs.writeFileSync(target === 'app' ? files.exe : files.scr, 'different');
      return info;
    };
    assert.throws(() => launch.snapshot({ type: 'REG_SZ', value: other }),
      { code: target === 'app' ? 'restart' : 'localFile' }, target);
  }
});

test('a launch under a short or mixed case executable name needs the same physical app', (t) => {
  const files = setup(t);
  const { folder, exe } = files;
  const other = path.join(folder, 'Another.exe');
  fs.copyFileSync(exe, other);
  for (const spelling of ['AZEROT~1.EXE', 'azerothaquarium.EXE']) {
    const typed = path.join(folder, spelling);
    files.fs.realpathSync = { native: (name) => fs.realpathSync.native(name === typed ? exe : name) };
    for (const target of [exe, other]) {
      files.fs.lstatSync = (name, options) => fs.lstatSync(name === typed ? target : name, options);
      const launch = observeInstallation({ ...files, exe: typed });
      assert.equal(launch?.snapshot().app.ino, target === exe ? fs.statSync(exe, { bigint: true }).ino : undefined, spelling);
    }
  }
});

for (const change of ['keep', 'redirect', 'remove']) {
  test('the original Windows path must still identify its target after resolution, ' + change, (t) => {
    const files = setup(t);
    const { folder, exe, scr } = files;
    const other = path.join(folder, 'Other.scr');
    const selected = path.join(folder, 'Selected.scr');
    fs.copyFileSync(exe, scr);
    fs.writeFileSync(other, 'another app');
    fs.symlinkSync(other, selected);
    const launch = observeInstallation(files);
    const choice = { type: 'REG_SZ', value: selected };
    const first = launch.snapshot(choice);
    let reads = 0;
    files.fs.realpathSync = { native(name) {
      const target = fs.realpathSync.native(name);
      if (name === selected && ++reads === 2 && change !== 'keep') {
        fs.unlinkSync(selected);
        if (change === 'redirect') fs.symlinkSync(scr, selected);
      }
      return target;
    } };
    const last = launch.snapshot(choice);
    const expected = fs.statSync(other, { bigint: true }).ino;
    assert.deepEqual([first.other?.ino, last.unknown, last.ours, last.other?.ino],
      [expected, change !== 'keep', false, change === 'keep' ? expected : undefined]);
  });
}

test('redirecting Windows to another hard link during resolution is still a path change', (t) => {
  const files = setup(t);
  const { folder, exe, scr } = files;
  const selected = path.join(folder, 'Selected.scr');
  const alias = path.join(folder, 'Alias.scr');
  fs.copyFileSync(exe, scr);
  fs.linkSync(scr, alias);
  fs.symlinkSync(scr, selected);
  const launch = observeInstallation(files);
  files.fs.realpathSync = { native(name) {
    const target = fs.realpathSync.native(name);
    if (name === selected && target === scr) {
      fs.unlinkSync(selected);
      fs.symlinkSync(alias, selected);
    }
    return target;
  } };
  const now = launch.snapshot({ type: 'REG_SZ', value: selected });
  assert.deepEqual([now.unknown, now.ours], [true, false]);
});

test('the first copy seen after launch remains the reference across retries', (t) => {
  for (const change of ['gone', 'replaced']) {
    const files = setup(t);
    const launch = observeInstallation(files);
    fs.copyFileSync(files.exe, files.scr);
    launch.snapshot({ type: 'REG_SZ', value: files.scr });
    fs.renameSync(files.scr, files.scr + '.old');
    if (change === 'replaced') fs.copyFileSync(files.exe, files.scr);
    assert.throws(() => launch.snapshot({ type: 'REG_SZ', value: '' }),
      { code: change === 'gone' ? 'gone' : 'localFile' }, change);
  }
});

test('a settings window must restart when its screensaver launcher is replaced', (t) => {
  const files = setup(t);
  fs.copyFileSync(files.exe, files.scr);
  const launch = observeInstallation({ ...files, launcher: files.scr });
  fs.renameSync(files.scr, files.scr + '.old');
  fs.copyFileSync(files.exe, files.scr);
  assert.throws(() => launch.snapshot(), { code: 'restart' });
});

test('a change to just the app change time still requires restart', (t) => {
  const files = setup(t);
  const launch = observeInstallation(files);
  files.fs.lstatSync = (name, options) => {
    const entry = fs.lstatSync(name, options);
    if (name === files.exe) entry.ctimeNs += 1n;
    return entry;
  };
  assert.throws(() => launch.snapshot(), { code: 'restart' });
});

for (const kind of ['hard link', 'moved directory']) {
  test('a direct path can be redirected through a ' + kind + ' without changing file identity', (t) => {
    const files = setup(t);
    const first = path.join(files.folder, 'first');
    const second = path.join(files.folder, 'second');
    const value = path.join(first, 'Other.scr');
    fs.mkdirSync(first);
    fs.writeFileSync(value, 'other');
    if (kind === 'hard link') {
      fs.mkdirSync(second);
      fs.linkSync(value, path.join(second, 'Other.scr'));
    }
    const launch = observeInstallation(files);
    let switched = false;
    files.fs.realpathSync = { native(name) {
      const target = fs.realpathSync.native(name);
      if (name === value && !switched) {
        switched = true;
        fs.renameSync(first, kind === 'hard link' ? first + '.saved' : second);
        fs.symlinkSync(second, first, 'dir');
      }
      return target;
    } };
    const now = launch.snapshot({ type: 'REG_SZ', value });
    assert.deepEqual([switched, now.unknown, now.ours], [true, true, false]);
  });
}

test('the settings launcher must keep its identity while its physical path is resolved', (t) => {
  const files = setup(t);
  const { folder, exe, scr } = files;
  const short = path.join(folder, 'AZEROT~1.SCR');
  fs.copyFileSync(exe, scr);
  let redirect = false;
  let target = scr;
  files.fs.lstatSync = (name, options) => fs.lstatSync(name === short ? target : name, options);
  files.fs.realpathSync = { native(name) {
    if (name !== short) return fs.realpathSync.native(name);
    const answer = target;
    if (redirect) target = exe;
    return answer;
  } };
  const launch = observeInstallation({ ...files, launcher: short });
  redirect = true;
  assert.throws(() => launch.snapshot(), { code: 'restart' });
});

test('a different launch spelling cannot redirect while resolving the application', (t) => {
  const files = setup(t);
  const { folder, exe, scr } = files;
  const short = path.join(folder, 'AZEROT~1.EXE');
  fs.copyFileSync(exe, scr);
  let target = exe;
  files.fs.lstatSync = (name, options) => fs.lstatSync(name === short ? target : name, options);
  files.fs.realpathSync = { native(name) {
    if (name !== short) return fs.realpathSync.native(name);
    target = scr;
    return exe;
  } };
  assert.equal(observeInstallation({ ...files, exe: short }), null);
});

test('Windows requires a drive path before looking up the selection or its resolved target', () => {
  const folder = 'C:\\Tank';
  const exe = path.win32.join(folder, 'Viewer.exe');
  const scr = path.win32.join(folder, 'Fish.scr');
  const other = 'D:\\Elsewhere.scr';
  const remote = '\\\\server\\share\\Other.scr';
  const lookedUp = [];
  function read(name) {
    if (![folder, exe, scr].includes(name)) lookedUp.push(name);
    if (name === scr) return undefined;
    return {
      dev: 1n, ino: name === folder ? 1n : name === exe ? 2n : 3n,
      mtimeNs: 1n, birthtimeNs: 1n, ctimeNs: 1n, size: 1n,
      isDirectory: () => name === folder, isFile: () => name !== folder,
    };
  }
  let redirect = false;
  const disk = { lstatSync: read, statSync: read, realpathSync: { native(name) {
    if (![folder, exe, scr].includes(name)) lookedUp.push(name);
    return redirect && name === other ? remote : name;
  } } };
  const launch = observeInstallation({ folder, exe, scr, fs: disk, path: path.win32 });
  const inspect = (value) => launch.snapshot({ type: 'REG_SZ', value });
  for (const name of [remote, '//server/share/Other.scr', '\\/server/share/Other.scr',
    '\\\\?\\UNC\\server\\share\\Other.scr', '\\Other.scr', 'D:Other.scr']) {
    lookedUp.length = 0;
    assert.deepEqual([inspect(name).unknown, lookedUp], [true, []], name);
  }
  assert.deepEqual([inspect(other).unknown, inspect('d:/Elsewhere.scr').unknown], [false, false]);
  lookedUp.length = 0;
  redirect = true;
  assert.deepEqual([inspect(other).unknown, lookedUp], [true, [other]]);
});
