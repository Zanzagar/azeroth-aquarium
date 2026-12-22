'use strict';
// "Use as screensaver", its repair at each start, and "Remove screensaver" (src/main/install.js; asap-plan.md section 3.5).
// The .scr is made in a real folder here. Windows' own part is a stand-in: its registry value, printed as reg.exe printed
// it on the owner's PC (screensaver-tech.md section 1), its dialog, a realpath that ignores case and knows 8.3 names, and
// what it refuses to do to a program that runs, as the app itself does (install.js says where that comes from).
// Evidence: WSL-verified logic. NTFS, the dialog and the registry are desktop-verified only by the owner.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { captureRepairFiles, createInstaller } = require('../../src/main/install.js');

const DESKTOP = 'HKCU\\Control Panel\\Desktop';
const POLICY = 'HKCU\\Software\\Policies\\Microsoft\\Windows\\Control Panel\\Desktop';
const listing = (key, rows) => ({ stdout: '\r\n' + key.replace('HKCU', 'HKEY_CURRENT_USER') + '\r\n' + rows + '\r\n\r\n' });
const free = () => listing(POLICY, '    ScreenSaveActive    REG_SZ    1');
const failure = (code) => Object.assign(new Error(`${code}: as planted`), { code });

// value: what SCRNSAVE.EXE holds, or null when there is no such value. short: 8.3 names by the names they stand for. typed:
// realpath gives a path back in the letters it was given, not in those on the disk. broken: fs calls that fail, each with
// its error code. fails: programs that fail, the same.
function setUp(t, { value = '', short = {}, typed = false, broken = {}, fails = {} } = {}) {
  const root = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-install-')));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const folder = path.join(root, 'Programs', 'AzerothAquarium');
  const exe = path.join(folder, 'AzerothAquarium.exe');
  const scr = path.join(folder, 'Azeroth Aquarium.scr');
  fs.mkdirSync(folder, { recursive: true });
  fs.writeFileSync(exe, 'build one');
  const registry = { value, policy: free, checks: [] };
  const ran = [];
  const told = [];
  const warnings = [];
  const calls = []; // of fs, by name

  // As Windows looks a path up: in any case, and by its 8.3 names too.
  function windowsPath(p) {
    let at = path.parse(p).root;
    for (const name of p.slice(at.length).split(path.sep)) {
      const wanted = (short[name.toUpperCase()] ?? name).toLowerCase();
      const found = fs.readdirSync(at).find((entry) => entry.toLowerCase() === wanted);
      if (!found) throw failure('ENOENT');
      at = path.join(at, found);
    }
    return fs.realpathSync.native(at);
  }
  // What Windows refuses to do to a program that runs. Its file may have two names, the .exe's and the .scr's. rmSync, in
  // Electron, asks in the older way to delete, which is refused for either name. unlinkSync asks in the newer way, which is
  // refused for the last name only, and so is putting another file in its place.
  const running = new Set(); // the programs that run, each by one of its names
  const namesIfRunning = (p) => {
    const at = fs.statSync(p, { throwIfNoEntry: false });
    return at && [...running].some((program) => fs.statSync(program).ino === at.ino) ? at.nlink : 0;
  };
  const refuses = { rmSync: (p) => namesIfRunning(p) > 0, unlinkSync: (p) => namesIfRunning(p) === 1, renameSync: (_from, to) => namesIfRunning(to) === 1 };
  const api = new Proxy(fs, {
    get(target, name) {
      if (name === 'realpathSync') return { native: (p) => (windowsPath(p) && typed ? p : windowsPath(p)) };
      if (typeof target[name] !== 'function') return target[name];
      return (...args) => {
        calls.push(name);
        if (name === 'lstatSync' && args[0] === scr && broken.local) throw failure(broken.local);
        if (broken[name]) throw failure(broken[name]);
        if (refuses[name]?.(...args)) throw failure('EPERM');
        if (name === 'lstatSync' && args[0].toLowerCase() === scr.toLowerCase()) args[0] = scr;
        if (name === 'statSync' && registry.value && (args[0] === registry.value || (typed && args[0] === path.dirname(registry.value)))) args[0] = windowsPath(args[0]);
        return target[name](...args);
      };
    },
  });
  async function startProgram(file, args, options) {
    ran.push([file, args, options]);
    if (fails[file]) throw failure(fails[file]);
  }
  async function run(file, args, options) {
    if (args[0] === 'query' && args[1]?.startsWith('HKCU\\Software')) {
      registry.checks.push([file, args, options]);
      return registry.policy(args[1], registry.checks.length);
    }
    try {
      return await reply(file, args, options);
    } finally {
      registry.after?.(args);
    }
  }
  async function reply(file, args, options) {
    ran.push([file, args, options]);
    assert.equal(file, 'reg.exe');
    if (args[0] === 'query' && args.length === 2 && registry.desktop !== undefined) return { stdout: registry.desktop };
    if (fails[`reg ${args[0]}`]) throw failure(fails[`reg ${args[0]}`]);
    if (registry.value === null && args.length === 2) return { stdout: DESKTOP_LIST };
    if (registry.value === null) throw failure(1); // as reg.exe ends when there is no such value
    assert.equal(args[0], 'query', 'Spyglass must not change the Windows selection');
    if (registry.reply !== undefined) return { stdout: registry.reply };
    return { stdout: `\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ    ${registry.value}\r\n\r\n` };
  }
  // The app's next start: from its .exe, or as the .scr's settings. What ran before has ended.
  const start = (execPath = exe) => {
    running.clear();
    running.add(windowsPath(execPath));
    const files = { execPath, fs: api, path, warn: (text) => warnings.push(text) };
    return createInstaller({ ...files, repairFiles: captureRepairFiles(files), wowFolder: () => path.join(root, 'World of Warcraft', '_forever_'),
      programs: { run, start: startProgram }, tell: (outcome) => told.push(outcome) });
  };
  return { root, folder, exe, scr, registry, ran, told, warnings, calls, broken, fails, running, start, installer: start(),
    names: () => fs.readdirSync(folder).sort(), sameFile: () => fs.statSync(exe).ino === fs.statSync(scr).ino,
    // A new version, unzipped over the old one.
    update: (bytes, seconds = 1800000000) => { fs.rmSync(exe); fs.writeFileSync(exe, bytes); fs.utimesSync(exe, seconds, seconds); } };
}

const DIALOG = (scr) => ['rundll32.exe', [`desk.cpl,InstallScreenSaver ${scr}`], { windowsVerbatimArguments: true }];
const QUERY = ['reg.exe', ['query', DESKTOP, '/v', 'SCRNSAVE.EXE'], { windowsHide: true }];
const LIST = ['reg.exe', ['query', DESKTOP], { windowsHide: true }];
const DESKTOP_LIST = '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    ScreenSaveActive    REG_SZ    1\r\n\r\n';

test('Use as screensaver makes the .scr a second name of the .exe, in the app\'s own folder, and nothing else', async (t) => {
  const { installer, names, sameFile, calls } = setUp(t);
  await installer.install();
  assert.deepEqual(names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']);
  assert.ok(sameFile());
  assert.ok(!calls.includes('copyFileSync'));
});

test('then it opens Windows\' dialog exactly as Windows\' own Install verb does: one argument as it stands, and shown', async (t) => {
  const { installer, ran, scr, told } = setUp(t);
  await installer.install();
  assert.deepEqual(ran, [DIALOG(scr)]);
  assert.match(ran[0][1][0], /^desk\.cpl,InstallScreenSaver \/.*\/Programs\/AzerothAquarium\/Azeroth Aquarium\.scr$/, 'the path unquoted, its space and all');
  assert.deepEqual(told, ['dialog']);
});

test('where a link is refused it is a copy, and a start afterwards leaves that copy alone', async (t) => {
  const { installer, start, sameFile, scr, names, calls, ran } = setUp(t, { broken: { linkSync: 'EPERM' } });
  await installer.install();
  assert.equal(sameFile(), false);
  assert.equal(fs.readFileSync(scr, 'utf8'), 'build one');
  assert.deepEqual(names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']);
  assert.deepEqual(ran, [DIALOG(scr)]);
  start().repair();
  await start().install();
  assert.equal(calls.filter((name) => name === 'copyFileSync').length, 1, '250 MB are copied once, not at every start');
});

test('an .exe that changed, in size or in time, gets its .scr made again at the next start, as a link or a copy', async (t) => {
  for (const broken of [{}, { linkSync: 'EPERM' }]) {
    const u = setUp(t, { broken });
    u.update('build one', 1800000000);
    await u.start().install();
    u.update('build twenty', 1800000000);
    u.start().repair();
    assert.equal(fs.readFileSync(u.scr, 'utf8'), 'build twenty', 'another size, the same time');
    u.update('BUILD TWENTY', 1800000002);
    u.start().repair();
    assert.equal(fs.readFileSync(u.scr, 'utf8'), 'BUILD TWENTY', 'the same size, another time');
    assert.equal(u.sameFile(), !broken.linkSync);
    assert.deepEqual(u.names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']);
    assert.deepEqual([u.told, u.ran.length], [['dialog'], 1], 'a repair says nothing and opens nothing');
  }
});

test('a start changes nothing while the .exe is the same, nor when the player never asked for a screensaver', async (t) => {
  const used = setUp(t);
  await used.installer.install();
  used.calls.length = 0;
  used.start().repair();
  const unused = setUp(t);
  unused.installer.repair();
  assert.deepEqual(unused.names(), ['AzerothAquarium.exe']);
  for (const { calls } of [used, unused]) assert.deepEqual(calls.filter((name) => name !== 'statSync' && name !== 'lstatSync'), []);
});

test('the .scr\'s own settings do the same, however Windows spells the .scr: it leaves the file for Explorer', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const settings = u.start(path.join(u.folder, 'Azeroth Aquarium.SCR'));
  await settings.install();
  assert.ok(u.sameFile());
  assert.deepEqual([u.told, u.ran, u.warnings], [['dialog', 'dialog'], [DIALOG(u.scr), DIALOG(u.scr)], []]);
  await settings.remove();
  assert.deepEqual([u.told.at(-1), u.names()], ['ready', ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']]);
});

test('a folder that cannot be written to opens no dialog, and says so', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'EPERM', copyFileSync: 'EPERM' } });
  await assert.rejects(u.installer.install(), /EPERM/);
  assert.deepEqual([u.told, u.ran, u.names()], [['folder'], [], ['AzerothAquarium.exe']]);
});

