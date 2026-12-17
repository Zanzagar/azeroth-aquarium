'use strict';
// Where the save is: every WTF/Account/<account>/SavedVariables/AzerothAquarium.lua under the WoW Forever folder,
// newest first, for the status panel's account picker (asap-plan.md section 3.1; companion-data-channel.md section
// 8.3). It only lists folders and reads file times: it never opens, writes or creates anything there. fs and path are
// injected (fs.promises and the platform's path by default), so tests run in memory and in either path flavour.
const fsPromises = require('node:fs').promises;
const nodePath = require('node:path');

// The client's install on the owner's PC (AGENTS.md "Running things"; fixtures/captures/README.md).
const DEFAULT_WOW_FOLDER = 'C:\\Program Files (x86)\\World of Warcraft\\_forever_';

// The folder to search: the saved override when there is one, else the default.
function wowFolder(override) {
  return typeof override === 'string' && override.trim() !== '' ? override : DEFAULT_WOW_FOLDER;
}

const accountsFolder = (folder, path) => path.join(folder, 'WTF', 'Account');

// saveFile(folder, account) -> where that account's save is, or will be.
function saveFile(folder, account, { path = nodePath } = {}) {
  return path.join(accountsFolder(folder, path), account, 'SavedVariables', 'AzerothAquarium.lua');
}

// findSaves(folder, { fs, path }) -> [{ account, file, mtimeMs, size }], newest first, ties by account name. A
// missing folder gives []; an account whose save cannot be read is left out.
async function findSaves(folder, { fs = fsPromises, path = nodePath } = {}) {
  let names;
  try {
    names = await fs.readdir(accountsFolder(folder, path));
  } catch {
    return [];
  }
  const found = [];
  for (const account of names) {
    const file = saveFile(folder, account, { path });
    try {
      const st = await fs.stat(file);
      if (st.isFile()) found.push({ account, file, mtimeMs: st.mtimeMs, size: st.size });
    } catch {
      // Not there, or not readable: not a candidate.
    }
  }
  return found.sort((a, b) => b.mtimeMs - a.mtimeMs || (a.account < b.account ? -1 : a.account > b.account ? 1 : 0));
}

module.exports = { DEFAULT_WOW_FOLDER, wowFolder, saveFile, findSaves };
