-- Sim/Nursery.lua: room for the young, and which roe hatch. Implements docs/design/owner-forks.md#decided-keep-rule-2026-12-01.
-- Rules: docs/design/gdd.md:430, :435-439 and rows K4, K11, K23, K24 and K28; talents: docs/design/keepers-path.md:204-207.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local ns = {}
for _, f in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Genetics.lua", "Sim/Resident.lua", "Sim/Care.lua", "Sim/Aquarium.lua",
  "Sim/Breeding.lua", "Sim/Nursery.lua", "Data/Constants.lua", "Data/Genes.lua", "Data/Species.lua" }) do
  assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
end
local Nursery, Genetics, defs = ns.Nursery, ns.Genetics, ns.Genes.defs

local PLAYED = 100000

-- A roe's traits: a plain fish that is Hardy, but for the pairs that `with` names.
local function traits(with)
  local g = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "0", "0" }, bounty2 = { "0", "0" },
    hardiness = { "Hardy", "Hardy" }, temperament = { "Placid", "Placid" }, sheen = { "Plain", "Plain" }, mark = { "none", "none" },
    fertility = { "1", "1" }, tempo = { "1", "1" }, water = { "fresh", "fresh" } }
  for trait, pair in pairs(with or {}) do g[trait] = pair end
  return Genetics.serialize(defs, g)
end

-- A clutch whose roe are ready, as the save holds it. Its roe are told apart by their traits: "roe 1", "roe 2" and so on,
-- which nobody can read. fields: what is different about it.
local function clutch(roe, fields)
  local c = { a = 11, b = 12, gen = 2, item = 6291, left = 0, roe = {} }
  for i = 1, roe do c.roe[i] = { traits = "roe " .. i } end
  for field, value in pairs(fields or {}) do c[field] = value end
  return c
end

-- The save's aquarium with these clutches, so many bought slots and so many fry of earlier clutches, ids 1 up.
local function aquarium(clutches, bought, fry)
  local aq = ns.Aquarium.new()
  aq.nursery = Nursery.newState()
  aq.nursery.clutch, aq.nursery.slots, aq.nextId = clutches or {}, bought or 0, (fry or 0) + 1
  for id = 1, fry or 0 do aq.residents[id] = { item = 6291, at = "nursery", stage = 1 } end
  return aq
end

local function context(talents, hasCask) return { hasCask = hasCask ~= false, talents = talents or {}, played = PLAYED } end

local function traitsOf(list)
  local out = {}
  for i, each in ipairs(list) do out[i] = (each.r or each).traits end
  return table.concat(out, ", ")
end

T.describe("A clutch in the only slot", function()
  T.it("gives one fry, and the other four roe are restocked for 1 Glimmer and 1 XP each", function()
    local aq = aquarium({ clutch(5) })
    local fry, restocked, pay = Nursery.hatch(aq, 1, { 3 }, context())
    T.eq(traitsOf(fry), "roe 3")
    T.eq(traitsOf(restocked), "roe 1, roe 2, roe 4, roe 5")
    T.deepEq(pay, { glimmer = 4, xp = 4 + 15 })
    T.deepEq(aq.nursery.clutch, {})
    T.eq(aq.residents[fry[1].id], fry[1].r, "the saved one")
  end)
end)

T.describe("The places of the Nursery", function()
  T.it("are a new account's to earn: none is bought, and no clutch is waiting", function()
    T.deepEq(Nursery.newState(), { slots = 0, clutch = {}, spawns = 0 })
  end)

  T.it("are one with the Banded Cask, one more for each that was bought and one for Nursery Wing", function()
    T.eq(Nursery.slots(aquarium(), true, {}), 1)
    T.eq(Nursery.slots(aquarium({}, 2), true, {}), 3)
    T.eq(Nursery.slots(aquarium({}, 3), true, { nurseryWing = 1 }), 5, "the most there are (gdd.md:496)")
  end)

  T.it("are none before the Cask, whatever was bought or learned", function()
    T.eq(Nursery.slots(aquarium({}, 3), false, { nurseryWing = 1 }), 0)
  end)

  T.it("are taken by a pending clutch, one each, and by a fry, one each, and by no other fish", function()
    local aq = aquarium({ clutch(9), clutch(2) }, 3, 1)
    T.eq(Nursery.used(aq), 3)
    aq.residents[2], aq.residents[3] = { at = "brook" }, { at = "reserve" }
    T.eq(Nursery.used(aq), 3)
    T.eq(Nursery.used(aquarium()), 0)
  end)
end)

