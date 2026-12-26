'use strict';
// The version of the addon installed in the WoW folder, for the status panel: the ## Version line of its TOC (asap-plan.md
// section 3.1). It reads that one small text file and nothing else there. The release packager replaces the line's token
// with the tag; a copy that still holds the token is a development build, as AzerothAquarium/Core/Init.lua:5-8 reads it.
const fsPromises = require('node:fs').promises;
const nodePath = require('node:path');

// versionOf(toc) -> the version, 'dev' for an unpackaged TOC, or null when the TOC names none.
function versionOf(toc) {
  const line = /^##[ \t]*Version[ \t]*:[ \t]*([^\r\n]*)/m.exec(toc);
  const version = line ? line[1].trim() : '';
  if (version === '') return null;
  return version.startsWith('@') ? 'dev' : version;
}

// readAddonVersion(wowFolder) -> a promise of versionOf's answer, null when the addon is not installed there.
async function readAddonVersion(wowFolder, { fs = fsPromises, path = nodePath } = {}) {
  try {
    return versionOf(await fs.readFile(path.join(wowFolder, 'Interface', 'AddOns', 'AzerothAquarium', 'AzerothAquarium.toc'), 'utf8'));
  } catch {
    return null;
  }
}

module.exports = { versionOf, readAddonVersion };
