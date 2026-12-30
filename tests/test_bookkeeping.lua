-- The three small books of Living Barrel: the played clock, the capped logs, and Keeper XP with its purses.
-- Shapes: docs/design/living-barrel.md section 1. Levels: docs/design/brief.md#decided-level-progression-2026-12-01.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Clock, Log, Keeper = ns.Clock, ns.Log, ns.Keeper

T.describe("The played clock", function()
  T.it("starts at nothing, in the contract's shape", function()
    T.deepEq(Clock.new(), { played = 0, serverDay = 0, serverWeek = 0, dayOffset = 0, lastLogout = 0, fastSec = 0 })
  end)

  T.it("rounds a weekly reset to the nearest hour and adds only whole weeks of extra days", function()
    local c = Clock.new()
    for _, shift in ipairs({ -1800, -1, 0, 1, 1799 }) do
      c.serverWeek = Clock.weekOf(1000000, 209600 + shift)
      T.eq(c.serverWeek, 2)
    end
    T.eq(Clock.weekOf(1000000, 207799), 1)
    for _, days in ipairs({ 0, 6, 7, 13, 14 }) do
      c.dayOffset = days
      T.eq(Clock.week(c), 2 + math.floor(days / 7))
    end
  end)

  T.it("counts the seconds it is given", function()
    local c = Clock.new()
    Clock.advance(c, 1)
    Clock.advance(c, 5)
    T.eq(c.played, 6)
    T.eq(c.fastSec, 0, "none of them added by /aquarium fast")
  end)

  -- 240 real seconds at 20 times: 4,800 played, of which 4,560 were only added.
  T.it("runs faster by a factor and keeps count of the seconds only that added", function()
    local c = Clock.new()
    Clock.advance(c, 10)
    for _ = 1, 240 do Clock.advance(c, 1, 20) end
    T.eq(c.played, 4810)
    T.eq(c.fastSec, 4560)
  end)

  -- K46 (gdd.md:225): a cast or a catch within the last 5 played minutes.
  T.it("is \"while fishing\" for 5 played minutes after a cast or a catch", function()
    local c = Clock.new()
    T.eq(Clock.isFishing(c), false, "never fished, on a clock that has just begun")
    Clock.advance(c, 1000)
    Clock.fished(c)
    T.eq(Clock.isFishing(c), true, "at once")
    Clock.advance(c, 299)
    T.eq(Clock.isFishing(c), true, "299 s after it")
    Clock.advance(c, 1)
    T.eq(Clock.isFishing(c), false, "300 s after it")
    Clock.fished(c)
    Clock.advance(c, 299)
    T.eq(Clock.isFishing(c), true, "299 s after the next one")
  end)
end)

-- living-barrel.md section 1: every number is whole, at least 0 and below 2^53, and a repair treats any other as damaged.
local DAMAGED = { -1, 0.5, 0 / 0, 1 / 0, 2 ^ 53, "7", true, {} }

