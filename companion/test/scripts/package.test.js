'use strict';
// The Windows download (scripts/package.mjs; asap-plan.md section 3.6): its version and name, what goes into it and what
// never may, the texts a player needs first, the .exe's details and switches, and the zip. Evidence: WSL-verified. A dry run
// and small stand-in files here; make companion-package builds the real one, and checks it by the same rules.
const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');

const COMPANION = path.resolve(__dirname, '..', '..');
const REPO = path.resolve(COMPANION, '..');
const load = () => import(path.join(COMPANION, 'scripts', 'package.mjs'));
const read = (...names) => fs.readFileSync(path.join(...names), 'utf8');

function tempDir(t) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-package-'));
  t.after(() => fs.rmSync(dir, { recursive: true, force: true }));
  return dir;
}

test('the version is the release tag\'s, else package.json\'s', async () => {
  const { versionOf, zipName } = await load();
  const tag = (name) => versionOf({ GITHUB_REF_TYPE: 'tag', GITHUB_REF_NAME: name }, '0.1.0');
  assert.equal(versionOf({}, '0.1.0'), '0.1.0');
  assert.equal(tag('v0.2.0'), '0.2.0');
  assert.equal(tag('v0.2.0-beta1'), '0.2.0-beta1');
  assert.equal(versionOf({ GITHUB_REF_TYPE: 'branch', GITHUB_REF_NAME: 'v9.9.9' }, '0.1.0'), '0.1.0', 'a branch is no release, whatever its name');
  for (const name of ['v1', 'vnext', '0.2.0', 'v0.2.0-', 'v0.2.0-beta 1', 'v0.2.0/../x', 'v0.2.0\n']) assert.throws(() => tag(name), /not a version/, name);
  assert.equal(zipName('0.2.0-beta1'), 'AzerothAquarium-Companion-0.2.0-beta1-win-x64.zip');
});

