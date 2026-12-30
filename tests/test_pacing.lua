-- tools/pacing.lua: the pacing simulator over Data/Constants.lua (docs/design/brief.md#decided-gdd-plan-2026-12-01).
-- Evidence tier: stub-verified. The simulator is pure Lua over the K-table; it measures the design's arithmetic,
-- not the client. Nothing here is client-verified.
--
-- Seams (fixed by the slice briefs): P.constants() (ns.K, ns.Decided and ns.KP through the addon loader), P.run (one
-- simulated player), P.sinks (the one-time sinks in their order) and P.report (the printed table, also the golden file).
-- For Living Barrel: P.living (one seed on the real Sim/Game.lua), P.livingLine (that run in one line), P.livingReport (the
-- table of many seeds) and P.differences (what --r1 --check says).
local T = ...
local P = dofile("tools/pacing.lua")
local K, Decided, KP = P.constants()

-- A full run costs tens of milliseconds, so each configuration runs once and its assertions share it.
local cache = {}
local function run(C, model, maxHours)
  local key = C .. "/" .. model .. "/" .. tostring(maxHours)
  if not cache[key] then cache[key] = P.run(K, { C = C, model = model, maxHours = maxHours }) end
  return cache[key]
end

T.describe("the section 6.4 model (every term on the GDD's own reading)", function()
  T.it("buys the first upgrade at the published minutes (gdd.md:379)", function()
    T.eq(run(30, "gdd", 2).bought["Brookwater 2"], 22, "C = 30")
    T.eq(run(40, "gdd").bought["Brookwater 2"], 20, "C = 40")
    T.eq(run(80, "gdd").bought["Brookwater 2"], 14, "C = 80")
    T.eq(run(120, "gdd").bought["Brookwater 2"], 11, "C = 120")
  end)

  T.it("reaches Journeyman at 4.2 / 2.8 / 2.1 h and buys every sink at 122 / 102 / 92 h (gdd.md:382, :391)", function()
    local function hours(t) return t / 60 end
    T.near(hours(run(40, "gdd").keeper[10]), 4.2, 0.05, "Journeyman, C = 40")
    T.near(hours(run(80, "gdd").keeper[10]), 2.8, 0.05, "Journeyman, C = 80")
    T.near(hours(run(120, "gdd").keeper[10]), 2.1, 0.05, "Journeyman, C = 120")
    T.near(hours(run(40, "gdd").allSinks), 122, 0.5, "every sink, C = 40")
    T.near(hours(run(80, "gdd").allSinks), 102, 0.5, "every sink, C = 80")
    T.near(hours(run(120, "gdd").allSinks), 92, 0.5, "every sink, C = 120")
  end)

  -- One cell is a rounding slip in the GDD: its own model gives 250.5 h for the level cap at C = 40 (the throwaway
  -- calculation, quoted in the slice report), and gdd.md:393 prints 250. That cell is held to 250.5 at 0.1 h.
  local ROUNDED_DOWN = { levelCap = { [40] = { value = 250.5, decimals = 1 } } }

  T.it("reproduces every figure the GDD publishes, at its printed precision", function()
    local checked = 0
    for _, goal in ipairs(P.GOALS) do
      for _, C in ipairs({ 30, 40, 80, 120 }) do
        local published, decimals = goal.gdd[C], goal.decimals
        local slip = ROUNDED_DOWN[goal.id] and ROUNDED_DOWN[goal.id][C]
        if slip then published, decimals = slip.value, slip.decimals end
        if published then
          local got = P.measure(goal, run(C, "gdd", C == 30 and 2 or nil))
          T.truthy(got and P.agrees(got, published, decimals),
            ("%s at C = %d: published %s, model %s"):format(goal.id, C, published, tostring(got)))
          checked = checked + 1
        end
      end
    end
    -- 37: the consolidated GDD no longer prints the steward's 56 min at C = 30 (gdd.md:325 leaves it to this tool).
    T.eq(checked, 37, "published cells")
  end)

  -- "Where the Glimmer comes from" (gdd.md:353-362): Glimmer per played hour at six points. Six of its cells sit
  -- exactly on a band edge and take the higher band (gdd.md:364), which this table alone makes visible.
  local WHERE = { -- hours; then for C = 40 / 80 / 120: residents, catches, tank, "Codex, orders, visitors", share %
    { 0.5, { 6, 6, 6 }, { 160, 320, 480 }, { 331, 331, 331 }, { 50, 124, 124 }, { 61, 43, 35 } },
    { 3, { 8, 8, 8 }, { 160, 320, 480 }, { 454, 681, 681 }, { 154, 154, 154 }, { 59, 59, 52 } },
    { 10, { 8, 10, 10 }, { 200, 400, 600 }, { 669, 1302, 1302 }, { 154, 154, 154 }, { 65, 70, 63 } },
    { 30, { 18, 18, 20 }, { 200, 480, 720 }, { 2876, 4108, 4564 }, { 134, 134, 134 }, { 90, 87, 84 } },
    { 60, { 20, 26, 32 }, { 240, 560, 840 }, { 5638, 7329, 11727 }, { 134, 134, 134 }, { 94, 91, 92 } },
    { 120, { 46, 48, 48 }, { 280, 560, 840 }, { 12967, 17590, 17590 }, { 119, 119, 119 }, { 97, 96, 95 } },
  }

  T.it("reproduces where the Glimmer comes from, at whole Glimmer and whole percent (gdd.md:357-362)", function()
    local hours = {}
    for i, row in ipairs(WHERE) do hours[i] = row[1] end
    for i, C in ipairs({ 40, 80, 120 }) do
      local r = P.run(K, { C = C, model = "gdd", maxHours = 120, checkpoints = hours })
      for _, row in ipairs(WHERE) do
        local at = r.rates[row[1] * 60]
        local where = ("C = %d at %s h: "):format(C, row[1])
        T.eq(at.residents, row[2][i], where .. "residents")
        T.near(at.catches, row[3][i], 0.5, where .. "catches")
        T.near(at.tank, row[4][i], 0.5, where .. "tank")
        T.near(at.other, row[5][i], 0.5, where .. "Codex, orders, visitors")
        T.near(100 * at.tank / (at.tank + at.catches + at.other), row[6][i], 0.5, where .. "tank share")
      end
    end
  end)
end)

-- A deep copy of the K-table, for the tests that retune it.
local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end

-- The measurement itself: model k (every term on its K-row), the default.
-- KRUNS[40] carries the same player with release (D55's sensitivity).
local KRUNS = { [40] = P.withRelease(K, { C = 40 }), [80] = P.run(K, { C = 80 }), [120] = P.run(K, { C = 120 }) }

-- P.INTERIM: readings that no K-row states as a value the tool can use (docs/design/consolidation.md section 6.7).
T.describe("readings no K-row states", function()
  -- K27 now points to K101 (gdd.md:206), but section 6.4's levels are "on K27, as published" (gdd.md:373), so its model
  -- keeps the formula. The published row's totals (gdd.md at 2568ef7, line 166) are an independent check on its
  -- transcription (keepers-path.md:58).
  T.it("section 6.4 levels on K27 as published: 25 + 12 L^1.5, giving its published cumulative XP", function()
    local c, sum, got = P.INTERIM.levels, 0, {}
    for level = 1, 49 do
      sum = sum + c.base + c.coeff * level ^ c.power
      got[level + 1] = math.floor(sum + 0.5)
    end
    T.eq(got[10] .. " " .. got[20] .. " " .. got[30] .. " " .. got[40] .. " " .. got[50],
      "1558 8531 23409 48039 83967", "L10 L20 L30 L40 L50")
  end)

  -- K35 no longer states visitor gifts (gdd.md:214: "as tools/pacing.lua is to derive them from K30"). Section 6.4
  -- still prints 30 for visitor gifts from Keeper 8 (gdd.md:364), so both models keep it, from K30's Keeper 8.
  T.it("pays visitors section 6.4's 30 Glimmer and 10 XP a played hour from K30's Keeper 8", function()
    T.eq(P.INTERIM.visitorGlimmerPerHour, 30, "Glimmer")
    T.eq(P.INTERIM.visitorXPPerHour, 10, "XP")
    local r = P.run(K, { C = 120, maxHours = 10 })
    local from = r.keeper[K.K30.fromKeeper]
    T.truthy(from, "Keeper 8 by 10:00")
    T.near(r.income.visitors, 30 * (600 - from) / 60, 1e-6, "Glimmer from Keeper 8 on")
  end)
end)

-- Levels (levels = "k"): K101's curve and K106's purses (docs/design/keepers-path.md section 6).
T.describe("levels on K101", function()
  T.it("takes both blocks from the addon: ns.K, the owner's decisions, and the keepers-path block", function()
    T.truthy(Decided.sessionLength, "ns.Decided stays second")
    T.eq(KP.need(1), 65, "K101: level 1 to 2 costs 65 (keepers-path.md, section 2)")
  end)

  -- keepers-path.md:314 (K101): "Cumulative: L5 455, L10 2,115, L15 5,499 ... L50 105,879".
  T.it("asks K101's published total XP for levels 5, 10, 15 and 50", function()
    for C, r in pairs(KRUNS) do
      T.eq(("%s %s %s %s"):format(r.levelXP[5], r.levelXP[10], r.levelXP[15], r.levelXP[50]), "455 2115 5499 105879",
        "C = " .. C)
    end
  end)

  T.it("reaches a level in the first minute whose XP, over every source, makes K101's total", function()
    local function earned(minutes)
      local sum = 0
      for _, xp in pairs(P.run(K, { C = 40, maxHours = (minutes - 0.5) / 60 }).xp) do sum = sum + xp end
      return sum
    end
    for level, total in pairs({ [5] = 455, [10] = 2115, [15] = 5499 }) do
      local at = KRUNS[40].keeper[level]
      T.truthy(earned(at) >= total, ("level %d at minute %d: %.1f XP"):format(level, at, earned(at)))
      T.truthy(earned(at - 1) < total, ("a minute before level %d: %.1f XP"):format(level, earned(at - 1)))
    end
  end)

  -- Codex review, pass 1: rounding in the running sum held a level back. At C = 85 the sources make exactly 5,499 XP at
  -- minute 597: 2,873 + 841 + 768 + 760 + 140 + 77 + 40.
  T.it("reaches a level in the minute whose XP makes its total exactly", function()
    local r = P.run(K, { C = 85, maxHours = 596.5 / 60 })
    local sum = 0
    for _, xp in pairs(r.xp) do sum = sum + xp end
    T.near(sum, 5499, 1e-6, "XP by minute 597")
    T.eq(r.keeper[15], 597, "level 15")
  end)

  -- K106 (keepers-path.md:319): each new level pays 10 x that level, so 20 + 30 + ... + 100 = 540 to level 10 and
  -- 12,740 in all (keepers-path.md:158). Section 6.4 pays none.
  T.it("pays K106's purse on each new level: 540 Glimmer to level 10, 12,740 to the cap, none on section 6.4", function()
    local journeyman = KRUNS[40].keeper[10]
    T.eq(P.run(K, { C = 40, maxHours = (journeyman - 0.5) / 60 }).income.purses, 540, "to level 10")
    for C, r in pairs(KRUNS) do T.eq(r.income.purses, 12740, "to the cap, C = " .. C) end
    T.eq(run(40, "gdd").income.purses, 0, "section 6.4")
  end)

  -- milestone-readiness.md:47: catch 1 pays 8 + 50 + 25 and level 2's purse of 20, so 103. At C = 60 it lands in minute
  -- 1, when the tank has made under 1 Glimmer more: a Cask at 100 needs the purse.
  T.it("lets the player spend a purse in the minute its level comes", function()
    local retuned = copy(K)
    retuned.K26.chambers[1].cost[2] = 100
    local r = P.run(retuned, { C = 60, maxHours = 1 / 60 })
    T.eq(r.keeper[2], 1, "level 2")
    T.eq(r.bought["Brookwater 2"], 1, "the Cask, in the same minute")
  end)
end)

-- Codex (codex = "k"): K35's hourly rate is the pages to come, and only an unstarred page in reach can pay it
-- (consolidation.md D56: beside the starter page's own one-offs it "double counts").
T.describe("K35's hourly Codex rate", function()
  -- Codex Glimmer and XP by the end of a played minute, at C = 40.
  local function codexBy(minute, extra)
    local opts = { C = 40, maxHours = (minute - 0.5) / 60 }
    for k, v in pairs(extra or {}) do opts[k] = v end
    local r = P.run(K, opts)
    return r.income.codex, r.xp.codex
  end

  -- Catch 1 comes at 0:02 and stars the one-species starter page, whose one-offs are K12's 50 + 25 + 50 Glimmer and
  -- 40 + 40 + 80 XP. Until then that page is itself unstarred: one minute of the rate.
  T.it("is 0 while no unstarred page is in reach: after the starter page's star, only its one-offs are paid", function()
    local glimmer, xp = codexBy(240)
    T.near(glimmer, 125 + 50 / 60, 1e-9, "Glimmer by 4:00")
    T.near(xp, 160 + 80 / 60, 1e-9, "XP by 4:00")
  end)

  T.it("is unchanged while one is in reach: 50 / 30 / 15 Glimmer and 80 / 50 / 25 XP a played hour (K35)", function()
    local always = { model = "gdd", terms = { codex = "k" }, pageInReach = function() return true end }
    for _, hour in ipairs({ { 2, 50, 80 }, { 21, 30, 50 }, { 101, 15, 25 } }) do
      local g0, x0 = codexBy(60 * (hour[1] - 1), always)
      local g1, x1 = codexBy(60 * hour[1], always)
      T.near(g1 - g0, hour[2], 1e-6, "Glimmer in hour " .. hour[1])
      T.near(x1 - x0, hour[3], 1e-6, "XP in hour " .. hour[1])
    end
  end)

  -- The reading of "in reach": from the account catch at which K35's average resident passes species tier I, 200, since
  -- no starter page has a fish above tier I. At C = 40 that is catch 200, at 5:00.
  T.it("comes back with K35's 200th account catch, when the player fishes past the starter pages", function()
    T.eq((codexBy(299)), (codexBy(240)), "nothing more by 4:59")
    T.near(codexBy(300) - codexBy(299), 50 / 60, 1e-9, "5:00, catch 200")
    T.near(codexBy(360) - codexBy(300), 50, 1e-9, "hour 6")
    -- Codex review, pass 3: a caller's own rule may also refuse a page.
    local never = { pageInReach = function() return false end }
    local g0, x0 = codexBy(240)
    local g1, x1 = codexBy(360, never)
    T.eq(g1, g0, "no page ever again: Glimmer by 6:00")
    T.eq(x1, x0, "no page ever again: XP by 6:00")
  end)
end)

T.describe("invariants of the K-row model", function()
  T.it("Glimmer never goes negative, and every purchase was affordable", function()
    for C, r in pairs(KRUNS) do
      T.truthy(r.minGlimmer >= 0, "C = " .. C .. ": lowest balance " .. r.minGlimmer)
      for _, p in ipairs(r.purchases) do
        T.truthy(p.before >= p.cost and p.after >= 0, ("C = %d: %s at %d"):format(C, p.key, p.tick))
      end
    end
  end)

  -- In order: at each purchase, no other sink that was open then (its Keeper gate passed, its previous level owned)
  -- was cheaper, or as cheap and earlier in the canonical order; and each sink is bought once.
  T.it("buys every one-time sink once, cheapest open sink first (K35)", function()
    local sinks = P.sinks(K, "k")
    for C, r in pairs(KRUNS) do
      T.truthy(r.allSinks, "C = " .. C .. ": every sink bought")
      T.eq(#r.purchases, #sinks, "C = " .. C .. ": purchases")
      local owned = {}
      for _, p in ipairs(r.purchases) do
        local mine
        for _, sink in ipairs(sinks) do
          if sink.key == p.key then mine = sink end
        end
        T.truthy(mine and not owned[p.key], ("C = %d: %s bought once"):format(C, p.key))
        T.truthy(mine.keeper <= p.keeper and (not mine.requires or owned[mine.requires]),
          "C = " .. C .. ": " .. p.key .. " was open")
        for _, other in ipairs(sinks) do
          local open = not owned[other.key] and other.key ~= p.key and other.keeper <= p.keeper
            and (not other.requires or owned[other.requires])
          if open then
            T.truthy(other.cost > mine.cost or (other.cost == mine.cost and other.order > mine.order),
              ("C = %d: %s at %d before the cheaper %s"):format(C, p.key, p.tick, other.key))
          end
        end
        owned[p.key] = true
      end
    end
  end)

  T.it("buys a chamber's levels in order even if a retune prices a later level lower", function()
    local retuned = copy(K)
    retuned.K26.chambers[2].cost = { 8400, 7000, 28000, 42000 } -- Saltreach level 2 now costs less than level 1
    local r = P.run(retuned, { C = 120, maxHours = 30 })
    T.truthy(r.bought["Saltreach 1"] and r.bought["Saltreach 2"], "both bought")
    T.truthy(r.bought["Saltreach 1"] <= r.bought["Saltreach 2"], "level 1 first")
  end)

  T.it("nothing is shed while sulking, neglected or not", function()
    for C, r in pairs(KRUNS) do T.eq(r.production.sulking, 0, "C = " .. C) end
    local neglected = P.run(K, { C = 40, maxHours = 6, feed = false })
    T.truthy(neglected.residentMinutes.sulking > 0, "the neglected tank sulked")
    T.eq(neglected.production.sulking, 0, "and shed nothing while it did")
  end)

  T.it("seasonal fish produce nothing (the owner's ground rules; K6)", function()
    local r = P.run(K, { C = 40, maxHours = 10, catchKind = function(n) return n % 3 == 0 and "seasonal" or "fish" end })
    T.truthy(r.residentMinutes.seasonal > 0, "seasonal fish lived in the tank")
    T.eq(r.production.seasonal, 0, "and shed nothing")
    T.truthy(r.production.content > 0, "while the others did")
  end)

  -- Codex review, pass 1: seasonal catches earned the starter page's one-offs.
  T.it("seasonal catches earn no Codex reward (K12): only K35's hourly Codex rate remains", function()
    local r = P.run(K, { C = 40, maxHours = 0.1, catchKind = function() return "seasonal" end })
    T.near(r.income.codex, 50 * 0.1, 1e-9, "Glimmer: 50 a played hour for 6 minutes")
    T.near(r.xp.codex, 80 * 0.1, 1e-9, "XP: 80 a played hour for 6 minutes")
  end)

  -- Codex review, pass 2: grown fry left the Nursery with no Reserve room, so breeding ran on past a full Reserve.
  -- Section 6.5: a grown fry needs a slot; it waits in the Nursery, and a waiting fry blocks further spawning.
  -- Pacing never assumes a release (consolidation D55), so keeping every fish is the default.
  T.it("a grown fry needs Reserve room: a full Reserve stops breeding, unless the player releases", function()
    local kept = KRUNS[40]
    T.eq(kept.released, 0, "nothing released")
    -- every Reserve upgrade is bought, so it fills to 10 + 5 x 10 = 60; then a grown fry waits in each of the 4
    -- Nursery slots (1 + 3 bought) and no slot is free to spawn into
    T.eq(kept.reserveHeld, 60, "the Reserve fills to K24's 60")
    -- Codex review, pass 3: clutches still started after that. Section 6.5: "A full aquarium plus a full Reserve
    -- means no pairing" (the display is always full here: the Keep rule fills a free slot with the next catch).
    T.truthy(kept.reserveFullAt and kept.breeding.lastSpawn < kept.reserveFullAt, "no clutch once the Reserve is full")
    local waiting = kept.breeding.grown - kept.reserveHeld
    T.truthy(waiting >= 0 and waiting <= K.K23.withBandedCask + #K.K23.costs, "the rest wait in their Nursery slots")
    local released = kept.withRelease
    T.truthy(released.reserveHeld <= K.K24.free + #K.K24.costs * K.K24.step, "a releaser's Reserve holds at most 60")
    T.eq(released.breeding.grown, released.reserveHeld + released.released, "every grown fry has a Reserve slot")
    T.truthy(released.released > 0, "the releaser made room")
    T.eq(tostring(kept.release) .. " " .. tostring(released.release), "false true", "each run says which it was")
  end)

  -- Codex review, pass 2: a peckish fish counted toward the pair that starts a clutch. Section 6.5: "two Content
  -- adults". C = 6, unfed: from 0:50, when the Cask is bought, only the 4th fish (caught 0:40, fed for K4's 20 min) is
  -- still Content.
  T.it("a clutch starts only with two Content adults (section 6.5)", function()
    local r = P.run(K, { C = 6, maxHours = 1, feed = false })
    T.truthy(r.bought["Brookwater 2"] and r.bought["Brookwater 2"] < 60, "a Nursery slot by 1:00")
    T.eq(r.breeding.firstSpawn, nil, "no clutch with one Content fish")
  end)

  -- Codex review, pass 1: a full floor took one more minute of motes than K9's cap.
  T.it("no minute sheds motes onto a floor past K9's 4 h of production", function()
    local r = P.run(K, { C = 40, model = "gdd", terms = { motes = "k" }, maxHours = 7, sweepEvery = false })
    T.truthy(r.shedPausedMinutes > 0, "the floor filled")
    T.truthy(r.floorOverCap <= 1e-9, "over the cap by " .. tostring(r.floorOverCap))
  end)
end)

T.describe("the simulator's output", function()
  T.it("is deterministic: the same inputs give the same run", function()
    T.deepEq(P.run(K, { C = 120 }), KRUNS[120])
  end)

  -- Codex review, pass 1: K69's real-time targets assume K35's planning player, 2 h every server day; a run on
  -- another schedule was held to them in played hours and got a false HIT.
  T.it("reports only runs on K35's planning schedule, the one K69's targets assume", function()
    T.raises(function() P.report(K, { P.run(K, { C = 40, playEvery = 4, maxHours = 4 }) }) end, "schedule")
    T.raises(function() P.report(K, { P.run(K, { C = 40, hoursPerDay = 4, maxHours = 4 }) }) end, "schedule")
  end)

  -- K69 (gdd.md:248) now reads the owner's "roughly 1.5-3 months at 2 h a day, about 90-180 played h"
  -- (owner-forks.md#decided-session-length-2026-12-01), so every sink has one window; its floor is the guard against
  -- a change that takes the C = 120 finish under 90 h (K115).
  T.it("holds every one-time sink to K69's one window, 90-180 h, and flags a finish under 90 h", function()
    local function verdicts(report)
      local out = {}
      for C, verdict in report:gmatch("Every one%-time sink%s+(%d+) [^\n]-K69: 90%-180 h %(1%.5%-3 months%)%s+(%u+)") do
        out[#out + 1] = C .. " " .. verdict
      end
      return table.concat(out, ", ")
    end
    local report = P.report(K, { KRUNS[40], KRUNS[80], KRUNS[120] })
    T.eq(verdicts(report), "40 HIT, 80 HIT, 120 HIT", "the K-table's finish")
    T.falsy(report:find("owner (governs)", 1, true), "no second window")
    local cheaper = copy(K)
    for _, ch in ipairs(cheaper.K26.chambers) do
      for i, cost in ipairs(ch.cost) do ch.cost[i] = cost / 2 end
    end
    T.eq(verdicts(P.report(cheaper, { P.run(cheaper, { C = 120 }) })), "120 MISS", "half-price chambers")
  end)

  -- A run's result with some fields replaced, so that these tests set their own times.
  local function with(r, fields)
    local out = {}
    for k, v in pairs(r) do out[k] = v end
    for k, v in pairs(fields) do out[k] = v end
    return out
  end

  -- K115 (keepers-path.md:328): "re-checks the one-time finish at every C. If it comes before 90 played hours at any C".
  T.it("flags a one-time finish before 90 played hours at any C, and not one at 90 (K115)", function()
    local function guard(finish40, finish120)
      local runs = { with(KRUNS[40], { allSinks = finish40 }), with(KRUNS[120], { allSinks = finish120 }) }
      return P.report(K, runs):match("\nK115: no one%-time finish may come before 90 played h%. ([^\n]+)\n")
    end
    T.eq(guard(122 * 60, 90 * 60), "C = 40 122.00 h, clear; C = 120 90.00 h, clear.", "at 90 h")
    T.eq(guard(122 * 60, 90 * 60 - 1), "C = 40 122.00 h, clear; C = 120 89.98 h, EARLY.", "a minute before, C = 120")
    T.eq(guard(90 * 60 - 1, 92 * 60), "C = 40 89.98 h, EARLY; C = 120 92.00 h, clear.", "a minute before, C = 40")
    local text = P.report(K, { P.run(K, { C = 120, maxHours = 1 }) })
    T.truthy(text:find("C = 120 not known, the run stopped at 1.00 h.", 1, true), "a run too short to tell")
    -- stopped a minute before 90 h, the soonest finish left is 90 h itself
    local unfinished = with(KRUNS[120], { ticks = 90 * 60 - 1 })
    unfinished.allSinks = nil
    T.truthy(P.report(K, { unfinished }):find("C = 120 none by 89.98 h, clear.", 1, true), "none before 90 h")
    unfinished.ticks = 90 * 60 - 2
    T.truthy(P.report(K, { unfinished }):find("C = 120 not known, the run stopped at 89.97 h.", 1, true), "a minute sooner")
  end)

  -- The verdicts a report gives one goal at one C: "target: verdict" for each of its targets, in order.
  local function verdictsOf(r, label)
    local out, on = {}, false
    for line in P.report(K, { r }):gmatch("[^\n]+") do
      if line:sub(1, 28) ~= (" "):rep(28) then on = line:sub(1, #label + 1) == label .. " " and line:find("%u+$") end
      local target, verdict = line:sub(78):match("^(.-)%s%s+(%u+)$")
      if on and target then out[#out + 1] = target .. ": " .. verdict end
    end
    return table.concat(out, "; ")
  end

  -- K113's target 1 (keepers-path.md:331): "Level 5 ... by 30 min at C = 40 and by 40 min at C = 30".
  T.it("holds Keeper 5 on K101 to K113's 30 min at C = 40 and 40 min at C = 30", function()
    local function keeper5(r, C, tick)
      return verdictsOf(with(r, { C = C, keeper = with(r.keeper, { [5] = tick }) }), "Keeper 5 (talents, orders)")
    end
    T.eq(keeper5(KRUNS[40], 40, 30), "K113: at most 30 min: HIT")
    T.eq(keeper5(KRUNS[40], 40, 31), "K113: at most 30 min: MISS")
    T.eq(keeper5(KRUNS[40], 30, 40), "K113: at most 40 min: HIT")
    T.eq(keeper5(KRUNS[40], 30, 41), "K113: at most 40 min: MISS")
    T.eq(keeper5(run(40, "gdd"), 40, 34), "GDD's figure: 34 min: HIT", "section 6.4's K27")
  end)

  -- K113's target 6 (keepers-path.md:336): "The cap comes in 120-170 days at 2 h a day for C = 30-40 ... At no C does it
  -- come before every one-time sink is bought", which "tools/pacing.lua checks ... when K101 lands" (:339; consolidation
  -- D55). So 240 to 340 played hours, on K101 alone.
  T.it("holds K101's level cap to K113's 120-170 days at C = 30 to 40, and at every C to after the last sink", function()
    local function cap(r, C, capTick, sinksTick)
      local at = with(r, { C = C, keeper = with(r.keeper, { [50] = capTick }), allSinks = sinksTick })
      if not sinksTick then at.allSinks = nil end
      return verdictsOf(at, "Level cap (50)")
    end
    local window, after = "K113: 240-340 h (120-170 days): ", "K113: not before every one-time sink: "
    local sinks = 122 * 60
    T.eq(cap(KRUNS[40], 40, 340 * 60, sinks), window .. "HIT; " .. after .. "HIT", "day 170")
    T.eq(cap(KRUNS[40], 40, 340 * 60 + 1, sinks), window .. "MISS; " .. after .. "HIT", "a minute later")
    T.eq(cap(KRUNS[40], 30, 240 * 60, sinks), window .. "HIT; " .. after .. "HIT", "day 120, C = 30")
    T.eq(cap(KRUNS[40], 30, 240 * 60 - 1, sinks), window .. "MISS; " .. after .. "HIT", "a minute earlier, C = 30")
    T.eq(cap(KRUNS[80], 80, 100 * 60, 100 * 60), after .. "HIT", "C = 80, with the last sink")
    T.eq(cap(KRUNS[80], 80, 100 * 60 - 1, 100 * 60), after .. "MISS", "C = 80, a minute before it")
    T.eq(cap(KRUNS[40], 40, 340 * 60, nil), window .. "HIT; " .. after .. "MISS", "a sink never bought")
    T.eq(cap(run(40, "gdd"), 40, 250 * 60, sinks), "GDD's figure: 250 h: HIT", "section 6.4's K27")
  end)

  -- Codex review, pass 3: a run that stopped before a goal was called a miss, though its target could still be met.
  T.it("calls a goal the run stopped short of a miss only once its target can no longer be met", function()
    local function line(r, label)
      return P.report(K, { r }):match("\n" .. label:gsub("%p", "%%%0") .. " +%d+ [^\n]-(%u%w+['s figure]*: [^\n]*)\n")
    end
    local function stopped(at, fields) return with(with(KRUNS[40], { ticks = at, keeper = {}, bought = {} }), fields or {}) end
    local steward, cap = "Turtle steward (companion)", "Level cap (50)"
    T.truthy(line(stopped(59), steward):find("not known, the run stopped at 0.98 h", 1, true), "a minute before K69's hour")
    T.truthy(line(stopped(60), steward):find("MISS (not reached)", 1, true), "at K69's hour")
    T.truthy(line(stopped(340 * 60 - 1), cap):find("not known, the run stopped at 339.98 h", 1, true), "before day 170")
    T.truthy(line(stopped(340 * 60), cap):find("MISS (not reached)", 1, true), "at day 170")
    -- the GDD's own figure, at its printed precision: 21 min at C = 80, so minute 22 is already past it
    local function keeper5(at) return line(with(KRUNS[80], { ticks = at, keeper = {} }), "Keeper 5 (talents, orders)") end
    T.truthy(keeper5(20):find("not known, the run stopped at 0.33 h", 1, true), "minute 21 can still meet it")
    T.truthy(keeper5(21):find("MISS (not reached)", 1, true), "minute 22 cannot")
    -- 16.5 h at C = 80 is met to 16:32; 16:33, on the rounding edge, is a miss (P.agrees)
    local function saltreach(at) return line(with(KRUNS[80], { ticks = at, bought = {} }), "Saltreach (second chamber)") end
    T.truthy(saltreach(16 * 60 + 31):find("not known, the run stopped at 16.52 h", 1, true), "16:32 can still meet it")
    T.truthy(saltreach(16 * 60 + 32):find("MISS (not reached)", 1, true), "16:33 cannot")
    -- the cap's order is known as soon as the last sink is bought
    local order = "K113: not before every one%-time sink%s+(%u[^\n]*)\n"
    T.eq(P.report(K, { with(KRUNS[80], { ticks = 120 * 60, keeper = {}, allSinks = 100 * 60 }) }):match(order), "HIT")
    local neither = with(KRUNS[80], { ticks = 60 * 60, keeper = {} })
    neither.allSinks = nil
    T.truthy(P.report(K, { neither }):find("K113: not before every one%-time sink%s+not known, the run stopped at 60%.00 h"))
  end)

  -- Codex review, pass 2: one heading spoke for a K27 column and a K101 column.
  T.it("reports one model at a time, and names K113 only where levels run on K101", function()
    local k27 = P.run(K, { C = 40, maxHours = 1, terms = { levels = "gdd" } }) -- model k, but for the levels
    T.eq(k27.levelXP[2] .. " " .. k27.income.purses, "37 0", "K27's cost of level 2, and no purse")
    T.raises(function() P.report(K, { k27, KRUNS[80] }) end, "one model")
    T.raises(function() P.report(K, { KRUNS[80], k27 }) end, "one model")
    T.falsy(P.report(K, { k27 }):find("K113", 1, true), "K27")
    T.truthy(P.report(K, { KRUNS[80] }):find("K113's targets", 1, true), "K101")
  end)

  -- Consolidation D55: "Pacing never assumes a release"; "measured as a sensitivity run".
  T.it("prints what release moves as a sensitivity line, never as the plan", function()
    local kept = with(KRUNS[120], { keeper = with(KRUNS[120].keeper, { [40] = 180 * 60, [50] = 300 * 60 }) })
    local released = with(kept, { release = true, keeper = with(kept.keeper, { [40] = 175.5 * 60, [50] = 290 * 60 }) })
    T.eq(P.report(K, { with(kept, { withRelease = released }), KRUNS[80], with(kept, { withRelease = kept }) }),
      P.report(K, { kept, KRUNS[80], kept })
      .. "\nSensitivity (D55), not the plan: the same player releases Reserve fish to make room for grown fry.\n"
      .. "C = 120: Master Keeper (level 40) 175.5 h, not 180.0 h; Level cap (50) 290.0 h, not 300.0 h\n"
      .. "C = 120: no printed time moves\n")
    T.raises(function() P.report(K, { released }) end, "D55")
  end)

  -- Codex review, passes 1 to 3: runs that differed in more than release were compared, so release took the blame.
  T.it("plays the same player twice, once with release: every other option is the same", function()
    local opts = { C = 40, maxHours = 2, sweepEvery = 60, pageInReach = function() return true end }
    local r = P.withRelease(K, opts)
    T.eq(opts.release, nil, "the caller's options stay as they were")
    local twin = r.withRelease
    r.withRelease = nil
    T.deepEq(r, P.run(K, opts), "the plan")
    opts.release = true
    T.deepEq(twin, P.run(K, opts), "the same with release")
    T.eq(P.withRelease(K, opts).release, false, "the plan never releases, whatever the caller asks")
    T.eq(tostring(r.release) .. " " .. tostring(twin.release), "false true", "release")
  end)

  -- Codex review, pass 1: section 6.4's flat breeding XP asks for no Reserve room, so there release says nothing.
  T.it("takes release only where fry need Reserve room (breedXP = k)", function()
    T.raises(function() P.run(K, { C = 40, model = "gdd", maxHours = 1, release = true }) end, "breedXP")
  end)

  -- Codex review, pass 1: the command line also fired under dofile when the caller's own name ended in pacing.lua.
  T.it("runs its command line only as tools/pacing.lua itself, never under dofile", function()
    local savedArg, savedWrite, wrote = _G.arg, io.write, false
    rawset(io, "write", function() wrote = true end)
    rawset(_G, "arg", { [0] = "tests/test_pacing.lua" })
    local ok, module = pcall(dofile, "tools/pacing.lua")
    rawset(_G, "arg", savedArg)
    rawset(io, "write", savedWrite)
    T.truthy(ok and type(module) == "table" and module.run, "returns the module")
    T.falsy(wrote, "printed nothing")
  end)

  T.it("attributes the difference term by term: from the section 6.4 model, one K-row at a time, to model k", function()
    local steps = P.attribution(K, 120, 3)
    T.eq(#steps, #P.TERMS + 1, "steps")
    T.deepEq(steps[1].run, P.run(K, { C = 120, model = "gdd", maxHours = 3 }), "starts at the section 6.4 model")
    T.deepEq(steps[#steps].run, P.run(K, { C = 120, maxHours = 3 }), "ends at model k")
    -- Each step's level 2 (K27's 37 XP or K101's 65), purses, and Codex Glimmer: the one-offs' 125, plus 50 an hour for
    -- 3 h, or, once the codex term switches, only from catch 200 at 1:40. Purses to level 10, reached at 2:57: 540.
    local expected = { levels = { "65", 540, 192.5 }, codex = { "37", 0, 192.5 }, orders = { "37", 0, 192.5 },
      breedXP = { "37", 0, 192.5 }, gates = { "37", 0, 192.5 } }
    for i, name in ipairs(P.TERMS) do
      local step = steps[i + 1]
      T.eq(step.term, name, "step " .. i)
      local want = expected[name] or { "37", 0, 275 }
      T.eq(tostring(step.run.levelXP[2]), want[1], name .. ": the levels' curve")
      T.eq(step.run.income.purses, want[2], name .. ": purses")
      T.near(step.run.income.codex, want[3], 1e-6, name .. ": Codex Glimmer")
      T.eq(step.run.release, false, name .. ": no release (D55)")
    end
  end)

  -- The golden table is the simulator's own output for C = 40 / 80 / 120, with release's sensitivity at C = 40. When a
  -- K value or a rule changes, the diff of fixtures/pacing/golden.txt shows what moved. Regenerate it, from the
  -- repository root, with:
  --   tools/lua51/bin/lua tools/pacing.lua --golden > fixtures/pacing/golden.txt
  T.it("prints the golden section 6.4 table for C = 40 / 80 / 120 (fixtures/pacing/golden.txt)", function()
    local f = assert(io.open("fixtures/pacing/golden.txt", "r"))
    local golden = f:read("*a")
    f:close()
    T.eq(P.report(K, { KRUNS[40], KRUNS[80], KRUNS[120] }), golden)
  end)
end)

-- Each K-row mechanic, switched on alone over the section 6.4 model, against a worked example from the GDD's text.
T.describe("the K-row mechanics", function()
  local function withTerms(names, C, maxHours, extra)
    local terms = {}
    for _, name in ipairs(names) do terms[name] = "k" end
    local opts = { C = C, model = "gdd", terms = terms, maxHours = maxHours }
    for k, v in pairs(extra or {}) do opts[k] = v end
    return P.run(K, opts)
  end

  T.it("catches: whole fish, and the 400th catch pays K11's +1 band (400 x 3 + 10 x 5 + 1 = 1,251)", function()
    local r = withTerms({ "catches" }, 40, 10)
    T.eq(r.income.catch, 1251)
  end)

  T.it("care: catch 1 lands at 0:02 and turns peckish at 0:22, as section 6.12 has it (K4)", function()
    local r = withTerms({ "catches", "care" }, 40, 1)
    T.eq(r.firstCatch, 2, "catch 1")
    T.eq(r.firstPeckish, 22, "first peckish")
  end)

  T.it("care: with the steward feeding, a long run sheds K35's 98 % of the full rate", function()
    local m = withTerms({ "catches", "care" }, 120, 100).residentMinutes
    local all = m.content + m.peckish + m.makingUp + m.sulking
    T.near((m.content + 0.5 * (m.peckish + m.makingUp)) / all, 0.98, 0.002)
  end)

  -- With the steward feeding every ~125 min, 21+ residents make 10+ feedings a played hour; at C = 120 the tank
  -- holds 32+ from hour 60 (gdd.md:361), so from then on every hour pays exactly the cap.
  T.it("feeding XP: 1 a fish fed, and exactly K28's 10 a played hour once the tank is big", function()
    local early = withTerms({ "catches", "care", "feedXP" }, 120, 60)
    local late = withTerms({ "catches", "care", "feedXP" }, 120, 100)
    T.truthy(early.xp.feeding <= early.fed and early.xp.feeding > 0, "at most one XP a fish fed")
    T.truthy(early.xp.feeding < 10 * 60, "under the cap while the tank is small")
    T.eq(late.xp.feeding - early.xp.feeding, 10 * 40, "hours 61-100")
  end)

  T.it("Kinship: K10's stacks build over the first catches, then match K35's bands exactly", function()
    local points = { 3 / 60, 0.5, 3, 10 }
    local flat = P.run(K, { C = 40, model = "gdd", maxHours = 10, checkpoints = points })
    local stacked = withTerms({ "kinship" }, 40, 10, { checkpoints = points })
    -- minute 3 at C = 40: two catches so far, so 1 + 2 x 3 % + 2 x 5 % = 1.16, against K35's 1.40
    T.near(stacked.rates[3].tank / flat.rates[3].tank, 1.16 / 1.40, 1e-9, "minute 3")
    for _, at in ipairs({ 30, 180, 600 }) do
      T.near(stacked.rates[at].tank, flat.rates[at].tank, 1e-9, "minute " .. at)
    end
    -- C = 6: a catch every 10 minutes keeps 3 stacks alive in K10's 30 minutes (1 + 9 % + 15 % = 1.24); at minute
    -- 40 the first catch has expired, and neither run has bought anything yet.
    local slow = P.run(K, { C = 6, model = "gdd", maxHours = 2 / 3, checkpoints = { 40 / 60 } })
    local slowStacked = withTerms({ "kinship" }, 6, 2 / 3, { checkpoints = { 40 / 60 } })
    T.eq(#slow.purchases + #slowStacked.purchases, 0, "no purchase by minute 40")
    T.near(slowStacked.rates[40].tank / slow.rates[40].tank, 1.24 / 1.40, 1e-9, "C = 6, minute 40")
  end)

  T.it("rested: 2 h a day is always rested (K35); 4 h a day runs dry for 90 min a day from day 2 (K31, K32)", function()
    T.eq(withTerms({ "rested" }, 40, 100).unrestedMinutes, 0, "2 h a day")
    -- day 1 spends the new install's 4 h; each 20 h away banks 20 / 8 = 2.5 h, so days 2 and 3 fish 90 min dry
    T.eq(withTerms({ "rested" }, 40, 12, { hoursPerDay = 4 }).unrestedMinutes, 180, "4 h a day, 3 days")
    -- 10 h every 4th day: 360 min dry on day 1; 86 h away would bank 10.75 h, but K31 caps it at 8, so 120 more
    T.eq(withTerms({ "rested" }, 40, 20, { hoursPerDay = 10, playEvery = 4 }).unrestedMinutes, 480, "the 8 h cap")
  end)

  T.it("motes: every mote clicked in flight pays K37's x1.5", function()
    local r = withTerms({ "motes" }, 40, 3, { clickShare = 1 })
    T.truthy(r.shed > 0, "motes were shed")
    T.near(r.income.tank, 1.5 * r.shed, 1e-6, "Glimmer from the tank")
    T.eq(r.floor, 0, "nothing settled")
  end)

  T.it("motes: unswept motes wait on the floor, shedding pauses at 4 h of them, and none is lost (K9)", function()
    local r = withTerms({ "motes" }, 40, 6, { sweepEvery = false })
    T.eq(r.income.tank, 0, "nothing collected")
    T.near(r.floor, r.shed, 1e-6, "every shed mote is on the floor")
    T.truthy(r.shedPausedMinutes > 0, "shedding paused")
  end)

  -- With hourly sweeps at C = 40 the gleaner is bought at 6:00, but the steward holds the only companion slot until
  -- Keeper 12 (K25). 6:30 and 7:30 are not sweep minutes, so only the gleaner can have cleared the floor.
  T.it("motes: the gleaner gathers them, but only once Keeper 12 opens a second companion slot (K25, K59)", function()
    local waiting = withTerms({ "motes" }, 40, 6.5, { sweepEvery = 60 })
    local slotted = withTerms({ "motes" }, 40, 7.5, { sweepEvery = 60 })
    T.truthy(waiting.bought["Murloc gleaner"] and not waiting.keeper[12], "bought before its slot opens")
    T.truthy(waiting.floor > 0, "unslotted, it leaves the floor alone")
    T.truthy(slotted.keeper[12] and slotted.keeper[12] < 450, "Keeper 12 before 7:30")
    T.eq(slotted.floor, 0, "slotted, it keeps the floor clear")
  end)

  T.it("Codex: catch 1 brings Keeper 2 at 2 / 1 / 1 min (gdd.md:377), and catch 4 page ** at 0:06 (K12, K13)", function()
    T.eq(withTerms({ "catches", "codex" }, 40, 1).keeper[2], 2, "C = 40")
    T.eq(withTerms({ "catches", "codex" }, 80, 1).keeper[2], 1, "C = 80")
    T.eq(withTerms({ "catches", "codex" }, 120, 1).keeper[2], 1, "C = 120")
    -- 1 / 30 % = 3.3 catches to the first Hefty or better, so catch 4; section 6.12 puts page ** at ~0:05-0:09
    T.eq(withTerms({ "catches", "codex" }, 40, 1).twoStar, 6, "page ** at C = 40")
  end)

  T.it("orders: 2 h a day claims K35's 1,030 Glimmer and 880 XP a week from Keeper 5 (K29)", function()
    local r = withTerms({ "orders" }, 40, 28)
    T.eq(r.income.orders, 2 * 1030, "Glimmer, two weeks")
    T.eq(r.xp.orders, 2 * 880, "XP, two weeks")
    -- 30-minute sessions at C = 40: day 1 ends before Keeper 5 (0:34 in section 6.4), so it claims nothing
    local short = withTerms({ "orders" }, 40, 0.5, { hoursPerDay = 0.5 })
    T.eq(short.keeper[5], nil, "Keeper 4 at the end of day 1")
    T.eq(short.orders.daily + short.orders.weekly, 0, "nothing claimed before Keeper 5")
  end)

  T.it("orders: the daily banks up to 3 days (the owner's round 2): days 1, 5, 9, 13 claim 1 + 3 + 3 + 3", function()
    local r = withTerms({ "orders" }, 40, 8, { playEvery = 4 })
    T.eq(r.orders.daily, 10, "dailies")
  end)

  -- C = 120: the Banded Cask (and its Nursery slot) at 0:11 (gdd.md:379) starts a clutch at 0:12. It hatches 2
  -- played hours later (K18), at 2:12; the fry grows up after K19's 2 + 4 hours of care (K5), at 8:12. Breeding counts
  -- played hours (owner-forks.md#decided-played-hour-breeding-2026-12-07), so logouts do not count.
  T.it("breeding: spawn, hatch 2 h later, grow up after 6 hours of care, paying K28's 20 / 15 / 50 XP", function()
    local r = withTerms({ "catches", "breedXP" }, 120, 10)
    T.eq(r.breeding.firstSpawn, 12, "spawn")
    T.eq(r.breeding.firstHatch, 132, "hatch")
    T.eq(r.breeding.firstGrown, 132 + 6 * 60, "grown, 6 played hours of care after the hatch")
    -- By 10:00, slot 1 has spawned twice (0:12, then 8:13 after its fry grew up and left), and the Nursery's second
    -- slot, bought before 8:00, has spawned and hatched once: 3 spawns, 2 hatches, 1 grown.
    local b = r.breeding
    T.truthy(r.bought["Nursery 2"] < 600 - 2 * 60, "the second slot is bought in time to hatch by 10:00")
    T.eq(b.spawns .. " / " .. b.hatches .. " / " .. b.grown, "3 / 2 / 1", "spawns / hatches / grown")
    T.eq(r.xp.breeding, 20 * 3 + 15 * 2 + 50 * 1, "XP")
  end)

  -- A retune where K18's rest binds: the Rain Barrel's 4 fish are all the tank holds, and Nursery slots 2 and 3
  -- cost 1 Glimmer. At C = 120 two clutches start at 0:12 with all four fish; they hatch at 2:12 and the parents
  -- rest 4 played hours, so the third slot's clutch waits for 6:12 (the two fry hold their slots until 8:12).
  T.it("breeding: parents rest K18's 4 played hours after a clutch hatches", function()
    local retuned = copy(K)
    retuned.K26.chambers[1].capacity = { 4, 4, 4, 4, 4 }
    retuned.K23.costs = { 1, 1, 25200 }
    local terms = { catches = "k", breedXP = "k", gates = "k" }
    local r = P.run(retuned, { C = 120, model = "gdd", terms = terms, maxHours = 7 })
    T.truthy(r.bought["Nursery 3"] and r.bought["Nursery 3"] < 12, "three Nursery slots from the start")
    T.eq(r.breeding.spawns, 3, "clutches by 7:00")
    T.eq(r.breeding.lastSpawn, 132 + 4 * 60, "the third waits for the parents' rest")
  end)

  T.it("gates: Nursery has no gate, Reserve places open at Keeper 5 (first evening 2E)", function()
    local function gates(model)
      local out = {}
      for _, sink in ipairs(P.sinks(K, model)) do
        if sink.key:find("^Nursery") or sink.key:find("^Reserve") then out[#out + 1] = sink.keeper end
      end
      return table.concat(out, " ")
    end
    T.eq(gates("k"), "1 1 1 5 5 5 5 5", "K23, K24")
    T.eq(gates("gdd"), "8 8 8 5 5 5 5 5", "the section 6.4 model")
  end)

  T.it("care: an unfed tank sulks; a sulking fish sheds nothing, and spawning waits while it sulks (K3)", function()
    local r = withTerms({ "catches", "care", "breedXP" }, 40, 6, { feed = false })
    T.truthy(r.residentMinutes.sulking > 0, "some fish sulked")
    T.eq(r.production.sulking, 0, "Glimmer shed while sulking")
    T.truthy(r.production.peckish > 0 and r.production.content > 0, "fed and peckish fish shed")
    local b = r.breeding
    T.truthy(b.firstSpawn, "a clutch started while the pair was awake")
    -- Codex review, pass 3: newer, fed fish used to stand in for the sulking pair. A clutch is its own pair's,
    -- and nobody feeds them, so it never hatches.
    T.eq(b.hatches, 0, "its sulking pair never finished it")
  end)
end)

T.describe("what the report says of itself", function()
  T.it("names the levels each model runs on, and what the K-row model still leaves out", function()
    local text = P.report(K, { KRUNS[40] })
    T.truthy(text:find("Levels follow K101, and each new level pays K106's purse.", 1, true), text:sub(1, 900))
    T.truthy(text:find("K35's hourly Codex rate is paid only while an unstarred page is in reach (F-21).", 1, true))
    T.truthy(text:find("Not counted: K102's Lunker and skill XP, Feats, the Wayfarer bank (K104), K107's milestone purses, "
      .. "K108's deed slots.", 1, true))
    local gdd = P.report(K, { run(40, "gdd") })
    T.truthy(gdd:find("Levels follow K27 as published, without purses.", 1, true), gdd:sub(1, 900))
    T.falsy(gdd:find("F-21", 1, true), "section 6.4 pays the rate throughout")
  end)
end)

-- Living Barrel: the tool plays Sim/Game.lua itself (gdd.md:403, :789), one second at a time.
T.describe("Living Barrel, played on the real sim", function()
  -- The owner's C = 40: a catch every 90 seconds, so 26 in 40 minutes.
  local r = P.living({ C = 40, hours = 40 / 60, seed = 1 })

  -- K69 (gdd.md:248), K113's target 1 (keepers-path.md:331) and K15's early sheen (gdd.md:194).
  T.it("gives a new player at C = 40 the Cask within 25 minutes, Keeper 2 on catch 1 and a sheen by catch 12", function()
    T.truthy(r.frame[2] and r.frame[2] <= 25 * 60, "the Banded Cask at second " .. tostring(r.frame[2]))
    T.eq(r.keeper[2], 90, "Keeper 2, in seconds")
    T.eq(r.keeperCatch[2], 1, "the catch that brought it")
    T.truthy(r.sheenCatch and r.sheenCatch <= 12, "the first sheen at catch " .. tostring(r.sheenCatch))
  end)

  -- The Keep rule keeps a fish or puts it back (gdd.md:277-281), and what it keeps stays (owner-forks.md,
  -- #decided-fish-care-2026-12-01): each of the 26 is one or the other, and all that were kept are still there.
  T.it("loses no fish", function()
    T.eq(r.catches, 26, "catches in 40 minutes")
    T.eq(r.kept + r.restocked, 26, "each kept or put back")
    T.truthy(r.kept >= 6, "a full Banded Cask")
    T.eq(r.residents, r.kept, "in the tank and the Reserve at the end")
  end)

  -- K4: catch 1 comes at 1:30 and is fed for 20 minutes. gdd.md:464: a second star is a Hefty or better, 30 % of catches
  -- (K13), of the page's one species.
  T.it("tells of the first peckish fish, the page's stars, the first Epic, and the player's state at 30 minutes", function()
    T.eq(r.firstPeckish, 90 + 20 * 60, "peckish, in seconds")
    T.eq(r.star[1], 90, "one star with catch 1")
    T.truthy(r.star[2] > 90 and r.star[2] % 90 == 0, "two stars with a later catch, at " .. tostring(r.star[2]))
    -- Seed 6's first fish is Hefty or better, so it brings both.
    T.deepEq(P.living({ C = 120, hours = 1 / 60, seed = 6 }).star, { 30, 30 }, "both at once")
    local level = r.at30.level
    T.truthy(r.keeper[level] <= 1800 and (r.keeper[level + 1] or 1801) > 1800, "the level at 30:00: " .. level)
    T.truthy(r.at30.glimmer > 0 and r.at30.glimmer < 300, "after the Cask, in hand: " .. r.at30.glimmer)
    T.eq(r.firstEpic, nil, "no Epic yet")
    -- With a catch a second, seed 37's third and fifth fish are Epic.
    T.eq(P.living({ C = 3600, hours = 5 / 3600, seed = 37 }).firstEpic, 3, "the first of two Epics, in seconds")
  end)

  T.it("plays the same game for the same seed, and another one for another", function()
    local function play(seed) return P.living({ C = 120, hours = 0.1, seed = seed }) end
    local two = play(2)
    T.deepEq(play(2), two, "seed 2 twice")
    local three = play(3)
    three.seed = 2
    T.raises(function() T.deepEq(three, two) end, "deepEq", "seed 3 plays its own game")
  end)

  -- K4: at C = 80 the first fish comes at 0:45 and is hungry at 20:45.
  T.it("feeds, sweeps and buys, each of them only as the caller asks", function()
    local function done(opts)
      opts.C, opts.hours = 80, 21.5 / 60
      local so = P.living(opts)
      T.eq(so.firstPeckish, 45 + 20 * 60, "a fish did turn peckish")
      return (so.fed > 0 and "fed" or "hungry") .. (so.swept > 0 and ", swept" or ", unswept")
        .. (so.frame[2] and ", a Cask" or ", a Barrel")
    end
    T.eq(done({ feedWhenHungry = false }), "hungry, swept, a Cask")
    T.eq(done({ sweepEvery = false }), "fed, unswept, a Cask")
    T.eq(done({ buy = false }), "fed, swept, a Barrel")
  end)

  -- gdd.md:464: a page's star asks for every fish on its list.
  T.it("fishes a page of Data/Pages, Elwynn unless told, or one of its own whose star asks for all of its species", function()
    local own = P.living({ C = 3600, hours = 1 / 60, page = P.THREE_SPECIES }) -- a catch a second, for a minute
    local species, last = 0, 0
    for _, id in ipairs(P.THREE_SPECIES.required) do
      T.truthy(own.caught[id], "species " .. id .. " was caught")
      species, last = species + own.caught[id].n, math.max(last, own.caught[id].first)
    end
    T.eq(#P.THREE_SPECIES.required, 3, "species on it")
    T.eq(species, 60, "nothing else was")
    T.truthy(last > 1, "the third species came after catch 1")
    T.eq(own.star[1], last, "the star, with the last of the three")
    -- With first grades below Hefty no longer taking a place alone, the free Reserve lasts past 60.
    T.eq(own.kept, 14)
    T.eq(own.reserveFullCatch, nil)
    T.eq(P.living({ C = 3600, hours = 2 / 60, page = P.THREE_SPECIES }).reserveFullCatch, 110)
    T.eq(r.reserveFullCatch, nil, "with the 26 fish of 40 minutes in Elwynn it still has room")
    local after = P.living({ C = 120, hours = 1 / 60 })
    T.deepEq(after.caught, { [6291] = { n = 2, first = 30 } }, "Elwynn is still Smallfish alone (Data/Pages)")
    T.eq(P.living({ C = 120, hours = 1 / 60, page = "durotar" }).caught[6303].n, 2, "Durotar's Mackerel")
    T.raises(function() P.living({ C = 120, hours = 1 / 60, page = "nowhere" }) end, "no page")
  end)

  T.it("stops early once the caller knows enough", function()
    -- a catch every 36 seconds: catch 12, with the sheen, comes at 7:12
    local short = P.living({ C = 100, hours = 1, enough = function(so) return so.sheenCatch end })
    T.eq(short.sheenCatch .. " " .. short.seconds, "12 480", "at the next full minute")
    short = P.living({ C = 120, hours = 1, enough = function(so) return so.catches == 4 and so.residents == 4 end })
    T.eq(short.seconds, 120, "it can ask for the catches and residents so far")
    T.truthy(P.livingLine(P.living({ C = 40, hours = 0 })):find("0 s: 0 catches", 1, true), "a player who has not begun")
  end)

  -- The table of many seeds, on runs with these records in place of their own.
  local function column(C, records)
    local runs = {}
    for i, record in ipairs(records) do
      runs[i] = setmetatable(record, { __index = { seed = i, C = C, species = 1, caught = {}, frame = {}, keeper = {},
        keeperCatch = {}, star = {} } })
    end
    return { C = C, species = 1, runs = runs }
  end
  local function row(text, label) return text:match("\n" .. label:gsub("%p", "%%%0") .. "  +([^\n]*)") end

  T.it("prints the median of the seeds, and a dash where half of them or more never got there", function()
    local text = P.livingReport(K, {
      column(40, { { frame = { [2] = 1200 }, sheenCatch = 9 }, { frame = { [2] = 660 }, sheenCatch = 12 }, { sheenCatch = 4 },
        { frame = { [2] = 720 }, sheenCatch = 7 } }),
      column(80, { { frame = { [2] = 60 } }, {}, { frame = { [2] = 60 } }, {} }),
      column(120, { { frame = { [2] = 90 } }, { frame = { [2] = 480 } }, {} }),
    }, r)
    T.eq(row(text, "Banded Cask"), "16.0 min           -     8.0 min", "(720 + 1200) / 2, none, 480")
    T.eq(row(text, "First sheen"), "catch 8           -           -", "(7 + 9) / 2")
  end)

  -- K69 (gdd.md:248): 25 minutes at C = 40, 30 at C = 30, a first long weekend for Keeper 10. K15 (gdd.md:194): a sheen by
  -- catch 12. K113 (keepers-path.md:331-332): Keeper 2 on catch 1, 5 within 30 minutes at C = 40 and 40 at C = 30, and five
  -- levels in the first 2 hours. K69 also expects a first Epic within 7 played hours, which is an average.
  T.it("holds every seed to R1's targets: one late seed is a miss", function()
    local function verdicts(C, cask, sheen, two, five, six, ten)
      local text = P.livingReport(K, { column(C, {
        { frame = { [2] = 1 }, sheenCatch = 1, keeperCatch = { [2] = 1 }, keeper = { [5] = 1, [6] = 1, [10] = 1 } },
        { frame = { [2] = cask }, sheenCatch = sheen, keeperCatch = { [2] = two },
          keeper = { [5] = five, [6] = six, [10] = ten } },
      }) }, r)
      local out = {}
      for target, seeds, verdict in text:gmatch("\n(%u[^\n]-)  [^\n]-(%d) of 2 seeds +(%u+)%f[\n]") do
        if not target:find("Epic") then out[#out + 1] = verdict:sub(1, 1) .. seeds end
      end
      return table.concat(out, " ")
    end
    T.eq(verdicts(40, 1500, 12, 1, 1800, 7200, 21600), "H2 H2 H2 H2 H2 H2", "C = 40, each on its limit")
    T.eq(verdicts(40, 1501, 13, 2, 1801, 7201, 21601), "M1 M1 M1 M1 M1 M1", "C = 40, each just past it")
    T.eq(verdicts(30, 1800, 12, 1, 2400, 7200, 21600), "H2 H2 H2 H2 H2 H2", "C = 30, each on its limit")
    T.eq(verdicts(30, 1801, nil, nil, 2401, nil, nil), "M1 M1 M1 M1 M1 M1", "C = 30, past it or never")
    T.eq(verdicts(80, 9000, 12, 1, 9000, 7200, 21600), "H2 H2 H2 H2", "C = 80 has no limit for the Cask or Keeper 5")
  end)

  T.it("holds the average of the seeds to K69's first Epic within 7 h", function()
    local function epic(last)
      return P.livingReport(K, { column(80, { { firstEpic = 3600 }, { firstEpic = last }, { firstEpic = 3 * 3600 } }) }, r)
        :match("\nFirst Epic: within 7 h on average %(K69%) +80 +1 +(%C-)%f[\n]"):gsub(" +", " ")
    end
    T.eq((epic(17 * 3600)), "3.0 h 7.0 h 17.0 h 2 of 3 seeds HIT", "median, average, slowest: (1 + 3 + 17) / 3")
    T.eq((epic(17 * 3600 + 1)), "3.0 h 7.0 h 17.0 h 2 of 3 seeds MISS", "a second more")
    T.eq((epic(nil)), "3.0 h - - 2 of 3 seeds MISS", "one that never came")
  end)

  -- The whole table takes 5 to 10 minutes, so the suite plays one seed of it. When a rule or a K value of Living Barrel
  -- changes, regenerate it from the repository root, and look at what moved:
  --   tools/lua51/bin/lua tools/pacing.lua --r1 --golden > fixtures/pacing/r1.txt
  -- tools/pacing.lua --r1 --check compares all of it.
  T.it("plays the golden table's one seed again (fixtures/pacing/r1.txt)", function()
    local f = assert(io.open("fixtures/pacing/r1.txt", "r"))
    local golden = f:read("*a")
    f:close()
    T.eq(golden:match("\n(Seed 1 [^\n]*)\n"), P.livingLine(r))
  end)

  T.it("names each line in which two tables differ", function()
    T.deepEq(P.differences("a\nb\nc\n", "a\nb\nc\n"), {}, "the same")
    T.deepEq(P.differences("a\nb\nc\n", "a\nx\nc\nd\n"), { "line 2", "- b", "+ x", "line 4", "- (none)", "+ d" })
    T.deepEq(P.differences("a\n", "a"), { "the last line break" }, "an unfinished last line")
  end)
end)
