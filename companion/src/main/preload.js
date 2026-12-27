'use strict';
// What the pages can ask of the app: one object, window.aaq, with exactly these calls (asap-plan.md section 3.5). It
// runs in the page's sandbox, where no module but Electron's loads, so the channel names are spelled out here and in
// bridge.js, which answers them and checks every argument. Each call that asks for something returns a promise: true
// when main did it, false when main refused.
//   onSnapshot(cb)  cb(payload): the AAQ 1 payload to show, or null, when the page has loaded and at every change.
//   onStatus(cb)    cb(status): { state, battery } for the tank page, and with a look other than 2D also { look, lookPick },
//                   its name and how often the player has picked one, and { asleep: true } while the PC sleeps; the whole of
//                   shell.js's panelStatus for the panel.
//   onScene(cb)     cb(scene): how the tank is right now, for the pages that show their part of one tank across several
//                   displays (renderer/look/scene.js). Only the screensaver sends it, the next one once the page took the last:
//                   that is said here, on tookScene.
//   chooseSave(path)          one of the status panel's saves, by its file, or null for the newest save.
//   setOption(name, value)    alwaysOnTop, borderless or noFocus, true or false; screensaverDisplay, a display's id or
//                             all; or look, 2d or moonbell.
//   installScreensaver(), removeScreensaver()  for the .scr. How that went comes with the panel's next status.
//   reportLook(word)          from the tank page: what it draws now (bridge.js, DRAWN), for the panel to say why.
//   reportScene(scene)        from the page that runs such a tank, in every frame, for the other pages' onScene.
const { contextBridge, ipcRenderer } = require('electron');

const listen = (channel, took = () => {}) => (cb) => {
  if (typeof cb !== 'function') throw new TypeError(`${channel} takes a function`);
  ipcRenderer.on(channel, (_event, value) => {
    took();
    cb(value);
  });
};

contextBridge.exposeInMainWorld('aaq', {
  onSnapshot: listen('aaq:snapshot'),
  onStatus: listen('aaq:status'),
  onScene: listen('aaq:scene', () => ipcRenderer.invoke('aaq:tookScene')),
  showTank: () => ipcRenderer.invoke('aaq:showTank'),
  openStatus: () => ipcRenderer.invoke('aaq:openStatus'),
  quit: () => ipcRenderer.invoke('aaq:quit'),
  chooseSave: (path) => ipcRenderer.invoke('aaq:chooseSave', path),
  openSaveFolder: () => ipcRenderer.invoke('aaq:openSaveFolder'),
  setOption: (name, value) => ipcRenderer.invoke('aaq:setOption', name, value),
  installScreensaver: () => ipcRenderer.invoke('aaq:installScreensaver'),
  removeScreensaver: () => ipcRenderer.invoke('aaq:removeScreensaver'),
  reportLook: (word) => ipcRenderer.invoke('aaq:reportLook', word),
  reportScene: (scene) => ipcRenderer.invoke('aaq:reportScene', scene),
});