test('a dry run lists what the download adds to Electron: the app, the texts, and no file of Blizzard\'s or of the WoW folder', async (t) => {
  const { dryRun, refused } = await load();
  const outDir = path.join(tempDir(t), 'app');
  const files = await dryRun({ outDir });
  const inApp = (name) => `AzerothAquarium/resources/app.asar/${name}`;
  for (const file of ['README-FIRST.txt', 'AzerothAquarium/LICENSE-AzerothAquarium.txt', 'AzerothAquarium/LICENSE-wasmoon-lua5.1.txt', 'AzerothAquarium/LICENSE-Lua-5.1.txt',
    ...['package.json', 'src/main/main.js', 'src/main/screensaver.js', 'src/main/install.js', 'page/index.html', 'page/tank.js', 'page/liblua5.1.wasm', 'assets/icon.ico'].map(inApp)]) {
    assert.ok(files.includes(file), file);
  }
  assert.deepEqual(files.filter((file) => /\.(?:blp|m2|skin|anim|ogg|mp3|wav|tga|ttf|otf)$/i.test(file)), []);
  assert.deepEqual(files.filter((file) => /(?:^|\/)(?:Interface|WTF)\//i.test(file)), []);
  assert.deepEqual(refused(files), []);
  assert.deepEqual(files.filter((file) => /\.node$/i.test(file)), [inApp('src/main/placement.node')]);
  assert.ok(!fs.existsSync(path.join(outDir, 'src/main/placement.node')), 'a dry run needs no cross-compiler');
  assert.deepEqual([...new Set(files.map((file) => path.extname(file)))].toSorted(), ['.css', '.html', '.ico', '.js', '.json', '.node', '.png', '.txt', '.wasm']);
});

test('the same check refuses each of those kinds wherever it lies, and no other', async () => {
  const { refused } = await load();
  const bad = ['a.blp', 'a.M2', 'x/a.skin', 'x/a.anim', 'a.ogg', 'a.mp3', 'a.WAV', 'a.tga', 'a.ttf', 'a.otf', 'Interface/AddOns/x.lua', 'x/interface/a.txt', 'WTF/Config.wtf',
    'AzerothAquarium/resources/app.asar/WTF/Account/x.lua', 'AzerothAquarium\\Interface\\a.txt'];
  assert.deepEqual(refused(bad), bad);
  assert.deepEqual(refused(['a.m2.js', 'blp', 'x/ttf.txt', 'UserInterface/a.txt', 'wtf.txt', 'interfaces/a.txt', 'AzerothAquarium/ffmpeg.dll', 'locales/en-US.pak', 'LICENSE']), []);
});

function section(readme, title) {
  const part = readme.split('\r\n' + title + '\r\n')[1];
  return part.split(/\r\n[^\r\n]+\r\n-+\r\n/)[0].trim().replace(/\s+/g, ' ');
}

// Check the first mention so an instruction to delete too early cannot be
// rescued by repeating the same instruction in the right place.
function inOrder(sectionText, steps) {
  let previous = -1;
  for (const step of steps) {
    const at = sectionText.indexOf(step);
    assert.ok(at > previous, 'missing or out of order: ' + step);
    previous = at;
  }
}

test('README-FIRST says where to put it, how to get past SmartScreen, and whose it is not', async () => {
  const { texts } = await load();
  const readme = texts().get('README-FIRST.txt');
  const install = section(readme, 'To install it');
  inOrder(install, ['Unzip everything', 'Press Windows+R', 'Open Programs', 'To keep two copies', 'Quit any running copy',
    'Close any screensaver settings windows', 'Move the AzerothAquarium folder', 'Open the folder you moved']);
  assert.match(install, /type %LOCALAPPDATA% and press Enter\. Open Programs or create a folder named Programs if it is missing\./);
  assert.match(install, /To keep two copies, choose a separate empty folder for each\./);
  assert.match(install, /Quit any running copy from the tray icon\. Close any screensaver settings windows\. \d+\. Move the AzerothAquarium folder/);
  assert.match(install, /Move the AzerothAquarium folder into the chosen folder\. The default location is %LOCALAPPDATA%\\Programs\\AzerothAquarium \d+\. Open the folder you moved and start AzerothAquarium\.exe/);
  for (const words of ['%LOCALAPPDATA%\\Programs\\AzerothAquarium', '"Windows protected your PC"', '"More info"', '"Run anyway"', 'AzerothAquarium.exe', '"Use as screensaver"',
    '"Remove screensaver"', 'Not affiliated with or endorsed by Blizzard Entertainment.', 'https://github.com/Zanzagar/azeroth-aquarium/releases']) {
    assert.ok(readme.includes(words), words);
  }
  assert.doesNotMatch(readme, /[^\x20-\x7E\r\n]/, 'plain ASCII, for any editor');
  assert.doesNotMatch(readme, /[^\r]\n/, 'and Windows\' own line ends');
  for (const line of readme.split('\r\n')) assert.ok(line.length <= 100, line);
});

test('the download warns about screensaver repair before first launch and updates', async () => {
  const { texts } = await load();
  const guide = texts().get('README-FIRST.txt');
  inOrder(section(guide, 'To install it'), ['Use an empty destination', 'Startup can replace an existing "AzerothAquarium.scr"',
    'This happens when you start AzerothAquarium.exe.',
    'Move the AzerothAquarium folder', 'Open the folder you moved and start AzerothAquarium.exe']);
  inOrder(section(guide, 'To update it'), ['Quit all copies', 'If the folder is shared or you are unsure, stop.',
    'Startup can replace an existing "AzerothAquarium.scr"', 'show file name extensions', 'Rename the old AzerothAquarium.exe to a name that is not in use', 'If Windows cannot rename it, stop.',
    'copying over it could damage both', 'Copy the contents', 'start AzerothAquarium.exe', 'delete only the file you renamed']);
  inOrder(read(COMPANION, 'README.md').replace(/[*`]/g, '').replace(/\s+/g, ' '), ['show file name extensions', 'rename the old AzerothAquarium.exe to a name that is not in use', 'If Windows cannot rename it, stop.', 'copying over it could damage both', 'delete only the file you renamed']);
});

test('both removal guides require verified results before a Windows change or deletion', async () => {
  const { texts } = await load();
  const download = section(texts().get('README-FIRST.txt'), 'To remove it');
  const repo = read(COMPANION, 'README.md').split('## Removing the screensaver')[1]?.split('## ')[0] || '';
  for (const guide of [download, repo]) {
    const removal = guide.replace(/[*`"]/g, '').replace(/\s+/g, ' ');
    inOrder(removal, ['Quit all running copies', 'Without a tray icon, close every Status and tank window.',
      'Close screensaver settings.', 'verify the build and folder', 'Starting Spyglass to open Status can replace',
      'an existing AzerothAquarium.scr during automatic repair, before you press any button.', 'Check that the file belongs to this installation.',
      'If unsure, stop before launch.', 'type cmd in the address bar', 'run .\\AzerothAquarium.exe --status',
      'Wait for startup to finish if the button is disabled.', 'press Remove screensaver', 'Wait for the result.', 'leaves files and the Windows selection unchanged']);
    inOrder(removal, ['Wait for the result.', 'Check the folder shown in Status.',
      'Stop if the folder differs or is missing, if the file or selection changed or if you are unsure.',
      'In these cases, leave files and the Windows selection unchanged.', 'If Windows policy applies or cannot be checked, ask your administrator.',
      'Only if Status confirms this copy is selected', 'Screen Saver Settings in Windows',
      'If this copy is still selected, choose (None) or another screensaver and click OK.',
      'Close Screen Saver Settings and retry Remove screensaver in Status.', 'Wait for the new result.']);
    inOrder(removal, ['Wait for the new result.', 'If Status reports no local screensaver file and gives no warning',
      'Only if Status verified this copy, found it unselected and gave File Explorer instructions',
      'note the folder and file name.', 'quit all copies and close screensaver settings.', 'In File Explorer, show file name extensions.',
      'Confirm the folder and exact name.', 'If anything changed or you are unsure, stop.',
      'If other Windows accounts use this folder, stop.', 'Delete only AzerothAquarium.scr', 'Leave the folder and all other files in place.']);
    assert.doesNotMatch(removal, /\bmove\b/i, 'a shared folder can be anywhere, including under WoW');
  }
});

test('both guides say where the screensaver works, what an interrupted update leaves and what to do about it', async () => {
  const { texts } = await load();
  const download = texts().get('README-FIRST.txt');
  const repo = read(COMPANION, 'README.md');
  const plain = (text) => text.replace(/[*`"]/g, '').replace(/\s+/g, ' ');
  for (const [guide, about, removal] of [[download, section(download, 'The screensaver'), section(download, 'To remove it')],
    [repo, repo.split('## The screensaver')[1].split('## ')[0], repo.split('## Removing the screensaver')[1].split('## ')[0]]]) {
    inOrder(plain(about), ['on an NTFS drive of this PC', 'OneDrive', guide === repo ? '%LOCALAPPDATA%\\Programs works' : 'The default location works', 'AzerothAquarium.scr.previous', 'Status says', 'is missing then, quit all copies, start AzerothAquarium.exe and press Use as screensaver']);
    assert.match(plain(removal), /AzerothAquarium\.scr\.previous there\. Status names it, but this check does not cover it\. Leave it in place unless you know it is your earlier screensaver\. That note alone is not a warning\./);
    // The settings window runs from the .scr. Only the viewer replaces it.
    assert.doesNotMatch(plain(guide), /(?:viewer or|or the) screensaver settings (?:can|may) replace/i);
    assert.doesNotMatch(plain(guide), /or a copy where the disk/);
  }
});

test('both guides say what the dialog calls the screensaver, how to tell its file from the app, and which folder to choose if Windows does not start it', async () => {
  const { texts } = await load();
  const plain = (text) => text.replace(/[*`"]/g, '').replace(/\s+/g, ' ');
  const download = texts().get('README-FIRST.txt');
  const install = plain(section(download, 'To install it'));
  const about = plain(section(download, 'The screensaver'));
  const repo = plain(read(COMPANION, 'README.md').split('## The screensaver')[1].split('## ')[0]);
  for (const text of [about, repo]) {
    assert.match(text, /With AzerothAquarium chosen, set how long to wait and press OK\./i);
    assert.match(text, /Without file name extensions, File Explorer shows both as AzerothAquarium\./);
  }
  assert.match(about, /If it does not start by itself, see the end of To install it\./);
  for (const text of [install, repo]) {
    inOrder(text, ['Windows may not start the screensaver by itself', 'quit all copies, move the app to a folder without spaces in its path, such as C:\\Apps\\AzerothAquarium, and press Use as screensaver there.']);
  }
});

test('removing a second installation starts the right copy and preserves shared data', async () => {
  const { texts } = await load();
  const removal = section(texts().get('README-FIRST.txt'), 'To remove it');
  inOrder(removal, ['Quit all running copies', 'run .\\AzerothAquarium.exe --status', 'press "Remove screensaver"',
    'Wait for the result.', 'Delete only "AzerothAquarium.scr"', 'Leave the folder and all other files in place.',
    'To remove the app as well', 'confirm in Status that the screensaver file is absent without a warning', 'Close Command Prompt',
    'Do not delete the shared data folder', 'Delete that folder',
    'In the shared data folder or any mixed folder, remove only', 'Only if this was your last copy']);
  assert.match(removal, /Do not delete the shared data folder as part of removing the app/);
  assert.match(removal, /Delete that folder only if it contains just this copy of the app\. In the shared data folder or any mixed folder, remove only this copy's installed files listed in the zip\. Leave all other files in place\./);
  // Exactly what the store makes there (main/store.js), for the folder can hold other files too.
  assert.match(removal, /Only if this was your last copy, you can also open %LOCALAPPDATA%\\AzerothAquarium and remove these files: - settings\.json and last-good\.json - settings\.lock, but only if it is empty \(0 KB\) - files named after the first two with one or two numbers and \.tmp, such as settings\.json\.1234\.0\.tmp and last-good\.json\.1234\.0\.tmp Leave everything else there in place, also any other \.tmp file\.$/);
});

test('the licence texts are the ones their owners wrote, and the notices quote the same', async () => {
  const { texts } = await load();
  const all = texts();
  const lf = (name) => all.get(`AzerothAquarium/${name}`).replaceAll('\r\n', '\n');
  assert.equal(lf('LICENSE-AzerothAquarium.txt'), read(REPO, 'LICENSE'));
  assert.equal(lf('LICENSE-wasmoon-lua5.1.txt'), read(COMPANION, 'node_modules', 'wasmoon-lua5.1', 'LICENSE'));
  const notices = read(REPO, 'THIRD-PARTY-NOTICES.md');
  const quoted = [...notices.matchAll(/```\n([\s\S]*?)```/g)].map((m) => m[1].trim());
  assert.ok(quoted.includes(read(COMPANION, 'node_modules', 'wasmoon-lua5.1', 'LICENSE').trim()));
  const lua = quoted.find((text) => text.startsWith('Copyright (C) 1994-2012 Lua.org, PUC-Rio.'));
  assert.ok(lua && lf('LICENSE-Lua-5.1.txt').includes(lua));
  assert.deepEqual([...all.keys()], ['README-FIRST.txt', 'AzerothAquarium/LICENSE-AzerothAquarium.txt', 'AzerothAquarium/LICENSE-wasmoon-lua5.1.txt', 'AzerothAquarium/LICENSE-Lua-5.1.txt']);
});

test('the notices name each part of the download that others made, by the version that ships, and where its licence is in the zip', () => {
  const notices = read(REPO, 'THIRD-PARTY-NOTICES.md');
  for (const name of ['electron', 'wasmoon-lua5.1']) {
    const { version, license } = require(path.join(COMPANION, 'node_modules', name, 'package.json'));
    assert.match(notices, new RegExp(`^- \\*\\*${name}\\*\\* ${version.replaceAll('.', '\\.')} \\(${license}\\)`, 'im'), name);
  }
  for (const file of ['LICENSE', 'LICENSES.chromium.html', 'LICENSE-wasmoon-lua5.1.txt', 'LICENSE-Lua-5.1.txt', 'LICENSE-AzerothAquarium.txt']) {
    assert.ok(notices.includes(`\`${file}\``), file);
  }
});

test('the packager makes a 64-bit Windows app, its code in an asar, under our names and none of Electron\'s, from the pinned Electron', async () => {
  const { packagerOptions } = await load();
  const { version: electronVersion } = require('electron/package.json');
  const { download, ...options } = packagerOptions({ appDir: '/out/app', out: '/out/packager', version: '0.2.0-beta1' });
  assert.deepEqual(options, {
    dir: '/out/app', out: '/out/packager', overwrite: true, tmpdir: '/out/packager', quiet: true, prune: false,
    platform: 'win32', arch: 'x64', electronVersion, asar: {}, name: 'AzerothAquarium', icon: '/out/app/assets/icon.ico', appVersion: '0.2.0-beta1',
    appCopyright: 'Copyright (c) 2026 Zanzagar', win32metadata: { CompanyName: 'Zanzagar', ProductName: 'Azeroth Aquarium', FileDescription: 'Azeroth Aquarium' },
  });
  assert.equal(electronVersion, '45.6.1');
  assert.deepEqual(download, { checksums: require('electron/checksums.json') }, 'checked against the hashes that package-lock.json pins');
  assert.match(download.checksums[`electron-v${electronVersion}-win32-x64.zip`], /^[0-9a-f]{64}$/);
});

// A file with Electron's fuse wire in it: the sentinel, the wire's version and length, then a byte per fuse, 1 or 0.
const wired = (wire) => Buffer.concat([Buffer.alloc(5000, 7), Buffer.from('dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX'), Buffer.from([1, wire.length]), Buffer.from(wire), Buffer.alloc(900, 9)]);

test('exactly four of the .exe\'s fuses are set, and the rest stay as Electron has them', async (t) => {
  const { setFuses } = await load();
  const exe = path.join(tempDir(t), 'app.exe');
  for (const [before, after] of [['101100011', '000001011'], ['010011100', '010011100'], ['111111111', '010011111']]) {
    fs.writeFileSync(exe, wired(before));
    const fuses = await setFuses(exe);
    assert.deepEqual(fs.readFileSync(exe), wired(after), `${before} became the wrong wire`);
    assert.deepEqual([fuses.RunAsNode, fuses.EnableNodeOptionsEnvironmentVariable, fuses.EnableNodeCliInspectArguments, fuses.OnlyLoadAppFromAsar], ['off', 'off', 'off', 'on']);
    assert.deepEqual([fuses.EnableCookieEncryption, fuses.EnableEmbeddedAsarIntegrityValidation], [before[1], before[4]].map((state) => (state === '1' ? 'on' : 'off')));
  }
  fs.writeFileSync(exe, 'no wire in here');
  await assert.rejects(setFuses(exe), /sentinel/);
});

// The start of a Windows program: MZ, where the PE header is, then machine, kind and subsystem.
function program({ mz = 'MZ', pe = 'PE\0\0', machine = 0x8664, magic = 0x20B, subsystem = 2 } = {}) {
  const bytes = Buffer.alloc(1024);
  bytes.write(mz, 0, 'latin1');
  bytes.writeUInt32LE(256, 0x3C);
  bytes.write(pe, 256, 'latin1');
  bytes.writeUInt16LE(machine, 260);
  bytes.writeUInt16LE(magic, 280);
  bytes.writeUInt16LE(subsystem, 280 + 68);
  return bytes;
}

test('the .exe must be a 64-bit Windows program with a window, not a console', async () => {
  const { checkProgram } = await load();
  assert.equal(checkProgram(program()), 'PE32+, machine 0x8664 (x64), subsystem 2 (Windows GUI)');
  for (const wrong of [{ mz: 'ZM' }, { pe: 'NE\0\0' }, { machine: 0x14C }, { machine: 0xAA64 }, { magic: 0x10B }, { subsystem: 3 }]) {
    assert.throws(() => checkProgram(program(wrong)), /not a 64-bit Windows program/, JSON.stringify(wrong));
  }
  assert.throws(() => checkProgram(Buffer.from('MZ')), /not a 64-bit Windows program/);
});

test('Windows staging rebuilds the placement helper and stops when compilation fails', async (t) => {
  const { dryRun, stageWindows } = await load();
  const root = tempDir(t);
  const outDir = path.join(root, 'Windows app');
  const planned = await dryRun({ outDir });
  const output = path.join(outDir, 'src/main/placement.node');
  fs.writeFileSync(output, 'stale');

  // Like the zip test's python3, a stand-in keeps this test independent of a real toolchain.
  const compiler = path.join(root, 'x86_64-w64-mingw32-gcc-posix');
  const PATH = process.env.PATH;
  t.after(() => { process.env.PATH = PATH; });
  process.env.PATH = `${root}:${PATH}`;
  fs.writeFileSync(compiler, '#!/bin/sh\ntest ! -e placement.node && printf "%s\\n" "$@" > placement.node\n', { mode: 0o755 });
  const built = await stageWindows({ outDir });
  assert.deepEqual(built.planned, planned);
  assert.deepEqual(fs.readFileSync(output), built.placement);
  const args = built.placement.toString().trim().split('\n');
  assert.ok(args.includes('-shared'));
  assert.deepEqual(args.slice(-6), ['-I', path.resolve(path.dirname(process.execPath), '../include/node'),
    path.join(COMPANION, 'native', 'placement.c'), '-lntdll', '-o', 'placement.node']);
  fs.writeFileSync(compiler, '#!/bin/sh\necho partial > placement.node\necho failed >&2\nexit 1\n');
  await assert.rejects(stageWindows({ outDir }), /MinGW-w64.*failed/);
});

// A packaged app in small: Electron's own files, and an asar with what a dry run lists.
async function stage(t) {
  const { createPackageWithOptions } = await import('@electron/asar');
  const { dryRun, texts } = await load();
  const root = tempDir(t);
  const app = path.join(root, 'app');
  const planned = await dryRun({ outDir: app });
  const placement = Buffer.from([0x4D, 0x5A, 0, 0xFF]);
  fs.writeFileSync(path.join(app, 'src/main/placement.node'), placement);
  const dir = path.join(root, 'stage');
  const put = (name, text = '') => { fs.mkdirSync(path.dirname(path.join(dir, name)), { recursive: true }); fs.writeFileSync(path.join(dir, name), text); };
  for (const [name, text] of texts()) put(name, text);
  for (const name of ['AzerothAquarium.exe', 'LICENSE', 'LICENSES.chromium.html', 'ffmpeg.dll', 'locales/en-US.pak']) put(`AzerothAquarium/${name}`, 'x');
  fs.mkdirSync(path.join(dir, 'AzerothAquarium', 'resources'));
  const pack = (options = {}) => createPackageWithOptions(app, path.join(dir, 'AzerothAquarium', 'resources', 'app.asar'), options);
  await pack();
  return { dir, planned, put, pack, app, placement };
}

test('a finished package holds all that was planned, inside its asar too, Electron\'s licences, and nothing refused', async (t) => {
  const { filesIn, problemsWith } = await load();
  const { dir, planned, put, pack, app, placement } = await stage(t);
  const problems = () => problemsWith(filesIn(dir, placement), planned);
  assert.deepEqual(problems(), []);
  assert.ok(filesIn(dir, placement).includes('AzerothAquarium/resources/app.asar/src/main/main.js'));
  for (const name of ['AzerothAquarium/LICENSE', 'AzerothAquarium/LICENSES.chromium.html', 'AzerothAquarium/AzerothAquarium.exe', 'README-FIRST.txt']) {
    const text = fs.readFileSync(path.join(dir, name));
    fs.rmSync(path.join(dir, name));
    assert.deepEqual(problems(), [`missing: ${name}`]);
    put(name, text);
  }
  put('AzerothAquarium/fish.blp');
  assert.deepEqual(problems(), ['never ships: AzerothAquarium/fish.blp']);
  fs.rmSync(path.join(dir, 'AzerothAquarium', 'fish.blp'));
  fs.writeFileSync(path.join(app, 'page', 'splash.OGG'), '');
  fs.writeFileSync(path.join(app, 'page', 'notes.txt'), '');
  fs.rmSync(path.join(app, 'page', 'tank.css'));
  await pack();
  assert.deepEqual(problems().toSorted(), ['missing: AzerothAquarium/resources/app.asar/page/tank.css', 'never ships: AzerothAquarium/resources/app.asar/page/splash.OGG',
    'not planned: AzerothAquarium/resources/app.asar/page/notes.txt', 'not planned: AzerothAquarium/resources/app.asar/page/splash.OGG']);
});

test('only the planned placement helper may ship and it must be packed', async (t) => {
  const { filesIn, problemsWith } = await load();
  const { dir, planned, put, pack, app, placement } = await stage(t);
  const check = () => problemsWith(filesIn(dir, placement), planned);
  const extra = 'AzerothAquarium/resources/extra.NODE';
  put(extra, placement);
  assert.deepEqual(check(), [`unexpected native module: ${extra}`]);
  fs.unlinkSync(path.join(dir, extra));
  const helper = path.join(app, 'src/main/placement.node');
  fs.unlinkSync(helper);
  await pack();
  assert.deepEqual(check(), ['missing: AzerothAquarium/resources/app.asar/src/main/placement.node']);
  fs.symlinkSync('store.js', helper);
  await pack();
  assert.throws(check, /placement\.node is not packed/);
  fs.unlinkSync(helper);
  fs.writeFileSync(helper, placement);
  await pack({ unpack: '**/*.node' });
  assert.throws(check, /placement\.node is not packed/);
});

test('the packed placement helper must match the fresh build byte for byte', async (t) => {
  const { filesIn } = await load();
  const { dir, app, pack, placement } = await stage(t);
  const stale = Buffer.from(placement);
  stale[stale.length - 1] ^= 1;
  fs.writeFileSync(path.join(app, 'src/main/placement.node'), stale);
  await pack();
  assert.throws(() => filesIn(dir, placement), /differs from the build/);
});

test('the zip holds the folder and the readme beside it, and replaces an older one of the same name only when it is whole', async (t) => {
  const { zipUp } = await load();
  const root = tempDir(t);
  const from = path.join(root, 'stage');
  const zip = path.join(root, 'dist', 'x.zip');
  fs.mkdirSync(path.join(from, 'AzerothAquarium', 'locales'), { recursive: true });
  for (const name of ['README-FIRST.txt', 'AzerothAquarium/AzerothAquarium.exe', 'AzerothAquarium/locales/en-US.pak']) fs.writeFileSync(path.join(from, name), name);
  zipUp(from, zip);
  const list = spawnSync('python3', ['-I', '-c', 'import sys, zipfile; print("\\n".join(zipfile.ZipFile(sys.argv[1]).namelist()))', zip], { encoding: 'utf8' }).stdout.trim().split('\n').toSorted();
  assert.deepEqual(list, ['AzerothAquarium/', 'AzerothAquarium/AzerothAquarium.exe', 'AzerothAquarium/locales/', 'AzerothAquarium/locales/en-US.pak', 'README-FIRST.txt']);
  const whole = fs.readFileSync(zip);
  // A python3 that writes half a zip and fails; one that cannot write it all and does not say so; and a disk that keeps a
  // whole zip with one wrong byte, in the checksum of its last file.
  const PATH = process.env.PATH;
  t.after(() => { process.env.PATH = PATH; });
  const real = spawnSync('python3', ['-I', '-c', 'import sys; print(sys.executable)'], { encoding: 'utf8' }).stdout.trim();
  const spoil = 'import sys; b = bytearray(open(sys.argv[1], "rb").read()); b[b.rindex(b"PK\\x01\\x02") + 16] ^= 255; open(sys.argv[1], "wb").write(b)';
  for (const make of ['echo half > "$5"; exit 1', 'echo half > "$5"; exit 0', `${real} "$@" && ${real} -I -c '${spoil}' "$5"`]) {
    fs.writeFileSync(path.join(root, 'python3'), `#!/bin/sh\nif [ "$4" = -c ]; then ${make}; else exec ${real} "$@"; fi\n`, { mode: 0o755 });
    process.env.PATH = `${root}:${PATH}`;
    assert.throws(() => zipUp(from, zip), /python3 could not make the zip/, make);
    process.env.PATH = PATH;
    assert.ok(fs.readFileSync(zip).equals(whole), `the older zip stays as it was: ${make}`);
    assert.deepEqual(fs.readdirSync(path.dirname(zip)), ['x.zip']);
  }
  fs.writeFileSync(path.join(from, 'README-FIRST.txt'), 'another readme');
  zipUp(from, zip);
  assert.ok(!fs.readFileSync(zip).equals(whole), 'and a new one that is whole takes its place');
});

test('the download explains how to avoid losing an external settings edit', async () => {
  const { texts } = await load();
  const guide = section(texts().get('README-FIRST.txt'), 'The tank, and its status');
  assert.match(guide, /Before editing settings\.json, use Quit in each viewer's tray menu\./);
  assert.match(guide, /Close all Status and tank windows, including any opened from screensaver settings\./);
  assert.match(guide, /Close screensaver settings too\./);
  assert.ok(guide.includes('Spyglass replaces the complete file in one step. If an external editor changes or deletes it '
    + 'between the final read and the rename, Spyglass can overwrite the change or recreate the file.'));
});

test('both guides explain how the account is chosen, and the README what the screensaver goes by while a settings save is pending', async () => {
  const { texts } = await load();
  const choice = 'With several accounts, Newest save follows the one that saved last, within about a minute. Picking an account keeps to it, '
    + 'even if its save disappears, until you choose Newest save again. The tank on show stays until the other save has been read.';
  const plain = (text) => text.replace(/[*`"]/g, '').replace(/\s+/g, ' ');
  const readme = plain(read(COMPANION, 'README.md'));
  assert.ok(plain(section(texts().get('README-FIRST.txt'), 'The tank, and its status')).includes(choice));
  assert.ok(readme.includes(choice));
  assert.ok(readme.includes('Until the save succeeds, the separate screensaver uses the last saved account, the last saved look or else the Moonbell reef, '
    + 'and the last saved display or else the primary display.'));
});

test('both guides say what the screensaver shows on each display', async () => {
  const { texts } = await load();
  const plain = (text) => text.replace(/[*`"]/g, '').replace(/\s+/g, ' ');
  const download = plain(section(texts().get('README-FIRST.txt'), 'The screensaver'));
  const readme = plain(read(COMPANION, 'README.md').split('## The screensaver')[1].split('## ')[0]);
  for (const guide of [download, readme]) {
    inOrder(guide, ['the tank is at night on the display you picked', 'the primary one', 'Every other display shows the reef without fish and without its jellyfish, or plain water if you chose 2D.']);
    assert.ok(guide.includes('A display that cannot draw the reef or is too slow for it goes back to 2D by itself. The others keep it.'));
    assert.doesNotMatch(guide, /night water/);
  }
});

test('both guides say how one tank reaches across the displays, when it is offered, and that its pages go back to 2D together', async () => {
  const { texts } = await load();
  const { displayChoices } = require('../../src/main/displays.js');
  const names = [2, 3].map((count) => displayChoices({ primaryId: 0, saved: null, displays: Array.from({ length: count }, (_, id) => ({ id, label: '', scaleFactor: 1,
    bounds: { x: id * 100, y: 0, width: 100, height: 100 }, size: { width: 100, height: 100 } })) }).at(-1).name);
  const plain = (text) => text.replace(/[*`"]/g, '').replace(/\s+/g, ' ');
  const download = plain(section(texts().get('README-FIRST.txt'), 'The screensaver'));
  const readme = plain(read(COMPANION, 'README.md').split('## The screensaver')[1].split('## ')[0]);
  for (const guide of [download, readme]) {
    inOrder(guide, [names[0], names[1], 'The displays must be side by side in Windows', 'higher or lower', 'from left to right', 'the primary display', 'all of them go back to 2D together']);
  }
});

test('both guides show the reef as the standard look, and 2D as the choice for a slow PC and what Spyglass falls back to by itself', async () => {
  const { texts } = await load();
  const plain = (text) => text.replace(/[*`"]/g, '').replace(/\s+/g, ' ');
  const download = plain(section(texts().get('README-FIRST.txt'), 'The tank, and its status'));
  const readme = plain(read(COMPANION, 'README.md').split('## The window, the tray icon and the status panel')[1].split('## ')[0]);
  for (const guide of [download, readme]) {
    inOrder(guide, ['Moonbell reef, unless you choose 2D under Look in Status', 'the choice for a slow PC', 'goes back to 2D by itself', 'For the window, Status says why']);
    assert.match(guide, /cannot draw the reef or is too slow for it/);
    assert.doesNotMatch(guide, /preview/i);
  }
  assert.ok(readme.includes('It tries the reef again at the next start, unless you choose 2D.'));
});

test('the README says what a failed write can leave beside the app\'s own files, and when it can go', () => {
  const files = read(COMPANION, 'README.md').split('- **Its own files**')[1].split('\n- **')[0].replace(/`/g, '').replace(/\s+/g, ' ');
  assert.ok(files.includes('A failed or interrupted write can leave a small file named after one of the first two with one or two numbers and .tmp, '
    + 'such as settings.json.1234.0.tmp or last-good.json.1234.0.tmp. Later runs leave it alone, and you can delete it once all copies are closed.'));
  assert.ok(files.includes('settings.lock is always empty and belongs there.'));
  assert.ok(files.includes('Leave anything else in that folder alone, also another .tmp file or a settings.lock that is not empty.'));
  assert.doesNotMatch(read(COMPANION, 'README.md'), /hard link/i, 'settings need none, and a drive without them needs no advice');
});

test('both guides say what the screensaver does when a display comes or goes, and how large the fish are across displays', async () => {
  const { texts } = await load();
  const guide = read(COMPANION, 'README.md').split('## The screensaver')[1].split('## ')[0].replace(/\s+/g, ' ');
  assert.ok(guide.includes('**When a display comes or goes** while it runs, the screensaver adjusts.'));
  assert.ok(guide.includes('A new display is covered at once. If the tank\'s display goes, the tank moves to the primary one, and back once its own is there again.'));
  assert.ok(guide.includes('Their size goes by that height, so on an upright display they are larger than in a tank on that display alone.'));
  assert.ok(guide.includes('a mouse that moved more than about 12 pixels. On a display that Windows scales, that can be a few pixels more or less.'));
  const download = texts().get('README-FIRST.txt').replace(/\s+/g, ' ');
  assert.ok(download.includes('A new one is covered at once, and if the tank\'s display goes, the tank moves to the primary one until its own is there again.'));
  assert.ok(download.includes('On an upright display they are larger than in a tank on that display alone.'));
  for (const text of [guide, download]) assert.doesNotMatch(text, /does not adjust|Known limit/);
});

test('the README does not promise that a tank on top never covers Status, for Show tank brings it there', () => {
  const guide = read(COMPANION, 'README.md').replace(/\s+/g, ' ');
  assert.ok(guide.includes('The panel then stays on top too. It comes to the front when you open Status or change an option, and the tank does with *Show tank*.'));
  assert.doesNotMatch(guide, /never covers it/);
});

test('both guides explain the optional numeric settings version without suggesting a downgrade', async () => {
  const { texts } = await load();
  for (const text of [texts().get('README-FIRST.txt'), read(COMPANION, 'README.md')]) {
    const guide = text.replace(/\s+/g, ' ');
    assert.ok(guide.includes('For a newer settings file, update Spyglass instead of changing its version.'));
    assert.ok(guide.includes('In a new file, omit "v" or use the number 1, without quotes.'));
  }
});

for (const kind of ['directory', 'symlink']) {
  test('a ' + kind + ' cannot stand in for the app archive', async (t) => {
    const { filesIn, problemsWith } = await load();
    const { dir, planned, app, placement } = await stage(t);
    const asar = path.join(dir, 'AzerothAquarium', 'resources', 'app.asar');
    const original = path.join(app, '..', 'original.asar');
    fs.renameSync(asar, original);
    if (kind === 'directory') {
      fs.cpSync(app, asar, { recursive: true });
      fs.writeFileSync(path.join(asar, 'src/main/placement.node'), Buffer.alloc(placement.length));
    } else {
      fs.symlinkSync(original, asar);
    }
    assert.throws(() => problemsWith(filesIn(dir, placement), planned), /regular app archive/);
  });
}
