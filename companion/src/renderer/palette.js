// Every colour the tank page draws, and where each comes from (asap-plan.md section 3.3; ui-style.md section 1, Rule 3:
// our own art takes its colours from Blizzard's palette, never from hand-typed RGB). draw.js takes colours from here
// only. Derived colours are blends of the sourced ones, and each blend's share is our own design value, named below.

// GlobalColor, the client's DB2 colour table, build 1.60.1.71139: each entry is the row's ID and its Color, a signed
// 32-bit ARGB integer, as written in GlobalColor_71139.csv (the wago.tools export behind docs/research/blizzlike-ui.md
// lines 163-173 and 352, and ui-style.md section 1's palette table).
const GLOBAL_COLOR = {
  NORMAL_FONT_COLOR: [1, -11776], // ui-style.md section 1: titles and labels
  HIGHLIGHT_FONT_COLOR: [3, -1], // ui-style.md section 1: values and body text
  RED_FONT_COLOR: [4, -57312], // ui-style.md section 1: errors
  ITEM_POOR_COLOR: [112, -6447715],
  ITEM_STANDARD_COLOR: [113, -1],
  ITEM_GOOD_COLOR: [114, -14745856],
  ITEM_EPIC_COLOR: [116, -6081042],
  ITEM_LEGENDARY_COLOR: [117, -32768],
  ITEM_SUPERIOR_COLOR: [120, -16748323],
};

// A GlobalColor value as #RRGGBB (its alpha byte is FF for every row used here).
const argbHex = (argb) => `#${((argb >>> 0) & 0xffffff).toString(16).padStart(6, '0').toUpperCase()}`;
const global = (name) => argbHex(GLOBAL_COLOR[name][1]);

// Item quality 0-5, the colours the game shows on item names: the defaults behind
// ColorManager.GetColorDataForItemQuality(q), which builds ITEM_QUALITY_COLORS from C_ColorOverrides.GetColorForQuality
// (Forever UI source Blizzard_Colors/Mainline/ColorManager.lua:19-26), the colours ui-style.md section 1 gives the
// tank. [I]: that these rows are C_ColorOverrides' defaults is inferred, because its C side is not readable. Not
// BAG_ITEM_QUALITY_COLORS (Blizzard_Colors/Mainline/ColorConstants.lua:21-30), whose rows 69-73 are bag-slot borders.
export const QUALITY_COLORS = Object.freeze([
  global('ITEM_POOR_COLOR'), // q 0, row 112: #9D9D9D
  global('ITEM_STANDARD_COLOR'), // q 1, row 113: #FFFFFF
  global('ITEM_GOOD_COLOR'), // q 2, row 114: #1EFF00
  global('ITEM_SUPERIOR_COLOR'), // q 3, row 120: #0070DD
  global('ITEM_EPIC_COLOR'), // q 4, row 116: #A335EE
  global('ITEM_LEGENDARY_COLOR'), // q 5, row 117: #FF8000
]);

export const FONT_COLORS = Object.freeze({
  normal: global('NORMAL_FONT_COLOR'), // #FFD200
  highlight: global('HIGHLIGHT_FONT_COLOR'), // #FFFFFF
  red: global('RED_FONT_COLOR'), // #FF2020
  // The shadow of GameFontNormal and its relatives: black, offset (1, -1) in WoW's y-up space, from
  // SystemFont_Shadow_Med1 (Forever UI source Blizzard_Fonts_Shared/Shared/Fonts.xml:275-283), which GameFontNormal
  // inherits (Blizzard_Fonts_Shared/Shared/FontStyles.xml:50). ui-style.md section 4, item 11: labels over water are
  // shadowed.
  shadow: '#000000',
});

