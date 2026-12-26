'use strict';
// The tank's drawing (src/renderer/draw.js) with a look in it and without one. A look (src/renderer/look/) draws what is
// behind the fish, and the fish if it has its own; the empty tank's text and the status banner stay drawTank's, on top.
// Evidence: WSL-verified drawing calls.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { callLog } = require('../helpers/canvas-calls.js');
const { everyFish, sceneList } = require('../helpers/tank-scenes.js');

const load = () => import(path.resolve(__dirname, '../../src/renderer/draw.js'));

// How many calls drawTank made for each scene, and their digest, recorded from its code at commit 3215577, before it knew
// of looks. A later change to the 2D tank itself has to record them again.
const BEFORE = {
  'every fish by day': [3369, '7bc9f6ca985ef6def68c043b7fbf889284e58a60986cf40c158d5c21fd7ae7c8'],
  'every fish by night': [3369, '7e9bdac31a7110028eabbc881cb5d360da0d5d8aae1a102a5e2cd3f005215793'],
  'an empty tank': [201, '42b2bf45064cc886812562a6f3e6983f2057654667076c9c52f4b5cbb3510b7b'],
  'an empty tank on a large display': [190, 'f82954c3de0950aa2729ad3d14cfe6104beae4f43d4b43dd97dd12cc7d4c043c'],
  'an empty tank in the smallest window': [190, 'cab073885c5828a4d17a54cdf7e56897656852219227eb688286dd19e066127d'],
  'water alone': [172, '08cd9779f462cbd6bbd7f3ec6d8948926fb5766a538ca0b9a764da1ad4b045cc'],
  'the least a scene can hold': [190, 'dbf7c40045f6e8094f3a4b9e5265ce014b1c8d24d21271980d34a7ec797807d0'],
};

test('without a look it makes exactly the calls it made before there were looks', async () => {
  const { drawTank } = await load();
  const scenes = sceneList();
  assert.deepEqual(Object.keys(scenes), Object.keys(BEFORE));
  for (const [name, scene] of Object.entries(scenes)) {
    // The page's frame also says how sharp the display is, and shows the text in full.
    for (const more of [{}, { ratio: 1.5, messageAlpha: 1 }]) {
      const log = callLog();
      drawTank(log.ctx, { ...scene, ...more });
      assert.deepEqual([log.calls.length, log.digest()], BEFORE[name], name);
    }
  }
});

// Draws a scene with a look whose two parts only leave their names in the log.
async function drawnWith(scene, layers) {
  const { drawTank } = await load();
  const log = callLog();
  drawTank(log.ctx, scene, { message: { at: 0.6, width: 0.5 }, ...layers(log.calls) });
  return log.calls;
}
const backdropOnly = (calls) => ({ backdrop: () => calls.push(['BACKDROP']) });
const withFish = (calls) => ({ ...backdropOnly(calls), fish: () => calls.push(['FISH']) });
const texts = (calls) => calls.filter(([name]) => name === 'fillText');

test('a look\'s backdrop takes the place of the water, the bubbles and the sand; the fish swim in front of it as they always do', async () => {
  const { drawTank } = await load();
  const scene = { ...sceneList()['every fish by day'], banner: null };
  const calls = await drawnWith(scene, backdropOnly);
  const at = calls.findIndex(([name]) => name === 'BACKDROP');
  assert.deepEqual(calls.slice(0, at), [['save']], 'the backdrop comes first, on a context as the page left it');
  assert.ok(!calls.some(([name]) => /Gradient$/.test(name)), 'no water and no sand');
  const alone = callLog();
  drawTank(alone.ctx, scene);
  const fishOf = (list) => list.slice(list.findIndex(([name]) => name === 'translate') - 1);
  assert.ok(fishOf(calls).length > 2000);
  assert.deepEqual(fishOf(calls), fishOf(alone.calls), 'the same fish, in the same places');
});

test('a look with fish of its own draws them in place of the sprites', async () => {
  const calls = await drawnWith({ ...sceneList()['every fish by day'], banner: null }, withFish);
  assert.deepEqual(calls.map(([name]) => name).filter((name) => /^[A-Z]+$/.test(name)), ['BACKDROP', 'FISH']);
  assert.ok(!calls.some(([name]) => name === 'fill'), 'no sprite');
});

