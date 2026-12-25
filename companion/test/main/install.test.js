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
const { spawnSync } = require('node:child_process');
const { captureLaunch, createInstaller } = require('../../src/main/install.js');
const { standIn } = require('../helpers/placement-stand-in.js');

const DESKTOP = 'HKCU\\Control Panel\\Desktop';
const POLICY = 'HKCU\\Software\\Policies\\Microsoft\\Windows\\Control Panel\\Desktop';
const listing = (key, rows) => ({ stdout: '\r\n' + key.replace('HKCU', 'HKEY_CURRENT_USER') + '\r\n' + rows + '\r\n\r\n' });
const free = () => listing(POLICY, '    ScreenSaveActive    REG_SZ    1');
const failure = (code) => Object.assign(new Error(`${code}: as planted`), { code });

// value: what SCRNSAVE.EXE holds, or null when there is no such value. short: 8.3 names by the names they stand for. typed:
// realpath gives a path back in the letters it was given, not in those on the disk. broken: fs calls that fail, each with
// its error code. fails: programs that fail, the same. copy: a separate copy of the app is there as the .scr from the start.
// helper: how the stand-in for the Windows helper behaves (test/helpers/placement-stand-in.js).
// A file of the same bytes and time, and of its own.
function copyOf(from, to) {
  fs.copyFileSync(from, to);
  const { atime, mtime } = fs.statSync(from);
  fs.utimesSync(to, atime, mtime);
}

function setUp(t, { value = '', short = {}, typed = false, broken = {}, fails = {}, copy = false, helper = {} } = {}) {
  const root = fs.realpathSync(fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-install-')));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const folder = path.join(root, 'Programs', 'AzerothAquarium');
  const exe = path.join(folder, 'AzerothAquarium.exe');
  const scr = path.join(folder, 'Azeroth Aquarium.scr');
  fs.mkdirSync(folder, { recursive: true });
  fs.writeFileSync(exe, 'build one');
  if (copy) copyOf(exe, scr);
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
  // The programs that run, each by one of its names. Windows opens none of their files for writing, so the helper cannot
  // take such a file away.
  const running = new Set();
  const runs = (p) => {
    const file = fs.statSync(p, { throwIfNoEntry: false });
    return Boolean(file) && [...running].some((program) => fs.statSync(program, { throwIfNoEntry: false })?.ino === file.ino);
  };
  const helped = []; // each call of the helper, by its answer
  const api = new Proxy(fs, {
    get(target, name) {
      if (name === 'realpathSync') return { native: (p) => (windowsPath(p) && typed ? p : windowsPath(p)) };
      if (typeof target[name] !== 'function') return target[name];
      return (...args) => {
        calls.push(name);
        if (name === 'lstatSync' && args[0] === scr && broken.local) throw failure(broken.local);
        if (name === 'lstatSync' && args[0] === scr + '.previous' && broken.previous) throw failure(broken.previous);
        if (broken[name]) throw failure(broken[name]);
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
    const loadHelper = () => {
      const replace = standIn({ fs: api, path, away: () => runs(scr), ...helper });
      return (...args) => { helped.push(replace(...args)); return helped.at(-1); };
    };
    return createInstaller({ ...files, ...captureLaunch(files), loadHelper, wowFolder: () => path.join(root, 'World of Warcraft', '_forever_'),
      programs: { run, start: startProgram }, tell: (outcome) => told.push(outcome) });
  };
  return { root, folder, exe, scr, registry, ran, told, warnings, calls, broken, fails, running, helped, helper, start, installer: start(),
    names: () => fs.readdirSync(folder).sort(), sameFile: () => fs.statSync(exe).ino === fs.statSync(scr).ino,
    // A new version, unzipped over the old one.
    update: (bytes, seconds = 1800000000) => { fs.rmSync(exe); fs.writeFileSync(exe, bytes); fs.utimesSync(exe, seconds, seconds); } };
}

// --- Two installers (owner-forks.md#decided-spyglass-installation-2026-12-18): the first verified one stays, and the other can
// try again. At every write the second one makes, a complete first one runs, once as another process with this same build and
// once as a program that puts a finished file of its own there.
const DRIVER = path.join(__dirname, '..', 'drivers', 'install-once.js');
const WRITES = ['linkSync', 'unlinkSync', 'renameSync', 'rmSync', 'copyFileSync', 'writeFileSync', 'openSync', 'mkdirSync', 'rmdirSync', 'utimesSync'];
const marked = (name) => {
  const { ino, ctimeNs } = fs.lstatSync(name, { bigint: true });
  return `${ino} ${ctimeNs}`;
};

// An fs, and a loader of the helper, that count: before number `at` of the second copy's writes, or its call of the helper,
// arrive() runs.
function interleaved(at, lock, arrive) {
  const disk = Object.create(fs);
  const seen = { made: 0 };
  const count = () => { if (++seen.made === at) arrive(); };
  for (const name of WRITES) disk[name] = (...args) => { count(); return fs[name](...args); };
  return { disk, seen, loadHelper: () => { count(); return standIn({ fs: disk, path, lock }); } };
}

for (const before of ['nothing', 'an older build']) {
  test('a second copy of the app never displaces a first one that finished, over ' + before, async (t) => {
    const results = new Set();
    for (let at = 0, steps = 0; at <= steps; at++) { // 0: nobody comes in between, to count the steps
      const u = setUp(t);
      if (before !== 'nothing') fs.writeFileSync(u.scr, 'older');
      let first;
      const { disk, seen, loadHelper } = interleaved(at, u.root, () => { first = JSON.parse(spawnSync(process.execPath, [DRIVER, u.exe, u.root], { encoding: 'utf8' }).stdout); });
      const files = { execPath: u.exe, fs: disk, path, warn: () => {} };
      const second = createInstaller({ ...files, ...captureLaunch(files), loadHelper, wowFolder: () => path.join(u.root, 'game'),
        tell: (o) => u.told.push(o), programs: { start: async () => {} } });
      await second.install().catch(() => {});
      steps = Math.max(steps, seen.made);
      if (!at) continue;
      assert.equal(first.told === 'dialog', Boolean(first.verified), `step ${at}: a dialog means a mark to compare`);
      if (first.verified) assert.equal(marked(u.scr), first.verified, `step ${at}`);
      assert.ok(first.verified || u.told.at(-1) === 'dialog', `step ${at}: ${first.told} and ${u.told}`);
      assert.deepEqual([u.names(), u.sameFile()], [['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], true], `step ${at}`);
      results.add(`${first.told} then ${u.told}`);
      // Trying again in the same session is enough.
      await second.install();
      assert.equal(u.told.at(-1), 'dialog');
      if (first.verified) assert.equal(marked(u.scr), first.verified, `step ${at}, again`);
    }
    assert.deepEqual([...results].sort(), before === 'nothing' ? ['dialog then dialog'] : ['blocked then dialog', 'dialog then dialog', 'held then dialog', 'inUse then dialog']);
  });
}

test('a new screensaver that another copy may still take back is not offered to Windows', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'older');
  let other;
  const files = { execPath: u.exe, fs, path, warn: () => {} };
  // This copy cannot read the new file and puts the older one back. The other one looks just before that.
  const second = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o), programs: {},
    loadHelper: () => standIn({ fs, path, lock: u.root, unreadable: true, at: (step) => {
      if (step === 'look') other = JSON.parse(spawnSync(process.execPath, [DRIVER, u.exe, u.root], { encoding: 'utf8' }).stdout);
    } }) });
  await assert.rejects(second.install());
  assert.deepEqual([other, u.told, fs.readFileSync(u.scr, 'utf8')], [{ told: 'held', verified: null }, ['restored'], 'older']);
});

test('an older file that nobody holds does not stand in the way of the dialog', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  fs.writeFileSync(u.scr + '.previous', 'older');
  const before = marked(u.scr + '.previous');
  await u.start().install();
  u.broken.openSync = 'ENOENT'; // gone by the time of the question
  await u.start().install();
  assert.deepEqual([u.told, marked(u.scr + '.previous')], [Array(3).fill('dialog'), before]);
  delete u.broken.openSync;
  // A folder there cannot be what another copy keeps.
  fs.rmSync(u.scr + '.previous');
  fs.mkdirSync(u.scr + '.previous');
  u.broken.openSync = 'EISDIR'; // as Windows answers
  await u.start().install();
  assert.equal(u.told.at(-1), 'dialog');
});

test('the app itself under the name of the older file is not another copy at work', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  fs.renameSync(u.scr, u.scr + '.previous'); // the player, in File Explorer
  await u.start().install();
  assert.deepEqual([u.told, u.sameFile()], [['dialog', 'dialog'], true]);
});

