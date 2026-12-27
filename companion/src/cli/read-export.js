#!/usr/bin/env node
'use strict';
// read-export: decode the export line of an Azeroth Aquarium SavedVariables file, for example a capture pulled for
// P36: node companion/src/cli/read-export.js <SavedVariables file>
// It reads the file once and never executes, requires or evaluates it. It prints "status:" and "version:", then the
// payload as JSON when the status is ok, or "reason:" otherwise. Exit status: 0 ok, 1 any other status, 2 a usage or
// read error.
const fs = require('node:fs');
const { decode } = require('../shared/aaq1.js');

const USAGE = 'usage: node companion/src/cli/read-export.js <SavedVariables file>\n';

function main(argv, { readFile = fs.readFileSync, out = process.stdout, err = process.stderr } = {}) {
  if (argv.length !== 1) {
    err.write(USAGE);
    return 2;
  }
  let bytes;
  try {
    bytes = readFile(argv[0]);
  } catch (e) {
    err.write(`cannot read ${argv[0]}: ${e.message}\n`);
    return 2;
  }
  const r = decode(bytes);
  out.write(`status: ${r.status}\nversion: ${r.version === null ? 'none' : r.version}\n`);
  if (r.status === 'ok') {
    out.write(`payload:\n${JSON.stringify(r.payload, null, 2)}\n`);
    return 0;
  }
  out.write(`reason: ${r.reason}\n`);
  return 1;
}

if (require.main === module) process.exitCode = main(process.argv.slice(2));

module.exports = { main };
