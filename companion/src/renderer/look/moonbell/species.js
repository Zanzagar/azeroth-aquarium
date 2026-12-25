// Which Moonbell HD shape each catchable fish wears, in which colours and at what pace
// (docs/design/owner-forks.md#decided-spyglass-moonbell-hd-2026-12-25): one row for each of the 41 fish of
// AzerothAquarium/Data/Catalog.lua. The study sculpted twelve of them, and those wear their own model and painting. Each
// of the others borrows the nearest finished shape in a plain coat of its own colours, so it is never shown as a fish the
// player did not catch. An item this table does not know gets a plain generic fish.

import { buildFish, motionOf } from './fish-mesh.js';
import { freezeColours, mix, PIGMENTS } from './fish-parts.js';

const { gold, white, red, green, blue, violet, orange, deep, ink, aqua, jade, wine, sky, cream, bronze, mint, ruby, night,
  ice } = PIGMENTS;

// The model for each body, by the item ID of the fish it was sculpted for.
const MODEL_FOR = Object.freeze({
  smallfish: 6291, 'bloated smallfish': 6643, squid: 13755, lobster: 13888, catfish: 6308, snapper: 6359, eel: 13757,
  armorfish: 13890, nightfin: 13759, albacore: 6361, whimsyfin: 251524, halibut: 8959,
  // Bodies nobody has sculpted yet, each with the finished shape that comes nearest: a frenzy and a mightfish are as deep
  // as the snapper, a salmon is as slender as the albacore.
  frenzy: 6359, mightfish: 6359, salmon: 6361,
});

// How fast each model beats its tail, or its arms or legs: 1 is one beat in 1 1/3 seconds. These are the study's own
// paces (the list in repaint() of art/moonbell-hd/page.html), which it kept by place in its tank and we keep by model.
const PACE = Object.freeze({
  6291: 1.19, 6643: 0.81, 13755: 0.91, 13888: 0.77, 6308: 0.92, 6359: 1.22, 13757: 1.05, 13890: 0.89, 13759: 0.96,
  6361: 1.18, 251524: 0.82, 8959: 0.77,
});
const BLOATED_PACE = PACE[6643] / PACE[6291]; // a full belly slows every fish as it slows the study's Smallfish

const row = (item, body, model, rest) => Object.freeze({ item, body, model, motion: motionOf(model), ...rest });

// A fish the study modelled. colours is null: it wears the study's own painting.
const own = (item, body) => row(item, body, MODEL_FOR[body], { borrowed: false, colours: null, speed: PACE[MODEL_FOR[body]] });

// A fish in a borrowed shape. `borrowed` marks the row for the later slice that gives the fish its final look.
const borrows = (item, body, colours, slowed = 1) => row(item, body, MODEL_FOR[body],
  { borrowed: true, colours: freezeColours(colours), speed: PACE[MODEL_FOR[body]] * slowed });

// A Bloated fish: its parent's colours, stretched paler over a full belly.
const bloated = (item, body, coat) => borrows(item, body, {
  ...coat, belly: mix(coat.belly, white, 0.5), side: mix(coat.side, cream, 0.4), back: mix(coat.back, cream, 0.25),
}, BLOATED_PACE);

// The plain coats, each our own idea of the fish's name, mixed from the study's pigments and from nothing in the game's
// icons. A coat has its belly, side and back, its fins from root to tip, its trim (fin rays, barbels, plate rims and the
// gill's edge) and its iris.
const rock = mix(mix(white, ink, 0.5), bronze, 0.25); // weathered stone
const sage = mix(mix(jade, bronze, 0.3), white, 0.2); // a dusty sage leaf