test('a copy that fails half way leaves nothing behind, and an old .scr as it was', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'EPERM', utimesSync: 'EIO' } });
  await assert.rejects(u.installer.install(), /EIO/);
  assert.deepEqual([u.told, u.names()], [['folder'], ['AzerothAquarium.exe']]);
  delete u.broken.utimesSync;
  await u.installer.install();
  u.update('build two, longer');
  u.broken.utimesSync = 'EIO';
  u.start().repair();
  assert.deepEqual([u.names(), fs.readFileSync(u.scr, 'utf8'), u.warnings.length], [['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'build one', 1]);
});

test('an app that lies inside the WoW folder writes nothing there, by any path, and checks removal without moving the folder', async (t) => {
  const u = setUp(t);
  const elsewhere = setUp(t);
  const programs = { run: async () => assert.fail('it ran a program'), start: async () => assert.fail('it started a program') };
  for (const wow of [path.dirname(u.folder), u.folder]) {
    const installer = createInstaller({ execPath: u.exe, wowFolder: () => wow, programs, tell: (o) => u.told.push(o), warn: () => {}, fs, path });
    await assert.rejects(installer.install(), /inside the WoW folder/);
  }
  fs.symlinkSync(u.folder, path.join(elsewhere.root, 'linked'));
  const linked = createInstaller({ execPath: path.join(elsewhere.root, 'linked', 'AzerothAquarium.exe'), wowFolder: () => path.dirname(u.folder),
    programs, tell: (o) => u.told.push(o), warn: () => {}, fs, path });
  await assert.rejects(linked.install(), /inside the WoW folder/);
  assert.deepEqual([u.names(), u.told], [['AzerothAquarium.exe'], ['folder', 'folder', 'folder']]);
  fs.copyFileSync(u.exe, u.scr);
  let selected = u.scr;
  let policy = true;
  const queries = [];
  programs.run = async (tool, args) => {
    queries.push([tool, args]);
    if (args[1] === POLICY) return policy ? listing(POLICY, '    SCRNSAVE.EXE    REG_SZ    ' + selected) : free();
    return listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ' + selected);
  };
  await assert.rejects(linked.remove());
  assert.deepEqual([u.told.at(-1), queries], ['policy', [['reg.exe', ['query', POLICY]]]]);
  policy = false;
  await assert.rejects(linked.remove());
  assert.equal(u.told.at(-1), 'selected');
  selected = '';
  queries.length = 0;
  const before = fs.statSync(u.scr, { bigint: true });
  await linked.remove();
  assert.deepEqual([u.told.at(-1), queries.map(([, args]) => args[1])], ['ready', [POLICY, DESKTOP, POLICY, DESKTOP]]);
  const after = fs.statSync(u.scr, { bigint: true });
  assert.deepEqual([after.dev, after.ino, fs.readFileSync(u.scr, 'utf8')], [before.dev, before.ino, 'build one']);
  // A repair that replaces the screensaver must be observable.
  fs.writeFileSync(u.scr, 'previous build');
  const files = { execPath: u.exe, fs, path, warn: () => {} };
  createInstaller({ ...files, repairFiles: captureRepairFiles(files), wowFolder: () => path.dirname(u.folder) }).repair();
  assert.equal(fs.readFileSync(u.scr, 'utf8'), 'previous build', 'deleting or replacing a file is writing too');
});

test('an old running screensaver stays whole and is never offered after a failed update', async (t) => {
  for (const started of [(u) => u.start(u.scr), (u) => { const viewer = u.start(); u.running.add(u.scr); return viewer; }]) {
    const u = setUp(t);
    await u.installer.install();
    u.update('build two, longer');
    u.broken.linkSync = 'EPERM'; // A staged copy leaves the app's change time alone.
    const installer = started(u);
    installer.repair();
    await assert.rejects(installer.install());
    assert.equal(fs.readFileSync(u.scr, 'utf8'), 'build one');
    assert.deepEqual(u.names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'nothing half made is left');
    assert.deepEqual([u.told, u.ran], [['dialog', 'folder'], [DIALOG(u.scr)]]);
    assert.equal(u.warnings.length, 1);
    delete u.broken.linkSync;
    u.start().repair();
    assert.ok(u.sameFile());
  }
});

for (const action of ['install', 'repair']) {
  for (const kind of ['link', 'copy']) {
    test(action + ' by ' + kind + ' preserves earlier staging files and links', async (t) => {
      for (const entry of ['file', 'link']) {
        const u = setUp(t, { broken: kind === 'copy' ? { linkSync: 'EPERM' } : {} });
        if (action === 'repair') fs.writeFileSync(u.scr, 'old');
        const other = path.join(u.root, 'other');
        const pending = u.scr + '.new';
        fs.writeFileSync(other, 'theirs');
        if (entry === 'file') fs.writeFileSync(pending, 'unfinished');
        else fs.symlinkSync(other, pending);
        const before = fs.lstatSync(pending, { bigint: true });
        await u.start()[action]();
        const after = fs.lstatSync(pending, { bigint: true, throwIfNoEntry: false });
        assert.deepEqual([after?.ino, after?.ctimeNs, after && fs.readFileSync(pending, 'utf8'),
          fs.readFileSync(other, 'utf8'), fs.readFileSync(u.scr, 'utf8'), u.sameFile(), u.names().length],
        [before.ino, before.ctimeNs, entry === 'file' ? 'unfinished' : 'theirs', 'theirs', 'build one', kind === 'link', 3]);
      }
    });
  }
}

test('when Windows\' dialog cannot start, the player is told, and the .scr stays in place', async (t) => {
  const u = setUp(t, { fails: { 'rundll32.exe': 'ENOENT' } });
  await assert.rejects(u.installer.install(), /ENOENT/);
  assert.deepEqual(u.told, ['noDialog']);
  assert.ok(u.sameFile());
});

test('a selected local screensaver stays installed until the player changes Windows, including case and 8.3 aliases', async (t) => {
  const spell = [(scr) => scr, (scr) => scr.toUpperCase(), (scr) => scr.toLowerCase(), (scr) => path.join(path.dirname(scr), 'AZEROT~2.SCR'),
    (scr) => path.join(path.dirname(path.dirname(scr)), 'AZEROT~1', 'AZEROT~2.SCR'),
    (scr) => path.join(path.dirname(path.dirname(scr)), 'AZEROT~1', path.basename(scr))]; // a hard link has no 8.3 name of its own
  for (const spelling of spell) {
    const u = setUp(t, { short: { 'AZEROT~1': 'AzerothAquarium', 'AZEROT~2.SCR': 'Azeroth Aquarium.scr' } });
    await u.installer.install();
    u.registry.value = spelling(u.scr);
    await assert.rejects(u.installer.remove(), /still selected/);
    assert.deepEqual(u.ran.slice(1), [QUERY, QUERY], spelling(u.scr));
    assert.deepEqual([u.registry.value, u.names().length, u.told.at(-1)], [spelling(u.scr), 2, 'selected']);
    u.registry.value = null;
    await u.installer.remove();
    assert.deepEqual(u.ran.slice(3), [QUERY, LIST, QUERY, LIST]);
    assert.deepEqual([u.names(), u.told.at(-1)], [['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'ready']);
  }
  const typed = setUp(t, { typed: true });
  await typed.installer.install();
  typed.registry.value = typed.scr.toUpperCase();
  await assert.rejects(typed.installer.remove(), /still selected/);
  assert.equal(typed.registry.value, typed.scr.toUpperCase());
  assert.equal(typed.told.at(-1), 'selected');
});

test('a verified different screensaver, an empty selection or none leaves the file for Explorer', async (t) => {
  const u = setUp(t);
  const mystify = path.join(u.root, 'Mystify.scr');
  fs.writeFileSync(mystify, 'Windows\' own');
  const twin = path.join(u.root, 'Azeroth Aquarium.scr'); // another copy of the app has one of the same name
  fs.writeFileSync(twin, 'build one');
  for (const value of [mystify, twin, '', null]) {
    await u.installer.install();
    u.registry.value = value;
    u.ran.length = 0;
    await u.installer.remove();
    assert.deepEqual(u.ran, value === null ? [QUERY, LIST, QUERY, LIST] : [QUERY, QUERY], String(value));
    assert.equal(u.registry.value, value);
    assert.deepEqual(u.names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']);
    assert.equal(u.told.at(-1), 'ready');
  }
});

for (const [from, to] of [
  ['ours', 'other'], ['ours', 'same file in other letters'], ['other', 'ours'], ['other', 'different'],
  ['none', 'ours'], ['empty', 'none'], ['none', 'empty'], ['empty', 'empty of another type'],
]) {
  test('a selection change from ' + from + ' to ' + to + ' stops removal before either deletion', async (t) => {
    const u = setUp(t);
    await u.installer.install();
    const choices = {
      ours: u.scr, 'same file in other letters': u.scr.toUpperCase(), other: path.join(u.root, 'Other.scr'),
      different: path.join(u.root, 'Another.scr'), empty: '', none: null, 'empty of another type': '',
    };
    fs.writeFileSync(choices.other, 'other');
    fs.writeFileSync(choices.different, 'different');
    u.registry.value = choices[from];
    u.registry.after = (args) => {
      if (from === 'none' && args.length !== 2) return; // A listing must confirm absence.
      delete u.registry.after;
      u.registry.value = choices[to];
      if (to === 'empty of another type') {
        u.registry.reply = '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_EXPAND_SZ    \r\n\r\n';
      }
    };
    u.calls.length = 0;
    const removed = await u.installer.remove().then(() => true, () => false);
    assert.deepEqual(u.calls.filter((name) => ['unlinkSync', 'renameSync'].includes(name)), []);
    assert.deepEqual([removed, u.registry.value, u.names(), u.told.at(-1)], [false, choices[to], ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'unverified']);
    assert.ok(!u.ran.some(([, [verb]]) => verb === 'delete'));
  });
}

test('a failed second query blocks both registry and file removal', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.registry.value = u.scr;
  u.registry.after = () => { u.fails['reg query'] = 'EACCES'; };
  await assert.rejects(u.installer.remove(), /EACCES/);
  assert.deepEqual([u.ran.slice(1), u.registry.value, u.names().length, u.told.at(-1)], [[QUERY, QUERY], u.scr, 2, 'registry']);
});

test('the same selection must still resolve on the second query', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const other = path.join(u.root, 'Other.scr');
  fs.writeFileSync(other, 'other');
  u.registry.value = other;
  let queries = 0;
  u.registry.after = () => { if (++queries === 2) fs.unlinkSync(other); };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.ran.slice(1), u.registry.value, u.names().length, u.told.at(-1)], [[QUERY, QUERY], other, 2, 'unverified']);
});

test('a selection resolving to a different file on the second query stops removal', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const selected = path.join(u.root, 'Selected.scr');
  const other = path.join(u.root, 'Other.scr');
  fs.writeFileSync(other, 'other');
  fs.symlinkSync(other, selected);
  u.registry.value = selected;
  let queries = 0;
  u.registry.after = () => {
    if (++queries !== 2) return;
    fs.unlinkSync(selected);
    fs.symlinkSync(u.scr, selected);
  };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.ran.slice(1), u.registry.value, u.names().length, u.told.at(-1)], [[QUERY, QUERY], selected, 2, 'unverified']);
});