test('an older file that is read-only cannot be one that another copy holds', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  fs.writeFileSync(u.scr + '.previous', 'older');
  fs.chmodSync(u.scr + '.previous', 0o444);
  const next = u.start();
  await next.install();
  await next.remove();
  assert.deepEqual(u.told, ['dialog', 'dialog', 'ready']);
});

test('a screensaver counts as checked only while it is the very file that was', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  fs.writeFileSync(u.scr + '.previous', 'older');
  assert.equal(u.start().earlier(), 'spare', 'nothing was checked in this session');
  const installer = u.start();
  await installer.install();
  assert.equal(installer.earlier(), 'checked');
  // A later check that fails takes the word back, even when the file is the same.
  u.helper.unreadable = true;
  await assert.rejects(installer.install());
  assert.equal(installer.earlier(), 'spare');
  u.helper.unreadable = false;
  await installer.install();
  assert.equal(installer.earlier(), 'checked');
  // Other bytes of the same size and time.
  const { atime, mtime } = fs.statSync(u.scr);
  fs.unlinkSync(u.scr);
  fs.writeFileSync(u.scr, 'build 0ne');
  fs.utimesSync(u.scr, atime, mtime);
  assert.equal(installer.earlier(), 'spare');
});

test('when nobody can tell whether another copy is at work, Windows is not asked yet', async (t) => {
  for (const [call, code] of [['openSync', 'EBUSY'], ['openSync', 'EACCES'], ['openSync', 'EPERM'], ['openSync', 'EIO'], ['previous', 'EIO']]) {
    const u = setUp(t);
    await u.installer.install();
    fs.writeFileSync(u.scr + '.previous', 'older');
    u.broken[call] = code;
    const next = u.start();
    await assert.rejects(next.install());
    assert.deepEqual([u.told, u.ran.length], [['dialog', 'held'], 1], `${call} ${code}`);
    delete u.broken[call];
    await next.install();
    assert.equal(u.told.at(-1), 'dialog');
  }
});

