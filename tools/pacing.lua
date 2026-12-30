-- tools/pacing.lua: a deterministic pacing simulator for the GDD's economy (docs/design/gdd.md sections 6.3-6.6
-- and 6.11-6.12) over the K-table in AzerothAquarium/Data/Constants.lua. Implements
-- docs/design/brief.md#decided-gdd-plan-2026-12-01 ("a committed pacing simulator in R1": gdd.md:53, :403).
--
-- Usage, from the repository root:  tools/lua51/bin/lua tools/pacing.lua
--   With --r1 it plays the addon's own Sim/Game.lua instead, by many seeds, for Living Barrel's targets (P.living, below).
-- Under dofile (tests/test_pacing.lua) it returns the module and prints nothing.
--
-- Time. One tick is one played minute. A server day is one session of K35's 2 h, then 22 h logged out. Every
-- quantity is an expected value (no RNG), so a run is a pure function of the K-table and its options.
--
-- Terms. Each rule runs on one of two readings: "gdd", the section 6.4 tables' own model, or "k", the K-row
-- mechanic. model = "gdd" reproduces the published tables, and the test suite holds it to them. model = "k" is
-- the measurement: its levels are K101's and pay K106's purses, as R1 builds them. Switching one term at a time
-- attributes each difference to a named term. Both models share P.INTERIM's visitor rates, which no K-row gives yet.
local P = {}

local min, floor = math.min, math.floor

P.TERMS = { "catches", "care", "feedXP", "kinship", "rested", "motes", "codex", "orders", "breedXP", "gates", "levels" }

-- The section 6.4 tables' readings that section 5 does not state (the GDD's own throwaway calculation, quoted in
-- the slice report). Only "gdd" terms use them, so that model = "gdd" reproduces the published tables.
local GDD = {
  nurseryKeeper = 8, -- K23 states no Keeper gate for the extra Nursery slots
  reserveKeeper = 5, -- also the first evening decision of December 29
  feedXPPerHour = 10, feedXPPerHourWithSteward = 5, -- K28: 1 XP a feeding, at most 10 a played h
  breedXPPerSlotHour = 12, breedFromHour = 1, -- K28's spawn 20, hatch 15 and grow-up 50, flattened per slot
  twoStarTick = 8, twoStarMinC = 30, -- page ** (the first Hefty or better) at minute 8
}
-- Readings that section 5 no longer states as a value the tool can use.
-- * levels ("gdd" only): K27 as published, 25 + 12 L^1.5 (keepers-path.md:58), as section 6.4 levels (gdd.md:373). K27
--   now points to K101, which "k" runs on (consolidation D7).
-- * visitors (both models): 30 Glimmer a played hour from K30's Keeper 8 (gdd.md:364, "as published") and 10 XP, the
--   throwaway calculation's. The tool is to derive both from K30 (consolidation D16), but K30 gives no share of gifts
--   that are decor, and K28's first-visit XP is a pot sized by the base rows of Data/Visitors, which does not exist yet.
P.INTERIM = {
  levels = { base = 25, coeff = 12, power = 1.5 },
  visitorGlimmerPerHour = 30, visitorXPPerHour = 10,
}

-- TUNABLE: small rules and numbers no document gives. Provisional defaults.
P.TUNABLE = {
  provisional = true,
  -- When a page beyond the starter page is in reach (the codex term): from this edge of K35's account catches, 200,
  -- where its average resident passes species tier I. The starter pages' fish are all tier I (Data/Pages, Data/Species),
  -- so from there K35 itself has the player fishing other pages. They last: every Codex page takes 300 h or more
  -- (gdd.md:395).
  nextPageFromBaseEdge = 1,
  -- The --r1 table alone (P.living):
  livingSeeds = 20, -- players in each column: enough that one lucky or unlucky one does not move the median
  livingMaxHours = 40, -- a player who has not reached every row by then stops: far more than Keeper 10 takes at C = 30
  livingStart = 1766600000, -- the server time at which play begins. It goes into the rolls alone, so any whole number does
  -- The page made up for the tool. Its fish are tier I, as on the starter pages: Raw Brilliant Smallfish, Raw Loch Frenzy
  -- and Raw Rainbow Fin Albacore (Data/Species.lua).
  threeSpecies = { 6291, 6317, 6361 },
}

local STEWARD, GLEANER = "Turtle steward", "Murloc gleaner"

-- The section 6.4 goals, with the figures the GDD publishes for each C (gdd.md:377-393). These are the GDD's pacing
-- results, not K-table constants (gdd.md:7), so they live here.
-- unit "min" prints whole minutes; unit "h" prints `decimals` places, as the GDD does.
local function keeperAt(level) return function(r) return r.keeper[level] end end
local function boughtAt(key) return function(r) return r.bought[key] end end
P.GOALS = {
  { id = "firstUpgrade", label = "First upgrade (Banded Cask)", unit = "min", decimals = 0, line = 379,
    gdd = { [30] = 22, [40] = 20, [80] = 14, [120] = 11 }, at = boughtAt("Brookwater 2") },
  { id = "keeper5", label = "Keeper 5 (talents, orders)", unit = "min", decimals = 0, line = 380,
    gdd = { [40] = 34, [80] = 21, [120] = 15 }, at = keeperAt(5) },
  { id = "steward", label = "Turtle steward (companion)", unit = "min", decimals = 0, line = 381,
    gdd = { [40] = 51, [80] = 38, [120] = 31 }, at = boughtAt(STEWARD) },
  { id = "journeyman", label = "Journeyman Keeper (level 10)", unit = "h", decimals = 1, line = 382,
    gdd = { [40] = 4.2, [80] = 2.8, [120] = 2.1 }, at = keeperAt(10) },
  { id = "keeper15", label = "Keeper 15 (Legend trails)", unit = "h", decimals = 1, line = 384,
    gdd = { [40] = 11.7, [80] = 7.8, [120] = 5.8 }, at = keeperAt(15) },
  { id = "saltreach", label = "Saltreach (second chamber)", unit = "h", decimals = 1, line = 387,
    gdd = { [40] = 21.7, [80] = 16.5, [120] = 13.9 }, at = boughtAt("Saltreach 1") },
  { id = "expert", label = "Expert Keeper (level 20)", unit = "h", decimals = 1, line = 388,
    gdd = { [40] = 24.2, [80] = 15.9, [120] = 11.9 }, at = keeperAt(20) },
  { id = "artisan", label = "Artisan Keeper (level 30)", unit = "h", decimals = 1, line = 389,
    gdd = { [40] = 67.7, [80] = 44.6, [120] = 33.2 }, at = keeperAt(30) },
  { id = "tidalCourt", label = "Tidal Court (fifth chamber)", unit = "h", decimals = 1, line = 390,
    gdd = { [40] = 83.3, [80] = 71.4, [120] = 62.8 }, at = boughtAt("Tidal Court 1") },
  { id = "allSinks", label = "Every one-time sink", unit = "h", decimals = 0, line = 391,
    gdd = { [40] = 122, [80] = 102, [120] = 92 }, at = function(r) return r.allSinks end },
  { id = "master", label = "Master Keeper (level 40)", unit = "h", decimals = 0, line = 392,
    gdd = { [40] = 141, [80] = 91, [120] = 68 }, at = keeperAt(40) },
  { id = "levelCap", label = "Level cap (50)", unit = "h", decimals = 0, line = 393,
    gdd = { [40] = 250, [80] = 162, [120] = 120 }, at = keeperAt(50) },
}

-- K113's targets 1 and 6, which are set on K101; this tool checks them with release off (keepers-path.md:339,
-- consolidation D55). Target 1 (:331): "Level 5 ... by 30 min at C = 40 and by 40 min at C = 30". Target 6 (:336): "The cap comes in
-- 120-170 days at 2 h a day for C = 30-40 ... At no C does it come before every one-time sink is bought".
-- Target 2 (:332), for P.livingReport alone: "At least five levels gained in the first 2-h session at every C from 30".
local K113 = { keeper5MaxMin = { [30] = 40, [40] = 30 }, firstSessionLevels = 5, capDays = { 120, 170 },
  capDaysC = { 30, 40 } }

-- A goal's value in a run, in the goal's unit (nil if the run never reached it).
function P.measure(goal, r)
  local t = goal.at(r)
  if not t then return nil end
  return goal.unit == "min" and t or t / 60
end

-- Agreement at printed precision: within half a unit of the last printed digit.
function P.agrees(value, published, decimals)
  return math.abs(value - published) <= 0.5 * 10 ^ -(decimals or 0) -- no epsilon: a value exactly on the rounding edge is a MISS (verifier pacing-1, class 1)
