'use strict';
// The pages' windows, and what keeps each page inside its own (asap-plan.md section 3.5, Hardening). Every window is
// sandboxed, isolated from its preload and without Node. No page can open a window, go to another address, embed a page
// or be given a permission, and its requests pass request-filter.js.
const { ORIGIN, createPageHandler } = require('./app-protocol.js');
const { allowsRequest } = require('./request-filter.js');

const PAGE = Object.freeze({
  contextIsolation: true, sandbox: true, nodeIntegration: false, webviewTag: false, devTools: false, spellcheck: false,
});
const WAYS_OUT = ['will-navigate', 'will-frame-navigate', 'will-redirect', 'will-attach-webview'];

// hardenSession(electron, { appPath, fs, path, onRequest }): call it as soon as Electron is ready, before any window.
// onRequest(url) hears of every request a page makes, the cancelled ones included.
function hardenSession({ app, session, protocol }, { appPath, fs, path, onRequest }) {
  const ours = session.defaultSession;
  // Chromium's spelling checker downloads its dictionary from Google as soon as there is a session. The browser asks for
  // it, not a page, so no request filter sees it, and neither spellcheck: false nor setSpellCheckerEnabled(false) stops
  // it. An empty list of languages does (measured with --log-net-log on Electron 45.6.1).
  ours.setSpellCheckerLanguages([]);
  ours.setPermissionRequestHandler((_contents, _permission, answer) => answer(false));
  ours.setPermissionCheckHandler(() => false);
  ours.webRequest.onBeforeRequest(({ url }, answer) => {
    onRequest(url);
    answer({ cancel: !allowsRequest(url, { root: appPath, path }) });
  });
  protocol.handle('app', createPageHandler({ root: path.join(appPath, 'page'), readFile: fs.promises.readFile, path }));
  app.on('web-contents-created', (_event, contents) => {
    contents.setWindowOpenHandler(() => ({ action: 'deny' }));
    for (const way of WAYS_OUT) contents.on(way, (event) => event.preventDefault());
  });
}

// createOpener(electron, ...) -> { openPage, tell }
//   openPage(page, options, onLoad) -> a window, not shown yet, loading that page of ours. onLoad() runs each time the page
//     has loaded and can be told things.
//   tell(win, channel, value) sends to the window's page, once it has loaded and while it lives.
function createOpener({ BrowserWindow }, { appPath, icon, background, path, warn }) {
  const preload = path.join(appPath, 'src', 'main', 'preload.js');
  const loaded = new WeakSet();
  function openPage(page, options, onLoad) {
    const win = new BrowserWindow({ ...options, show: false, resizable: true, title: 'Azeroth Aquarium', icon,
      backgroundColor: background, webPreferences: { preload, ...PAGE } });
    win.webContents.on('did-finish-load', () => {
      loaded.add(win);
      onLoad();
    });
    win.loadURL(`${ORIGIN}/${page}`).catch((err) => warn(`${page} did not load: ${err.message}`));
    return win;
  }
  function tell(win, channel, value) {
    if (win && !win.isDestroyed() && loaded.has(win)) win.webContents.send(channel, value);
  }
  return { openPage, tell };
}

// Brings a window back into view, with the focus or without taking it from another program.
function reveal(win, takeFocus) {
  if (win.isMinimized()) win.restore();
  if (takeFocus) {
    win.show();
    win.focus();
  } else {
    win.showInactive();
    win.moveTop();
  }
}

module.exports = { hardenSession, createOpener, reveal };