for (const before of ['nothing', 'an older build']) {
  test('a finished screensaver from elsewhere stays, whenever it arrives, over ' + before, async (t) => {
    const results = [];
    for (let at = 0, steps = 0; at <= steps; at++) { // 0: nobody comes in between, to count the steps
      const u = setUp(t);
      if (before !== 'nothing') fs.writeFileSync(u.scr, 'older');
      const finished = path.join(u.root, 'finished');
      fs.writeFileSync(finished, 'from elsewhere');
      let landed = null;
      const { disk, seen, loadHelper } = interleaved(at, u.root, () => {
        // As a rename over a name nobody holds. The helper holds the older file while it works.
        if (before === 'nothing' || !fs.existsSync(u.scr)) {
          fs.renameSync(finished, u.scr);
          landed = marked(u.scr);
        }
      });
      const files = { execPath: u.exe, fs: disk, path, warn: () => {} };
      const installer = createInstaller({ ...files, ...captureLaunch(files), loadHelper, wowFolder: () => path.join(u.root, 'game'),
        tell: (o) => u.told.push(o), programs: { start: async (...args) => u.ran.push(args) } });
      await installer.install().catch(() => {});
      steps = Math.max(steps, seen.made);
      if (!landed) continue;
      assert.deepEqual([marked(u.scr), u.ran], [landed, []], `write ${at}`);
      results.push([u.told, u.names().length]);
    }
    assert.deepEqual(results, before === 'nothing' ? [[['occupied'], 2], [['occupied'], 2]] : [[['backup'], 3]]);
  });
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

test('an .exe that changed, in size or in time, gets its .scr made again at the next start', async (t) => {
  const u = setUp(t);
  u.update('build one', 1800000000);
  await u.start().install();
  u.update('build twenty', 1800000000);
  u.start().repair();
  assert.equal(fs.readFileSync(u.scr, 'utf8'), 'build twenty', 'another size, the same time');
  u.update('BUILD TWENTY', 1800000002);
  u.start().repair();
  assert.equal(fs.readFileSync(u.scr, 'utf8'), 'BUILD TWENTY', 'the same size, another time');
  assert.ok(u.sameFile());
  assert.deepEqual(u.names(), ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']);
  assert.deepEqual([u.told, u.ran.length, u.helped, u.warnings], [['dialog'], 1, ['done', 'done', 'done'], []], 'a repair says nothing and opens nothing');
});

test('an update as the guides describe it never touches the old file through its other name', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  // Quit, rename the old program, copy the new one in. The copy stops half way at first.
  const old = path.join(u.folder, 'AzerothAquarium-old.exe');
  fs.renameSync(u.exe, old);
  fs.writeFileSync(u.exe, 'build tw');
  assert.deepEqual([fs.readFileSync(old, 'utf8'), fs.readFileSync(u.scr, 'utf8')], ['build one', 'build one']);
  fs.writeFileSync(u.exe, 'build two, longer');
  u.start().repair();
  assert.deepEqual([u.sameFile(), fs.readFileSync(u.scr, 'utf8'), fs.readFileSync(old, 'utf8'), u.helped, u.warnings], [true, 'build two, longer', 'build one', ['done', 'done'], []]);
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

test('a first screensaver that cannot be made or read opens no dialog, and says why', async (t) => {
  for (const [helper, outcome, names] of [
    [{ unlinkable: true }, 'denied', 1], [{ denied: true }, 'denied', 1],
    // A link that is there stays. Another copy may have found it good, and deleted an older file for it.
    [{ unreadable: true }, 'backup', 2],
  ]) {
    const u = setUp(t, { helper });
    await assert.rejects(u.installer.install());
    assert.deepEqual([u.told, u.ran, u.names().length, u.installer.earlier()], [[outcome], [], names, null], outcome);
    // Once the cause is gone, the same button in the same session is enough.
    for (const key of Object.keys(helper)) u.helper[key] = false;
    await u.installer.install();
    assert.deepEqual([u.told.at(-1), u.sameFile()], ['dialog', true], outcome);
  }
  const u = setUp(t);
  const files = { execPath: u.exe, fs, path, warn: () => {} };
  const refused = createInstaller({ ...files, ...captureLaunch(files), loadHelper: () => () => 'unchanged', wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o), programs: {} });
  await assert.rejects(refused.install());
  assert.deepEqual([u.told, u.names()], [['folder'], ['AzerothAquarium.exe']]);
});

const OLD_KEPT = ['Azeroth Aquarium.scr', 'Azeroth Aquarium.scr.previous', 'AzerothAquarium.exe'];
for (const [why, helper, outcome, names, scr] of [
  ['cannot be linked', { unlinkable: true }, 'restored', ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'older'],
  ['cannot be read back', { unreadable: true }, 'restored', ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'older'],
  ['cannot be read back or taken away', { unreadable: true, stuck: true }, 'backup', OLD_KEPT, 'build one'],
]) {
  test('when the new screensaver ' + why + ', the player keeps the older one and learns where it is', async (t) => {
    for (const action of ['install', 'repair']) {
      const u = setUp(t, { helper });
      fs.writeFileSync(u.scr, 'older');
      const older = fs.statSync(u.scr).ino;
      const installer = u.start();
      const done = await Promise.resolve().then(() => installer[action]()).then(() => true, () => false);
      const kept = path.join(u.folder, outcome === 'backup' ? 'Azeroth Aquarium.scr.previous' : 'Azeroth Aquarium.scr');
      assert.deepEqual([done, u.told, u.ran, u.names(), fs.readFileSync(u.scr, 'utf8'), fs.statSync(kept).ino, installer.earlier()],
        [action === 'repair', [outcome], [], names, scr, older, outcome === 'backup' ? 'spare' : null], action);
      assert.equal(u.warnings.length, action === 'repair' ? 1 : 0);
    }
  });
}

test('an older screensaver that cannot be deleted stays, and the new one is used all the same', async (t) => {
  const u = setUp(t, { helper: { kept: true } });
  fs.writeFileSync(u.scr, 'older');
  const installer = u.start();
  await installer.install();
  assert.deepEqual([u.told, u.ran, u.names(), u.sameFile(), installer.earlier()], [['dialog'], [DIALOG(u.scr)], OLD_KEPT, true, 'checked']);
  // The next update needs that name. It stops before loading the helper, and the working screensaver stays.
  u.update('build two, longer');
  u.helped.length = 0;
  await assert.rejects(u.start().install());
  u.start().repair();
  assert.deepEqual([u.told, u.helped, fs.readFileSync(u.scr, 'utf8'), u.names(), u.start().earlier()],
    [['dialog', 'blocked', 'blocked'], [], 'build one', OLD_KEPT, 'waiting']);
});

for (const kind of ['file', 'folder', 'dangling link', 'unreadable name']) {
  test('an update leaves a ' + kind + ' at the backup name alone', async (t) => {
    const u = setUp(t);
    const name = u.scr + '.previous';
    fs.writeFileSync(u.scr, 'older');
    if (kind === 'file') fs.writeFileSync(name, 'theirs');
    if (kind === 'folder') fs.mkdirSync(name);
    if (kind === 'dangling link') fs.symlinkSync(path.join(u.root, 'nowhere'), name);
    const before = fs.lstatSync(name, { throwIfNoEntry: false })?.ino;
    if (kind === 'unreadable name') u.broken.previous = 'EACCES';
    const installer = u.start();
    await assert.rejects(installer.install());
    assert.deepEqual([u.told, u.helped, installer.earlier(), fs.lstatSync(name, { throwIfNoEntry: false })?.ino, fs.readFileSync(u.scr, 'utf8')],
      [['blocked'], [], { file: 'waiting', 'unreadable name': 'unread' }[kind] ?? 'unknown', before, 'older']);
  });
}

test('after an interrupted update with no .scr left, the button makes a new one and the older one stays', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr + '.previous', 'older');
  const installer = u.start();
  installer.repair();
  assert.deepEqual([u.told, u.warnings, installer.earlier(), u.names()], [[], [], 'only', ['Azeroth Aquarium.scr.previous', 'AzerothAquarium.exe']]);
  await installer.install();
  assert.deepEqual([u.told, u.helped, u.sameFile(), fs.readFileSync(u.scr + '.previous', 'utf8'), installer.earlier()], [['dialog'], ['done'], true, 'older', 'checked']);
});

