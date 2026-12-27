-- The five chambers: the water, the deed, its key and the paid tiers of each. Implements
-- docs/design/brief.md#decided-level-progression-2026-12-01: "Levels grant talent points, tank expansions, and goals". The
-- rules are docs/design/keepers-path.md:210-216 (kp below) and docs/design/gdd.md:486-496. Levels, slots and costs are
-- read from K26 and K108 and never copied. Sim/Chamber.lua applies them. Pure data; the TOC loads it after Data/Constants.lua.
local _, ns = ...

-- A key has two ways, and either is enough (gdd.md:205). what is the caller's field that counts it, count how many it takes.
local KEYS = {
  -- Of the wild-water species, "Deviate fish, eels" (gdd.md:493), three are known today: 6522, 13422 and 13757
  -- (docs/research/forever-fishing.md:188, :201 and :202). So [T] this way asks for every one of them until there are more.
  wildwater = { { what = "wcClear", count = 1 }, { what = "wildSpecies", count = 3 } },
  court = { { what = "tournamentFish", count = 1 }, { what = "trophies", count = 5 } },
}

local function named(list, name)
  for _, each in ipairs(list) do
    if each.name == name then return each end
  end
end

-- id is what the save holds, in aquarium.chambers and in a resident's `at`, so it never changes, and nothing goes by a
-- chamber's position: the owner brought back four more areas (docs/design/owner-forks.md:310) and the Shore comes later
-- (kp:215). Brookwater's id is Living Barrel's.
local function chamber(id, name, water)
  local paid, grant = named(ns.K.K26.chambers, name), named(ns.KP.K108.deeds, name)
  local row = { id = id, name = name, water = water, tiers = {} }
  -- slots: the free ones. altLevel: with the key the deed comes that early, and at `level` it needs none. A deed with a key
  -- and no altLevel always needs the key.
  if grant then row.deed = { level = grant.keeper, altLevel = grant.orKeeper, slots = grant.slots, key = KEYS[id] } end
  for i, slots in ipairs(paid.capacity) do
    -- level: only Brookwater's frames ask for one of their own (gdd.md:205). A tier of the others asks no more than the deed.
    local level = grant and (grant.orKeeper or grant.keeper) or paid.keeper[i]
    row.tiers[i] = { slots = slots, cost = paid.cost[i], level = level }
  end
  return row
end

-- rows: { id, name, water, deed = { level, altLevel, slots, key }, tiers = { { slots, cost, level }, ... } }, in the order of
-- the tabs. Brookwater has no deed: it is there from the start. A chamber's saved level is the number of its tier, and
-- 0 for the deed alone.
ns.Chambers = {
  rows = {
    chamber("brook", "Brookwater", "fresh"),
    chamber("saltreach", "Saltreach", "salt"),
    chamber("grotto", "Twilight Grotto", "twilight"),
    chamber("wildwater", "Wildwater Basin", "wild"),
    chamber("court", "Tidal Court", "court"),
  },
  byID = {},
}
for _, row in ipairs(ns.Chambers.rows) do ns.Chambers.byID[row.id] = row end
