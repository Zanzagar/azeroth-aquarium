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
const { createInstaller } = require('../../src/main/install.js');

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
    if (fails[`reg ${args[0]}`]) throw failure(fails[`reg ${args[0]}`]);
    if (registry.value === null) throw failure(1); // as reg.exe ends when there is no such value
    if (args[0] === 'delete') {
      registry.value = null;
      return { stdout: 'The operation completed successfully.\r\n' };
    }
    return { stdout: `\r\nHKEY_CURRENT_USER\\Control Panel\\Desktop\r\n    SCRNSAVE.EXE    REG_SZ    ${registry.value}\r\n\r\n` };
  }
  // The app's next start: from its .exe, or as the .scr's settings. What ran before has ended.
  const start = (execPath = exe) => {
    running.clear();
    running.add(windowsPath(execPath));
    return createInstaller({ execPath, wowFolder: () => path.join(root, 'World of Warcraft', '_forever_'), programs: { run, start: startProgram },
      tell: (outcome) => told.push(outcome), warn: (text) => warnings.push(text), fs: api, path });
  };
  return { root, folder, exe, scr, registry, ran, told, warnings, calls, broken, fails, running, start, installer: start(),
    names: () => fs.readdirSync(folder).sort(), sameFile: () => fs.statSync(exe).ino === fs.statSync(scr).ino,
    // A new version, unzipped over the old one.
    update: (bytes, seconds = 1800000000) => { fs.rmSync(exe); fs.writeFileSync(exe, bytes); fs.utimesSync(exe, seconds, seconds); } };
}

const DIALOG = (scr) => ['rundll32.exe', [`desk.cpl,InstallScreenSaver ${scr}`], { windowsVerbatimArguments: true }];
const QUERY = ['reg.exe', ['query', DESKTOP, '/v', 'SCRNSAVE.EXE'], { windowsHide: true }];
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
  for (const { calls } of [used, unused]) assert.deepEqual(calls.filter((name) => name !== 'statSync'), []);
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
  const linked = createInstaller({ execPath: path.join(elsewhere.root, 'linked', 'AzerothAquarium.exe'), wowFolder: () => path.dirname(u.folder),
    programs, tell: (o) => u.told.push(o), warn: () => {}, fs, path });
  await assert.rejects(linked.install(), /inside the WoW folder/);
  assert.deepEqual([u.names(), u.told], [['AzerothAquarium.exe'], ['folder', 'folder', 'folder']]);
  fs.writeFileSync(u.scr, 'put there by hand');
  await assert.rejects(linked.remove(), /inside the WoW folder/);
  linked.repair();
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

test('what a crashed run left, or a link planted in its place, is replaced and never written through', async (t) => {
  for (const broken of [{}, { linkSync: 'EPERM' }]) {
    const u = setUp(t, { broken });
    const other = path.join(u.root, 'someone else\'s');
    fs.writeFileSync(other, 'theirs');
    fs.symlinkSync(other, `${u.scr}.new`);
    await u.installer.install();
    assert.equal(fs.readFileSync(other, 'utf8'), 'theirs');
    assert.deepEqual(u.names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']);
  }
});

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
  for (const value of [mystify, twin, 'C:\\Windows\\system32\\Ribbons.scr', path.join(u.root, 'gone', 'Azeroth Aquarium.scr'), 'Azeroth Aquarium.scr', u.exe, u.folder, '', null]) {
    await u.installer.install();
    u.registry.value = value;
    u.ran.length = 0;
    await u.installer.remove();
    assert.deepEqual(u.ran, [QUERY], String(value));
    assert.equal(u.registry.value, value);
    assert.deepEqual(u.names(), ['AzerothAquarium.exe']);
    assert.equal(u.told.at(-1), 'removed');
  }
});

test('with the .scr gone already, a setting that still names it leads nowhere, and removing is done', async (t) => {
  const u = setUp(t);
  u.registry.value = u.scr;
  await u.installer.remove();
  assert.deepEqual([u.ran, u.registry.value, u.told], [[QUERY], u.scr, ['removed']]);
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
