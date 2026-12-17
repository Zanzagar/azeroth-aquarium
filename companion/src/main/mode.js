'use strict';
// The launch mode, chosen from the running file's own extension and arguments (asap-plan.md sections 3.1 and 3.5;
// screensaver-tech.md section 2.1). Pure: the caller passes process.execPath and the arguments.
const path = require('node:path');

// A screensaver argument: one letter after / (or -, as older Windows NT had it), perhaps with a window handle after a colon.
const ARGUMENT = /^[/-][a-z](?::|$)/i;
const DECIMAL = /^\d+$/;
// /p:N and /c:N, already lower-cased. A window handle is "an unsigned decimal number" (screensaver-tech.md 2.1).
const WITH_HANDLE = /^\/([pc]):(\d+)$/;

const settings = (hwnd) => ({ mode: 'settings', hwnd, showStatus: true });

// modeOf(execPath, argv) -> { mode, hwnd, showStatus }
//   execPath: the running binary (process.execPath), a Windows or a POSIX path.
//   argv: the arguments after the executable; in the packaged app, process.argv.slice(1).
//   mode: 'viewer' for the .exe (and any other extension). For the .scr: 'screensaver' for /s; 'preview' for /p N or /p:N;
//     'settings' for /c, /c:N, no argument, or anything unknown. Arguments match in any case.
//   hwnd: the decimal window handle of /p N, /p:N or /c:N, kept as written; otherwise null.
//   showStatus: open the status panel (settings mode, or the viewer started with --status).
function modeOf(execPath, argv) {
  if (path.win32.extname(execPath).toLowerCase() !== '.scr') {
    return { mode: 'viewer', hwnd: null, showStatus: argv.some((a) => a.toLowerCase() === '--status') };
  }
  // What stands before the argument counts for nothing: a Chromium-style --switch, or the rest of this file's own path.
  // Its name has a space, and Windows may start it without quotes [I] (ReactOS's winlogon does: "%s /s"). Windows would
  // use an 8.3 name there (wischik.com/scr/howtoscr.html), but a hard link has none (MS-FSA, FileLinkInformation).
  const at = argv.findIndex((a) => ARGUMENT.test(a));
  if (at < 0) return settings(null);
  const [flag, next] = [argv[at].toLowerCase().replace('-', '/'), argv[at + 1]];
  if (flag === '/s') return { mode: 'screensaver', hwnd: null, showStatus: false };
  if (flag === '/p' && DECIMAL.test(next)) return { mode: 'preview', hwnd: next, showStatus: false };
  const handle = WITH_HANDLE.exec(flag);
  if (handle && handle[1] === 'p') return { mode: 'preview', hwnd: handle[2], showStatus: false };
  if (handle && handle[1] === 'c') return settings(handle[2]);
  return settings(null);
}

module.exports = { modeOf };
