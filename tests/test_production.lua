-- Production: what each fish makes in a second, and why; and the rested hours that raise it.
-- Implements docs/design/owner-forks.md#decided-rested-spend-2026-12-01: rested hours are spent only while fishing.
-- Rules: docs/design/gdd.md:185-189, :210-211, :221 and :347-350; shapes: docs/design/living-barrel.md section 1.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Production = ns.Production

-- What ns.Resident.facts says of a fish, as far as production reads it: tier 1 to 5, q 1 (Common) to 5 (Legendary).
local function fish(tier, q, yield, item, seasonal)
  return { item = item or 990001, tier = tier, q = q, yield = yield or 1, seasonal = seasonal == true }
end

-- Glimmer an hour, to a thousandth.
local function near(actual, expected, msg) T.near(actual, expected, 5e-4, msg) end

T.describe("A fish's own rate", function()
  -- K6 and K7 (gdd.md:185-186).
  T.it("follows the tier of its species and its quality", function()
    for tier, perHour in ipairs({ 30, 45, 70, 100, 130 }) do
      near(Production.own(fish(tier, 1)), perHour, "Common, tier " .. tier)
    end
    for q, perHour in ipairs({ 100, 120, 145, 175, 220 }) do
      near(Production.own(fish(4, q)), perHour, "tier IV, quality " .. q)
    end
    near(Production.own(fish(5, 5)), 286, "a Legendary of tier V")
  end)

  -- K8 (gdd.md:187): the yield trait, from 0.9 to 1.3. A fish on display is an adult in Living Barrel, so its stage is 1.
  T.it("follows its yield", function()
    near(Production.own(fish(1, 1, 0.9)), 27)
    near(Production.own(fish(1, 1, 1.3)), 39)
    near(Production.own(fish(3, 3, 1.3)), 131.95)
  end)

  -- owner-forks.md#decided-ground-rules-2026-12-01: seasonal fish have no production.
  T.it("is nothing for a seasonal fish, however fine", function()
    T.eq(Production.own(fish(1, 5, 1.3, 13755, true)), 0)
  end)
end)

-- A tank as Production reads it: { id, facts, output }, output being what ns.Care.output says of the fish's mood.
local function tank(...)
  local list = {}
  for i, facts in ipairs({ ... }) do list[i] = { id = i * 10, facts = facts, output = 1 } end
  return list
end

T.describe("An aura", function()
  -- K7 (gdd.md:186): an Epic or better resident gives its chamber-mates 5 %.
  T.it("comes from each other fish of Epic quality or better", function()
    local list = tank(fish(1, 4), fish(1, 1), fish(1, 5), fish(1, 3))
    near(Production.aura(list, 10), 0.05, "the Epic: from the Legendary alone")
    near(Production.aura(list, 20), 0.10, "the Common one: from both")
    near(Production.aura(list, 30), 0.05, "the Legendary: from the Epic alone")
    near(Production.aura(list, 40), 0.10, "the Rare one: from both")
    list[1].output, list[3].output = 0, 0.5
    near(Production.aura(list, 20), 0.10, "from both, hungry as they are")
  end)

  T.it("is nothing for a fish alone, and an Epic never raises its own rate", function()
    T.eq(Production.aura(tank(fish(1, 4)), 10), 0)
    T.eq(Production.aura(tank(fish(1, 3), fish(1, 3)), 10), 0)
  end)

  -- owner-forks.md#decided-ground-rules-2026-12-01: seasonal fish have no power.
  T.it("never comes from a seasonal fish", function()
    T.eq(Production.aura(tank(fish(1, 1), fish(1, 5, 1, 13756, true)), 10), 0)
  end)
end)

T.describe("The bonuses", function()
  -- K42 (gdd.md:221): the product of every production bonus stops at 4.
  T.it("multiply, up to four times", function()
    T.eq(Production.bonus(0, 1, 0), 1)
    T.near(Production.bonus(0.4, 1.5, 0.05), 2.205)
    T.near(Production.bonus(0.4, 1.5, 0.9), 3.99, 1e-9, "just below the cap")
    T.eq(Production.bonus(0.4, 1.5, 0.95), 4, "just above it")
    T.eq(Production.bonus(0.4, 1.5, 30), 4)
  end)
end)