test('a different local path on the second query stops removal even if the Windows path is unchanged', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'ENOTSUP' } });
  await u.installer.install();
  const other = path.join(u.root, 'Other.scr');
  fs.writeFileSync(other, 'other');
  u.registry.value = other;
  let queries = 0;
  u.registry.after = () => {
    if (++queries !== 2) return;
    fs.unlinkSync(u.scr);
    fs.symlinkSync(other, u.scr);
  };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.ran.slice(1), u.registry.value, fs.readlinkSync(u.scr), u.told.at(-1)], [[QUERY, QUERY], other, other, 'localFile']);
});

test('a different screensaver chosen in Windows permits retry and remains selected', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const other = path.join(u.root, 'Another copy.scr');
  fs.writeFileSync(other, 'different');
  u.registry.value = u.scr;
  await assert.rejects(u.installer.remove(), /still selected/);
  u.registry.value = other;
  await u.installer.remove();
  assert.deepEqual([u.registry.value, u.names(), u.told.at(-1)], [other, ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'ready']);
  assert.deepEqual(u.ran.slice(1), [QUERY, QUERY, QUERY, QUERY]);
});

test('an unresolved selection stops removal immediately and keeps both the setting and the local file', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  for (const value of [path.join(u.root, 'gone', 'Azeroth Aquarium.scr'), 'Azeroth Aquarium.scr']) {
    u.registry.value = value;
    u.ran.length = 0;
    u.told.length = 0;
    u.calls.length = 0;
    const removed = await u.installer.remove().then(() => true, () => false);
    assert.deepEqual(u.calls.filter((name) => ['unlinkSync', 'renameSync'].includes(name)), []);
    assert.deepEqual([removed, u.ran, u.registry.value, u.names(), u.told], [false, [QUERY], value, ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], ['unverified']]);
  }
});

test('relative or padded Windows paths cannot identify this copy even if Windows resolves them to it', async () => {
  const folder = 'C:\\Apps\\B';
  const file = 'Azeroth Aquarium.scr';
  const full = path.win32.join(folder, file);
  const stat = (name) => ({ dev: 1n, birthtimeNs: 1n, mtimeNs: 1n, ctimeNs: 1n, size: 4n, ino: name === folder ? 1n : 2n, isDirectory: () => name === folder, isFile: () => name !== folder });
  for (const cwd of [folder, 'C:\\Apps\\A']) {
    for (const value of [file, 'C:' + file, '\\Apps\\B\\' + file, full + ' ', full]) {
      const verbs = [];
      const told = [];
      const installer = createInstaller({
        execPath: folder + '\\AzerothAquarium.exe', wowFolder: () => 'C:\\WoW', path: path.win32,
        fs: { lstatSync: stat, statSync: stat, realpathSync: { native: (name) => path.win32.resolve(cwd, name.trimEnd()) }, unlinkSync() {} },
        programs: { run: async (_, args) => {
          if (args[1] === POLICY) return free();
          const verb = args[0];
          verbs.push(verb);
          return { stdout: '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ    ' + value + '\r\n\r\n' };
        } },
        tell: (outcome) => told.push(outcome),
      });
      await assert.rejects(installer.remove());
      const expected = value === full ? [['query', 'query'], ['selected']] : [['query'], ['unverified']];
      assert.deepEqual([verbs, told], expected, `${value} from ${cwd}`);
    }
  }
});

test('a second working copy stays selected when this copy has no screensaver file', async (t) => {
  const u = setUp(t);
  const other = path.join(u.root, 'Azeroth Aquarium.scr');
  fs.writeFileSync(other, 'second installation');
  u.registry.value = other;
  await u.installer.remove();
  assert.deepEqual([u.registry.value, u.told, u.ran], [other, ['absent'], [QUERY, QUERY]]);
  assert.equal(fs.readFileSync(other, 'utf8'), 'second installation');
});

test('with the .scr gone already, keep an unresolved setting and stop without changing it', async (t) => {
  const u = setUp(t);
  u.registry.value = u.scr;
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.ran, u.registry.value, u.told], [[QUERY], u.scr, ['missing']]);
});

