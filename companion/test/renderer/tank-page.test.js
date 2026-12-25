'use strict';
// The tank page (src/renderer/tank.js), built as it ships and run whole in Node on a stand-in browser (helpers/tank-page.js):
// how it follows the look that main tells it of, what it reports back, and when the empty tank's text fades. The reef's
// shapes and the fish's Lua are the real ones. Evidence: WSL-verified logic; scripts/check-art.mjs shows the same page in a
// real Chromium.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { createCanvases } = require('../helpers/look-canvas.js');
const { buildTankPage, openTankPage } = require('../helpers/tank-page.js');
const { G1, G2 } = require('../helpers/golden.js');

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

test('the player\'s fish swim in front of the reef, where they were in 2D', async (t) => {
  const page = await openWith(t, G2.payload, MOONBELL);
  untilReef(page);
  const { fishColors } = await import(path.resolve(__dirname, '../../src/renderer/palette.js'));
  const bodies = G2.payload.residents.map(({ q }) => fishColors(q, false).body);
  const fishIn = ({ marks }) => marks.filter((m) => bodies.includes(m.style));
  const reef = page.frame();
  assert.deepEqual(new Set(fishIn(reef).map((m) => m.style)), new Set(bodies));
  assert.ok(reef.marks.indexOf(fishIn(reef)[0]) > reef.marks.findLastIndex((m) => m.op === 'image'));
  assert.deepEqual(reef.texts.map(([text]) => text), ['As of 11:08'], 'no empty tank\'s text');
  // Back in 2D they go on from there: a thirtieth of a second further.
  const middle = (m) => m.path.flat().filter((p) => Array.isArray(p)).at(0);
  page.status(OK);
  const flat = page.frame();
  assert.equal(flat.reef, false);
  fishIn(reef).forEach((m, i) => {
    const [a, b] = [middle(m), middle(fishIn(flat)[i])];
    assert.ok(Math.hypot(a[0] - b[0], a[1] - b[1]) < 10, `${a} and then ${b}`);
  });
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
  const page = await openWith(t, G1.payload, MOONBELL);
  const glOf = () => page.canvases.all.map((c) => c.contexts.webgl2).filter(Boolean);
  const nothingLeft = () => [openOnes(page), glOf().every((gl) => gl.isContextLost() && gl.alive.size === 0)];
  untilReef(page);
  assert.ok(openOnes(page) >= 8);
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
