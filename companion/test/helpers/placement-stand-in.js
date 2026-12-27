'use strict';
// A stand-in for the Windows helper (native/placement.h) on the files of a test: a real folder or memory-fs. It keeps the
// helper's contract: place(verb, scr, ...marks) checks the same numbers, nine or fifteen, never replaces a file, and answers in the same
// words. test/native/place.js tests the helper's own code, on a simulated NTFS.
//
// denied: one of the files is read-only. away: the older file is busy, as when it runs. unlinkable, unreadable, stuck: the
// program's file cannot get the .scr name, be read there, or lose it again. lost: the older file cannot be put back. kept: it
// cannot be deleted. at(step): called before 'move', 'link', 'look' and 'drop'. lock: a folder in which a call marks the older
// file as held. Whoever asks meanwhile, from this process or another, is refused as Windows would (busyWhileHeld).
const nodeFs = require('node:fs');
const nodePath = require('node:path');

const marksOf = (file) => [file.dev, BigInt.asUintN(64, file.ino), file.birthtimeNs, file.size, file.mtimeNs, file.ctimeNs];

function standIn({ fs, path = nodePath, away = () => false, denied = false, unlinkable = false, unreadable = false, stuck = false, lost = false, kept = false, lock = null, at = () => {} }) {
  const read = (name) => fs.lstatSync(name, { bigint: true, throwIfNoEntry: false });
  const fits = (name, marks) => {
    const file = read(name);
    return Boolean(file) && marks.every((mark, i) => mark === marksOf(file)[i]);
  };
  // An empty name only. A link fails on one that is taken.
  const move = (from, to) => { fs.linkSync(from, to); fs.unlinkSync(from); };

  return function place(verb, scr, ...marks) {
    const replaces = verb === 'replace';
    if (!['check', 'make', 'replace'].includes(verb) || typeof scr !== 'string' || marks.length !== (replaces ? 15 : 9) ||
        marks.some((mark) => typeof mark !== 'bigint' || mark < 0n)) return 'unchanged';
    const folder = path.dirname(scr);
    const exe = path.join(folder, 'AzerothAquarium.exe');
    const previous = `${scr}.previous`;
    if (!fits(folder, marks.slice(0, 3))) return 'unchanged';
    if (verb === 'check') return !fits(scr, marks.slice(3)) ? 'unchanged' : unreadable ? 'denied' : 'done';
    if (!fits(exe, marks.slice(3, 9))) return 'unchanged';
    if (denied) return 'denied';
    if (replaces && !read(scr)) return 'unchanged';
    if (replaces && away()) return 'busy';
    const held = replaces && lock && nodePath.join(lock, `held-${marks[10]}`);
    try {
      if (held) nodeFs.writeFileSync(held, '', { flag: 'wx' });
    } catch {
      return 'busy';
    }
    try {
      if (replaces) {
        if (!fits(scr, marks.slice(9)) || read(previous)) return 'unchanged';
        at('move');
        move(scr, previous);
      }
      at('link');
      let linked = false;
      if (!unlinkable) {
        try {
          fs.linkSync(exe, scr);
          linked = true;
        } catch { /* The name is taken. */ }
      }
      at('look');
      const ours = () => read(scr)?.ino === read(exe).ino;
      if (!unreadable && ours()) {
        if (!replaces) return 'done';
        at('drop');
        if (kept) return 'kept';
        fs.unlinkSync(previous);
        return 'done';
      }
      if (!replaces) return linked ? 'backup' : unlinkable ? 'denied' : 'unchanged'; // a first link stays
      if (linked && !stuck && ours()) fs.unlinkSync(scr);
      if (lost) return 'backup';
      try {
        move(previous, scr);
      } catch {
        return 'backup';
      }
      return 'restored';
    } finally {
      if (held) nodeFs.unlinkSync(held);
    }
  };
}

// An fs on which nobody can open the kept older file for writing while a call holds it.
function busyWhileHeld(fs, lock) {
  const disk = Object.create(fs);
  disk.openSync = (name, ...how) => {
    if (name.endsWith('.previous') && nodeFs.readdirSync(lock).some((entry) => entry.startsWith('held-'))) throw Object.assign(new Error('EBUSY'), { code: 'EBUSY' });
    return fs.openSync(name, ...how);
  };
  return disk;
}

module.exports = { standIn, busyWhileHeld };
