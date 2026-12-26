'use strict';
// The tank page (src/renderer/tank.js), built as it ships and run whole in Node on a stand-in browser (helpers/tank-page.js):
// how it follows the look that main tells it of, what it reports back, and when the empty tank's text fades. The reef's
// shapes and the fish's Lua are the real ones. Evidence: WSL-verified logic; scripts/check-art.mjs shows the same page in a
// real Chromium.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { buildTankPage, openTankPage } = require('../helpers/tank-page.js');
const { G1, G2 } = require('../helpers/golden.js');
const { near } = require('../helpers/look-near.js');
const { studyPlaces } = require('../helpers/look-study.js');

const COMPANION = path.resolve(__dirname, '..', '..');
const RENDERER = path.join(COMPANION, 'src', 'renderer');

process.env.TZ = 'UTC';
const OK = { state: 'ok', battery: false };
const MOONBELL = { ...OK, look: 'moonbell', lookPick: 0 };
const TITLE = 'No fish in your tank yet';
const HINT = 'Catch fish in World of Warcraft: Forever, then /reload or log out.';

// The page with a save on show and the Lua running. told is the status main sends as it loads.
async function openWith(t, payload, told, options = {}) {
  const page = await openTankPage(t, await buildTankPage(t), options);
  page.snapshot(payload);
  page.status(told);
  await page.ready();
  return page;
}
// Frames until the reef shows. Returns how many there were before it.
function untilReef(page) {
  for (let frames = 0; frames < 100; frames++) if (page.frame().reef) return frames;
  throw new Error(`no reef after 100 frames: ${page.said}`);
}
const openOnes = (page) => page.canvases.all.filter((c) => c.width > 0 && c.height > 0).length;

test('with 2D, or no look chosen, the page draws the 2D tank, opens nothing else and reports nothing', async (t) => {
  const page = await openWith(t, G1.payload, OK);
  const { drawTank } = await import(path.resolve(__dirname, '../../src/renderer/draw.js'));
  const alone = createCanvases().create(960, 600);
  drawTank(alone.getContext('2d'), { width: 960, height: 600, night: false, time: 0, residents: [], positions: [], banner: { text: 'As of 11:06', tone: 'info' } });
  assert.deepEqual(page.frame().marks, alone.marks);
  page.run(2);
  page.hide(true);
  page.hide(false);
  page.run(1);
  assert.deepEqual([page.said, page.canvases.all.length, page.errors, page.listening('pagehide')], [[], 0, [], 0]);
});

test('a chosen look loads behind the 2D tank, then draws, with the text and the time on top; the page reports both', async (t) => {
  const page = await openWith(t, G1.payload, MOONBELL);
  const first = page.frame();
  assert.deepEqual([first.reef, first.water, page.said], [false, true, ['loading']]);
  const frames = untilReef(page) + 1;
  assert.ok(frames >= 20 && frames <= 60, `${frames} frames`);
  const { marks, texts, water } = page.frame();
  assert.deepEqual([water, page.said], [false, ['loading', 'moonbell']], 'each once');
  assert.deepEqual(texts, [[TITLE, 1], [HINT, 1], ['As of 11:06', 1]]);
  assert.deepEqual(marks.slice(-3).map((m) => m.op), ['text', 'text', 'text'], 'over everything');
  assert.deepEqual(page.errors, []);
});

// The places the simulation gives the fish, frame after frame, from the addon's own Lua: what the page should show.
async function simOf(t, residents, seed) {
  const { createSim } = await import(path.join(RENDERER, 'sim.js'));
  const { Lua } = require('wasmoon-lua5.1');
  const sim = await createSim({ Lua, wasmUri: path.join(path.dirname(require.resolve('wasmoon-lua5.1')), 'liblua5.1.wasm'),
    readLua: (name) => fs.readFileSync(path.join(COMPANION, 'lua', name), 'utf8'), seed });
  t.after(() => sim.close());
  sim.setResidents(residents);
  return sim;
}

