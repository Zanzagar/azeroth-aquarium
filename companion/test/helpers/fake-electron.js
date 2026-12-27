'use strict';
// A stand-in for Electron's main process, for the shell's tests: the calls the shell makes, each recorded, with the
// behaviour that matters here as Electron 45.6.1 showed it headless on this box (or as its documentation states it):
// close can be prevented and otherwise destroys the window; quitting emits before-quit, then closes every window; when the
// last window is gone the app quits unless it listens to window-all-closed; app.exit asks nobody; setPath takes only a
// folder that exists (its documentation; the Linux build takes any). Windows stack as Windows stacks them [I]: a new one
// on top, the always-on-top ones above all others, and within each kind the one raised last.
const { EventEmitter } = require('node:events');

function createElectron({ isPackaged = true, lock = true, displays, primaryId, appPath = 'C:\\Apps\\AzerothAquarium\\resources\\app.asar',
  exists = () => true, loads = false, loadError = null, openProblem = '', runInPage = () => { throw new Error('no page here'); } } = {}) {
  const log = []; // the order in which things were set up
  const windows = []; // every window ever made
  const stack = []; // the same, the topmost last
  const trays = [];
  const opened = []; // what shell.openPath was given
  const errors = []; // what dialog.showErrorBox was given
  const handlers = new Map(); // ipcMain.handle
  const pages = new Map(); // protocol.handle
  let onBeforeRequest = null;
  let openReady;
  const ready = new Promise((resolve) => { openReady = resolve; });
  const prevented = (emitter, name, ...args) => {
    let stopped = false;
    emitter.emit(name, { preventDefault: () => { stopped = true; } }, ...args);
    return stopped;
  };
  const alive = () => windows.filter((w) => !w.isDestroyed());

  const app = Object.assign(new EventEmitter(), {
    isPackaged,
    exitCode: null,
    hasQuit: false,
    commandLine: { appendSwitch: (name, value) => log.push(['switch', name, value]) },
    getAppPath: () => appPath,
    getPath: (name) => { log.push(['getPath', name]); return `C:\\Users\\Keeper\\AppData\\Roaming\\${name}`; },
    setPath(name, value) {
      if (!exists(value)) throw new Error('Failed to set path');
      log.push(['setPath', name, value]);
    },
    requestSingleInstanceLock: (data) => { log.push(['lock', data]); return lock; },
    whenReady: () => { log.push(['whenReady']); return ready; },
    exit(code) { app.exitCode = code; log.push(['exit', code]); },
    quit() {
      if (prevented(app, 'before-quit')) return;
      for (const w of alive()) w.close();
      if (alive().length === 0) { app.hasQuit = true; app.emit('will-quit', {}); }
    },
  });

  class BrowserWindow extends EventEmitter {
    constructor(options) {
      super();
      this.options = options;
      this.destroyed = false;
      this.visible = options.show !== false;
      this.focused = this.visible;
      this.onTop = options.alwaysOnTop === true;
      this.bounds = { x: options.x ?? 0, y: options.y ?? 0, width: options.width, height: options.height };
      this.webContents = Object.assign(new EventEmitter(), {
        mainFrame: { url: '' },
        sent: [],
        send: (channel, value) => {
          if (this.destroyed) throw new Error('Object has been destroyed');
          this.webContents.sent.push([channel, structuredClone(value)]);
          // The preload says so for the page, unless a test lets it hang.
          if (channel === 'aaq:scene' && !this.hangs) handlers.get('aaq:tookScene')({ senderFrame: this.webContents.mainFrame, sender: this.webContents });
        },
        setWindowOpenHandler: (handler) => { this.openHandler = handler; },
        // What the window's page would answer; a test gives the pages.
        executeJavaScript: async (code) => { this.live(); return runInPage(this, code); },
      });
      windows.push(this);
      stack.push(this);
      app.emit('web-contents-created', {}, this.webContents);
    }

    raise() { stack.push(...stack.splice(stack.indexOf(this), 1)); }

    live() { if (this.destroyed) throw new Error('Object has been destroyed'); }
    isDestroyed() { return this.destroyed; }
    isVisible() { this.live(); return this.visible; }
    isMinimized() { return this.minimized === true; }
    restore() { this.minimized = false; }
    show() { this.showInactive(); this.focus(); }
    // Electron says show and hide of a window that is shown or hidden, and not of one that is minimised.
    showInactive() {
      this.live();
      const was = this.visible;
      this.visible = true;
      if (!was) this.emit('show');
    }
    focus() { this.live(); this.focused = true; this.raise(); }
    hide() {
      this.live();
      const was = this.visible;
      this.visible = false;
      this.focused = false;
      if (was) this.emit('hide');
    }
    moveTop() {
      this.live();
      if (!this.visible) throw new Error('moveTop would show a hidden window'); // SWP_SHOWWINDOW, Electron's NativeWindowViews::MoveTop [L]
      this.raised = true;
      this.raise();
    }
    setAlwaysOnTop(flag, level = 'floating') { this.live(); if (flag || this.onTop) this.raise(); this.onTop = flag; this.level = flag ? level : 'normal'; }
    setFullScreen(flag) { this.live(); this.fullScreen = flag; }
    setBounds(bounds) {
      this.live();
      const was = this.bounds;
      this.bounds = { ...bounds };
      if (was.width !== bounds.width || was.height !== bounds.height) this.emit('resize');
      if (was.x !== bounds.x || was.y !== bounds.y) this.emit('move');
    }
    getNormalBounds() { this.live(); return { ...this.bounds }; }
    // With loads, a page loads by itself a moment later; without, a test says when.
    loadURL(url) {
      this.live();
      this.webContents.mainFrame.url = url;
      if (loadError) return Promise.reject(new Error(loadError));
      if (loads) setImmediate(() => { if (!this.destroyed) this.webContents.emit('did-finish-load'); });
      return Promise.resolve();
    }
    close() { this.live(); if (!prevented(this, 'close')) this.destroy(); }
    destroy() {
      if (this.destroyed) return;
      this.destroyed = true;
      this.emit('closed');
      if (alive().length === 0 && !app.emit('window-all-closed')) app.quit();
    }
  }

  class Tray extends EventEmitter {
    constructor(icon) { super(); this.icon = icon; trays.push(this); }
    setToolTip(text) { this.tooltip = text; }
    setContextMenu(menu) { this.menu = menu; }
    pick(label) { this.menu.items.find((item) => item.label === label).click(); }
  }

  const overlap = (a, b) => Math.max(0, Math.min(a.x + a.width, b.x + b.width) - Math.max(a.x, b.x))
    * Math.max(0, Math.min(a.y + a.height, b.y + b.height) - Math.max(a.y, b.y));
  const display = (id, label, x, y, width, height, taskbar) => ({ id, label, scaleFactor: 1, bounds: { x, y, width, height }, size: { width, height },
    workArea: { x, y, width, height: height - taskbar } });
  // The mouse in the desktop's real pixels, as Windows counts them. Electron gives it in whole units of the display it is on, and
  // turns such a place back into pixels by the display that has it (its documentation of screen, Windows). A display has the
  // same place in both, unless a test gives it pixelBounds.
  let mouse = { x: 0, y: 0 };
  const pixelsOf = (d) => d.pixelBounds ?? d.bounds;
  const away = (v, from, length) => Math.max(from - v, v - (from + length - 1), 0);
  const nearest = (p, areaOf) => screen.displays.toSorted((a, b) => {
    const [first, second] = [a, b].map(areaOf).map((r) => Math.hypot(away(p.x, r.x, r.width), away(p.y, r.y, r.height)));
    return first - second;
  })[0];
  const carry = (p, from, to, scale) => ({ x: Math.floor(to.x + (p.x - from.x) * scale), y: Math.floor(to.y + (p.y - from.y) * scale) });
  const screen = Object.assign(new EventEmitter(), {
    displays: displays ?? [display(5, '', 0, 0, 1920, 1080, 40), display(1, 'DELL S2721DGF', -2560, 226, 2560, 1440, 0)],
    getAllDisplays: () => screen.displays,
    getPrimaryDisplay: () => screen.displays.find((d) => d.id === (primaryId ?? 5)),
    getCursorScreenPoint: () => { const d = nearest(mouse, pixelsOf); return carry(mouse, pixelsOf(d), d.bounds, 1 / d.scaleFactor); },
    dipToScreenPoint(point) { const d = nearest(point, ({ bounds }) => bounds); return carry(point, d.bounds, pixelsOf(d), d.scaleFactor); },
    getDisplayMatching: (rect) => screen.displays.toSorted((a, b) => overlap(rect, b.workArea) - overlap(rect, a.workArea))[0],
  });

  // A test sets both. The idle time is in whole seconds, as Windows' is. Electron tells of a change to battery power on macOS
  // only (its documentation of on-battery), so there is no event for it here. It tells of a sleep on every system: a test
  // emits suspend and resume.
  const powerMonitor = Object.assign(new EventEmitter(), { idleTime: 3600, onBattery: false, getSystemIdleTime: () => powerMonitor.idleTime,
    isOnBatteryPower: () => powerMonitor.onBattery });

  const session = {
    defaultSession: {
      setSpellCheckerLanguages: (list) => log.push(['spellcheck', list]),
      setPermissionRequestHandler: (handler) => { session.onPermission = handler; },
      setPermissionCheckHandler: (handler) => { session.onPermissionCheck = handler; },
      webRequest: { onBeforeRequest: (listener) => { log.push(['filter']); onBeforeRequest = listener; } },
    },
  };

  const electron = {
    app,
    BrowserWindow,
    Tray,
    powerMonitor,
    screen,
    session,
    Menu: { buildFromTemplate: (items) => ({ items }), setApplicationMenu: (menu) => log.push(['menu', menu]) },
    protocol: {
      registerSchemesAsPrivileged: (schemes) => log.push(['schemes', schemes]),
      handle: (scheme, handler) => { log.push(['protocol', scheme]); pages.set(scheme, handler); },
    },
    ipcMain: { handlers, handle: (channel, handler) => {
      if (handlers.has(channel)) throw new Error(`Attempted to register a second handler for '${channel}'`); // as Electron does
      handlers.set(channel, handler);
    } },
    shell: { openPath: async (p) => { opened.push(p); return openProblem; } },
    dialog: { showErrorBox: (title, text) => errors.push([title, text]) },
  };

  return {
    electron,
    app,
    log,
    windows,
    trays,
    opened,
    errors,
    pages,
    alive,
    inFront: (a, b) => (a.onTop === b.onTop ? stack.indexOf(a) > stack.indexOf(b) : a.onTop),
    ready: () => openReady(),
    // A page's request, answered as Electron would: true when it went through.
    request: (url) => { let answer; onBeforeRequest({ url }, (a) => { answer = a; }); return !answer.cancel; },
    // Input for a window, as Electron tells main of it: a type, and for the mouse a place in the window, where it is then.
    input(win, type, rest = {}) {
      const { bounds } = win;
      if (type === 'mouseMove') mouse = screen.dipToScreenPoint({ x: bounds.x + rest.x, y: bounds.y + rest.y });
      win.webContents.emit('input-event', {}, { type, ...rest });
    },
    // The mouse goes to a real pixel of the desktop, and the window there is told, in units of its own display. told: by that
    // scale instead, as for a window that has not heard yet which display it is on. Before there is a window nobody is told.
    moveMouse(x, y, { told } = {}) {
      mouse = { x, y };
      const d = nearest(mouse, pixelsOf);
      const at = carry(mouse, pixelsOf(d), { x: 0, y: 0 }, 1 / (told ?? d.scaleFactor));
      alive().find((w) => overlap(w.bounds, d.bounds) > 0)?.webContents.emit('input-event', {}, { type: 'mouseMove', ...at, globalX: d.bounds.x + at.x, globalY: d.bounds.y + at.y });
    },
    // A call from a window's page, as the preload sends it. One still on its way when its window is destroyed has no frame any
    // more (Electron's documentation of senderFrame).
    ask: (win, name, ...args) => handlers.get(`aaq:${name}`)({ senderFrame: win.isDestroyed() ? null : win.webContents.mainFrame, sender: win.webContents }, ...args),
    answers: () => [...handlers.keys()],
    // What the window's page was sent on a channel since it was made.
    sentTo: (win, channel) => win.webContents.sent.filter(([c]) => c === channel).map(([, value]) => value),
    prevented,
  };
}

module.exports = { createElectron };
