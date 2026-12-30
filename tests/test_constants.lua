-- Data/Constants.lua: the GDD's K-table as data (docs/design/brief.md#decided-gdd-plan-2026-12-01).
-- Evidence tier: stub-verified. The table is pure data loaded through the addon loader, and these checks
-- compare it with the GDD's own text and arithmetic; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local K = ns.K

local function read(path)
  local f = assert(io.open(path, "r"))
  local text = f:read("*a")
  f:close()
  return text
end

-- The GDD's own rows, K1-K70 (gdd.md section 5): code -> the row's line.
local function gddRows()
  local rows = {}
  for line in io.lines("docs/design/gdd.md") do
    local digits = line:match("^| K(%d+) |")
    local i = tonumber(digits)
    if i and i >= 1 and i <= 70 then rows["K" .. i] = rows["K" .. i] or line end
  end
  return rows
end

local function names(entry, anchor)
  for _, a in ipairs(entry.decided or {}) do
    if a == anchor then return true end
  end
  return false
end

local texts = {}
local function anchorExists(anchor)
  local path, id = anchor:match("^(docs/design/[%w%-]+%.md)#(decided%-[%w%-]+)$")
  if not path then return false end
  texts[path] = texts[path] or read(path)
  return texts[path]:find('<a id="' .. id .. '"></a>', 1, true) ~= nil
end

local function companion(name)
  for _, c in ipairs(K.K59.companions) do
    if c.name == name then return c end
  end
end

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
    local text = read("docs/design/gdd.md")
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

  -- gdd.md:170: "A superseded row keeps only a pointer". The entry names the codes that replace it, which live in
  -- other docs' blocks.
  T.it("keeps only a pointer for a superseded row, naming the codes its GDD row names", function()
    local rows = gddRows()
    for i = 1, 70 do
      local code = "K" .. i
      local entry, row = K[code], rows[code] or ""
      if row:find("Superseded", 1, true) then
        local replacing = {}
        for digits in row:gmatch("K(%d+)") do
          if tonumber(digits) > 70 then replacing[#replacing + 1] = "K" .. digits end
        end
        T.deepEq(entry.supersededBy, replacing, code .. ".supersededBy")
        for field in pairs(entry) do
          T.truthy(field == "supersededBy" or field == "decided" or field == "provisional",
            code .. " is superseded, yet holds " .. tostring(field))
        end
      else
        T.eq(entry.supersededBy, nil, code .. ".supersededBy")
      end
    end
  end)

  -- An owner decision that a GDD row cites governs that entry, so `decided` (a list) names it. An entry may name
  -- more, as ns.Decided does below.
  T.it("names in decided every owner anchor its GDD row cites, and each anchor exists", function()
    local rows, cited = gddRows(), 0
    for i = 1, 70 do
      local code = "K" .. i
      local entry = K[code]
      T.truthy(entry.decided == nil or type(entry.decided) == "table", code .. ".decided is a list")
      for _, anchor in ipairs(entry.decided or {}) do T.truthy(anchorExists(anchor), code .. " names " .. anchor) end
      for file, id in (rows[code] or ""):gmatch("([%w%-]+%.md)#(decided%-[%w%-]+)") do
        cited = cited + 1
        T.truthy(names(entry, "docs/design/" .. file .. "#" .. id), code .. "'s GDD row cites " .. id)
      end
    end
    T.truthy(cited >= 25, "the scan finds the GDD's anchors")
  end)
end)