T.describe("Repairing the played clock", function()
  local function sound()
    return { played = 9000, serverDay = 20000, serverWeek = 2857, dayOffset = 2, lastLogout = 1766000000, fastSec = 4560, fishedAt = 8900 }
  end

  T.it("leaves a sound clock as it is and has nothing to say", function()
    local c = sound()
    T.deepEq(Clock.repair(c), {})
    T.deepEq(c, sound())
    c.fishedAt = nil
    T.deepEq(Clock.repair(c), {}, "a clock that never saw fishing is sound too")
    local biggest = Clock.new()
    biggest.lastLogout = 2 ^ 53 - 1
    T.deepEq(Clock.repair(biggest), {}, "the biggest number a save may hold")
  end)

  T.it("puts 0 for a damaged or missing number, says which, and keeps the rest", function()
    for _, field in ipairs({ "serverDay", "serverWeek", "dayOffset", "lastLogout", "fastSec" }) do
      for i = 0, #DAMAGED do
        local c, want = sound(), sound()
        c[field], want[field] = DAMAGED[i], 0 -- DAMAGED[0] is nil: the field is missing
        T.deepEq(Clock.repair(c), { "clock." .. field .. " was damaged: now 0" }, field .. " " .. i)
        T.deepEq(c, want, field .. " " .. i)
      end
    end
  end)

  -- A last cast in the future would read as "while fishing" until the clock got there.
  T.it("forgets a last cast that is damaged or later than the clock", function()
    for i = 1, #DAMAGED + 1 do
      local c, want = sound(), sound()
      c.fishedAt, want.fishedAt = DAMAGED[i] or 9001, nil
      T.deepEq(Clock.repair(c), { "clock.fishedAt was damaged: now never" }, "case " .. i)
      T.deepEq(c, want, "case " .. i)
    end
    local now = sound()
    now.fishedAt = now.played
    T.deepEq(Clock.repair(now), {}, "a cast in this very second is sound")
  end)

  -- Meals and Kinship are kept in played seconds, so a clock set back to 0 would leave them hours ahead of it.
  -- What fast added was played as well, so the clock was at least that far: 900 s at 20 times add 17,100.
  T.it("takes the latest second it can prove for lost played time, and does not call that fishing", function()
    local c, want = sound(), sound()
    c.played = "9000"
    want.played, want.fishedAt = 8900, nil
    T.deepEq(Clock.repair(c), { "clock.played was damaged: now 8900" })
    T.deepEq(c, want)
    T.eq(Clock.isFishing(c), false)

    local fast = Clock.new()
    Clock.fished(fast)
    Clock.advance(fast, 900, 20)
    fast.played = nil
    T.deepEq(Clock.repair(fast), { "clock.played was damaged: now 17100" })
    T.eq(fast.played, 17100)
    T.eq(fast.fishedAt, 0, "a cast that is long over can stay")

    -- A readable number can be wrong as well: no clock has played less than fast added to it.
    local behind = Clock.new()
    Clock.advance(behind, 5, 20)
    Clock.fished(behind) -- at 100, so 280 s before the clock's new place
    Clock.advance(behind, 15, 20)
    behind.played = 379
    T.deepEq(Clock.repair(behind), { "clock.played was damaged: now 380" })
    T.eq(Clock.isFishing(behind), false)
    behind.played = 380
    T.deepEq(Clock.repair(behind), {})

    -- The factor is tunable (living-barrel.md section 6), so the repair may not reckon with 20.
    local faster = Clock.new()
    Clock.advance(faster, 20, 30)
    T.deepEq(Clock.repair(faster), {}, "580 of 600 played seconds added at 30 times")

    local bare = Clock.new()
    bare.played, bare.fishedAt = nil, -5
    T.deepEq(Clock.repair(bare), { "clock.played was damaged: now 0", "clock.fishedAt was damaged: now never" })
    T.deepEq(bare, Clock.new())
  end)

  T.it("writes a number in a note with all its digits", function()
    local c = Clock.new()
    c.played, c.fastSec = nil, 2 ^ 53 - 1
    T.deepEq(Clock.repair(c), { "clock.played was damaged: now 9007199254740991" })
  end)

  T.it("keeps a field it does not know", function()
    local c = sound()
    c.later, c.dayOffset = "x", nil
    Clock.repair(c)
    T.eq(c.later, "x")
  end)
end)

-- The day number of each server time, from the seconds the client says are left until the daily reset.
T.describe("The server day", function()
  local DAY, HOUR = 86400, 3600
  local MIDNIGHT = 20000 * DAY -- 00:00 UTC of some day

  for _, hour in ipairs({ 0, 15, 23 }) do
    T.it("changes at the reset and at no other time, for a reset at " .. hour .. ":00 UTC", function()
      local reset = MIDNIGHT + hour * HOUR
      -- off: how far the client's seconds are out
      local function dayAt(time, nextReset, off) return Clock.dayOf(time, nextReset - time + off) end
      local before = dayAt(reset - 1, reset, 0)
      T.eq(before, 20000, "the UTC day this reset falls on")
      for off = -1, 1 do
        for _, left in ipairs({ DAY - 1, 12 * HOUR, HOUR, 1801, 1800, 1799, 2, 1 }) do
          T.eq(dayAt(reset - left, reset, off), before, left .. " s before the reset, out by " .. off)
        end
        for _, since in ipairs({ 0, 1, 1800, 12 * HOUR, DAY - 1 }) do
          T.eq(dayAt(reset + since, reset + DAY, off), before + 1, since .. " s after the reset, out by " .. off)
        end
      end
    end)
  end

  T.it("is the day last set, with the days that only /aquarium day added", function()
    local c = Clock.new()
    T.eq(Clock.day(c), 0)
    Clock.setDay(c, 20000)
    T.eq(Clock.day(c), 20000)
    c.dayOffset = 3
    T.eq(Clock.day(c), 20003)
    Clock.setDay(c, 20001)
    T.eq(Clock.day(c), 20004, "the added days stay when the next server day comes")
    T.eq(c.serverDay, 20001)
  end)
end)

