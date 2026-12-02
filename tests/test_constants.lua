-- Data/Constants.lua: the GDD's K-table as data (docs/design/brief.md#decided-gdd-plan-2026-12-01).
-- Evidence tier: stub-verified. The table is pure data loaded through the addon loader, and these checks
-- compare it with the GDD's own text and arithmetic; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local K = ns.K

T.describe("the K-table", function()
  T.it("holds K1-K70 and nothing else, each marked provisional", function()
    T.eq(type(K), "table", "ns.K")
    local n = 0
    for code, entry in pairs(K) do
      n = n + 1
      local i = tonumber(tostring(code):match("^K(%d+)$"))
      T.truthy(i and i >= 1 and i <= 70, "unexpected key " .. tostring(code))
      T.eq(entry.provisional, true, code .. ".provisional")
    end
    T.eq(n, 70, "entries")
  end)

  -- The GDD owns the block K1-K70. The codes it cites from other docs' blocks (K71 and up) are theirs, not
  -- ns.K's (gdd.md section 5; docs/design/consolidation.md section 4.1).
  T.it("has every code of the GDD's own block, K1-K70, that the GDD mentions", function()
    local f = assert(io.open("docs/design/gdd.md", "r"))
    local text = f:read("*a")
    f:close()
    local seen, missing = {}, {}
    for code, digits in text:gmatch("%f[%w](K(%d+))%f[%W]") do
      local i = tonumber(digits)
      if i >= 1 and i <= 70 and not seen[code] then
        seen[code] = true
        if K[code] == nil then missing[#missing + 1] = code end
      end
    end
    table.sort(missing)
    T.truthy(seen.K1 and seen.K37 and seen.K70, "the scan finds codes in the GDD")
    T.eq(table.concat(missing, " "), "", "K1-K70 codes the GDD mentions but ns.K lacks")
  end)

  T.it("cites, on each entry's first line, the GDD line that defines it", function()
    local gdd = {}
    for line in io.lines("docs/design/gdd.md") do gdd[#gdd + 1] = line end
    local cited = {}
    for line in io.lines("AzerothAquarium/Data/Constants.lua") do
      local code, at = line:match("^%s*(K%d+)%s*=%s*{.-%-%-%s*docs/design/gdd%.md:(%d+)")
      if code then cited[code] = tonumber(at) end
    end
    for i = 1, 70 do
      local code = "K" .. i
      local at = cited[code]
      T.truthy(at, code .. " has no docs/design/gdd.md:N citation on its first line")
      local row = gdd[at] or ""
      T.eq(row:sub(1, #code + 4), "| " .. code .. " |", code .. " cites gdd.md:" .. at)
    end
  end)
end)

-- The GDD states these totals beside the rows; they are independent checks on the transcription.
T.describe("the K-table against the GDD's own arithmetic", function()
  local function round(x) return math.floor(x + 0.5) end

  T.it("K27's formula gives the cumulative XP K27 states (gdd.md:166)", function()
    local need, sum = K.K27, 0
    local got = {}
    for level = 1, 49 do
      sum = sum + need.base + need.coeff * level ^ need.power
      got[level + 1] = sum
    end
    T.eq(round(got[10]), 1558, "L10")
    T.eq(round(got[20]), 8531, "L20")
    T.eq(round(got[30]), 23409, "L30")
    T.eq(round(got[40]), 48039, "L40")
    T.eq(round(got[50]), 83967, "L50")
  end)

  T.it("the one-time sinks total about 789,000 Glimmer (gdd.md:196)", function()
    local total = 0
    for _, ch in ipairs(K.K26.chambers) do
      for level = (ch.startLevel or 0) + 1, #ch.cost do total = total + ch.cost[level] end
    end
    for _, c in ipairs(K.K23.costs) do total = total + c end
    for _, c in ipairs(K.K24.costs) do total = total + c end
    for _, comp in ipairs(K.K59.companions) do total = total + (comp.glimmer or 0) end
    T.eq(round(total / 1000), 789, "thousands")
  end)

  T.it("the chambers display 48 fish at full size (gdd.md:487)", function()
    local slots = 0
    for _, ch in ipairs(K.K26.chambers) do slots = slots + ch.capacity[#ch.capacity] end
    T.eq(slots, 48)
  end)

  T.it("orders pay 1,030 Glimmer a week, 74 a played hour at 2 h a day (gdd.md:205)", function()
    local o = K.K29
    local week = o.weekly.count * o.weekly.glimmer + 7 * o.daily.count * o.daily.glimmer
    T.eq(week, 1030, "a week")
    T.eq(round(week / (7 * K.K35.hoursPerDay)), 74, "a played hour")
  end)

  T.it("a 2 h a day player banks 2.75 rested hours a day (gdd.md:205, gdd.md:611)", function()
    T.eq((24 - K.K35.hoursPerDay) / K.K31.loggedOutHoursPerRested, 2.75)
  end)

  T.it("K13's grades are a whole distribution worth 3.4 XP a catch (gdd.md:342)", function()
    local odds, sum, bonus = K.K13.odds, 0, 0
    local sound
    for i, g in ipairs(K.K13.grades) do if g == "Sound" then sound = i end end
    for i, p in ipairs(odds) do
      sum = sum + p
      if i > sound then bonus = bonus + p * (i - sound) * K.K28.perGradeAboveSound end
    end
    T.near(sum, 1, 1e-9, "odds")
    T.near(K.K28.catch + bonus, 3.4, 1e-9, "XP a catch")
  end)

  T.it("the Tidemark deeds add up to 109, 99 of them non-seasonal and non-social (gdd.md:197)", function()
    local all, power = 0, 0
    for _, cat in ipairs(K.K58.categories) do
      local sum = 0
      for _, deed in ipairs(cat.deeds) do sum = sum + deed[2] * (deed[3] or 1) end
      T.eq(sum, cat.total, cat.name)
      all = all + sum
      if not cat.seasonal and not cat.social then power = power + sum end
    end
    T.eq(all, 109, "all")
    T.eq(power, 99, "power")
    T.eq(K.K39.powerCountsOnly, 99, "K39")
  end)
end)

T.describe("the owner's round-2 tuning decisions", function()
  local D = ns.Decided

  T.it("each names an anchor that exists in owner-forks.md, and marks the entries it governs", function()
    local f = assert(io.open("docs/design/owner-forks.md", "r"))
    local text = f:read("*a")
    f:close()
    local names = {}
    for name in pairs(D) do names[#names + 1] = name end
    table.sort(names)
    T.eq(table.concat(names, " "), "ordersCadence restedSpend seasonalFish sessionLength")
    for _, name in ipairs(names) do
      local d = D[name]
      local id = d.anchor:match("^docs/design/owner%-forks%.md#(.+)$")
      T.truthy(id and text:find('<a id="' .. id .. '"></a>', 1, true), name .. " anchor " .. d.anchor)
      for _, code in ipairs(d.governs) do T.eq(K[code].decided, d.anchor, code .. ".decided") end
    end
  end)

  T.it("the K-table still agrees with each decision", function()
    T.eq(K.K35.hoursPerDay, 2, "2 h a day")
    T.eq(D.sessionLength.hoursPerDay, K.K35.hoursPerDay, "session")
    T.eq(K.K29.weekly.count, 3, "weekly orders")
    T.eq(K.K29.daily.count, D.ordersCadence.dailies, "one daily")
    T.eq(K.K29.daily.bankDays, D.ordersCadence.dailyBankDays, "the daily banks")
    T.eq(D.ordersCadence.dailyBankDays, 3, "3 days")
    T.eq(K.K32.onlyWhileFishing, true, "rested only while fishing")
    T.eq(K.K6.seasonal, 0, "seasonal production")
    T.eq(D.seasonalFish.production, K.K6.seasonal, "seasonal")
    T.eq(K.K7.seasonalAura, 0, "no aura")
    T.eq(K.K12.seasonalPays, false, "no Codex pay")
    T.eq(K.K40.seasonalLegend, false, "never a Legend")
    T.eq(K.K59.companions[3].seasonalMote, false, "no croaker mote")
    T.eq(K.K61.seasonalPlaque, 0, "no Trophy Wall bonus")
    T.deepEq(D.seasonalFish.itemIDs, K.K6.seasonalItemIDs, "the seasonal species")
  end)
end)
