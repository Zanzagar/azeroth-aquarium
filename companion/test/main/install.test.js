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
  const registry = { value };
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
        if (broken[name]) throw failure(broken[name]);
        if (refuses[name]?.(...args)) throw failure('EPERM');
        return target[name](...args);
      };
    },
  });
  async function startProgram(file, args, options) {
    ran.push([file, args, options]);
    if (fails[file]) throw failure(fails[file]);
  }
  async function run(file, args, options) {
    ran.push([file, args, options]);
    assert.equal(file, 'reg.exe');
    if (args[0] === 'query' && args.length === 2 && registry.desktop !== undefined) return { stdout: registry.desktop };
    if (fails[`reg ${args[0]}`]) throw failure(fails[`reg ${args[0]}`]);
    if (registry.value === null && args.length === 2) return { stdout: DESKTOP_LIST };
    if (registry.value === null) throw failure(1); // as reg.exe ends when there is no such value
    if (args[0] === 'delete') {
      registry.value = null;
      return { stdout: 'The operation completed successfully.\r\n' };
    }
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
const CLEAR = ['reg.exe', ['delete', DESKTOP, '/v', 'SCRNSAVE.EXE', '/f'], { windowsHide: true }];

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

test('the .scr\'s own settings do the same, however Windows spells the .scr: it can even delete itself, for its file has the .exe\'s name too', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  const settings = u.start(path.join(u.folder, 'Azeroth Aquarium.SCR'));
  await settings.install();
  assert.ok(u.sameFile());
  assert.deepEqual([u.told, u.ran, u.warnings], [['dialog', 'dialog'], [DIALOG(u.scr), DIALOG(u.scr)], []]);
  await settings.remove();
  assert.deepEqual([u.told.at(-1), u.names()], ['removed', ['AzerothAquarium.exe']]);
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

test('an app that lies inside the WoW folder writes nothing there, by any path, and says to move it', async (t) => {
  const u = setUp(t);
  const elsewhere = setUp(t);
  const programs = { run: async () => assert.fail('it ran a program'), start: async () => assert.fail('it started a program') };
  for (const wow of [path.dirname(u.folder), u.folder]) {
    const installer = createInstaller({ execPath: u.exe, wowFolder: () => wow, programs, tell: (o) => u.told.push(o), warn: () => {}, fs, path });
    await assert.rejects(installer.install(), /inside the WoW folder/);
  }
  fs.symlinkSync(u.folder, path.join(elsewhere.root, 'linked'));
  const files = { execPath: path.join(elsewhere.root, 'linked', 'AzerothAquarium.exe'), warn: () => {}, fs, path };
  const linked = () => createInstaller({ ...files, repairFiles: captureRepairFiles(files), wowFolder: () => path.dirname(u.folder),
    programs, tell: (o) => u.told.push(o) });
  await assert.rejects(linked().install(), /inside the WoW folder/);
  assert.deepEqual([u.names(), u.told], [['AzerothAquarium.exe'], ['folder', 'folder', 'folder']]);
  fs.writeFileSync(u.scr, 'put there by hand');
  const withFile = linked();
  await assert.rejects(withFile.remove(), /inside the WoW folder/);
  withFile.repair();
  assert.equal(fs.readFileSync(u.scr, 'utf8'), 'put there by hand', 'deleting or replacing a file is writing too');
  assert.equal(u.told.at(-1), 'folder');
});

test('an old .scr that runs cannot be replaced, not even by itself: it stays whole and is used, and a later start of the app tries again', async (t) => {
  for (const started of [(u) => u.start(u.scr), (u) => { const viewer = u.start(); u.running.add(u.scr); return viewer; }]) {
    const u = setUp(t);
    await u.installer.install();
    u.update('build two, longer');
    const installer = started(u);
    installer.repair();
    await installer.install();
    assert.equal(fs.readFileSync(u.scr, 'utf8'), 'build one');
    assert.deepEqual(u.names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'nothing half made is left');
    assert.deepEqual([u.told, u.ran], [['dialog', 'dialog'], [DIALOG(u.scr), DIALOG(u.scr)]]);
    assert.equal(u.warnings.length, 2);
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

test('when Windows\' dialog cannot start, the player is told, and the .scr is there to install by hand', async (t) => {
  const u = setUp(t, { fails: { 'rundll32.exe': 'ENOENT' } });
  await assert.rejects(u.installer.install(), /ENOENT/);
  assert.deepEqual(u.told, ['noDialog']);
  assert.ok(u.sameFile());
});

test('Remove screensaver clears Windows\' setting when it names ours, whole, in other letters or by its 8.3 name, and deletes the .scr', async (t) => {
  const spell = [(scr) => scr, (scr) => scr.toUpperCase(), (scr) => scr.toLowerCase(), (scr) => path.join(path.dirname(scr), 'AZEROT~2.SCR'),
    (scr) => path.join(path.dirname(path.dirname(scr)), 'AZEROT~1', 'AZEROT~2.SCR'),
    (scr) => path.join(path.dirname(path.dirname(scr)), 'AZEROT~1', path.basename(scr))]; // a hard link has no 8.3 name of its own
  for (const spelling of spell) {
    const u = setUp(t, { short: { 'AZEROT~1': 'AzerothAquarium', 'AZEROT~2.SCR': 'Azeroth Aquarium.scr' } });
    await u.installer.install();
    u.registry.value = spelling(u.scr);
    await u.installer.remove();
    assert.deepEqual(u.ran.slice(1), [QUERY, CLEAR], spelling(u.scr));
    assert.deepEqual([u.registry.value, u.names(), u.told], [null, ['AzerothAquarium.exe'], ['dialog', 'removed']]);
  }
  const typed = setUp(t, { typed: true });
  await typed.installer.install();
  typed.registry.value = typed.scr.toUpperCase();
  await typed.installer.remove();
  assert.equal(typed.registry.value, null, 'the letters never count, even where Windows gives them back as they were');
});

test('another screensaver\'s setting is never touched, nor one that leads nowhere, an empty one or none', async (t) => {
  const u = setUp(t);
  const mystify = path.join(u.root, 'Mystify.scr');
  fs.writeFileSync(mystify, 'Windows\' own');
  const twin = path.join(u.root, 'Azeroth Aquarium.scr'); // another copy of the app has one of the same name
  fs.writeFileSync(twin, 'build one');
  for (const value of [mystify, twin, path.join(u.root, 'gone', 'Azeroth Aquarium.scr'), 'Azeroth Aquarium.scr', u.exe, u.folder, '', null]) {
    await u.installer.install();
    u.registry.value = value;
    u.ran.length = 0;
    await u.installer.remove();
    assert.deepEqual(u.ran, value === null ? [QUERY, LIST] : [QUERY], String(value));
    assert.equal(u.registry.value, value);
    assert.deepEqual(u.names(), ['AzerothAquarium.exe']);
    const resolved = [mystify, twin, u.exe, u.folder, '', null].includes(value);
    assert.equal(u.told.at(-1), resolved ? 'removed' : 'unverified');
  }
});

test('relative or padded Windows paths cannot identify this copy even if Windows resolves them to it', async () => {
  const folder = 'C:\\Apps\\B';
  const file = 'Azeroth Aquarium.scr';
  const full = path.win32.join(folder, file);
  for (const cwd of [folder, 'C:\\Apps\\A']) {
    for (const value of [file, 'C:' + file, '\\Apps\\B\\' + file, full + ' ', full]) {
      const verbs = [];
      const told = [];
      const installer = createInstaller({
        execPath: folder + '\\AzerothAquarium.exe', wowFolder: () => 'C:\\WoW', path: path.win32,
        fs: { realpathSync: { native: (name) => path.win32.resolve(cwd, name.trimEnd()) }, unlinkSync() {} },
        programs: { run: async (_, [verb]) => {
          verbs.push(verb);
          return { stdout: '\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ    ' + value + '\r\n\r\n' };
        } },
        tell: (outcome) => told.push(outcome),
      });
      await installer.remove();
      const expected = value === full ? [['query', 'delete'], ['removed']] : [['query'], ['unverified']];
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
  const { panelText } = await import('../../src/renderer/status-text.js');
  const status = { state: 'missing', saves: [], screensaver: { folder: u.folder, displays: [], outcome: u.told.at(-1) } };
  const note = panelText(status).screensaver;
  assert.equal(u.registry.value, other);
  assert.ok(note.text.includes(u.folder) && note.text.includes('only if') && note.text.includes('this copy'));
});

test('with the .scr gone already, keep an unresolved setting and explain how to clear it', async (t) => {
  const u = setUp(t);
  u.registry.value = u.scr;
  await u.installer.remove();
  assert.deepEqual([u.ran, u.registry.value, u.told], [[QUERY], u.scr, ['unverified']]);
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
    await u.installer.remove();
    assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [1, value, 'unverified']);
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
  assert.deepEqual([u.names().length, u.told.at(-1)], [1, 'removed']);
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
      await u.installer.remove();
      assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [1, value, 'unverified']);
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

test('when Windows\' setting cannot be read or cleared, the .scr stays, so nothing points at a file that is gone', async (t) => {
  for (const step of ['reg query', 'reg delete']) {
    const u = setUp(t, { fails: { [step]: 'ENOENT' } });
    await u.installer.install();
    u.registry.value = u.scr;
    await assert.rejects(u.installer.remove(), /ENOENT/);
    assert.deepEqual([u.names().length, u.registry.value, u.told.at(-1)], [2, u.scr, 'registry'], step);
  }
  const refused = setUp(t, { fails: { 'reg delete': 1 } });
  await refused.installer.install();
  refused.registry.value = refused.scr;
  await assert.rejects(refused.installer.remove());
  assert.deepEqual([refused.names().length, refused.told.at(-1)], [2, 'registry'], 'reg.exe refused to delete it');
});

test('a .scr that is a copy cannot delete itself: Windows no longer names it, the player is told, and the app itself then can', async (t) => {
  const u = setUp(t, { broken: { linkSync: 'EPERM' } });
  await u.installer.install();
  u.registry.value = u.scr;
  await assert.rejects(u.start(u.scr).remove(), /EPERM/);
  assert.deepEqual([u.registry.value, u.names().length, u.told.at(-1)], [null, 2, 'inUse']);
  await u.start().remove();
  assert.deepEqual([u.names(), u.told.at(-1)], [['AzerothAquarium.exe'], 'removed']);
});

test('a dangling link above WoW stops installation before creating the screensaver', async (t) => {
  const u = setUp(t);
  fs.symlinkSync(path.join(u.root, 'missing'), path.join(u.root, 'World of Warcraft'));
  await assert.rejects(u.installer.install(), { code: 'ENOENT' });
  assert.deepEqual([u.names(), u.ran, u.told], [['AzerothAquarium.exe'], [], ['folder']]);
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
    createInstaller({ ...files, repairFiles: captureRepairFiles(files), wowFolder: () => path.join(u.root, 'game') }).repair();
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
    createInstaller({ ...files, repairFiles: captureRepairFiles(files), wowFolder: () => path.join(u.root, 'game') }).repair();
    assert.deepEqual([u.sameFile(), u.warnings], [true, []]);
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