// [r, g, b] in 0-255 and back.
const rgbOf = (hex) => [1, 3, 5].map((i) => parseInt(hex.slice(i, i + 2), 16));
const hexOf = (rgb) => `#${rgb.map((v) => Math.round(v).toString(16).padStart(2, '0')).join('').toUpperCase()}`;
// mix(a, b, share): colour a with `share` of colour b blended in.
const mix = (a, b, share) => hexOf(rgbOf(a).map((v, i) => v * (1 - share) + rgbOf(b)[i] * share));
const darken = (hex, factor) => hexOf(rgbOf(hex).map((v) => v * factor));
const rgba = (hex, alpha) => `rgba(${rgbOf(hex).join(', ')}, ${alpha})`;

// The in-game tank's water (AzerothAquarium/UI/TankWindow.lua:153-154): a vertical gradient from
// CreateColor(0.02, 0.10, 0.20) at the bottom to CreateColor(0.10, 0.38, 0.55) at the top ("darker at depth", line 149).
const unitHex = (r, g, b) => hexOf([r, g, b].map((v) => v * 255));
const DAY_WATER = { top: unitHex(0.10, 0.38, 0.55), bottom: unitHex(0.02, 0.10, 0.20) };

// Our own design values.
const NIGHT_DIM = 0.4; // the screensaver's night: the day water and sand at 40% brightness
const BODY_WATER = 0.35; // a fish's body: its quality colour with 35% of the water blended in
const FIN_WATER = 0.6; // its fins and markings: 60% water, so they read as thinner than the body
const SAND_WATER = { top: 0.55, bottom: 0.75 }; // sand: NORMAL_FONT_COLOR's gold seen through the deep water
const BUBBLE_ALPHA = { rim: 0.5, fill: 0.15 }; // bubbles: HIGHLIGHT_FONT_COLOR's white, mostly clear

export const WATER = Object.freeze({
  day: Object.freeze({ ...DAY_WATER }),
  night: Object.freeze({ top: darken(DAY_WATER.top, NIGHT_DIM), bottom: darken(DAY_WATER.bottom, NIGHT_DIM) }),
});

function sceneOf(night) {
  const water = night ? WATER.night : WATER.day;
  const sand = (share) => (night ? darken(mix(FONT_COLORS.normal, DAY_WATER.bottom, share), NIGHT_DIM)
    : mix(FONT_COLORS.normal, DAY_WATER.bottom, share));
  return Object.freeze({
    waterTop: water.top,
    waterBottom: water.bottom,
    sandTop: sand(SAND_WATER.top),
    sandBottom: sand(SAND_WATER.bottom),
    bubbleRim: rgba(FONT_COLORS.highlight, BUBBLE_ALPHA.rim),
    bubbleFill: rgba(FONT_COLORS.highlight, BUBBLE_ALPHA.fill),
  });
}

const SCENE = Object.freeze({ day: sceneOf(false), night: sceneOf(true) });

// sceneColors(night) -> { waterTop, waterBottom, sandTop, sandBottom, bubbleRim, bubbleFill }
export const sceneColors = (night) => (night ? SCENE.night : SCENE.day);

function fishOf(q, night) {
  const water = night ? WATER.night : WATER.day;
  const middle = mix(water.top, water.bottom, 0.5);
  return Object.freeze({
    body: mix(QUALITY_COLORS[q], middle, BODY_WATER),
    fin: mix(QUALITY_COLORS[q], middle, FIN_WATER),
    eye: water.bottom,
  });
}

const FISH = Object.freeze({
  day: Object.freeze(QUALITY_COLORS.map((_, q) => fishOf(q, false))),
  night: Object.freeze(QUALITY_COLORS.map((_, q) => fishOf(q, true))),
});

// Quality as Appendix B's writer reads it: a whole number from 0 to 5, Common (1) when missing.
function qualityIndex(q) {
  const n = Math.floor(Number(q));
  return Number.isFinite(n) ? Math.min(5, Math.max(0, n)) : 1;
}

// fishColors(q, night) -> { body, fin, eye }
export const fishColors = (q, night) => (night ? FISH.night : FISH.day)[qualityIndex(q)];
