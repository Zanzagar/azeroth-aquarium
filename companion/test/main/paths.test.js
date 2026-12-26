'use strict';
// Finding the save (src/main/paths.js) against asap-plan.md section 3.1 (an account picker when there are several) and
// companion-data-channel.md section 8.3. Evidence: WSL-verified against an in-memory file system; the real Forever
// folder layout is the owner's (fixtures/captures/README.md names the same path).
const test = require('node:test');
const assert = require('node:assert/strict');
const nodePath = require('node:path');
const { DEFAULT_WOW_FOLDER, wowFolder, findSaves, scanSaves } = require('../../src/main/paths.js');

// An in-memory, read-only file system in one path flavour. `files` maps full paths to { mtimeMs, size }; `dirs` adds
// folders with nothing in them, and folders named like the save file. Any method but readdir and stat throws, so a
// write attempt fails the test.
function fakeFs(path, files, dirs = []) {
  const all = new Set();
  const addParents = (p) => {
    for (let d = path.dirname(p); d !== path.dirname(d); d = path.dirname(d)) all.add(d);
  };
  for (const f of Object.keys(files)) addParents(f);
  for (const d of dirs) { all.add(d); addParents(d); }
  const enoent = (p) => Object.assign(new Error(`ENOENT: ${p}`), { code: 'ENOENT' });
  const api = {
    async readdir(dir) {
      if (!all.has(dir)) throw enoent(dir);
      const names = new Set();
      for (const p of [...Object.keys(files), ...all]) {
        if (path.dirname(p) === dir) names.add(path.basename(p));
      }
      return [...names];
    },
    async stat(p) {
      if (files[p]) return { isFile: () => true, mtimeMs: files[p].mtimeMs, size: files[p].size };
      if (all.has(p)) return { isFile: () => false, mtimeMs: 0, size: 0 };
      throw enoent(p);
    },
  };
  return new Proxy(api, {
    get(target, name) {
      if (name in target) return target[name];
      throw new Error(`the save finder called fs.${String(name)}: it may only list and stat`);
    },
  });
}

const W = nodePath.win32;
const FF = DEFAULT_WOW_FOLDER;
const save = (folder, account, path = W) => path.join(folder, 'WTF', 'Account', account, 'SavedVariables', 'AzerothAquarium.lua');

test('the default folder is the Forever install under Program Files (x86)', () => {
  assert.equal(DEFAULT_WOW_FOLDER, 'C:\\Program Files (x86)\\World of Warcraft\\_forever_');
});

test('a saved override replaces the default folder; an empty or missing one does not', () => {
  assert.equal(wowFolder('D:\\Games\\World of Warcraft\\_forever_'), 'D:\\Games\\World of Warcraft\\_forever_');
  assert.equal(wowFolder(''), DEFAULT_WOW_FOLDER);
  assert.equal(wowFolder('   '), DEFAULT_WOW_FOLDER);
  assert.equal(wowFolder(undefined), DEFAULT_WOW_FOLDER);
  assert.equal(wowFolder(42), DEFAULT_WOW_FOLDER);
});

test('one account\'s save is found, with its account, path, time and size', async () => {
  const fs = fakeFs(W, { [save(FF, 'KEEPER')]: { mtimeMs: 1000, size: 2048 } });
  assert.deepEqual(await findSaves(FF, { fs, path: W }), [
    { account: 'KEEPER', file: `${FF}\\WTF\\Account\\KEEPER\\SavedVariables\\AzerothAquarium.lua`, mtimeMs: 1000, size: 2048 },
  ]);
});

test('every account with a save is listed for the picker, newest first, ties by account name', async () => {
  const fs = fakeFs(W, {
    [save(FF, 'OLD')]: { mtimeMs: 1000, size: 1 },
    [save(FF, 'NEWEST')]: { mtimeMs: 3000, size: 2 },
    [save(FF, 'TIE-B')]: { mtimeMs: 2000, size: 3 },
    [save(FF, 'TIE-A')]: { mtimeMs: 2000, size: 4 },
  });
  const found = await findSaves(FF, { fs, path: W });
  assert.deepEqual(found.map((s) => s.account), ['NEWEST', 'TIE-A', 'TIE-B', 'OLD']);
});

test('accounts with no save, stray files and a folder named like the save are skipped', async () => {
  const fs = fakeFs(W, {
    [save(FF, 'KEEPER')]: { mtimeMs: 1000, size: 10 },
    [W.join(FF, 'WTF', 'Account', 'NOADDON', 'SavedVariables', 'Other.lua')]: { mtimeMs: 5000, size: 10 },
    [W.join(FF, 'WTF', 'Account', 'stray.txt')]: { mtimeMs: 6000, size: 10 },
  }, [W.join(FF, 'WTF', 'Account', 'EMPTY'), save(FF, 'ODD')]);
  assert.deepEqual((await findSaves(FF, { fs, path: W })).map((s) => s.account), ['KEEPER']);
});

