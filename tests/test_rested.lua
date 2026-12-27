-- Sim/Rested.lua: the hours that build up while the player is away or rests, and the mending of what they save.
-- Implements docs/design/owner-forks.md#decided-away-2026-12-01: "Returning players get a capped "rested tank" bonus, modelled
-- on WoW's rested XP". Rules: docs/design/gdd.md:210 (K31) and :619-622. What spends the hours is in tests/test_production.lua.
-- Evidence tier: stub-verified. Pure arithmetic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Data after Sim, so that a Sim file that reads a constant at file level fails here.
local ns = {}
for _, file in ipairs({ "Core/Clock.lua", "Sim/Rested.lua", "Data/Constants.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Rested = ns.Rested

local HOUR = 3600
local NOW = 1766000000 -- a server time

local function pool(centiHours) return { centiHours = centiHours, sec = 0 } end

-- One logout of so many seconds, in a rest area or not. Returns the hundredths of an hour gained.
local function away(r, seconds, resting)
  local clock = ns.Clock.new()
  Rested.loggedOut(r, clock, NOW, resting)
  return Rested.loggedIn(r, clock, NOW + seconds)
end

T.describe("Rested hours while logged out", function()
  -- gdd.md:210: "1 rested hour per 8 h logged out; per 4 h if the character logged out resting (inn or city)".
  T.it("build up by one for each 8 hours away, and for each 4 after a logout in an inn", function()
    for _, case in ipairs({ { 8, false, 100 }, { 4, true, 100 }, { 10, false, 125 }, { 20, false, 250 } }) do
      local r, label = pool(200), case[1] .. " h"
      T.eq(away(r, case[1] * HOUR, case[2]), case[3], label)
      T.eq(r.centiHours, 200 + case[3], label .. ", on top of what was there")
    end
  end)

  -- The spec's own numbers: a hundredth of a rested hour is 288 seconds away, or 144 after a logout in an inn.
  T.it("take 288 seconds for each hundredth, or 144 after an inn, and lose no part of one", function()
    for _, case in ipairs({ { 287, false, 0, 287 }, { 288, false, 1, 0 }, { 143, true, 0, 286 }, { 144, true, 1, 0 } }) do
      local r, label = pool(0), case[1] .. " s"
      T.eq(away(r, case[1], case[2]), case[3], label)
      T.deepEq(r, { centiHours = case[3], sec = 0, gain = case[4] }, label)
    end
    local r = pool(0)
    T.deepEq({ away(r, 200, false), away(r, 200, false) }, { 0, 1 }, "two short absences")
    T.eq(r.gain, 112)
    T.eq(away(r, 88, true), 1, "the rest of it in an inn")
    T.eq(r.gain, 0)
    -- 10,000 s are 34 hundredths and 208 s.
    r = pool(0)
    for _ = 1, 100 do away(r, 100, false) end
    T.deepEq(r, { centiHours = 34, sec = 0, gain = 208 })
  end)

  -- gdd.md:210: "Cap 8". Time beyond it is lost, and so is its remainder.
  T.it("stop at eight, and keep nothing of the time beyond", function()
    for _, case in ipairs({ { 750, 40 * HOUR, 50 }, { 0, 86 * HOUR, 800 }, { 799, 300, 1 }, { 799, 575, 1 }, { 800, 100, 0 } }) do
      local r, label = pool(case[1]), case[1] .. " and " .. case[2] .. " s"
      T.eq(away(r, case[2], false), case[3], label)
      T.deepEq(r, { centiHours = 800, sec = 0, gain = 0 }, label)
    end
    local r = pool(799)
    r.gain = 287
    T.eq(away(r, 1, false), 1)
    T.deepEq(r, { centiHours = 800, sec = 0, gain = 0 }, "the last second that counts")
  end)

  -- The hundredth that fishing is using up is another count, so neither loses the other's part.
  T.it("leave the hundredth in use as it is", function()
    local r = { centiHours = 400, sec = 20 }
    away(r, 300, false)
    T.deepEq(r, { centiHours = 401, sec = 20, gain = 12 })
    Rested.spend(r, 16, true)
    T.deepEq(r, { centiHours = 400, sec = 0, gain = 12 })
  end)
end)

-- gdd.md:619: the pool belongs to the account, and the inn is where a character logged out. The clock is the account's too, so
-- whoever comes next can read it.
T.describe("Rested hours of several characters", function()
  T.it("build up as the last one to log out left it, whoever logs in", function()
    local r, clock = pool(0), ns.Clock.new()
    Rested.loggedOut(r, clock, NOW, true) -- the first character, in an inn
    T.eq(clock.lastResting, true)
    T.eq(Rested.loggedIn(r, clock, NOW + 4 * HOUR), 100, "the second logs in, at the inn's rate")
    Rested.loggedOut(r, clock, NOW + 5 * HOUR, false) -- the second, in the wild
    T.eq(clock.lastResting, nil, "the save has true or nothing")
    T.eq(Rested.loggedIn(r, clock, NOW + 9 * HOUR), 50, "the first logs in, at the slow rate")
    T.eq(r.centiHours, 150)
  end)
end)

T.describe("A login that no absence came before", function()
  -- living-barrel.md section 7: 0 is a time that nobody knew.
  T.it("earns nothing when no logout was saved", function()
    local r, clock = pool(400), ns.Clock.new()
    T.eq(Rested.loggedIn(r, clock, NOW), 0)
    T.deepEq(r, pool(400))
    T.deepEq(clock, ns.Clock.new())
  end)

  T.it("earns nothing twice, in the same second or an hour later", function()
    local r, clock = pool(0), ns.Clock.new()
    Rested.loggedOut(r, clock, NOW, true)
    T.eq(Rested.loggedIn(r, clock, NOW + 4 * HOUR + 10), 100)
    for _, later in ipairs({ 0, HOUR }) do
      T.eq(Rested.loggedIn(r, clock, NOW + 4 * HOUR + 10 + later), 0, later .. " s later")
      T.deepEq(r, { centiHours = 100, sec = 0, gain = 20 })
    end
  end)

  -- An absence too short for a hundredth is used up all the same: 100 seconds in an inn are 200 of its 288 units.
  T.it("earns nothing twice after an absence that gained no hundredth", function()
    for seconds, units in pairs({ [0] = 0, [100] = 200 }) do
      for _, later in ipairs({ 0, 100, HOUR }) do
        local r, clock, label = pool(400), ns.Clock.new(), seconds .. " s away, again " .. later .. " s later"
        Rested.loggedOut(r, clock, NOW, true)
        T.eq(Rested.loggedIn(r, clock, NOW + seconds), 0, label)
        T.deepEq(clock, ns.Clock.new(), label .. ": the logout is gone")
        T.eq(Rested.loggedIn(r, clock, NOW + seconds + later), 0, label)
        T.deepEq(r, { centiHours = 400, sec = 0, gain = units }, label)
      end
    end
  end)

  -- The server's clock can be put back, and a client that does not know the time says 0.
  T.it("earns nothing before the logout, moves nothing back, and leaves the logout for a login with the right time", function()
    for _, wrong in ipairs({ NOW - 1, NOW - 30 * HOUR, 0 }) do
      local r, clock = { centiHours = 400, sec = 0, gain = 100 }, ns.Clock.new()
      Rested.loggedOut(r, clock, NOW, true)
      local before = ns.Clock.new()
      before.lastLogout, before.lastResting = NOW, true
      T.eq(Rested.loggedIn(r, clock, wrong), 0, wrong - NOW .. " s")
      T.deepEq(r, { centiHours = 400, sec = 0, gain = 100 })
      T.deepEq(clock, before)
      T.eq(Rested.loggedIn(r, clock, NOW + 4 * HOUR), 100)
    end
  end)

  T.it("leaves nothing of a logout that was never paid for to the next one", function()
    local r, clock = pool(0), ns.Clock.new()
    Rested.loggedOut(r, clock, NOW, true)
    Rested.loggedIn(r, clock, 0)
    Rested.loggedOut(r, clock, NOW + HOUR, false)
    T.eq(Rested.loggedIn(r, clock, NOW + 9 * HOUR), 100, "8 h in the wild")
  end)

  T.it("earns nothing after a logout at a time that nobody knew", function()
    local r, clock = pool(0), ns.Clock.new()
    Rested.loggedOut(r, clock, NOW, true)
    Rested.loggedOut(r, clock, 0, true)
    T.eq(Rested.loggedIn(r, clock, NOW + 4 * HOUR), 0)
    T.deepEq(r, pool(0))
  end)

  -- No repair grants anything (living-barrel.md section 7), and Clock.repair keeps a field that it does not know.
  T.it("goes by the slow rate when the save has something other than true for the inn", function()
    for _, damaged in ipairs({ 1, "true", {} }) do
      local r, clock = pool(0), ns.Clock.new()
      Rested.loggedOut(r, clock, NOW, false)
      clock.lastResting = damaged
      T.eq(Rested.loggedIn(r, clock, NOW + 4 * HOUR), 50, type(damaged))
      T.eq(clock.lastResting, nil, "and it is gone from the save")
    end
  end)
end)

-- gdd.md:619: "The same inn rate applies online while resting and not fishing."
T.describe("Rested hours in a rest area", function()
  T.it("build up by a hundredth for each 144 seconds, with the part that an absence left", function()
    local r, sum = pool(400), 0
    for _ = 1, 143 do sum = sum + Rested.resting(r, 1, false) end
    T.eq(sum, 0)
    T.deepEq(r, { centiHours = 400, sec = 0, gain = 286 })
    T.eq(Rested.resting(r, 1, false), 1)
    T.deepEq(r, { centiHours = 401, sec = 0, gain = 0 })
    T.eq(Rested.resting(r, HOUR, false), 25, "an hour at once")
    away(r, 200, false)
    T.eq(Rested.resting(r, 44, false), 1, "200 s away and 44 s in an inn")
  end)

  T.it("do not build up while fishing", function()
    local r = { centiHours = 400, sec = 7, gain = 100 }
    T.eq(Rested.resting(r, 4 * HOUR, true), 0)
    T.deepEq(r, { centiHours = 400, sec = 7, gain = 100 })
  end)

  T.it("stop at eight there too", function()
    local r = pool(799)
    T.eq(Rested.resting(r, HOUR, false), 1)
    T.eq(Rested.resting(r, 100, false), 0)
    T.deepEq(r, { centiHours = 800, sec = 0, gain = 0 })
  end)

  -- The seconds are a difference of two server times, and the server's clock can be put back.
  T.it("lose nothing to seconds that run backwards", function()
    local r = { centiHours = 400, sec = 0, gain = 5 }
    T.eq(Rested.resting(r, -3600, false), 0)
    T.deepEq(r, { centiHours = 400, sec = 0, gain = 5 })
  end)
end)

-- living-barrel.md section 1: every number is whole, at least 0 and below 2^53. Section 7: no repair grants anything.
T.describe("Repairing the part of a hundredth that built up", function()
  T.it("leaves a sound one as it is, and a pool that never had one", function()
    for _, case in ipairs({ { 0, 287 }, { 799, 287 }, { 400, 1 }, { 400, 0 }, { 800, 0 }, { 400, nil }, { 800, nil } }) do
      local r = { centiHours = case[1], sec = 0, gain = case[2] }
      T.deepEq(Rested.repair(r), {}, case[1] .. ", " .. tostring(case[2]))
      T.deepEq(r, { centiHours = case[1], sec = 0, gain = case[2] })
    end
  end)

  T.it("empties a damaged one and says so, and keeps the hours", function()
    for _, bad in ipairs({ -1, 288, 0.5, 2 ^ 53, 0 / 0, 1 / 0, "7", false, {} }) do
      local r = { centiHours = 400, sec = 20, gain = bad }
      T.deepEq(Rested.repair(r), { "rested.gain was damaged: now 0" }, tostring(bad))
      T.deepEq(r, { centiHours = 400, sec = 20, gain = 0 })
      T.deepEq(Rested.repair(r), {}, "the second time")
    end
  end)

  T.it("lets a full pool have none, one that it has just cut to eight hours too", function()
    for centiHours, notes in pairs({ [800] = 1, [801] = 2 }) do
      local r = { centiHours = centiHours, sec = 0, gain = 1 }
      T.eq(#Rested.repair(r), notes)
      T.deepEq(r, { centiHours = 800, sec = 0, gain = 0 })
    end
  end)
end)