// Slitherskin: slippery sea green over wet silver.
const MACKEREL = {
  belly: mix(ice, white, 0.5), side: mix(jade, ice, 0.55), back: mix(aqua, deep, 0.55),
  fins: [mix(aqua, deep, 0.4), mint], trim: ice, iris: jade,
};
// Mud: a brown river bed, lighter where it dries.
const MUD_SNAPPER = {
  belly: mix(cream, bronze, 0.15), side: mix(bronze, cream, 0.3), back: mix(bronze, ink, 0.35),
  fins: [bronze, mix(bronze, cream, 0.45)], trim: cream, iris: gold,
};
// Loch: the cold blue of a deep mountain lake, with a frenzied red eye.
const LOCH_FRENZY = {
  belly: ice, side: mix(sky, deep, 0.3), back: mix(deep, blue, 0.35),
  fins: [deep, sky], trim: white, iris: red,
};
// Oily Blackmouth: near black, with the violet sheen of oil on water.
const BLACKMOUTH = {
  belly: mix(ink, white, 0.25), side: mix(ink, violet, 0.18), back: ink,
  fins: [ink, mix(violet, ink, 0.45)], trim: mix(night, violet, 0.4), iris: gold,
};
// Sage: the grey green of the herb.
const SAGEFISH = {
  belly: cream, side: sage, back: mix(sage, deep, 0.5),
  fins: [mix(sage, deep, 0.3), mix(sage, cream, 0.5)], trim: cream, iris: bronze,
};
// Greater Sage: the same leaf, darker and riper, edged in gold.
const GREATER_SAGEFISH = {
  belly: mix(cream, gold, 0.2), side: mix(sage, deep, 0.3), back: mix(sage, ink, 0.68),
  fins: [mix(sage, ink, 0.5), gold], trim: gold, iris: orange,
};
// Deviate: something went wrong with it. Sickly green, with violet where no fish has violet.
const DEVIATE = {
  belly: mix(green, cream, 0.7), side: mix(mix(green, gold, 0.35), deep, 0.25), back: mix(violet, ink, 0.35),
  fins: [violet, mix(violet, white, 0.4)], trim: violet, iris: red,
};
// Rockscale: grey stone, chalky at the edges of its plates.
const COD = {
  belly: mix(rock, cream, 0.6), side: rock, back: mix(rock, ink, 0.45),
  fins: [mix(rock, ink, 0.5), rock], trim: mix(rock, white, 0.35), iris: bronze,
};
// Yellowtail: yellow fins and tail on a plain silver-blue fish.
const YELLOWTAIL = {
  belly: white, side: mix(ice, sky, 0.4), back: mix(sky, ink, 0.55),
  fins: [mix(gold, bronze, 0.3), gold], trim: gold, iris: bronze,
};
// Stonescale: wet stone with a little moss along the veil.
const STONE_EEL = {
  belly: mix(rock, cream, 0.5), side: mix(rock, deep, 0.2), back: mix(rock, ink, 0.6),
  fins: [mix(rock, ink, 0.6), mix(rock, jade, 0.4)], trim: cream, iris: gold,
};
// Glossy: bright lacquer, teal over mint.
const GLOSSY_MIGHTFISH = {
  belly: mint, side: mix(aqua, blue, 0.25), back: mix(aqua, ink, 0.6),
  fins: [mix(blue, ink, 0.3), aqua], trim: white, iris: orange,
};
// Large and raw: the dark red of raw fish, heavy and plain.
const RAW_MIGHTFISH = {
  belly: cream, side: mix(wine, rock, 0.55), back: mix(wine, ink, 0.5),
  fins: [wine, mix(wine, orange, 0.4)], trim: cream, iris: gold,
};
// Summer: ripe gold under a meadow-green back.
const SUMMER_BASS = {
  belly: cream, side: mix(gold, bronze, 0.3), back: mix(mix(green, bronze, 0.5), ink, 0.35),
  fins: [bronze, mix(green, gold, 0.6)], trim: cream, iris: green,
};
// Redgill: plain steel, so that the red gill is what you see.
const REDGILL = {
  belly: ice, side: mix(ink, white, 0.62), back: mix(ink, white, 0.28),
  fins: [mix(ink, white, 0.35), wine], trim: red, iris: red,
};
// Mithril Head: a pale, blue-white metal.
const TROUT = {
  belly: white, side: mix(ice, sky, 0.25), back: mix(sky, night, 0.35),
  fins: [sky, ice], trim: ice, iris: blue,
};
// Sunscale: noon light on gold scales.
const SUNSCALE = {
  belly: cream, side: mix(gold, orange, 0.35), back: mix(orange, wine, 0.45),
  fins: [orange, gold], trim: gold, iris: ruby,
};
// Whitescale: white all over, with the pink of salmon in its fins.
const WHITESCALE = {
  belly: white, side: mix(white, ice, 0.4), back: mix(ice, night, 0.25),
  fins: [mix(red, white, 0.55), mix(red, white, 0.8)], trim: white, iris: ruby,
};
// Oil Covered: brown-black crude, thinning to amber at the edges.
const OIL_COVERED = {
  belly: mix(ink, bronze, 0.6), side: mix(ink, bronze, 0.3), back: ink,
  fins: [ink, bronze], trim: mix(bronze, gold, 0.3), iris: orange,
};
// Three Bloated fish whose parents the study painted: the parent's main colours, without its marks.
const PLAIN_ALBACORE = {
  belly: ice, side: sky, back: mix(blue, night, 0.6),
  fins: [violet, orange], trim: gold, iris: blue,
};
const PLAIN_CATFISH = {
  belly: cream, side: mix(aqua, bronze, 0.35), back: mix(aqua, deep, 0.6),
  fins: [deep, bronze], trim: bronze, iris: gold,
};
const PLAIN_FIREFIN = {
  belly: cream, side: mix(red, orange, 0.4), back: ruby,
  fins: [ruby, orange], trim: gold, iris: ruby,
};