test('the player\'s fish swim in the reef where the simulation has them, and switching looks moves none of them', async (t) => {
  const NOW = 1795000000000;
  t.mock.method(Date, 'now', () => NOW); // the page's seed
  const residents = [...G2.payload.residents, { item: 6291, q: 1, style: 'midwater' }, { item: 13888, q: 1, style: 'midwater' }];
  const payload = { ...G2.payload, residents };
  const other = await openWith(t, payload, OK); // a page that never has a look
  const flat = Array.from({ length: 150 }, () => other.frame().marks);

  const page = await openWith(t, payload, MOONBELL);
  const sim = await simOf(t, residents, NOW % 2147483646 + 1);
  let reefs = 0;
  for (let i = 0; i < 150; i++) {
    const places = sim.step(i ? 1 / 30 : 0);
    if (i === 100) page.status(OK);
    if (i === 110) page.status({ ...MOONBELL, lookPick: 1 });
    const { marks, reef, texts } = page.frame();
    assert.deepEqual(texts.map(([text]) => text), ['As of 11:08'], 'no empty tank\'s text');
    if (!reef) {
      assert.deepEqual(marks, flat[i], `frame ${i}: the 2D tank as if there had never been a look`);
      continue;
    }
    reefs += 1;
    const [picture, banner] = marks.slice(-2);
    assert.deepEqual([picture.op, banner.op], ['image', 'text'], 'the fish are in front of the reef, and the time is over them');
    const fish = picture.shown.draws.filter(({ uniforms }) => uniforms.outline[0] === 0).map(({ uniforms: { lens, depth } }) => ({ x: lens[2], y: lens[3], z: depth[0] }));
    const expected = studyPlaces({ width: 960, height: 600, positions: places }).slice(0, 4).map(({ x, y, z }) => ({ x, y, z }));
    near(fish, expected, 1e-6, `frame ${i}`);
  }
  assert.ok(reefs > 50 && page.said.join() === 'loading,moonbell,2d,loading,moonbell', `${reefs} frames, ${page.said}`);
});

test('while nobody has read the save yet the tank stays in 2D, and the reef comes with all of its first fish at once', async (t) => {
  const page = await openWith(t, null, { ...MOONBELL, state: null });
  const waiting = page.run(8); // long after the reef itself is ready
  assert.deepEqual([waiting.reef, waiting.water, waiting.texts, page.said], [false, true, [], ['loading']]);
  assert.equal(page.run(30, 5).reef, false);
  assert.deepEqual(page.said, ['loading'], 'nor does it say that a PC is too slow for what it has not drawn');
  page.snapshot(G2.payload);
  page.status(MOONBELL);
  const frames = untilReef(page);
  assert.ok(frames <= 6, `${frames} frames for two fish`);
  const fishIn = ({ marks }) => marks.at(-2).shown.draws.filter(({ uniforms }) => uniforms.outline[0] === 0).length;
  assert.equal(fishIn(page.frame()), 2);
  assert.deepEqual(page.said, ['loading', 'moonbell']);
  const tankOf = (seq, items) => ({ ...G2.payload, seq, residents: items.map((item) => ({ item, q: 1, style: 'midwater' })) });

  // The player picks another account: its save is unread at first, too. A frame may come between the two messages.
  page.snapshot(null);
  assert.equal(page.frame().reef, false, 'no empty reef');
  page.status({ ...MOONBELL, state: null });
  const between = page.run(20, 5);
  assert.deepEqual([between.reef, between.water, page.said.at(-1)], [false, true, 'loading']);
  page.snapshot(tankOf(90, [8959, 13888, 251524]));
  page.status(MOONBELL);
  assert.equal(fishIn(firstReef(page)), 3, 'all of them in the first frame of the reef');

  // And one more while the window is minimised, so that no frame is drawn before that save is read.
  page.hide(true);
  page.snapshot(null);
  page.status({ ...MOONBELL, state: null });
  page.snapshot(tankOf(91, [6291, 6303, 6361]));
  page.status(MOONBELL);
  page.hide(false);
  assert.equal(fishIn(firstReef(page)), 3, 'the same behind a minimised window');

  // And one that has no save at all, so that no snapshot ever comes for it: the empty reef does.
  page.snapshot(null);
  page.status({ ...MOONBELL, state: null });
  page.frame();
  page.status({ ...MOONBELL, state: 'missing' });
  assert.equal(firstReef(page).texts[0][0], TITLE);

  // The save is read, and holds no fish; or there is none.
  for (const [payload, state] of [[G1.payload, 'ok'], [null, 'missing']]) {
    const empty = await openWith(t, payload, { ...MOONBELL, state });
    untilReef(empty);
    assert.equal(empty.frame().texts[0][0], TITLE);
  }
});

