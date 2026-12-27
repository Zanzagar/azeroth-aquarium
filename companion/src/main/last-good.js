'use strict';
// last-good.json's text: the last good snapshot and the account it came from (asap-plan.md section 3.2). The viewer shows
// it until the save has been read, and the screensaver falls back to it. store.js reads and writes the file.
const { v1ShapeProblem } = require('../shared/aaq1.js');
const { LAST_GOOD } = require('./store.js');

const VERSION = 1;
// TUNABLE: a program that looks through a file of a few kilobytes, such as a virus scanner, is done with it in a moment. The tank waits for
// it, so all tries together take less than a third of a second.
const TRIES = 4;
const WAIT_MS = 100;

const formatCopy = ({ account, payload }) => `${JSON.stringify({ v: VERSION, account, payload })}\n`;

// parseCopy(text) -> { account, payload }, or null when the text is missing, damaged or holds no AAQ 1 payload.
function parseCopy(text) {
  let file;
  try {
    file = JSON.parse(text);
  } catch {
    return null;
  }
  if (file === null || file.v !== VERSION || typeof file.account !== 'string' || v1ShapeProblem(file.payload)) return null;
  return { account: file.account, payload: file.payload };
}

// readCopy({ store, timers, warn }) -> a promise of the copy in the file, or null. A file that is there and cannot be read is tried
// again a few times, for without it an older save would pass for the latest.
async function readCopy({ store, timers, warn }) {
  for (let tries = 1; ; tries += 1) {
    try {
      return parseCopy(store.read(LAST_GOOD));
    } catch (err) {
      if (tries === TRIES) {
        warn(`${LAST_GOOD} could not be read: ${err.message}`);
        return null;
      }
    }
    await new Promise((resolve) => { timers.setTimeout(resolve, WAIT_MS); });
  }
}

module.exports = { parseCopy, formatCopy, readCopy };
