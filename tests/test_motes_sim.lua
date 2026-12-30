-- Motes: production falls as motes, and they lie on the floor until the player takes them.
-- Implements docs/design/brief.md#decided-brief-2026-12-01, point 2: the core loop of a virtual tank, its mechanics only.
-- Rules: docs/design/gdd.md:188 (K9), :216 (K37), :230 (K51) and :343; shapes: docs/design/living-barrel.md sections 1, 5, 6 and 11.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Motes = ns.Motes

T.describe("A mote's worth", function()
  -- K51 (gdd.md:230): 1 to 5 Glimmer. One for each 30 a fish makes in an hour (living-barrel.md section 6).
  T.it("follows its fish's own rate, from 1 to 5", function()
    for own, value in pairs({ [0] = 1, [29] = 1, [30] = 1, [59] = 1, [60] = 2, [149] = 4, [150] = 5, [400] = 5 }) do
      T.eq(Motes.value(own), value, "at " .. own .. " an hour")
    end
  end)
end)

T.describe("The floor's limit", function()
  -- K9 (gdd.md:188): 4 played hours of production, at the fish's own rates (living-barrel.md section 6).
  T.it("is what the fish on display make in four hours, in whole Glimmer", function()
    T.eq(Motes.cap({ 30, 30, 30, 30 }), 480)
    T.eq(Motes.cap({ 28.5, 61.9875 }), 361, "361.95")
    T.eq(Motes.cap({ 0, 0 }), 0, "two seasonal fish")
    T.eq(Motes.cap({}), 0)
  end)

  -- Three of tier II with a yield of 1.15, and one of tier I: 4 x 185.25. Floating point gives 740.9999999999999.
  T.it("does not lose a Glimmer to rounding", function()
    local owns = {}
    for i, f in ipairs({ { 2, 1.15 }, { 2, 1.15 }, { 2, 1.15 }, { 1, 1 } }) do
      owns[i] = ns.Production.own({ tier = f[1], q = 1, yield = f[2] })
    end
    T.eq(Motes.cap(owns), 741)
  end)
end)

-- 3,600,000 units are one Glimmer (living-barrel.md section 1), so 1,000 a second are one Glimmer an hour.
local function fish(id, own, perHour, acc)
  return { r = { acc = acc or 0 }, id = id, own = own, units = (perHour or own) * 1000 }
end

-- Brookwater as the save holds it, at its third frame.
local function brook(floor, part) return { level = 3, floor = floor or 0, part = part or 0 } end