test('a frame in a window that has no size yet settles nothing: neither that the tank stood still, nor that its save was unread', async (t) => {
  const page = await openWith(t, G2.payload, MOONBELL);
  const restored = (between) => { // as a window that is shown again may have its size only a frame later
    page.hide(true);
    between();
    page.resize(0, 0);
    page.hide(false);
    page.frame();
    page.resize(960, 600);
  };
  untilReef(page);
  page.run(10);
  for (let i = 0; i < 6; i++) {
    page.run(4.8, 8); // late, for not quite long enough
    restored(() => {});
  }
  assert.deepEqual([page.frame().reef, page.said.includes('slow')], [true, false]);
  restored(() => {
    page.snapshot(null);
    page.status({ ...MOONBELL, state: null });
    page.snapshot({ ...G2.payload, seq: 90, residents: [6291, 6303, 6361].map((item) => ({ item, q: 1, style: 'midwater' })) });
    page.status(MOONBELL);
  });
  assert.equal(firstReef(page).marks.at(-2).shown.draws.length, 3, 'all of its fish at once');
});

// The first frame with the reef in it, which has to come soon.
function firstReef(page) {
  for (let i = 0; i < 9; i++) {
    const now = page.frame();
    if (now.reef) return now;
  }
  throw new Error(`no reef: ${page.said}`);
}

test('the last good copy is on show at once, but the reef waits for the save itself, which may hold other fish', async (t) => {
  const page = await openWith(t, G1.payload, { ...MOONBELL, state: null });
  const old = page.run(8);
  assert.deepEqual([old.reef, old.texts.at(-1), page.said], [false, ['As of 11:06', 1], ['loading']]);
  page.snapshot(G2.payload);
  page.status(MOONBELL);
  assert.equal(firstReef(page).marks.at(-2).shown.draws.length, 3, 'two fish, one with a rim');
});

test('the reef waits for a Lua that takes long to start, too', async (t) => {
  const page = await openTankPage(t, await buildTankPage(t));
  page.snapshot(G2.payload);
  page.status(MOONBELL);
  assert.deepEqual([page.run(8).reef, page.said], [false, ['loading']]); // in one go, so that nothing can load meanwhile
  await page.ready();
  assert.equal(firstReef(page).marks.at(-2).shown.draws.length, 3);
});

test('a page whose Lua cannot start waits for no fish: the reef comes, under the words that say so', async (t) => {
  const out = await buildTankPage(t);
  fs.rmSync(path.join(out, 'liblua5.1.wasm'));
  const page = await openTankPage(t, out);
  page.snapshot(G2.payload);
  page.status(MOONBELL);
  for (let i = 0; i < 500 && page.errors.length === 0; i++) await new Promise((resolve) => { setTimeout(resolve, 10); });
  untilReef(page);
  assert.deepEqual(page.frame().texts, [['The tank could not start', 1]]);
  assert.deepEqual(page.said, ['loading', 'moonbell']);
  const water = await openTankPage(t, await buildTankPage(t), { search: '?water=1' }); // a page that never has fish
  water.status(MOONBELL);
  untilReef(water);
});

test('a PC on which the frames stay late goes back to 2D, says that it is too slow, and tries again when the look is picked', async (t) => {
  const page = await openWith(t, G2.payload, MOONBELL);
  untilReef(page);
  assert.equal(page.run(60).reef, true, 'on time');
  assert.equal(page.run(5, 8).reef, true, 'not after a few seconds');
  const slow = page.run(60, 8);
  assert.deepEqual([slow.reef, slow.water, page.said, openOnes(page)], [false, true, ['loading', 'moonbell', 'slow'], 0]);
  page.run(60);
  assert.equal(page.said.at(-1), 'slow');
  page.status({ ...MOONBELL, lookPick: 1 });
  untilReef(page);
  assert.equal(page.said.at(-1), 'moonbell');
  // On battery ten frames a second are all that it asks for.
  page.status({ ...MOONBELL, lookPick: 1, battery: true });
  assert.equal(page.run(120, 60).reef, true);
  assert.equal(page.said.at(-1), 'moonbell');
});

test('a tank that was hidden, or a PC that slept, is not slow', async (t) => {
  const page = await openWith(t, G2.payload, MOONBELL);
  untilReef(page);
  for (let i = 0; i < 4; i++) {
    page.hide(true);
    page.run(30, 8);
    page.hide(false);
    page.run(6, 8);
    page.run(62);
    page.frame(1 / (3600 * (i + 1))); // one frame that lasted hours
    page.run(6, 8);
  }
  assert.deepEqual(page.said.filter((word) => word !== 'hidden' && word !== 'moonbell'), ['loading']);
  assert.equal(page.frame().reef, true);
});

