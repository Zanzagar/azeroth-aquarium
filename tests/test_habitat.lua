-- Sim/Habitat.lua: where a fish may live, and what the water and the hour do to what it makes
-- (docs/design/brief.md#decided-brief-2026-12-01; the rules are K62 and docs/design/gdd.md:498-502).
-- Evidence tier: stub-verified. Pure arithmetic held against the document; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Core/Util.lua", "Sim/Genetics.lua", "Sim/Rolls.lua", "Sim/Resident.lua",
  "Sim/Production.lua", "Sim/Talents.lua", "Sim/Habitat.lua", "Data/Constants.lua",
  "Data/Genes.lua", "Data/Species.lua", "Data/Talents.lua", "Data/Chambers.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Habitat = ns.Habitat

-- Rows as Species.of gives them, reduced to what a habitat asks about. No water: the species has no sourced one.
local FRESH = { id = 990001, water = "fresh" }
local SALT = { id = 990002, water = "salt" }
local UNSOURCED = { id = 990003 }
-- The fish of the three special waters (gdd.md:492-494), with the fields time, wild and court of the Codex track.
local NIGHTFIN = { id = 13759, water = "fresh", time = "night" } -- docs/research/forever-fishing.md:195 (ffish below)
local SUNSCALE = { id = 13760, water = "fresh", time = "day" } -- ffish:196
local STONESCALE = { id = 13422, water = "salt", wild = true } -- ffish:201, an eel
local DEVIATE = { id = 6522, wild = true } -- ffish:188
local ANGELFISH = { id = 19805, court = true } -- ffish:102, a tournament fish

-- The two copies of Water affinity, as a genome of ns.Genes.defs holds them.
local PLAIN_FRESH, PLAIN_SALT = { "fresh", "fresh" }, { "salt", "salt" }

-- One fish in one chamber: whether it may be put there, and what the water leaves of its production. talents: what
-- Talents.effects gives.
local function check(species, affinity, chamber, ok, rate, talents)
  local what = species.id .. " in " .. chamber
  local got, reason = Habitat.mayStock(species, affinity, chamber)
  T.eq(got, ok, what)
  T.eq(reason, not ok and "water" or nil, what)
  T.near(Habitat.rate(species, affinity, chamber, talents), rate, 1e-9, what)
end

T.describe("A species", function()
  -- gdd.md:499-501 and the table at :488-494.
  T.it("is at home in every water that is its own", function()
    local function homes(species)
      local ids = {}
      for _, row in ipairs(ns.Chambers.rows) do
        local isHome = Habitat.native(species, row.id)
        T.eq(type(isHome), "boolean")
        if isHome then ids[#ids + 1] = row.id end
      end
      return table.concat(ids, " ")
    end
    T.eq(homes(FRESH), "brook")
    T.eq(homes(SALT), "saltreach")
    T.eq(homes(UNSOURCED), "brook saltreach")
    T.eq(homes(NIGHTFIN), "brook grotto")
    T.eq(homes(SUNSCALE), "brook")
    T.eq(homes(STONESCALE), "saltreach wildwater")
    T.eq(homes(DEVIATE), "brook saltreach wildwater")
    T.eq(homes(ANGELFISH), "brook saltreach court")
  end)
end)

T.describe("Fresh and salt water", function()
  T.it("is home to a species that is sourced there", function()
    check(FRESH, PLAIN_FRESH, "brook", true, 1)
    check(SALT, PLAIN_SALT, "saltreach", true, 1)
  end)

  -- gdd.md:500: "The wrong salinity can't be stocked unless Water affinity allows it, and then pays x0.9". One copy is
  -- enough, on either side: the trait is codominant (gdd.md:421).
  T.it("takes a species of the other kind only with an affinity for this water, at x0.9", function()
    check(FRESH, PLAIN_FRESH, "saltreach", nil, 0.9)
    check(FRESH, { "fresh", "salt" }, "saltreach", true, 0.9)
    check(FRESH, { "salt", "fresh" }, "saltreach", true, 0.9)
    check(SALT, PLAIN_SALT, "brook", nil, 0.9)
    check(SALT, { "salt", "fresh" }, "brook", true, 0.9)
    check(SALT, { "fresh", "salt" }, "brook", true, 0.9)
    check(SALT, PLAIN_FRESH, "brook", true, 0.9)
  end)

  T.it("opens to no other affinity, nor to a fish whose traits nobody can read", function()
    check(FRESH, { "fresh", "twilight" }, "saltreach", nil, 0.9)
    check(FRESH, { "w4", "w4" }, "saltreach", nil, 0.9)
    check(SALT, { "twilight", "salt" }, "brook", nil, 0.9)
    check(SALT, nil, "brook", nil, 0.9)
    check(SALT, nil, "saltreach", true, 1)
  end)

  -- gdd.md:499: "an unsourced species is accepted in a fresh or salt chamber without penalty until confirmed".
  T.it("takes a species with no sourced water in both, without a penalty", function()
    for _, affinity in ipairs({ PLAIN_FRESH, PLAIN_SALT, { "fresh", "salt" }, { "twilight", "w4" } }) do
      check(UNSOURCED, affinity, "brook", true, 1)
      check(UNSOURCED, affinity, "saltreach", true, 1)
    end
    check(UNSOURCED, nil, "brook", true, 1)
    check(UNSOURCED, nil, "saltreach", true, 1)
  end)
end)

T.describe("The three special waters", function()
  T.it("are home to their own fish", function()
    check(NIGHTFIN, PLAIN_FRESH, "grotto", true, 1)
    check(DEVIATE, PLAIN_FRESH, "wildwater", true, 1)
    check(STONESCALE, PLAIN_SALT, "wildwater", true, 1)
    check(ANGELFISH, PLAIN_FRESH, "court", true, 1)
  end)

  T.it("are no home to the fish of another one, nor to a day fish", function()
    check(NIGHTFIN, PLAIN_FRESH, "wildwater", true, 0.9)
    check(NIGHTFIN, PLAIN_FRESH, "court", true, 0.9)
    check(SUNSCALE, PLAIN_FRESH, "grotto", true, 0.9)
    check(DEVIATE, PLAIN_FRESH, "grotto", true, 0.9)
    check(DEVIATE, PLAIN_FRESH, "court", true, 0.9)
    check(ANGELFISH, PLAIN_FRESH, "grotto", true, 0.9)
    check(ANGELFISH, PLAIN_FRESH, "wildwater", true, 0.9)
  end)

  -- [T], an open question to the owner: no document says who else may live there.
  T.it("take every other fish at x0.9, whether or not its own water is known", function()
    for _, chamber in ipairs({ "grotto", "wildwater", "court" }) do
      check(FRESH, PLAIN_FRESH, chamber, true, 0.9)
      check(SALT, PLAIN_SALT, chamber, true, 0.9)
      check(UNSOURCED, PLAIN_FRESH, chamber, true, 0.9)
      check(SALT, nil, chamber, true, 0.9)
    end
  end)

  T.it("leave their fish at home in the salinity it is sourced in as well", function()
    check(NIGHTFIN, PLAIN_FRESH, "brook", true, 1)
    check(NIGHTFIN, PLAIN_FRESH, "saltreach", nil, 0.9)
    check(STONESCALE, PLAIN_SALT, "saltreach", true, 1)
    check(STONESCALE, PLAIN_SALT, "brook", nil, 0.9)
    check(DEVIATE, PLAIN_FRESH, "brook", true, 1)
    check(DEVIATE, PLAIN_FRESH, "saltreach", true, 1)
  end)

  -- [T] gdd.md:421 calls a fish with an affinity "Content in a second water type". The Grotto alone has one of its own.
  T.it("are a full home to a fish with a twilight affinity, in the Grotto alone", function()
    check(FRESH, { "fresh", "twilight" }, "grotto", true, 1)
    check(SALT, { "twilight", "salt" }, "grotto", true, 1)
    check(FRESH, { "fresh", "twilight" }, "wildwater", true, 0.9)
    check(FRESH, { "twilight", "twilight" }, "court", true, 0.9)
    check(FRESH, { "fresh", "salt" }, "grotto", true, 0.9)
  end)

  -- The strict reading, if the owner wants it: one word a chamber, and the fish that live there already keep their rate.
  T.it("can be kept for their own fish, one by one", function()
    local open, special = Habitat.TUNABLE.everyFish, { twilight = "grotto", wild = "wildwater", court = "court" }
    for water in pairs(special) do
      open[water] = false
      local ok, err = pcall(function()
        for otherWater, other in pairs(special) do check(FRESH, PLAIN_FRESH, other, otherWater ~= water or nil, 0.9) end
        check(NIGHTFIN, PLAIN_FRESH, "grotto", true, 1)
        check(FRESH, { "fresh", "twilight" }, "grotto", true, 1)
        check(DEVIATE, PLAIN_FRESH, "wildwater", true, 1)
        check(ANGELFISH, PLAIN_FRESH, "court", true, 1)
      end)
      open[water] = true
      if not ok then error(err, 0) end
    end
  end)
end)

-- docs/design/keepers-path.md:206: "wrong salinity x0.95, not x0.9". Chambers come with rung 6 (docs/design/gdd.md:959).
T.describe("Habitat Lore", function()
  local LORE = ns.Talents.effects({ habitatLore = 1, tidyShoals = 3 }, 6)

  T.it("leaves x0.95 to a fish in the wrong water", function()
    check(FRESH, { "fresh", "salt" }, "saltreach", true, 0.95, LORE)
    check(SALT, PLAIN_SALT, "brook", nil, 0.95, LORE)
    check(FRESH, PLAIN_FRESH, "court", true, 0.95, LORE)
  end)

  T.it("adds nothing to a fish at home", function()
    check(FRESH, PLAIN_FRESH, "brook", true, 1, LORE)
    check(NIGHTFIN, PLAIN_FRESH, "grotto", true, 1, LORE)
    check(FRESH, { "fresh", "twilight" }, "grotto", true, 1, LORE)
  end)

  T.it("is needed for it", function()
    check(SALT, PLAIN_SALT, "brook", nil, 0.9, ns.Talents.effects({ tidyShoals = 3 }, 6))
    check(SALT, PLAIN_SALT, "brook", nil, 0.9, {})
  end)
end)

-- A fish in a chamber as ns.Production.rates takes it, with its species. Alone unless `others` says who is there.
local function fish(id, species, temperament)
  return { id = id, species = species, facts = { item = species.id, temperament = temperament or "Curious" } }
end

local function bonus(one, chamber, isDay, expected, others, talents)
  local got = Habitat.bonus(one, chamber, { isDay = isDay, talents = talents, others = others or {} })
  T.near(got, expected, 1e-9, one.species.id .. " in " .. chamber .. (isDay and " by day" or " by night"))
end

T.describe("The hour", function()
  local DAY, NIGHT = true, false

  T.it("pays a night fish x1.25 by night, and in the Twilight Grotto at all hours", function()
    bonus(fish(1, NIGHTFIN), "brook", NIGHT, 1.25)
    bonus(fish(1, NIGHTFIN), "brook", DAY, 1)
    bonus(fish(1, NIGHTFIN), "grotto", DAY, 1.25)
    bonus(fish(1, NIGHTFIN), "grotto", NIGHT, 1.25) -- once, not twice
    bonus(fish(1, NIGHTFIN), "wildwater", DAY, 1)
    bonus(fish(1, NIGHTFIN), "court", NIGHT, 1.25)
  end)

  T.it("pays a day fish x1.25 by day alone, wherever it lives", function()
    bonus(fish(1, SUNSCALE), "brook", DAY, 1.25)
    bonus(fish(1, SUNSCALE), "brook", NIGHT, 1)
    bonus(fish(1, SUNSCALE), "grotto", NIGHT, 1)
    bonus(fish(1, SUNSCALE), "grotto", DAY, 1.25)
  end)

  -- docs/research/forever-fishing.md:363: a "preference". The rows are the real ones, so that a time in them fails here.
  T.it("pays nothing to the two species that only prefer a time", function()
    for _, id in ipairs({ 13890, 13757 }) do -- Plated Armorfish, Lightning Eel: ffish:200, :202
      for _, chamber in ipairs({ "brook", "saltreach", "grotto", "wildwater" }) do
        bonus(fish(1, (ns.Species.of(id))), chamber, DAY, 1)
        bonus(fish(1, (ns.Species.of(id))), chamber, NIGHT, 1)
      end
    end
  end)
end)

T.describe("Shoaling", function()
  local ONE = fish(1, FRESH, "Shoaling")
  local TIDY = ns.Talents.effects({ tidyShoals = 3, habitatLore = 1 }, 6)

  local function shoals(one, others, expected, rate, talents)
    T.eq(Habitat.shoals(one, others), expected)
    bonus(one, "brook", true, rate, others, talents)
  end

  T.it("pays x1.05 beside at least one other of its own species", function()
    shoals(ONE, { fish(2, FRESH, "Shoaling") }, true, 1.05)
    shoals(ONE, { fish(2, SALT, "Shoaling"), fish(3, FRESH, "Shoaling"), fish(4, FRESH, "Shoaling") }, true, 1.05)
  end)

  T.it("pays nothing to a fish that is alone or among other species", function()
    shoals(ONE, {}, false, 1)
    shoals(ONE, { fish(2, SALT, "Shoaling"), fish(3, UNSOURCED, "Shoaling") }, false, 1)
  end)

  -- Its own temperament decides (docs/design/gdd.md:416), so its kin may have any.
  T.it("is the fish's own temperament, not that of its kin", function()
    local placid = fish(2, FRESH, "Placid")
    shoals(ONE, { placid }, true, 1.05)
    shoals(placid, { ONE }, false, 1)
  end)

  T.it("never takes the fish for its own kin, so the whole chamber may be passed", function()
    shoals(ONE, { ONE }, false, 1)
    shoals(ONE, { fish(1, FRESH, "Shoaling") }, false, 1) -- a copy of its row is still the same fish
    shoals(ONE, { ONE, fish(2, FRESH, "Ornery") }, true, 1.05)
  end)

  -- docs/design/keepers-path.md:206: "Shoaling +1 % a rank (3)".
  T.it("gains a point with each rank of Tidy Shoals, while it shoals", function()
    local kin = { fish(2, FRESH, "Placid") }
    shoals(ONE, kin, true, 1.06, ns.Talents.effects({ tidyShoals = 1 }, 6))
    shoals(ONE, kin, true, 1.08, TIDY)
    shoals(ONE, {}, false, 1, TIDY)
    shoals(kin[1], { ONE }, false, 1, TIDY)
    shoals(ONE, kin, true, 1.05, {})
  end)

  T.it("multiplies with the hour", function()
    local one, kin = fish(1, NIGHTFIN, "Shoaling"), { fish(2, NIGHTFIN) }
    bonus(one, "brook", false, 1.3125, kin)
    bonus(one, "brook", false, 1.35, kin, TIDY)
    bonus(one, "brook", true, 1.05, kin)
  end)
end)

-- Records as Living Barrel saves them (docs/design/living-barrel.md section 1), read by its own ns.Resident and ns.Genetics.
T.describe("A resident of Living Barrel", function()
  local function resident(id, item, changes)
    local genome = ns.Genetics.newGenome(ns.Genes.defs, ns.Rolls.newStream(id))
    genome.temperament, genome.water = { "Shoaling", "Ornery" }, { "salt", "salt" }
    for locus, copies in pairs(changes or {}) do genome[locus] = copies end
    local r = { item = item, at = "brook", grade = 3, w = 300, q = 1, traits = ns.Genetics.serialize(ns.Genes.defs, genome), stage = 3, flags = 0 }
    T.eq(ns.Resident.check(r), true, "a record that Living Barrel keeps")
    local affinity = ns.Genetics.deserialize(ns.Genes.defs, r.traits).water
    return { id = id, species = ns.Species.of(item), facts = ns.Resident.facts(r) }, affinity
  end

  -- A coastal fish that lived in Brookwater before there was a Saltreach: nobody asks mayStock for it.
  T.it("keeps its place in the wrong water and makes x0.9 there", function()
    local mackerel, affinity = resident(1, 6303) -- ffish:181, coastal by :172
    T.eq(Habitat.mayStock(mackerel.species, affinity, "brook"), nil)
    T.near(Habitat.rate(mackerel.species, affinity, "brook"), 0.9)
    bonus(mackerel, "brook", true, 1.05, { mackerel, (resident(2, 6303, { temperament = { "Placid", "Ornery" } })) })
    T.eq(Habitat.mayStock(mackerel.species, (select(2, resident(3, 6303, { water = { "salt", "fresh" } }))), "brook"), true)
  end)

  T.it("has the rate of its water apart from the bonus of the hour", function()
    T.near(Habitat.rate(NIGHTFIN, { "fresh", "salt" }, "saltreach"), 0.9)
    bonus(fish(1, NIGHTFIN), "saltreach", false, 1.25)
  end)

  -- docs/design/gdd.md:185: a seasonal fish makes 0. Its numbers are those of any other fish, and make nothing of it.
  T.it("still makes nothing if it is seasonal", function()
    local bass, affinity = resident(1, 13756) -- ffish:197, open sea by :174
    local kin = { (resident(2, 13756)) }
    T.near(Habitat.rate(bass.species, affinity, "saltreach"), 1)
    T.near(Habitat.rate(bass.species, affinity, "brook"), 0.9)
    bonus(bass, "saltreach", true, 1.05, kin)
    T.eq(ns.Production.own(bass.facts), 0)
  end)
end)
