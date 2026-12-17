'use strict';
// The app:// protocol (src/main/app-protocol.js): the pages' only source of files is the app's own page folder, and a
// path that leads out of it answers 403 (asap-plan.md section 3.5, Hardening). Chromium normalises plain ../ itself, but
// encoded dots and slashes reach the handler as sent: a real headless Electron 45.6.1 passed /%2e%2e%2fmain.js and
// /..%5cmain.js through unchanged. Evidence: WSL-verified.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32, posix } = require('node:path');
const { ORIGIN, resolvePage, createPageHandler } = require('../../src/main/app-protocol.js');

const ROOTS = [[posix, '/opt/aquarium/resources/app.asar/page'], [win32, 'C:\\Apps\\AzerothAquarium\\resources\\app.asar\\page']];

test('the pages\' own files resolve inside the page folder, each with its type', () => {
  for (const [path, root] of ROOTS) {
    for (const [name, type] of [['index.html', 'text/html; charset=utf-8'], ['tank.js', 'text/javascript; charset=utf-8'],
      ['tank.css', 'text/css; charset=utf-8'], ['liblua5.1.wasm', 'application/wasm']]) {
      assert.deepEqual(resolvePage(`app://aquarium/${name}`, root, path), { status: 200, file: path.join(root, name), type }, name);
    }
    assert.equal(resolvePage('app://aquarium/index.html?night=1&water=1#top', root, path).file, path.join(root, 'index.html'));
  }
  assert.equal(ORIGIN, 'app://aquarium');
});

test('a path out of the page folder answers 403, however it is spelled', () => {
  for (const [path, root] of ROOTS) {
    for (const way of ['%2e%2e%2fmain.js', '%2e%2e/%2e%2e%2f%2e%2e%2fetc%2fpasswd', 'x%2f..%2f..%2fpackage.json', '..%2fpage-old%2findex.html',
      '%2e%2e%2f%2e%2e%2fapp.asar%2fpackage.json', '%2E%2E%2Fmain.js']) {
      assert.deepEqual(resolvePage(`app://aquarium/${way}`, root, path), { status: 403 }, `${way} on ${path === win32 ? 'Windows' : 'POSIX'}`);
    }
  }
  const [, root] = ROOTS[1];
  for (const way of ['..%5cmain.js', '..%5c..%5c..%5cWindows%5cwin.ini', '%2e%2e%5csrc%5cmain%5cmain.js']) {
    assert.deepEqual(resolvePage(`app://aquarium/${way}`, root, win32), { status: 403 }, way);
  }
});

test('names that mean something special to Windows or to the file system answer 403', () => {
  for (const [path, root] of ROOTS) {
    for (const way of ['C:/Windows/win.ini', 'C%3A%5CWindows%5Cwin.ini', 'index.html::$DATA', 'tank.js%00.html', 'index.html%3astream.js', '%E0%A4%A']) {
      assert.deepEqual(resolvePage(`app://aquarium/${way}`, root, path), { status: 403 }, way);
    }
  }
});

test('another host, another scheme or no URL at all answers 403', () => {
  for (const url of ['app://elsewhere/index.html', 'app:///index.html', 'file:///etc/passwd', 'https://aquarium/index.html', 'aquarium/index.html', '']) {
    assert.deepEqual(resolvePage(url, ...ROOTS[0].toReversed()), { status: 403 }, url);
  }
});

test('the folder itself, and a type the pages never use, are not found', () => {
  for (const way of ['', 'notes.txt', 'index', 'tank.js.map', 'x/']) {
    assert.deepEqual(resolvePage(`app://aquarium/${way}`, ...ROOTS[0].toReversed()), { status: 404 }, way);
  }
});

test('the handler serves a file\'s bytes with its type, and nothing for a refused or missing one', async () => {
  const asked = [];
  const files = { '/page/tank.js': Buffer.from('export {};'), '/page/liblua5.1.wasm': Buffer.from([0, 0x61, 0x73, 0x6d, 0xff]) };
  const readFile = async (file) => {
    asked.push(file);
    if (!files[file]) throw Object.assign(new Error('ENOENT'), { code: 'ENOENT' });
    return files[file];
  };
  const handle = createPageHandler({ root: '/page', readFile, path: posix });
  const script = await handle({ method: 'GET', url: 'app://aquarium/tank.js' });
  assert.equal(script.status, 200);
  assert.equal(script.headers.get('content-type'), 'text/javascript; charset=utf-8');
  assert.equal(script.headers.get('x-content-type-options'), 'nosniff');
  assert.equal(await script.text(), 'export {};');
  const wasm = await handle({ method: 'GET', url: 'app://aquarium/liblua5.1.wasm' });
  assert.equal(wasm.headers.get('content-type'), 'application/wasm');
  assert.deepEqual([...new Uint8Array(await wasm.arrayBuffer())], [0, 0x61, 0x73, 0x6d, 0xff]);
  const missing = await handle({ method: 'GET', url: 'app://aquarium/status.html' });
  assert.equal(missing.status, 404);
  assert.equal(await missing.text(), '');
  asked.length = 0;
  for (const url of ['app://aquarium/%2e%2e%2fmain.js', 'app://elsewhere/tank.js']) {
    const refused = await handle({ method: 'GET', url });
    assert.equal(refused.status, 403, url);
    assert.equal(await refused.text(), '', url);
  }
  assert.equal((await handle({ method: 'POST', url: 'app://aquarium/tank.js' })).status, 405);
  assert.deepEqual(asked, [], 'a refused request reads nothing');
});