test('exit code 1 alone cannot confirm that the Windows setting is absent', async (t) => {
  const header = '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n';
  const present = DESKTOP_LIST.slice(0, -2) + '    Scrnsave.exe    REG_SZ    path\r\n\r\n';
  for (const desktop of [undefined, '', header, header + '\r\n', DESKTOP_LIST.replace('Desktop', 'Other'), present]) {
    const u = setUp(t, { fails: { 'reg query': 1 } });
    await u.installer.install();
    u.registry.value = u.scr;
    u.registry.desktop = desktop;
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, u.scr, 'registry']);
  }
});

test('an expandable Windows path stays selected and gets manual guidance', async (t) => {
  for (const useVariable of [true, false]) {
    const u = setUp(t);
    await u.installer.install();
    const value = useVariable ? '%SystemRoot%\\System32\\Mystify.scr' : u.scr;
    u.registry.value = value;
    u.registry.reply = '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_EXPAND_SZ    ' + value + '\r\n\r\n';
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, value, 'unverified']);
  }
});

test('a matching first line cannot prove ownership of a multiline path', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const value = u.scr + '\r\nmore';
  u.registry.value = value;
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, value, 'registry']);
});

test('a backup name in the Desktop listing does not select a screensaver', async (t) => {
  const u = setUp(t, { value: null });
  await u.installer.install();
  u.registry.desktop = DESKTOP_LIST.slice(0, -2) + '    SCRNSAVE.EXE.bak    REG_SZ    path\r\n\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\\Colors\r\n';
  await u.installer.remove();
  assert.deepEqual([u.names().length, u.told.at(-1)], [2, 'ready']);
});

test('unexpected rows in the Desktop listing cannot confirm absence', async (t) => {
  for (const row of ['SCRNSAVE.EXE    REG_SZ    path', 'unexpected']) {
    const u = setUp(t, { value: null });
    await u.installer.install();
    u.registry.desktop = DESKTOP_LIST.slice(0, -2) + row + '\r\n\r\n';
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.names().length, u.told.at(-1)], [2, 'registry']);
  }
});

for (const [label, alter] of [
  ['empty continuation', (value) => value + '\r\n'],
  ['leading space', (value) => ' ' + value],
  ['trailing space', (value) => value + ' '],
]) {
  test('a path with ' + label + ' cannot establish ownership', async (t) => {
    const u = setUp(t);
    await u.installer.install();
    const value = alter(u.scr);
    u.registry.value = value;
    if (value.includes('\r\n')) {
      await assert.rejects(u.installer.remove());
      assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, value, 'registry']);
    } else {
      await assert.rejects(u.installer.remove());
      assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, value, 'unverified']);
    }
  });
}

test('a truncated setting is not an empty path', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.registry.reply = '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ';
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.names().length, u.told.at(-1)], [2, 'registry']);
});

test('a malformed Desktop value type cannot confirm absence', async (t) => {
  const u = setUp(t, { value: null });
  await u.installer.install();
  u.registry.desktop = DESKTOP_LIST.replace('REG_SZ', 'REG_SZ_BROKEN');
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.names().length, u.told.at(-1)], [2, 'registry']);
});

test('an unreadable reply is not the same as an empty screensaver setting', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.registry.value = u.scr;
  for (const reply of ['unexpected', '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ_BROKEN    path\r\n\r\n']) {
    u.registry.reply = reply;
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, u.scr, 'registry']);
  }
});

test('a Windows query error leaves the file and the selection intact', async (t) => {
  const u = setUp(t, { fails: { 'reg query': 'ENOENT' } });
  await u.installer.install();
  u.registry.value = u.scr;
  await assert.rejects(u.installer.remove(), /ENOENT/);
  assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, u.scr, 'registry']);
});

test('a running standalone screensaver also leaves the file for Explorer', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'EPERM' } });
  await u.installer.install();
  u.registry.value = null;
  await u.start(u.scr).remove();
  assert.deepEqual([u.registry.value, u.names().length, u.told.at(-1)], [null, 2, 'ready']);
});

test('a new selection after the final query survives removal', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.registry.value = u.scr;
  const other = path.join(u.root, 'Other.scr');
  fs.writeFileSync(other, 'other');
  let queries = 0;
  u.registry.after = ([verb]) => {
    if (verb === 'query' && ++queries === 2) u.registry.value = other;
  };
  const removed = await u.installer.remove().then(() => true, () => false);
  assert.deepEqual([removed, u.registry.value, u.names().length], [false, other, 2]);
  assert.deepEqual([queries, u.told.at(-1)], [2, 'selected']);
  assert.ok(!u.ran.some(([, [verb]]) => verb === 'delete'));
});

test('a switch to this copy after the final reply never removes a file or changes Windows', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.calls.length = 0;
  let count = 0;
  u.registry.after = () => { if (++count === 2) u.registry.value = u.scr; };
  await u.installer.remove();
  assert.deepEqual([u.registry.value, u.told.at(-1), u.names().length, count], [u.scr, 'ready', 2, 2]);
  assert.ok(u.calls.every((name) => name === 'lstatSync'));
  await assert.rejects(u.installer.remove(), /still selected/);
  assert.deepEqual([u.told.at(-1), u.names().length], ['selected', 2]);
});

test('a changed local file under the same name stops the Explorer instructions', async (t) => {
  // Use a standalone copy so replacing the file leaves the .exe metadata alone.
  const u = setUp(t, { broken: { linkSync: 'ENOTSUP' } });
  await u.installer.install();
  let calls = 0;
  u.registry.after = () => {
    if (++calls === 2) {
      fs.unlinkSync(u.scr);
      fs.writeFileSync(u.scr, 'replacement');
    }
  };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told.at(-1), fs.readFileSync(u.scr, 'utf8')], ['localFile', 'replacement']);
});

test('a missing local file is distinct from an unreadable one or a folder', async (t) => {
  const u = setUp(t);
  await u.installer.remove();
  assert.equal(u.told.at(-1), 'absent');
  fs.mkdirSync(u.scr);
  await assert.rejects(u.installer.remove());
  assert.equal(u.told.at(-1), 'localFile');
  fs.rmdirSync(u.scr);
  u.broken.local = 'EACCES';
  await assert.rejects(u.installer.remove());
  assert.equal(u.told.at(-1), 'localFile');
});

test('an existing folder or a non-screensaver program is an uncertain Windows selection', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const different = path.join(u.root, 'different.exe');
  fs.writeFileSync(different, 'other program');
  for (const value of [u.exe, u.folder, different]) {
    u.registry.value = value;
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.registry.value, u.told.at(-1), u.names().length], [value, 'unverified', 2]);
  }
});

test('a selected folder named like a screensaver cannot authorize Explorer instructions', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.registry.value = path.join(u.root, 'Other.scr');
  fs.mkdirSync(u.registry.value);
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told.at(-1), u.names().length], ['unverified', 2]);
});

test('a different selection file under the same Windows path stops the check', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.registry.value = path.join(u.root, 'Other.scr');
  fs.writeFileSync(u.registry.value, 'first');
  let count = 0;
  u.registry.after = () => {
    if (++count === 2) {
      fs.renameSync(u.registry.value, u.registry.value + '.old');
      fs.writeFileSync(u.registry.value, 'other');
    }
  };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told.at(-1), u.names().length], ['unverified', 2]);
});

test('a replacement file during the first query must not get Explorer instructions', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'ENOTSUP' } });
  await u.installer.install();
  u.registry.after = () => {
    delete u.registry.after;
    fs.unlinkSync(u.scr);
    // Identical bytes must not hide an identity change.
    fs.copyFileSync(u.exe, u.scr);
  };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told.at(-1), u.ran.slice(1), fs.readFileSync(u.scr, 'utf8')], ['localFile', [QUERY], 'build one']);
});

test('two different paths to the same file are uncertain even after both resolve', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const alias = path.join(u.root, 'alias.scr');
  fs.linkSync(u.scr, alias);
  u.registry.value = alias;
  await assert.rejects(u.start().remove());
  assert.deepEqual([u.told.at(-1), u.ran.slice(1), u.names().length], ['unverified', [QUERY], 2]);
});

test('an unrelated file already present before both checks never gets deletion instructions', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  fs.unlinkSync(u.scr);
  fs.writeFileSync(u.scr, 'other app');
  const installed = fs.statSync(u.exe);
  fs.utimesSync(u.scr, installed.atime, installed.mtime);
  await assert.rejects(u.start().remove());
  assert.deepEqual([u.told.at(-1), fs.readFileSync(u.scr, 'utf8')], ['localFile', 'other app']);
});