test('a helper that does not load, or refuses this disk, changes nothing and says which it was', async (t) => {
  for (const [load, outcome] of [
    [() => { throw failure('ERR_DLOPEN_FAILED'); }, 'helper'], [() => ({}), 'helper'], [() => () => 'unchanged', 'folder'], [() => () => 'unsupported', 'folder'],
    [() => () => 'busy', 'inUse'], [() => () => 'denied', 'denied'],
    [() => () => undefined, 'backup'], [() => () => true, 'backup'],
  ]) {
    const u = setUp(t);
    fs.writeFileSync(u.scr, 'older');
    const files = { execPath: u.exe, fs, path, warn: (text) => u.warnings.push(text) };
    const installer = createInstaller({ ...files, ...captureLaunch(files), loadHelper: load, wowFolder: () => path.join(u.root, 'game'),
      tell: (o) => u.told.push(o), programs: { start: async (...args) => u.ran.push(args) } });
    await assert.rejects(installer.install());
    assert.deepEqual([u.told, u.ran, u.names(), fs.readFileSync(u.scr, 'utf8')], [[outcome], [], ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], 'older']);
  }
});

test('losing the race for an update still ends in the dialog, whatever the helper answered', async (t) => {
  for (const word of ['unchanged', 'busy', 'denied']) {
    const verbs = []; // the other copy's file is looked at like any that was there
    const u = setUp(t);
    fs.writeFileSync(u.scr, 'older');
    const files = { execPath: u.exe, fs, path, warn: () => {} };
    const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o),
      programs: { start: async (...args) => u.ran.push(args) },
      loadHelper: () => (verb) => {
        verbs.push(verb);
        if (verb === 'check') return 'done';
        fs.unlinkSync(u.scr);
        fs.linkSync(u.exe, u.scr);
        return word;
      } });
    await installer.install();
    assert.deepEqual([u.told, u.ran, u.sameFile(), verbs], [['dialog'], [DIALOG(u.scr)], true, ['replace', 'check']], word);
  }
});

test('losing that race to a copy that had to keep the older file is no reason to stop either', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'older');
  const files = { execPath: u.exe, fs, path, warn: () => {} };
  const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o),
    programs: { start: async () => {} }, loadHelper: () => (verb) => {
      if (verb === 'check') return 'done';
      fs.renameSync(u.scr, u.scr + '.previous');
      fs.linkSync(u.exe, u.scr);
      return 'unchanged';
    } });
  await installer.install();
  assert.deepEqual([u.told, installer.earlier()], [['dialog'], 'checked']);
});

test('after the older screensaver was put back, a new start decides about it, not this one', async (t) => {
  const u = setUp(t, { helper: { unlinkable: true } });
  fs.writeFileSync(u.scr, 'older');
  fs.utimesSync(u.scr, 1e9, 1e9);
  const installer = u.start();
  await assert.rejects(installer.install());
  // Someone edits the file and puts its time back. Size and time say nothing now.
  fs.writeFileSync(u.scr, 'OLDER');
  fs.utimesSync(u.scr, 1e9, 1e9);
  u.helper.unlinkable = false;
  await assert.rejects(installer.install());
  await assert.rejects(installer.remove());
  assert.deepEqual([u.told, u.helped, fs.readFileSync(u.scr, 'utf8')], [['restored', 'installation', 'localFile'], ['restored'], 'OLDER']);
  await u.start().install();
  assert.deepEqual([u.told.at(-1), u.sameFile()], ['dialog', true]);
});

test('inside the WoW folder a current screensaver is not offered to Windows, and a start has nothing to report', async (t) => {
  const u = setUp(t);
  fs.linkSync(u.exe, u.scr);
  const files = { execPath: u.exe, fs, path, warn: (text) => u.warnings.push(text) };
  createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => u.folder, tell: (o) => u.told.push(o), programs: {} }).repair();
  assert.deepEqual([u.told, u.warnings], [[], []]);
  const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => u.folder, tell: (o) => u.told.push(o), programs: { start: async (...args) => u.ran.push(args) },
    loadHelper: () => () => 'done' });
  await assert.rejects(installer.install(), /inside the WoW folder/);
  assert.deepEqual([u.told, u.ran], [['folder'], []]);
});