T.describe("The logs", function()
  T.it("start empty, in the contract's shape", function()
    T.deepEq(Log.new(), { restock = {}, catchLog = {}, unknownIDs = {}, clock = {}, pedigree = {}, dropped = {} })
  end)

  T.it("save a row as one string and give it back in its parts, oldest first", function()
    local logs = Log.new()
    Log.add(logs, "restock", 6291, "Sound", true)
    Log.add(logs, "restock", 6289, "Hefty", false)
    T.deepEq(logs.restock, { "6291;Sound;true", "6289;Hefty;false" })
    T.deepEq(Log.rows(logs, "restock"), { { "6291", "Sound", "true" }, { "6289", "Hefty", "false" } })
    T.deepEq(Log.rows(logs, "clock"), {}, "another log is not touched")
  end)

  T.it("keep every value in its own place, whatever it holds", function()
    local logs = Log.new()
    Log.add(logs, "unknownIDs", nil, "a;b\nc\rd", "", 7, nil)
    T.eq(logs.unknownIDs[1], ";a b c d;;7;")
    T.deepEq(Log.rows(logs, "unknownIDs"), { { "", "a b c d", "", "7", "" } })
  end)

  -- tostring gives 14 digits: 9.007199254741e+15.
  T.it("write a whole number with all its digits", function()
    local logs = Log.new()
    Log.add(logs, "catchLog", 2 ^ 53 - 1, 1766000000, -3, 0)
    T.eq(logs.catchLog[1], "9007199254740991;1766000000;-3;0")
  end)

  -- K44 (gdd.md:223): pedigree 2,000, restock 500, unknown IDs 300, catches 1,000. The clock's 200 is our own.
  T.it("keep the newest rows up to the cap, and count the ones they let go", function()
    for name, cap in pairs({ restock = 500, unknownIDs = 300, catchLog = 1000, pedigree = 2000, clock = 200 }) do
      local logs = Log.new()
      for i = 1, cap do Log.add(logs, name, i) end
      T.eq(#logs[name], cap, name)
      T.eq(logs[name][1], "1", name .. " is full and still has its first row")
      T.deepEq(logs.dropped, {}, name)
      Log.add(logs, name, cap + 1)
      T.eq(#logs[name], cap, name .. ", one row more")
      T.eq(logs[name][1], "2", name .. ": the oldest is gone")
      T.eq(logs[name][cap], tostring(cap + 1), name .. ": the newest is there")
      T.deepEq(logs.dropped, { [name] = 1 }, name)
      Log.add(logs, name, cap + 2)
      T.deepEq(logs.dropped, { [name] = 2 }, name)
    end
  end)
end)

T.describe("Repairing the logs", function()
  local function sound()
    local logs = Log.new()
    logs.restock, logs.pedigree = { "1;a", "2;b", "3;c" }, { "9;z" }
    logs.dropped = { restock = 4 }
    return logs
  end

  T.it("leaves sound logs as they are and has nothing to say", function()
    local logs = sound()
    T.deepEq(Log.repair(logs), {})
    T.deepEq(logs, sound())
  end)

  T.it("keeps the readable rows of a damaged log in their order, without holes", function()
    local logs, want = sound(), sound()
    logs.restock = { [1] = "1;a", [2] = 5, [4] = "2;b", [9] = "3;c", x = "4;d", [10] = {} }
    T.deepEq(Log.repair(logs), { "logs.restock was damaged: 3 rows kept" })
    T.deepEq(logs, want)
    logs.restock = { "1;a", 5, "2;b", "3;c" }
    T.deepEq(Log.repair(logs), { "logs.restock was damaged: 3 rows kept" }, "one row that is no string")
    T.deepEq(logs, want)
    Log.add(logs, "restock", 4, "d")
    T.eq(logs.restock[4], "4;d", "the next row follows them")
  end)

  T.it("keeps rows beyond the cap: the next row sends them off and counts them, as always", function()
    local logs = sound()
    logs.restock = {}
    for i = 1, 503 do logs.restock[i] = tostring(i) end
    T.deepEq(Log.repair(logs), {})
    T.eq(#logs.restock, 503)
    Log.add(logs, "restock", 504)
    T.eq(#logs.restock, 500)
    T.eq(logs.restock[1], "5")
    T.eq(logs.dropped.restock, 8, "4 before, and rows 1 to 4")
    logs.dropped.restock = 2 ^ 53 - 2
    Log.add(logs, "restock", 505)
    T.eq(logs.dropped.restock, 2 ^ 53 - 1, "counted without rounding")
  end)

  T.it("empties a log that is lost or no list, and keeps the others", function()
    for _, lost in ipairs({ "text", 5, true, false }) do
      local logs, want = sound(), sound()
      logs.pedigree, want.pedigree = lost or nil, {}
      T.deepEq(Log.repair(logs), { "logs.pedigree was damaged: 0 rows kept" })
      T.deepEq(logs, want)
    end
  end)

  T.it("forgets a damaged count of dropped rows alone", function()
    for i = 1, #DAMAGED do
      local logs, want = sound(), sound()
      logs.dropped.clock, want.dropped.clock = DAMAGED[i], nil
      T.deepEq(Log.repair(logs), { "logs.dropped.clock was damaged: now 0" }, "case " .. i)
      T.deepEq(logs, want, "case " .. i)
    end
    local logs, want = sound(), sound()
    logs.dropped, want.dropped = 7, {}
    T.deepEq(Log.repair(logs), { "logs.dropped was damaged: now empty" })
    T.deepEq(logs, want)
  end)

  T.it("keeps a log it does not know", function()
    local logs = sound()
    logs.later, logs.clock = { "x" }, nil
    Log.repair(logs)
    T.deepEq(logs.later, { "x" })
  end)
end)

local barrel = W.loadAddon((W.new()))
barrel.KeeperPath.shipped = 1
local Original = barrel.Keeper

-- What each level brings is keepers-path.md section 4.1, held to the document in tests/test_keeperpath.lua.
T.describe("Keeper XP", function()
  T.it("keeps the original reward and level cap when playing Living Barrel", function()
    local old = W.loadAddon((W.new()))
    old.KeeperPath.shipped = 1
    local k = old.Keeper.new()
    old.Keeper.add(k, 65)
    T.deepEq(old.Keeper.view(k).next, { level = 3, rung = 2, reward = "companion slot 1 and the turtle steward (arrives with R2)" })
    local levels, glimmer = old.Keeper.add(k, 2051)
    T.eq(levels[1].rung, 2)
    T.eq(levels[8].level, 10)
    T.eq(glimmer, 520)
    T.eq(k.xp, 1)
    T.eq(old.Keeper.view(k).capped, true)
  end)

  -- docs/design/milestone-readiness.md:39-48, the two-catch example.
  T.it("goes through the worked example: 83 XP, then 84 more", function()
    local k = Keeper.new()
    T.deepEq(k, { level = 1, xp = 0, total = 0 })
    local levels, glimmer = Keeper.add(k, 83)
    T.deepEq(levels, { { level = 2, purse = 20, reward = "naming your residents" } })
    T.eq(glimmer, 20)
    T.deepEq(k, { level = 2, xp = 18, total = 83 })
    T.eq(Keeper.view(k).need, 92)
    T.deepEq(Keeper.view(k).next, { level = 3, reward = "companion slot 1 and the turtle steward" })
    levels, glimmer = Keeper.add(k, 84)
    T.deepEq(levels, { { level = 3, purse = 30,
      reward = "companion slot 1 and the turtle steward" } })
    T.eq(glimmer, 30)
    T.deepEq(k, { level = 3, xp = 10, total = 167 })
    T.eq(Keeper.view(k).need, 128)
  end)

  T.it("makes the level with the very point it costs, and no level without it", function()
    local k = Keeper.new()
    local levels, glimmer = Keeper.add(k, 64)
    T.deepEq(levels, {})
    T.eq(glimmer, 0)
    T.deepEq(k, { level = 1, xp = 64, total = 64 })
    levels, glimmer = Keeper.add(k, 1)
    T.eq(#levels, 1)
    T.eq(glimmer, 20)
    T.deepEq(k, { level = 2, xp = 0, total = 65 })
  end)

  -- 2,115 XP and 540 Glimmer to level 10: milestone-readiness.md:52.
  T.it("crosses several levels in one gain, in order, each with its own purse and reward", function()
    local k = Keeper.new()
    local levels, glimmer = Keeper.add(k, 2115)
    T.deepEq(k, { level = 10, xp = 0, total = 2115 })
    T.eq(glimmer, 540)
    T.eq(#levels, 9)
    for i, got in ipairs(levels) do
      T.eq(got.level, i + 1)
      T.eq(got.purse, (i + 1) * 10)
      T.eq(got.reward, ns.KeeperPath.line(i + 1), "everything level " .. i + 1 .. " brings")
    end
    -- The rung of the level's first part: visitors come with R6, the Reef Tank and the rank with R1.
    T.eq(levels[6].rung, nil, "level 7")
    T.eq(levels[7].rung, 6, "level 8")
    T.eq(levels[8].rung, nil, "level 9")
    T.eq(levels[9].rung, nil, "level 10")

    local short = Keeper.new()
    levels, glimmer = Keeper.add(short, 2114)
    T.deepEq(short, { level = 9, xp = 454, total = 2114 })
    T.eq(#levels, 8)
    T.eq(glimmer, 440)
  end)

  T.it("still counts at R1's last level, and pays nothing there", function()
    local k = Original.new()
    Original.add(k, 2115)
    local levels, glimmer = Original.add(k, 500)
    T.deepEq(levels, {})
    T.eq(glimmer, 0)
    T.deepEq(k, { level = 10, xp = 500, total = 2615 })
    T.deepEq({ Original.add(k, 5000) }, { {}, 0 }, "far past the 524 of the next level")
    T.deepEq(k, { level = 10, xp = 5500, total = 7615 })
    local over = Original.new()
    levels, glimmer = Original.add(over, 2615)
    T.eq(#levels, 9)
    T.eq(glimmer, 540)
    T.deepEq(over, { level = 10, xp = 500, total = 2615 }, "what one gain leaves over is kept as well")
  end)
end)

T.describe("What the windows see of the Keeper", function()
  T.it("is the level, the way to the next one and what that brings, in one line", function()
    local k = Keeper.new()
    T.deepEq(Keeper.view(k), { level = 1, xp = 0, need = 65, total = 0, capped = false, rank = "Apprentice",
      next = { level = 2, reward = "naming your residents" } })
    Keeper.add(k, 700)
    T.deepEq(Keeper.view(k), { level = 6, xp = 27, need = 270, total = 700, capped = false, rank = "Apprentice",
      next = { level = 7, reward = "the Reef Tank on sale" } }, "the first part alone")
    Keeper.add(k, 270)
    T.deepEq(Keeper.view(k), { level = 7, xp = 27, need = 328, total = 970, capped = false, rank = "Apprentice",
      next = { level = 8, reward = "visitors (arrives with R6)", rung = 6 } })
  end)

  T.it("has no next level at R1's last one", function()
    local k = Original.new()
    Original.add(k, 2115 + 40)
    T.deepEq(Original.view(k), { level = 10, xp = 40, need = 524, total = 2155, capped = true, rank = "Journeyman" })
  end)

  -- K57 (gdd.md:236): Journeyman from level 10.
  T.it("gives the rank of the level reached, not of the next one", function()
    local k = Keeper.new()
    Keeper.add(k, 2114)
    T.eq(Keeper.view(k).rank, "Apprentice", "level 9")
    Keeper.add(k, 1)
    T.eq(Keeper.view(k).rank, "Journeyman", "level 10")
  end)

  T.it("is a copy: changing it changes nothing", function()
    local k = Keeper.new()
    Keeper.view(k).xp = 99
    T.eq(Keeper.view(k).xp, 0)
  end)
end)

-- living-barrel.md section 7: "No repair grants anything". The levels cost 65, 92 and 128 XP, so level 3 begins at 157.
T.describe("Repairing the Keeper", function()
  -- Mends { level, xp, total }, holds it to the three numbers wanted, and says which fields the notes name.
  local function mended(level, xp, total, want, msg)
    local k = { level = level, xp = xp, total = total, later = "x" }
    local notes = Original.repair(k)
    T.deepEq(k, { level = want[1], xp = want[2], total = want[3], later = "x" }, msg)
    T.deepEq(Original.repair(k), {}, "a second repair finds nothing more to do")
    T.deepEq(k, { level = want[1], xp = want[2], total = want[3], later = "x" }, "nor does it")
    return table.concat(notes, ", "), k
  end

  T.it("leaves a sound Keeper as it is and has nothing to say", function()
    T.eq(mended(1, 0, 0, { 1, 0, 0 }), "")
    T.eq(mended(3, 10, 167, { 3, 10, 167 }), "")
    T.eq(mended(10, 900, 3015, { 10, 900, 3015 }), "", "XP past R1's last level")
    T.eq(mended(3, 10, 200, { 3, 10, 200 }), "", "a sum that does not match: three sound numbers stay")
  end)

  -- K101 costs 2,115 to reach Keeper 10 and 105,879 to reach 50. Both levels start with 0 XP.
  T.it("recovers XP held at the old cap before the new levels pay their purses", function()
    local k = { level = 10, xp = 0, total = 105879 }
    local notes = Keeper.repair(k, 10)
    T.deepEq(k, { level = 10, xp = 103764, total = 105879 })
    T.deepEq(notes, { "keeper.xp was damaged: now 103764" })
    local levels, glimmer = Keeper.add(k, 0)
    T.deepEq({ #levels, levels[1].level, levels[40].level, glimmer }, { 40, 11, 50, 12200 })
    T.deepEq(k, { level = 50, xp = 0, total = 105879 })
    T.deepEq(Keeper.repair(k), {})
    T.deepEq({ Keeper.add(k, 0) }, { {}, 0 })
  end)

  T.it("keeps a lower Keeper's level and XP when only the lifetime sum suggests a surplus", function()
    for _, case in ipairs({ { 1, 0, 0 }, { 3, 17, 174 } }) do
      local k = { level = case[1], xp = case[2], total = 105879 + case[2] }
      T.deepEq(Keeper.repair(k, 10), { "keeper.total was damaged: now " .. case[3] })
      T.deepEq({ Keeper.add(k, 0) }, { {}, 0 })
      T.deepEq(Keeper.repair(k), {})
      T.deepEq(k, { level = case[1], xp = case[2], total = case[3] })
    end
  end)

  T.it("finds a damaged level again from the lifetime XP", function()
    for i = 0, #DAMAGED do -- DAMAGED[0] is nil: the field is missing
      T.eq(mended(DAMAGED[i], 10, 167, { 3, 10, 167 }, "case " .. i), "keeper.level was damaged: now 3")
    end
    T.eq(mended(0, 10, 167, { 3, 10, 167 }), "keeper.level was damaged: now 3", "no Keeper is level 0")
    T.eq(mended(0, 10, nil, { 1, 10, 10 }), "keeper.level was damaged: now 1, keeper.total was damaged: now 10")
    T.eq(mended(11, 500, 2615, { 10, 500, 2615 }), "keeper.level was damaged: now 10", "R1 gives no level 11")
    T.eq(mended(nil, 10, 200, { 3, 10, 200 }), "keeper.level was damaged: now 3", "XP that fits the level stays")
  end)

  T.it("finds damaged XP again from the lifetime XP, when that fits the level", function()
    for i = 0, #DAMAGED do
      T.eq(mended(3, DAMAGED[i], 167, { 3, 10, 167 }, "case " .. i), "keeper.xp was damaged: now 10")
    end
    T.eq(mended(5, nil, 167, { 5, 0, 167 }), "keeper.xp was damaged: now 0", "an earned level stays")
    T.eq(mended(1, nil, 2115, { 10, 0, 2115 }), "keeper.level was damaged: now 10, keeper.xp was damaged: now 0",
      "a lifetime sum that proves a higher level places the Keeper there")
  end)

  T.it("finds a damaged lifetime sum again from the level and its XP", function()
    for i = 0, #DAMAGED do
      T.eq(mended(3, 10, DAMAGED[i], { 3, 10, 167 }, "case " .. i), "keeper.total was damaged: now 167")
    end
    T.eq(mended(10, 900, nil, { 10, 900, 3015 }), "keeper.total was damaged: now 3015")
    T.eq(mended(10, 2 ^ 53 - 1, nil, { 10, 2 ^ 53 - 1, 2 ^ 53 - 1 }), "keeper.total was damaged: now 9007199254740991",
      "never more than a save may hold")
    T.eq(mended(3, nil, nil, { 3, 0, 157 }), "keeper.xp was damaged: now 0, keeper.total was damaged: now 157")
  end)

  -- A level that is too low would earn its next purses a second time.
  T.it("raises a readable level when the XP and the lifetime XP agree on a higher one", function()
    local notes, k = mended(9, 500, 2615, { 10, 500, 2615 })
    T.eq(notes, "keeper.level was damaged: now 10")
    T.deepEq({ Original.add(k, 455) }, { {}, 0 })
    T.eq(mended(2, 10, 167, { 3, 10, 167 }), "keeper.level was damaged: now 3")
    T.eq(mended(5, 10, 167, { 5, 10, 167 }), "", "but never takes one away")
  end)

  -- Level 6 costs 270 XP and level 7 costs 328, so 300 XP can only have been left over at level 7 or above.
  T.it("takes the lowest level that can hold the XP when only that is left, and pays no old purse for it", function()
    local notes, k = mended(nil, 300, nil, { 7, 300, 1243 })
    T.eq(notes, "keeper.level was damaged: now 7, keeper.total was damaged: now 1243")
    T.deepEq({ Original.add(k, 27) }, { {}, 0 }, "one short of level 8")
    T.eq(Original.add(k, 1)[1].level, 8)
    notes, k = mended(nil, 500, nil, { 10, 500, 2615 })
    T.eq(notes, "keeper.level was damaged: now 10, keeper.total was damaged: now 2615")
    T.deepEq({ Original.add(k, 200) }, { {}, 0 }, "at R1's last level")
    T.eq(mended(nil, 900, nil, { 10, 900, 3015 }),
      "keeper.level was damaged: now 10, keeper.total was damaged: now 3015", "there is no level above it")
    T.eq(mended(nil, 270, nil, { 7, 270, 1213 }),
      "keeper.level was damaged: now 7, keeper.total was damaged: now 1213", "level 6 cannot hold its own cost")
  end)

  -- Such XP would make a level, and pay its purse, with the next point.
  T.it("does not keep XP that already covers the next level", function()
    local notes, k = mended(2, 92, 65, { 2, 0, 65 })
    T.eq(notes, "keeper.xp was damaged: now 0")
    T.deepEq({ Original.add(k, 1) }, { {}, 0 })
    T.eq(mended(3, 200, 167, { 3, 10, 167 }), "keeper.xp was damaged: now 10", "the lifetime XP knows better")
    T.eq(mended(3, 128, nil, { 3, 0, 157 }), "keeper.xp was damaged: now 0, keeper.total was damaged: now 157")
    T.eq(mended(2, 92, nil, { 2, 0, 65 }), "keeper.xp was damaged: now 0, keeper.total was damaged: now 65")
    T.eq(mended(3, 127, 284, { 3, 127, 284 }), "", "one short of the next level is sound")
    T.eq(mended(nil, 300, 167, { 3, 10, 167 }), "keeper.level was damaged: now 3, keeper.xp was damaged: now 10")
  end)

  -- Every mix of lost, small, fitting and too large numbers, in every place.
  T.it("is done after one repair, never lowers a readable level and leaves no purse waiting", function()
    local levels, sums = { false, -1, 0, 1, 2, 3, 5, 9, 10, 11 }, { false, -1, 0, 10, 64, 65, 92, 157, 167, 455, 500, 2115, 2615 }
    local wrong = {}
    for _, level in ipairs(levels) do
      for _, xp in ipairs(sums) do
        for _, total in ipairs(sums) do
          local k = { level = level, xp = xp, total = total }
          Original.repair(k)
          local again = { level = k.level, xp = k.xp, total = k.total }
          local notes = Original.repair(again)
          local kept = not (level and level >= 1 and level <= 10) or k.level >= level
          if #notes > 0 or not kept or #Original.add(again, 0) > 0 then
            wrong[#wrong + 1] = tostring(level) .. "/" .. tostring(xp) .. "/" .. tostring(total)
          end
        end
      end
    end
    T.eq(table.concat(wrong, " "), "")
  end)

  T.it("begins again when nothing can be read", function()
    T.eq(mended("a", {}, -1, { 1, 0, 0 }),
      "keeper.level was damaged: now 1, keeper.xp was damaged: now 0, keeper.total was damaged: now 0")
  end)
end)

T.describe("The last known time before an unreadable logout", function()
  T.it("is optional and must be a whole server time", function()
    local c = Clock.new()
    for _, bad in ipairs(DAMAGED) do
      c.restThrough = bad
      T.deepEq(Clock.repair(c), { "clock.restThrough was damaged: now never" })
      T.eq(c.restThrough, nil)
    end
  end)
end)