test('a copy comparison covers the very last byte and stops on a read error', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'ENOTSUP' } });
  const bytes = Buffer.alloc(200001, 1);
  fs.writeFileSync(u.exe, bytes);
  const installer = u.start();
  await installer.install();
  await installer.remove();
  assert.equal(u.told.at(-1), 'ready');
  bytes[bytes.length - 1]++;
  fs.writeFileSync(u.scr, bytes);
  await assert.rejects(u.start().remove());
  assert.equal(u.told.at(-1), 'localFile');
  fs.copyFileSync(u.exe, u.scr);
  u.broken.createReadStream = 'EACCES';
  await assert.rejects(u.start().remove());
  assert.deepEqual([u.told.at(-1), u.names().length], ['localFile', 2]);
});

test('a changed canonical local path stops Explorer guidance even with identical file identity', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  let changed = false;
  const native = fs.realpathSync.native;
  const api = Object.create(fs);
  // The case changes but the directory metadata stays the same.
  const alternate = u.folder.toUpperCase();
  api.lstatSync = (name, options) => fs.lstatSync(name === alternate ? u.folder : name, options);
  api.realpathSync = { native(name) {
    if (changed && name === u.folder) return alternate;
    if (changed && name === u.scr) return path.join(alternate, path.basename(u.scr));
    return native(name);
  } };
  let calls = 0;
  const installer = createInstaller({ execPath: u.exe, wowFolder: () => path.join(u.root, 'wow'), fs: api, path,
    tell: (outcome) => u.told.push(outcome),
    programs: { run: async (_, args) => {
      if (args[1] === POLICY) return free();
      changed = ++calls === 2;
      return { stdout: '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ    \r\n\r\n' };
    } },
  });
  await assert.rejects(installer.remove());
  assert.deepEqual([calls, u.told.at(-1), u.names().length], [2, 'restart', 2]);
});

test('a new application during the last query invalidates the ownership check', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'ENOTSUP' } });
  await u.installer.install();
  let calls = 0;
  u.registry.after = () => { if (++calls === 2) u.update('new build'); };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told.at(-1), fs.readFileSync(u.scr, 'utf8')], ['restart', 'build one']);
});

test('a local access failure during a Windows query gives local file advice', async (t) => {
  for (const when of [1, 2]) {
    const u = setUp(t);
    await u.installer.install();
    let calls = 0;
    u.registry.after = () => { if (++calls === when) u.broken.local = 'EACCES'; };
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.told.at(-1), calls, u.names().length], ['localFile', when, 2]);
  }
});

// Group Policy can override a blank ordinary Desktop setting.
test('Windows policy selecting this file blocks Explorer advice on either check', async (t) => {
  for (const when of [1, 2]) {
    const u = setUp(t);
    await u.installer.install();
    u.registry.policy = (key, count) => count === when ? listing(key, '    ScrnSave.Exe    REG_SZ    ' + u.scr) : free();
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.told.at(-1), u.names().length, u.registry.checks], ['policy', 2,
      Array(when).fill(['reg.exe', ['query', POLICY], { windowsHide: true }])]);
  }
});

test('unreadable or ambiguous Windows policy keeps all files in place', async (t) => {
  for (const policy of [
    () => { throw failure('EACCES'); },
    () => { throw failure(1); },
    () => listing(POLICY, ''),
    () => listing(POLICY, '    SCRNSAVE.EXE    REG_SZ    '),
    () => listing(POLICY, 'unexpected'),
    () => listing(DESKTOP, '    ScreenSaveActive    REG_SZ    1'),
    () => ({ stdout: free().stdout.trimEnd() }),
    (key) => {
      if (key === POLICY) throw failure(1);
      return listing(key, 'HKEY_CURRENT_USER\\Software\\Policies\\Microsoft\\Windows\\Control Panel\\DESKTOP');
    },
  ]) {
    const u = setUp(t);
    await u.installer.install();
    u.registry.policy = policy;
    await assert.rejects(u.installer.remove());
    assert.deepEqual([u.told.at(-1), u.names().length], ['policy', 2]);
  }
});

test('a positive listing of the nearest parent can establish a missing policy branch twice', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const windows = 'HKCU\\Software\\Policies\\Microsoft\\Windows';
  u.registry.policy = (key) => {
    if (key !== windows) throw failure(1);
    return { stdout: '\r\nHKEY_CURRENT_USER\\Software\\Policies\\Microsoft\\Windows\\Explorer\r\n' };
  };
  await u.installer.remove();
  const expected = [POLICY, windows + '\\Control Panel', windows];
  assert.deepEqual([u.told.at(-1), u.registry.checks.map(([, args]) => args[1])], ['ready', expected.concat(expected)]);
});

test('a file missing at the start is reported even when a Windows check fails', async (t) => {
  for (const when of [1, 2]) {
    for (const error of ['missingPolicy', 'missingRegistry']) {
      const u = setUp(t);
      u.registry.policy = (_, count) => {
        if (count === when) {
          if (error === 'missingPolicy') throw failure('EACCES');
          u.fails['reg query'] = 'EACCES';
        }
        return free();
      };
      await assert.rejects(u.installer.remove(), /EACCES/);
      assert.deepEqual([u.told, u.names()], [[error], ['AzerothAquarium.exe']]);
    }
  }
});

for (const mode of ['denied', 'redirected', 'wow-denied', 'vanished']) {
  test('the physical application folder determines removal when ' + mode, async (t) => {
    const u = setUp(t);
    const elsewhere = setUp(t);
    const link = path.join(elsewhere.root, 'linked');
    const wow = path.join(elsewhere.root, 'wow');
    fs.symlinkSync(u.folder, link);
    fs.symlinkSync(path.dirname(u.folder), wow);
    if (mode !== 'vanished') fs.copyFileSync(u.exe, u.scr);
    const api = Object.create(fs);
    api.realpathSync = { native(name) {
      if (name === link && mode !== 'wow-denied') {
        if (mode === 'redirected') return elsewhere.folder;
        throw failure(mode === 'vanished' ? 'ENOENT' : 'EACCES');
      }
      if (name === wow && mode === 'wow-denied') throw failure('EACCES');
      return fs.realpathSync.native(name);
    } };
    const installer = createInstaller({
      execPath: path.join(link, 'AzerothAquarium.exe'), wowFolder: () => wow, fs: api, path,
      programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ') },
      tell: (outcome) => u.told.push(outcome),
    });
    if (mode === 'wow-denied') await installer.remove();
    else await assert.rejects(installer.remove(), undefined, mode);
    assert.deepEqual([u.told, u.names().length], [[mode === 'wow-denied' ? 'ready' : 'restart'], mode === 'vanished' ? 1 : 2], mode);
  });
}

test('a dangling link above WoW stops installation before creating the screensaver', async (t) => {
  const u = setUp(t);
  fs.symlinkSync(path.join(u.root, 'missing'), path.join(u.root, 'World of Warcraft'));
  await assert.rejects(u.installer.install(), { code: 'ENOENT' });
  assert.deepEqual([u.names(), u.ran, u.told], [['AzerothAquarium.exe'], [], ['folder']]);
});

for (const which of ['screensaver', 'application']) {
  test('a different ' + which + ' opened for comparison cannot confirm ownership', async (t) => {
    const u = setUp(t);
    fs.writeFileSync(u.scr, 'other app'); // same length as 'build one'
    const target = which === 'screensaver' ? u.scr : u.exe;
    const substitute = path.join(u.root, 'substitute');
    fs.copyFileSync(which === 'screensaver' ? u.exe : u.scr, substitute);
    const api = Object.create(fs);
    let switched = false;
    api.createReadStream = (name, options) => {
      if (name !== target) return fs.createReadStream(name, options);
      // A junction leads elsewhere only while Windows opens this name.
      switched = true;
      return fs.createReadStream(substitute, options);
    };
    const installer = createInstaller({ execPath: u.exe, wowFolder: () => path.join(u.root, 'wow'), fs: api, path,
      tell: (outcome) => u.told.push(outcome),
      programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ') },
    });
    const stopped = await installer.remove().then(() => false, () => true);
    assert.deepEqual([switched, stopped, u.told, fs.readFileSync(u.scr, 'utf8')], [true, true, ['localFile'], 'other app']);
  });
}

for (const change of ['redirected', 'replaced', 'unchanged']) {
  test('the removal check stays with the launch folder when ' + change, async (t) => {
    const a = setUp(t);
    const b = setUp(t);
    fs.linkSync(a.exe, a.scr);
    fs.linkSync(b.exe, b.scr);
    const alias = path.join(a.root, 'launch');
    fs.symlinkSync(a.folder, alias, 'junction');
    const app = createInstaller({ execPath: path.join(alias, path.basename(a.exe)), fs, path,
      wowFolder: () => path.join(a.root, 'wow'), tell: (answer) => a.told.push(answer),
      programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ') },
    });
    if (change === 'redirected') {
      fs.unlinkSync(alias);
      fs.symlinkSync(b.folder, alias, 'junction');
    }
    if (change === 'replaced') {
      fs.renameSync(a.folder, path.join(a.root, 'old'));
      fs.renameSync(b.folder, a.folder);
    }
    const result = await app.remove().then(() => true, () => false);
    const stable = change === 'unchanged';
    assert.deepEqual([result, a.told], [stable, [stable ? 'ready' : 'restart']]);
  });
}

