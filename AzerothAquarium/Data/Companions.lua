-- The seven helpers of the tank. Implements docs/design/brief.md#decided-brief-2026-12-01, points 2 and 5. Prices, gates and jobs
-- are K59's (docs/design/gdd.md:238, :525-535), read out of Data/Constants.lua, so there is one copy of each. Used by
-- Sim/Companions.lua. Pure data; the TOC loads it after Data/Constants.lua.
local _, ns = ...

-- TUNABLE [T]: rules that no document gives. Provisional defaults. Neither has a number.
local TUNE = {
  provisional = true,
  -- How often the steward feeds and the gleaner collects: in every step that the caller makes (Companions.step).
  -- What a clock does while its companion is out of its slot: it stands still and keeps what it has, so a change of companions
  --   costs no progress and gains none.
}

local K59 = {}
for _, row in ipairs(ns.K.K59.companions) do K59[row.name] = row end
local steward, gleaner, croaker, tender = K59["Turtle steward"], K59["Murloc gleaner"], K59["Croaker"], K59["Kelp tender"]
local seer, valet, spirit = K59["Ray seer"], K59["Makrura valet"], K59["Tide spirit"]

-- One row a companion:
--   id       what the save holds, so it never changes, and no row is ever taken out. It is no text for the screen
--   display  its creature display, from docs/research/wow-assets.md ("wa" here). One of the client's own tables only (DB2) waits
--            for probe P4 to be seen
--   held     true for one without a sourced display yet. It does its job all the same, as an icon (gdd.md:525)
--   price    Glimmer to join, once. 0 for the two that nobody buys
--   needs    the roads to it: any one of these numbers of Companions.status's ctx is enough
--   rung     the rung that ships it (docs/design/gdd.md section 14: :929, :959)
--   every    the played seconds in a slot after which its time comes round
--   effects  what it changes while it is in a slot, in K59's units (Companions.effects)
--   livery, outfit  later looks, none yet: gdd.md:537, and docs/design/owner-forks.md:305-307 (V30, still to be designed)
ns.CompanionsData = {
  TUNE = TUNE,
  slotRungs = { 2, 6, 6, 6 }, -- the rung that ships each of K25's slots: gdd.md:929, :959
  list = {
    { id = "steward", display = 1244, price = steward.glimmer, needs = { level = steward.keeper }, rung = 2 }, -- wa:506
    { id = "gleaner", display = 15369, price = gleaner.glimmer, needs = { level = gleaner.keeper }, rung = 2 }, -- wa:519, DB2
    { id = "croaker", display = 6296, price = 0, needs = { level = croaker.keeper }, rung = 6, -- wa:501
      every = croaker.extraMoteEveryMin * 60 },
    { id = "tender", display = 129945, price = tender.glimmer, needs = { level = tender.keeper }, rung = 6, -- wa:527, DB2
      effects = { spawnTime = tender.spawnTime, roe = tender.roe } },
    { id = "seer", held = true, price = 0, needs = { pagesAtOne = seer.codexPagesAtOneStar }, rung = 6, -- gdd.md:533
      every = seer.revealEveryHours * 3600 },
    { id = "valet", display = 2835, price = valet.glimmer, rung = 6, -- wa:522
      needs = { level = valet.keeper, relicSets = valet.orRelicSets },
      effects = { comfort = valet.comfort, setBonus = valet.setBonus } },
    { id = "spirit", display = 4907, price = spirit.glimmer, needs = { level = spirit.keeper }, rung = 6, -- wa:117
      effects = { visitorRolls = spirit.visitorRolls } },
  },
  byID = {},
}
for _, row in ipairs(ns.CompanionsData.list) do
  row.livery, row.outfit = {}, {}
  ns.CompanionsData.byID[row.id] = row
end
