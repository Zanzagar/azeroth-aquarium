-- Habitat: in which chambers a fish may live, and what the water, the hour and its own kind do to what it makes. Pure.
-- Implements docs/design/brief.md#decided-brief-2026-12-01 ("expanding the tank in both mechanics and thematics"). The rules
-- are K62 and docs/design/gdd.md:492-502; the chambers and their waters are ns.Chambers. It saves and changes nothing.
--
-- species = the row of ns.Species.of, with the fields of the Codex track: time = "night" or "day" for a fish that is caught
--   at that time alone (one that only prefers a time has none), wild = true for the Wildwater Basin's, court = true for the
--   Tidal Court's. A species can be at home in several waters.
-- affinity = the two copies of the fish's Water affinity, the `water` of its genome (ns.Genetics.deserialize with
--   ns.Genes.defs), or nil if nobody can read its traits. One copy is enough: the trait is codominant (gdd.md:421).
-- chamber = an id of ns.Chambers. The Reserve has no water and is never asked about.
-- talents = what ns.Talents.effects gives, not the ranks; nil for none.
-- fish = { id, species, facts = ns.Resident.facts }: what ns.Production.rates takes, with its species.
--   Habitat.native(species, chamber) -> whether the species is at home there. One with no sourced water counts as at home in fresh
--       and in salt water until it is confirmed (gdd.md:499)
--   Habitat.mayStock(species, affinity, chamber) -> true, or nil and "water". For a new placement only: a fish that lives
--       somewhere stays, whatever this says (docs/design/owner-forks.md#decided-fish-care-2026-12-01)
--   Habitat.rate(species, affinity, chamber, talents) -> 1, or 0.9 in a water that is not its own, or 0.95 with Habitat Lore
--       (docs/design/keepers-path.md:206). It stands outside K42's cap
--   Habitat.shoals(fish, others) -> whether it is a Shoaling fish with another of its species beside it. others: the fish of its
--       chamber, with or without itself
--   Habitat.bonus(fish, chamber, ctx) -> the hour times Shoaling, 1 or more. The caller puts it under K42's cap with the other
--       bonuses. ctx = { isDay = the client's C_DateAndTime.IsDayTime (gdd.md:501), talents, others }
local _, ns = ...

local Habitat = {}
ns.Habitat = Habitat

-- TUNABLE [T]: what no document gives. Provisional defaults, by the water of a chamber.
Habitat.TUNABLE = {
  provisional = true,
  -- OWNER QUESTION: who else may live in the three special waters. gdd.md:500 bars the wrong salinity alone, so every fish may,
  -- and makes what one in the wrong salinity does. false keeps a water for its own fish and for those with an affinity for it.
  everyFish = { twilight = true, wild = true, court = true },
  -- Where an affinity makes a full home: gdd.md:421 calls such a fish "Content in a second water type", and K62 takes a tenth
  -- from it in the wrong salinity alone.
  carrierAtHome = { twilight = true },
}

local function waterOf(chamber) return ns.Chambers.byID[chamber].water end

local function carries(affinity, water) return affinity ~= nil and (affinity[1] == water or affinity[2] == water) end

function Habitat.native(species, chamber)
  local water = waterOf(chamber)
  if water == "fresh" or water == "salt" then return (species.water or water) == water end
  if water == "twilight" then return species.time == "night" end
  return species[water] == true -- wild and court
end

function Habitat.mayStock(species, affinity, chamber)
  local water = waterOf(chamber)
  if Habitat.native(species, chamber) or carries(affinity, water) or Habitat.TUNABLE.everyFish[water] then return true end
  return nil, "water"
end

-- OWNER QUESTION: what becomes of a coastal fish that Living Barrel let into Brookwater. It stays and makes x0.9, like a carrier.
-- Only this function knows of that: another answer goes here.
function Habitat.rate(species, affinity, chamber, talents)
  local K62, water = ns.K.K62, waterOf(chamber)
  if Habitat.native(species, chamber) then return K62.native end
  if Habitat.TUNABLE.carrierAtHome[water] and carries(affinity, water) then return K62.native end
  return K62.wrongSalinity + (talents and talents.wrongSalinity or 0)
end

-- A night fish in the Grotto has its bonus at all hours, and once.
local function hour(species, chamber, isDay)
  local K62 = ns.K.K62
  if species.time == "night" and waterOf(chamber) == "twilight" then return K62.nightInGrotto end
  return species.time == (isDay and "day" or "night") and K62.timeOfDay or 1
end

function Habitat.shoals(fish, others)
  if fish.facts.temperament ~= "Shoaling" then return false end
  for _, other in ipairs(others) do
    if other.id ~= fish.id and other.facts.item == fish.facts.item then return true end
  end
  return false
end

function Habitat.bonus(fish, chamber, ctx)
  local shoaling = 0
  if Habitat.shoals(fish, ctx.others) then
    shoaling = ns.K.K62.shoaling + (ctx.talents and ctx.talents.shoaling or 0)
  end
  return hour(fish.species, chamber, ctx.isDay) * (1 + shoaling)
end
