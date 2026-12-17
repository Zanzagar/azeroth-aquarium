'use strict';
// Whether one path lies inside a folder (src/main/inside.js): the rule behind the store's refusal to write under the WoW
// folder, the page handler's 403 and the request filter. Evidence: WSL-verified, in both path flavours.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32, posix } = require('node:path');
const { isInside } = require('../../src/main/inside.js');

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
