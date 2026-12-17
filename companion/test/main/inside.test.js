'use strict';
// Whether one path lies inside a folder (src/main/inside.js), as written or where it leads: the rule behind the refusal to
// write under the WoW folder, the page handler's 403 and the request filter. Evidence: WSL-verified, in both path flavours,
// and on real links here. Junctions are desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { isInside, leadsInside } = require('../../src/main/inside.js');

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
  const leads = (folder, target) => leadsInside(folder, target, { fs, path });
  assert.equal(leads(at('wow'), at('app', 'link')), true);
  assert.equal(leads(at('wow'), at('app', 'link', 'not', 'there', 'yet')), true);
  assert.equal(leads(at('app', 'link'), at('wow', 'WTF')), true, 'the folder may be the link');
  assert.equal(leads(at('wow'), at('app')), false);
  assert.equal(leads(at('wow'), at('app', 'nothing')), false);
  assert.equal(isInside(at('wow'), at('app', 'link')), false, 'as written it is not');
});
