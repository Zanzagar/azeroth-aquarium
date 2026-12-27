'use strict';
// The Electron host of the look's picture check, for tests only (scripts/check-art.mjs starts it). It loads one local page and
// nothing else, writes the pictures into the folder it is given, and prints one line of JSON per check.
//
// Usage: electron reef.main.js <page> <folder for the pictures>
const { app, BrowserWindow, session } = require('electron');
const fs = require('node:fs');
const path = require('node:path');
const { sourceOf, studyFishSource, studyFrameSource } = require('../helpers/look-study.js');

const [page, out] = process.argv.slice(-2).map((p) => path.resolve(p));
const VIEWS = [[1340, 650], [2560, 1440]].flatMap(([width, height]) => [false, true].map((night) => ({ width, height, night, time: 7.3 })));
// The fish at another moment of their beat in each view.
const FISH_VIEWS = VIEWS.map((view, i) => ({ ...view, time: 7.3 + 1.1 * i }));

// One tank across two displays, of this size each. The small one is compared with the same tank on one page.
const PANES = [{ width: 1280, height: 720, night: false, time: 7.3, compare: true }, ...[false, true].map((night) => ({ width: 2560, height: 1440, night, time: 7.3 }))];

app.on('window-all-closed', () => {});
app.whenReady().then(async () => {
  session.defaultSession.webRequest.onBeforeRequest(({ url }, done) => done({ cancel: !url.startsWith('file:') }));
  const sources = JSON.stringify({ studySource: studyFrameSource(), shapesSource: `${sourceOf('tide.js')}\nreturn reefs;`, fishSource: studyFishSource() });

  // Asks the page one question, in a window for it alone, so that one picture's memory is gone before the next. Its pictures
  // are named after the view.
  async function check(what, question, view) {
    const win = new BrowserWindow({ show: false,
      webPreferences: { contextIsolation: true, nodeIntegration: false, sandbox: true, backgroundThrottling: false } });
    await win.loadFile(page);
    const { pictures, ...report } = await win.webContents.executeJavaScript(question);
    for (const [name, url] of Object.entries(pictures ?? {})) {
      const file = `${what}-${view.width}x${view.height}-${view.night ? 'night' : 'day'}${name && `-${name}`}.png`;
      fs.writeFileSync(path.join(out, file), Buffer.from(url.slice(url.indexOf(',') + 1), 'base64'));
    }
    process.stdout.write(`${JSON.stringify({ what, ...report })}\n`);
    win.destroy();
  }
  for (const view of VIEWS) await check('reef', `window.checkReef(${JSON.stringify(view)}, ${sources})`, view);
  for (const view of FISH_VIEWS) await check('fish', `window.checkFish(${JSON.stringify(view)}, ${sources})`, view);
  await check('catalogue', 'window.checkCatalogue()');
  for (const view of PANES) await check('panes', `window.checkPanes(${JSON.stringify(view)})`, view);
  app.exit(0);
}).catch((error) => {
  process.stderr.write(`${error.stack}\n`);
  app.exit(1);
});