-- The block above K70 (docs/design/brief.md#decided-level-progression-2026-12-01): the same form, but a K1xx row is in
-- keepers-path.md section 6 and a K2xx row in feats.md section 11. ns.KP.need, the cost of a level, is tested in
-- tests/test_keeperpath.lua.
T.describe("the Keeper's Path and Feats block, ns.KP", function()
  local function linesOf(path)
    local lines = {}
    for line in io.lines(path) do lines[#lines + 1] = line end
    return lines
  end
  local DOCS = { K1 = "docs/design/keepers-path.md", K2 = "docs/design/feats.md" }
  local lines = { K1 = linesOf(DOCS.K1), K2 = linesOf(DOCS.K2) }

  local function codes()
    local list = {}
    for code, entry in pairs(ns.KP) do if type(entry) == "table" then list[#list + 1] = code end end
    table.sort(list)
    return list
  end

  -- The line each entry cites on its first line, out of the document that owns its block.
  local function citedRows()
    local rows = {}
    for line in io.lines("AzerothAquarium/Data/Constants.lua") do
      local code, path, at = line:match("^%s*(K%d+)%s*=%s*{.-%-%-%s*(docs/design/[%w%-]+%.md):(%d+)")
      local block = code and ns.KP[code] and code:sub(1, 2)
      if block and path == DOCS[block] then rows[code] = lines[block][tonumber(at)] or "" end
    end
    return rows
  end

  T.it("holds the codes built so far, each marked provisional", function()
    T.eq(table.concat(codes(), " "), "K101 K102 K104 K105 K106 K107 K108 K109 K110 K111 K112 K203 K205")
    for _, code in ipairs(codes()) do T.eq(ns.KP[code].provisional, true, code .. ".provisional") end
  end)

  T.it("cites, on each entry's first line, the row of its own document that defines it", function()
    local rows = citedRows()
    for _, code in ipairs(codes()) do
      T.truthy(rows[code], code .. " has no " .. DOCS[code:sub(1, 2)] .. ":N citation on its first line")
      T.eq(rows[code]:sub(1, #code + 4), "| " .. code .. " |", code .. "'s cited line")
    end
  end)

  T.it("says what the rows say", function()
    local rows, KP = citedRows(), ns.KP
    local function says(code, pattern, expected, what)
      T.eq(tonumber((rows[code] or ""):match(pattern)), expected, code .. "'s row, " .. what)
    end
    says("K101", "`(%d+) %+", KP.K101.base, "base")
    says("K101", "%+ (%d+)·L", KP.K101.coeff, "coeff")
    says("K101", "L^([%d.]+)`", KP.K101.power, "power")
    says("K101", "cap (%d+)", KP.K101.cap, "cap")
    says("K102", "Lunker (%d+)", KP.K102.lunkerXP, "lunkerXP")
    says("K102", "best (%d+)", KP.K102.skillPointXP, "skillPointXP")
    says("K104", "max%((%d+),", KP.K104.capMin, "capMin")
    says("K104", "max%(%d+, ([%d.]+) × XP to the next level%)", KP.K104.capLevels, "capLevels")
    says("K106", "Glimmer (%d+) × L", KP.K106.glimmerPerLevel, "glimmerPerLevel")
    says("K106", "talent point from level (%d+)", KP.K106.talentPointFrom, "talentPointFrom")
    says("K107", "Purse %((%d+) × L%)", KP.K107.pursePerLevel, "pursePerLevel")
    says("K109", "joins at level (%d+)", KP.K109.croakerKeeper, "croakerKeeper")
    says("K110", "At most (%d+) lines", KP.K110.maxLines, "maxLines")
    says("K110", "(%d+) suggestions", KP.K110.suggestions, "suggestions")
    says("K110", "done line holds (%d+) s", KP.K110.doneHoldSec, "doneHoldSec")
    says("K111", "in over ([%d.]+) s", KP.K111.fadeIn, "fadeIn")
    says("K111", "holds about ([%d.]+) s", KP.K111.hold, "hold")
    says("K111", "out over ([%d.]+) s", KP.K111.fadeOut, "fadeOut")
    says("K111", "kit (%d+)", KP.K111.soundKit, "soundKit")
    says("K112", "Every (%d+) catches", KP.K112.everyCatches, "everyCatches")
    says("K203", "(%d+) Keeper XP a point", KP.K203.xpPerPoint, "xpPerPoint")
  end)

  -- K105's amounts are the XP and allowance columns of keepers-path.md section 3.2: | source | signal | XP | allowance |.
  T.it("banks for life in Azeroth what the table of adjacent sources gives (K105)", function()
    local function cells(source)
      for _, line in ipairs(lines.K1) do
        local xp, allowance = line:match("^| " .. source .. " | .+ | ([^|]+) | ([^|]+) |$")
        if xp then return xp, allowance end
      end
      error("keepers-path.md has no source " .. source, 2)
    end
    local K105 = ns.KP.K105
    T.eq(tonumber((cells("First zone visit"))), K105.zone.xp, "a zone")
    T.eq(K105.zone.perWeek, nil, "a first zone visit pays once per account, without a weekly cap")
    local xp, allowance = cells("Quests")
    T.eq(tonumber(xp), K105.quest.xp, "a quest")
    T.eq(tonumber(allowance:match("(%d+) a week")), K105.quest.perWeek, "quests a week")
    xp, allowance = cells("Dungeon bosses")
    T.eq(tonumber(xp:match("^(%d+)")), K105.dungeonBoss.xp, "a dungeon boss")
    T.eq(tonumber(xp:match("final encounter (%d+)")), K105.dungeonBoss.finalXP, "a dungeon's last boss")
    T.eq(tonumber(allowance:match("(%d+) kills a week")), K105.dungeonBoss.perWeek, "dungeon kills a week")
    xp, allowance = cells("Raid bosses")
    T.eq(tonumber(xp), K105.raidBoss.xp, "a raid boss")
    T.eq(tonumber(allowance:match("(%d+) a week")), K105.raidBoss.perWeek, "raid kills a week")
    T.eq(K105.raidBoss.rung, 9, "raid bosses arrive with R9")
    local standing = {}
    for name, amount in cells("Reputation"):gmatch("(%a+) (%d+)") do standing[name] = tonumber(amount) end
    T.deepEq(K105.standing, standing, "a new standing")
    T.eq(standing.Exalted, 150, "the scan finds the standings")
  end)

  -- keepers-path.md:318: "Recurring ceiling 900 a week, and 1,260 once R9 adds raid bosses".
  T.it("banks at most 900 XP a week from what recurs, and 1,260 with raid bosses (K105)", function()
    local K105 = ns.KP.K105
    local week = K105.quest.perWeek * K105.quest.xp + K105.dungeonBoss.perWeek * K105.dungeonBoss.finalXP
    T.eq(week, 900)
    T.eq(week + K105.raidBoss.perWeek * K105.raidBoss.xp, 1260, "with raid bosses")
  end)

  -- keepers-path.md:320 and :220: "Levels 5, 10 ... 50", "ten in all"; :216: "27,500 if every milestone purse is taken".
  T.it("offers a choice of three at ten milestones, whose purses come to 27,500 Glimmer (K107)", function()
    local K107, total, levels = ns.KP.K107, 0, {}
    for level = K107.every, ns.KP.K101.cap, K107.every do
      levels[#levels + 1] = level
      total = total + K107.pursePerLevel * level
    end
    T.eq(table.concat(levels, " "), "5 10 15 20 25 30 35 40 45 50")
    T.eq(total, 27500)
    T.deepEq(K107.kinds, { "keepsake", "purse", "provision" })
    T.eq(tonumber(table.concat(lines.K1, "\n"):match("%*%*Provision:%*%*[^\n]- (%d+) chamber%-days")), K107.foodChamberDays,
      "the Provision's food")
  end)

  -- keepers-path.md:321: K26's four later chambers and, after v1.0, the Shore; :216: "The deeds' 8 early slots".
  T.it("gives four deeds of 2 free slots by level 30, and the Shore's at 35 (K108)", function()
    local deeds, row, slots = ns.KP.K108.deeds, citedRows().K108, 0
    T.eq(#deeds, 5)
    for i = 1, 4 do
      local deed, chamber = deeds[i], K.K26.chambers[i + 1]
      T.eq(deed.name, chamber.name, "deed " .. i)
      T.eq(deed.keeper, chamber.keeper, deed.name .. "'s level")
      T.eq(deed.orKeeper, chamber.orKeeper, deed.name .. "'s early level")
      T.eq(deed.needsKey, chamber.key and true, deed.name .. "'s key")
      T.eq(deed.slots, 2, deed.name .. " free slots")
      T.truthy(row:find(deed.name .. " " .. deed.slots, 1, true), "the row gives " .. deed.name .. " its slots")
      T.eq(deed.rung, 6, deed.name .. " arrives with R6")
      if deed.keeper <= 30 then slots = slots + deed.slots end
    end
    T.eq(slots, 8, "slots by level 30")
    local shore = deeds[5]
    T.eq(shore.name, "The Shore")
    T.eq(tonumber(row:match("the Shore at (%d+)")), shore.keeper, "the Shore's level")
    T.eq(shore.rung, 11, "the Shore arrives with R11")
  end)

  -- feats.md:549: "Paid at once for the six water categories"; they are the first six headings of its section 3.
  T.it("pays the Feats of the six water categories at once", function()
    local water = {}
    for _, line in ipairs(lines.K2) do
      local n, name = line:match("^### 3%.(%d+) (%a+)")
      if n and tonumber(n) <= 6 then water[tonumber(n)] = name end
    end
    T.eq(#water, 6, "the headings found")
    T.deepEq(ns.KP.K203.paidAtOnce, water)
  end)

  -- feats.md:551: "19 point milestones at 30 / 60 / ... / 1,100".
  T.it("lists the 19 point milestones of the Feats, rising from 30 to 1,100", function()
    local row, points = citedRows().K205, ns.KP.K205.points
    local printed = {}
    for n in row:match("milestones at ([%d,/ ]+), until"):gsub(",", ""):gmatch("%d+") do printed[#printed + 1] = tonumber(n) end
    T.deepEq(points, printed, "as the row lists them")
    T.eq(#points, 19)
    T.eq(points[1], 30, "the first")
    T.eq(points[19], 1100, "the last")
    for i = 2, #points do T.truthy(points[i] > points[i - 1], "point milestone " .. i .. " is above the one before") end
    T.eq(row:match('The top title is "([^"]+)"'), ns.KP.K205.topTitle, "the top title")
  end)

  T.it("names in decided every owner anchor its row cites, and each anchor exists", function()
    local cited = 0
    for code, line in pairs(citedRows()) do
      for _, anchor in ipairs(ns.KP[code].decided or {}) do T.truthy(anchorExists(anchor), code .. " names " .. anchor) end
      for file, id in line:gmatch("([%w%-]+%.md)#(decided%-[%w%-]+)") do
        cited = cited + 1
        T.truthy(names(ns.KP[code], "docs/design/" .. file .. "#" .. id), code .. "'s row cites " .. id)
      end
    end
    T.eq(cited, 3, "K106's and K109's rows cite the power-from-levels decision, K205's the top title")
  end)

  T.it("agrees with the K-table where both hold a number", function()
    T.eq(ns.KP.K101.cap, K.K57.levelCap, "the level cap")
    T.eq(ns.KP.K106.talentPointFrom, K.K55.fromKeeper, "talent points from")
    T.eq(ns.KP.K109.croakerKeeper, companion("Croaker").keeper, "the croaker's level")
    T.eq(ns.KP.K112.everyCatches, K.K48.everyCatches, "the trip summary's rhythm")
  end)
end)

-- The GDD states these totals beside the rows; they are independent checks on the transcription.
T.describe("the K-table against the GDD's own arithmetic", function()
  local function round(x) return math.floor(x + 0.5) end

  T.it("the one-time sinks total about 789,000 Glimmer (gdd.md:205)", function()
    local total = 0
    for _, ch in ipairs(K.K26.chambers) do
      for level = (ch.startLevel or 0) + 1, #ch.cost do total = total + ch.cost[level] end
    end
    for _, c in ipairs(K.K23.costs) do total = total + c end
    for _, c in ipairs(K.K24.costs) do total = total + c end
    for _, comp in ipairs(K.K59.companions) do total = total + (comp.glimmer or 0) end
    T.eq(round(total / 1000), 789, "thousands")
  end)

  T.it("the chambers display 48 fish at full size (gdd.md:496)", function()
    local slots = 0
    for _, ch in ipairs(K.K26.chambers) do slots = slots + ch.capacity[#ch.capacity] end
    T.eq(slots, 48)
  end)

  T.it("orders pay 1,030 Glimmer a week, 74 a played hour at 2 h a day (gdd.md:214)", function()
    local o = K.K29
    local week = o.weekly.count * o.weekly.glimmer + 7 * o.daily.count * o.daily.glimmer
    T.eq(week, 1030, "a week")
    T.eq(round(week / (7 * K.K35.hoursPerDay)), 74, "a played hour")
  end)

  T.it("a 2 h a day player banks 2.75 rested hours a day (gdd.md:214, gdd.md:620)", function()
    T.eq((24 - K.K35.hoursPerDay) / K.K31.loggedOutHoursPerRested, 2.75)
  end)

  T.it("K13's grades are a whole distribution worth 3.4 XP a catch (gdd.md:351)", function()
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

  T.it("every sink in roughly 1.5-3 months is about 90-180 played h at 2 h a day (gdd.md:248)", function()
    local K69 = K.K69
    T.deepEq(K69.allSinksMonths, { 1.5, 3 }, "months")
    for i = 1, 2 do T.eq(K69.allSinksHours[i], K69.allSinksMonths[i] * 30 * K.K35.hoursPerDay, "hours " .. i) end
  end)
end)

T.describe("the owner's tuning decisions (rounds 2 and 3)", function()
  local D = ns.Decided

  T.it("each names an anchor that exists in owner-forks.md, and marks the entries it governs", function()
    local text = read("docs/design/owner-forks.md")
    local list = {}
    for name in pairs(D) do list[#list + 1] = name end
    table.sort(list)
    T.eq(table.concat(list, " "),
      "ordersCadence playedHourBreeding powerFromLevels restedSpend seasonalFish sessionLength")
    for _, name in ipairs(list) do
      local d = D[name]
      local id = d.anchor:match("^docs/design/owner%-forks%.md#(.+)$")
      T.truthy(id and text:find('<a id="' .. id .. '"></a>', 1, true), name .. " anchor " .. d.anchor)
      for _, code in ipairs(d.governs) do T.truthy(names(K[code], d.anchor), code .. ".decided names " .. name) end
    end
  end)

  T.it("the K-table still agrees with each decision", function()
    T.eq(K.K35.hoursPerDay, 2, "2 h a day")
    T.eq(D.sessionLength.hoursPerDay, K.K35.hoursPerDay, "session")
    T.deepEq(D.sessionLength.allSinksMonths, K.K69.allSinksMonths, "every sink in roughly 1.5-3 months")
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
    T.eq(companion("Croaker").seasonalMote, false, "no croaker mote")
    T.eq(K.K61.seasonalPlaque, 0, "no Trophy Wall bonus")
    T.deepEq(D.seasonalFish.itemIDs, K.K6.seasonalItemIDs, "the seasonal species")
  end)

  -- docs/design/forks-round-3.md:149-151 lists the approved server-day values (and :147 the ray seer's one reveal a
  -- day); the decision counts played hours instead, converted at the GDD's planning rate.
  T.it("breeding's clocks are the approved server days at 2 played hours each (round 3, Q5 A)", function()
    local rate = D.playedHourBreeding.hoursPerServerDay
    T.eq(rate, K.K35.hoursPerDay, "the GDD's planning rate")
    T.eq(K.K18.parentRestHours, 2 * rate, "a parent rests 2 server days")
    T.eq(K.K18.parentRestHoursMythicPair, 7 * rate, "or 7 with a matched mythic pair")
    T.eq(K.K19.juvenileAfterHours, 1 * rate, "a fry needs 1 day of care")
    T.eq(K.K19.adultAfterMoreHours, 2 * rate, "then 2 more")
    T.eq(K.K19.tempoHours, 1 * rate, "tempo +/- 1 day")
    T.eq(K.K52.growthHours, 1 * rate, "premium food gives 1 growth day")
    T.eq(companion("Ray seer").revealEveryHours, 1 * rate, "the ray seer reveals one a day")
    T.eq(K.K5.sulkingCounts, false, "an hour of care is never one spent sulking")
    T.eq(K.K5.idleCounts, false, "nor idle")
  end)

  T.it("Keeper levels hold all power (round 3, Q2 C)", function()
    local croaker = companion("Croaker")
    T.eq(croaker.keeper, D.powerFromLevels.croakerAtKeeper, "the croaker joins at Keeper 14")
    T.eq(croaker.glimmer, nil, "for free")
    T.eq(croaker.tidemarks, nil, "and for no Tidemarks")
    T.eq(K.K55.byLevelCap, D.powerFromLevels.talentPointsAtCap, "46 talent points by the level cap")
    T.eq(K.K55.tidemarkPoints, nil, "and none from Tidemarks")
    T.truthy(K.K39.supersededBy, "the Tidemark rewards retire")
  end)
end)

T.describe("values round 3 changed (owner-forks.md, round 3)", function()
  T.it("counts care in played hours that include Peckish ones (K5; decided-played-hour-breeding-2026-12-07)", function()
    T.eq(K.K5.peckishCounts, true)
    T.eq(K.K5.sulkingCounts, false)
  end)
  T.it("gives free premium servings by the week, not the day (K52)", function()
    T.eq(K.K52.freeServingsPerWeek, 21)
    T.eq(K.K52.freeServingsPerDay, nil)
  end)
  T.it("makes the Lurker opt-in, warded by nothing (K63, K59's tide spirit)", function()
    T.eq(K.K63.optIn, true)
    T.eq(companion("Tide spirit").wardsLurker, nil)
  end)
  T.it("holds up to 3 rumours with no daily drip (K64)", function()
    T.eq(K.K64.maxHeld, 3)
    T.eq(K.K64.perDay, nil)
  end)
  T.it("paces gene gifts by time per partner, with no daily cap (K67)", function()
    T.eq(K.K67.gift.everySec, 120)
    T.eq(K.K67.gift.perPartnerPerDay, nil)
  end)
end)
