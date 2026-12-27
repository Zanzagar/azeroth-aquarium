'use strict';
// The request filter (src/main/request-filter.js): every request a page makes is cancelled unless it is for app:// or
// one of the app's own files (asap-plan.md section 3.5). Evidence: WSL-verified; the headless smoke runs it in a real
// Electron.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32, posix } = require('node:path');
const { allowsRequest } = require('../../src/main/request-filter.js');

const LINUX = { root: '/opt/Azeroth Aquarium/resources/app.asar', path: posix };
const WINDOWS = { root: 'C:\\Apps\\Azeroth Aquarium\\resources\\app.asar', path: win32 };

test('the pages\' own app:// addresses pass', () => {
  for (const url of ['app://aquarium/index.html', 'app://aquarium/liblua5.1.wasm', 'app://aquarium/index.html?night=1', 'APP://aquarium/tank.js']) {
    assert.equal(allowsRequest(url, LINUX), true, url);
  }
});

test('the app\'s own file:// addresses pass, on both systems', () => {
  for (const url of ['file:///opt/Azeroth%20Aquarium/resources/app.asar/page/index.html', 'file:///opt/Azeroth%20Aquarium/resources/app.asar/page/../package.json']) {
    assert.equal(allowsRequest(url, LINUX), true, url);
  }
  for (const url of ['file:///C:/Apps/Azeroth%20Aquarium/resources/app.asar/page/tank.js', 'file:///c:/apps/azeroth%20aquarium/resources/app.asar/page/tank.js']) {
    assert.equal(allowsRequest(url, WINDOWS), true, url);
  }
  const share = { root: '\\\\server\\share\\Aquarium\\resources\\app.asar', path: win32 };
  assert.equal(allowsRequest('file://server/share/Aquarium/resources/app.asar/page/tank.js', share), true, 'an app run from a network share');
  assert.equal(allowsRequest('file://server/other/Aquarium/resources/app.asar/page/tank.js', share), false);
});

test('a file outside the app is cancelled, look-alike names, encoded ways out and shares included', () => {
  for (const url of ['file:///etc/passwd', 'file:///opt/Azeroth%20Aquarium/resources/app.asar.old/x.js', 'file:///opt/Azeroth%20Aquarium/resources/app.asar/../x.js',
    'file:///opt/Azeroth%20Aquarium/resources/app.asar/%2e%2e/x.js', 'file:///opt/Azeroth%20Aquarium/resources/app.asar/%2e%2e%2fx.js', 'file:///']) {
    assert.equal(allowsRequest(url, LINUX), false, url);
  }
  for (const url of ['file:///C:/Windows/win.ini', 'file:///D:/Apps/Azeroth%20Aquarium/resources/app.asar/x.js', 'file://server/share/x.js',
    'file:///C:/Program%20Files%20(x86)/World%20of%20Warcraft/_forever_/WTF/Config.wtf']) {
    assert.equal(allowsRequest(url, WINDOWS), false, url);
  }
});

test('everything else is cancelled: the web, wasmoon\'s unpkg default, sockets, data, blobs and nonsense', () => {
  for (const url of ['https://unpkg.com/wasmoon-lua5.1@1.18.13/dist/liblua5.1.wasm', 'http://example.com/', 'https://example.com/app://aquarium/',
    'ws://127.0.0.1:9222/', 'wss://example.com/', 'ftp://example.com/', 'data:text/html,hi', 'blob:app://aquarium/123', 'chrome-extension://x/y.js',
    'devtools://devtools/bundled/inspector.html', 'app://elsewhere/index.html', 'apple://aquarium/', 'about:blank', '', 'app', null, undefined]) {
    assert.equal(allowsRequest(url, LINUX), false, String(url));
    assert.equal(allowsRequest(url, WINDOWS), false, String(url));
  }
});