end

-- K35's bands: values[i] while x < edges[i]; on or past an edge, the next value (an edge takes the higher band).
local function band(x, edges, values)
  for i = 1, #edges do
    if x < edges[i] then return values[i] end
  end
  return values[#edges + 1]
end

local function resolveModel(model, overrides)
  model = model or "k"
  assert(model == "gdd" or model == "k", "model: gdd or k")
  local terms = {}
  for _, name in ipairs(P.TERMS) do terms[name] = model end
  for name, v in pairs(overrides or {}) do
    assert(terms[name] ~= nil, "unknown term " .. tostring(name))
    assert(v == "gdd" or v == "k", "term " .. name .. ": gdd or k")
    terms[name] = v
  end
  assert(terms.care == "gdd" or terms.catches == "k", "care = k needs catches = k (whole residents)")
  assert(terms.feedXP == "gdd" or terms.care == "k", "feedXP = k needs care = k (feedings to count)")
  assert(terms.breedXP == "gdd" or terms.catches == "k", "breedXP = k needs catches = k (whole parents)")
  return terms
end

-- A new copy of the addon, loaded the way the tests load it. The stubs are the slow part, so they are read once.
local stubs
local function loadAddon()
  stubs = stubs or dofile("tests/stubs/wow_env.lua")
  return (stubs.loadAddon((stubs.new())))
end

-- The K-table: K, then the owner decisions, then the keepers-path block (K101 up).
function P.constants()
  local ns = loadAddon()
  return ns.K, ns.Decided, ns.KP
end

-- The addon's own keepers-path block, loaded once: what P.run uses unless opts.KP names another.
local shippedKP
local function keepersPath()
  if not shippedKP then shippedKP = select(3, P.constants()) end
  return shippedKP
end

-- The one-time sinks (chambers K26, Nursery K23, Reserve K24, companions K59) in their canonical order, which
-- breaks ties between equal prices. `gates` is the gates term: "gdd" adds the section 6.4 model's Keeper gates.
-- Not modelled yet: K108's deeds, which open each later chamber with 2 free slots at its Keeper level.
function P.sinks(K, gates)
  local list = {}
  local function add(sink)
    sink.order = #list + 1
    list[sink.order] = sink
  end
  local firstUpgrade
  for _, ch in ipairs(K.K26.chambers) do
    local start = ch.startLevel or 0
    for level = start + 1, #ch.cost do
      local key = ch.name .. " " .. level
      firstUpgrade = firstUpgrade or key
      add({ key = key, label = ch.frames and ch.frames[level] or key, cost = ch.cost[level],
        keeper = type(ch.keeper) == "table" and ch.keeper[level] or ch.keeper,
        requires = level > start + 1 and (ch.name .. " " .. (level - 1)) or nil,
        slots = ch.capacity[level] - (ch.capacity[level - 1] or 0) })
    end
  end
  local slot = K.K23.withBandedCask
  for i, cost in ipairs(K.K23.costs) do
    add({ key = "Nursery " .. (slot + i), label = "Nursery slot " .. (slot + i), cost = cost,
      keeper = gates == "gdd" and GDD.nurseryKeeper or 1,
      requires = i == 1 and firstUpgrade or ("Nursery " .. (slot + i - 1)), nursery = 1 })
  end
  for i, cost in ipairs(K.K24.costs) do
    add({ key = "Reserve " .. i, label = "Reserve to " .. (K.K24.free + i * K.K24.step), cost = cost,
      keeper = gates == "gdd" and GDD.reserveKeeper or K.K24.keeper, requires = i > 1 and ("Reserve " .. (i - 1)) or nil,
      reserve = 1 })
  end
  for _, c in ipairs(K.K59.companions) do
    if c.glimmer then add({ key = c.name, label = c.name, cost = c.glimmer, keeper = c.keeper, companion = true }) end
  end
  return list, firstUpgrade
end

-- One simulated player, fishing every minute of every session. opts:
--   C            catches per fishing hour (required)
--   model        "k" (default: every term on its K-row) or "gdd" (every term on the section 6.4 reading)
--   terms        per-term overrides of the model, e.g. { orders = "k" } (P.TERMS lists them)
--   hoursPerDay  session length (default K35's 2); playEvery: a session every n-th server day (default 1)
--   maxHours     played hours to stop at (default 600), unless every sink and the level cap come first
--   checkpoints  played hours at which r.rates records Glimmer per played hour by source (section 6.4's
--                "Where the Glimmer comes from")
--   policy       feed (false: nobody feeds), clickShare (0), sweepEvery (1 minute; false: never),
--                weeklyPerSession (1), release (false; true: release Reserve fish to make room for grown fry),
--                catchKind (function(n) -> "fish" or "seasonal" for account catch n),
--                pageInReach (function(played hour, account catches) -> whether an unstarred page other than the starter
--                page is in reach; default P.TUNABLE's)
--   KP           the keepers-path block, for the levels term (default: the addon's own, as P.constants() returns it)
-- The result holds the tick (played minute) of each Keeper level (keeper[L]) and purchase (bought[key]), the total XP
-- each level asks (levelXP[L]), the purchase log, Glimmer and XP by source, production and resident minutes by mood, and
-- the run's other counters. Purses are lumps, so income.purses holds them and r.rates leaves them out.
function P.run(K, opts)
  opts = opts or {}
  local C = assert(opts.C, "opts.C (catches per fishing hour) is required")
  local terms = resolveModel(opts.model, opts.terms)
  local hoursPerDay = opts.hoursPerDay or K.K35.hoursPerDay
  local dayTicks = hoursPerDay * 60
  local maxTicks = (opts.maxHours or 600) * 60
  local sinks, firstUpgrade = P.sinks(K, terms.gates)
  local K11, K12, K28, K29, K35 = K.K11, K.K12, K.K28, K.K29, K.K35
  local levelCap = K.K57.levelCap
  -- What the next level costs, and the purse a new level pays, per level. gdd: K27 as published, unrounded, as section
  -- 6.4 levels, and no purse. k: K101, and K106's 10 Glimmer x the new level.
  local need, pursePerLevel
  if terms.levels == "k" then
    local KP = opts.KP or keepersPath()
    need, pursePerLevel = KP.need, KP.K106.glimmerPerLevel
  else
    local curve = P.INTERIM.levels
    need, pursePerLevel = function(level) return curve.base + curve.coeff * level ^ curve.power end, 0
  end

  local bandValues = { 0 }
  for i, b in ipairs(K11.bandBonus) do bandValues[i + 1] = b end
  -- K13 at its odds below skill 150 (as section 6.4 uses it): a catch's expected XP (3.4), and the catch that on
  -- average brings the first Hefty or better (30 % a catch, so catch 4).
  local gradeXP, sound, heftyOrBetter = K28.catch, nil, 0
  for i, g in ipairs(K.K13.grades) do
    if g == "Sound" then
      sound = i
    elseif sound then
      gradeXP = gradeXP + K.K13.odds[i] * (i - sound) * K28.perGradeAboveSound
      heftyOrBetter = heftyOrBetter + K.K13.odds[i]
    end
  end
  local twoStarAt = math.ceil(1 / heftyOrBetter - 1e-9)
  local weekHours = 7 * hoursPerDay
  local weekGlimmer = K29.weekly.count * K29.weekly.glimmer + 7 * K29.daily.count * K29.daily.glimmer
  local weekXP = K29.weekly.count * K29.weekly.xp + 7 * K29.daily.count * K29.daily.xp
  local startCap = 0
  for _, ch in ipairs(K.K26.chambers) do
    if ch.startLevel then startCap = startCap + ch.capacity[ch.startLevel] end
  end

  -- The player's policy: what section 5 leaves open, each read where it acts below.
  local playEvery = opts.playEvery or 1 -- a session every playEvery-th server day
  local catchKind = opts.catchKind or function() return "fish" end
  -- Motes (motes = "k"): section 5 does not say how a player gathers, and K35 prices click in flight at x1, so by
  -- default nothing is clicked and the player sweeps every minute. sweepEvery = false: nobody sweeps.
  local clickShare = opts.clickShare or 0
  local sweepEvery = opts.sweepEvery
  if sweepEvery == nil then sweepEvery = 1 end
  local weeklyPerSession = opts.weeklyPerSession or 1
  local pageInReach = opts.pageInReach
    or function(_, catches) return catches >= K35.baseBelowCatches[P.TUNABLE.nextPageFromBaseEdge] end
  local release = opts.release == true
  assert(not release or terms.breedXP == "k", "release = true needs breedXP = k (fry that ask for Reserve room)")
  assert(dayTicks > 0 and dayTicks % 1 == 0, "hoursPerDay must be a whole number of minutes")
  assert(playEvery >= 1 and playEvery % 1 == 0, "playEvery must be a whole number of days")

  -- The result (r) and the run's own state (s).
  local function moods() return { content = 0, peckish = 0, makingUp = 0, sulking = 0, seasonal = 0 } end
  local r = { C = C, terms = terms, hoursPerDay = hoursPerDay, playEvery = playEvery, release = release,
    keeper = { [1] = 0 }, levelXP = { [1] = 0 }, bought = {}, purchases = {}, minGlimmer = 0, rates = {},
    income = { catch = 0, restock = 0, codex = 0, tank = 0, orders = 0, visitors = 0, purses = 0 },
    xp = { catch = 0, restock = 0, codex = 0, orders = 0, visitors = 0, feeding = 0, breeding = 0 },
    production = moods(), residentMinutes = moods(), shed = 0, floor = 0, shedPausedMinutes = 0, floorOverCap = 0,
    fed = 0, unrestedMinutes = 0, orders = { daily = 0, weekly = 0 }, reserveHeld = 0, released = 0,
    breeding = { spawns = 0, hatches = 0, grown = 0 } }
  local s = { g = 0, xp = 0, level = 1, cap = startCap, catches = 0, pageCatches = 0, left = #sinks, nursery = 0,
    steward = false, gleaner = false, residents = {}, nest = {}, recent = {}, floor = 0,
    restedMin = K.K31.newInstall * 60, feedHour = -1, feedXPInHour = 0, reserveBought = 0 }
  local K10 = K.K10
  for i = 0, K10.minutes - 1 do s.recent[i] = 0 end
  local snapshotAt = {}
  for _, hours in ipairs(opts.checkpoints or {}) do snapshotAt[floor(hours * 60 + 0.5)] = true end

  -- Kinship (kinship = "k"): K10's stacks, for the catches of the last K10.minutes played minutes. Section 5 has
  -- no species model, so the share of residents that share the fished species comes from K35's bands, which are
  -- K10 saturated: 1.40 = 1 + 15 % + 25 % (all of them) below 1 h, 1.25 (40 %) below 5 h, 1.15 (none) after.
  local function kinship(h, recentCatches)
    local share = (band(h, K35.kinshipBelowHours, K35.kinship) - 1 - K10.cap) / K10.speciesCap
    if share < 0 then share = 0 end
    return 1 + min(K10.cap, K10.perCatch * recentCatches)
      + share * min(K10.speciesCap, K10.speciesPerCatch * recentCatches)
  end

  -- Care policy (care = "k"). Section 5 fixes the moods (K1-K4) but not when anyone feeds. K35 fixes uptime
  -- instead (0.85 before the turtle steward, 0.98 after), so the feeder waits L minutes into a fish's peckish hour,
  -- with L chosen so that a meal cycle averages K35's uptime: (meal + L * peckish) / (meal + L) = u. That gives
  -- L = 51.4 min for the player and 5 min for the steward, rounded to whole minutes (one tick is a minute).
  -- opts.feed = false: nobody feeds (a neglected tank).
  local function feedLatency(u) return floor(K.K1.mealMin * (1 - u) / (u - K.K2.production) + 0.5) end
  local feedAfter = opts.feed ~= false
    and { player = feedLatency(K35.uptime.beforeSteward), steward = feedLatency(K35.uptime.afterSteward) } or nil

  local function earn(source, glimmer, xp)
    if glimmer ~= 0 then
      s.g = s.g + glimmer
      r.income[source] = r.income[source] + glimmer
    end
    if xp and xp ~= 0 then
      s.xp = s.xp + xp
      r.xp[source] = r.xp[source] + xp
    end
  end

  -- XP is a running sum of fractions (3.4 a catch) and K101 asks whole numbers, so a sum that rounding leaves a hair
  -- short still counts.
  local function levelUp(t)
    while s.level < levelCap do
      local cost = need(s.level)
      if s.xp < cost - 1e-6 then return end
      s.xp = s.xp - cost
      s.level = s.level + 1
      r.keeper[s.level] = t
      r.levelXP[s.level] = r.levelXP[s.level - 1] + cost
      earn("purses", pursePerLevel * s.level)
    end
  end

  -- Cheapest first (K35), ties by canonical order: the cheapest sink whose gate is open; stop when it is unaffordable.
  local function buy(t)
    while s.left > 0 do
      local best
      for _, sink in ipairs(sinks) do
        if not r.bought[sink.key] and sink.keeper <= s.level and (not sink.requires or r.bought[sink.requires])
          and (not best or sink.cost < best.cost) then best = sink end
      end
      if not best or s.g < best.cost then return end
      local before = s.g
      s.g = s.g - best.cost
      s.left = s.left - 1
      r.bought[best.key] = t
      r.purchases[#r.purchases + 1] = { key = best.key, cost = best.cost, tick = t, keeper = s.level,
        before = before, after = s.g }
      s.cap = s.cap + (best.slots or 0)
      s.nursery = s.nursery + (best.nursery or 0)
      s.reserveBought = s.reserveBought + (best.reserve or 0)
      if best.key == STEWARD then s.steward = true end
      if best.key == GLEANER then s.gleaner = true end
      if s.left == 0 then r.allSinks = t end
    end
  end

  -- A grown fry leaves its Nursery slot for the Reserve (K24: 10 free, +10 for each bought) when there is room. When
  -- the Reserve is full, the default player keeps every fish, so the fry waits and blocks its slot: pacing never assumes
  -- a release (consolidation D55). opts.release = true releases a Reserve fish (K60) to make room.
  local function leaveNursery(t)
    for _, nest in ipairs(s.nest) do
      if nest.phase == "grown" then
        if r.reserveHeld < K.K24.free + K.K24.step * s.reserveBought then
          r.reserveHeld = r.reserveHeld + 1
          if r.reserveHeld == K.K24.max then r.reserveFullAt = r.reserveFullAt or t end
          nest.phase = "idle"
        elseif release then
          r.released = r.released + 1
          nest.phase = "idle"
        end
      end
    end
  end

  -- A breeding pair (section 6.5, K18): two Content adults, in no clutch already, and rested K18's 4 played hours
  -- since their last clutch hatched. Section 5 has no species model, so any two residents may pair (the average
  -- resident stands for the tank's species); gdd care has no moods, so there every resident is Content.
  local function pickPair(t)
    local first
    for _, fish in ipairs(s.residents) do
      if fish.mood == "content" and not fish.busy and fish.restUntil <= t then
        if first then return first, fish end
        first = fish
      end
    end
  end

  local function tick(t)
    local h = t / 60
    local prevPage = s.pageCatches
    local before
    if snapshotAt[t] then
      before = {}
      for source, total in pairs(r.income) do before[source] = total end
    end
    -- Catches (K11, K28, K43), derived from the tick count. gdd: C/60 of a fish a minute, all of them filling
    -- the display at once. k: whole fish, each filling a free display slot (the Keep rule) or else restocked.
    local now
    if terms.catches == "gdd" then
      local prev, dc = s.catches, C / 60
      now = C * t / 60
      s.catches = now
      if prev < 1 and now >= 1 then r.firstCatch = t end
      local catchGlimmer = dc * (K11.perFish + band(now, K11.bandFrom, bandValues))
        + K11.firstBonus * (min(K11.firstCount, now) - min(K11.firstCount, prev))
      earn("catch", catchGlimmer, dc * gradeXP)
      local restocked = now > s.cap and dc or 0
      earn("restock", restocked * K11.restockGlimmer, restocked * K28.restock)
    else
      for _ = 1, floor(C * t / 60) - floor(C * (t - 1) / 60) do
        local n = s.catches + 1
        s.catches = n
        if n == 1 then r.firstCatch = t end
        earn("catch", K11.perFish + band(n, K11.bandFrom, bandValues) + (n <= K11.firstCount and K11.firstBonus or 0),
          gradeXP)
        local seasonal = catchKind(n) == "seasonal"
        if not seasonal then s.pageCatches = s.pageCatches + 1 end -- K12: seasonal fish earn no Codex reward
        if #s.residents < s.cap then
          s.residents[#s.residents + 1] = { seasonal = seasonal, fed = K.K4.fedMin, hungry = 0, makeUp = 0,
            mood = "content", busy = false, restUntil = 0 }
        else
          earn("restock", K11.restockGlimmer, K28.restock)
        end
      end
      now = s.catches
    end
    if terms.catches == "gdd" then s.pageCatches = now end
    local residents = terms.catches == "gdd" and min(s.cap, now) or #s.residents
    s.recent[t % K10.minutes] = terms.catches == "gdd" and C / 60 or (now - (s.lastCount or 0))
    s.lastCount = now
    local recentCatches = 0
    for i = 0, K10.minutes - 1 do recentCatches = recentCatches + s.recent[i] end

    -- Production (K6-K10, K32, K35): every resident is K35's average resident (base by account catches, quality
    -- and yield by played hours), except that a seasonal fish's base is K6's 0. A resident's own rate sits outside
    -- the K42 cap; Kinship and rested sit inside it.
    local quality = band(h, K35.qualityBelowHours, K35.quality) * band(h, K35.qualityBelowHours, K35.yield)
    local rate = band(now, K35.baseBelowCatches, K35.base) * quality
    local kin = terms.kinship == "gdd" and band(h, K35.kinshipBelowHours, K35.kinship) or kinship(h, recentCatches)
    -- Rested (K31, K32): gdd, always on (K35); k, a pool that every fishing minute spends while it lasts.
    local rested = K.K32.production
    if terms.rested == "k" then
      if s.restedMin > 0 then
        s.restedMin = s.restedMin - K.K32.usedPerHour
      else
        rested = 1
        r.unrestedMinutes = r.unrestedMinutes + 1
      end
    end
    local bonus = min(K.K42.cap, kin * rested)
    local shed = 0
    local byMood = { content = 0, peckish = 0, makingUp = 0, sulking = 0, seasonal = 0 }
    if terms.care == "gdd" then
      local uptime = s.steward and K35.uptime.afterSteward or K35.uptime.beforeSteward
      local producing = residents
      if terms.catches == "k" then
        producing = 0
        for _, fish in ipairs(s.residents) do
          if not fish.seasonal then producing = producing + 1 end
        end
      end
      shed = producing * rate * uptime * bonus / 60
    else
      -- K1-K4: Content for its meal, then Peckish (x0.5) for 60 min, then Sulking (x0) until fed; a meal that
      -- ends a sulk starts with 15 min of making up (x0.5). The feeder (policy above) acts before the fish sheds.
      local wait = feedAfter and (s.steward and feedAfter.steward or feedAfter.player)
      for _, fish in ipairs(s.residents) do
        if wait and fish.fed == 0 and fish.hungry >= wait then
          if fish.hungry >= K.K2.peckishMin then fish.makeUp = K.K3.makingUpMin end
          fish.fed, fish.hungry = K.K1.mealMin, 0
          r.fed = r.fed + 1
          -- K28: feeding pays 1 XP a fish fed (by you or a companion, as K5 counts care), 10 a played hour at most.
          if terms.feedXP == "k" then
            local hour = floor((t - 1) / 60)
            if hour ~= s.feedHour then s.feedHour, s.feedXPInHour = hour, 0 end
            if s.feedXPInHour < K28.feedingPerHourMax then
              s.feedXPInHour = s.feedXPInHour + K28.feeding
              earn("feeding", 0, K28.feeding)
            end
          end
        end
        local mood, mult
        if fish.fed > 0 then
          if fish.makeUp > 0 then mood, mult = "makingUp", K.K3.makingUpProduction else mood, mult = "content", 1 end
        elseif fish.hungry < K.K2.peckishMin then
          mood, mult = "peckish", K.K2.production
          r.firstPeckish = r.firstPeckish or t
        else
          mood, mult = "sulking", K.K3.production
        end
        fish.mood = mood
        local amount = (fish.seasonal and K.K6.seasonal * quality or rate) * mult * bonus / 60
        shed = shed + amount
        byMood[mood] = byMood[mood] + amount
        r.residentMinutes[mood] = r.residentMinutes[mood] + 1
        if fish.seasonal then
          byMood.seasonal = byMood.seasonal + amount
          r.residentMinutes.seasonal = r.residentMinutes.seasonal + 1
        end
        if fish.fed > 0 then
          fish.fed = fish.fed - 1
          if fish.makeUp > 0 then fish.makeUp = fish.makeUp - 1 end
        else
          fish.hungry = fish.hungry + 1
        end
      end
    end

    -- Motes (K9, K37, K51, K59's gleaner). gdd: Glimmer as it is shed (K35 prices click in flight at x1). k: a
    -- share of motes is clicked in flight (x1.5), the rest settle on the floor until a sweep or the gleaner takes
    -- them; with no gatherer, a floor holding 4 played hours of production pauses shedding (nothing is lost).
    if terms.motes == "k" then
      local slots = 0
      for _, level in ipairs(K.K25.slotsAtKeeper) do
        if s.level >= level then slots = slots + 1 end
      end
      local gleaning = s.gleaner and slots >= (s.steward and 2 or 1)
      local cap = K.K9.floorHours * shed * 60
      if not gleaning and shed > 0 then
        -- Only what fits under the cap settles: the minute that fills the floor sheds just the rest of the room.
        local room, settling = cap - s.floor, shed * (1 - clickShare)
        if settling > room then
          local kept = room > 0 and shed * room / settling or 0
          for mood, amount in pairs(byMood) do byMood[mood] = amount * kept / shed end
          shed = kept
          r.shedPausedMinutes = r.shedPausedMinutes + 1
        end
      end
      local clicked = shed * clickShare
      earn("tank", clicked * K.K37.mult)
      s.floor = s.floor + shed - clicked
      if not gleaning and shed > 0 and s.floor - cap > r.floorOverCap then r.floorOverCap = s.floor - cap end
      if gleaning or (sweepEvery and t % sweepEvery == 0) then
        earn("tank", s.floor)
        s.floor = 0
      end
    else
      earn("tank", shed)
    end
    if shed > 0 then
      r.shed = r.shed + shed
      for mood, amount in pairs(byMood) do r.production[mood] = r.production[mood] + amount end
    end
    r.floor = s.floor

    -- Codex (K12, K35): K35's hourly rates for the pages to come, plus the starter page's one-offs (section 6.12's
    -- one-species Elwynn page): a new species and page * with catch 1, page ** with the first Hefty or better.
    -- gdd: the rate throughout, and the one-offs at minutes 1 and 8. k: the rate only while an unstarred page is in
    -- reach (consolidation F-21, D56), which is the starter page before its * and any page pageInReach grants; the
    -- one-offs with catch 1 and with catch twoStarAt, the expected first Hefty or better.
    if terms.codex == "gdd" or s.pageCatches < 1 or pageInReach(h, now) then
      earn("codex", band(h, K35.codexBelowHours, K35.codexGlimmer) / 60, band(h, K35.codexBelowHours, K35.codexXP) / 60)
    end
    local firstPage, twoStar
    if terms.codex == "gdd" then
      firstPage, twoStar = t == 1, t == GDD.twoStarTick and C >= GDD.twoStarMinC
    else
      firstPage, twoStar = prevPage < 1 and s.pageCatches >= 1, prevPage < twoStarAt and s.pageCatches >= twoStarAt
    end
    if firstPage then earn("codex", K12.speciesGlimmer + K12.starGlimmer.starter, K12.speciesXP + K12.starXP.starter) end
    if twoStar then
      r.twoStar = t
      earn("codex", K12.twoStarMult * K12.starGlimmer.starter, K12.twoStarMult * K12.starXP.starter)
    end
    -- Orders (K29), visitors (K35), feeding and breeding XP. gdd orders: K29's week spread over K35's played hours.
    if terms.orders == "gdd" and s.level >= K29.fromKeeper then
      earn("orders", weekGlimmer / weekHours / 60, weekXP / weekHours / 60)
    end
    if s.level >= K.K30.fromKeeper then
      earn("visitors", P.INTERIM.visitorGlimmerPerHour / 60, P.INTERIM.visitorXPPerHour / 60)
    end
    if terms.feedXP == "gdd" then
      earn("feeding", 0, (s.steward and GDD.feedXPPerHourWithSteward or GDD.feedXPPerHour) / 60)
    end
    if terms.breedXP == "gdd" then
      if h > GDD.breedFromHour and r.bought[firstUpgrade] then
        earn("breeding", 0, GDD.breedXPPerSlotHour * (K.K23.withBandedCask + s.nursery) / 60)
      end
    elseif r.bought[firstUpgrade] then
      -- Breeding (K18, K19, K28, section 6.5): each Nursery slot runs its own clutch. A pair (pickPair) spawns into
      -- a free slot (20 XP), unless the aquarium and the Reserve are full ("no pairing": the display always is, as
      -- the Keep rule fills a free slot with the next catch). After K18's 2 played hours, which count only while
      -- neither parent sulks (K3), the clutch hatches one fry into the slot (15 XP) and the other roe of an average
      -- clutch, (2 + 6) / 2 = 4, are restocked (+1 Glimmer, +1 XP each); the parents then rest. The fry grows up
      -- after K19's 2 + 4 hours of care (50 XP) and waits in its slot for Reserve room (leaveNursery). An hour of
      -- care is one the fry spends fed or Peckish (K5). The feeder (policy above) keeps every fish from sulking, so
      -- each played minute counts; with nobody feeding (opts.feed = false), none does.
      for i = #s.nest + 1, K.K23.withBandedCask + s.nursery do s.nest[i] = { phase = "idle" } end
      leaveNursery(t)
      local room = release or r.reserveHeld < K.K24.free + K.K24.step * s.reserveBought
      for _, nest in ipairs(s.nest) do
        if nest.phase == "idle" and room then
          local a, b = pickPair(t)
          if a then
            a.busy, b.busy = true, true
            nest.phase, nest.left, nest.parents = "spawning", K.K18.hours * 60, { a, b }
            r.breeding.spawns = r.breeding.spawns + 1
            r.breeding.firstSpawn = r.breeding.firstSpawn or t
            r.breeding.lastSpawn = t
            earn("breeding", 0, K28.spawn)
          end
        elseif nest.phase == "spawning" and nest.parents[1].mood ~= "sulking" and nest.parents[2].mood ~= "sulking" then
          nest.left = nest.left - 1
          if nest.left == 0 then
            for _, parent in ipairs(nest.parents) do
              parent.busy, parent.restUntil = false, t + K.K18.parentRestHours * 60
            end
            nest.phase, nest.care, nest.parents = "fry", 0, nil
            r.breeding.hatches = r.breeding.hatches + 1
            r.breeding.firstHatch = r.breeding.firstHatch or t
            earn("breeding", 0, K28.hatch)
            local roe = (K.K18.clutchMin + K.K18.clutchMax) / 2 - 1
            earn("restock", roe * K11.restockGlimmer, roe * K28.restock)
          end
        elseif nest.phase == "fry" and opts.feed ~= false then
          nest.care = nest.care + 1
          if nest.care >= (K.K19.juvenileAfterHours + K.K19.adultAfterMoreHours) * 60 then
            nest.phase = "grown"
            r.breeding.grown = r.breeding.grown + 1
            r.breeding.firstGrown = r.breeding.firstGrown or t
            earn("breeding", 0, K28.fryGrowsUp)
          end
        end
      end
    end

    if before then
      local function perHour(source) return (r.income[source] - before[source]) * 60 end
      r.rates[t] = { residents = residents, catches = perHour("catch") + perHour("restock"),
        tank = perHour("tank"), other = perHour("codex") + perHour("orders") + perHour("visitors") }
    end
    levelUp(t)
    buy(t)
    if s.g < r.minGlimmer then r.minGlimmer = s.g end
  end

  -- The end of a session on server `day`: then the player logs out until the next session's server day.
  local function endSession(t, day)
    -- Orders (orders = "k"): K29 with the owner's cadence, claimed as a session ends. Each server day from Keeper 5
    -- adds a daily to a bank of 3; the 3 weekly orders reset every 7 server days. Section 5 does not say how long
    -- an order takes, so the player completes the banked dailies and weeklyPerSession weekly orders (default 1)
    -- in each session: K29's week, 1,030 Glimmer, arrives over its first three sessions.
    local week = floor((day - 1) / 7)
    if week ~= s.week then s.week, s.weeklyLeft = week, K29.weekly.count end
    if terms.orders == "k" and s.level >= K29.fromKeeper then
      local dailies = min(K29.daily.bankDays, s.lastDaily and (day - s.lastDaily) or 1) * K29.daily.count
      s.lastDaily = day
      local weeklies = min(s.weeklyLeft, weeklyPerSession)
      s.weeklyLeft = s.weeklyLeft - weeklies
      r.orders.daily, r.orders.weekly = r.orders.daily + dailies, r.orders.weekly + weeklies
      earn("orders", dailies * K29.daily.glimmer + weeklies * K29.weekly.glimmer,
        dailies * K29.daily.xp + weeklies * K29.weekly.xp)
    end
    leaveNursery(t)
    if terms.rested == "k" then
      local away = 24 * playEvery - hoursPerDay
      s.restedMin = min(K.K31.cap * 60, s.restedMin + away * 60 / K.K31.loggedOutHoursPerRested)
    end
    levelUp(t)
    buy(t)
    if s.g < r.minGlimmer then r.minGlimmer = s.g end
  end

  local t, day, stop = 0, 1, false
  local function finished() return t >= maxTicks or (r.allSinks and s.level >= levelCap) end
  while not stop do
    for i = 1, dayTicks do
      t = t + 1
      tick(t)
      if i == dayTicks then endSession(t, day) end
      if finished() then stop = true break end
    end
    day = day + playEvery
  end
  r.ticks = t
  return r
end

-- What release changes for one player (D55): the run without it, which is the plan, carrying as withRelease the same
-- player on the same K-table and options with it. P.report prints the two as a sensitivity line.
function P.withRelease(K, opts)
  local function play(release) return P.run(K, setmetatable({ release = release }, { __index = opts })) end
  local r = play(false)
  r.withRelease = play(true)
  return r
end

-- The report -------------------------------------------------------------------------------------------------------

local function show(goal, value, asPrinted)
  if value == nil then return "-" end
  if goal.unit == "min" then return ("%d min"):format(value) end
  return asPrinted and ("%." .. goal.decimals .. "f h"):format(value) or ("%.1f h"):format(value)
end

-- The targets a goal's value is held to in run r: K69's, or K113's targets 1 and 6 on K101, where one sets a bound for
-- the goal at r's C; otherwise the GDD's own figure at its printed precision.
-- Each target: its label; ok(value); last, a value past which ok never turns true again; and otherwise, the verdict on
-- a run that stopped short of the goal while the target could still be met (nil: not known).
local function targets(K, goal, r)
  local K69, hours, C = K.K69, K.K35.hoursPerDay, r.C
  local onK101 = r.terms.levels == "k"
  local list = {}
  local function add(label, last, ok, otherwise)
    list[#list + 1] = { label = label, last = last, ok = ok or function(v) return v <= last end, otherwise = otherwise }
  end
  if goal.id == "firstUpgrade" and K69.firstUpgradeMaxMin[C] then
    add(("K69: at most %d min"):format(K69.firstUpgradeMaxMin[C]), K69.firstUpgradeMaxMin[C])
  elseif goal.id == "steward" then
    add(("K69: at most %d min"):format(K69.companionMaxMin), K69.companionMaxMin)
  elseif goal.id == "journeyman" then
    local cap = K69.journeymanMaxDays * hours
    add(("K69: at most %g h (%d days)"):format(cap, K69.journeymanMaxDays), cap)
  elseif goal.id == "allSinks" then
    -- The owner's roughly 1.5-3 months (owner-forks.md#decided-session-length-2026-12-01). A month is 30 days, as
    -- K69 reads it as about 90-180 played h at 2 h a day; the floor flags a finish under 90 h (K69, K115).
    local months = K69.allSinksMonths
    local lo, hi = months[1] * 30 * hours, months[2] * 30 * hours
    add(("K69: %g-%g h (%g-%g months)"):format(lo, hi, months[1], months[2]), hi,
      function(v) return v >= lo and v <= hi end)
  elseif goal.id == "keeper5" and onK101 and K113.keeper5MaxMin[C] then
    add(("K113: at most %d min"):format(K113.keeper5MaxMin[C]), K113.keeper5MaxMin[C])
  elseif goal.id == "levelCap" and onK101 then
    if C >= K113.capDaysC[1] and C <= K113.capDaysC[2] then
      local days = K113.capDays
      local lo, hi = days[1] * hours, days[2] * hours
      add(("K113: %g-%g h (%d-%d days)"):format(lo, hi, days[1], days[2]), hi,
        function(v) return v >= lo and v <= hi end)
    end
    add("K113: not before every one-time sink", math.huge,
      function(v) return r.allSinks ~= nil and v >= r.allSinks / 60 end, r.allSinks and "HIT")
  elseif goal.gdd[C] then
    local published = goal.gdd[C]
    add("GDD's figure: " .. show(goal, published, true), published,
      function(v) return P.agrees(v, published, goal.decimals) end)
  end
  return list
end

-- A target's verdict on a run's value for the goal; nil means that the run stopped before it.
local function verdictOn(target, goal, value, r)
  if value then return target.ok(value) and "HIT" or "MISS" end
  local soonest = goal.unit == "min" and r.ticks + 1 or (r.ticks + 1) / 60
  if soonest > target.last and not target.ok(soonest) then return "MISS (not reached)" end
  return target.otherwise or ("not known, the run stopped at %.2f h"):format(r.ticks / 60)
end

-- K115's guard on a run's one-time finish, in words. The floor is K69's: 90 played hours.
local function finishGuard(K, r)
  local floorHours = K.K69.allSinksHours[1]
  if r.allSinks then
    local hours = r.allSinks / 60
    return ("C = %s %.2f h, %s"):format(r.C, hours, hours < floorHours and "EARLY" or "clear")
  end
  local soonest, stopped = (r.ticks + 1) / 60, r.ticks / 60
  if soonest >= floorHours then return ("C = %s none by %.2f h, clear"):format(r.C, stopped) end
  return ("C = %s not known, the run stopped at %.2f h"):format(r.C, stopped)
end

-- What release moves (D55): the goals whose printed time differs between a run and the same player's with release.
local function releaseLine(r)
  local moved = {}
  for _, goal in ipairs(P.GOALS) do
    local with, without = show(goal, P.measure(goal, r.withRelease)), show(goal, P.measure(goal, r))
    if with ~= without then moved[#moved + 1] = ("%s %s, not %s"):format(goal.label, with, without) end
  end
  return ("C = %s: %s"):format(r.C, #moved > 0 and table.concat(moved, "; ") or "no printed time moves")
end

-- The section 6.4-style table for the given runs (each from P.run), then each figure against the GDD and its
-- targets. Plain ASCII, one line per row, so a golden file diffs cleanly. A run with release is no column of the table,
-- since pacing never assumes a release (consolidation D55): P.withRelease's runs add a sensitivity line instead.
function P.report(K, runs)
  -- K69's real-time targets, and the days and months below, assume K35's planning player: a session of K35's
  -- length every server day. A run on another schedule has no K69 target to be held to.
  for _, r in ipairs(runs) do
    assert(not r.release, "a run with release is not the plan (consolidation D55): use P.withRelease")
    assert(r.hoursPerDay == K.K35.hoursPerDay and r.playEvery == 1, ("C = %s: K69 assumes K35's schedule, %g h " ..
      "every server day; this run played %g h every %d days"):format(r.C, K.K35.hoursPerDay, r.hoursPerDay, r.playEvery))
  end
  local out = {}
  local function line(fmt, ...) out[#out + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
  local first = runs[1]
  for _, r in ipairs(runs) do
    for _, name in ipairs(P.TERMS) do
      assert(r.terms[name] == first.terms[name], "a report is of one model: its runs differ in the term " .. name)
    end
  end
  local model = first.terms[P.TERMS[1]]
  for _, name in ipairs(P.TERMS) do
    if first.terms[name] ~= model then model = "mixed" end
  end
  local described = { k = "each rule on its K-row", gdd = "each rule on the section 6.4 tables' reading",
    mixed = "some rules on their K-row, the rest on the section 6.4 reading" }
  line("Azeroth Aquarium pacing: tools/pacing.lua over AzerothAquarium/Data/Constants.lua (every value provisional).")
  line("Model %s: %s. %g h a day (K35; owner-forks.md#decided-session-length-2026-12-01).", model, described[model],
    first.hoursPerDay)
  if first.terms.levels == "k" then
    line("Levels follow K101, and each new level pays K106's purse. The GDD's own figures level on K27 without purses.")
  else
    line("Levels follow K27 as published, without purses.")
  end
  if first.terms.codex == "k" then
    line("K35's hourly Codex rate is paid only while an unstarred page is in reach (F-21).")
  end
  line("Visitors pay section 6.4's hourly rates until Data/Visitors exists to derive them from K30.")
  line("Not counted: K102's Lunker and skill XP, Feats, the Wayfarer bank (K104), K107's milestone purses, K108's deed slots.")
  line("C is catches per fishing hour. Times are played time; one day is one session.")
  line("")
  local header = ("%-30s"):format("Goal")
  for _, r in ipairs(runs) do header = header .. ("%12s"):format("C = " .. r.C) end
  line(header)
  for _, goal in ipairs(P.GOALS) do
    local row = ("%-30s"):format(goal.label)
    for _, r in ipairs(runs) do row = row .. ("%12s"):format(show(goal, P.measure(goal, r))) end
    line(row)
  end
  local days, months = {}, {}
  for _, r in ipairs(runs) do
    local h = r.allSinks and r.allSinks / 60
    days[#days + 1] = h and ("%.1f"):format(h / r.hoursPerDay) or "-"
    months[#months + 1] = h and ("%.2f"):format(h / r.hoursPerDay / 30) or "-"
  end
  line("Every one-time sink takes %s days of %g h, or %s months of 30 days.", table.concat(days, " / "),
    first.hoursPerDay, table.concat(months, " / "))
  local guards = {}
  for i, r in ipairs(runs) do guards[i] = finishGuard(K, r) end
  line("K115: no one-time finish may come before %g played h. %s.", K.K69.allSinksHours[1], table.concat(guards, "; "))
  line("")
  line("Against the GDD: delta from its section 6.4 figure (gdd.md line); HIT or MISS against %s",
    first.terms.levels == "k" and "K69 or K113's targets 1 and 6" or "K69")
  line("where it sets a bound for the goal, else against the GDD's figure at its printed precision.")
  line("%-28s %-4s %-9s %-14s %-17s %-42s %s", "Goal", "C", "model", "GDD (line)", "delta", "target", "verdict")
  for _, goal in ipairs(P.GOALS) do
    for _, r in ipairs(runs) do
      local value, published = P.measure(goal, r), goal.gdd[r.C]
      local gddText, delta = "-", "-"
      if published then
        gddText = ("%s (%d)"):format(show(goal, published, true), goal.line)
        if value then
          local d = value - published
          delta = goal.unit == "min" and ("%+d min"):format(d) or ("%+.2f h"):format(d)
          delta = delta .. (" (%+.1f%%)"):format(100 * d / published)
        end
      end
      local list = targets(K, goal, r)
      if #list == 0 then list = { { label = "-" } } end
      for i, target in ipairs(list) do
        local verdict = target.ok and verdictOn(target, goal, value, r) or "-"
        if i == 1 then
          line("%-28s %-4d %-9s %-14s %-17s %-42s %s", goal.label, r.C, show(goal, value), gddText, delta,
            target.label, verdict)
        else
          line("%-28s %-4s %-9s %-14s %-17s %-42s %s", "", "", "", "", "", target.label, verdict)
        end
      end
    end
  end
  local moves = {}
  for _, r in ipairs(runs) do
    if r.withRelease then moves[#moves + 1] = releaseLine(r) end
  end
  if #moves > 0 then
    line("")
    line("Sensitivity (D55), not the plan: the same player releases Reserve fish to make room for grown fry.")
    for _, move in ipairs(moves) do line(move) end
  end
  return table.concat(out, "\n") .. "\n"
end

-- From the section 6.4 model to model k, switching one term to its K-row at a time (P.TERMS order, which respects
-- the terms' dependencies): step 1 is model gdd, the last is model k, and each step names the term it switched.
function P.attribution(K, C, maxHours)
  local terms = {}
  for _, name in ipairs(P.TERMS) do terms[name] = "gdd" end
  local steps = { { term = nil, run = P.run(K, { C = C, model = "gdd", maxHours = maxHours }) } }
  for _, name in ipairs(P.TERMS) do
    terms[name] = "k"
    local now = {}
    for _, n in ipairs(P.TERMS) do now[n] = terms[n] end
    steps[#steps + 1] = { term = name, run = P.run(K, { C = C, model = "gdd", terms = now, maxHours = maxHours }) }
  end
  return steps
end

local function attributionReport(K, Cs)
  local out = { "Each step switches one more term from the section 6.4 reading to its K-row (minutes, then hours)." }
  local short = { firstUpgrade = "upgrade", keeper5 = "K5", steward = "steward", journeyman = "K10", keeper15 = "K15",
    saltreach = "Salt", expert = "K20", artisan = "K30", tidalCourt = "Tidal", allSinks = "sinks", master = "K40",
    levelCap = "K50" }
  for _, C in ipairs(Cs) do
    out[#out + 1] = ""
    local head = ("C = %-12d"):format(C)
    for _, goal in ipairs(P.GOALS) do head = head .. ("%8s"):format(short[goal.id]) end
    out[#out + 1] = head
    for _, step in ipairs(P.attribution(K, C)) do
      local row = ("%-16s"):format(step.term and ("+ " .. step.term) or "6.4 model")
      for _, goal in ipairs(P.GOALS) do
        local v = P.measure(goal, step.run)
        row = row .. ("%8s"):format(v == nil and "-" or goal.unit == "min" and ("%d"):format(v) or ("%.1f"):format(v))
      end
      out[#out + 1] = row
    end
  end
  return table.concat(out, "\n") .. "\n"
end

-- Living Barrel (R1) -----------------------------------------------------------------------------------------------

P.THREE_SPECIES = { required = P.TUNABLE.threeSpecies }

-- The addon and the page to fish. A page of the caller's own takes the place of Elwynn's in a copy of the addon that no other
-- run sees, so home waters, stars and rewards follow it as they follow Data/Pages.lua in the game.
local shipped
local function waters(page)
  if type(page) == "table" then
    local ns = loadAddon()
    ns.Pages.byID.elwynn.required = page.required
    return ns, ns.Pages.byID.elwynn
  end
  shipped = shipped or loadAddon()
  return shipped, assert(shipped.Pages.byID[page], "no page " .. page .. " in Data/Pages.lua")
end

local EPIC = 4 -- its place in K14's tiers

-- P.run above models the rules; P.living plays them: Sim/Game.lua itself, one second at a time, by its public calls
-- alone (docs/design/gdd.md:403, :789). One player, who never stops fishing. opts:
--   C        catches per fishing hour, every one a fish (required). They come 3600 / C seconds apart. He casts at the start and
--            right after each catch
--   hours    played hours to stop at (required)
--   enough   function(r) -> true to stop sooner, asked once a minute
--   seed     the player (default 1): the same seed plays the same game
--   page     where he fishes: an id of Data/Pages.lua (default "elwynn"), or a page of the caller's own, { required =
--            species }. TUNABLE, no document says it: he catches only the fish its star asks for, each as often as the others
--   sweepEvery       seconds between two sweeps of the floor (default 60, P.run's minute; false: never). He clicks no mote in
--                    flight, as in P.run
--   feedWhenHungry   true (default): Feed all in the second a fish turns hungry. false: nobody feeds
--   buy              true (default): the next frame as soon as it can be bought. false: nobody buys
-- The record it returns has times in played seconds and nil for what never happened. frame, keeper and star hold when each
-- was reached; keeperCatch, sheenCatch and reserveFullCatch at which live catch; firstEpic, the first fish of that quality or
-- better; caught, by species, how many and when first; fed, how many fish ate; swept, the Glimmer of the sweeps; residents,
-- the fish in the tank and the Reserve.
function P.living(opts)
  local C, seed = assert(opts.C, "opts.C (catches per fishing hour) is required"), opts.seed or 1
  local seconds = floor(assert(opts.hours, "opts.hours (played hours to stop at) is required") * 3600 + 0.5)
  local sweepEvery = opts.sweepEvery
  if sweepEvery == nil then sweepEvery = 60 end
  local ns, page = waters(opts.page or "elwynn")
  ns.KeeperPath.shipped = 1 -- This private copy always plays Living Barrel.
  local game, bite = ns.Game.new(ns.Game.newState()), ns.Rolls.newStream(ns.Rolls.seedFrom("pacing", seed))
  local r = { C = C, seed = seed, species = #page.required, seconds = 0, catches = 0, residents = 0, kept = 0, restocked = 0,
    fed = 0, swept = 0, caught = {}, frame = {}, keeper = {}, keeperCatch = {}, star = {} }

  local function noteLevels(t, levels)
    for _, gained in ipairs(levels) do
      r.keeper[gained.level], r.keeperCatch[gained.level] = t, game:View().live
    end
  end
  local function noteCatch(t, caught)
    local species = r.caught[caught.item] or { n = 0, first = t }
    r.caught[caught.item], species.n = species, species.n + 1
    if caught.id then r.kept = r.kept + 1 end
    if caught.action == "restock" then r.restocked = r.restocked + 1 end
    if caught.sheen then r.sheenCatch = r.sheenCatch or caught.n end
    if caught.q >= EPIC then r.firstEpic = r.firstEpic or t end
    if caught.page then
      for star = caught.page.from + 1, caught.page.to do r.star[star] = t end
    end
    if caught.action == "reserve" and not r.reserveFullCatch then
      local reserve = game:View().reserve
      if #reserve.rows >= reserve.slots then r.reserveFullCatch = caught.n end
    end
    noteLevels(t, caught.levels)
  end

  local function count()
    local view = game:View()
    r.catches, r.residents = view.live, #view.display + #view.reserve.rows
  end

  game:Cast()
  for t = 1, seconds do
    r.seconds = t
    if game:Tick(1).reminder then
      r.firstPeckish = r.firstPeckish or t
      if opts.feedWhenHungry ~= false then
        local fed, _, levels = game:FeedAll()
        r.fed = r.fed + fed
        noteLevels(t, levels)
      end
    end
    for _ = 1, floor(C * t / 3600) - floor(C * (t - 1) / 3600) do
      local item = page.required[floor(bite() * #page.required) + 1]
      noteCatch(t, game:Catch({ itemID = item, qty = 1, kind = "fish", map = page.maps[1], ts = P.TUNABLE.livingStart + t,
        slot = 1, character = "Seed" .. seed })[1])
      game:Cast()
    end
    if sweepEvery and t % sweepEvery == 0 then r.swept = r.swept + game:Sweep() end
    if opts.buy ~= false and game:Buy() then r.frame[game:View().chamber.level] = t end
    if t == 30 * 60 then
      local view = game:View()
      r.at30 = { glimmer = view.glimmer, level = view.keeper.level }
    end
    if t % 60 == 0 and opts.enough then
      count()
      if opts.enough(r) then break end
    end
  end
  count()
  return r
end

-- What the table shows of a run. at gives seconds for the units "min" and "h".
P.LIVING_ROWS = {
  { label = "Banded Cask", unit = "min", at = function(r) return r.frame[2] end },
  { label = "Keeper 2", unit = "min", at = keeperAt(2) },
  { label = "Keeper 3", unit = "min", at = keeperAt(3) },
  { label = "Keeper 4", unit = "min", at = keeperAt(4) },
  { label = "Keeper 5", unit = "min", at = keeperAt(5) },
  { label = "Keeper 10", unit = "h", at = keeperAt(10) },
  { label = "First sheen", unit = "catch", at = function(r) return r.sheenCatch end },
  { label = "First Epic", unit = "h", at = function(r) return r.firstEpic end },
  { label = "Second star of the page", unit = "min", at = function(r) return r.star[2] end },
  { label = "First Peckish fish", unit = "min", at = function(r) return r.firstPeckish end },
  { label = "Reserve full", unit = "catch", at = function(r) return r.reserveFullCatch end },
  { label = "Glimmer in hand at 30 min", unit = "", at = function(r) return r.at30 and r.at30.glimmer end },
  { label = "Keeper level at 30 min", unit = "", at = function(r) return r.at30 and r.at30.level end },
}

-- R1's targets. most: the limit in the row's unit, or one for each C that has one. onAverage: K69 states an expected value.
local function livingTargets(K)
  return {
    { label = "Banded Cask", source = "K69", unit = "min", at = function(r) return r.frame[2] end,
      most = K.K69.firstUpgradeMaxMin },
    { label = "First sheen", source = "K15", unit = "catch", at = function(r) return r.sheenCatch end,
      most = K.K15.newAccountSheenBy },
    { label = "First Epic", source = "K69", unit = "h", at = function(r) return r.firstEpic end,
      most = K.K69.firstEpicMaxHours, onAverage = true },
    { label = "Keeper 2", source = "K113", unit = "catch", at = function(r) return r.keeperCatch[2] end, most = 1 },
    { label = "Keeper 5", source = "K113", unit = "min", at = keeperAt(5), most = K113.keeper5MaxMin },
    { label = "Keeper " .. 1 + K113.firstSessionLevels, source = "K113", unit = "min",
      at = keeperAt(1 + K113.firstSessionLevels), most = K.K35.hoursPerDay * 60 },
    { label = "Keeper 10", source = "K69", unit = "h", at = keeperAt(10), most = K.K69.journeymanMaxDays * K.K35.hoursPerDay },
  }
end

local SECONDS = { min = 60, h = 3600 }

local function showLiving(unit, value)
  if value == nil or value == math.huge then return "-" end
  if SECONDS[unit] then return ("%.1f %s"):format(value / SECONDS[unit], unit) end
  return (unit == "" and "" or unit .. " ") .. ("%g"):format(value)
end

-- The values of every seed, ascending; math.huge for a seed that never got there.
local function spread(at, runs)
  local values = {}
  for i, r in ipairs(runs) do values[i] = at(r) or math.huge end
  table.sort(values)
  return values
end

local function median(values)
  local half = #values / 2
  return half % 1 == 0 and (values[half] + values[half + 1]) / 2 or values[half + 0.5]
end

-- One run in one line, exactly: times are seconds.
function P.livingLine(r)
  local parts = {}
  for i, row in ipairs(P.LIVING_ROWS) do parts[i] = row.label .. " " .. tostring(row.at(r) or "-") end
  return ("Seed %d at C = %g, %d species, %d s: %d catches, %d kept, %d put back, %d residents, %d meals, "
    .. "%d Glimmer swept; %s."):format(r.seed, r.C, r.species, r.seconds, r.catches, r.kept, r.restocked, r.residents,
    r.fed, r.swept, table.concat(parts, "; "))
end

-- The table for columns = { { C, species, runs = one P.living record a seed }, ... }, then every target against them. sample:
-- the one run that the test suite plays again.
function P.livingReport(K, columns, sample)
  local out = {}
  local function line(fmt, ...) out[#out + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
  local function cells(label, cell)
    local text = ("%-28s"):format(label)
    for _, column in ipairs(columns) do text = text .. ("%12s"):format(cell(column)) end
    line(text)
  end
  line("Living Barrel (R1) pacing: tools/pacing.lua --r1 plays AzerothAquarium/Sim/Game.lua itself, second by second.")
  line("The player never stops fishing, and every catch is a fish. He sweeps the floor every minute, feeds a fish in the")
  line("second it turns hungry and buys each frame as soon as he can. He clicks no mote in flight, and moves and releases no fish.")
  line("Baseline with no Fishing skill gains or Reserve purchases. The first 20 live fish each earn 10 extra XP.")
  line("Each figure is the median of %d seeds, or a dash where half of them or more never got there.", #columns[1].runs)
  line("C is catches per fishing hour. Times are played time.")
  line("")
  cells("", function(column) return "C = " .. column.C end)
  cells("Species on the page", function(column) return tostring(column.species) end)
  for _, row in ipairs(P.LIVING_ROWS) do
    cells(row.label, function(column) return showLiving(row.unit, median(spread(row.at, column.runs))) end)
  end
  line("")
  line("Targets. HIT: every seed meets it, or their average where the target says so. The Keeper targets were set on a model")
  line("that also counts further pages, orders, breeding, visitors, skill points and Feats (keepers-path.md:78). This baseline")
  line("includes none of these.")
  local columnsOfTarget = "%-43s %-5s %-9s %-12s %-12s %-12s %-17s %s"
  line(columnsOfTarget, "Target", "C", "species", "median", "average", "slowest", "in time", "verdict")
  for _, target in ipairs(livingTargets(K)) do
    for _, column in ipairs(columns) do
      local most = type(target.most) == "table" and target.most[column.C] or type(target.most) == "number" and target.most
      if most then
        local values, met, sum = spread(target.at, column.runs), 0, 0
        local limit = most * (SECONDS[target.unit] or 1)
        for _, value in ipairs(values) do
          sum = sum + value
          if value <= limit then met = met + 1 end
        end
        local average, hit = sum / #values, met == #values
        if target.onAverage then hit = average <= limit end
        local time = SECONDS[target.unit] and target.unit
        line(columnsOfTarget, ("%s: %s %g%s%s (%s)"):format(target.label, time and "within" or "by " .. target.unit, most,
          time and " " .. time or "", target.onAverage and " on average" or "", target.source), column.C, column.species,
          showLiving(target.unit, median(values)), showLiving(target.unit, average), showLiving(target.unit, values[#values]),
          ("%d of %d seeds"):format(met, #values), hit and "HIT" or "MISS")
      end
    end
  end
  line("")
  line("One seed, which the test suite plays again (tests/test_pacing.lua). Times in seconds.")
  line(P.livingLine(sample))
  return table.concat(out, "\n") .. "\n"
end

-- What differs between two texts, line by line. Empty when nothing does.
function P.differences(old, new)
  local function split(text)
    local lines = {}
    for one in text:gmatch("[^\n]*\n?") do
      if one ~= "" then lines[#lines + 1] = (one:gsub("\n$", "")) end
    end
    return lines
  end
  local before, after, out = split(old), split(new), {}
  for i = 1, math.max(#before, #after) do
    if before[i] ~= after[i] then
      out[#out + 1] = "line " .. i
      out[#out + 1] = "- " .. (before[i] or "(none)")
      out[#out + 1] = "+ " .. (after[i] or "(none)")
    end
  end
  if #out == 0 and old ~= new then out[1] = "the last line break" end
  return out
end

-- The whole table: the seeds at each C on Elwynn, and at the owner's C = 40 on a page of three species.
local function livingTable(K)
  local function reached(r)
    for _, row in ipairs(P.LIVING_ROWS) do
      if row.at(r) == nil then return false end
    end
    return true
  end
  local columns = { { C = 30 }, { C = 40 }, { C = 80 }, { C = 120 }, { C = 40, page = P.THREE_SPECIES } }
  for _, column in ipairs(columns) do
    column.runs = {}
    for seed = 1, P.TUNABLE.livingSeeds do
      column.runs[seed] = P.living({ C = column.C, page = column.page, seed = seed, hours = P.TUNABLE.livingMaxHours,
        enough = reached })
    end
    column.species = column.runs[1].species
  end
  return P.livingReport(K, columns, P.living({ C = 40, hours = 40 / 60, seed = 1 }))
end

local USAGE = "usage: tools/pacing.lua [--golden] [--gdd] [--attribution], or --r1 [--golden | --check]"
local LIVING_GOLDEN = "fixtures/pacing/r1.txt"

-- --r1 prints Living Barrel's table, which takes 5 to 10 minutes. --golden prints the same: the golden copy holds all of
-- it. --check compares it with that copy, and exits 1 when they differ.
local function livingMain(K, mode, more)
  if more or mode and mode ~= "--golden" and mode ~= "--check" then error(USAGE) end
  if mode ~= "--check" then
    io.write(livingTable(K))
    return
  end
  local f = assert(io.open(LIVING_GOLDEN, "r"))
  local golden = f:read("*a")
  f:close()
  local different = P.differences(golden, livingTable(K))
  if #different == 0 then
    io.write(LIVING_GOLDEN, " is up to date\n")
    return
  end
  io.write(LIVING_GOLDEN, " differs from this run (- the copy, + the run):\n", table.concat(different, "\n"), "\n")
  os.exit(1)
end

-- The command line (only when run as a script: under dofile, arg[0] names the caller).
local function main(args)
  local K = P.constants()
  local Cs, model, attribute = { 30, 40, 80, 120 }, "k", false
  local golden = false -- the golden file keeps release's line at the owner's C = 40 only, so that the test suite stays quick
  if args[1] == "--r1" then return livingMain(K, args[2], args[3]) end
  for _, a in ipairs(args) do
    if a == "--golden" then Cs, golden = { 40, 80, 120 }, true
    elseif a == "--gdd" then model = "gdd"
    elseif a == "--attribution" then attribute = true
    else error(USAGE) end
  end
  if attribute then
    io.write(attributionReport(K, Cs))
    return
  end
  local runs = {}
  for i, C in ipairs(Cs) do
    -- section 6.4's flat breeding asks for no Reserve room, so release says nothing there
    local play = model == "k" and (C == 40 or not golden) and P.withRelease or P.run
    runs[i] = play(K, { C = C, model = model })
  end
  io.write(P.report(K, runs))
end

local script = arg and type(arg[0]) == "string" and arg[0]
if script and (script:match("^tools[/\\]pacing%.lua$") or script:match("[/\\]tools[/\\]pacing%.lua$")) then main(arg) end

return P