for (const kind of ['a link that leads elsewhere', 'another plain folder']) {
  test('a WoW folder that comes to hold the screensaver during the check stops the dialog, by ' + kind, async (t) => {
    const u = setUp(t, { copy: true });
    const [link, elsewhere] = ['game', 'other'].map((name) => path.join(u.root, name));
    fs.mkdirSync(elsewhere);
    fs.symlinkSync(elsewhere, link);
    let wow = kind === 'another plain folder' ? elsewhere : link;
    const disk = Object.create(fs);
    disk.createReadStream = (name, options) => fs.createReadStream(name, options).once('end', () => {
      if (name !== u.scr) return;
      if (kind === 'another plain folder') wow = path.dirname(u.folder);
      else { fs.unlinkSync(link); fs.symlinkSync(path.dirname(u.folder), link); }
    });
    const files = { execPath: u.exe, fs: disk, path, warn: () => {} };
    const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => wow, loadHelper: () => standIn({ fs, path }),
      tell: (o) => u.told.push(o), programs: { start: async (...args) => u.ran.push(args) } });
    await assert.rejects(installer.install(), /inside the WoW folder/);
    assert.deepEqual([u.told, u.ran, u.names()], [['folder'], [], ['Azeroth Aquarium.scr', 'AzerothAquarium.exe']]);
  });
}

test('a click takes over from a repair that has not started, so its result stays on show', async (t) => {
  for (const [helper, outcome] of [[{ denied: true }, 'denied'], [{ unlinkable: true }, 'restored']]) {
    const u = setUp(t, { helper });
    fs.writeFileSync(u.scr, 'older');
    const installer = u.start();
    await assert.rejects(installer.install());
    // The cause is gone by the time the accounts are found.
    u.helper.denied = u.helper.unlinkable = false;
    installer.repair();
    assert.deepEqual([u.told, u.helped, fs.readFileSync(u.scr, 'utf8')], [[outcome], [outcome], 'older']);
  }
});

test('the note about an older file is about the folder of this launch, or there is none', async (t) => {
  const [a, b] = [setUp(t), setUp(t)];
  const alias = path.join(a.root, 'launch');
  fs.symlinkSync(a.folder, alias);
  fs.writeFileSync(a.scr + '.previous', 'older');
  const files = { execPath: path.join(alias, 'AzerothAquarium.exe'), fs, path, warn: () => {} };
  const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(a.root, 'game'), tell: () => {}, programs: {} });
  assert.equal(installer.earlier(), 'only');
  fs.unlinkSync(alias);
  fs.symlinkSync(b.folder, alias);
  fs.linkSync(b.exe, b.scr);
  assert.deepEqual([installer.earlier(), installer.launchFolder], ['only', a.folder], 'the launch path leads elsewhere now');
  fs.renameSync(a.folder, a.folder + '.moved');
  assert.equal(installer.earlier(), null);
  fs.writeFileSync(b.scr + '.previous', 'theirs');
  fs.renameSync(b.folder, a.folder);
  assert.equal(installer.earlier(), null, 'another folder at the same place');
  assert.equal(createInstaller({ ...files, observed: null, wowFolder: () => a.root, tell: () => {}, programs: {} }).earlier(), null);
});

test('the folder that is written to must be outside WoW, wherever the launch path leads by now', async (t) => {
  const [inside, outside] = [setUp(t), setUp(t)];
  const alias = path.join(outside.root, 'launch');
  fs.symlinkSync(inside.folder, alias);
  const files = { execPath: path.join(alias, 'AzerothAquarium.exe'), fs, path, warn: () => {} };
  let loads = 0;
  const installer = createInstaller({ ...files, ...captureLaunch(files), tell: (o) => inside.told.push(o), programs: {}, loadHelper: () => { loads++; return standIn({ fs, path }); },
    // The folder of the game is looked up last before the check. The launch path leaves it just then.
    wowFolder: () => { fs.unlinkSync(alias); fs.symlinkSync(outside.folder, alias); return path.dirname(inside.folder); } });
  await assert.rejects(installer.install());
  assert.deepEqual([inside.told, loads, inside.names(), outside.names()], [['folder'], 0, ['AzerothAquarium.exe'], ['AzerothAquarium.exe']]);
});

test('a launch path that leads elsewhere by now makes no file there', async (t) => {
  const [a, b] = [setUp(t), setUp(t)];
  const alias = path.join(a.root, 'launch');
  fs.symlinkSync(a.folder, alias);
  const files = { execPath: path.join(alias, 'AzerothAquarium.exe'), fs, path, warn: () => {} };
  const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(a.root, 'game'), tell: () => {}, programs: { start: async () => {} },
    // The last moment before the call.
    loadHelper: () => { fs.unlinkSync(alias); fs.symlinkSync(b.folder, alias); return standIn({ fs, path }); } });
  await assert.rejects(installer.install());
  assert.deepEqual([b.names(), a.sameFile()], [['AzerothAquarium.exe'], true]);
});

test('a separate copy of this build beside an older file counts as the current screensaver', (t) => {
  const u = setUp(t, { copy: true });
  fs.writeFileSync(u.scr + '.previous', 'older');
  assert.equal(u.installer.earlier(), 'spare');
});