test('an ambiguous registry byte cannot select the wrong copy for deletion', async (t) => {
  const { createPrograms } = require('../../src/main/programs.js');
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-encoding-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const folder = path.join(root, 'Café');
  const second = path.join(root, 'Caf\uFFFD');
  fs.mkdirSync(folder);
  fs.mkdirSync(second);
  const exe = path.join(folder, 'AzerothAquarium.exe');
  const scr = path.join(folder, 'Azeroth Aquarium.scr');
  const other = path.join(second, 'Azeroth Aquarium.scr');
  fs.writeFileSync(exe, 'viewer');
  fs.linkSync(exe, scr);
  fs.writeFileSync(other, 'another');
  const told = [];
  const programs = createPrograms({ platform: 'win32', execFile(file, args, options, done) {
    const reply = args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ' + scr);
    // CP437 byte 0x82 is é. UTF-8 replacement gives the other file.
    const bytes = Buffer.from(reply.stdout.replace('é', '\x82'), 'latin1');
    done(null, options.encoding === 'buffer' ? bytes : bytes.toString('utf8'));
  } });
  const app = createInstaller({ execPath: exe, wowFolder: () => path.join(root, 'wow'), programs, fs, path,
    tell: (answer) => told.push(answer) });
  const ok = await app.remove().then(() => true, () => false);
  assert.deepEqual([ok, told, fs.readFileSync(scr, 'utf8'), fs.readFileSync(other, 'utf8')], [false, ['registry'], 'viewer', 'another']);
});

test('a new local file during an unresolved selection cannot be reported missing', async (t) => {
  const u = setUp(t);
  u.registry.value = path.join(u.root, 'unresolved.scr');
  u.registry.after = () => fs.writeFileSync(u.scr, 'arrived');
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told, fs.readFileSync(u.scr, 'utf8')], [['localFile'], 'arrived']);
});

test('a failed launch lookup requires a restart even if the folder is readable now', async (t) => {
  const u = setUp(t);
  let denied = true;
  const api = Object.create(fs);
  api.realpathSync = { native(name) {
    if (denied && name === u.folder) throw failure('EACCES');
    return fs.realpathSync.native(name);
  } };
  const installer = createInstaller({ execPath: u.exe, wowFolder: () => path.join(u.root, 'wow'), fs: api, path,
    tell: (outcome) => u.told.push(outcome),
    programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    ') },
  });
  denied = false;
  await assert.rejects(installer.remove());
  assert.deepEqual(u.told, ['restart']);
});

test('matching path case after folding cannot identify two different screensavers', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const alternate = path.join(path.dirname(u.folder), 'azerothaquarium', path.basename(u.scr));
  const other = path.join(u.root, 'other.scr');
  fs.writeFileSync(other, 'different');
  // Simulate distinct directories on a case-sensitive Windows volume.
  const api = Object.create(fs);
  api.realpathSync = { native: (name) => name === alternate ? alternate : fs.realpathSync.native(name) };
  api.statSync = (name, options) => fs.statSync(name === alternate ? other : name, options);
  const installer = createInstaller({ execPath: u.exe, wowFolder: () => u.root, fs: api, path,
    tell: (outcome) => u.told.push(outcome),
    programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ' + alternate) },
  });
  await assert.rejects(installer.remove());
  assert.equal(u.told.at(-1), 'unverified');
});

test('a launch through a junction inside WoW names only the physical folder', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const wow = path.join(u.root, 'game');
  const alias = path.join(wow, 'shortcut');
  fs.mkdirSync(wow);
  fs.symlinkSync(u.folder, alias, 'junction');
  const installer = createInstaller({ execPath: path.join(alias, path.basename(u.exe)), wowFolder: () => wow,
    tell: (outcome) => u.told.push(outcome), fs, path,
    programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ') },
  });
  await installer.remove();
  assert.deepEqual([u.told.at(-1), installer.launchFolder, u.names().length], ['ready', u.folder, 2]);
});

test('a folder shared with WoW still allows Explorer guidance for just the verified file', async (t) => {
  const u = setUp(t);
  fs.copyFileSync(u.exe, u.scr);
  const other = path.join(u.folder, 'unrelated.txt');
  fs.writeFileSync(other, 'keep');
  const installer = createInstaller({ execPath: u.exe, wowFolder: () => u.folder, fs, path,
    tell: (outcome) => u.told.push(outcome),
    programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ') },
  });
  await installer.remove();
  assert.deepEqual([u.told, u.names(), fs.readFileSync(other, 'utf8')],
    [['ready'], ['Azeroth Aquarium.scr', 'AzerothAquarium.exe', 'unrelated.txt'], 'keep']);
});

test('an app update during the first Windows query cannot validate a different file', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'other app');
  u.registry.after = () => {
    delete u.registry.after;
    u.update('other app');
  };
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told, fs.readFileSync(u.scr, 'utf8')], [['restart'], 'other app']);
});

test('an app update between launch and the removal request requires a restart', async (t) => {
  const u = setUp(t);
  const previous = path.join(u.root, 'previous.exe');
  fs.linkSync(u.exe, previous);
  u.update('new build');
  fs.copyFileSync(u.exe, u.scr);
  await assert.rejects(u.installer.remove());
  assert.deepEqual([u.told, fs.readFileSync(u.scr, 'utf8')], [['restart'], 'new build']);
});

for (const file of ['scr', 'exe']) {
  for (const change of ['rewrite', 'symlink']) {
    test('automatic repair leaves the folder alone after a ' + change + ' of the ' + file, (t) => {
      const u = setUp(t);
      fs.writeFileSync(u.scr, 'old');
      const name = u[file];
      if (change === 'symlink') {
        fs.renameSync(name, name + '.saved');
        fs.symlinkSync(name + '.saved', name);
      }
      const installer = u.start();
      if (change === 'rewrite') {
        fs.writeFileSync(name, 'x'.repeat(fs.statSync(name).size));
        fs.utimesSync(name, 1700000000, 1700000000);
      }
      const before = fs.lstatSync(u.scr).ino;
      fs.writeFileSync(u.scr + '.new', 'pending');
      installer.repair();
      assert.deepEqual([fs.lstatSync(u.scr).ino, fs.existsSync(u.scr + '.new'), u.told, u.ran],
        [before, true, [], []]);
    });
  }
}

test('automatic repair tolerates a copy timestamp less than one millisecond away in either direction', (t) => {
  const u = setUp(t);
  fs.utimesSync(u.exe, 1700000000, 1700000000);
  const repaired = [];
  for (const delta of [-0.0015, -0.0005, 0.0005, 0.0015]) {
    fs.copyFileSync(u.exe, u.scr);
    fs.utimesSync(u.scr, 1700000000, 1700000000 + delta);
    u.start().repair();
    repaired.push(u.sameFile());
    fs.unlinkSync(u.scr);
  }
  assert.deepEqual(repaired, [true, false, false, true]);
});

test('a fallback repair uses the checked timestamps once and the next start keeps that copy', (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'old');
  fs.utimesSync(u.exe, 1700000000, 1700000000);
  const lookups = { statSync: 0, lstatSync: 0 };
  const copies = [];
  const disk = {
    ...fs,
    linkSync() { throw failure('EPERM'); },
    utimesSync(name, access, modified) {
      copies.push([access.getTime(), modified.getTime()]);
      fs.utimesSync(name, access, modified);
    },
  };
  for (const method of ['statSync', 'lstatSync']) {
    disk[method] = (file, options) => {
      const entry = fs[method](file, options);
      if (file === u.exe || file === u.scr) lookups[method]++;
      if (file === u.exe && options?.bigint) {
        // A timestamp just short of the next millisecond. Truncating it and
        // then rounding down again in utimes can lose a full millisecond.
        entry.mtimeNs = 1700000000001999999n;
        entry.mtimeMs = entry.mtimeNs / 1000000n;
      }
      return entry;
    };
  }
  const files = { execPath: u.exe, fs: disk, path, warn: (text) => u.warnings.push(text) };
  for (let start = 0; start < 2; start++) {
    createInstaller({ ...files, observed: null, repairFiles: captureRepairFiles(files), wowFolder: () => path.join(u.root, 'game') }).repair();
  }
  // Two files checked twice at each of the two starts.
  assert.deepEqual([lookups, copies, fs.readFileSync(u.scr, 'utf8'), u.warnings],
    [{ statSync: 0, lstatSync: 8 }, [[1700000000000, 1700000000002]], 'build one', []]);
});

