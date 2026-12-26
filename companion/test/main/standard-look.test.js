'use strict';
// The standard look from settings.json to the screen (docs/design/owner-forks.md#decided-moonbell-standard-2026-12-25): the
// real main process on a stand-in for Electron, and the tank page as it is built, on a stand-in browser. Each hears what the
// other says, as over the bridge, and Status has its own words for it. Evidence: WSL-verified logic; scripts/check-art.mjs
// shows the same app in a real Chromium.
const test = require('node:test');
const assert = require('node:assert/strict');
const { win32 } = require('node:path');
const { launch } = require('../../src/main/launch.js');
const { createElectron } = require('../helpers/fake-electron.js');
const { createMemoryFs, unknownCalls } = require('../helpers/memory-fs.js');
const { createTime } = require('../helpers/fake-time.js');
const { clientFile } = require('../helpers/frame.js');
const { G2 } = require('../helpers/golden.js');
const { buildTankPage, openTankPage } = require('../helpers/tank-page.js');

test.before(() => import('../../src/renderer/palette.js'));
test.afterEach(() => assert.deepEqual(unknownCalls(), [], 'test/helpers/memory-fs.js does not have these calls'));

const LOCAL = 'C:\\Users\\Keeper\\AppData\\Local';
const SETTINGS = `${LOCAL}\\AzerothAquarium\\settings.json`;
const SAVE = 'C:\\Program Files (x86)\\World of Warcraft\\_forever_\\WTF\\Account\\KEEPER\\SavedVariables\\AzerothAquarium.lua';
const APP = 'C:\\Apps\\AzerothAquarium';

// The app running, its tank page open: on a save with two fish, or as at the very first start, with no save, on a disk that
// answers only at disk(). gl is what the computer's graphics are like (look-canvas.js). frames(seconds, fps) draws on, each
// side hearing the other at once, and returns what was drawn last.
async function run(t, out, { saver, settings, gl, first = false }) {
  const time = createTime(1000000);
  const memory = createMemoryFs(time.clock);
  let disk;
  if (first) {
    const { readdir } = memory.fs.promises;
    const answers = new Promise((resolve) => { disk = resolve; });
    memory.fs.promises.readdir = async (...args) => { await answers; return readdir(...args); };
  } else memory.put(SAVE, clientFile(G2.line));
  if (settings !== undefined) memory.put(SETTINGS, JSON.stringify(settings));
  const e = createElectron({ appPath: `${APP}\\resources\\app.asar`, exists: memory.hasFolder, loads: true });
  const execPath = `${APP}\\AzerothAquarium.${saver ? 'scr' : 'exe'}`;
  const program = async () => ({ stdout: '' });
  launch(e.electron, { env: { LOCALAPPDATA: LOCAL }, platform: 'win32', execPath, argv: [execPath, saver ? '/s' : '--status'], fs: memory.fs, path: win32,
    clock: time.clock, timers: time.timers, programs: { run: program, start: program }, warn() {} });
  await time.advance(0);
  e.ready();
  await time.advance(2000);
  const at = (page) => e.windows.find((win) => win.webContents.mainFrame.url === `app://aquarium/${page}`);
  const search = saver ? '?night=1' : '';
  const tank = at(`index.html${search}`);
  const said = [];
  const page = await openTankPage(t, out, { search, gl,
    answer: (word) => { said.push(word); return e.ask(tank, 'reportLook', word); } });
  let heard = 0;
  async function talk() {
    await time.settle();
    const { sent } = tank.webContents;
    for (; heard < sent.length; heard++) (sent[heard][0] === 'aaq:snapshot' ? page.snapshot : page.status)(sent[heard][1]);
  }
  await talk();
  await page.ready();
  return {
    page, said, disk,
    async frames(seconds, fps = 30) {
      let last = null;
      for (let i = 0; i < Math.round(seconds * fps); i++) {
        last = page.frame(fps) ?? last;
        await talk();
      }
      return last;
    },
    async status() {
      const { panelText } = await import('../../src/renderer/status-text.js');
      const told = e.sentTo(at('status.html'), 'aaq:status').at(-1);
      return { chosen: told.look?.chosen ?? '2d', says: panelText(told).lookProblem };
    },
    async pick(look) {
      assert.equal(await e.ask(at('status.html'), 'setOption', 'look', look), true);
      await talk();
    },
    stored: () => JSON.parse(memory.text(SETTINGS)).look, // undefined where the file names none
  };
}

