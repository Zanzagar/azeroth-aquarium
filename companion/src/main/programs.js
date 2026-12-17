'use strict';
// The one module that starts a process. It starts Windows' own tools only, each by its full path in System32 with a
// fixed name, never through a shell, and only on Windows: under WSL a Linux build could start them too.
//   tasklist.exe  whether WoW is running, from the process list alone (wow.js; companion-data-channel.md section 8.3).
const childProcess = require('node:child_process');
const { win32 } = require('node:path');

const TOOLS = new Set(['tasklist.exe']);
const LONGEST_MS = 15000;

// createRun({ env, platform }) -> run(file, args, options) -> a promise of { stdout }, rejected when the tool is not one
// of ours, cannot start, fails or takes too long.
function createRun({ execFile = childProcess.execFile, env = process.env, platform = process.platform } = {}) {
  const root = win32.isAbsolute(env.SystemRoot || '') ? env.SystemRoot : 'C:\\Windows';
  return async function run(file, args, options) {
    if (!TOOLS.has(file)) throw new Error(`${file} is not a program the companion starts`);
    if (platform !== 'win32') throw new Error(`${file} exists on Windows only`);
    return new Promise((resolve, reject) => {
      execFile(win32.join(root, 'System32', file), args, { timeout: LONGEST_MS, ...options },
        (err, stdout) => (err ? reject(err) : resolve({ stdout })));
    });
  };
}

module.exports = { createRun };
