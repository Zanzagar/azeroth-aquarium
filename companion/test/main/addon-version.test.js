'use strict';
// The installed addon's version (src/main/addon-version.js), from the ## Version line of its TOC. The release packager
// writes the tag there; an unpackaged copy keeps the packager's token and shows dev, as the addon itself does
// (AzerothAquarium/Core/Init.lua:5-8). Evidence: WSL-verified; the installed file is the owner's.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const nodePath = require('node:path');
const { versionOf, readAddonVersion } = require('../../src/main/addon-version.js');

const REPO_TOC = fs.readFileSync(nodePath.resolve(__dirname, '..', '..', '..', 'AzerothAquarium', 'AzerothAquarium.toc'), 'utf8');

test('a packaged TOC gives its tag', () => {
  for (const [line, version] of [['## Version: v0.1.0-beta1', 'v0.1.0-beta1'], ['## Version:1.2.3', '1.2.3'], ['##Version :  v2 \t', 'v2']]) {
    assert.equal(versionOf(`## Interface: 16001\r\n${line}\r\n## Author: Zanzagar\r\n\r\nCore\\Init.lua\r\n`), version, line);
  }
});

test('the addon\'s own TOC, not packaged, is dev', () => {
  assert.match(REPO_TOC, /^## Version: @project-version@$/m);
  assert.equal(versionOf(REPO_TOC), 'dev');
});

test('no version line, or an empty one, gives none', () => {
  for (const toc of ['', '## Interface: 16001\n', '## Version:\n## Author: x\n', '## X-Version: 3\n', 'Version: 3\n', '# Version: 3\n']) {
    assert.equal(versionOf(toc), null, JSON.stringify(toc));
  }
});

test('it reads the TOC in the WoW folder\'s AddOns, and gives none when the addon is not there', async () => {
  const asked = [];
  const wow = 'C:\\Program Files (x86)\\World of Warcraft\\_forever_';
  const readFile = async (file, encoding) => { asked.push([file, encoding]); return '## Version: v1.0.0\r\n'; };
  assert.equal(await readAddonVersion(wow, { fs: { readFile }, path: nodePath.win32 }), 'v1.0.0');
  assert.deepEqual(asked, [[`${wow}\\Interface\\AddOns\\AzerothAquarium\\AzerothAquarium.toc`, 'utf8']]);
  const gone = async () => { throw Object.assign(new Error('ENOENT'), { code: 'ENOENT' }); };
  assert.equal(await readAddonVersion(wow, { fs: { readFile: gone }, path: nodePath.win32 }), null);
});
