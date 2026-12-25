'use strict';
// One way in which Windows opens files differently. Measured on 2026-12-25 with Node v24.22.1 for Windows (libuv 1.52.1) on
// files of a temporary folder: number flags with O_TRUNC and without O_CREAT give EINVAL, to write or to read and write, and
// whether the file is there or not. With O_CREAT the file is emptied, or made. 'r+' opens it as it is, or gives ENOENT.
// Why: libuv asks for TRUNCATE_EXISTING with FILE_GENERIC_WRITE (src/win/fs.c, fs__open). For that CreateFileW wants the
// GENERIC_WRITE bit itself (CreateFileW, dwCreationDisposition).
const { O_CREAT, O_TRUNC } = require('node:fs').constants;

function refuseFlags(flags, name) {
  if (typeof flags === 'number' && flags & O_TRUNC && !(flags & O_CREAT)) {
    throw Object.assign(new Error(`EINVAL: invalid argument, open '${name}'`), { code: 'EINVAL' });
  }
}

// The same fs, with that rule.
function withWindowsOpen(fs) {
  const api = Object.create(fs);
  api.openSync = (name, flags, ...rest) => { refuseFlags(flags, name); return fs.openSync(name, flags, ...rest); };
  api.writeFileSync = (name, text, options) => { if (typeof name === 'string') refuseFlags(options?.flag, name); return fs.writeFileSync(name, text, options); };
  return api;
}

module.exports = { refuseFlags, withWindowsOpen };