-- Sheds sec seconds in steps of `by`. Returns the motes one after another: { second, from, value }.
local function pass(chamber, list, sec, cap, by)
  local all = {}
  for at = by or 1, sec, by or 1 do
    for _, mote in ipairs(Motes.shed(chamber, list, by or 1, cap)) do
      all[#all + 1] = { at = at, from = mote.from, value = mote.value }
    end
  end
  return all
end

T.describe("Shedding", function()
  -- K6: a Common fish of tier I makes 30 Glimmer an hour.
  T.it("has a fish that makes 30 an hour shed its first mote of 1 at second 120, and thirty in the hour", function()
    local chamber, list = brook(), { fish(7, 30) }
    T.deepEq(pass(chamber, list, 119, 120), {})
    T.deepEq(chamber, brook(0))
    T.eq(list[1].r.acc, 3570000)
    T.deepEq(Motes.shed(chamber, list, 1, 120), { { from = 7, value = 1 } })
    T.deepEq(chamber, brook(1), "on the floor at once")
    T.eq(list[1].r.acc, 0)
    T.eq(#pass(chamber, list, 3480, 120), 29)
    T.deepEq(chamber, brook(30))
  end)

  T.it("makes one mote of what a finer fish makes meanwhile, and keeps what is over", function()
    local chamber, list = brook(), { fish(7, 75, 189) } -- a mote of 2; Kinship and rested hours raise 75 to 189
    T.deepEq(pass(chamber, list, 115, 300), { { at = 39, from = 7, value = 2 }, { at = 77, from = 7, value = 2 },
      { at = 115, from = 7, value = 2 } })
    T.eq(chamber.floor, 6)
    T.eq(list[1].r.acc, 135000, "115 x 189,000 less three times 7,200,000")
  end)

  T.it("has each fish shed for itself, in the order of the list", function()
    local chamber, list = brook(), { fish(3, 150, 150, 17900000), fish(4, 30, 15, 3500000), fish(9, 60, 60, 7150000) }
    T.deepEq(pass(chamber, list, 7, 960), { { at = 1, from = 3, value = 5 }, { at = 1, from = 9, value = 2 },
      { at = 7, from = 4, value = 1 } })
  end)

  T.it("comes to the same in steps of one second and of five", function()
    local function hour(by)
      local chamber, list = brook(), { fish(1, 30), fish(2, 75, 189), fish(3, 286, 1144), fish(4, 45, 22.5) }
      local motes = pass(chamber, list, 3600, 1500, by)
      for _, mote in ipairs(motes) do mote.at = nil end
      return { floor = chamber.floor, motes = motes, acc = { list[1].r.acc, list[2].r.acc, list[3].r.acc, list[4].r.acc } }
    end
    local seconds = hour(1)
    T.eq(#seconds.motes, 30 + 94 + 228 + 22)
    T.eq(seconds.floor, 30 + 2 * 94 + 5 * 228 + 22)
    T.deepEq(seconds.acc, { 0, 3600000, 14400000, 1800000 })
    T.deepEq(hour(5), seconds)
  end)
end)

T.describe("A full floor", function()
  -- gdd.md:188: "Then shedding pauses; nothing is lost."
  T.it("stops four fish of 30 at 480 exactly, holds what they have made, and lets them go on after a sweep", function()
    local chamber, list = brook(), { fish(1, 30), fish(2, 30), fish(3, 30), fish(4, 30) }
    T.eq(#pass(chamber, list, 14399, 480), 476)
    T.eq(#Motes.shed(chamber, list, 1, 480), 4)
    T.deepEq(chamber, brook(480))
    T.eq(#pass(chamber, list, 7200, 480), 0, "two hours more")
    T.deepEq(chamber, brook(480))
    for _, one in ipairs(list) do T.eq(one.r.acc, 3600000, "one mote, ready to fall") end
    chamber.floor = 0 -- swept
    T.eq(#Motes.shed(chamber, list, 1, 480), 4)
    T.deepEq(chamber, brook(4))
    for _, one in ipairs(list) do T.eq(one.r.acc, 30000) end
  end)

  -- Four starter fish at 63 an hour (five catches, rested) finish a mote in their 58th second, with 54,000 units to spare.
  T.it("keeps what a fish made above its mote in the second that finished it", function()
    local chamber, list = brook(480), { fish(1, 30, 63, 57 * 63000) }
    T.deepEq(pass(chamber, list, 60, 480), {})
    T.eq(list[1].r.acc, 3654000, "and nothing more while it waits")
    T.eq(#Motes.shed(chamber, list, 1, 481), 1)
    T.eq(list[1].r.acc, 117000, "what was over, and this second's 63,000")
  end)

  T.it("still takes a small mote where a large one no longer fits", function()
    local chamber, list = brook(476), { fish(1, 150, 150, 17999000), fish(2, 30, 30, 3599000) }
    T.deepEq(Motes.shed(chamber, list, 1, 480), { { from = 2, value = 1 } })
    T.eq(chamber.floor, 477)
    T.eq(list[1].r.acc, 18149000, "the one of 5 waits, whole, with what is over")
    T.deepEq(Motes.shed(chamber, list, 1, 482), { { from = 1, value = 5 } }, "with room for just that")
    T.eq(chamber.floor, 482)
  end)

  T.it("keeps what it has when fish move out and its limit falls", function()
    local chamber, list = brook(480), { fish(1, 30, 30, 3600000) }
    T.deepEq(Motes.shed(chamber, list, 1, 120), {})
    T.deepEq(chamber, brook(480))
    T.eq(list[1].r.acc, 3600000)
  end)

  -- What a tank of seasonal fish alone has.
  T.it("of no size at all takes nothing", function()
    local chamber, list = brook(), { fish(1, 30, 30, 3600000) }
    T.deepEq(Motes.shed(chamber, list, 1, Motes.cap({ 0, 0 })), {})
    T.deepEq(chamber, brook(0))
    T.eq(list[1].r.acc, 3600000)
  end)

  -- A save can hold more than one mote's worth: what a mote is worth may change with a later version.
  T.it("never takes away what a fish had made before, however much", function()
    local chamber, list = brook(480), { fish(1, 30, 30, 9000000) }
    T.deepEq(Motes.shed(chamber, list, 1, 480), {})
    T.eq(list[1].r.acc, 9000000)
    T.eq(#Motes.shed(chamber, list, 1, 481), 1)
    T.eq(list[1].r.acc, 5430000)
  end)
end)

T.describe("A fish that makes nothing", function()
  -- gdd.md:319: a sulking fish makes nothing, not even the mote it held back while the floor was full.
  T.it("sheds nothing, though it has a mote ready and the floor is empty", function()
    local chamber, list = brook(), { fish(1, 30, 0, 3600000), fish(2, 30, 30, 3570000) }
    T.deepEq(Motes.shed(chamber, list, 3, 240), { { from = 2, value = 1 } })
    T.eq(list[1].r.acc, 3600000)
    list[1].units = 15000 -- fed, and making up
    T.deepEq(Motes.shed(chamber, list, 1, 240), { { from = 1, value = 1 } })
    T.eq(list[1].r.acc, 15000)
  end)
end)

T.describe("Motes in flight", function()
  local function shed(...) -- a value for each mote
    local motes = {}
    for i, value in ipairs({ ... }) do motes[i] = { from = i * 10, value = value } end
    return motes
  end

  -- living-barrel.md sections 5 and 6.
  T.it("begin their 8 seconds as they are shed, each under an id of its own", function()
    local flight, motes = {}, shed(1, 5)
    Motes.fly(flight, motes, 1)
    T.deepEq(motes, { { id = 1, from = 10, value = 1 }, { id = 2, from = 20, value = 5 } }, "what LIVING_MOTES tells")
    T.eq(#flight, 2)
    T.deepEq(flight[1], { id = 1, from = 10, value = 1, left = 8 })
    T.deepEq(flight[2], { id = 2, from = 20, value = 5, left = 8 })
  end)

  -- K37 (gdd.md:216): half as much again, in whole Glimmer. The odd half waits for the next click.
  T.it("pay one and a half times when clicked: 1 and then 2 for two motes of 1", function()
    local chamber, flight = brook(20), {}
    Motes.fly(flight, shed(1, 1, 5, 5, 2), 1)
    T.eq(Motes.click(chamber, flight, 1), 1)
    T.deepEq(chamber, brook(19, 10))
    T.eq(Motes.click(chamber, flight, 2), 2)
    T.deepEq(chamber, brook(18))
    T.eq(Motes.click(chamber, flight, 4), 7)
    T.deepEq(chamber, brook(13, 10))
    T.eq(Motes.click(chamber, flight, 5), 3)
    T.deepEq(chamber, brook(11, 10), "nothing odd about 2: the half still waits")
    T.eq(Motes.click(chamber, flight, 3), 8)
    T.deepEq(chamber, brook(6))
  end)

  -- Forty motes of 3 Glimmer. At 1.55 each is worth 4 and 13/20, so every possible remainder occurs.
  T.it("pay the exact sum across forty clicks at each factor, keeping whole twentieths between clicks", function()
    local sim = W.loadAddon((W.new()))
    for _, case in ipairs({ { 1.5, 90, 180 }, { 1.55, 93, 186 }, { 1.6, 96, 192 } }) do
      local factor, perClick, total = unpack(case)
      sim.K.K37.mult = factor
      local chamber, flight, paid = brook(120), {}, 0
      for i = 1, 40 do
        sim.Motes.fly(flight, shed(3), 1)
        paid = paid + sim.Motes.click(chamber, flight, i)
        T.eq(paid, math.floor(i * total / 40), "Glimmer after " .. i .. " at " .. factor)
        T.eq(chamber.part, i * perClick % 20, "twentieths after " .. i .. " at " .. factor)
      end
    end
  end)

  T.it("pay once: a second click, or one on a mote that never was, gets nothing and changes nothing", function()
    local chamber, flight = brook(9), {}
    Motes.fly(flight, shed(1, 3), 1)
    T.eq(Motes.click(chamber, flight, 1), 1)
    for _, id in ipairs({ 1, 3, 0, "2" }) do
      T.eq(Motes.click(chamber, flight, id), nil)
      T.deepEq(chamber, brook(8, 10))
    end
    T.eq(#flight, 1)
    T.eq(flight[1].id, 2)
  end)

  T.it("can be clicked at 7 seconds, and at 8 lie on the floor", function()
    local chamber, flight = brook(2), {}
    Motes.fly(flight, shed(1, 1), 1)
    for _ = 1, 7 do Motes.fly(flight, {}, 1) end
    T.eq(#flight, 2)
    T.eq(Motes.click(chamber, flight, 1), 1)
    Motes.fly(flight, {}, 1)
    T.eq(#flight, 0)
    T.eq(Motes.click(chamber, flight, 2), nil)
    T.deepEq(chamber, brook(1, 10), "settled, not gone")
  end)

  T.it("land at once when nobody can see them, and no id comes back", function()
    local chamber, flight = { level = 1, floor = 3, part = 0 }, {}
    ns.Motes.fly(flight, { { from = 1, value = 1 }, { from = 2, value = 2 } }, 1)
    T.eq(ns.Motes.landed(chamber, flight), 0)
    T.eq(ns.Motes.settle(flight), true)
    T.deepEq({ ns.Motes.landed(chamber, flight), chamber.floor, #flight }, { 3, 3, 0 })
    T.eq(ns.Motes.click(chamber, flight, 1), nil, "too late")
    T.eq(ns.Motes.settle(flight), false, "none was left")
    local more = { { from = 1, value = 1 } }
    ns.Motes.fly(flight, more, 1)
    T.eq(more[1].id, 3)
  end)

  T.it("land in the order they were shed, however long the step, and no id comes back", function()
    local flight = {}
    local function ids()
      local list = {}
      for i, mote in ipairs(flight) do list[i] = mote.id .. ":" .. mote.left end
      return table.concat(list, " ")
    end
    Motes.fly(flight, shed(1, 1), 1)
    Motes.fly(flight, shed(1), 5)
    T.eq(ids(), "1:3 2:3 3:8")
    Motes.fly(flight, shed(1, 1), 2)
    T.eq(ids(), "1:1 2:1 3:6 4:8 5:8")
    Motes.fly(flight, {}, 5)
    T.eq(ids(), "3:1 4:3 5:3")
    Motes.fly(flight, {}, 60)
    T.eq(ids(), "")
    Motes.fly(flight, shed(1), 1)
    T.eq(ids(), "6:8")
  end)
end)

T.describe("A sweep", function()
  -- gdd.md:343 and :639: it takes what lies on the floor, at its plain worth.
  T.it("pays the whole floor when nothing is in flight, and then nothing", function()
    local chamber = brook(480, 10)
    T.eq(Motes.sweep(chamber, {}), 480)
    T.deepEq(chamber, brook(0, 10), "the odd half still waits for a click")
    T.eq(Motes.sweep(chamber, {}), 0)
  end)

  T.it("leaves a mote in flight to be clicked, or to lie there for the next one", function()
    local chamber, flight = brook(100), {}
    Motes.fly(flight, { { from = 1, value = 4 }, { from = 2, value = 3 } }, 1)
    T.eq(Motes.sweep(chamber, flight), 93)
    T.deepEq(chamber, brook(7))
    T.eq(Motes.sweep(chamber, flight), 0)
    T.eq(Motes.click(chamber, flight, 1), 6)
    T.deepEq(chamber, brook(3))
    Motes.fly(flight, {}, 8)
    T.eq(Motes.sweep(chamber, flight), 3)
    T.deepEq(chamber, brook(0))
  end)
end)

-- The parts as the game will join them, on a new aquarium: Raw Brilliant Smallfish 6291 (Data/Species.lua, tier I), whose
-- traits cannot be read, so that their yield is the plain 1.0.
T.describe("Four starter fish", function()
  T.it("put 252 Glimmer on the floor in an hour of rested fishing, and 228 more fill it", function()
    local aq, tank, owns, list, now = ns.Aquarium.new(), {}, {}, {}, 7000
    for i = 1, 4 do
      local roll = { item = 6291, grade = 3, w = 120, q = 1, traits = "synthetic" }
      ns.Aquarium.add(aq, ns.Resident.new(roll, "brook", { map = 37, ts = 1766000000, n = i, who = 0 }), "brook")
    end
    for i, id in ipairs(ns.Aquarium.ids(aq, "brook")) do tank[i] = { id = id, facts = ns.Resident.facts(aq.residents[id]), output = 1 } end
    local kinship = {}
    for i = 1, 5 do kinship[i] = { at = now - i, item = 6291 } end
    local rates = ns.Production.rates(tank, { kinship = kinship, now = now, fishing = true, rested = 1.5 })
    for i, one in ipairs(tank) do
      local rate = rates[one.id]
      owns[i], list[i] = rate.own, { r = aq.residents[one.id], id = one.id, units = rate.units, own = rate.own }
    end
    Motes.shed(aq.chambers.brook, list, 3600, Motes.cap(owns))
    T.eq(aq.chambers.brook.floor, 252)
    for _, r in pairs(aq.residents) do T.eq(r.acc, 0) end
    Motes.shed(aq.chambers.brook, list, 3600, Motes.cap(owns))
    T.eq(aq.chambers.brook.floor, 480)
  end)
end)

-- What a player and his client can do, 3,000 times in a random order that is always the same.
T.describe("No Glimmer is made or lost", function()
  T.it("but the half that a click adds, through steps, clicks, sweeps, full floors, moves and reloads", function()
    local rng = ns.Rolls.newStream(20261225)
    local function pick(n) return math.floor(rng() * n) + 1 end
    local tank = { chamber = brook(), fish = { fish(1, 30), fish(2, 45), fish(3, 75), fish(4, 101.5), fish(5, 286), fish(6, 0) } }
    local flight, ids, shown = {}, {}, 6 -- the first `shown` of them are on display, the others in the Reserve
    local shed, clicked, paid = 0, 0, 0
    local seen = { held = 0, flying = 0, late = 0, sweep = 0, reload = 0 }

    -- Some seconds pass, forty times as rich as real ones so that the floor fills. A sulking fish makes nothing. One that holds
    -- a mote may stop, but a second's work is kept whole or not done at all.
    local function step()
      local list, owns, before, floor, sec = {}, {}, {}, tank.chamber.floor, pick(5)
      for i = 1, shown do
        local one = tank.fish[i]
        one.units = math.floor(one.own * 1000 * 40 * ({ 0, 0.5, 1, 4 })[pick(4)])
        list[i], owns[i], before[one.id] = one, one.own, one.r.acc
      end
      local cap = Motes.cap(owns)
      local motes = Motes.shed(tank.chamber, list, sec, cap)
      Motes.fly(flight, motes, sec)
      for _, mote in ipairs(motes) do
        shed, before[mote.from] = shed + mote.value, before[mote.from] - mote.value * 3600000
        ids[#ids + 1] = mote.id
      end
      for _, one in ipairs(list) do
        local kept, full = one.r.acc - before[one.id], one.r.acc >= Motes.value(one.own) * 3600000
        if full then seen.held = seen.held + 1 end
        local seconds = one.units > 0 and kept / one.units or 0
        T.truthy(kept == one.units * seconds and seconds == math.floor(seconds), "whole seconds of fish " .. one.id)
        T.truthy(one.units == 0 or seconds == sec or full and seconds >= 0 and seconds < sec, "what fish " .. one.id .. " made")
      end
      T.truthy(tank.chamber.floor <= math.max(floor, cap), "the floor's limit")
    end
    -- One of the last forty motes: in flight, landed, or clicked before.
    local function click()
      local id, mote = ids[#ids - pick(40) + 1] or 0, nil
      for _, one in ipairs(flight) do
        if one.id == id then mote = one end
      end
      local got = Motes.click(tank.chamber, flight, id)
      T.eq(got ~= nil, mote ~= nil, "only a mote in flight pays")
      if mote then clicked, paid, seen.flying = clicked + mote.value, paid + got, seen.flying + 1 else seen.late = seen.late + 1 end
    end
    local function sweep() paid, seen.sweep = paid + Motes.sweep(tank.chamber, flight), seen.sweep + 1 end
    local function move() shown = pick(6) end
    local function reload() tank, flight, ids, seen.reload = ns.Util.deepCopy(tank), {}, {}, seen.reload + 1 end

    for n = 1, 3000 do
      local u = pick(100)
      if u <= 60 then step() elseif u <= 95 then click() elseif u <= 96 then sweep() elseif u <= 99 then move() else reload() end
      T.eq(paid, shed + math.floor(clicked / 2) - tank.chamber.floor, "after " .. n)
      T.eq(tank.chamber.part, clicked % 2 * 10, "the odd half after " .. n)
      local flying = 0
      for _, mote in ipairs(flight) do flying = flying + mote.value end
      T.truthy(tank.chamber.floor >= flying, "what is in flight is on the floor as well, after " .. n)
    end
    for what, times in pairs(seen) do T.truthy(times >= 25, "enough of each: " .. what .. " " .. times) end
  end)
end)
