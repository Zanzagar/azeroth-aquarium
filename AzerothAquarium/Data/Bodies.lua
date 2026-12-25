-- Which creature body each species swims as: the body map of docs/design/gdd.md:661-673.
-- Implements docs/design/owner-forks.md#decided-look-fallback-2026-12-01. Pure data, no WoW API. Stub-verified only.
--   ns.Bodies[itemID] -> { display, scale, src }, or { icon = true } for a species that has no body and stays its icon
--       display: a creature display ID. src: the line of the research that names it.
--       scale: the species' base scale, which Sim/Look multiplies by the grade's. 1.0 where the design's table has none.
-- An item without a row is drawn as its icon. The one raw fish without a row is Oil Covered Fish 6458 (ffish:225), which the
-- design's table leaves out. A Bloated fish has none either: it has its parent's body (gdd.md:271).
-- Each item's comment gives its line in docs/research/forever-fishing.md ("ffish"). Data/Catalog.lua has every one of them.
-- Data/Visuals.lua is another table, for the renderer of the first test tank and the desktop viewer. Nothing is shared.
local _, ns = ...

-- TUNABLE: a number that no document gives. A provisional default.
local TUNE = {
  -- gdd.md:671 says "scaled small" and no more. At 0.6 the shark is as long as a Frenzy at 1.0: 6.31 x 0.85 x 0.6 against
  -- 2.55 x 1.25 (body lengths and display scales: Data/Visuals.lua).
  smallShark = 0.6,
}

local Bodies = {}
ns.Bodies = Bodies

local function body(display, src, species)
  for item, scale in pairs(species) do Bodies[item] = { display = display, scale = scale, src = src } end
end

-- The small fish (Fish.m2)
body(4878, "docs/research/wow-assets.md:494", {
  [6291] = 0.7, -- ffish:180 Brilliant Smallfish
  [6303] = 0.8, -- ffish:181 Slitherskin Mackerel
  [21071] = 0.8, -- ffish:186 Sagefish
  [21153] = 1.0, -- ffish:191 Greater Sagefish
  [8365] = 1.1, -- ffish:190 Mithril Head Trout
  [6361] = 1.1, -- ffish:183 Rainbow Fin Albacore
  [13760] = 1.2, -- ffish:196 Sunscale Salmon
  [13889] = 1.3, -- ffish:198 Whitescale Salmon
  [19807] = 0.9, -- ffish:304 Speckled Tastyfish
})
-- The Frenzy in blue, yellow and red
body(245, "docs/research/wow-assets.md:497", {
  [6317] = 1.0, -- ffish:184 Loch Frenzy
  [6362] = 1.0, -- ffish:189 Rockscale Cod
  [13759] = 1.0, -- ffish:195 Nightfin Snapper
  [13754] = 1.4, -- ffish:193 Glossy Mightfish
  [19803] = 1.0, -- ffish:304 Blue Striped Racer
})
body(7449, "docs/research/wow-assets.md:498", {
  [6289] = 1.0, -- ffish:182 Longjaw Mud Snapper
  [6308] = 1.0, -- ffish:185 Bristle Whisker Catfish
  [4603] = 1.0, -- ffish:192 Spotted Yellowtail
  [13756] = 1.0, -- ffish:197 Summer Bass
})
body(15234, "docs/research/wow-assets.md:499", {
  [13758] = 1.0, -- ffish:194 Redgill
  [6359] = 1.0, -- ffish:203 Firefin Snapper
})
-- The piranha
body(143514, "docs/research/wow-assets.md:495", {
  [6522] = 1.0, -- ffish:188 Deviate Fish
  [6358] = 1.0, -- ffish:203 Oily Blackmouth
  [13890] = 1.3, -- ffish:200 Plated Armorfish
})
-- The lionfish
body(149177, "docs/research/wow-assets.md:496", {
  [251524] = 1.0, -- ffish:187 Whimsyfin
  [19805] = 1.0, -- ffish:304 Keefer's Angelfish
  [19806] = 1.0, -- ffish:304 Dezian Queenfish
})
-- The mana ray, as a flatfish
body(130113, "docs/research/wow-assets.md:514", {
  [8959] = 0.35, -- ffish:204 Spinefin Halibut
})
-- The sea snake, as an eel
body(142288, "docs/research/wow-assets.md:515", {
  [13422] = 1.0, -- ffish:201 Stonescale Eel
  [13757] = 1.0, -- ffish:202 Lightning Eel
})
-- The brown shark
body(12193, "docs/research/wow-assets.md:510", {
  [13893] = TUNE.smallShark, -- ffish:199 Large Raw Mightfish
})
-- The vermilion crab
body(1938, "docs/research/wow-assets.md:504", {
  [13888] = 1.0, -- ffish:199 Darkclaw Lobster
})

-- No squid among the client's creatures (docs/research/wow-assets.md:53), so its icon stands for it.
Bodies[13755] = { icon = true } -- ffish:197 Winter Squid
