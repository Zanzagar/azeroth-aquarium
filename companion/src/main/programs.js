'use strict';
// The one module that starts a process. It starts Windows' own tools only, each by its full path in System32 with a
// fixed name, never through a shell, and only on Windows: under WSL a Linux build could start them too.
//   tasklist.exe  whether WoW is running, from the process list alone (wow.js; companion-data-channel.md section 8.3).
//   rundll32.exe  opens Windows' own screensaver dialog (install.js; screensaver-tech.md section 2.1).
//   reg.exe       reads which screensaver Windows uses (selection.js).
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
  function pathOf(file, args, options) {
    if (!TOOLS.has(file)) throw new Error(`${file} is not a program the companion starts`);
    if (platform !== 'win32') throw new Error(`${file} exists on Windows only`);
    if (file === 'reg.exe' && (!Array.isArray(args) || args[0] !== 'query' || options?.shell)) {
      throw new Error('Spyglass only uses reg.exe to query Windows directly');
    }
    return win32.join(root, 'System32', file);
  }
  return {
    run: (file, args, options) => new Promise((resolve, reject) => {
      const config = { timeout: LONGEST_MS, ...options };
      // Keep the original registry bytes for selection.js. The console encoding is unknown.
      if (file === 'reg.exe') config.encoding = 'buffer';
      execFile(pathOf(file, args, config), args, config, (err, stdout, stderr) => {
        if (err) return reject(err);
        if (file === 'reg.exe' && stderr?.length) return reject(new Error('Unexpected registry diagnostic'));
        resolve({ stdout });
      });
    }),
    start: (file, args, options) => new Promise((resolve, reject) => {
      const config = { ...options, detached: true, stdio: 'ignore' };
      const program = spawn(pathOf(file, args, config), args, config);
      program.once('error', reject);
      program.once('spawn', resolve);
    }),
  };
}

module.exports = { createPrograms };