test('a backup name taken during the call is reported as that, not as a bad folder', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'older');
  const files = { execPath: u.exe, fs, path, warn: () => {} };
  const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o), programs: {},
    loadHelper: () => () => { fs.writeFileSync(u.scr + '.previous', 'theirs'); return 'unchanged'; } });
  await assert.rejects(installer.install());
  assert.deepEqual([u.told, fs.readFileSync(u.scr, 'utf8')], [['blocked'], 'older']);
});

test('a screensaver that is there but that Windows cannot start is not offered', async (t) => {
  for (const kind of ['link', 'copy']) {
    const u = setUp(t, { copy: kind === 'copy', helper: { unreadable: true } });
    if (kind === 'link') fs.linkSync(u.exe, u.scr);
    const installer = u.start();
    await assert.rejects(installer.install());
    assert.deepEqual([u.told, u.ran, u.helped], [['installation'], [], ['denied']], kind);
    u.helper.unreadable = false;
    await installer.install();
    assert.deepEqual([u.told.at(-1), u.helped.at(-1)], ['dialog', 'done'], kind);
  }
});

test('a screensaver the helper has just read is not read or compared again', async (t) => {
  // Every read of ours would fail, and is on the list of calls.
  const u = setUp(t, { broken: { createReadStream: 'EACCES', openSync: 'EIO', readFileSync: 'EIO' } });
  fs.writeFileSync(u.scr, 'older');
  const installer = u.start();
  u.calls.length = 0;
  await installer.install();
  assert.deepEqual([u.told, u.helped], [['dialog'], ['done']]);
  assert.deepEqual([...new Set(u.calls)].sort(), ['linkSync', 'lstatSync', 'unlinkSync'], 'lookups, and what the stand-in does');
  // The next click finds it there and has the helper look at it.
  await installer.install();
  assert.deepEqual([u.told, u.helped], [['dialog', 'dialog'], ['done', 'done']]);
});

test('a lookup that fails after the older file is gone stops the dialog, and the next click goes on from there', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'older');
  const files = { execPath: u.exe, fs: Object.create(fs), path, warn: () => {} };
  const place = standIn({ fs, path });
  let failing = false;
  files.fs.lstatSync = (...args) => { if (failing) throw failure('EIO'); return fs.lstatSync(...args); };
  const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o),
    programs: { start: async (...args) => u.ran.push(args) }, loadHelper: () => (verb, ...rest) => { const word = place(verb, ...rest); failing = verb === 'replace'; return word; } });
  await assert.rejects(installer.install());
  assert.deepEqual([u.ran, u.sameFile(), u.names().length], [[], true, 2]);
  failing = false;
  await installer.install();
  assert.deepEqual([u.told.length, u.told.at(-1), u.ran], [2, 'dialog', [DIALOG(u.scr)]]);
});

test('a helper that throws may have changed something, and Status can show what follows', async (t) => {
  for (const action of ['install', 'repair']) {
    const u = setUp(t);
    fs.writeFileSync(u.scr, 'older');
    const files = { execPath: u.exe, fs, path, warn: (text) => u.warnings.push(text) };
    const installer = createInstaller({ ...files, ...captureLaunch(files), loadHelper: () => () => { throw new Error('planted'); },
      wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o), programs: {} });
    await Promise.resolve().then(() => installer[action]()).catch(() => {});
    assert.deepEqual(u.told, ['backup'], action);
  }
});

test('an older file is named even when the screensaver could not be read at the start', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'older');
  fs.writeFileSync(u.scr + '.previous', 'oldest');
  u.broken.local = 'EACCES';
  const installer = u.start();
  assert.equal(installer.earlier(), 'unseen');
  delete u.broken.local;
  assert.deepEqual([installer.earlier(), installer.launchFolder], ['waiting', u.folder]);
  await assert.rejects(installer.install());
  assert.deepEqual([u.told, u.helped], [['installation'], []]);
});

test('advice to delete is outdated as soon as the file is another one, or there is one after all', async (t) => {
  const u = setUp(t);
  assert.equal(u.installer.isOutdated(), false, 'there is no advice yet');
  await u.installer.remove();
  assert.deepEqual([u.told.at(-1), u.installer.isOutdated()], ['absent', false]);
  fs.writeFileSync(u.scr, 'arrived');
  assert.equal(u.installer.isOutdated(), true);
  fs.unlinkSync(u.scr);
  fs.linkSync(u.exe, u.scr);
  for (const change of ['removed', 'another file of the same bytes and time']) {
    const w = setUp(t);
    fs.linkSync(w.exe, w.scr);
    const installer = w.start();
    await installer.remove();
    assert.deepEqual([w.told.at(-1), installer.isOutdated()], ['ready', false]);
    fs.unlinkSync(w.scr);
    if (change !== 'removed') copyOf(w.exe, w.scr);
    assert.equal(installer.isOutdated(), true, change);
  }
  const v = setUp(t);
  fs.linkSync(v.exe, v.scr);
  const other = v.start();
  await other.remove();
  v.broken.local = 'EACCES';
  assert.equal(other.isOutdated(), true, 'nobody can tell');
  delete v.broken.local;
  assert.equal(other.isOutdated(), true, 'Windows may have another selection by now');
  v.broken.local = 'EACCES';
  await other.remove().catch(() => {});
  assert.equal(other.isOutdated(), false, 'a new request takes the advice back');
});

test('an existing screensaver on a disk that is not supported gets the advice for that', async (t) => {
  const u = setUp(t, { copy: true });
  const files = { execPath: u.exe, fs, path, warn: () => {} };
  const installer = createInstaller({ ...files, ...captureLaunch(files), loadHelper: () => () => 'unsupported', wowFolder: () => path.join(u.root, 'game'),
    tell: (o) => u.told.push(o), programs: {} });
  await assert.rejects(installer.install());
  assert.deepEqual(u.told, ['folder']);
});

