'use strict';
// Whether one path lies inside a folder (src/main/inside.js), as written or where it leads: the rule behind the refusal to
// write under the WoW folder, the page handler's 403 and the request filter. Evidence: WSL-verified, in both path flavours,
// and on real links here. Junctions are desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { isInside, clientFolder, wowFolderAround } = require('../../src/main/inside.js');

const { win32, posix } = path;

test('a folder holds itself and everything under it', () => {
  for (const child of ['/a/b', '/a/b/', '/a/b/c', '/a/b/c/d.lua', '/a/b/x/../c', '/a/b/..c', '/a/b/...']) {
    assert.equal(isInside('/a/b', child, posix), true, child);
  }
});

test('a sibling, a parent, a look-alike name and a way out are outside', () => {
  for (const child of ['/a', '/', '/a/c', '/a/bc', '/a/b-old/c', '/a/b/../c', '/a/b/../../etc']) {
    assert.equal(isInside('/a/b', child, posix), false, child);
  }
});

test('Windows paths compare without case, and another drive or share is outside', () => {
  const wow = 'C:\\Program Files (x86)\\World of Warcraft\\_forever_';
  assert.equal(isInside(wow, 'c:\\program files (X86)\\WORLD of Warcraft\\_Forever_\\WTF\\x.lua', win32), true);
  assert.equal(isInside(wow, 'C:/Program Files (x86)/World of Warcraft/_forever_/WTF', win32), true);
  assert.equal(isInside(wow, 'D:\\Program Files (x86)\\World of Warcraft\\_forever_\\WTF', win32), false);
  assert.equal(isInside(wow, '\\\\server\\share\\x', win32), false);
  assert.equal(isInside(wow, 'C:\\Users\\Keeper\\AppData\\Local\\AzerothAquarium', win32), false);
});

test('what counts is where both paths lead: through a link, and for a folder that does not exist yet', (t) => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'aaq-inside-'));
  t.after(() => fs.rmSync(root, { recursive: true, force: true }));
  const at = (...names) => path.join(root, ...names);
  fs.mkdirSync(at('wow', 'WTF'), { recursive: true });
  fs.mkdirSync(at('app'));
  fs.symlinkSync(at('wow'), at('app', 'link'));
  const around = (folders, target) => wowFolderAround(folders, target, { fs, path });
  assert.equal(around(at('wow'), at('app', 'link')), at('wow'));
  assert.equal(around(at('wow'), at('app', 'link', 'not', 'there', 'yet')), at('wow'));
  assert.equal(around(at('app', 'link'), at('wow', 'WTF')), at('app', 'link'), 'the folder may be the link');
  assert.equal(around(at('wow'), at('app')), null);
  assert.equal(around(at('wow'), at('app', 'nothing')), null);
  assert.equal(isInside(at('wow'), at('app', 'link')), false, 'as written it is not');
  // Of several WoW folders each one counts, whether it is there or not.
  assert.equal(around([at('gone'), at('wow')], at('app', 'link')), at('wow'));
  assert.equal(around([at('wow'), at('gone')], at('gone', 'app')), at('gone'));
  assert.equal(around([at('gone'), at('wow')], at('app')), null);
  // One of Blizzard's client folders counts too, by where the path leads, not by how it is written.
  fs.mkdirSync(at('_ptr_', 'Interface'), { recursive: true });
  fs.symlinkSync(at('_ptr_', 'Interface'), at('app', 'plain'));
  fs.symlinkSync(at('app'), at('_beta_'));
  assert.equal(around(at('wow'), at('app', 'plain', 'new')), at('_ptr_'));
  assert.equal(around([], at('_beta_')), null);
});

test('a path runs through one of Blizzard\'s client folders when a part of it begins with that name, in any case', () => {
  for (const [place, client] of [
    ['C:\\Program Files (x86)\\World of Warcraft\\_forever_', 'C:\\Program Files (x86)\\World of Warcraft\\_forever_'],
    ['D:\\WoW\\_Retail_\\Interface\\AddOns\\x', 'D:\\WoW\\_Retail_'],
    ['D:\\_classic_\\x', 'D:\\_classic_'],
    ['D:\\_classic_era_\\x', 'D:\\_classic_era_'],
    ['D:\\_classic_ptr_', 'D:\\_classic_ptr_'],
    ['D:\\_retail_ - Copy\\x', 'D:\\_retail_ - Copy'],
    ['D:\\_anniversary_\\x', 'D:\\_anniversary_'],
    ['D:\\_ptr_\\x', 'D:\\_ptr_'],
    ['D:\\_ptr2_\\x', 'D:\\_ptr2_'],
    ['D:\\_xptr_\\x', 'D:\\_xptr_'],
    ['D:\\_beta_\\x', 'D:\\_beta_'],
    ['\\\\server\\games\\_alpha_\\x', '\\\\server\\games\\_alpha_'],
    ['/mnt/games/_forever_/x', '/mnt/games/_forever_'],
    ['D:\\a\u2028b\\_retail_\\x', 'D:\\a\u2028b\\_retail_'], // Windows takes this line separator in a name
  ]) assert.equal(clientFolder(place), client, place);
  for (const place of ['C:\\Apps\\AzerothAquarium', 'C:\\World of Warcraft\\AzerothAquarium', 'C:\\forever\\x', 'C:\\_forever\\x', 'C:\\my_forever_\\x',
    'C:\\_forevermore_\\x', 'C:\\_ptrs_\\x', 'C:\\_build_\\x', 'C:\\__pycache__\\x', '/']) assert.equal(clientFolder(place), null, place);
});
