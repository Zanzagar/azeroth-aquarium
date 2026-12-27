'use strict';
// One tank across several displays (src/renderer/look/panes.js): which part of it a page shows, for displays of any size,
// scale and shape, and how what may not be cut keeps off the lines between them. Evidence: WSL-verified numbers.
const test = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const { near } = require('../helpers/look-near.js');

const load = () => import(path.resolve(__dirname, '../../src/renderer/look/panes.js'));
// The part that main puts into a page's address (src/main/displays.js, planWindows).
const partOf = async (shapes, own) => (await load()).partFrom(new URLSearchParams({ panes: shapes.join(), pane: String(own) }));

const OWNER = ['2560x1440', '2560x1440'];

test('a page whose address names no panes shows a whole tank', async () => {
  const { partFrom } = await load();
  for (const search of ['', '?night=1', '?night=1&water=1']) assert.equal(partFrom(new URLSearchParams(search)), null);
});

test('the owner\'s two displays are the two halves of a tank of 32 to 9', async () => {
  const { spanOf } = await load();
  const size = { width: 2560, height: 1440 };
  const half = (own, left) => ({ own, edges: [0, 16 / 9, 32 / 9], whole: 32 / 9, spread: 2, width: 5120, left, across: 2560, wide: 1440 });
  near(spanOf(await partOf(OWNER, 0), size), half(0, 0), 1e-9);
  near(spanOf(await partOf(OWNER, 1), size), half(1, 2560), 1e-9);
});

test('every display shows the whole height of the water, and where one ends the next begins, whatever their sizes, scales and shapes', async () => {
  const { spanOf } = await load();
  // The pages' own sizes, in their own pixels: 4K at 225 %, 1080p, portrait, 32:9 at 150 %, and 3:2 at 225 %.
  const shapes = ['3840x2160', '1920x1080', '1080x1920', '5120x1440', '2256x1504'];
  const pages = [{ width: 1707, height: 960 }, { width: 1920, height: 1080 }, { width: 1080, height: 1920 }, { width: 3413, height: 960 }, { width: 1003, height: 668 }];
  const spans = await Promise.all(pages.map(async (page, i) => spanOf(await partOf(shapes, i), page)));
  for (const [i, { own, edges, whole, spread, left, across, wide, width }] of spans.entries()) {
    assert.deepEqual([own, edges, whole, spread], [i, spans[0].edges, spans[0].whole, spans[0].spread], 'the very same numbers on every page');
    assert.equal(across, pages[i].width);
    near([left / wide, (left + across) / wide, width / wide], [edges[i], edges[i + 1], whole], 1e-9, 'a page is a whole number of pixels wide, and still shows just its part');
    near(wide / pages[i].height, 1, 2e-3, 'so its picture is hardly wider or narrower than high');
  }
  near(spans[0].whole, 16 / 9 + 16 / 9 + 9 / 16 + 32 / 9 + 1.5, 1e-9);
});

test('the tank is as many tanks wide as its widest display fits into it, and a display higher than it is wide counts as a square one', async () => {
  const { spanOf } = await load();
  for (const [shapes, spread] of [[OWNER, 2], [['1920x1080', '1920x1080', '1920x1080'], 3], [['1920x1080', '1080x1920'], 1 + 81 / 256],
    [['1080x1920', '1080x1920'], 1.125], [['3440x1440', '1920x1080'], 1 + (16 / 9) / (43 / 18)], [['600x1920', '600x1920'], 1]]) {
    near(spanOf(await partOf(shapes, 0), { width: 800, height: 600 }).spread, spread, 1e-9, String(shapes));
  }
});

test('what may not be cut stands whole on the display that it would be on, as near to its place as that lets it, and smaller only where there is no room', async () => {
  const { keepWhole } = await load();
  const three = { edges: [0, 10, 20, 30] };
  for (const [x, reach, there, pane] of [[5, 1, 5, 0], [9.5, 1, 9, 0], [9.99, 1, 9, 0], [10, 1, 11, 1], [10.01, 1, 11, 1], [10.5, 1, 11, 1], [19.5, 1, 19, 1], [20.01, 1, 21, 2]]) {
    assert.deepEqual(keepWhole(three, x, reach), { x: there, pane, size: 1 }, `${x}, ${reach}`);
  }
  // At the two ends of the tank it stands where it does on one display, also when that cuts it.
  assert.deepEqual([keepWhole(three, 0.4, 1), keepWhole(three, 29.9, 1)], [{ x: 0.4, pane: 0, size: 1 }, { x: 29.9, pane: 2, size: 1 }]);
  assert.deepEqual(keepWhole({ edges: [0, 10, 12, 22] }, 10.5, 1), { x: 11, pane: 1, size: 1 });
  // Without room for its own size it stays near its place, in the inner part of the display, so that two of them do not stand in one spot.
  const narrow = { edges: [0, 10, 20, 40] };
  for (const [x, reach, there, pane, size] of [[15, 10, 15, 1, 0.5], [14, 10, 14, 1, 0.4], [16, 10, 16, 1, 0.4], [10, 10, 13, 1, 0.3], [19.9, 10, 17, 1, 0.3], [4, 10, 4, 0, 0.4], [0.5, 6, 3, 0, 0.5], [39, 20, 34, 2, 0.3]]) {
    near(keepWhole(narrow, x, reach), { x: there, pane, size }, 1e-9, `${x}, ${reach}`);
  }
});
