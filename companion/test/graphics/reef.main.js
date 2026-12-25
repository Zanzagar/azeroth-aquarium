'use strict';
// The Electron host of the reef's picture check, for tests only (scripts/check-art.mjs starts it). It loads one local page
// and nothing else, writes the pictures into the folder it is given, and prints one line of JSON per picture.
//
// Usage: electron reef.main.js <page> <folder for the pictures>
const { app, BrowserWindow, session } = require('electron');
const fs = require('node:fs');
const path = require('node:path');
const { sourceOf, studyFrameSource } = require('../helpers/look-study.js');

const [page, out] = process.argv.slice(-2).map((p) => path.resolve(p));
const VIEWS = [[1340, 650], [2560, 1440]].flatMap(([width, height]) => [false, true].map((night) => ({ width, height, night })));

app.on('window-all-closed', () => {});
app.whenReady().then(async () => {
  session.defaultSession.webRequest.onBeforeRequest(({ url }, done) => done({ cancel: !url.startsWith('file:') }));
  const sources = { studySource: studyFrameSource(), shapesSource: `${sourceOf('tide.js')}\nreturn reefs;` };
  for (const view of VIEWS) {
    // A window for each, so that one picture's memory is gone before the next.
    const win = new BrowserWindow({ show: false,
      webPreferences: { contextIsolation: true, nodeIntegration: false, sandbox: true, backgroundThrottling: false } });
    await win.loadFile(page);
    const question = `window.checkReef(${JSON.stringify(view)}, ${JSON.stringify(sources)})`;
    const { picture, study, ...report } = await win.webContents.executeJavaScript(question);
    const name = `reef-${view.width}x${view.height}-${view.night ? 'night' : 'day'}`;
    for (const [file, url] of [[`${name}.png`, picture], [`${name}-study.png`, study]]) {
      if (url) fs.writeFileSync(path.join(out, file), Buffer.from(url.slice(url.indexOf(',') + 1), 'base64'));
    }
    process.stdout.write(`${JSON.stringify(report)}\n`);
    win.destroy();
  }
  app.exit(0);
}).catch((error) => {
  process.stderr.write(`${error.stack}\n`);
  app.exit(1);
});