test('a sleep that the host tells of never counts as slow, on whichever side of it the news comes', async (t) => {
  const page = await openWith(t, G1.payload, MOONBELL); // without fish there is no detail to lose: it gives up at once
  untilReef(page);
  const sleep = () => page.status({ ...MOONBELL, asleep: true });
  const wake = () => page.status(MOONBELL);
  const long = () => page.frame(1 / 40); // one frame that lasted 40 seconds
  for (const [when, night] of Object.entries({
    'all in time, and it draws on until it really sleeps': () => { sleep(); page.run(0.5, 8); wake(); long(); },
    'both after it, before the next frame': () => { sleep(); wake(); long(); },
    'its end only after some frames': () => { sleep(); long(); page.run(2, 8); wake(); },
    'a sleep in which it draws a frame now and then': () => { sleep(); page.run(15, 8); wake(); },
  })) {
    for (let i = 0; i < 6; i++) {
      page.run(1);
      night();
      page.run(7, 8); // busy, now that it is awake: five seconds of that do not count
    }
    assert.deepEqual([page.frame().reef, page.said], [true, ['loading', 'moonbell']], when);
  }
  // The same frames without a word of a sleep are those of a PC that is too slow.
  for (let i = 0; i < 30 && page.said.at(-1) === 'moonbell'; i++) {
    page.run(1);
    long();
    page.run(4, 8);
  }
  assert.equal(page.said.at(-1), 'slow');
});

test('the look is drawn as sharp as the display is', async (t) => {
  const page = await openWith(t, G1.payload, MOONBELL, { ratio: 1.5 });
  untilReef(page);
  const [backdrop] = page.frame().marks;
  assert.deepEqual([backdrop.op, backdrop.image.width, backdrop.image.height], ['image', 1440, 900]);
  assert.deepEqual([page.tank.width, page.tank.height, backdrop.corner, backdrop.right, backdrop.down], [1440, 900, [0, 0], [1440, 0], [0, 900]]);
});

test('an error gives the 2D tank in the same frame, for good, until the player picks the look again', async (t) => {
  const page = await openWith(t, G1.payload, MOONBELL);
  untilReef(page);
  page.canvases.all[0].getContext('webgl2').lose();
  const lost = page.frame();
  assert.deepEqual([lost.reef, lost.water, lost.texts.map(([text]) => text)], [false, true, [TITLE, HINT, 'As of 11:06']]);
  assert.deepEqual([page.said.at(-1), openOnes(page)], ['failed', 0]);
  page.status({ ...MOONBELL, battery: true }); // other news
  page.run(3);
  assert.deepEqual([page.said.at(-1), openOnes(page)], ['failed', 0]);
  page.status({ ...MOONBELL, lookPick: 1 });
  page.frame();
  assert.equal(page.said.at(-1), 'loading');
  untilReef(page);
  assert.deepEqual(page.said, ['loading', 'moonbell', 'failed', 'loading', 'moonbell']);
  const { length } = page.canvases.all;
  page.status({ ...MOONBELL, lookPick: 2 });
  assert.equal(page.frame().reef, true, 'picked again while it is there: nothing starts over');
  assert.equal(page.canvases.all.length, length);
});

test('a computer without a graphics card for it stays in 2D, and the page says that this is why', async (t) => {
  const page = await openWith(t, G1.payload, MOONBELL, { gl: { caveat: true } });
  assert.deepEqual([page.run(1).reef, page.said, openOnes(page)], [false, ['unsupported'], 0]);
});

test('leaving the look releases all of it at once, also while the window is hidden, and so does the end of the page', async (t) => {
  const page = await openWith(t, G2.payload, MOONBELL);
  const glOf = () => page.canvases.all.map((c) => c.contexts.webgl2).filter(Boolean);
  const nothingLeft = () => [openOnes(page), glOf().every((gl) => gl.isContextLost() && gl.alive.size === 0)];
  untilReef(page);
  assert.equal(glOf().length, 2, 'the reef\'s surface and the fish\'s');
  assert.ok(openOnes(page) >= 9);
  page.status(OK);
  assert.deepEqual(nothingLeft(), [0, true]);
  assert.deepEqual([page.frame().water, page.said.at(-1)], [true, '2d']);

  page.status(MOONBELL);
  untilReef(page);
  page.hide(true);
  assert.equal(page.said.at(-1), 'hidden');
  assert.ok(openOnes(page) >= 8, 'minimised or covered, it is kept');
  page.status(OK); // closed to the tray
  assert.deepEqual(nothingLeft(), [0, true]);
  assert.equal(page.said.at(-1), '2d');
  page.status(MOONBELL);
  assert.equal(page.said.at(-1), 'hidden', 'chosen while nobody can see the tank: nothing is loading');
  page.hide(false);
  assert.ok(untilReef(page) > 20, 'it loads anew');
  assert.equal(page.said.at(-1), 'moonbell');

  for (const stage of ['loading', 'moonbell']) {
    page.status(OK);
    page.status(MOONBELL);
    page.frame();
    page.frame();
    if (stage === 'moonbell') untilReef(page);
    assert.ok(openOnes(page) > 0);
    page.fire('pagehide');
    assert.deepEqual(nothingLeft(), [0, true], stage);
  }
});

