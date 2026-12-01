-- Creature display IDs to test in the client with /aquarium models (no arguments).
-- Source: docs/research/wow-assets.md §3.1. Every ID was checked against WoW Forever build
-- 1.60.1.71139's CreatureDisplayInfo + CreatureModelData DB2 tables (wago.tools, product wowf).
-- `curator = true` marks IDs that Curator, a working Forever addon, draws with
-- SetModelByCreatureDisplayID; those are the strongest candidates. Labels are our own names.
local _, ns = ...

ns.ModelCandidates = {
  -- Fish bodies
  { id = 4878, label = "small fish (Fish.m2, baked)", curator = true },
  { id = 149177, label = "lionfish (fishpterois_blue)" },
  { id = 143514, label = "piranha (FishPiranha01)" },
  { id = 245, label = "frenzy blue", curator = true },
  { id = 705, label = "frenzy blue 2", curator = true },
  { id = 15234, label = "frenzy red", curator = true },
  { id = 143191, label = "frenzy red (Forever)" },
  { id = 7449, label = "frenzy yellow", curator = true },
  { id = 143192, label = "frenzy yellow (Forever)" },
  { id = 12192, label = "shark blue", curator = true },
  { id = 12193, label = "shark brown", curator = true },
  { id = 2851, label = "hammerhead blue", curator = true },
  { id = 143835, label = "toothless shark", curator = true },
  { id = 130113, label = "mana ray", curator = true },
  { id = 142288, label = "sea snake" },
  { id = 138221, label = "sea serpent" },
  { id = 4591, label = "orca" },
  -- Shelled and amphibious residents
  { id = 1244, label = "sea turtle", curator = true },
  { id = 5126, label = "sea turtle blue", curator = true },
  { id = 4829, label = "sea turtle grey", curator = true },
  { id = 5026, label = "sea turtle red", curator = true },
  { id = 2307, label = "sea turtle white", curator = true },
  { id = 16259, label = "turtle green" },
  { id = 16361, label = "turtle black" },
  { id = 979, label = "crab sapphire", curator = true },
  { id = 1307, label = "crab vermillion", curator = true },
  { id = 342, label = "crab bronze", curator = true },
  { id = 981, label = "crab ivory", curator = true },
  { id = 147042, label = "crab dark diamond (Forever)" },
  { id = 901, label = "frog brown spots", curator = true },
  { id = 6296, label = "frog blue spots", curator = true },
  { id = 1924, label = "frog orange", curator = true },
  { id = 6297, label = "frog tropical", curator = true },
  -- Murlocs and kin (visitors / companions)
  { id = 15369, label = "baby murloc blue" },
  { id = 15394, label = "baby murloc green" },
  { id = 15395, label = "baby murloc orange" },
  { id = 15396, label = "baby murloc pink" },
  { id = 15397, label = "baby murloc purple" },
  { id = 15398, label = "baby murloc white" },
  { id = 144096, label = "baby murloc (Forever)" },
  { id = 385, label = "murloc", curator = true },
  { id = 391, label = "murloc blue", curator = true },
  { id = 144022, label = "murloc blue-black", curator = true },
  { id = 144023, label = "gilgoblin", curator = true },
  { id = 1818, label = "makrura red", curator = true },
  { id = 2835, label = "makrura blue-green", curator = true },
  -- Rare visitors / spectacle
  { id = 4762, label = "naga black", curator = true },
  { id = 4972, label = "siren aqua", curator = true },
  { id = 144487, label = "naga lord", curator = true },
  { id = 994, label = "threshadon aqua", curator = true },
  { id = 867, label = "threshadon green", curator = true },
  { id = 800, label = "hydra blue", curator = true },
  { id = 525, label = "water elemental", curator = true },
  { id = 129945, label = "kelp elemental" },
  { id = 170, label = "sea giant", curator = true },
}

-- One known-good body for the benchmark: frenzy blue, drawn by Curator in Forever.
ns.BENCH_DISPLAY_ID = 245
