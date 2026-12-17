'use strict';
// last-good.json's text: the last good snapshot and the account it came from (asap-plan.md section 3.2). The viewer shows
// it until the save has been read, and the screensaver falls back to it. Pure; store.js reads and writes the file.
const { v1ShapeProblem } = require('../shared/aaq1.js');

const VERSION = 1;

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

module.exports = { parseCopy, formatCopy };
