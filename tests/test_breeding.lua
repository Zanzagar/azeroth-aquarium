-- Sim/Breeding.lua: two fish become a clutch. Implements docs/design/owner-forks.md#decided-breeding-2026-12-01.
-- Rules: docs/design/gdd.md:427-437 and rows K3, K17, K18, K20, K22, K28, K52 and K59; talents: docs/design/keepers-path.md:204-208.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local ns = {}
for _, f in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Genetics.lua", "Sim/Resident.lua", "Sim/Breeding.lua",
  "Data/Constants.lua", "Data/Genes.lua", "Data/Species.lua" }) do
  assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
end
local Breeding, Genetics, defs = ns.Breeding, ns.Genetics, ns.Genes.defs

local PLAYED = 100000
local GLEAM = { trait = "sheen", look = "Gleam" }

-- A plain fish that carries nothing hidden, but for the pairs that `with` names.
local function genome(with)
  local g = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "0", "0" }, bounty2 = { "0", "0" },
    hardiness = { "Hardy", "Hardy" }, temperament = { "Placid", "Placid" }, sheen = { "Plain", "Plain" }, mark = { "none", "none" },
    fertility = { "1", "1" }, tempo = { "1", "1" }, water = { "fresh", "fresh" } }
  for trait, pair in pairs(with or {}) do g[trait] = pair end
  return g
end

-- An adult of the tank, as the save holds it. fields: what is different about its record.
local function fish(id, with, fields)
  local r = { item = 6291, at = "brook", grade = 3, w = 120, q = 1, traits = Genetics.serialize(defs, genome(with)), stage = 3,
    careSec = 0, fedUntil = PLAYED + 3600, makeUntil = 0, acc = 0, flags = 0, origin = { map = 37, ts = 1766000000, n = id, who = 0 } }
  for field, value in pairs(fields or {}) do r[field] = value end
  return { id = id, r = r }
end

-- What the caller knows: all is well unless `with` says otherwise. Every fish named in the tests is Content.
local function context(with)
  local ctx = { state = Breeding.newState(), defs = defs, seed = 12345, played = PLAYED,
    moods = { [11] = "content", [12] = "content", [13] = "content" }, chambers = { brook = {}, reef = {} }, free = 1, waiting = 0, room = 1,
    extras = {}, talents = {} }
  for key, value in pairs(with or {}) do ctx[key] = value end
  return ctx
end

T.describe("A pair", function()
  T.it("is two Content adults of one species in one chamber, with a free Nursery slot", function()
    local ok, why = Breeding.canPair(fish(11), fish(12), context())
    T.eq(ok, true)
    T.eq(why, nil)
  end)

  -- Each row spoils one thing alone: { reason, the second fish, the context }.
  local moods = { [11] = "content", [12] = "peckish" }
  for name, case in pairs({
    ["is not one fish with itself"] = { "same", fish(11) },
    ["is not two species"] = { "species", fish(12, nil, { item = 6317 }) },
    ["is not a fish on display and one in the Reserve"] = { "chamber", fish(12, nil, { at = "reserve" }) },
    ["has no roe, fry or juvenile in it"] = { "young", fish(12, nil, { stage = 2 }) },
    ["has no hungry fish in it"] = { "mood", fish(12), { moods = moods } },
    ["has no fish that still makes up for a sulk"] = { "mood", fish(12), { moods = { [11] = "making", [12] = "content" } } },
    ["has no resting parent in it"] = { "resting", fish(12, nil, { restUntil = PLAYED + 1 }) },
    ["has no fish whose traits nobody can read"] = { "unreadable", fish(12, nil, { traits = "damaged" }) },
    ["waits while display and Reserve are both full"] = { "room", fish(12), { room = 0 } },
    ["waits while a grown fry waits for a place"] = { "waiting", fish(12), { waiting = 1 } },
    ["waits for a free Nursery slot"] = { "slot", fish(12), { free = 0 } },
  }) do
    T.it(name, function()
      local ok, why = Breeding.canPair(fish(11), case[2], context(case[3]))
      T.falsy(ok)
      T.eq(why, case[1])
    end)
  end

  T.it("is refused for the first fish as for the second", function()
    for reason, first in pairs({ chamber = { at = "reserve" }, young = { stage = 1 }, resting = { restUntil = PLAYED + 1 },
      unreadable = { traits = "damaged" } }) do
      local ok, why = Breeding.canPair(fish(11, nil, first), fish(12), context())
      T.falsy(ok, reason)
      T.eq(why, reason)
    end
  end)

  T.it("forms in any chamber of the save, and nowhere else: not in the Reserve, the Nursery or a place nobody knows", function()
    local function why(at)
      return select(2, Breeding.canPair(fish(11, nil, { at = at }), fish(12, nil, { at = at }), context()))
    end
    T.eq(why("reef"), nil)
    for _, at in ipairs({ "reserve", "nursery", "elsewhere" }) do T.eq(why(at), "chamber", at) end
  end)

  T.it("forms again in the second its rest is over", function()
    T.eq(Breeding.canPair(fish(11, nil, { restUntil = PLAYED }), fish(12, nil, { restUntil = PLAYED }), context()), true)
  end)
end)