for (const delta of [-1000000n, 1000000n]) {
  test('automatic repair replaces a copy exactly one millisecond apart at ' + delta + ' ns', (t) => {
    const u = setUp(t);
    fs.copyFileSync(u.exe, u.scr);
    // Inject exact differences without converting fractional milliseconds through a Date.
    const time = fs.lstatSync(u.exe, { bigint: true }).mtimeNs;
    const disk = { ...fs, lstatSync(file, options) {
      const entry = fs.lstatSync(file, options);
      if (file === u.scr && options?.bigint) entry.mtimeNs = time + delta;
      return entry;
    } };
    const files = { execPath: u.exe, fs: disk, path, warn: (text) => u.warnings.push(text) };
    createInstaller({ ...files, observed: null, repairFiles: captureRepairFiles(files), wowFolder: () => path.join(u.root, 'game') }).repair();
    assert.deepEqual([u.sameFile(), u.warnings], [true, []]);
  });
}

test('a removal request leaves the current selection and both program names unchanged', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.registry.value = u.scr;
  const before = fs.lstatSync(u.scr, { bigint: true });
  const result = await u.installer.remove().then(() => true, () => false);
  const after = fs.lstatSync(u.scr, { bigint: true, throwIfNoEntry: false });
  assert.deepEqual([result, u.registry.value, after?.ino, after?.ctimeNs, u.told.at(-1)],
    [false, u.scr, before.ino, before.ctimeNs, 'selected']);
});

test('even a selected copy needs matching contents before giving Windows instructions', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'other app');
  u.registry.value = u.scr;
  const before = fs.lstatSync(u.scr);
  const ok = await u.installer.remove().then(() => true, () => false);
  assert.deepEqual([ok, u.ran, u.told, u.registry.value, fs.lstatSync(u.scr).ino, fs.readFileSync(u.scr, 'utf8')],
    [false, [QUERY], ['localFile'], u.scr, before.ino, 'other app']);
});

test('a selected replacement application cannot become the launch reference', async (t) => {
  const u = setUp(t);
  fs.linkSync(u.exe, path.join(u.root, 'running.exe'));
  u.update('new build');
  fs.copyFileSync(u.exe, u.scr);
  u.registry.value = u.scr;
  const ok = await u.installer.remove().then(() => true, () => false);
  assert.deepEqual([ok, u.told, u.ran, u.registry.value, fs.readFileSync(u.scr, 'utf8')],
    [false, ['restart'], [], u.scr, 'new build']);
});

for (const alias of ['directory', 'name']) {
  test('case-only ' + alias + ' differences can hide another hard link selected in Windows', async (t) => {
    const u = setUp(t);
    fs.linkSync(u.exe, u.scr);
    const folder = alias === 'directory' ? path.join(path.dirname(u.folder), 'azerothaquarium') : u.folder;
    const other = path.join(folder, alias === 'name' ? 'azeroth aquarium.scr' : path.basename(u.scr));
    // Simulate a case-sensitive volume even on a case-insensitive test host.
    const link = path.join(u.root, 'alias.scr');
    fs.linkSync(u.scr, link);
    const api = Object.create(fs);
    api.realpathSync = { native: (name) => name === other ? other : fs.realpathSync.native(name) };
    api.statSync = (name, options) => fs.statSync(name === other ? link :
      alias === 'directory' && name === folder ? u.root : name, options);
    api.readdirSync = (name) => [...fs.readdirSync(name), path.basename(other)];
    const installer = createInstaller({ execPath: u.exe, fs: api, path,
      tell: (outcome) => u.told.push(outcome),
      programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ' + other) },
    });
    const ok = await installer.remove().then(() => true, () => false);
    assert.deepEqual([ok, u.told, fs.readFileSync(link, 'utf8'), u.sameFile()], [false, ['unverified'], 'build one', true]);
  });
}

for (const selected of [true, false]) {
  for (const mode of ['viewer', 'settings']) {
    test('restoring modification time cannot hide an executable rewrite in ' + mode + ' with selected ' + selected, async (t) => {
      const u = setUp(t);
      const seconds = 1700000000;
      fs.utimesSync(u.exe, seconds, seconds);
      fs.writeFileSync(u.scr, 'build two');
      const installer = u.start(mode === 'viewer' ? u.exe : u.scr);
      // Ensure a distinct change time even on a low-resolution test clock.
      await new Promise((resolve) => setTimeout(resolve, 15));
      fs.writeFileSync(u.exe, 'build two');
      fs.utimesSync(u.exe, seconds, seconds);
      u.registry.value = selected ? u.scr : '';
      const ok = await installer.remove().then(() => true, () => false);
      assert.deepEqual([ok, u.told, u.ran, fs.readFileSync(u.scr, 'utf8')], [false, ['restart'], [], 'build two']);
    });
  }
}

for (const method of ['install', 'repair']) {
  for (const kind of ['link', 'copy']) {
    test('removal verifies our own successful ' + method + ' of a new ' + kind, async (t) => {
      const u = setUp(t, { broken: kind === 'copy' ? { linkSync: 'ENOTSUP' } : {} });
      fs.writeFileSync(u.scr, 'old');
      const installer = u.start();
      await installer[method]();
      await installer.remove();
      assert.deepEqual([u.told.at(-1), u.sameFile(), fs.readFileSync(u.scr, 'utf8')], ['ready', kind === 'link', 'build one']);
    });
  }
}

for (const change of ['keep', 'replace', 'remove']) {
  test('a retry checks the same copy first seen after a launch with no screensaver, ' + change, async (t) => {
    const u = setUp(t);
    fs.copyFileSync(u.exe, u.scr);
    u.registry.value = u.scr;
    const selected = await u.installer.remove().then(() => true, () => false);
    u.registry.value = '';
    if (change !== 'keep') fs.renameSync(u.scr, u.scr + '.old');
    if (change === 'replace') fs.copyFileSync(u.exe, u.scr);
    const retry = await u.installer.remove().then(() => true, () => false);
    const file = change === 'remove' ? u.scr + '.old' : u.scr;
    const kept = change === 'keep';
    assert.deepEqual([selected, retry, u.told, u.ran.length, fs.readFileSync(file, 'utf8')],
      [false, kept, ['selected', kept ? 'ready' : change === 'remove' ? 'gone' : 'localFile'], kept ? 4 : 2, 'build one']);
  });
}

for (const mode of ['viewer', 'settings']) {
  test('a previously present copy missing before removal is reported in ' + mode, async (t) => {
    const u = setUp(t);
    fs.copyFileSync(u.exe, u.scr);
    const installer = u.start(mode === 'viewer' ? u.exe : u.scr);
    u.registry.value = u.scr;
    fs.renameSync(u.scr, u.scr + '.moved');
    const first = await installer.remove().then(() => true, () => false);
    const retry = await installer.remove().then(() => true, () => false);
    assert.deepEqual([first, retry, u.told, u.ran, u.registry.value, fs.readFileSync(u.scr + '.moved', 'utf8')],
      [false, false, ['gone', 'gone'], [], u.scr, 'build one']);
  });
}