test('Remove keeps its first reading of the file, also when a link of the app has taken its place', async (t) => {
  const u = setUp(t, { copy: true });
  u.registry.value = u.scr;
  await assert.rejects(u.installer.remove(), /still selected/);
  fs.unlinkSync(u.scr);
  fs.linkSync(u.exe, u.scr);
  u.registry.value = '';
  await assert.rejects(u.installer.remove());
  assert.deepEqual(u.told, ['selected', 'restart']);
});

test('Remove checks and names one and the same folder, also when the launch path changes during the start', async (t) => {
  // At every lookup of the launch folder in turn, the path begins to lead to the other folder.
  const seen = new Set();
  for (let at = 1; at <= 12; at++) {
    const [a, b] = [setUp(t), setUp(t)];
    for (const u of [a, b]) fs.linkSync(u.exe, u.scr);
    const alias = path.join(a.root, 'launch');
    fs.symlinkSync(a.folder, alias);
    const disk = Object.create(fs);
    let lookups = 0;
    disk.realpathSync = { native(name) {
      const real = fs.realpathSync.native(name);
      if (name === alias && ++lookups === at) {
        fs.unlinkSync(alias);
        fs.symlinkSync(b.folder, alias);
      }
      return real;
    } };
    const told = [];
    const files = { execPath: path.join(alias, 'AzerothAquarium.exe'), fs: disk, path, warn: () => {} };
    const launch = captureLaunch(files);
    const installer = createInstaller({ ...files, ...launch, wowFolder: () => path.join(a.root, 'game'), tell: (o) => told.push(o),
      programs: { run: async (_, args) => (args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ')) } });
    await installer.remove().catch(() => {});
    if (launch.observed) assert.equal(installer.launchFolder, launch.observed.location, `lookup ${at}`);
    seen.add(told[0]);
  }
  assert.deepEqual([...seen].sort(), ['ready', 'restart']);
});

test('a copy that finishes while this one asks what went wrong is the last word', async (t) => {
  for (const before of ['nothing', 'an older build']) {
    const u = setUp(t);
    if (before !== 'nothing') fs.writeFileSync(u.scr, 'older');
    const disk = Object.create(fs);
    let asked = false;
    // The question about the older file comes after the helper's answer.
    disk.lstatSync = (name, options) => {
      const file = fs.lstatSync(name, options);
      if (asked && name === u.scr + '.previous') {
        asked = false;
        fs.rmSync(u.scr, { force: true });
        fs.linkSync(u.exe, u.scr);
      }
      return file;
    };
    const files = { execPath: u.exe, fs: disk, path, warn: () => {} };
    const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o),
      programs: { start: async () => {} }, loadHelper: () => (verb) => { if (verb === 'check') return 'done'; asked = true; return 'unchanged'; } });
    await installer.install();
    assert.deepEqual([u.told, u.sameFile()], [['dialog'], true], before);
  }
});

test('Remove gives no instructions while another copy may be replacing the screensaver', async (t) => {
  const u = setUp(t);
  fs.linkSync(u.exe, u.scr);
  fs.writeFileSync(u.scr + '.previous', 'older');
  const installer = u.start();
  for (const code of ['EBUSY', 'EACCES', 'EIO']) {
    u.broken.openSync = code;
    // Also when Windows has this very file selected: another copy may take it away again.
    for (const selected of ['', u.scr]) {
      u.registry.value = selected;
      await assert.rejects(installer.remove());
      assert.equal(u.told.at(-1), 'atWork', `${code} ${selected}`);
    }
    u.registry.value = '';
  }
  delete u.broken.openSync;
  await installer.remove();
  assert.equal(u.told.at(-1), 'ready');
  // The other copy ends just after the question, and puts an older file back.
  const disk = Object.create(fs);
  disk.closeSync = (fd) => { fs.closeSync(fd); fs.unlinkSync(u.scr); fs.renameSync(u.scr + '.previous', u.scr); };
  const files = { execPath: u.exe, fs: disk, path, warn: () => {} };
  const late = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o),
    programs: { run: async (_, args) => (args[1] === POLICY ? free() : listing(DESKTOP, '    SCRNSAVE.EXE    REG_SZ    ')) } });
  await assert.rejects(late.remove());
  assert.notEqual(u.told.at(-1), 'ready');
});

test('a start loads the helper only to replace an older screensaver, a click always', async (t) => {
  const u = setUp(t);
  const files = { execPath: u.exe, fs, path, warn: () => {} };
  let loads = 0;
  const installer = () => createInstaller({ ...files, ...captureLaunch(files), loadHelper: () => { loads++; return standIn({ fs, path }); },
    wowFolder: () => path.join(u.root, 'game'), tell: (o) => u.told.push(o), programs: { start: async () => {} } });
  installer().repair();
  assert.equal(loads, 0, 'nobody asked for a screensaver');
  await installer().install();
  installer().repair();
  assert.equal(loads, 1, 'it is current');
  await installer().install();
  assert.deepEqual([loads, u.told, u.sameFile()], [2, ['dialog', 'dialog'], true]);
});

