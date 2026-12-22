'use strict';
// Whether a path lies inside a folder: as written (isInside), or where both really lead (leadsInside), which is what
// counts before anything is written. `path` is the platform's; on Windows it compares without case.
const nodePath = require('node:path');

// isInside(folder, target) -> true when target is the folder itself or anything under it. Pure.
function isInside(folder, target, path = nodePath) {
  const way = path.relative(folder, target);
  return way !== '..' && !way.startsWith(`..${path.sep}`) && !path.isAbsolute(way);
}

// Where a path really leads, links followed. The part that does not exist yet is taken as written.
// A caller can supply a stricter entry inspection for the final component only.
function realPlace(target, files, inspectEntry) {
  const { fs, path } = files;
  try {
    return fs.realpathSync.native(target);
  } catch (error) {
    // An unreadable path or an existing link with a missing target
    // cannot be projected from its parent. Check the entry itself.
    if (error.code !== 'ENOENT') throw error;
    // A trailing separator makes even lstat follow the last link.
    const root = path.parse(target).root;
    while (target.length > root.length && (target.endsWith(path.sep) || target.endsWith('/'))) target = target.slice(0, -1);
    const entry = inspectEntry ? inspectEntry(target) : fs.lstatSync(target, { throwIfNoEntry: false });
    if (entry) {
      if (!entry.isDirectory()) throw error;
      // Another copy may have just made this folder. Require a
      // successful lookup before using it, even if it disappears again.
      try {
        return fs.realpathSync.native(target);
      } catch (retry) {
        if (retry.code === 'ENOENT') throw new Error(`Folder changed during lookup, possibly in another copy: ${target}`, { cause: retry });
        throw retry;
      }
    }
    const up = path.dirname(target);
    return up === target ? target : path.join(realPlace(up, files), path.basename(target));
  }
}

// Compare both locations after following links on disk.
const leadsInside = (folder, target, files) => isInside(realPlace(folder, files), realPlace(target, files), files.path);

module.exports = { isInside, leadsInside, realPlace };