test('a folder with no WTF\\Account gives no saves, not an error', async () => {
  const fs = fakeFs(W, {}, [W.join(FF, 'Interface', 'AddOns')]);
  assert.deepEqual(await findSaves(FF, { fs, path: W }), []);
  assert.deepEqual(await findSaves('E:\\Nowhere', { fs, path: W }), []);
});

test('a save that cannot be read is skipped, the rest still listed', async () => {
  const fs = fakeFs(W, { [save(FF, 'GOOD')]: { mtimeMs: 1000, size: 10 }, [save(FF, 'LOCKED')]: { mtimeMs: 9000, size: 10 } });
  const locked = new Proxy(fs, {
    get(target, name) {
      if (name !== 'stat') return target[name];
      return async (p) => {
        if (p === save(FF, 'LOCKED')) throw Object.assign(new Error('EACCES'), { code: 'EACCES' });
        return target.stat(p);
      };
    },
  });
  assert.deepEqual((await findSaves(FF, { fs: locked, path: W })).map((s) => s.account), ['GOOD']);
});

test('POSIX paths work the same (a Wine prefix, or the headless smoke on Linux)', async () => {
  const P = nodePath.posix;
  const folder = '/home/keeper/.wine/drive_c/Program Files (x86)/World of Warcraft/_forever_';
  const fs = fakeFs(P, { [save(folder, 'KEEPER', P)]: { mtimeMs: 1000, size: 10 } });
  assert.deepEqual(await findSaves(folder, { fs, path: P }), [
    { account: 'KEEPER', file: `${folder}/WTF/Account/KEEPER/SavedVariables/AzerothAquarium.lua`, mtimeMs: 1000, size: 10 },
  ]);
});

test('a failed account listing cannot establish whether the watched save is missing', async () => {
  const fs = { readdir: async () => { throw new Error('folder is busy'); } };
  assert.deepEqual(await scanSaves(FF, { fs, path: W }, save(FF, 'ACTIVE')), { saves: [], uncertain: true, refused: true });
});

test('a successful listing distinguishes a missing save from an unreadable one', async () => {
  const current = save(FF, 'ACTIVE');
  const files = { [save(FF, 'OTHER')]: { mtimeMs: 2000, size: 20 } };
  const base = fakeFs(W, files, [W.join(FF, 'WTF', 'Account', 'ACTIVE')]);
  const others = [{ account: 'OTHER', file: save(FF, 'OTHER'), mtimeMs: 2000, size: 20 }];
  assert.deepEqual(await scanSaves(FF, { fs: base, path: W }, current), { saves: others, uncertain: false, refused: false });
  const fs = {
    readdir: base.readdir,
    async stat(file) {
      if (file === current) throw Object.assign(new Error('busy'), { code: 'EACCES' });
      return base.stat(file);
    },
  };
  assert.deepEqual(await scanSaves(FF, { fs, path: W }, current), { saves: others, uncertain: true, refused: false });
  assert.deepEqual(await scanSaves(FF, { fs, path: W }, save(FF, 'OTHER')), { saves: others, uncertain: false, refused: false });
});

test('no save found is a refusal when a place could not be looked at, and none at all when nothing is there', async () => {
  const none = fakeFs(W, {}, [W.join(FF, 'WTF', 'Account', 'FIRST'), W.join(FF, 'WTF', 'Account', 'SECOND')]);
  assert.deepEqual(await scanSaves(FF, { fs: none, path: W }), { saves: [], uncertain: false, refused: false });
  assert.deepEqual(await scanSaves('E:\\Nowhere', { fs: none, path: W }), { saves: [], uncertain: true, refused: false });
  for (const [code, refused] of [['EACCES', true], ['EPERM', true], ['EIO', true], ['ENOTDIR', false], ['ENOENT', false]]) {
    const failing = async () => { throw Object.assign(new Error(code), { code }); };
    const second = async (file) => (file === save(FF, 'SECOND') ? failing() : none.stat(file));
    assert.equal((await scanSaves(FF, { fs: { readdir: none.readdir, stat: second }, path: W })).refused, refused, code);
    assert.equal((await scanSaves(FF, { fs: { readdir: failing, stat: none.stat }, path: W })).refused, refused, code);
  }
});
