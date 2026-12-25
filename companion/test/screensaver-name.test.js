'use strict';
// The screensaver's file name has no space (src/main/install.js says why). The installer, the Windows helper, the words in
// Status and both guides each spell it out, so this reads them all. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const COMPANION = path.resolve(__dirname, '..');
// Any spelling of our name before .scr, also across a line's end.
const NAMES = /Azeroth[\s"'`+/*_-]*Aquarium\.scr/gi;

test('everything that ships, builds or explains the screensaver gives its file one and the same name, without a space', () => {
  const folders = ['src', 'native', 'scripts'].flatMap((folder) => fs.readdirSync(path.join(COMPANION, folder), { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile()).map((entry) => path.relative(COMPANION, path.join(entry.parentPath, entry.name))));
  const naming = [];
  for (const file of [...folders, 'README.md', 'README-FIRST.txt']) {
    const names = fs.readFileSync(path.join(COMPANION, file), 'utf8').match(NAMES) ?? [];
    if (names.length > 0) naming.push(file);
    assert.deepEqual(names.filter((name) => name !== 'AzerothAquarium.scr'), [], file);
  }
  assert.deepEqual(naming.toSorted(), ['README-FIRST.txt', 'README.md', 'native/placement.h', 'src/main/install.js', 'src/renderer/status-text.js']);
});
