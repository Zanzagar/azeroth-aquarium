-- Which cooked items are fish dishes: cooking one gives a free serving and counts for the Feat From Line to Pan.
-- Implements docs/design/owner-forks.md#decided-food-pantry-2026-12-01: "Cooking a real dish is only observed, never consumed,
-- and grants a free serving". What it gives is K52 (docs/design/gdd.md:231). Pure data: who hears that something was cooked, and
-- pays, is not here.
-- A dish is what a Cooking recipe makes from a fish of Data/Species.lua, by the Forever client's own tables. Each src is the line
-- of docs/research/cooked-fish.md that has the dish and its fish.
local _, ns = ...

-- TUNABLE: a small rule that no document gives. Provisional default.
local TUNABLE = {
  provisional = true,
  specklefin = 4603, -- the one dish of two kinds of fish counts as the fish it takes most of: 12 of these, and 3 of 6362
}

local function dish(fish, line) return { fish = fish, src = "docs/research/cooked-fish.md:" .. line } end

-- { [the dish's itemID] = { fish = the species' itemID, src } }. An item without a row is no fish dish.
ns.Dishes = {
  [787] = dish(6303, 27), -- Slitherskin Mackerel: Raw Slitherskin Mackerel
  [6290] = dish(6291, 28), -- Brilliant Smallfish: Raw Brilliant Smallfish
  [4592] = dish(6289, 29), -- Longjaw Mud Snapper: Raw Longjaw Mud Snapper
  [5095] = dish(6361, 30), -- Rainbow Fin Albacore: Raw Rainbow Fin Albacore
  [6316] = dish(6317, 31), -- Loch Frenzy Delight: Raw Loch Frenzy
  [21072] = dish(21071, 32), -- Smoked Sagefish: Raw Sagefish
  [6657] = dish(6522, 33), -- Savory Deviate Delight: Deviate Fish
  [251525] = dish(251524, 34), -- Savory Whimsyfin Delight: Whimsyfin
  [4593] = dish(6308, 35), -- Bristle Whisker Catfish: Raw Bristle Whisker Catfish
  [4594] = dish(6362, 36), -- Rockscale Cod: Raw Rockscale Cod
  [8364] = dish(8365, 37), -- Mithril Head Trout: Raw Mithril Head Trout
  [21217] = dish(21153, 38), -- Sagefish Delight: Raw Greater Sagefish
  [8957] = dish(8959, 39), -- Spinefin Halibut: Raw Spinefin Halibut
  [6887] = dish(4603, 40), -- Spotted Yellowtail: Raw Spotted Yellowtail
  [13927] = dish(13754, 41), -- Cooked Glossy Mightfish: Raw Glossy Mightfish
  [13930] = dish(13758, 42), -- Filet of Redgill: Raw Redgill
  [286152] = dish(13890, 43), -- Plated Armorfish: Raw Plated Armorfish
  [13928] = dish(13755, 44), -- Grilled Squid: Raw Winter Squid
  [13929] = dish(13756, 45), -- Hot Smoked Bass: Raw Summer Bass
  [13931] = dish(13759, 46), -- Nightfin Soup: Raw Nightfin Snapper
  [13932] = dish(13760, 47), -- Poached Sunscale Salmon: Raw Sunscale Salmon
  [13933] = dish(13888, 48), -- Lobster Stew: Darkclaw Lobster
  [13934] = dish(13893, 49), -- Mightfish Steak: Large Raw Mightfish
  [13935] = dish(13889, 50), -- Baked Salmon: Raw Whitescale Salmon
  [238641] = dish(TUNABLE.specklefin, 51), -- Specklefin Feast: Raw Spotted Yellowtail
  [238642] = dish(13888, 52), -- Grand Lobster Banquet: Darkclaw Lobster
  [232436] = dish(13888, 53), -- Darkclaw Bisque: Darkclaw Lobster
  [232438] = dish(13758, 54), -- Smoked Redgill: Raw Redgill
}
