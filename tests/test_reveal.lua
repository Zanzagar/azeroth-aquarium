-- Sim/Reveal.lua: what the player knows about a fish. Implements docs/design/owner-forks.md#decided-breeding-2026-12-01.
-- Rules: docs/design/gdd.md:411-424 and row K21; talents: docs/design/keepers-path.md:206-207.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local ns = {}
for _, f in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Genetics.lua", "Sim/Resident.lua", "Sim/Breeding.lua", "Sim/Reveal.lua",
  "Data/Constants.lua", "Data/Genes.lua", "Data/Species.lua" }) do
  assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
end
local Reveal, Genetics, defs = ns.Reveal, ns.Genetics, ns.Genes.defs

-- The twelve traits in the order of docs/design/gdd.md:411-422, which is the order of the bits in the save.
local TWELVE = { "growth1", "growth2", "growth3", "bounty1", "bounty2", "hardiness", "temperament", "sheen", "mark", "fertility",
  "tempo", "water" }

-- A plain Delicate fish that carries nothing, but for the pairs that `with` names.
local function genome(with)
  local g = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "0", "0" }, bounty2 = { "0", "0" },
    hardiness = { "Delicate", "Delicate" }, temperament = { "Placid", "Placid" }, sheen = { "Plain", "Plain" }, mark = { "none", "none" },
    fertility = { "1", "1" }, tempo = { "1", "1" }, water = { "fresh", "fresh" } }
  for trait, pair in pairs(with or {}) do g[trait] = pair end
  return g
end

