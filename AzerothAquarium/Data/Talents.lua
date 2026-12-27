-- The three talent trees. Implements docs/design/owner-forks.md#decided-power-from-levels-2026-12-07: "Talent points come
-- only from levels (46 at the cap)". The table is docs/design/keepers-path.md:201-208 (kp below); every value in it is
-- provisional. The rules are in Sim/Talents.lua. Pure data; the TOC loads it after Data/Constants.lua.
local _, ns = ...

-- Each node: its id, which the save holds (gdd.md:741) and which never changes; its tree, tier and ranks; and what a rank
-- gives, as the key `effect` and the amount `perRank`. No node gives XP and none gambles (kp:195).
-- * An amount is in the units of the K-row that the comment names, and is added to its value: -3 takes 3 minutes off.
-- * A key that ends in Share is added to a factor of 1 instead: -0.05 makes a price x0.95.
-- * rung is the one that ships what the node works on (docs/design/gdd.md section 14). Until then the node takes points,
--   which count toward its tier, and gives nothing (kp:196). Talents themselves come with R2.
ns.TalentsData = {
  provisional = true,
  trees = ns.K.K56.trees,

  -- TUNABLE [T]: what no document gives. Two rules of the same kind are at Talents.fee and Talents.respec.
  TUNE = {
    neverRespecDays = 30, -- a first respec costs what one costs this many days after another: K55's floor, 200 Glimmer
  },

  -- The most an effect may add up to, for its user to apply: "to 15 %" (kp:208).
  caps = { productionPerSet = 0.15 },

  nodes = {
    { id = "heartyRations", tree = "Husbandry", tier = 1, ranks = 3, effect = "mealShare", perRank = 0.05, rung = 2 }, -- K1: a meal's length
    { id = "patientWaters", tree = "Husbandry", tier = 1, ranks = 3, effect = "peckishMin", perRank = 5, rung = 2 }, -- K2: a sulk starts when it ends
    { id = "broodKeeper", tree = "Husbandry", tier = 2, ranks = 1, effect = "roe", perRank = 1, rung = 5 }, -- K18: a clutch
    { id = "gentleCurrent", tree = "Husbandry", tier = 2, ranks = 3, effect = "makingUpMin", perRank = -3, rung = 2 }, -- K3
    { id = "carefulNetting", tree = "Husbandry", tier = 2, ranks = 2, effect = "fryFedMin", perRank = 10, rung = 5 }, -- K4, for a hatched fry
    { id = "swiftFry", tree = "Husbandry", tier = 3, ranks = 1, effect = "fryCareHours", perRank = -2, rung = 5 }, -- K19: once a fry
    { id = "hardyStock", tree = "Husbandry", tier = 3, ranks = 5, effect = "frailYield", perRank = 0.03, rung = 5 }, -- K20, which is -0.15
    { id = "nurseryWing", tree = "Husbandry", tier = 4, ranks = 1, effect = "nurserySlots", perRank = 1, rung = 5 }, -- K23
    { id = "fondParents", tree = "Husbandry", tier = 4, ranks = 1, effect = "parentRestHours", perRank = -2, rung = 5 }, -- K18
    { id = "bloodlineInsight", tree = "Husbandry", tier = 4, ranks = 2, effect = "previewTraits", perRank = 1, rung = 5 }, -- gdd.md:424: hidden traits shown
    { id = "calmWaters", tree = "Husbandry", tier = 4, ranks = 2, effect = "peckishProduction", perRank = 0.1, rung = 2 }, -- K2
    { id = "lineageLore", tree = "Husbandry", tier = 5, ranks = 3, effect = "studyShare", perRank = -0.10, rung = 5 }, -- K21: its price
    { id = "mutationWatch", tree = "Husbandry", tier = 5, ranks = 3, effect = "mythicGuaranteedBy", perRank = -25, rung = 6 }, -- K17
    { id = "kindredSpawn", tree = "Husbandry", tier = 6, ranks = 1, effect = "missedClutches", perRank = -1, rung = 5 }, -- K22

    { id = "kindredWaters", tree = "Angling", tier = 1, ranks = 3, effect = "kinshipPerCatch", perRank = 0.01, rung = 2 }, -- K10
    { id = "tallTales", tree = "Angling", tier = 1, ranks = 3, effect = "rumoursHeld", perRank = 1, rung = 7 }, -- K64
    { id = "practisedEye", tree = "Angling", tier = 2, ranks = 1, effect = "prizeWithin", perRank = -5, rung = 2 }, -- K15
    { id = "steadyLine", tree = "Angling", tier = 2, ranks = 2, effect = "catchGlimmer", perRank = 1, rung = 2 }, -- K11
    { id = "longKinship", tree = "Angling", tier = 2, ranks = 3, effect = "kinshipMin", perRank = 10, rung = 2 }, -- K10
    { id = "fieldNotes", tree = "Angling", tier = 3, ranks = 3, effect = "starGlimmerShare", perRank = 0.10, rung = 2 }, -- K12
    { id = "lunkerLore", tree = "Angling", tier = 3, ranks = 2, effect = "lunkerWithin", perRank = -25, rung = 2 }, -- K15
    { id = "seasonedHand", tree = "Angling", tier = 3, ranks = 1, effect = "codexOptionalAfter", perRank = -25, rung = 2 }, -- K61
    { id = "legendsPull", tree = "Angling", tier = 4, ranks = 2, effect = "legendRollShare", perRank = 0.05, rung = 7 }, -- K40
    { id = "sheenSeeker", tree = "Angling", tier = 4, ranks = 2, effect = "sheenWithin", perRank = -25, rung = 2 }, -- K15
    { id = "trophyEye", tree = "Angling", tier = 4, ranks = 2, effect = "lunkerWeightShare", perRank = 0.05, rung = 2 }, -- K41
    { id = "homeWaters", tree = "Angling", tier = 5, ranks = 2, effect = "whileFishingMin", perRank = 5, rung = 2 }, -- K46
    { id = "patientAngler", tree = "Angling", tier = 5, ranks = 2, effect = "legendWithin", perRank = -5, rung = 7 }, -- K40
    { id = "secondChances", tree = "Angling", tier = 5, ranks = 2, effect = "getAwayCounts", perRank = 1 / 8, rung = 2 }, -- K15: 1/2 -> 5/8 -> 6/8 of a miss
    { id = "anglersInstinct", tree = "Angling", tier = 6, ranks = 1, effect = "lunkerChance", perRank = 0.001, rung = 2 }, -- K41

    { id = "deepFloor", tree = "Aquascaping", tier = 1, ranks = 3, effect = "floorShare", perRank = 0.10, rung = 2 }, -- K9
    { id = "quickHands", tree = "Aquascaping", tier = 1, ranks = 2, effect = "clickInFlight", perRank = 0.05, rung = 2 }, -- K37
    { id = "wideSweep", tree = "Aquascaping", tier = 1, ranks = 1, effect = "sweepsOffView", perRank = 1, rung = 6 }, -- K9: 1 for yes
    { id = "shrewdBuilder", tree = "Aquascaping", tier = 2, ranks = 2, effect = "chamberCostShare", perRank = -0.025, rung = 2 }, -- K26: Brookwater's frames
    { id = "welcomingWaters", tree = "Aquascaping", tier = 2, ranks = 2, effect = "visitorRollShare", perRank = 0.10, rung = 6 }, -- K30: how many rolls
    { id = "openHouse", tree = "Aquascaping", tier = 2, ranks = 2, effect = "visitorStayMin", perRank = 10, rung = 6 }, -- K30
    { id = "stallholder", tree = "Aquascaping", tier = 3, ranks = 1, effect = "stallSlots", perRank = 1, rung = 2 }, -- the daily stall: owner-forks.md V12
    { id = "comfortCraft", tree = "Aquascaping", tier = 3, ranks = 3, effect = "comfortPerLevel", perRank = 1, rung = 6 }, -- K36: for each level of a chamber
    { id = "decoratorsEye", tree = "Aquascaping", tier = 3, ranks = 2, effect = "decorCostShare", perRank = -0.05, rung = 2 }, -- K54
    { id = "tidyShoals", tree = "Aquascaping", tier = 4, ranks = 3, effect = "shoaling", perRank = 0.01, rung = 6 }, -- K62
    { id = "habitatLore", tree = "Aquascaping", tier = 4, ranks = 1, effect = "wrongSalinity", perRank = 0.05, rung = 6 }, -- K62
    { id = "lurkerWarden", tree = "Aquascaping", tier = 4, ranks = 2, effect = "lurkerPurseShare", perRank = 0.25, rung = 6 }, -- K63
    { id = "trophyHall", tree = "Aquascaping", tier = 5, ranks = 2, effect = "trophyMax", perRank = 0.02, rung = 2 }, -- K61
    { id = "grandDesign", tree = "Aquascaping", tier = 5, ranks = 2, effect = "setBonus", perRank = 0.01, rung = 6 }, -- K36
    { id = "reserveKeeper", tree = "Aquascaping", tier = 5, ranks = 2, effect = "reserveSlots", perRank = 5, rung = 2 }, -- K24
    { id = "masterAquascaper", tree = "Aquascaping", tier = 6, ranks = 1, effect = "productionPerSet", perRank = 0.03, rung = 6 }, -- K36: for each complete set
  },
}

for _, node in ipairs(ns.TalentsData.nodes) do
  node.src = ("docs/design/keepers-path.md:%d"):format(202 + node.tier) -- the document has a line a tier, from 203
end
