'use strict';
// The app:// protocol: the pages load the app's own page folder through it, and nothing else (asap-plan.md section 3.5,
// Hardening). The handler reads each file itself, so serving a page makes no request of its own.
const fsPromises = require('node:fs').promises;
const nodePath = require('node:path');
const { isInside } = require('./inside.js');

const HOST = 'aquarium';
const ORIGIN = `app://${HOST}`;

// Registered before "ready": a standard, secure scheme, so relative addresses, the CSP's 'self' and WASM all work.
const SCHEME = { scheme: 'app', privileges: { standard: true, secure: true, supportFetchAPI: true } };

// The kinds of file the pages use.
const TYPES = new Map([
  ['.html', 'text/html; charset=utf-8'],
  ['.js', 'text/javascript; charset=utf-8'],
  ['.css', 'text/css; charset=utf-8'],
  ['.wasm', 'application/wasm'],
]);

const REFUSED = { status: 403 };
const NOT_FOUND = { status: 404 };

// resolvePage(url, root) -> { status: 200, file, type }, { status: 403 } or { status: 404 }. The path is decoded first
// and then normalised: an encoded ../ passes through Chromium untouched. A colon or a NUL is refused, because Windows
// reads a drive or a file's alternate stream out of a colon.
function resolvePage(url, root, path = nodePath) {
  let address;
  let name;
  try {
    address = new URL(url);
    name = decodeURIComponent(address.pathname);
  } catch {
    return REFUSED;
  }
  if (address.protocol !== 'app:' || address.host !== HOST || /[:\0]/.test(name)) return REFUSED;
  const file = path.join(root, name);
  if (!isInside(root, file, path)) return REFUSED;
  const type = TYPES.get(path.extname(file));
  return type ? { status: 200, file, type } : NOT_FOUND;
}

// createPageHandler({ root }) -> the function Electron's protocol.handle calls with each request.
function createPageHandler({ root, readFile = fsPromises.readFile, path = nodePath }) {
  const empty = (status) => new Response(null, { status });
  return async (request) => {
    if (request.method !== 'GET') return empty(405);
    const page = resolvePage(request.url, root, path);
    if (page.status !== 200) return empty(page.status);
    try {
      return new Response(await readFile(page.file), {
        headers: { 'content-type': page.type, 'x-content-type-options': 'nosniff' },
      });
    } catch {
      return empty(404);
    }
  };
}

module.exports = { HOST, ORIGIN, SCHEME, resolvePage, createPageHandler };