test('the empty tank\'s text and the banner are drawn last, over the look, whether it has fish or not', async () => {
  const empty = sceneList()['an empty tank'];
  const { EMPTY_TITLE, EMPTY_HINT } = await load();
  for (const layers of [backdropOnly, withFish]) {
    const calls = await drawnWith(empty, layers);
    assert.deepEqual(texts(calls).map(([, text]) => text), [EMPTY_TITLE, EMPTY_HINT, 'Made by a newer addon']);
    assert.ok(calls.findIndex(([name]) => name === 'BACKDROP') < calls.findIndex(([name]) => name === 'fillText'));
    assert.ok(!calls.some(([name]) => name === 'FISH'));
    const busy = await drawnWith({ ...empty, ...everyFish() }, layers);
    assert.deepEqual(texts(busy).map(([, text]) => text), ['Made by a newer addon']);
    assert.equal(busy.findLastIndex(([name]) => name === 'FISH' || name === 'fill') < busy.findIndex(([name]) => name === 'fillText'), true);
    const water = await drawnWith({ ...empty, ...everyFish(), waterOnly: true, banner: null }, layers);
    assert.deepEqual([texts(water).length, water.filter(([name]) => name === 'FISH' || name === 'fill').length], [0, 0], 'no fish yet, and nothing said');
  }
});

test('a look says where the text has room: how far down and how wide, as shares of the tank', async () => {
  const empty = { ...sceneList()['an empty tank on a large display'], width: 960, height: 600 };
  const [title, hint] = texts(await drawnWith(empty, backdropOnly));
  assert.deepEqual(title.slice(2), [480, 360, 480]);
  assert.deepEqual([hint[2], hint[4]], [480, 480]);
  assert.ok(hint[3] > 360 + 28, `${hint[3]}: under the title`);
  // In a small window it takes the room it needs to be read, as it does without a look.
  for (const [width, room] of [[600, 300], [400, 240], [240, 216]]) {
    assert.deepEqual(texts(await drawnWith({ ...empty, width, height: 160 }, backdropOnly)).map((call) => call[4]), [room, room], `${width}`);
  }
});

test('where the room ends too soon the second line moves up to the first, and then both do; without a look nothing moves', async () => {
  const { drawTank } = await load();
  const lines = (height, message) => {
    const log = callLog();
    drawTank(log.ctx, { ...sceneList()['an empty tank on a large display'], width: 960, height }, message && { backdrop() {}, message });
    return texts(log.calls).map((call) => Number(call[3].toFixed(3)));
  };
  // At 600 the first line is 28 tall and the second 18; at 30 they are 13 and 11.
  assert.deepEqual(lines(600, { at: 0.6, width: 0.5 }), [360, 399.2]);
  assert.deepEqual(lines(600, { at: 0.6, bottom: 0.7, width: 0.5 }), [360, 399.2], 'there is room');
  assert.deepEqual(lines(600, { at: 0.6, bottom: 0.665, width: 0.5 }), [360, 390], 'it ends at 399');
  assert.deepEqual(lines(600, { at: 0.6, bottom: 0.64, width: 0.5 }), [352, 375], 'it ends at 384, and they stand 23 apart at least');
  assert.deepEqual(lines(30), [12.6, 30.8], 'a very low window');
});

test('the text can fade, by itself, and is not drawn at all once it is gone', async () => {
  const { drawTank } = await load();
  const alphas = (messageAlpha, layers) => {
    const log = callLog();
    drawTank(log.ctx, { ...sceneList()['an empty tank'], messageAlpha }, layers);
    let alpha = 1;
    const saved = [];
    const seen = [];
    for (const [name, value] of log.calls) {
      if (name === 'save') saved.push(alpha);
      if (name === 'restore') alpha = saved.pop();
      if (name === 'globalAlpha =') alpha = value;
      if (name === 'fillText') seen.push([value, alpha]);
    }
    return seen.map(([text, a]) => [text.slice(0, 5), a]);
  };
  for (const layers of [undefined, { backdrop() {}, message: { at: 0.6, width: 0.5 } }]) {
    assert.deepEqual(alphas(0.25, layers), [['No fi', 0.25], ['Catch', 0.25], ['Made ', 1]]);
    assert.deepEqual(alphas(0, layers), [['Made ', 1]], 'the banner stays');
  }
});