const drawn = ({ reef, water }) => (reef ? 'reef' : water ? '2D' : 'nothing');

test('whatever settings.json holds of the look, the viewer and the screensaver both draw what it asks for: the reef, unless 2D was picked', async (t) => {
  const out = await buildTankPage(t);
  for (const saver of [false, true]) {
    for (const [what, settings, expected] of [
      ['no settings', undefined, 'reef'],
      ['settings without a look', { alwaysOnTop: true }, 'reef'],
      ['a look it does not know', { look: 'prism' }, 'reef'],
      ['Moonbell', { look: 'moonbell' }, 'reef'],
      ['2D', { look: '2d' }, '2D'],
    ]) {
      await t.test(`${saver ? 'screensaver' : 'viewer'}, ${what}: ${expected}`, async (one) => {
        const app = await run(one, out, { saver, settings });
        assert.equal(drawn(await app.frames(3)), expected);
        assert.equal(app.page.canvases.all.length > 0, expected === 'reef', '2D opens nothing for a look');
        assert.deepEqual(app.said, saver || expected === '2D' ? [] : ['loading', 'moonbell']);
        if (saver) return;
        assert.deepEqual(await app.status(), { chosen: expected === '2D' ? '2d' : 'moonbell', says: '' });
        assert.equal(app.stored(), settings?.look, 'as it was');
      });
    }
  }
});

test('at the very first start the tank is plain water until somebody has looked for a save, and then the empty reef', async (t) => {
  const out = await buildTankPage(t);
  for (const saver of [false, true]) {
    await t.test(saver ? 'screensaver' : 'viewer', async (one) => {
      const app = await run(one, out, { saver, first: true });
      const early = await app.frames(8);
      assert.deepEqual([drawn(early), early.texts], ['2D', []], 'and nothing is said of a tank without fish');
      if (!saver) assert.equal((await app.status()).says, 'The reef is still loading. The tank is in 2D until then.');
      app.disk();
      const later = await app.frames(1);
      assert.deepEqual([drawn(later), later.texts[0]], ['reef', ['No fish in your tank yet', 1]]);
      if (!saver) assert.deepEqual([await app.status(), app.stored()], [{ chosen: 'moonbell', says: '' }, undefined]);
    });
  }
});

test('where the reef cannot be, a player who picked nothing gets the 2D tank by itself, and Status says why', async (t) => {
  const out = await buildTankPage(t);
  const lose = (app) => app.page.canvases.all[0].getContext('webgl2').lose();
  for (const [what, { gl, spoil = () => {}, fps }, says] of [
    ['graphics refused', { gl: { caveat: true } }, /^This PC's graphics cannot draw the reef, so the tank is in 2D\.$/],
    ['graphics lost', { spoil: lose }, /^The reef stopped with an error, so the tank is in 2D\./],
    ['too slow', { fps: 8 }, /^This PC is too slow for the reef, so the tank is in 2D\./],
  ]) {
    for (const saver of [false, true]) {
      await t.test(`${what}, ${saver ? 'screensaver' : 'viewer'}`, async (one) => {
        const app = await run(one, out, { saver, gl });
        const before = drawn(await app.frames(3));
        assert.equal(before, gl ? '2D' : 'reef');
        spoil(app);
        assert.equal(drawn(await app.frames(fps ? 60 : 1, fps)), '2D');
        if (saver) {
          assert.deepEqual(app.said, [], 'nobody is there to be told');
          return;
        }
        assert.match((await app.status()).says, says);
        assert.equal((await app.status()).chosen, 'moonbell');
        assert.equal(app.stored(), undefined, 'it is no choice of the player\'s, so the next start tries the reef again');
        const { length } = app.page.canvases.all;
        await app.pick('moonbell');
        assert.equal(drawn(await app.frames(3)), gl ? '2D' : 'reef');
        assert.ok(app.page.canvases.all.length > length, 'a click on the look that is marked already tries again');
        await app.pick('2d');
        assert.deepEqual([drawn(await app.frames(1)), await app.status(), app.stored()], ['2D', { chosen: '2d', says: '' }, '2d']);
      });
    }
  }
});
