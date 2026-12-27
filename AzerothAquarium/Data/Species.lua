-- What the sim knows of each fish: tier, water and weight range. Implements docs/design/brief.md#decided-gdd-plan-2026-12-01
-- (docs/design/gdd.md:293-294, :725). Pure data, no WoW API. IDs, zones and waters: docs/research/forever-fishing.md
-- ("ffish" here), mostly Classic data carried into Forever, so they are leads until a catch confirms them.
--   Species.of(itemID) -> row, bloated, known
--       row = { id, tier = 1 to 5, lo, hi, water = "fresh", "salt" or nil, seasonal = true or nil, wild = true or nil,
--         time = "night", "day" or nil }, lo and hi in hundredths of a pound. Every caller gets the same row, so nobody may
--         change it. wild: at home in the Wildwater Basin. time: the only time it is caught.
--       A tournament fish has court = true: at home in the Tidal Court. It has no numbers of its own yet, so its tier, lo and
--       hi are an unknown fish's.
--       bloated: itemID is a Bloated fish, and the row is its parent's.
--       known: false for an item without a row. It gets a new row of its own at each call.
--   Species.list      every raw fish's row, in ascending ID order: no tournament fish, which are trophies (gdd.md:274)
--   Species.SKEW      the exponent of the weight roll
--   Species.VERSION   one whole number for all that a roll reads of this data; it changes when any of that does
local _, ns = ...

local Species = {}
ns.Species = Species

-- TUNABLE: numbers that no document gives. Provisional defaults.
Species.TUNABLE = {
  provisional = true,
  -- Most fish are small: the middle one weighs a quarter of the way from lo to hi. It must stay the number 2:
  -- Sim/Derby.lua (branch rung/r3-guild-waters) multiplies the draw by itself and refuses any other exponent.
  skew = 2,
  unknown = { tier = 1, lo = 20, hi = 500 }, -- a small, ordinary fish until its item is reviewed into this file
  -- One row a raw fish, in ascending ID order. Each comment gives its ffish line and why it has its tier.
  -- tier: ours. gdd.md:293 names the skill bands, but no document maps six bands to five tiers. It is the lowest band among
  --   the row's own zones ("+WH-F" and "(+STV)" do not count). ffish:158-163: 1/25 and 1/75 = I, 55/150 = II,
  --   130/225 = III, 205/300 = IV, 330/425 = V.
  -- lo, hi: ours (gdd.md:725). A comment that ends in pounds names the heaviest trophy of the fish's family (ffish:270-276),
  --   and hi is that weight / 1.6, so that a Lunker, at hi x 1.2 to 1.6 (K41), weighs what the trophies do. The other
  --   ranges are guesses at the kind of fish.
  -- water: only where ffish:172-174 has a source. Every other label there is inferred (ffish:176), and a fish without one
  --   is never penalised (gdd.md:499).
  -- wild: gdd.md:493, "Deviate fish, eels". time: ffish:195-196. A fish that only prefers a time (ffish:363) has none.
  fish = {
    { id = 4603, tier = 3, lo = 600, hi = 4250 }, -- ffish:192 Spotted Yellowtail; Swamp of Sorrows 130/225; 68 lb
    { id = 6289, tier = 1, lo = 50, hi = 935, water = "fresh" }, -- ffish:182 Longjaw Mud Snapper; the capitals 1/75; water :173; 15 lb
    { id = 6291, tier = 1, lo = 10, hi = 200 }, -- ffish:180 Brilliant Smallfish; Elwynn 1/25
    { id = 6303, tier = 1, lo = 20, hi = 400, water = "salt" }, -- ffish:181 Slitherskin Mackerel; Durotar 1/25; water :172
    { id = 6308, tier = 2, lo = 200, hi = 2000, water = "fresh" }, -- ffish:185 Bristle Whisker Catfish; Duskwood 55/150; water :173; 32 lb
    { id = 6317, tier = 1, lo = 50, hi = 700 }, -- ffish:184 Loch Frenzy; Loch Modan 1/75
    { id = 6358, tier = 1, lo = 20, hi = 450, water = "salt" }, -- ffish:203 Oily Blackmouth; Barrens 1/75; water :172
    { id = 6359, tier = 1, lo = 20, hi = 500, water = "salt" }, -- ffish:203 Firefin Snapper; Barrens 1/75; water :172
    { id = 6361, tier = 1, lo = 200, hi = 2500 }, -- ffish:183 Rainbow Fin Albacore; Westfall 1/75
    { id = 6362, tier = 3, lo = 200, hi = 2400 }, -- ffish:189 Rockscale Cod; Dustwallow 130/225
    { id = 6458, tier = 1, lo = 20, hi = 400 }, -- ffish:225 Oil Covered Fish; no zone given, "inland lakes": the tier is a guess
    { id = 6522, tier = 1, lo = 20, hi = 300, wild = true }, -- ffish:188 Deviate Fish; Barrens 1/75
    { id = 8365, tier = 3, lo = 100, hi = 1600, water = "fresh" }, -- ffish:190 Mithril Head Trout; Arathi 130/225; water :173
    { id = 8959, tier = 4, lo = 500, hi = 5000 }, -- ffish:204 Spinefin Halibut; no zone given, "higher-level waters": the tier is a guess
    { id = 13422, tier = 3, lo = 100, hi = 1800, water = "salt", wild = true }, -- ffish:201 Stonescale Eel; Stranglethorn 130/225; water :172
    { id = 13754, tier = 4, lo = 500, hi = 3000 }, -- ffish:193 Glossy Mightfish; Tanaris 205/300
    { id = 13755, tier = 1, lo = 50, hi = 900, water = "salt", seasonal = true }, -- ffish:197 Winter Squid; as 13756
    { id = 13756, tier = 1, lo = 200, hi = 2200, water = "salt", seasonal = true }, -- ffish:197 Summer Bass; no band: tier I, it makes no Glimmer (gdd.md:185); water :174
    { id = 13757, tier = 5, lo = 150, hi = 2000, wild = true }, -- ffish:202 Lightning Eel; Winterspring 330/425
    { id = 13758, tier = 4, lo = 400, hi = 3250, water = "fresh" }, -- ffish:194 Redgill; Felwood 205/300; water :173; 52 lb
    { id = 13759, tier = 4, lo = 100, hi = 1500, water = "fresh", time = "night" }, -- ffish:195 Nightfin Snapper; Felwood 205/300; water :173
    { id = 13760, tier = 4, lo = 300, hi = 2000, water = "fresh", time = "day" }, -- ffish:196 Sunscale Salmon; Moonglade 205/300; water :173; 32 lb
    { id = 13888, tier = 5, lo = 150, hi = 1375 }, -- ffish:199 Darkclaw Lobster; Bay of Storms 330/425; 22 lb
    { id = 13889, tier = 5, lo = 300, hi = 2000 }, -- ffish:198 Whitescale Salmon; Winterspring 330/425; 32 lb
    { id = 13890, tier = 5, lo = 300, hi = 2800 }, -- ffish:200 Plated Armorfish; Winterspring 330/425
    { id = 13893, tier = 5, lo = 1000, hi = 6435 }, -- ffish:199 Large Mightfish; Bay of Storms 330/425; 103 lb
    { id = 21071, tier = 1, lo = 30, hi = 500 }, -- ffish:186 Sagefish; Silverpine 1/75
    { id = 21153, tier = 3, lo = 100, hi = 1200 }, -- ffish:191 Greater Sagefish; Alterac 130/225
    { id = 251524, tier = 2, lo = 10, hi = 250 }, -- ffish:187 Whimsyfin; Redridge 55/150
  },
}
Species.SKEW = Species.TUNABLE.skew
Species.list = Species.TUNABLE.fish

