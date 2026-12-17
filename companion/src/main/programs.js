'use strict';
// The one module that starts a process. It starts Windows' own tools only, each by its full path in System32 with a
// fixed name, never through a shell, and only on Windows: under WSL a Linux build could start them too.
//   tasklist.exe  whether WoW is running, from the process list alone (wow.js; companion-data-channel.md section 8.3).
//   rundll32.exe  opens Windows' own screensaver dialog (install.js; screensaver-tech.md section 2.1).
//   reg.exe       reads which screensaver Windows uses, and clears that when it is ours (install.js).
const childProcess = require('node:child_process');
const { win32 } = require('node:path');

const TOOLS = new Set(['tasklist.exe', 'rundll32.exe', 'reg.exe']);
const LONGEST_MS = 15000;

// createPrograms({ env, platform }) -> { run, start }. Both reject when the tool is not one of ours or cannot start.
//   run(file, args, options)   -> a promise of { stdout }, once the tool has ended. It may take 15 s, and must not fail.
//   start(file, args, options) -> a promise that it has started. It then lives on by itself: Windows ends whatever else
//     the companion started together with the companion (libuv 1.52.1, src/win/process.c, its job object).
function createPrograms({ execFile = childProcess.execFile, spawn = childProcess.spawn, env = process.env, platform = process.platform } = {}) {
  const root = win32.isAbsolute(env.SystemRoot || '') ? env.SystemRoot : 'C:\\Windows';
  function pathOf(file) {
    if (!TOOLS.has(file)) throw new Error(`${file} is not a program the companion starts`);
    if (platform !== 'win32') throw new Error(`${file} exists on Windows only`);
    return win32.join(root, 'System32', file);
  }
  return {
    run: (file, args, options) => new Promise((resolve, reject) => {
      execFile(pathOf(file), args, { timeout: LONGEST_MS, ...options }, (err, stdout) => (err ? reject(err) : resolve({ stdout })));
    }),
    start: (file, args, options) => new Promise((resolve, reject) => {
      const program = spawn(pathOf(file), args, { ...options, detached: true, stdio: 'ignore' });
      program.once('error', reject);
      program.once('spawn', resolve);
    }),
  };
}

module.exports = { createPrograms };