test('the helper gets the physical name and unsigned file numbers', async (t) => {
  const u = setUp(t);
  fs.writeFileSync(u.scr, 'older');
  const alias = path.join(u.root, 'alias');
  fs.symlinkSync(u.folder, alias);
  const disk = Object.create(fs);
  // Windows can use the top bit of a file number. Node reads it as a sign.
  const high = 1n << 63n;
  disk.lstatSync = (name, options) => {
    const file = fs.lstatSync(name, options);
    if (options?.bigint && file) file.ino -= high;
    return file;
  };
  const calls = [];
  const files = { execPath: path.join(alias, 'AzerothAquarium.exe'), fs: disk, path, warn: () => {} };
  const installer = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: () => {},
    programs: {}, loadHelper: () => (...args) => { calls.push(args); return 'busy'; } });
  await assert.rejects(installer.install());
  const [folder, older, app] = [u.folder, u.scr, u.exe].map((name) => fs.lstatSync(name, { bigint: true }));
  const marks = (f) => [f.dev, f.ino + high, f.birthtimeNs, f.size, f.mtimeNs, f.ctimeNs];
  assert.deepEqual(calls, [['replace', u.scr, ...marks(folder).slice(0, 3), ...marks(app), ...marks(older)]]);
  // A first install names no older file.
  fs.unlinkSync(u.scr);
  const fresh = createInstaller({ ...files, ...captureLaunch(files), wowFolder: () => path.join(u.root, 'game'), tell: () => {}, programs: {},
    loadHelper: () => (...args) => { calls.push(args); return 'busy'; } });
  await assert.rejects(fresh.install());
  assert.deepEqual(calls[1], ['make', u.scr, ...marks(fs.lstatSync(u.folder, { bigint: true })).slice(0, 3), ...marks(fs.lstatSync(u.exe, { bigint: true }))]);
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
  let loads = 0;
  createInstaller({ ...files, ...captureLaunch(files), tell: () => {}, loadHelper: () => { loads++; return () => 'done'; }, wowFolder: () => path.dirname(u.folder) }).repair();
  assert.equal(loads, 0);
  assert.equal(fs.readFileSync(u.scr, 'utf8'), 'previous build', 'deleting or replacing a file is writing too');
});

test('an older screensaver that runs stays whole, is not offered to Windows, and is replaced once it has ended', async (t) => {
  const u = setUp(t);
  await u.installer.install();
  u.update('build two, longer');
  const viewer = u.start();
  u.running.add(u.scr);
  viewer.repair();
  await assert.rejects(viewer.install());
  assert.deepEqual([fs.readFileSync(u.scr, 'utf8'), u.names(), u.told, u.ran, u.helped, u.warnings.length],
    ['build one', ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], ['dialog', 'inUse', 'inUse'], [DIALOG(u.scr)], ['done', 'busy', 'busy'], 1]);
  u.running.clear();
  await viewer.install();
  assert.deepEqual([u.sameFile(), u.told.at(-1)], [true, 'dialog']);
});

test('a settings window running from an older screensaver never tries to replace it, however Windows spells it', async (t) => {
  for (const spell of [(name) => name, (name) => name.replace(/scr$/, 'SCR')]) {
    const u = setUp(t);
    await u.installer.install();
    u.update('build two, longer');
    const settings = u.start(spell(u.scr));
    settings.repair();
    await assert.rejects(settings.install());
    assert.deepEqual([fs.readFileSync(u.scr, 'utf8'), u.names(), u.told, u.helped, u.warnings], ['build one', ['Azeroth Aquarium.scr', 'AzerothAquarium.exe'], ['dialog', 'inUse'], ['done'], []]);
  }
});

for (const action of ['install', 'repair']) {
  test(action + ' leaves files and links that earlier builds staged alone', async (t) => {
    for (const entry of ['file', 'link']) {
      const u = setUp(t);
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
      [before.ino, before.ctimeNs, entry === 'file' ? 'unfinished' : 'theirs', 'theirs', 'build one', true, 3]);
    }
  });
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
  const u = setUp(t, { copy: true });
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
  const stat = (name) => (name.endsWith('.previous') ? undefined : { dev: 1n, birthtimeNs: 1n, mtimeNs: 1n, ctimeNs: 1n, size: 4n, ino: name === folder ? 1n : 2n, isDirectory: () => name === folder, isFile: () => name !== folder });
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
  const u = setUp(t, { copy: true });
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
  const u = setUp(t, { copy: true });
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
  const u = setUp(t, { copy: true });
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
  const u = setUp(t, { copy: true });
  const bytes = Buffer.alloc(200001, 1);
  fs.writeFileSync(u.exe, bytes);
  copyOf(u.exe, u.scr);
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
  const u = setUp(t, { copy: true });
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
  await assert.rejects(u.installer.install(), /ENOENT/);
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

for (const delta of [-1000000n, 1000000n]) {
  test('automatic repair replaces a copy exactly one millisecond apart at ' + delta + ' ns', (t) => {
    const u = setUp(t);
    fs.copyFileSync(u.exe, u.scr);
    // Inject exact differences without converting fractional milliseconds through a Date.
    const time = fs.lstatSync(u.exe, { bigint: true }).mtimeNs;
    const copy = fs.lstatSync(u.scr, { bigint: true }).ino;
    const disk = { ...fs, lstatSync(file, options) {
      const entry = fs.lstatSync(file, options);
      if (file === u.scr && options?.bigint && entry.ino === copy) entry.mtimeNs = time + delta;
      return entry;
    } };
    const files = { execPath: u.exe, fs: disk, path, warn: (text) => u.warnings.push(text) };
    createInstaller({ ...files, ...captureLaunch(files), loadHelper: () => standIn({ fs: disk, path }), wowFolder: () => path.join(u.root, 'game') }).repair();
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
  test('removal verifies our own successful ' + method, async (t) => {
    const u = setUp(t);
    fs.writeFileSync(u.scr, 'old');
    const installer = u.start();
    await installer[method]();
    await installer.remove();
    assert.deepEqual([u.told.at(-1), u.sameFile(), fs.readFileSync(u.scr, 'utf8')], ['ready', true, 'build one']);
  });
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

test('a failed launch observation stops installation before any write', async (t) => {
  const u = setUp(t);
  const disk = Object.create(fs);
  disk.linkSync = () => assert.fail('it made a link');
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
    const installer = createInstaller({ execPath: u.exe, fs: disk, path, wowFolder: () => path.join(u.root, 'game'), loadHelper: () => standIn({ fs, path }),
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