-- The names a mask knows, joined in the order of the bits.
local function known(mask)
  local names = {}
  for _, trait in ipairs(TWELVE) do
    if Reveal.knows(mask, trait) then names[#names + 1] = trait end
  end
  return table.concat(names, " ")
end

local function add(mask, trait)
  for n, name in ipairs(TWELVE) do
    if name == trait then return mask + 2 ^ (n - 1) end
  end
end

T.describe("A catch", function()
  T.it("shows the hardiness and the temperament of a plain fish, and nothing more", function()
    T.eq(known(Reveal.atCatch(genome())), "hardiness temperament")
  end)

  T.it("keeps a single copy of a sheen to itself", function()
    T.eq(known(Reveal.atCatch(genome({ sheen = { "Plain", "Gleam" } }))), "hardiness temperament")
  end)

  for look, pair in pairs({ Opaline = { "Gleam", "Ghost" }, Gleam = { "Gleam", "Gleam" }, Ghost = { "Ghost", "Ghost" } }) do
    T.it("shows the sheen as well of a fish that is " .. look, function()
      T.eq(known(Reveal.atCatch(genome({ sheen = pair }))), "hardiness temperament sheen")
    end)
  end

  T.it("shows a matched mark as well, which the look of the fish tells anyhow", function()
    T.eq(known(Reveal.atCatch(genome({ mark = { "Starlit", "Starlit" } }))), "hardiness temperament mark")
    T.eq(known(Reveal.atCatch(genome({ mark = { "Starlit", "m2" } }))), "hardiness temperament", "two marks that do not match")
  end)

  T.it("is no trouble with traits that nobody can read", function()
    T.eq(known(Reveal.atCatch(nil)), "hardiness temperament")
  end)

  -- The save holds these numbers, so neither the order of the bits nor their values may ever change.
  T.it("is saved as a whole number, one bit for each trait", function()
    T.deepEq(Reveal.TRAITS, TWELVE)
    T.eq(Reveal.atCatch(genome({ sheen = { "Ghost", "Ghost" }, mark = { "Starlit", "Starlit" } })), 480, "32 + 64 + 128 + 256")
    for n, trait in ipairs(TWELVE) do T.eq(known(2 ^ (n - 1)), trait) end
  end)

  T.it("has no trait of any other name", function()
    T.raises(function() Reveal.knows(96, "Growth I") end, "no trait Growth I")
  end)
end)

T.describe("The traits still hidden", function()
  -- What the ray seer and other helpers open, one after the other (docs/design/idle-progression.md:191).
  local HELPED = "growth1 growth2 growth3 bounty1 bounty2 fertility tempo water"

  T.it("open for a helper in one order, to the end, and nothing comes after it", function()
    local mask, opened = Reveal.atCatch(genome()), {}
    for i = 1, 8 do
      opened[i] = Reveal.next(mask)
      mask = add(mask, opened[i])
    end
    T.eq(table.concat(opened, " "), HELPED)
    T.eq(Reveal.next(mask), nil)
    T.eq(known(mask), "growth1 growth2 growth3 bounty1 bounty2 hardiness temperament fertility tempo water", "the sheen and the mark are for a Study")
  end)

  T.it("are a list for the player to pick from: that order, then the sheen, then the mark", function()
    T.eq(table.concat(Reveal.hidden(Reveal.atCatch(genome())), " "), HELPED .. " sheen mark")
    T.eq(table.concat(Reveal.hidden(Reveal.atCatch(genome({ sheen = { "Gleam", "Gleam" } }))), " "), HELPED .. " mark")
    T.eq(table.concat(Reveal.hidden(4095 - 2 - 1024), " "), "growth2 tempo")
    T.eq(#Reveal.hidden(4095), 0)
  end)

  T.it("make a fish fully read once there are none", function()
    T.eq(Reveal.full(4095), true)
    for _, bit in ipairs({ 1, 128, 256, 2048 }) do T.eq(Reveal.full(4095 - bit), false, "without " .. bit) end
  end)
end)

-- A resident of the tank as the save holds it, with what a catch shows of it. 6291 is Brilliant Smallfish, of tier I
-- (Data/Species.lua). fields: what is different about its record.
local function fish(with, fields)
  local g = genome(with)
  local r = { item = 6291, at = "brook", grade = 3, w = 120, q = 1, traits = Genetics.serialize(defs, g), stage = 3, careSec = 0,
    fedUntil = 0, makeUntil = 0, acc = 0, flags = 0, rev = Reveal.atCatch(g), origin = { map = 37, ts = 1766000000, n = 1, who = 0 } }
  for field, value in pairs(fields or {}) do r[field] = value end
  return r
end

local function wallet(glimmer, with)
  local ctx = { glimmer = glimmer, talents = {} }
  for key, value in pairs(with or {}) do ctx[key] = value end
  return ctx
end

T.describe("A Study", function()
  T.it("costs 40 Glimmer a species tier, and 200 for the mark of any species", function()
    T.eq(Reveal.cost("growth1", 1, 0), 40)
    T.eq(Reveal.cost("sheen", 5, 0), 200)
    T.eq(Reveal.cost("mark", 1, 0), 200)
    T.eq(Reveal.cost("mark", 5, 0), 200)
  end)

  T.it("costs a tenth less for each rank of Lineage Lore", function()
    T.eq(Reveal.cost("growth1", 1, 3), 28)
    T.eq(Reveal.cost("tempo", 5, 1), 180)
    T.eq(Reveal.cost("mark", 1, 2), 160)
  end)

  -- No price of today leaves a rest, so another one stands in for it here.
  T.it("is rounded down to whole Glimmer", function()
    local K21, perTier = ns.K.K21, ns.K.K21.glimmerPerTier
    K21.glimmerPerTier = 45
    local cost = Reveal.cost("growth1", 1, 1)
    K21.glimmerPerTier = perTier
    T.eq(cost, 40, "of 40.5")
  end)

  T.it("costs nothing when it is a free one, whatever it opens", function()
    T.eq(Reveal.cost("growth1", 5, 0, true), 0)
    T.eq(Reveal.cost("mark", 1, 3, true), 0)
  end)

  T.it("opens the trait the player picked, and no other, for its price", function()
    local r = fish(nil, { item = 13757 }) -- Lightning Eel, of tier V
    T.eq(Reveal.study(r, "tempo", wallet(200)), 200)
    T.eq(known(r.rev), "hardiness temperament tempo")
    T.eq(Reveal.study(r, "sheen", wallet(180, { talents = { lineageLore = 1 } })), 180)
    T.eq(known(r.rev), "hardiness temperament sheen tempo")
    T.eq(Reveal.study(fish(), "growth1", wallet(40)), 40, "a fish of tier I")
  end)

  T.it("is refused for a trait that is known already, and costs nothing", function()
    local r = fish()
    for _, ctx in ipairs({ wallet(1000), wallet(0, { free = true }) }) do
      local cost, why = Reveal.study(r, "hardiness", ctx)
      T.eq(cost, nil)
      T.eq(why, "known")
    end
    T.eq(known(r.rev), "hardiness temperament")
  end)

  T.it("is refused while the Glimmer is short, and opens nothing", function()
    local r = fish()
    local cost, why = Reveal.study(r, "growth1", wallet(39))
    T.eq(cost, nil)
    T.eq(why, "glimmer")
    T.eq(known(r.rev), "hardiness temperament")
  end)

  T.it("is refused for a fish whose traits nobody can read, for there is nothing to show", function()
    local r = fish(nil, { traits = "damaged" })
    local cost, why = Reveal.study(r, "growth1", wallet(1000))
    T.eq(cost, nil)
    T.eq(why, "unreadable")
    T.eq(known(r.rev), "hardiness temperament")
  end)

  T.it("that is free is what a helper does: it opens the next trait with an empty wallet", function()
    local r = fish()
    for _ = 1, 8 do T.eq(Reveal.study(r, Reveal.next(r.rev), wallet(0, { free = true })), 0) end
    T.eq(Reveal.next(r.rev), nil)
    T.eq(Reveal.study(r, "sheen", wallet(40)), 40)
    T.eq(Reveal.full(r.rev), false)
    T.eq(Reveal.study(r, "mark", wallet(200)), 200)
    T.eq(Reveal.full(r.rev), true)
  end)
end)

T.describe("A glint at night", function()
  T.it("gives a carrier away before its mark is studied and after, and never another fish", function()
    for name, case in pairs({ carrier = { { "none", "Starlit" }, true }, ["two marks"] = { { "Starlit", "m2" }, true }, plain = { nil, false } }) do
      local r = fish({ mark = case[1] })
      T.eq(Reveal.glints(Genetics.deserialize(defs, r.traits)), case[2], name)
      T.eq(Reveal.knows(r.rev, "mark"), false, name)
      Reveal.study(r, "mark", wallet(200))
      T.eq(Reveal.knows(r.rev, "mark"), true, name)
      T.eq(Reveal.glints(Genetics.deserialize(defs, r.traits)), case[2], name)
    end
  end)

  -- It shines by day as well (docs/design/gdd.md:683), so ns.Resident counts it as no carrier.
  T.it("is not what a matched pair has", function()
    T.eq(Reveal.glints(genome({ mark = { "Starlit", "Starlit" } })), false)
  end)
end)

T.describe("A hatched fry", function()
  local PLAIN = Reveal.atCatch(genome())

  -- What it shows is told by ns.Resident, as on its card. Each parent has given it one of its two copies.
  local function lookOf(with) return ns.Resident.facts(fish(with)) end

  for look, pair in pairs({ Gleam = { "Gleam", "Gleam" }, Ghost = { "Ghost", "Ghost" }, Opaline = { "Gleam", "Ghost" } }) do
    T.it("that is " .. look .. " tells the sheen of both its parents", function()
      local a, b = Reveal.evidence(lookOf({ sheen = pair }), PLAIN, PLAIN + 1)
      T.eq(known(a), "hardiness temperament sheen")
      T.eq(known(b), "growth1 hardiness temperament sheen")
    end)
  end

  T.it("with a matched mark tells the mark of both", function()
    local a, b = Reveal.evidence(lookOf({ mark = { "Starlit", "Starlit" } }), PLAIN + 2048, PLAIN)
    T.eq(known(a), "hardiness temperament mark water")
    T.eq(known(b), "hardiness temperament mark")
  end)

  T.it("tells nothing by being Hardy, by carrying a mark or by a hidden trait", function()
    for _, with in ipairs({ { hardiness = { "Hardy", "Hardy" } }, { sheen = { "Plain", "Gleam" } }, { mark = { "none", "Starlit" } },
      { growth1 = { "3", "3" }, bounty1 = { "2", "2" }, fertility = { "2", "2" }, tempo = { "0", "0" } } }) do
      local a, b = Reveal.evidence(lookOf(with), PLAIN, PLAIN + 1)
      T.eq(a, PLAIN)
      T.eq(b, PLAIN + 1)
    end
  end)

  T.it("tells nothing new about a parent whose trait is known", function()
    local a, b = Reveal.evidence(lookOf({ sheen = { "Ghost", "Ghost" }, mark = { "Starlit", "Starlit" } }), 4095, PLAIN + 128)
    T.eq(a, 4095)
    T.eq(known(b), "hardiness temperament sheen mark")
  end)
end)

T.describe("A preview of the roe", function()
  local ALL = 4095

  local function preview(a, b, talents) return Reveal.preview(defs, a, b, { talents = talents or {} }) end

  -- The names it has lines for, in the order of the alphabet.
  local function lines(shown)
    local names = {}
    for name in pairs(shown) do names[#names + 1] = name end
    table.sort(names)
    return table.concat(names, " ")
  end

  T.it("of two fish just caught shows their hardiness and temperament", function()
    T.eq(lines(preview(fish(), fish())), "hardiness temperament")
  end)

  -- Each parent gives a Gleam on with 0.5 x 0.99, or a Plain that has mutated into one with 0.5 x 0.005 (K17): 0.4975 squared.
  T.it("shows 25 % for the Gleam of two carriers, and the exact odds beside it", function()
    local carrier = { sheen = { "Plain", "Gleam" } }
    local shown = preview(fish(carrier, { rev = 224 }), fish(carrier, { rev = 224 }))
    T.eq(lines(shown), "hardiness sheen temperament")
    T.eq(shown.sheen.Gleam.percent, 25)
    T.near(shown.sheen.Gleam.odds, 0.24750625, 1e-12)
  end)

  T.it("tells its odds as the clutch has them", function()
    local a = fish({ sheen = { "Plain", "Ghost" }, mark = { "none", "Starlit" }, water = { "fresh", "salt" },
      hardiness = { "Hardy", "Delicate" } }, { rev = ALL })
    local b = fish({ sheen = { "Gleam", "Ghost" }, mark = { "Starlit", "Starlit" }, hardiness = { "Hardy", "Delicate" } }, { rev = ALL })
    local ga, gb, shown = Genetics.deserialize(defs, a.traits), Genetics.deserialize(defs, b.traits), preview(a, b)
    for _, case in ipairs({ { "sheen", "Opaline", 25 }, { "sheen", "Ghost", 25 }, { "sheen", "Plain", 50 }, { "sheen", "Gleam", 0 },
      { "mark", "Starlit", 50 }, { "mark", "none", 50 }, { "hardiness", "Delicate", 25 }, { "water", "fresh+salt", 50 } }) do
      local trait, look, percent = case[1], case[2], case[3]
      T.eq(shown[trait][look].percent, percent, look)
      T.eq(shown[trait][look].odds, ns.Breeding.odds(defs, ga, gb, { trait = trait, look = look }), look)
    end
  end)

  T.it("keeps the Fertility and the Tempo hidden until both parents' are known", function()
    local both, one = { rev = 96 + 512 + 1024 }, { rev = 96 }
    T.eq(lines(preview(fish(nil, both), fish(nil, one))), "hardiness temperament")
    T.eq(lines(preview(fish(nil, one), fish(nil, both))), "hardiness temperament")
    T.eq(lines(preview(fish(nil, both), fish(nil, both))), "fertility hardiness temperament tempo")
  end)

  -- A copy is passed on as it is with 0.99, and as each of the two others with 0.005. So 0/2 with 1/1: the first parent gives
  -- 0 or 2 with 0.4975 each and 1 with 0.005; the second 1 with 0.99 and 0 or 2 with 0.005 each.
  T.it("shows how many roe a fry will have, and by how many hours its growth will change", function()
    local copies = { fertility = { "0", "2" }, tempo = { "0", "2" } }
    local shown = preview(fish(copies, { rev = ALL }), fish(nil, { rev = ALL }))
    for sum, odds in pairs({ [0] = 0.0024875, [1] = 0.49255, [2] = 0.009925, [3] = 0.49255, [4] = 0.0024875 }) do
      for trait, label in pairs({ fertility = 2 + sum, tempo = sum - 2 }) do
        T.near(shown[trait][label].odds, odds, 1e-12, trait .. " " .. label)
        T.eq(shown[trait][label].percent, ({ [0] = 0, 49, 1, 49, 0 })[sum], trait .. " " .. label)
      end
    end
  end)

  -- What the parents can give: 3 + 0 + 1 to 3 + 2 + 3 from the one, and 0 to 0 + 1 + 0 from the other. The mean lies half way, but
  -- for the mutations: a copy of 0, 1, 2 or 3 is on average 2/100, 2/300, -2/300 or -2/100 more once it is passed on.
  T.it("shows the lowest, the mean and the highest sum of the Growth", function()
    local a = fish({ growth1 = { "3", "3" }, growth2 = { "0", "2" }, growth3 = { "1", "3" } }, { rev = ALL })
    local b = fish({ growth2 = { "0", "1" } }, { rev = ALL })
    local growth = preview(a, b).growth
    T.eq(growth.low, 4)
    T.eq(growth.high, 9)
    T.near(growth.mean, 6.5 + (-6 + (6 - 2) / 2 + (2 - 6) / 2 + 6 + (6 + 2) / 2 + 6) / 300, 1e-12)
  end)

  T.it("shows them of the Bounty as well", function()
    local bounty = preview(fish({ bounty1 = { "2", "2" }, bounty2 = { "0", "1" } }, { rev = ALL }), fish({ bounty2 = { "1", "1" } }, { rev = ALL })).bounty
    T.eq(bounty.low, 3)
    T.eq(bounty.high, 4)
    T.near(bounty.mean, 3.5 + (-1.5 + 0.75 + 1.5) / 100, 1e-12, "a copy of 0 is on average 1.5/100 more, one of 2 as much less")
  end)

  -- What a roe weighs and makes in the end: the mean that the engine tells for both, on its own scale.
  T.it("tells the mean that the engine has", function()
    local stream = ns.Rolls.newStream(7)
    for _ = 1, 20 do
      local ga, gb = Genetics.newGenome(defs, stream), Genetics.newGenome(defs, stream)
      local shown, exact = preview(fish(ga, { rev = ALL }), fish(gb, { rev = ALL })), Genetics.predict(defs, ga, gb).quantitative
      T.near(shown.growth.mean / 18, exact.percentile.mean, 1e-9)
      T.near(0.9 + 0.4 * shown.bounty.mean / 8, exact.yield.mean, 1e-9)
    end
  end)

  T.it("shows neither before every part of it is known of both parents", function()
    for bit, rest in pairs({ [1] = "bounty", [2] = "bounty", [4] = "bounty", [8] = "growth", [16] = "growth" }) do
      local whole, part = fish(nil, { rev = 127 }), fish(nil, { rev = 127 - bit })
      T.eq(lines(preview(whole, whole)), "bounty growth hardiness temperament")
      T.eq(lines(preview(whole, part)), (rest .. " hardiness temperament"))
      T.eq(lines(preview(part, whole)), (rest .. " hardiness temperament"))
    end
  end)

  -- Each case: what is known of both, and the lines that the two ranks add.
  T.it("shows one more hidden trait for each rank of Bloodline Insight, in the order of the helpers", function()
    for _, case in ipairs({ { 96, "growth", "bounty" }, { 96 + 7, "bounty", "fertility" }, { 96 + 1 + 24, "growth", "fertility" },
      { 96 + 31 + 512, "tempo", "water" }, { 96 + 31 + 512 + 1024, "water" } }) do
      local a, b = fish(nil, { rev = case[1] }), fish(nil, { rev = ALL })
      local expected = preview(a, b)
      for rank = 1, 2 do
        if case[rank + 1] then expected[case[rank + 1]] = preview(b, b)[case[rank + 1]] end
        T.deepEq(preview(a, b, { bloodlineInsight = rank }), expected, "rank " .. rank)
        T.deepEq(preview(b, a, { bloodlineInsight = rank }), expected, "rank " .. rank .. ", the other way round")
      end
    end
  end)

  T.it("never shows a hidden sheen or mark, whatever the rank", function()
    local a = fish({ sheen = { "Plain", "Gleam" }, mark = { "none", "Starlit" } }, { rev = ALL - 128 - 256 })
    T.eq(lines(preview(a, a, { bloodlineInsight = 2 })), "bounty fertility growth hardiness temperament tempo water")
  end)

  T.it("is refused while nobody can read the traits of one", function()
    for _, pair in ipairs({ { fish(nil, { traits = "damaged" }), fish() }, { fish(), fish(nil, { traits = "damaged" }) } }) do
      local shown, why = preview(pair[1], pair[2])
      T.eq(shown, nil)
      T.eq(why, "unreadable")
    end
  end)

  T.it("changes neither fish", function()
    local a, b = fish({ fertility = { "0", "2" } }, { rev = 96 }), fish(nil, { rev = ALL })
    local before = { ns.Util.deepCopy(a), ns.Util.deepCopy(b) }
    preview(a, b, { bloodlineInsight = 2 })
    T.deepEq({ a, b }, before)
  end)

  T.it("never tells of a trait that is hidden on either parent", function()
    local parts = { growth = { "growth1", "growth2", "growth3" }, bounty = { "bounty1", "bounty2" } }
    local stream, told, kept = ns.Rolls.newStream(11), 0, 0
    for _ = 1, 500 do
      local pair = {}
      for i = 1, 2 do pair[i] = fish(Genetics.newGenome(defs, stream), { rev = math.floor(stream() * 4096) }) end
      local shown = preview(pair[1], pair[2])
      local function areKnown(traits)
        for _, trait in ipairs(traits) do
          if not (Reveal.knows(pair[1].rev, trait) and Reveal.knows(pair[2].rev, trait)) then return false end
        end
        return true
      end
      for _, name in ipairs({ "growth", "bounty", "fertility", "tempo", "water", "hardiness", "temperament", "sheen", "mark" }) do
        local isTold = areKnown(parts[name] or { name })
        T.eq(shown[name] ~= nil, isTold, name)
        shown[name] = nil
        if isTold then told = told + 1 else kept = kept + 1 end
      end
      T.eq(next(shown), nil, "a line of no trait")
    end
    T.truthy(told > 500 and kept > 500, "both cases are met")
  end)
end)