-- Kinship after these catches: { item, second } each, item 0 for one that is no fish.
local function after(...)
  local kinship = {}
  for _, catch in ipairs({ ... }) do Production.note(kinship, catch[1], catch[2]) end
  return kinship
end
local function five(item) return after({ item, 7000 }, { item, 7001 }, { item, 7002 }, { item, 7003 }, { item, 7004 }) end
-- Both halves, for a species in a second.
local function kin(kinship, item, now, all, own, msg)
  local gotAll, gotOwn = Production.kinship(kinship, item, now)
  near(gotAll, all, (msg or "Kinship") .. ", every resident")
  near(gotOwn, own, (msg or "Kinship") .. ", its species")
end

T.describe("Kinship", function()
  -- K10 (gdd.md:189): 3 % for every resident, to 15 %, and a further 5 % for the caught species, to 25 %.
  T.it("grows with each catch, up to five", function()
    local kinship, expected = {}, { { 0.03, 0.05 }, { 0.06, 0.10 }, { 0.09, 0.15 }, { 0.12, 0.20 }, { 0.15, 0.25 }, { 0.15, 0.25 } }
    kin(kinship, 990001, 7000, 0, 0, "no catch")
    for i, halves in ipairs(expected) do
      Production.note(kinship, 990001, 7000 + i)
      kin(kinship, 990001, 7000 + i, halves[1], halves[2], i .. " catches")
      kin(kinship, 990002, 7000 + i, halves[1], 0, i .. " catches, another species")
    end
  end)

  -- living-barrel.md section 6: a catch that is no fish counts for the half that every resident has.
  T.it("counts a catch that is no fish for every resident, and for no species", function()
    local kinship = after({ 0, 7000 }, { 990001, 7001 }, { 0, 7002 })
    kin(kinship, 990001, 7002, 0.09, 0.05)
    kin(kinship, 990002, 7002, 0.09, 0)
    kin(kinship, 0, 7002, 0.09, 0, "no species at all")
  end)

  T.it("holds for 30 played minutes from the catch", function()
    local kinship = after({ 990001, 7000 }, { 990001, 7100 })
    kin(kinship, 990001, 8799, 0.06, 0.10, "1,799 s after the first")
    kin(kinship, 990001, 8800, 0.03, 0.05, "1,800 s after the first")
    kin(kinship, 990001, 8899, 0.03, 0.05, "1,799 s after the second")
    kin(kinship, 990001, 8900, 0, 0, "1,800 s after the second")
  end)

  T.it("keeps no catch that is 30 played minutes old", function()
    local kinship = after({ 990001, 7000 }, { 0, 7001 }, { 990002, 7001 })
    Production.note(kinship, 990001, 8800)
    T.deepEq(kinship, { { at = 7001, item = 0 }, { at = 7001, item = 990002 }, { at = 8800, item = 990001 } })
  end)

  -- Only a save whose played clock was damaged and lost holds such a catch. No repair grants anything (living-barrel.md
  -- section 7), so it must not wait for the clock to come round to it.
  T.it("ignores a catch from a later second than now, and drops it at the next one", function()
    local kinship = after({ 990001, 500000 })
    kin(kinship, 990001, 100, 0, 0)
    Production.note(kinship, 990001, 100)
    T.deepEq(kinship, { { at = 100, item = 990001 } })
  end)

  -- 100 is ours (TUNABLE).
  T.it("saves at most 100 catches, and none that it leaves out would have changed a bonus", function()
    local kinship = {}
    for i = 1, 6 do Production.note(kinship, 990001, 7000 + i) end
    for i = 1, 150 do
      Production.note(kinship, i % 4 == 0 and 0 or 990002, 7100 + i)
      T.truthy(#kinship <= 100, #kinship .. " saved")
      kin(kinship, 990001, 7100 + i, 0.15, 0.25, "after " .. i .. " of the other species")
    end
    T.eq(#kinship, 100)
    kin(kinship, 990001, 8801, 0.15, 0.25, "the first of six is over")
    kin(kinship, 990001, 8802, 0.15, 0.20, "the second is over")
  end)

  -- More than 20 species in 30 minutes: no water has them, but the limit is a limit.
  T.it("saves the newest 100 when no catch can be spared", function()
    local kinship = {}
    for i = 1, 125 do Production.note(kinship, i == 121 and 0 or 990000 + i % 25, 7000 + i) end
    T.eq(#kinship, 100)
    T.eq(kinship[1].at, 7026)
    T.eq(kinship[100].at, 7125)
    T.deepEq(kinship[96], { at = 7121, item = 0 }, "the last but four")
  end)

  -- A catch that is no fish raises the half that five newer catches of any kind fill.
  T.it("leaves out a catch that is no fish before one that a species still needs", function()
    local kinship = after({ 990001, 7000 }, { 0, 7001 })
    for i = 1, 99 do Production.note(kinship, 990001 + i % 20, 7001 + i) end
    T.eq(#kinship, 100)
    kin(kinship, 990001, 7100, 0.15, 0.25)
    T.eq(kinship[2].at, 7002)
    -- The same, with that catch and the fish before it in one second: they are over together, so it still is not needed.
    kinship = {}
    for i = 1, 96 do kinship[i] = { at = 7000 + i, item = 990001 + i % 20 } end
    kinship[97] = { at = 7096, item = 0 }
    for i = 97, 99 do kinship[i + 1] = { at = 7000 + i, item = 990001 + i % 20 } end
    Production.note(kinship, 990001, 7100)
    kin(kinship, 990002, 7100, 0.15, 0.25, "the species of the oldest")
    kin(kinship, 990001, 8895, 0.15, 0.05, "a second before that one is over")
  end)

  T.it("brings a longer list out of a save down to 100 at the next catch", function()
    local kinship = {}
    for i = 1, 250 do kinship[i] = { at = 7000 + i, item = i <= 6 and 990001 or 990002 } end
    Production.note(kinship, 990002, 7251)
    T.eq(#kinship, 100)
    kin(kinship, 990001, 7251, 0.15, 0.25)
    T.eq(kinship[100].at, 7251)
  end)
end)

T.describe("Repairing Kinship", function()
  T.it("leaves a sound list as it is, two catches of one second in their order included", function()
    local sound = { { at = 0, item = 6291 }, { at = 7000, item = 6303 }, { at = 7000, item = 0 }, { at = 7001, item = 6291 } }
    local kinship = ns.Util.deepCopy(sound)
    T.deepEq(Production.repair(kinship), {})
    T.deepEq(kinship, sound)
    T.deepEq(Production.repair({}), {})
  end)

  T.it("drops every odd entry, closes the holes and says how many", function()
    local kinship = {
      [1] = { at = 7000, item = 6291 }, [2] = "a word", [3] = false, [4] = {}, [5] = { at = 7001 }, [6] = { item = 6291 },
      [7] = { at = 7001.5, item = 6291 }, [8] = { at = -1, item = 6291 }, [9] = { at = "7001", item = 6291 },
      [10] = { at = 2 ^ 53, item = 6291 }, [11] = { at = 0 / 0, item = 6291 }, [12] = { at = 7001, item = 6291.5 },
      [13] = { at = 7001, item = -1 }, [14] = { at = 7001, item = "6291" }, [16] = { at = 7002, item = 0 },
      [-1] = { at = 7000, item = 6291 }, [0] = { at = 7000, item = 6291 }, [1.5] = { at = 7000, item = 6291 },
      odd = { at = 7003, item = 6291 },
    }
    T.deepEq(Production.repair(kinship), { "kinship: damaged entries dropped: 17" })
    T.deepEq(kinship, { { at = 7000, item = 6291 }, { at = 7002, item = 0 } })
    T.deepEq(Production.repair(kinship), {}, "the second time")
    T.deepEq(Production.repair({ false }), { "kinship: damaged entries dropped: 1" })
  end)

  T.it("puts catches back in the order of time", function()
    local kinship = { { at = 7002, item = 6291 }, { at = 7000, item = 6303 }, { at = 7002, item = 0 }, { at = 7001, item = 0 } }
    T.deepEq(Production.repair(kinship), { "kinship: was out of order, now by time" })
    T.deepEq(kinship, { { at = 7000, item = 6303 }, { at = 7001, item = 0 }, { at = 7002, item = 6291 }, { at = 7002, item = 0 } })
  end)
end)

T.describe("A played clock that was damaged and starts again", function()
  -- living-barrel.md section 7: no repair grants anything. ns.Clock.repair puts a lost played second at 0.
  T.it("leaves no catch for a later second to bring back", function()
    local clock, kinship = { played = -1, serverDay = 0, dayOffset = 0, lastLogout = 0, fastSec = 0 }, { { at = 1, item = 6291 } }
    ns.Clock.repair(clock)
    T.deepEq(Production.repair(kinship, clock.played), { "kinship: catches out of step with the clock dropped: 1" })
    ns.Clock.fished(clock) -- a cast alone
    ns.Clock.advance(clock, 1)
    kin(kinship, 6291, clock.played, 0, 0)
  end)

  T.it("keeps the catches up to its own second", function()
    local kinship = { { at = 6999, item = 6291 }, { at = 7000, item = 0 }, { at = 7001, item = 6291 }, { at = 7002, item = 0 } }
    T.deepEq(Production.repair(kinship, 7000), { "kinship: catches out of step with the clock dropped: 2" })
    T.deepEq(kinship, { { at = 6999, item = 6291 }, { at = 7000, item = 0 } })
  end)

  -- ns.Clock.repair goes back to the last cast, which may be hours too early: every older catch would look fresh again.
  T.it("leaves none at all when it was rebuilt, since nobody knows how old they are", function()
    local clock, kinship = { played = "9000", fishedAt = 7004, serverDay = 0, dayOffset = 0, lastLogout = 0, fastSec = 0 }, five(6291)
    ns.Clock.repair(clock)
    T.deepEq(Production.repair(kinship, clock.played, true), { "kinship: catches out of step with the clock dropped: 5" })
    ns.Clock.fished(clock) -- a cast alone
    kin(kinship, 6291, clock.played, 0, 0)
    T.deepEq(kinship, {})
  end)
end)

-- Four fish of one Common tier I species at yield 1.0, the owner's first tank.
local function starter() return tank(fish(1, 1), fish(1, 1), fish(1, 1), fish(1, 1)) end
-- What a whole tank makes in an hour, by the units of one second: 3,600,000 of them are one Glimmer (living-barrel.md).
local function hourly(rates)
  local units = 0
  for _, rate in pairs(rates) do units = units + rate.units * 3600 end
  return units / 3600000
end

T.describe("What a tank makes", function()
  -- gdd.md:347-350, with K10's 1.40 and K32's 1.5.
  T.it("is 120 Glimmer an hour for four starter fish, 168 with Kinship and 252 when rested too", function()
    local quiet = { kinship = {}, now = 7004, fishing = true, rested = 1 }
    local kindred = { kinship = five(990001), now = 7004, fishing = true, rested = 1 }
    local rested = { kinship = five(990001), now = 7004, fishing = true, rested = 1.5 }
    T.eq(hourly(Production.rates(starter(), quiet)), 120)
    T.eq(hourly(Production.rates(starter(), kindred)), 168)
    T.eq(hourly(Production.rates(starter(), rested)), 252)
    rested.kinship = {}
    T.eq(hourly(Production.rates(starter(), rested)), 180, "rested, from the first cast on, with nothing caught yet")
    kindred.now = 8802
    T.near(hourly(Production.rates(starter(), kindred)), 139.2, 1e-9, "with two of the five catches left")
  end)

  -- K46 (gdd.md:225) and the owner's decision: Kinship and rested hours count only while fishing.
  T.it("has no Kinship and no rested bonus while the player is not fishing", function()
    local ctx = { kinship = five(990001), now = 7004, fishing = false, rested = 1.5 }
    T.eq(hourly(Production.rates(starter(), ctx)), 120)
  end)

  T.it("gives each fish the Kinship of its own species, and its mood outside every bonus", function()
    local list = tank(fish(1, 1), fish(1, 1, 1, 990002), fish(1, 1), fish(1, 1), fish(1, 1, 1, 13755, true))
    list[3].output, list[4].output = 0.5, 0
    local rates = Production.rates(list, { kinship = five(990001), now = 7004, fishing = true, rested = 1.5 })
    local function rate(id, own, perHour, units)
      near(rates[id].own, own, id .. " own")
      near(rates[id].perHour, perHour, id .. " perHour")
      T.eq(rates[id].units, units, id .. " units")
    end
    rate(10, 30, 63, 63000) -- 30 x 1.40 x 1.5
    rate(20, 30, 51.75, 51750) -- another species: 30 x 1.15 x 1.5
    rate(30, 30, 31.5, 31500) -- peckish
    rate(40, 30, 0, 0) -- sulking
    rate(50, 0, 0, 0) -- seasonal
    rates[10], rates[20], rates[30], rates[40], rates[50] = nil, nil, nil, nil, nil
    T.deepEq(rates, {}, "and nothing else")
  end)

  T.it("lets two Epics raise each other, once each, whether anyone fishes or not", function()
    local list = tank(fish(1, 4), fish(1, 4), fish(1, 1))
    local rates = Production.rates(list, { kinship = {}, now = 0, fishing = false, rested = 1 })
    near(rates[10].own, 52.5) -- 30 x 1.75
    near(rates[10].perHour, 55.125) -- and 5 %
    T.deepEq(rates[20], rates[10])
    near(rates[30].perHour, 33, "a Common one beside them: 5 % from each")
  end)

  T.it("stops at four times a fish's own rate", function()
    local epics = {}
    for i = 1, 25 do epics[i] = fish(1, 4) end
    local list = tank(unpack(epics))
    list[2].output = 0.5
    local rates = Production.rates(list, { kinship = five(990001), now = 7004, fishing = true, rested = 1.5 })
    T.eq(rates[10].units, 210000) -- 30 x 1.75 x 4
    T.eq(rates[20].units, 105000, "a peckish one: its mood stands outside the cap")
  end)

  -- The save holds no fraction (gdd.md:732).
  T.it("is a whole number of units, to the nearest, for every fish there can be", function()
    for tier = 1, 5 do
      for q = 1, 5 do
        for step = 0, 8 do
          local list = tank(fish(tier, q, 0.9 + step * 0.05), fish(1, 5))
          list[1].output = step % 2 == 0 and 1 or 0.5
          local rate = Production.rates(list, { kinship = five(990002), now = 7004, fishing = true, rested = 1.5 })[10]
          T.eq(rate.units % 1, 0)
          T.near(rate.units, rate.perHour * 1000, 0.5 + 1e-6)
        end
      end
    end
    local list = tank(fish(2, 1), fish(1, 4))
    local rates = Production.rates(list, { kinship = five(990002), now = 7004, fishing = true, rested = 1 })
    T.eq(rates[10].units, 54338, "a half goes up: 45 x 1.15 x 1.05 = 54.3375")
  end)
end)

local Rested = ns.Rested

T.describe("Rested hours", function()
  -- K31 (gdd.md:210): a new install starts with 4.
  T.it("are four for a new aquarium", function()
    T.deepEq(Rested.new(), { centiHours = 400, sec = 0 })
    T.eq(Rested.hours(Rested.new()), 4)
  end)

  -- K32 (gdd.md:211), a hundredth of an hour at a time.
  T.it("raise production to 1.5 while fishing, and 36 s of it use a hundredth of an hour", function()
    local r = Rested.new()
    for second = 1, 35 do T.eq(Rested.spend(r, 1, true), 1.5, "second " .. second) end
    T.deepEq(r, { centiHours = 400, sec = 35 })
    T.eq(Rested.spend(r, 1, true), 1.5)
    T.deepEq(r, { centiHours = 399, sec = 0 })
    T.eq(Rested.hours(r), 3.99)
  end)

  -- The owner's decision itself.
  T.it("are spent only while fishing", function()
    local r = Rested.new()
    Rested.spend(r, 20, true)
    for _ = 1, 100 do T.eq(Rested.spend(r, 1, false), 1) end
    T.deepEq(r, { centiHours = 400, sec = 20 })
  end)

  T.it("last four hours of fishing, and then pay nothing more", function()
    local r = Rested.new()
    for second = 1, 4 * 3600 do T.eq(Rested.spend(r, 1, true), 1.5, "second " .. second) end
    T.deepEq(r, { centiHours = 0, sec = 0 })
    T.eq(Rested.hours(r), 0)
    T.eq(Rested.spend(r, 1, true), 1, "the second after")
    T.deepEq(r, { centiHours = 0, sec = 0 })
  end)

  T.it("take a longer step whole, and never go below nothing", function()
    local r = Rested.new()
    T.eq(Rested.spend(r, 100, true), 1.5)
    T.deepEq(r, { centiHours = 398, sec = 28 })
    r = { centiHours = 1, sec = 35 }
    T.eq(Rested.spend(r, 50, true), 1.5, "a step that begins on the last second")
    T.deepEq(r, { centiHours = 0, sec = 0 })
  end)
end)

T.describe("Repairing the rested hours", function()
  -- living-barrel.md section 7: no repair grants anything, so a lost pool comes back empty.
  local function repaired(centiHours, sec, notes)
    local r = { centiHours = centiHours, sec = sec }
    local got = Rested.repair(r)
    local label = tostring(centiHours) .. ", " .. tostring(sec)
    T.eq(#got, notes, label .. ": notes")
    T.deepEq(Rested.repair(r), {}, label .. ": the second time")
    return r.centiHours .. " " .. r.sec
  end

  T.it("leaves a sound pool as it is", function()
    for _, sound in ipairs({ { 400, 0 }, { 800, 35 }, { 1, 35 }, { 0, 0 } }) do
      T.eq(repaired(sound[1], sound[2], 0), sound[1] .. " " .. sound[2])
    end
  end)

  T.it("empties a damaged one, and cuts one above eight hours", function()
    T.eq(repaired(nil, nil, 2), "0 0")
    for _, bad in ipairs({ -1, 399.5, 2 ^ 53, 0 / 0, "400", false }) do T.eq(repaired(bad, 0, 1), "0 0") end
    T.eq(repaired(801, 5, 1), "800 5")
  end)

  T.it("takes the hundredth in use as used, when how much of it was is lost", function()
    for _, bad in ipairs({ -1, 36, 0.5, "0", false }) do T.eq(repaired(399, bad, 1), "399 35") end
    T.eq(repaired(0, 12, 1), "0 0", "nothing is in use of an empty pool")
  end)

  T.it("says what became of it", function()
    T.deepEq(Rested.repair({ centiHours = -1, sec = 0 }), { "rested.centiHours was damaged: now 0" })
    T.deepEq(Rested.repair({ centiHours = 7, sec = 99 }), { "rested.sec was damaged: now 35" })
  end)
end)

-- The parts as ns.Living will join them, with real fish: Raw Brilliant Smallfish 6291 and Raw Winter Squid 13755
-- (Data/Species.lua). Their traits cannot be read, so their yield is the plain 1.0.
T.describe("Fishing beside a tank", function()
  T.it("makes 252 Glimmer an hour, then 120 with no rested hours spent once the fishing has stopped, and 60 when hungry", function()
    local clock, rested, kinship, list, residents = ns.Clock.new(), Rested.new(), {}, {}, {}
    ns.Clock.advance(clock, 7000)
    for id, item in ipairs({ 6291, 6291, 6291, 6291, 13755 }) do
      local roll = { item = item, grade = 3, w = 120, q = 1, traits = "synthetic" }
      local r = ns.Resident.new(roll, "brook", { map = 37, ts = 1766000000, n = id, who = 0 })
      ns.Care.arrive(r, clock.played)
      residents[id], list[id] = r, { id = id, facts = ns.Resident.facts(r) }
      ns.Clock.fished(clock)
      Production.note(kinship, 6291, clock.played)
    end
    local function second()
      ns.Clock.advance(clock, 1)
      for id, r in ipairs(residents) do list[id].output = ns.Care.output((ns.Care.mood(r, clock.played))) end
      local fishing = ns.Clock.isFishing(clock)
      return hourly(Production.rates(list, { kinship = kinship, now = clock.played, fishing = fishing,
        rested = Rested.spend(rested, 1, fishing) }))
    end
    for _ = 1, 299 do T.eq(second(), 252) end
    T.deepEq(rested, { centiHours = 392, sec = 11 })
    local saved = ns.Util.deepCopy(kinship)
    for _ = 300, 1199 do T.eq(second(), 120) end
    for _ = 1200, 2000 do T.eq(second(), 60) end
    T.deepEq(rested, { centiHours = 392, sec = 11 })
    T.deepEq(kinship, saved, "looking at the rates changes nothing")
  end)
end)