-- { Bloated fish, its parent }, in ascending order: ffish:235-244. The pairs are inferred (ffish:246, gdd.md:271).
local BLOATED = {
  { 6643, 6291 }, { 6644, 6303 }, { 6645, 6289 }, { 6646, 6361 }, { 6647, 6308 }, { 8366, 8365 },
  { 13881, 13758 }, { 13891, 13889 }, { 21162, 6358 }, { 21163, 6359 }, { 21164, 6362 }, { 21243, 13754 },
}

-- The tournament fish: ffish:304, and ffish:288 for 19808. They may live in the Tidal Court (gdd.md:274, gdd.md:494). Living
-- Barrel does not know them, so a damaged save that holds one goes on as it does there only with an unknown fish's numbers.
local COURT = { 19803, 19805, 19806, 19807, 19808 }

local byID, parentOf = {}, {}
for _, row in ipairs(Species.list) do byID[row.id] = row end
for _, pair in ipairs(BLOATED) do parentOf[pair[1]] = pair[2] end

local function unknown(id)
  local u = Species.TUNABLE.unknown
  return { id = id, tier = u.tier, lo = u.lo, hi = u.hi }
end
for _, id in ipairs(COURT) do
  byID[id] = unknown(id)
  byID[id].court = true
end

function Species.of(itemID)
  local parent = parentOf[itemID]
  local row = byID[parent or itemID]
  if row then return row, parent ~= nil, true end
  return unknown(itemID), false, false
end

-- Two clients roll the same fish from the same facts only with the same data here, so a guild message can carry VERSION.
-- It says "the same" or "not the same", never which is newer. It is Rolls.murmur3, a whole number in [0, 2^32), of this
-- text: skew:tier:lo:hi (the last three of an unknown fish), then id:tier:lo:hi:water:seasonal for each row, then
-- bloated:parent for each pair, joined with ";". A water that is not known is empty; seasonal is that word or empty.
-- It does not cover what no roll reads (wild, time, court), nor Data/Pages.lua, whose home waters decide which fish can be a
-- Lunker.
local function version()
  local skew, u = Species.SKEW, Species.TUNABLE.unknown
  local parts = { table.concat({ skew, u.tier, u.lo, u.hi }, ":") }
  for _, row in ipairs(Species.list) do
    parts[#parts + 1] = table.concat({ row.id, row.tier, row.lo, row.hi, row.water or "", row.seasonal and "seasonal" or "" }, ":")
  end
  for _, pair in ipairs(BLOATED) do parts[#parts + 1] = pair[1] .. ":" .. pair[2] end
  return ns.Rolls.murmur3(table.concat(parts, ";"))
end
Species.VERSION = version()