export const SPECIES = Object.freeze([
  own(6291, 'smallfish'), // Brilliant Smallfish
  own(6643, 'bloated smallfish'), // Bloated Brilliant Smallfish
  own(6308, 'catfish'), // Bristle Whisker Catfish
  own(6359, 'snapper'), // Firefin Snapper
  own(6361, 'albacore'), // Rainbow Fin Albacore
  own(8959, 'halibut'), // Spinefin Halibut
  own(13755, 'squid'), // Winter Squid
  own(13757, 'eel'), // Lightning Eel
  own(13759, 'nightfin'), // Nightfin Snapper
  own(13888, 'lobster'), // Darkclaw Lobster
  own(13890, 'armorfish'), // Plated Armorfish
  own(251524, 'whimsyfin'), // Whimsyfin

  borrows(6303, 'albacore', MACKEREL), // Slitherskin Mackerel
  borrows(6289, 'snapper', MUD_SNAPPER), // Longjaw Mud Snapper
  borrows(4603, 'snapper', YELLOWTAIL), // Spotted Yellowtail
  borrows(6522, 'snapper', DEVIATE), // Deviate Fish
  borrows(13756, 'snapper', SUMMER_BASS), // Summer Bass
  borrows(13758, 'snapper', REDGILL), // Redgill
  borrows(6317, 'frenzy', LOCH_FRENZY), // Loch Frenzy
  borrows(6358, 'frenzy', BLACKMOUTH), // Oily Blackmouth
  borrows(13754, 'mightfish', GLOSSY_MIGHTFISH), // Glossy Mightfish
  borrows(13893, 'mightfish', RAW_MIGHTFISH), // Large Raw Mightfish
  borrows(8365, 'salmon', TROUT), // Mithril Head Trout
  borrows(13760, 'salmon', SUNSCALE), // Sunscale Salmon
  borrows(13889, 'salmon', WHITESCALE), // Whitescale Salmon
  borrows(6362, 'armorfish', COD), // Rockscale Cod
  borrows(13422, 'eel', STONE_EEL), // Stonescale Eel
  borrows(21071, 'smallfish', SAGEFISH), // Sagefish
  borrows(21153, 'smallfish', GREATER_SAGEFISH), // Greater Sagefish
  borrows(6458, 'smallfish', OIL_COVERED), // Oil Covered Fish: a smallfish, as Data/Visuals.lua draws it

  bloated(6644, 'albacore', MACKEREL), // Bloated Mackerel
  bloated(6645, 'snapper', MUD_SNAPPER), // Bloated Mud Snapper
  bloated(6646, 'albacore', PLAIN_ALBACORE), // Bloated Albacore
  bloated(6647, 'catfish', PLAIN_CATFISH), // Bloated Bristle Whisker Catfish
  bloated(8366, 'salmon', TROUT), // Bloated Mithril Head Trout
  bloated(13881, 'snapper', REDGILL), // Bloated Redgill
  bloated(13891, 'salmon', WHITESCALE), // Bloated Whitescale Salmon
  bloated(21162, 'frenzy', BLACKMOUTH), // Bloated Oily Blackmouth
  bloated(21163, 'snapper', PLAIN_FIREFIN), // Bloated Firefin Snapper
  bloated(21164, 'armorfish', COD), // Bloated Rockscale Cod
  bloated(21243, 'mightfish', GLOSSY_MIGHTFISH), // Bloated Glossy Mightfish
]);

// The fish for an item this table does not know, such as one from a newer addon: plain, and like no fish by name.
const GENERIC = row(null, 'generic', 'generic', { borrowed: false, colours: null, speed: 1 });

const BY_ITEM = new Map(SPECIES.map((species) => [species.item, species]));

// speciesOf(item) -> the item's row, or the generic fish's.
export const speciesOf = (item) => BY_ITEM.get(item) ?? GENERIC;

// createFishMeshes(detail) -> meshOf(item): each species is built once, when it is first asked for, so twins share one
// shape (buildFish in fish-mesh.js says what it holds). The shapes live as long as meshOf does.
export function createFishMeshes(detail = 'full') {
  const built = new Map();
  return function meshOf(item) {
    const species = speciesOf(item);
    if (!built.has(species)) built.set(species, buildFish(species.model, { detail, coat: species.colours }));
    return built.get(species);
  };
}