T.describe("A hatch", function()
  -- Hatches the first clutch. Returns how many fry, how many restocked and the pay, or the reason after a refusal, which
  -- must leave everything as it was.
  local function hatch(aq, picks, ctx)
    local before = ns.Util.deepCopy(aq)
    local fry, restocked, pay = Nursery.hatch(aq, 1, picks, ctx or context())
    if fry then return #fry, #restocked, pay end
    T.deepEq(aq, before, "nothing changes")
    T.eq(pay, nil)
    return restocked
  end

  T.it("may restock them all", function()
    local fry, restocked, pay = hatch(aquarium({ clutch(5) }), {})
    T.eq(fry, 0)
    T.eq(restocked, 5)
    T.deepEq(pay, { glimmer = 5, xp = 5 })
  end)

  T.it("takes as many roe as there are free slots, the clutch's own among them, and is refused whole beyond that", function()
    T.eq(hatch(aquarium({ clutch(5) }), { 1, 2 }), "slot")
    -- Four slots hold two clutches and a fry: one is free, and the clutch's own.
    T.eq(hatch(aquarium({ clutch(5), clutch(2) }, 3, 1), { 1, 2, 3 }), "slot")
    T.eq(hatch(aquarium({ clutch(5), clutch(2) }, 3, 1), { 4, 2 }), 2)
    T.eq(hatch(aquarium({ clutch(5) }, 1), { 1, 2, 3 }, context({ nurseryWing = 1 })), 3)
  end)

  T.it("is refused for a roe that is picked twice or does not exist, even with room for it", function()
    for name, picks in pairs({ ["twice"] = { 2, 1, 2 }, ["one too far"] = { 6 }, ["none at 0"] = { 0 }, ["no number of a roe"] = { 1.5 } }) do
      T.eq(hatch(aquarium({ clutch(5) }, 3), picks), "pick", name)
    end
  end)

  T.it("waits until the roe are ready, to the second, and restocks none before", function()
    T.eq(hatch(aquarium({ clutch(5, { left = 1 }) }), { 1 }), "early")
    T.eq(hatch(aquarium({ clutch(5, { left = 1 }) }), {}), "early")
  end)

  T.it("is refused for a clutch that is not there", function()
    T.eq(hatch(aquarium(), {}), "gone")
  end)

  T.it("numbers its fry on from the aquarium's next id, in the order of the roe, and takes no other clutch away", function()
    local aq = aquarium({ clutch(2), clutch(3, { a = 21, b = 22 }), clutch(2, { a = 31 }) }, 3, 1)
    aq.nextId = 40
    local older = ns.Util.deepCopy(aq.residents[1])
    local fry = Nursery.hatch(aq, 2, { 3, 1 }, context({ nurseryWing = 1 }))
    T.eq(traitsOf(fry), "roe 1, roe 3")
    T.eq(fry[1].id, 40)
    T.eq(fry[2].id, 41)
    T.eq(aq.nextId, 42)
    T.eq(aq.residents[40].p1, 21)
    T.eq(aq.residents[41], fry[2].r)
    T.deepEq(aq.residents[1], older, "an older fry stays as it is")
    T.eq(#aq.nursery.clutch, 2)
    T.eq(aq.nursery.clutch[1].a, 11)
    T.eq(aq.nursery.clutch[2].a, 31)
  end)

  -- Only a save changed by hand gets there. Above 2^53 two whole numbers are one, and so would two fry be.
  T.it("is refused while no sound number is left for each of its fry and for the next fish", function()
    local LAST = 2 ^ 53 - 1 -- the largest whole number a save may hold (living-barrel.md section 1)
    local function from(nextId, picks)
      local aq = aquarium({ clutch(5) }, 3)
      aq.nextId = nextId
      local result = hatch(aq, picks)
      return result, aq.nextId
    end
    T.eq(from(LAST - 1, { 1, 2 }), "id")
    T.eq(from(LAST, { 1 }), "id")
    local fry, nextId = from(LAST - 2, { 1, 2 })
    T.eq(fry, 2)
    T.eq(nextId, LAST)
    T.eq(from(LAST, {}), 0, "to restock them takes no id")
  end)

  T.it("hands back the restocked roe with their species, for the log", function()
    local _, restocked = Nursery.hatch(aquarium({ clutch(2) }), 1, { 1 }, context())
    T.deepEq(restocked, { { item = 6291, traits = "roe 2" } })
  end)

  -- docs/design/gdd.md:436 pays each restocked roe, as Sim/Game.lua pays a restocked seasonal catch. Only the hatch is power.
  T.it("pays nothing for a seasonal fry, and the usual for each roe put back", function()
    local winter = { item = 13755 } -- Raw Winter Squid: docs/research/forever-fishing.md:197
    local fry, restocked, pay = hatch(aquarium({ clutch(5, winter) }), { 1 })
    T.eq(fry, 1)
    T.eq(restocked, 4)
    T.deepEq(pay, { glimmer = 4, xp = 4 })
  end)

  -- A respec (K55) can take Nursery Wing back while both slots are in use. No clutch is lost for it, or stuck.
  T.it("gives a fry the clutch's own slot when there are more clutches than slots, and no more than that", function()
    T.eq(hatch(aquarium({ clutch(5), clutch(5) }), { 1, 2 }), "slot")
    T.eq(hatch(aquarium({ clutch(5), clutch(5) }), { 1 }), 1)
    T.eq(hatch(aquarium({ clutch(5) }), { 1 }, context({}, false)), "slot", "without the Cask there is no slot at all")
  end)
end)

T.describe("A fry", function()
  -- Hatches the one roe of a clutch, changed as `roe` says, and returns its record.
  local function hatched(roe, fields, talents)
    local c = clutch(1, fields)
    for field, value in pairs(roe) do c.roe[1][field] = value end
    return Nursery.hatch(aquarium({ c }), 1, { 1 }, context(talents))[1].r
  end

  T.it("is a resident of the Nursery with its parents, its generation and no hour of care, fed for 20 minutes", function()
    local r = hatched({ traits = traits() })
    -- 6291 is Brilliant Smallfish, 0.10 pounds at its lightest (Data/Species.lua). A fry has no grade of its own yet.
    T.deepEq(r, { item = 6291, at = "nursery", grade = 1, w = 10, q = 1, traits = traits(), stage = 1, careSec = 0,
      fedUntil = PLAYED + 20 * 60, makeUntil = 0, acc = 0, flags = 0, p1 = 11, p2 = 12, gen = 2,
      origin = { map = 0, ts = 0, n = 0, who = 0 } })
  end)

  T.it("is left alone by the repair at the next login, whatever its roe was", function()
    local aq = aquarium({ clutch(3), clutch(2) }, 3)
    aq.nursery.clutch[1].roe[2].frail, aq.nursery.clutch[1].roe[2].byPity = true, true
    Nursery.hatch(aq, 1, { 1, 2 }, context({ carefulNetting = 1 }))
    local before = ns.Util.deepCopy(aq)
    T.deepEq(ns.Aquarium.repair(aq, ns.Resident.check), {}, "notes")
    T.deepEq(aq, before)
  end)

  T.it("has the quality that its card adds up", function()
    T.eq(hatched({ traits = traits({ sheen = { "Gleam", "Gleam" } }) }).q, 2, "Hardy 1 + Gleam 4 is Uncommon (K14)")
  end)

  T.it("is fed 10 minutes longer for each rank of Careful Netting", function()
    T.eq(hatched({}, nil, { carefulNetting = 1 }).fedUntil, PLAYED + 30 * 60)
    T.eq(hatched({}, nil, { carefulNetting = 2 }).fedUntil, PLAYED + 40 * 60)
  end)

  T.it("stays Frail, and stays marked as Tide's Favor's gift, when its roe was", function()
    T.eq(hatched({ frail = true }).flags, 8)
    local gift = hatched({ byPity = true })
    T.eq(ns.Resident.has(gift, "forced"), true)
    T.eq(gift.flags, 4)
    T.eq(hatched({ frail = true, byPity = true }).flags, 12)
  end)
end)

T.describe("The Reserve", function()
  T.it("has its bought places and five more for each rank of Reserve Keeper, 70 at most", function()
    local aq = aquarium()
    T.eq(Nursery.reserve(aq, {}), 10)
    T.eq(Nursery.reserve(aq, { reserveKeeper = 1 }), 15)
    aq.reserve.slots = 60
    T.eq(Nursery.reserve(aq, { reserveKeeper = 2 }), 70)
  end)
end)

T.describe("A purchase", function()
  -- Tries to buy nine times, which is more than there is. Returns the prices as they were asked, the prices paid and the last
  -- reason.
  local function buyAll(aq, which, nextPrice)
    local asked, paid, last = {}, {}, nil
    for _ = 1, 9 do
      asked[#asked + 1] = nextPrice(aq)
      local price, why = Nursery.buy(aq, which, 1000000, true)
      paid[#paid + 1], last = price, why
    end
    return table.concat(asked, " "), table.concat(paid, " "), last
  end

  T.it("adds the Nursery's slots one by one, for 2,100, 8,400 and 25,200 Glimmer", function()
    local aq = aquarium()
    T.eq(Nursery.buy(aq, "nursery", 2100, true), 2100, "with just enough")
    T.eq(Nursery.slots(aq, true, {}), 2)
    local asked, paid, why = buyAll(aq, "nursery", Nursery.nextSlot)
    T.eq(asked, "8400 25200")
    T.eq(paid, "8400 25200")
    T.eq(why, "max")
    T.eq(Nursery.slots(aq, true, {}), 4)
    T.eq(aq.reserve.slots, 10)
  end)

  T.it("adds the Reserve's places ten by ten, for 1,400, 4,200, 11,200, 22,400 and 42,000 Glimmer", function()
    local aq = aquarium()
    T.eq(Nursery.buy(aq, "reserve", 1400), 1400, "with just enough, and before the Cask")
    T.eq(Nursery.reserve(aq, {}), 20)
    local asked, paid, why = buyAll(aq, "reserve", Nursery.nextReserve)
    T.eq(asked, "4200 11200 22400 42000")
    T.eq(paid, "4200 11200 22400 42000")
    T.eq(why, "max")
    T.eq(Nursery.reserve(aq, {}), 60)
    T.eq(aq.nursery.slots, 0)
  end)

  T.it("is refused for one Glimmer too little, for a slot before the first one, and for what is not on sale", function()
    local aq = aquarium()
    local function why(...)
      local price, reason = Nursery.buy(aq, ...)
      T.eq(price, nil)
      return reason
    end
    T.eq(why("nursery", 2099, true), "glimmer")
    T.eq(why("reserve", 1399, true), "glimmer")
    T.eq(why("nursery", 1000000, false), "cask")
    T.raises(function() Nursery.buy(aq, "brook", 1000000, true) end, "not on sale")
    T.deepEq(aq, aquarium())
  end)
end)

T.describe("From a pair to its fry", function()
  T.it("a clutch of Breeding's hatches when its two hours are over, and its young know where they come from", function()
    local aq = aquarium({}, 1)
    aq.nextId = 13
    local parents = { { id = 11, r = { p1 = 1, p2 = 2, gen = 3 } }, { id = 12, r = { p1 = 2, p2 = 5, gen = 2 } } }
    for _, fish in ipairs(parents) do
      fish.r.item, fish.r.at, fish.r.stage, fish.r.traits = 6291, "brook", 3, traits()
      aq.residents[fish.id] = fish.r
    end
    local spawn = ns.Breeding.start(parents[1], parents[2], { state = { nursery = aq.nursery, pity = {} }, defs = defs, seed = 1,
      played = PLAYED, moods = { [11] = "content", [12] = "content" }, chambers = aq.chambers, waiting = 0, room = 1, extras = {},
      talents = {}, free = Nursery.slots(aq, true, {}) - Nursery.used(aq) })
    T.eq(Nursery.used(aq), 1)
    T.eq(select(2, Nursery.hatch(aq, 1, { 1, 4 }, context())), "early")
    T.eq(ns.Breeding.tick(spawn, 7200, false, aq), true)
    aq.residents[11], aq.residents[12] = nil, nil -- both are gone for good by now
    local fry, restocked = Nursery.hatch(aq, 1, { 1, 4 }, context())
    T.eq(#restocked, 2)
    for i, roe in ipairs({ 1, 4 }) do
      local r = aq.residents[12 + i]
      T.eq(r, fry[i].r)
      T.eq(r.traits, spawn.roe[roe].traits)
      T.eq(r.p1 .. " " .. r.p2, "11 12")
      T.eq(r.gen, 4, "one on from the older line")
      T.eq(r.flags, 8, "Frail: its parents share one")
    end
  end)
end)

T.describe("500 hatches", function()
  T.it("turn every roe into one fry or one restocked row, never both and never neither", function()
    local hatches, refusals, seed = 0, 0, 0
    while hatches < 500 do
      seed = seed + 1
      local rng = ns.Rolls.newStream(ns.Rolls.seedFrom("hatch", seed))
      local function upTo(most) return math.floor(rng() * (most + 1)) end
      local bought, wing = upTo(3), upTo(1)
      local slots = 1 + bought + wing
      local others = upTo(slots - 1)
      local fryBefore, size = upTo(others), 2 + upTo(7)
      local clutches = {}
      for i = 1, others - fryBefore do clutches[i] = clutch(2, { a = 90 + i }) end
      local at = 1 + upTo(#clutches)
      table.insert(clutches, at, clutch(size))
      local aq, picks, isPicked = aquarium(clutches, bought, fryBefore), {}, {}
      for i = 1, size do
        if rng() < 0.4 then table.insert(picks, 1 + upTo(#picks), i) isPicked["roe " .. i] = true end
      end

      local fry, restocked, pay = Nursery.hatch(aq, at, picks, context({ nurseryWing = wing }))
      if #picks > slots - others then
        refusals = refusals + 1
        T.eq(restocked, "slot")
      else
        hatches = hatches + 1
        local seen = {}
        for id, r in pairs(aq.residents) do
          if id > fryBefore then
            T.eq(isPicked[r.traits], true, "a fry was picked")
            seen[r.traits] = (seen[r.traits] or 0) + 1
          end
        end
        for _, row in ipairs(restocked) do
          T.eq(isPicked[row.traits], nil, "a restocked roe was not")
          seen[row.traits] = (seen[row.traits] or 0) + 1
        end
        for i = 1, size do T.eq(seen["roe " .. i], 1, "seed " .. seed .. ", roe " .. i) end
        T.eq(#fry + #restocked, size)
        T.eq(Nursery.used(aq), others + #picks)
        T.eq(pay.glimmer, size - #picks)
        T.eq(pay.xp, size - #picks + 15 * #picks)
      end
    end
    T.truthy(refusals > 50, refusals .. " refusals")
  end)
end)
