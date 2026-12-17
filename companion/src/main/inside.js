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
function realPlace(target, { fs, path }) {
  try {
    return fs.realpathSync.native(target);
  } catch {
    const up = path.dirname(target);
    return up === target ? target : path.join(realPlace(up, { fs, path }), path.basename(target));
  }
}

// leadsInside(folder, target, { fs, path }) -> the same, once both have been looked up on the disk.
const leadsInside = (folder, target, { fs, path }) => isInside(realPlace(folder, { fs, path }), realPlace(target, { fs, path }), path);

module.exports = { isInside, leadsInside };