for (const change of ['keep', 'redirect', 'remove']) {
  test('verify the original Windows path after the final resolution, ' + change, async (t) => {
    const u = setUp(t);
    fs.copyFileSync(u.exe, u.scr);
    const selected = path.join(u.root, 'Selected.scr');
    const other = path.join(u.root, 'Other.scr');
    fs.writeFileSync(other, 'other');
    fs.symlinkSync(other, selected);
    const api = Object.create(fs);
    let checks = 0;
    api.realpathSync = { native(name) {
      const target = fs.realpathSync.native(name);
      if (name === selected && ++checks === 4 && change !== 'keep') {
        fs.unlinkSync(selected);
        if (change === 'redirect') fs.symlinkSync(u.scr, selected);
      }
      return target;
    } };
    const installer = createInstaller({ execPath: u.exe, fs: api, path,
      tell: (outcome) => u.told.push(outcome),
      programs: { run: async (_, args) => args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ' + selected) },
    });
    const ok = await installer.remove().then(() => true, () => false);
    assert.deepEqual([ok, u.told, checks, fs.readFileSync(u.scr, 'utf8')],
      [change === 'keep', [change === 'keep' ? 'ready' : 'unverified'], 4, 'build one']);
  });
}

for (const action of ['install', 'update', 'repair']) {
  for (const method of ['linkSync', 'copyFileSync']) {
    test(action + ' leaves a collision at ' + method + ' alone and uses another name on retry', async (t) => {
      const u = setUp(t);
      const manual = action !== 'repair';
      if (action !== 'install') fs.writeFileSync(u.scr, 'old');
      const api = Object.create(fs);
      const attempts = [];
      const removed = [];
      let copies = 0;
      api.unlinkSync = (file) => { removed.push(file); fs.unlinkSync(file); };
      api.linkSync = (from, to) => {
        if (method === 'copyFileSync') throw failure('EPERM');
        attempts.push(to);
        if (attempts.length === 1) fs.writeFileSync(to, 'another writer');
        fs.linkSync(from, to);
      };
      api.copyFileSync = (from, to, flags) => {
        copies++;
        if (method === 'copyFileSync') {
          attempts.push(to);
          if (attempts.length === 1) fs.writeFileSync(to, 'another writer');
        }
        fs.copyFileSync(from, to, flags);
      };
      const attempt = async () => {
        const files = { execPath: u.exe, fs: api, path, warn: (text) => u.warnings.push(text) };
        const installer = createInstaller({ ...files, repairFiles: captureRepairFiles(files),
          wowFolder: () => path.join(u.root, 'game'), tell: (outcome) => u.told.push(outcome),
          programs: { start: async (...args) => u.ran.push(args) } });
        return manual ? installer.install() : installer.repair();
      };
      const result = await attempt().then(() => 'ok', (err) => err.code);
      const first = attempts[0];
      assert.deepEqual([result, removed, copies, u.ran, u.told, u.warnings.length,
        fs.existsSync(first) && fs.readFileSync(first, 'utf8'), fs.existsSync(u.scr) && fs.readFileSync(u.scr, 'utf8')],
      [manual ? 'EEXIST' : 'ok', [], method === 'copyFileSync' ? 1 : 0, [],
        manual ? ['occupied'] : [], manual ? 0 : 1, 'another writer', action === 'install' ? false : 'old']);
      await attempt();
      assert.deepEqual([attempts.length, attempts[1] !== first, path.dirname(first), fs.readFileSync(first, 'utf8'),
        fs.readFileSync(u.scr, 'utf8'), u.ran, u.names().length],
      [2, true, u.folder, 'another writer', 'build one', manual ? [DIALOG(u.scr)] : [], 3]);
    });
  }
}

for (const action of ['install', 'repair']) {
  for (const kind of ['link', 'copy']) {
    for (const failureMode of ['unreadable', 'replaced']) {
      test('a failed staging check stops ' + action + ' when the ' + kind + ' is ' + failureMode, async (t) => {
        const u = setUp(t);
        const disk = Object.create(fs);
        if (kind === 'copy') disk.linkSync = () => { throw failure('EPERM'); };
        const calls = [];
        const warnings = [];
        let staged;
        disk.lstatSync = (file, options) => {
          if (file.endsWith('.new')) {
            staged = file;
            if (failureMode === 'unreadable') throw failure('EACCES');
            fs.renameSync(file, file + '.original');
            fs.writeFileSync(file, 'someone else');
          }
          return fs.lstatSync(file, options);
        };
        disk.unlinkSync = (file) => { calls.push('unlink'); fs.unlinkSync(file); };
        disk.renameSync = (from, to) => { calls.push('publish'); fs.renameSync(from, to); };
        const options = { execPath: u.exe, fs: disk, path, warn: (text) => warnings.push(text) };
        fs.writeFileSync(u.scr, 'older');
        const installer = createInstaller({ ...options, repairFiles: captureRepairFiles(options),
          wowFolder: () => path.join(u.root, 'game'), tell: (result) => calls.push(result),
          programs: { start: async () => calls.push('dialog') } });
        const accepted = await Promise.resolve().then(() => installer[action]()).then(() => true, () => false);
        const manual = action === 'install';
        assert.deepEqual([accepted, calls, warnings.length, fs.readFileSync(u.scr, 'utf8'),
          Boolean(staged) && fs.existsSync(staged) && fs.readFileSync(staged, 'utf8')],
        [!manual, manual ? ['staging'] : [], manual ? 0 : 1, 'older',
          failureMode === 'unreadable' ? 'build one' : 'someone else']);
      });
    }
  }
}

test('a failed launch observation stops installation before staging', async (t) => {
  const u = setUp(t);
  const disk = Object.create(fs);
  disk.lstatSync = (file, options) => {
    if (file.endsWith('.new')) throw failure('EACCES');
    return fs.lstatSync(file, options);
  };
  const installer = createInstaller({ observed: null, execPath: u.exe, fs: disk, path,
    wowFolder: () => path.join(u.root, 'game'), tell: (result) => u.told.push(result),
    programs: { start: async (...args) => u.ran.push(args) } });
  const ok = await installer.install().then(() => true, () => false);
  assert.deepEqual([ok, u.told, u.ran, u.names()], [false, ['installation'], [], ['AzerothAquarium.exe']]);
});

for (const problem of ['different bytes', 'unreadable', 'replaced', 'app changed', 'cancelled']) {
  test('the dialog waits for a matching copy and a current request when ' + problem, async (t) => {
    const u = setUp(t);
    u.update('build one');
    fs.writeFileSync(u.scr, problem === 'different bytes' ? 'build two' : 'build one');
    fs.utimesSync(u.scr, 1800000000, 1800000000);
    const disk = Object.create(fs);
    let opened = false;
    disk.createReadStream = (name, options) => {
      const stream = fs.createReadStream(name, options);
      if (name === u.scr) {
        opened = true;
        if (problem === 'unreadable') stream.once('open', () => stream.destroy(failure('EACCES')));
        stream.once('end', () => {
          if (problem === 'cancelled') installer.cancel();
          if (problem === 'app changed') u.update('build one');
          if (problem === 'replaced') {
            fs.renameSync(u.scr, u.scr + '.held');
            fs.writeFileSync(u.scr, 'build one');
            fs.utimesSync(u.scr, 1800000000, 1800000000);
          }
        });
      }
      return stream;
    };
    const installer = createInstaller({ execPath: u.exe, fs: disk, path, wowFolder: () => path.join(u.root, 'game'),
      tell: (outcome) => u.told.push(outcome), programs: { start: async (...args) => u.ran.push(args) } });
    const accepted = await installer.install().then(() => true, () => false);
    assert.deepEqual([accepted, opened, u.ran, u.told], [false, true, [], problem === 'cancelled' ? [] : ['installation']]);
  });
}

test('a screensaver appearing after launch cannot be replaced by the Use button', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'first writer');
  const first = fs.lstatSync(u.scr, { bigint: true });
  await assert.rejects(u.installer.install());
  await assert.rejects(u.installer.install());
  const second = fs.lstatSync(u.scr, { bigint: true });
  assert.deepEqual([second.ino, second.ctimeNs, fs.readFileSync(u.scr, 'utf8'), u.ran, u.told],
    [first.ino, first.ctimeNs, 'first writer', [], ['installation', 'installation']]);
});

test('a failed copy does not offer an unrelated previous file to Windows', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'EPERM', copyFileSync: 'EIO' } });
  fs.writeFileSync(u.scr, 'previous');
  await assert.rejects(u.start().install(), /EIO/);
  assert.deepEqual([fs.readFileSync(u.scr, 'utf8'), u.ran, u.told], ['previous', [], ['folder']]);
});

test('the dialog checks a freshly published copy even when its size and time match', async (t) => {
  const u = setUp(t);
  const disk = Object.create(fs);
  disk.linkSync = () => { throw failure('EPERM'); };
  disk.copyFileSync = (_from, to) => fs.writeFileSync(to, 'build two', { flag: 'wx' });
  const installer = createInstaller({ execPath: u.exe, fs: disk, path, wowFolder: () => path.join(u.root, 'game'),
    tell: (outcome) => u.told.push(outcome), programs: { start: async (...args) => u.ran.push(args) } });
  await assert.rejects(installer.install(), /does not match/);
  assert.deepEqual([u.ran, u.told], [[], ['installation']]);
});

test('an identical file arriving from a second installer is verified in place', async (t) => {
  const u = setUp(t);
  fs.copyFileSync(u.exe, u.scr);
  const { atime, mtime } = fs.statSync(u.exe);
  fs.utimesSync(u.scr, atime, mtime);
  const before = fs.lstatSync(u.scr, { bigint: true });
  await u.installer.install();
  const after = fs.lstatSync(u.scr, { bigint: true });
  assert.deepEqual([after.ino, after.ctimeNs, u.ran, u.told], [before.ino, before.ctimeNs, [DIALOG(u.scr)], ['dialog']]);
});
