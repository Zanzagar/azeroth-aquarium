'use strict';
// Where the companion keeps its own files: %LOCALAPPDATA%\AzerothAquarium, beside the app and never in the WoW folder
// (asap-plan.md section 3.2). store.js writes there. Pure.
const nodePath = require('node:path');

const FOLDER = 'AzerothAquarium';

// dataDir({ env, fallback }) -> the companion's folder. fallback() gives Electron's application data folder, for a system
// with no LOCALAPPDATA (Linux).
function dataDir({ env, fallback, path = nodePath }) {
  const local = env.LOCALAPPDATA;
  return path.join(typeof local === 'string' && path.isAbsolute(local) ? local : fallback(), FOLDER);
}

module.exports = { dataDir };