// The page as the screensaver opens it: at night, with no word back, for nobody there would answer it.
const asSaver = (t, payload, told) => openWith(t, payload, told, { search: '?night=1', answer() { throw new Error('asked in the screensaver'); } });
const messageOf = (texts) => texts.filter(([text]) => text === TITLE || text === HINT).map(([, alpha]) => alpha);

test('in the screensaver the empty tank\'s text fades out after 30 seconds, and comes back only with another save', async (t) => {
  const page = await asSaver(t, G1.payload, MOONBELL);
  assert.deepEqual(messageOf(page.run(29.8).texts), [1, 1]);
  const fading = messageOf(page.run(1.5).texts);
  assert.ok(fading.length === 2 && fading.every((alpha) => alpha > 0.2 && alpha < 0.9), `${fading}`);
  const later = page.run(3);
  assert.deepEqual([messageOf(later.texts), later.texts, later.reef], [[], [['As of 11:06', 1]], true], 'the time stays');
  page.status({ ...MOONBELL, battery: true });
  page.snapshot({ ...G1.payload });
  assert.deepEqual(messageOf(page.run(1).texts), [], 'the same save again');
  page.canvases.all[0].getContext('webgl2').lose();
  const flat = page.run(1);
  assert.deepEqual([flat.water, messageOf(flat.texts)], [true, []], 'nor does an error bring it back');
  page.snapshot({ ...G1.payload, seq: 2, savedAt: G1.payload.savedAt + 60 });
  assert.deepEqual(messageOf(page.run(29).texts), [1, 1], 'a new save, still empty');
  assert.deepEqual(messageOf(page.run(5).texts), []);
  assert.deepEqual(page.said, []);
});

test('only the time that the text was on the screen counts', async (t) => {
  const page = await asSaver(t, null, { ...MOONBELL, state: null });
  assert.deepEqual(messageOf(page.run(20).texts), [], 'nobody has read the save yet');
  page.status({ ...MOONBELL, state: 'missing' });
  assert.deepEqual(messageOf(page.run(29).texts), [1, 1]);
  assert.deepEqual(messageOf(page.run(5).texts), []);
  // A save that comes after a long stop, too: the frame before it did not show the text.
  page.snapshot(G1.payload);
  assert.deepEqual(messageOf(page.frame(1 / 35).texts), [1, 1]);
  assert.deepEqual(messageOf(page.run(29).texts), [1, 1]);
});

test('the half minute is the player\'s own, also where the page draws only two frames a second', async (t) => {
  const page = await asSaver(t, G1.payload, MOONBELL);
  assert.deepEqual(messageOf(page.run(29, 2).texts), [1, 1]);
  assert.deepEqual(messageOf(page.run(5, 2).texts), []);
});

test('in the viewer the text stays, and so it does in a screensaver without the look, as before', async (t) => {
  const viewer = await openWith(t, G1.payload, MOONBELL);
  assert.deepEqual(messageOf(viewer.run(90).texts), [1, 1]);
  const flat = await asSaver(t, G1.payload, OK);
  assert.deepEqual(messageOf(flat.run(90).texts), [1, 1]);
});

test('a page of scenery only shows no fish and no word, by day or by night, with the look or in 2D, even if its host told it of a save', async (t) => {
  const out = await buildTankPage(t);
  const pages = [];
  for (const search of ['?night=1&water=1', '?water=1']) {
    for (const told of [MOONBELL, OK]) {
      for (const payload of [G2.payload, G1.payload, null]) {
        const page = await openTankPage(t, out, { search });
        for (const next of [null, payload]) page.snapshot(next);
        for (const state of ['missing', 'torn', null]) {
          page.status({ ...told, state });
          assert.deepEqual(page.frame().texts, [], `${state}`);
        }
        page.status(told);
        const { reef, water, texts, marks } = page.run(1.5); // the reef takes about a second
        assert.deepEqual([reef, water, texts, marks.filter((m) => m.shown).length], [told === MOONBELL, told === OK, [], 0], `${search}, ${told.look}, ${payload?.seq}`);
        pages.push(page);
      }
    }
  }
  await new Promise((resolve) => { setTimeout(resolve, 500); }); // the Lua takes a moment to start, and each page would say so
  assert.deepEqual(pages.map(({ tank, errors }) => [tank.dataset.residents, errors]), pages.map(() => [undefined, []]), 'it needs no Lua');
});
