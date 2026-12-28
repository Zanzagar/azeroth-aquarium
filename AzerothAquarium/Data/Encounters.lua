-- The dungeon fights: which one is the last of its dungeon, what its first win brings, and which IDs are one boss. Implements
-- docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01: "real quests, dungeon clears and reputations unlock rare decor,
-- visitors and themes". The rules are K65 (docs/design/gdd.md:244, :560) and K71 (docs/design/depths-and-shores.md:104).
-- Pure data; the TOC may load it anywhere in Data.
--   ns.Encounters[map] = { final, others, relic, src }, by the dungeon's instance ID. nil for a map without a row
--       final   the encounter IDs of its last fight, or nil: no document names it, so nothing counts as a clear there.
--               It was picked by hand and never by OrderIndex, whose highest is not the last boss
--               (docs/research/instance-signals.md:142)
--       others  its other bosses that have several IDs: a list of { id, ..., src = }, or nil. A boss with one ID needs no entry
--       relic   there with every final: { theme, pieces, visitor, held }
--               theme    a text of ours, which never changes: the id of its set in ns.DecorData, and what ns.Visitors has in
--                        ctx.relics
--               pieces   two of { id = the fileID of its model, held, src }
--               visitor  { id = its row in ns.VisitorsData, held, src }
--               held     true for a part without a sourced ID, which then has none; and for a relic that is all such parts
--       src     where final's IDs come from, or for a row without one why the others are here
--   ns.Encounters.key(id) -> the one ID that stands for the boss, the lowest of its IDs; id itself for any other encounter.
--       It is in saves (ns.Bank)
-- `key` is a field beside the maps, so pairs() meets it too.
-- A boss has up to three IDs, a set for each difficulty, and which of them the client sends is not known before probe P26. A line
-- of the client's table is one of its CSV export, the header being line 1; one boss is what has one name on one map there:
--   DungeonEncounter https://wago.tools/db2/DungeonEncounter/csv?build=1.60.1.71139 (sha256 8e0b39eacaef229c083dff18ad4926ccf8fd3babd586ac0a2300586bb00ad245)
local _, ns = ...

local GDD, DEPTHS = "docs/design/gdd.md:", "docs/design/depths-and-shores.md:"
local ASSETS, BOSSES, SIGNALS = "docs/research/wow-assets.md:", "docs/research/instances-and-bosses.md:", "docs/research/instance-signals.md:"
local function client(lines) return "https://wago.tools/db2/DungeonEncounter/csv?build=1.60.1.71139, lines " .. lines end

-- A part of a relic that no document gives an ID for, and a relic that is all such parts.
local function unknown() return { held = true, src = GDD .. 244 } end
local function heldRelic(theme)
  return { theme = theme, held = true, pieces = { unknown(), unknown() }, visitor = unknown() }
end

local Encounters = {
  -- Blackfathom Deeps: Aku'mai
  [48] = { final = { 2910, 2767, 2891 }, src = DEPTHS .. 192, others = {
    { 2916, 2761, 2697, src = DEPTHS .. 192 }, -- Ghamoo-ra
    { 2915, 2762, 2699, src = DEPTHS .. 192 }, -- Lady Sarevess
    { 2914, 2763, 2704, src = DEPTHS .. 192 }, -- Gelihast; "Geilhast" in two of the client's three rows
    { 2913, 2764, 2710, src = client("248, 194, 166") }, -- Lorgus Jett
    { 2912, 2765, src = DEPTHS .. 192 }, -- Old Serra'kis
    { 2911, 2766, 2825, src = client("246, 196, 242") }, -- Twilight Lord Kelris
  }, relic = { theme = "blackfathom", pieces = {
    { id = 201452, src = ASSETS .. 311 }, -- the naga priestess statue
    { held = true, src = GDD .. 514 },
  }, visitor = { held = true, src = GDD .. 560 } } }, -- a siren
  -- The Drowned City: Min'loth the Serpent
  [2970] = { final = { 3479 }, src = BOSSES .. 106, relic = heldRelic("drownedCity") },
  -- Wailing Caverns: Mutanus the Devourer
  [43] = { final = { 592 }, src = BOSSES .. 117, relic = heldRelic("wailingCaverns") },
  -- Blackmaw Hold: Varrox Bleakhoof, although the Unbound Spirit has a higher OrderIndex
  [2974] = { final = { 3334 }, src = SIGNALS .. 142, relic = heldRelic("blackmawHold") },
  -- Krol'dok Stronghold: Overseer Mugg. The creature that instances-and-bosses.md gives him is the one whose death completes this
  -- dungeon for the client's own challenge (instance-signals.md:192)
  [3039] = { final = { 3451 }, src = BOSSES .. 317, relic = heldRelic("kroldok") },

  -- Two dungeons more whose bosses have several IDs (depths-and-shores.md:557)
  [90] = { src = DEPTHS .. 557, others = { -- Gnomeregan
    { 2768, 2925, src = client("198, 252") }, -- Grubbis
    { 2769, 2928, src = client("199, 254") }, -- Viscous Fallout
    { 2770, 2927, src = client("200, 253") }, -- Electrocutioner 6000
    { 2771, 2899, src = client("201, 244") }, -- Crowd Pummeler 9-60
    { 2772, 2940, src = client("202, 256") }, -- Mekgineer Thermaplugg
  } },
  -- Sunken Temple. Not 2955, 2957 and 2958: each of those fights has two bosses at once
  [109] = { src = DEPTHS .. 557, others = {
    { 3582, 2814, 2952, src = client("334, 241, 257") }, -- Atal'alarion
    { 3583, 492, 2956, src = client("335, 77, 261") }, -- Avatar of Hakkar
    { 3584, 493, 2959, src = client("336, 78, 264") }, -- Shade of Eranikus
    { 3585, 491, src = client("337, 76") }, -- Hazzas
    { 3586, 490, src = client("338, 75") }, -- Morphaz
    { 3587, 487, src = client("339, 73") }, -- Weaver
    { 3588, 486, src = client("340, 72") }, -- Dreamscythe
    { 3589, 488, src = client("341, 74") }, -- Jammal'an the Prophet
  } },
}
ns.Encounters = Encounters

local keyOf = {}
local function enter(ids)
  local key = math.min(unpack(ids))
  for _, id in ipairs(ids) do keyOf[id] = key end
end
for _, row in pairs(Encounters) do
  if row.final then enter(row.final) end
  for _, ids in ipairs(row.others or {}) do enter(ids) end
end

function Encounters.key(id) return keyOf[id] or id end