-- Parents that differ in every trait a roe can show, so that two clutches of theirs are hardly ever alike.
local MIXED = { hardiness = { "Hardy", "Delicate" }, temperament = { "Curious", "Ornery" }, sheen = { "Plain", "Gleam" },
  growth1 = { "0", "3" }, growth2 = { "1", "2" }, bounty1 = { "0", "2" }, fertility = { "0", "2" }, tempo = { "0", "2" } }

-- The traits strings of a clutch, in order.
local function traitsOf(spawn)
  local list = {}
  for i, roe in ipairs(spawn.roe) do list[i] = roe.traits end
  return list
end

T.describe("A spawn", function()
  T.it("is saved with its parents, its species, two played hours and its roe, and counted", function()
    local ctx = context()
    local spawn = Breeding.start(fish(11), fish(12), ctx)
    T.eq(spawn.a, 11)
    T.eq(spawn.b, 12)
    T.eq(spawn.item, 6291)
    T.eq(spawn.left, 7200)
    T.eq(#spawn.roe, 4, "roe of two parents of middling fertility")
    T.eq(#ctx.state.nursery.clutch, 1)
    T.eq(ctx.state.nursery.clutch[1], spawn, "the saved one")
    T.eq(ctx.state.nursery.spawns, 1)
  end)

  -- Saved with the clutch, because a parent can be gone for good before the roe hatch (K60).
  T.it("is one generation on from the older line of its parents, and a wild fish is the first", function()
    local function generation(first, second)
      return Breeding.start(fish(11, nil, { gen = first }), fish(12, nil, { gen = second }), context()).gen
    end
    T.eq(generation(nil, nil), 2, "two wild fish")
    T.eq(generation(4, nil), 5, "the first parent's line")
    T.eq(generation(2, 3), 4, "the second parent's line")
  end)

  T.it("comes out the same from the same facts", function()
    local first = Breeding.start(fish(11, MIXED), fish(12, MIXED), context())
    T.deepEq(first, Breeding.start(fish(11, MIXED), fish(12, MIXED), context()))
  end)

  T.it("is another one each time, for another pair and for another account", function()
    local ctx = context()
    local first = Breeding.start(fish(11, MIXED), fish(12, MIXED), ctx)
    ctx.state.nursery.clutch = {} -- its roe have hatched
    local others = { ["a second time"] = Breeding.start(fish(11, MIXED), fish(12, MIXED), ctx),
      ["another mate"] = Breeding.start(fish(11, MIXED), fish(13, MIXED), context()),
      ["another account"] = Breeding.start(fish(11, MIXED), fish(12, MIXED), context({ seed = 54321 })) }
    T.eq(ctx.state.nursery.spawns, 2)
    for name, other in pairs(others) do
      T.truthy(table.concat(traitsOf(first)) ~= table.concat(traitsOf(other)), name)
    end
  end)

  T.it("leaves another pair's spawn as it is, and stands behind it", function()
    local ctx = context({ free = 2 })
    local first = Breeding.start(fish(11, MIXED), fish(12, MIXED), ctx)
    local before = ns.Util.deepCopy(first)
    ctx.moods[14] = "content"
    local second = Breeding.start(fish(13, MIXED), fish(14, MIXED), ctx)
    T.eq(#ctx.state.nursery.clutch, 2)
    T.deepEq(ctx.state.nursery.clutch, { before, second })
  end)

  T.it("pays 20 XP when it starts, and none for a seasonal pair", function()
    local _, xp = Breeding.start(fish(11), fish(12), context())
    T.eq(xp, 20)
    local winter = { item = 13755 } -- Raw Winter Squid: docs/research/forever-fishing.md:197
    local spawn, none = Breeding.start(fish(11, nil, winter), fish(12, nil, winter), context())
    T.truthy(spawn, "a seasonal pair may spawn")
    T.eq(none, 0)
  end)

  T.it("changes nothing when the pair is refused, and says why", function()
    local ctx, a, b = context({ free = 0 }), fish(11), fish(12)
    Breeding.setGoal(ctx.state, GLEAM)
    ctx.state.pity.breed = 2
    local spawn, why = Breeding.start(a, b, ctx)
    T.eq(spawn, nil)
    T.eq(why, "slot")
    T.deepEq({ a, b }, { fish(11), fish(12) })
    T.deepEq(ctx.state, { nursery = { clutch = {}, spawns = 0, goal = GLEAM }, pity = { breed = 2 } })
  end)
end)

T.describe("The size of a clutch", function()
  -- Fertility gives each parent 2 to 6 (gdd.md:422, K18): two copies of 0, 1 or 2 on top of 2.
  local function size(copiesA, copiesB, with)
    return #Breeding.start(fish(11, { fertility = copiesA }), fish(12, { fertility = copiesB }), context(with)).roe
  end

  T.it("is the mean of what its parents bring, 2 to 6, and a half counts up", function()
    T.eq(size({ "0", "0" }, { "0", "0" }), 2)
    T.eq(size({ "2", "2" }, { "2", "2" }), 6)
    T.eq(size({ "0", "0" }, { "2", "2" }), 4)
    T.eq(size({ "0", "0" }, { "0", "1" }), 3, "2 and 3")
  end)

  T.it("grows by one roe each for Brood Keeper, the kelp tender and a premium food, to 9 at most", function()
    local least, most = { "0", "0" }, { "2", "2" }
    T.eq(size(least, least, { talents = { broodKeeper = 1 } }), 3, "Brood Keeper")
    T.eq(size(least, least, { extras = { kelpTender = true } }), 3, "kelp tender")
    T.eq(size(least, least, { extras = { premiumFood = true } }), 3, "premium food")
    T.eq(size(most, most, { talents = { broodKeeper = 1 }, extras = { kelpTender = true, premiumFood = true } }), 9)
  end)

  T.it("changes no roe that the clutch would have had without the boost", function()
    local plain = traitsOf(Breeding.start(fish(11, MIXED), fish(12, MIXED), context()))
    local boosted = traitsOf(Breeding.start(fish(11, MIXED), fish(12, MIXED), context({ extras = { premiumFood = true } })))
    T.eq(#boosted, #plain + 1)
    boosted[#boosted] = nil
    T.deepEq(boosted, plain)
  end)
end)

T.describe("The kelp tender", function()
  T.it("takes a quarter off the two hours (K59)", function()
    T.eq(Breeding.start(fish(11), fish(12), context({ extras = { kelpTender = true } })).left, 5400)
  end)
end)

T.describe("A roe", function()
  local function frail(first, second)
    local spawn, seen = Breeding.start(fish(11, nil, first), fish(12, nil, second), context()), 0
    for _, roe in ipairs(spawn.roe) do seen = seen + (roe.frail and 1 or 0) end
    T.truthy(seen == 0 or seen == #spawn.roe, "a clutch is Frail as a whole")
    return seen > 0
  end

  T.it("is Frail when its parents share a parent, whichever one it is", function()
    T.eq(frail({ p1 = 1, p2 = 2 }, { p1 = 1, p2 = 2 }), true, "full siblings")
    T.eq(frail({ p1 = 1, p2 = 2 }, { p1 = 2, p2 = 1 }), true, "full siblings, the other way round")
    T.eq(frail({ p1 = 1, p2 = 2 }, { p1 = 1, p2 = 3 }), true, "half siblings by the first")
    T.eq(frail({ p1 = 1, p2 = 2 }, { p1 = 3, p2 = 1 }), true, "half siblings by the first and the second")
    T.eq(frail({ p1 = 2, p2 = 1 }, { p1 = 1, p2 = 3 }), true, "half siblings by the second and the first")
    T.eq(frail({ p1 = 2, p2 = 1 }, { p1 = 3, p2 = 1 }), true, "half siblings by the second")
  end)

  T.it("is sound from strangers, from two wild fish and from a wild fish and a bred one", function()
    T.eq(frail({ p1 = 1, p2 = 2 }, { p1 = 3, p2 = 4 }), false, "strangers")
    T.eq(frail({}, {}), false, "wild fish, whose parents nobody knows")
    T.eq(frail({ p1 = 1, p2 = 2 }, {}), false, "one wild fish")
  end)

  -- K20: a wild outcross clears it. 8 is the flag that slice growth saves on a Frail fish.
  T.it("is sound from a Frail parent and a stranger", function()
    T.eq(frail({ p1 = 1, p2 = 2, flags = 8 }, {}), false)
  end)
end)

T.describe("The parents' rest", function()
  -- Plays a spawn to its end, one played minute at a time, with a sulk of so many minutes in the middle of it. Returns the
  -- played seconds that each parent still rests when the roe are ready, and the minutes that took.
  local function play(a, b, sulkMinutes, with)
    local ctx = context(with)
    local spawn, aquarium = Breeding.start(a, b, ctx), { residents = { [a.id] = a.r, [b.id] = b.r }, released = {} }
    local now, minute = PLAYED, 0
    repeat
      minute, now = minute + 1, now + 60
      local sulking = minute > 30 and minute <= 30 + sulkMinutes
    until Breeding.tick(spawn, 60, sulking, aquarium) or minute > 1000
    return a.r.restUntil - now, b.r.restUntil - now, minute
  end
  local HOUR = 3600
  local STARLIT, CARRIER = { mark = { "Starlit", "Starlit" } }, { mark = { "none", "Starlit" } }

  T.it("is 4 played hours from the end of the spawn", function()
    local a, b, minutes = play(fish(11), fish(12), 0)
    T.eq(minutes, 120)
    T.eq(a, 4 * HOUR)
    T.eq(b, 4 * HOUR)
  end)

  T.it("is 14 for a parent with a matched mythic pair, and 4 for a mate that only carries the mark", function()
    local a, b = play(fish(11, STARLIT), fish(12, CARRIER), 0)
    T.eq(a, 14 * HOUR)
    T.eq(b, 4 * HOUR)
  end)

  T.it("is 2 hours shorter with Fond Parents", function()
    local a, b = play(fish(11), fish(12, STARLIT), 0, { talents = { fondParents = 1 } })
    T.eq(a, 2 * HOUR)
    T.eq(b, 12 * HOUR)
  end)

  T.it("is no shorter when a sulk held the spawn, and none of it is lost to a quicker one", function()
    local a, b, minutes = play(fish(11), fish(12, STARLIT), 45)
    T.eq(minutes, 165)
    T.eq(a, 4 * HOUR)
    T.eq(b, 14 * HOUR)
    a, b, minutes = play(fish(11), fish(12), 0, { extras = { kelpTender = true } })
    T.eq(minutes, 90)
    T.eq(a, 4 * HOUR)
    T.eq(b, 4 * HOUR)
  end)

  T.it("begins for the choice of a pair when the spawn does: nobody spawns twice at once", function()
    local a, b, ctx = fish(11), fish(12), context({ free = 2 })
    Breeding.start(a, b, ctx)
    for _, mate in ipairs({ a, b }) do
      local _, why = Breeding.canPair(mate, fish(13), ctx)
      T.eq(why, "resting")
    end
  end)
end)

T.describe("The two hours of a spawn", function()
  -- A new spawn, the aquarium that holds its parents, and their records.
  local function begin()
    local a, b = fish(11), fish(12)
    return Breeding.start(a, b, context()), { residents = { [11] = a.r, [12] = b.r }, released = {} }, a.r, b.r
  end

  T.it("run down while the parents are well, to the second, and stay over", function()
    local spawn, aquarium = begin()
    T.eq(Breeding.tick(spawn, 7199, false, aquarium), false)
    T.eq(spawn.left, 1)
    T.eq(Breeding.tick(spawn, 1, false, aquarium), true)
    T.eq(Breeding.tick(spawn, 60, false, aquarium), true, "ready until they hatch")
  end)

  T.it("stand still while a parent sulks", function()
    local spawn, aquarium = begin()
    Breeding.tick(spawn, 100, false, aquarium)
    T.eq(Breeding.tick(spawn, 100000, true, aquarium), false)
    T.eq(spawn.left, 7100)
  end)

  T.it("are over once: a later sulk adds nothing to the rest", function()
    local spawn, aquarium, a = begin()
    Breeding.tick(spawn, 7200, false, aquarium)
    T.eq(Breeding.tick(spawn, 5000, true, aquarium), true)
    T.eq(a.restUntil, PLAYED + 6 * 3600)
  end)

  -- For 24 hours a released fish can come back (K60), and then it must not have rested less than its mate.
  T.it("hold the rest of a parent that was released as well, while it can still come back", function()
    local spawn, aquarium, a, b = begin()
    aquarium.residents[11], aquarium.released[1] = nil, { id = 11, r = a, at = 1766000000 }
    T.eq(Breeding.tick(spawn, 60, true, aquarium), false)
    T.eq(a.restUntil, PLAYED + 6 * 3600 + 60)
    T.eq(b.restUntil, PLAYED + 6 * 3600 + 60)
  end)

  T.it("go on for a parent that is gone for good, and hold the other's rest", function()
    local spawn, aquarium, _, b = begin()
    aquarium.residents[11], aquarium.released[1] = nil, { id = 10, r = fish(10, nil, { restUntil = PLAYED }).r, at = 1766000000 }
    T.eq(Breeding.tick(spawn, 60, true, aquarium), false)
    T.eq(b.restUntil, PLAYED + 6 * 3600 + 60)
    T.eq(aquarium.released[1].r.restUntil, PLAYED, "a fish that is no parent of this spawn")
    T.eq(Breeding.tick(spawn, 9000, false, aquarium), true, "more seconds than were left")
  end)
end)

T.describe("A copy that is passed on", function()
  T.it("mutates at the rate of the definitions", function()
    local certain = ns.Util.deepCopy(defs)
    for _, locus in ipairs(certain.loci) do
      if locus.name == "hardiness" then locus.mutation.rate = 1 end
    end
    -- Both parents have two Hardy copies, and the only other one is Delicate.
    for _, roe in ipairs(Breeding.start(fish(11), fish(12), context({ defs = certain })).roe) do
      T.eq(Genetics.express(defs, Genetics.deserialize(defs, roe.traits)).hardiness, "Delicate")
    end
  end)
end)

-- The classic pair: both carry one Gleam copy, and neither shows it.
local CARRIERS = { sheen = { "Plain", "Gleam" }, fertility = { "0", "0" } }

T.describe("The odds of a goal", function()
  T.it("are the exact ones: K17's mutation takes a quarter of a point from two carriers", function()
    -- A copy is Gleam with 0.5 x 0.99 + 0.5 x 0.01 / 2 = 0.4975, and the roe needs two.
    T.near(Breeding.odds(defs, genome(CARRIERS), genome(CARRIERS), GLEAM), 0.4975 ^ 2, 1e-12)
  end)

  T.it("are 0 for a look these parents cannot give", function()
    T.eq(Breeding.odds(defs, genome(), genome(), { trait = "mark", look = "Starlit" }), 0)
  end)

  T.it("raise for a trait that shows no look", function()
    T.raises(function() Breeding.odds(defs, genome(), genome(), { trait = "clutch", look = "6" }) end, "no look")
  end)

  T.it("show as a whole percent, a half counting up", function()
    T.eq(Breeding.percent(0.24750625), 25)
    T.eq(Breeding.percent(0.2449), 24)
    T.eq(Breeding.percent(0), 0)
    T.eq(Breeding.percent(1), 100)
  end)
end)

T.describe("A mark", function()
  T.it("never comes from a copy without one: K17's mythic mutation is a rule of its own (R6)", function()
    for _, locus in ipairs(defs.loci) do
      if locus.name == "mark" then
        for _, mark in ipairs(locus.alleles) do
          -- A roe of these two is plain unless the plain fish's own copy turned into a mark.
          T.eq(Breeding.odds(defs, genome(), genome({ mark = { mark, mark } }), { trait = "mark", look = "none" }), 1, mark)
        end
        T.eq(#locus.alleles, 16, "none and the 15 marks")
      end
    end
  end)
end)

-- Starts one spawn after the other, all in one account: a list of the clutches, and the counter after each of them.
local function series(seed, count, with, goal, parents)
  local ctx = context(with)
  ctx.seed, ctx.free = seed, count
  Breeding.setGoal(ctx.state, goal)
  local clutches, counts = {}, {}
  for i = 1, count do
    clutches[i] = Breeding.start(fish(11, parents or CARRIERS), fish(12, parents or CARRIERS), ctx).roe
    counts[i] = ctx.state.pity.breed or 0
  end
  return clutches, counts, ctx.state
end

local function shows(roe, goal)
  return Genetics.express(defs, Genetics.deserialize(defs, roe.traits))[goal.trait] == goal.look
end
local function holds(clutch, goal)
  for _, roe in ipairs(clutch) do
    if shows(roe, goal) then return true end
  end
  return false
end

-- The first account whose clutches hold the goal, or else Gleam, by themselves just as `pattern` says ("-" none, "G" at least
-- one roe), and those clutches.
local function natural(pattern, with, parents, goal)
  for seed = 1, 500 do
    local clutches = series(seed, #pattern, with, nil, parents)
    local found = ""
    for i, clutch in ipairs(clutches) do found = found .. (holds(clutch, goal or GLEAM) and "G" or "-") end
    if found == pattern then return seed, clutches end
  end
  error("no account of 500 has " .. pattern)
end

T.describe("Tide's Favor for a goal", function()
  T.it("puts it into the third clutch after two misses, in the last roe alone", function()
    local parents = { sheen = CARRIERS.sheen, hardiness = MIXED.hardiness, temperament = MIXED.temperament, growth1 = MIXED.growth1,
      fertility = { "0", "1" } } -- 3 roe
    local seed, plain = natural("---", nil, parents)
    local clutches, counts = series(seed, 3, nil, GLEAM, parents)
    T.deepEq(counts, { 1, 2, 0 })
    T.deepEq({ clutches[1], clutches[2] }, { plain[1], plain[2] }, "the misses are the natural clutches")
    T.eq(#clutches[3], 3)
    T.deepEq({ clutches[3][1], clutches[3][2] }, { plain[3][1], plain[3][2] }, "the other roe are untouched")
    T.eq(shows(clutches[3][3], GLEAM), true)
    T.eq(clutches[3][3].byPity, true)
  end)

  T.it("knows any look the player can be after: a matched pair of two carriers of the Starlit mark", function()
    local goal = { trait = "mark", look = "Starlit" }
    local parents = { mark = { "none", "Starlit" }, fertility = { "0", "0" } }
    local clutches, counts = series(natural("---", nil, parents, goal), 3, nil, goal, parents)
    T.deepEq(counts, { 1, 2, 0 })
    T.eq(shows(clutches[3][2], goal), true)
  end)

  T.it("changes nothing in a third clutch that holds it by itself, and starts again", function()
    local seed, plain = natural("--G")
    local clutches, counts = series(seed, 3, nil, GLEAM)
    T.deepEq(counts, { 1, 2, 0 })
    T.deepEq(clutches, plain)
  end)

  T.it("starts again after a hit that came earlier", function()
    local seed, plain = natural("-G--")
    local clutches, counts = series(seed, 4, nil, GLEAM)
    T.deepEq(counts, { 1, 0, 1, 2 })
    T.deepEq(clutches, plain)
  end)

  T.it("comes after one miss with Kindred Spawn", function()
    local seed = natural("--")
    local clutches, counts = series(seed, 2, { talents = { kindredSpawn = 1 } }, GLEAM)
    T.deepEq(counts, { 1, 0 })
    T.eq(clutches[2][2].byPity, true)
    T.eq(shows(clutches[2][2], GLEAM), true)
  end)

  T.it("neither counts nor forces a clutch whose odds show less than 25 %, and keeps what was counted", function()
    -- With a mutation of 3 % a copy two carriers give 0.4925 x 0.4925 = 24.26 %.
    local rough = ns.Util.deepCopy(defs)
    for _, locus in ipairs(rough.loci) do
      if locus.name == "sheen" then locus.mutation.rate = 0.03 end
    end
    local seed, plain = natural("---G", { defs = rough })
    for counted = 1, 2 do
      local state = Breeding.newState()
      Breeding.setGoal(state, GLEAM)
      state.pity.breed = counted
      local ctx = context({ defs = rough, seed = seed, free = 4, state = state })
      for i = 1, 3 do
        T.deepEq(Breeding.start(fish(11, CARRIERS), fish(12, CARRIERS), ctx).roe, plain[i])
        T.eq(state.pity.breed, counted, "clutch " .. i)
      end
      T.deepEq(Breeding.start(fish(11, CARRIERS), fish(12, CARRIERS), ctx).roe, plain[4])
      T.eq(state.pity.breed, 0, "the player has it, whatever the odds were")
    end
  end)

  T.it("counts nothing without a goal", function()
    local seed = natural("---")
    local _, counts = series(seed, 3)
    T.deepEq(counts, { 0, 0, 0 })
  end)

  T.it("leaves the save as it was when a forced roe cannot be drawn", function()
    local seed = natural("---")
    local _, _, state = series(seed, 2, nil, GLEAM)
    local before, a, b = ns.Util.deepCopy(state), fish(11, CARRIERS), fish(12, CARRIERS)
    local redraws = Breeding.TUNABLE.redraws
    Breeding.TUNABLE.redraws = 0
    local ok = pcall(Breeding.start, a, b, context({ seed = seed, state = state }))
    Breeding.TUNABLE.redraws = redraws
    T.eq(ok, false)
    T.deepEq(state, before)
    T.deepEq({ a, b }, { fish(11, CARRIERS), fish(12, CARRIERS) })
  end)
end)

-- K17: 0.2 % of the roe spawned where the chamber's theme matches carry its mark, certain by the 500th. The caller names the mark
-- in ctx.mark: Starlit in the Twilight Grotto (docs/design/gdd.md:418 and :492).
T.describe("A mythic mark", function()
  -- Which roe of a clutch are new carriers, as "-" and "M", one character each.
  local function marks(spawn)
    local text = ""
    for _, roe in ipairs(spawn.roe) do text = text .. (roe.mutated and "M" or "-") end
    return text
  end
  -- A plain pair's four roe where so many roe without a mark went before.
  local function spawnAfter(count, with)
    local ctx = context(with)
    ctx.mark, ctx.state.pity.mythic = ctx.mark or "Starlit", count
    return Breeding.start(fish(11), fish(12), ctx), ctx.state.pity.mythic
  end

  T.it("is certain in the 500th roe without one, and then the count starts again", function()
    local spawn, count = spawnAfter(497)
    T.eq(marks(spawn), "--M-")
    T.eq(count, 1)
  end)

  -- Two carriers of all that is hidden, with a goal, so that some of the roe are the guarantee's.
  local HIDDEN = { sheen = CARRIERS.sheen, mark = { "none", "Starlit" }, hardiness = MIXED.hardiness, growth1 = MIXED.growth1,
    bounty1 = MIXED.bounty1, tempo = MIXED.tempo, fertility = { "0", "0" } }

  T.it("is no part of any other chamber: its clutches are to the byte what they were before there was one", function()
    local parts, forced = {}, 0
    for seed = 1, 10 do
      local clutches, counts, state = series(seed, 6, nil, GLEAM, HIDDEN)
      for i, clutch in ipairs(clutches) do
        for _, roe in ipairs(clutch) do
          parts[#parts + 1] = roe.traits
          forced = forced + (roe.byPity and 1 or 0)
          T.eq(roe.mutated, nil)
        end
        parts[#parts + 1] = counts[i]
      end
      T.eq(state.pity.mythic, nil)
    end
    T.eq(forced, 3, "roe that the goal's guarantee gave")
    T.eq(ns.Rolls.murmur3(table.concat(parts, " ")), 3160910798, "worked out with the code of commit 389e88e")
  end)

  T.it("leaves its count as it is in any other chamber, however high it stands", function()
    local ctx = context()
    ctx.state.pity.mythic = 499
    T.eq(marks(Breeding.start(fish(11), fish(12), ctx)), "----")
    T.eq(ctx.state.pity.mythic, 499)
  end)

  -- A roe's two copies of the mark.
  local function copies(roe) return table.concat(Genetics.deserialize(defs, roe.traits).mark, "/") end

  T.it("is one copy, and nothing else of the roe changes", function()
    local spawn, plain = spawnAfter(499), Breeding.start(fish(11), fish(12), context())
    T.eq(marks(spawn), "M---")
    T.eq(copies(spawn.roe[1]), "none/Starlit")
    local genomeOfIt = Genetics.deserialize(defs, spawn.roe[1].traits)
    genomeOfIt.mark = { "none", "none" }
    T.eq(Genetics.serialize(defs, genomeOfIt), plain.roe[1].traits)
    for i = 2, 4 do T.eq(spawn.roe[i].traits, plain.roe[i].traits, "roe " .. i) end
    T.eq(copies(spawnAfter(499, { mark = "m2" }).roe[1]), "none/m2", "the mark of another site")
  end)

  T.it("moves no other trait of any clutch, nor what the goal's guarantee does", function()
    local hits = 0
    for seed = 1, 10 do
      local state = Breeding.newState()
      state.pity.mythic = 499
      local clutches, counts = series(seed, 6, { mark = "Starlit", state = state }, GLEAM, HIDDEN)
      local plain, plainCounts = series(seed, 6, nil, GLEAM, HIDDEN)
      T.deepEq(counts, plainCounts)
      for i, clutch in ipairs(clutches) do
        for n, roe in ipairs(clutch) do
          local one, other = Genetics.deserialize(defs, roe.traits), Genetics.deserialize(defs, plain[i][n].traits)
          one.mark, other.mark, hits = nil, nil, hits + (roe.mutated and 1 or 0)
          T.deepEq(one, other)
          T.eq(roe.byPity, plain[i][n].byPity)
        end
        T.eq(#clutch, #plain[i])
      end
    end
    T.eq(hits, 9, "in one account every roe inherits a mark")
  end)

  T.it("neither comes to a roe that inherited one, of whatever kind, nor counts it", function()
    for _, mark in ipairs({ "Starlit", "m2" }) do
      local ctx = context({ mark = "Starlit" })
      ctx.state.pity.mythic = 499
      local spawn = Breeding.start(fish(11, { mark = { mark, mark } }), fish(12), ctx)
      T.eq(marks(spawn), "----")
      for _, roe in ipairs(spawn.roe) do T.eq(copies(roe), "none/" .. mark) end
      T.eq(ctx.state.pity.mythic, 499)
    end
  end)

  T.it("counts only the roe without one in a clutch that has both kinds", function()
    local ctx = context({ mark = "Starlit" })
    ctx.state.pity.mythic = 100
    local spawn, without = Breeding.start(fish(11, { mark = { "none", "Starlit" } }), fish(12), ctx), 0
    for _, roe in ipairs(spawn.roe) do without = without + (copies(roe) == "none/none" and 1 or 0) end
    T.truthy(without > 0 and without < 4, without .. " of 4")
    T.eq(ctx.state.pity.mythic, 100 + without)
  end)

  T.it("is certain 25 roe earlier for each rank of Mutation Watch: the 425th at rank 3", function()
    local spawn, count = spawnAfter(422, { talents = { mutationWatch = 3 } })
    T.eq(marks(spawn), "--M-")
    T.eq(count, 1)
    T.eq(marks((spawnAfter(472, { talents = { mutationWatch = 1 } }))), "--M-", "the 475th at rank 1")
  end)

  T.it("comes to one roe in 316 on average, the guarantee's among them", function()
    -- 0.998 to the power of n is the chance that n roe pass without one: (1 - 0.998 ^ 500) / 0.002 = 316.2.
    local config = { base = ns.K.K17.mythicMark, cap = Breeding.mythicLeft(Breeding.newState(), {}) }
    T.near(ns.Rolls.pity.expectedTries(config), 316.2, 0.05)
  end)

  T.it("comes by itself to 0.2 % of the roe, long before the guarantee", function()
    -- Nine roe a clutch, and the count always at its start: 9 marks are due in 4,500 roe, give or take 3.
    local ctx = context({ mark = "Starlit", extras = { kelpTender = true, premiumFood = true }, talents = { broodKeeper = 1 } })
    local a, b, seen = fish(11, { fertility = { "2", "2" } }), fish(12, { fertility = { "2", "2" } }), 0
    for _ = 1, 500 do
      for _, roe in ipairs(Breeding.start(a, b, ctx).roe) do seen = seen + (roe.mutated and 1 or 0) end
      a.r.restUntil, b.r.restUntil, ctx.state.pity.mythic = nil, nil, 0
    end
    T.near(seen, 9, 3)
  end)

  T.it("raises at once for a mark that nobody knows, not first in the roe that takes it", function()
    for _, mark in ipairs({ "none", "Gleam" }) do
      local ctx = context({ mark = mark })
      T.raises(function() Breeding.start(fish(11), fish(12), ctx) end, "no mark " .. mark)
      T.deepEq(ctx.state, Breeding.newState())
    end
  end)

  T.it("says how many roe are left until it is certain", function()
    local function left(count, talents) return Breeding.mythicLeft({ pity = { mythic = count } }, talents or {}) end
    T.eq(Breeding.mythicLeft(Breeding.newState(), {}), 500, "a new account")
    T.eq(left(0), 500)
    T.eq(left(499), 1, "the next one")
    T.eq(left(0, { mutationWatch = 3 }), 425)
    T.eq(left(424, { mutationWatch = 3 }), 1)
    T.eq(left(480, { mutationWatch = 3 }), 1, "a talent learned past its own guarantee")
  end)

  T.it("can come to the very roe that the goal's guarantee gives: both, and both counts start again", function()
    local ctx = context({ mark = "Starlit", seed = natural("---"), free = 3 })
    Breeding.setGoal(ctx.state, GLEAM)
    for _ = 1, 2 do Breeding.start(fish(11, CARRIERS), fish(12, CARRIERS), ctx) end
    ctx.state.pity.mythic = 498
    local spawn = Breeding.start(fish(11, CARRIERS), fish(12, CARRIERS), ctx)
    T.eq(marks(spawn), "-M")
    T.eq(copies(spawn.roe[2]), "none/Starlit")
    T.eq(spawn.roe[2].byPity, true)
    T.eq(shows(spawn.roe[2], GLEAM), true)
    T.deepEq(ctx.state.pity, { breed = 0, mythic = 0 })
  end)

  T.it("is not the goal's affair: the roe drawn for it keeps the copies of the mark that the one in its place had", function()
    local seen, with = { ["none/none"] = 0, ["none/Starlit"] = 0, ["Starlit/Starlit"] = 0 }, { mark = "Starlit" }
    for seed = 1, 60 do
      local drawn, inPlace = series(seed, 3, with, GLEAM, HIDDEN)[3][2], series(seed, 3, with, nil, HIDDEN)[3][2]
      if drawn.byPity then
        T.eq(copies(drawn), copies(inPlace), "account " .. seed)
        seen[copies(drawn)] = seen[copies(drawn)] + 1
      end
    end
    for pair, times in pairs(seen) do T.truthy(times > 0, pair) end
  end)

  T.it("is the goal itself at times: then the roe has its matched pair, and is not counted", function()
    local goal, parents = { trait = "mark", look = "Starlit" }, { mark = { "none", "Starlit" }, fertility = { "0", "0" } }
    local clutches, _, state = series(natural("---", nil, parents, goal), 3, { mark = "Starlit" }, goal, parents)
    T.eq(copies(clutches[3][2]), "Starlit/Starlit")
    T.eq(clutches[3][2].byPity, true)
    T.eq(clutches[3][2].mutated, nil)
    local without = 0
    for _, clutch in ipairs(clutches) do
      for _, roe in ipairs(clutch) do without = without + (copies(roe) == "none/none" and 1 or 0) end
    end
    T.eq(state.pity.mythic, without)
  end)
end)

T.describe("The goal", function()
  T.it("clears the count when it changes, and only then", function()
    local state = Breeding.newState()
    Breeding.setGoal(state, GLEAM)
    T.deepEq(state.nursery.goal, GLEAM)
    state.pity.breed = 2
    Breeding.setGoal(state, { trait = "sheen", look = "Gleam" })
    T.eq(state.pity.breed, 2, "the same one again")
    Breeding.setGoal(state, { trait = "sheen", look = "Ghost" })
    T.eq(state.pity.breed, 0, "another look")
    state.pity.breed = 1
    Breeding.setGoal(state, { trait = "hardiness", look = "Ghost" })
    T.eq(state.pity.breed, 0, "another trait")
    state.pity.breed = 1
    Breeding.setGoal(state, nil)
    T.eq(state.nursery.goal, nil)
    T.eq(state.pity.breed, 0, "no goal")
  end)

  T.it("is saved as a copy, so nothing the window does to its own table moves it", function()
    local state, mine = Breeding.newState(), { trait = "sheen", look = "Gleam" }
    Breeding.setGoal(state, mine)
    mine.look = "Ghost"
    T.eq(state.nursery.goal.look, "Gleam")
  end)
end)

T.describe("Without a goal", function()
  T.it("1,000 clutches show every look as often as the odds say, within 3 points", function()
    local one = { hardiness = { "Hardy", "Delicate" }, temperament = { "Curious", "Ornery" }, sheen = { "Gleam", "Ghost" },
      mark = { "Starlit", "Starlit" }, water = { "fresh", "salt" }, fertility = { "0", "0" } }
    local other = { hardiness = { "Delicate", "Delicate" }, temperament = { "Flighty", "Ornery" }, sheen = { "Plain", "Gleam" },
      mark = { "none", "Starlit" }, water = { "fresh", "twilight" }, fertility = { "0", "2" } }
    local a, b, seen, roe = fish(11, one), fish(12, other), {}, 0
    local ctx = context()
    for _ = 1, 1000 do
      for _, each in ipairs(Breeding.start(a, b, ctx).roe) do
        roe = roe + 1
        for trait, look in pairs(Genetics.express(defs, Genetics.deserialize(defs, each.traits))) do
          if type(look) == "string" then seen[trait .. " " .. look] = (seen[trait .. " " .. look] or 0) + 1 end
        end
      end
      a.r.restUntil, b.r.restUntil = nil, nil
    end
    T.eq(roe, 3000)
    local looks, ga, gb = 0, genome(one), genome(other)
    for trait, chances in pairs(Genetics.predict(defs, ga, gb).discrete) do
      for look, chance in pairs(chances) do
        T.near((seen[trait .. " " .. look] or 0) / roe, chance, 0.03, trait .. " " .. look)
        T.near(Breeding.odds(defs, ga, gb, { trait = trait, look = look }), chance, 1e-12, trait .. " " .. look)
        looks = looks + 1
      end
    end
    T.truthy(looks >= 15, looks .. " looks")
  end)
end)
