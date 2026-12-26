'use strict';
// Where the companion keeps its own files (src/main/dirs.js): %LOCALAPPDATA%\AzerothAquarium (asap-plan.md section 3.2).
// Evidence: WSL-verified; the real folder is desktop-verified only.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32, posix } = require('node:path');
const { dataDir } = require('../../src/main/dirs.js');

const LOCAL = 'C:\\Users\\Keeper\\AppData\\Local';

test('the companion\'s folder is %LOCALAPPDATA%\\AzerothAquarium', () => {
  const fallback = () => assert.fail('asked Electron for a folder it did not need');
  assert.equal(dataDir({ env: { LOCALAPPDATA: LOCAL }, fallback, path: win32 }), `${LOCAL}\\AzerothAquarium`);
});

test('without a usable LOCALAPPDATA it goes to Electron\'s own application data folder', () => {
  for (const env of [{}, { LOCALAPPDATA: '' }, { LOCALAPPDATA: 'AppData\\Local' }]) {
    assert.equal(dataDir({ env, fallback: () => 'C:\\Users\\Keeper\\AppData\\Roaming', path: win32 }), 'C:\\Users\\Keeper\\AppData\\Roaming\\AzerothAquarium');
  }
  assert.equal(dataDir({ env: {}, fallback: () => '/home/keeper/.config', path: posix }), '/home/keeper/.config/AzerothAquarium');
});
