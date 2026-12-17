'use strict';
// The request filter: the shell asks it about every request a page makes and cancels the rest (asap-plan.md section
// 3.5, Hardening). Allowed: our own app:// host, and files inside the app's own folder. Nothing remote ever passes.
// Chromium's own background requests do not come this way; shell.js shuts those off separately.
const nodePath = require('node:path');
const { fileURLToPath } = require('node:url');
const { HOST } = require('./app-protocol.js');
const { isInside } = require('./inside.js');

// allowsRequest(url, { root }) -> true or false; root is the app's folder (its app.asar).
function allowsRequest(url, { root, path = nodePath }) {
  let address;
  let file;
  try {
    address = new URL(url);
    if (address.protocol === 'app:') return address.host === HOST;
    if (address.protocol !== 'file:') return false;
    file = fileURLToPath(address, { windows: path.sep === '\\' });
  } catch {
    return false;
  }
  return isInside(root, file, path);
}

module.exports = { allowsRequest };
