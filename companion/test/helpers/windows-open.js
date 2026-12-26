'use strict';
// Two ways in which Windows opens files differently. Measured on 2026-12-25 with Node v24.22.1 for Windows (libuv 1.52.1) on
// files of a temporary folder.
// 1. Number flags with O_TRUNC and without O_CREAT give EINVAL, to write or to read and write, and whether the file is there
// or not. With O_CREAT the file is emptied, or made. 'r+' opens it as it is, or gives ENOENT.
// Why: libuv asks for TRUNCATE_EXISTING with FILE_GENERIC_WRITE (src/win/fs.c, fs__open). For that CreateFileW wants the
// GENERIC_WRITE bit itself (CreateFileW, dwCreationDisposition).
// 2. A file opened with UV_FS_O_EXLOCK is open to nobody else, and nobody opens it that way while anybody, the same program
// included, has it open, if only to read: EBUSY. lstat still sees it. A folder opens like a file there
// (docs/design/owner-forks.md#decided-spyglass-lock-2026-12-25). Linux ignores the flag.
const { O_CREAT, O_TRUNC } = require('node:fs').constants;

const ALONE = 0x10000000; // UV_FS_O_EXLOCK (uv/win.h)

function refuseFlags(flags, name) {
  if (typeof flags === 'number' && flags & O_TRUNC && !(flags & O_CREAT)) {
    throw Object.assign(new Error(`EINVAL: invalid argument, open '${name}'`), { code: 'EINVAL' });
  }
}

// opens: what is open now, each { file, alone }. file is whatever stands for one file there.
function refuseSharing(opens, file, alone, name) {
  for (const open of opens) {
    if (open.file === file && (alone || open.alone)) throw Object.assign(new Error(`EBUSY: resource busy or locked, open '${name}'`), { code: 'EBUSY' });
  }
}

// The same fs, with those rules. Two copies of the app that share a file share this fs too.
function withWindowsOpen(fs) {
  const api = Object.create(fs);
  const opens = new Map(); // by descriptor
  const numberOf = (entry) => entry && `${entry.dev} ${entry.ino}`;
  const look = (name, alone) => refuseSharing(opens.values(), numberOf(fs.statSync(name, { bigint: true, throwIfNoEntry: false })), alone, name);
  api.openSync = (name, flags, ...rest) => {
    refuseFlags(flags, name);
    const alone = Boolean(flags & ALONE);
    look(name, alone);
    const fd = fs.openSync(name, alone && fs.statSync(name, { throwIfNoEntry: false })?.isDirectory() ? 'r' : flags, ...rest);
    opens.set(fd, { file: numberOf(fs.fstatSync(fd, { bigint: true })), alone });
    return fd;
  };
  api.closeSync = (fd) => { fs.closeSync(fd); opens.delete(fd); };
  api.readFileSync = (name, ...rest) => { if (typeof name === 'string') look(name, false); return fs.readFileSync(name, ...rest); };
  api.writeFileSync = (name, text, options) => {
    if (typeof name === 'string') { refuseFlags(options?.flag, name); look(name, false); }
    return fs.writeFileSync(name, text, options);
  };
  return api;
}

module.exports = { ALONE, refuseFlags, refuseSharing, withWindowsOpen };
