'use strict';
// The page's colours (src/renderer/palette.js; asap-plan.md section 3.3). The expected values are written out here from
// their sources, never computed the way the palette computes them. Evidence: WSL-verified; the in-game colours they
// stand for are client-verified only by the owner's eye.
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const COMPANION = path.resolve(__dirname, '..', '..');
const loadPalette = () => import(path.join(COMPANION, 'src', 'renderer', 'palette.js'));

test('quality 0-5 take the item-quality colours of GlobalColor rows 112, 113, 114, 120, 116 and 117', async () => {
  // ITEM_POOR_COLOR, ITEM_STANDARD_COLOR, ITEM_GOOD_COLOR, ITEM_SUPERIOR_COLOR, ITEM_EPIC_COLOR, ITEM_LEGENDARY_COLOR
  // (asap-plan.md section 3.3, from GlobalColor_71139.csv), not BAG_ITEM_QUALITY_COLORS' border shades.
  const { QUALITY_COLORS } = await loadPalette();
  assert.deepEqual([...QUALITY_COLORS], ['#9D9D9D', '#FFFFFF', '#1EFF00', '#0070DD', '#A335EE', '#FF8000']);
});

test('the font colours are ui-style.md section 1\'s palette values', async () => {
  const { FONT_COLORS } = await loadPalette();
  assert.equal(FONT_COLORS.normal, '#FFD200'); // NORMAL_FONT_COLOR
  assert.equal(FONT_COLORS.highlight, '#FFFFFF'); // HIGHLIGHT_FONT_COLOR
  assert.equal(FONT_COLORS.red, '#FF2020'); // RED_FONT_COLOR
});

test('the day water is the in-game tank\'s own gradient (AzerothAquarium/UI/TankWindow.lua), darker at depth', async () => {
  // Read from the addon itself, so a change to the in-game water fails here instead of drifting. In WoW, a VERTICAL
  // gradient's first colour is its bottom and its second its top ("darker at depth", the line before it says).
  const src = fs.readFileSync(path.resolve(COMPANION, '..', 'AzerothAquarium', 'UI', 'TankWindow.lua'), 'utf8');
  const m = /SetGradient\("VERTICAL", CreateColor\(([\d.]+), ([\d.]+), ([\d.]+), 1\), CreateColor\(([\d.]+), ([\d.]+), ([\d.]+), 1\)\)/
    .exec(src);
  assert.ok(m, 'the tank window no longer has its vertical water gradient');
  const hex = (r, g, b) => `#${[r, g, b].map((v) => Math.round(Number(v) * 255).toString(16).padStart(2, '0')).join('')}`.toUpperCase();
  const { WATER } = await loadPalette();
  assert.deepEqual({ ...WATER.day }, { bottom: hex(m[1], m[2], m[3]), top: hex(m[4], m[5], m[6]) });
  assert.deepEqual({ ...WATER.day }, { bottom: '#051A33', top: '#1A618C' });
});

test('night water is the day water darkened, never lighter in any channel', async () => {
  const { WATER } = await loadPalette();
  const rgb = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
  for (const end of ['top', 'bottom']) {
    const [day, night] = [rgb(WATER.day[end]), rgb(WATER.night[end])];
    assert.ok(night.every((v, i) => v <= day[i]) && night.some((v, i) => v < day[i]), `${end}: ${WATER.night[end]}`);
  }
});

test('a fish body is its quality colour blended into the water, so no two qualities share a body colour', async () => {
  const { QUALITY_COLORS, WATER, fishColors } = await loadPalette();
  for (const night of [false, true]) {
    const bodies = [0, 1, 2, 3, 4, 5].map((q) => fishColors(q, night).body);
    assert.equal(new Set(bodies).size, 6, `night ${night}: ${bodies}`);
    for (const [q, body] of bodies.entries()) {
      assert.notEqual(body, QUALITY_COLORS[q], 'blended, not the raw quality colour');
      assert.ok(!Object.values(WATER[night ? 'night' : 'day']).includes(body), 'not the water itself');
    }
  }
  assert.deepEqual(fishColors(9, false), fishColors(5, false), 'a quality past 5 counts as 5');
  assert.deepEqual(fishColors(-2, false), fishColors(0, false), 'a quality below 0 counts as 0');
  assert.deepEqual(fishColors(undefined, false), fishColors(1, false), 'no quality counts as Common');
});
