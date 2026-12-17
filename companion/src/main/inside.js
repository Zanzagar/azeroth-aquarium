'use strict';
// Whether a path lies inside a folder. Pure: it compares the normalised paths only, so a caller that must see through
// links resolves them first (store.js). `path` is the platform's; on Windows it compares without case.
const nodePath = require('node:path');

// isInside(folder, target) -> true when target is the folder itself or anything under it.
function isInside(folder, target, path = nodePath) {
  const way = path.relative(folder, target);
  return way !== '..' && !way.startsWith(`..${path.sep}`) && !path.isAbsolute(way);
}

module.exports = { isInside };
