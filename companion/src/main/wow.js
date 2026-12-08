'use strict';
// Whether WoW is running, for the status panel, from the process list alone: never by opening the process or reading
// its memory (companion-data-channel.md sections 8.3 and 8.5). Forever's client is Wow.exe in _forever_. Curator's app
// polls tasklist /FO CSV /NH for the same purpose (curator-standalone-client.md section 6). Pure apart from the
// injected execFile, which the shell passes (a promisified child_process.execFile); this module starts nothing itself.

// tasklist's arguments: CSV rows, no header, only images named Wow.exe (the filter matches in any case).
const TASKLIST = { file: 'tasklist.exe', args: ['/FO', 'CSV', '/NH', '/FI', 'IMAGENAME eq Wow.exe'] };

// parseTasklist(stdout) -> true when a row's image name (its first quoted field) is Wow.exe, in any case. Only a row
// counts: the "no tasks" message is in the system's language, and the memory column holds the locale's separators.
function parseTasklist(stdout) {
  return String(stdout).split(/\r?\n/).some((line) => {
    const image = /^"([^"]*)"/.exec(line.trim());
    return image !== null && image[1].toLowerCase() === 'wow.exe';
  });
}

// wowRunning(execFile) -> true, false, or null when tasklist could not run (so the panel says "unknown").
async function wowRunning(execFile) {
  try {
    const { stdout } = await execFile(TASKLIST.file, TASKLIST.args, { windowsHide: true });
    return parseTasklist(stdout);
  } catch {
    return null;
  }
}

module.exports = { TASKLIST, parseTasklist, wowRunning };
