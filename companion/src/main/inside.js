'use strict';
// Whether a path lies inside a folder: as written (isInside), or in a WoW folder where both really lead (wowFolderAround),
// which is what counts before anything is written. `path` is the platform's; on Windows it compares without case.
const nodePath = require('node:path');

// isInside(folder, target) -> true when target is the folder itself or anything under it. Pure.
function isInside(folder, target, path = nodePath) {
  const way = path.relative(folder, target);
  return way !== '..' && !way.startsWith(`..${path.sep}`) && !path.isAbsolute(way);
}

// Blizzard keeps each of its clients in a folder with such a name: _forever_, _retail_, _classic_era_, _ptr_ and so on [I]. The
// app stays out of all of them, for settings.json may name another folder, or be unreadable.
// TUNABLE: no document here lists every name. One too many only costs a player another choice of folder for the app.
const CLIENT = /^.*?[\\/]_(?:forever|retail|classic|anniversary|x?ptr\d*|beta|alpha)_[^\\/]*/is;

// clientFolder(place) -> the part of an absolute path up to the first such folder, or null when it runs through none. Pure.
const clientFolder = (place) => CLIENT.exec(place)?.[0] ?? null;

// Where a path really leads, links followed. The part that does not exist yet is taken as written.
function realPlace(target, files) {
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
    const entry = fs.lstatSync(target, { throwIfNoEntry: false });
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

// wowFolderAround(folders, target, files) -> the WoW folder that target lies in once links are followed on disk: one of Blizzard's
// client folders, or one of folders, which is one path or a list. null when it lies in none.
function wowFolderAround(folders, target, files) {
  const known = [folders].flat().map((folder) => ({ folder, place: realPlace(folder, files) }));
  const place = realPlace(target, files); // looked up last, because it can become a link to another folder meanwhile
  return clientFolder(place) ?? known.find((wow) => isInside(wow.place, place, files.path))?.folder ?? null;
}

module.exports = { isInside, clientFolder, wowFolderAround, realPlace };
