-- tools/pacing.lua: the pacing simulator over Data/Constants.lua (docs/design/brief.md#decided-gdd-plan-2026-12-01).
-- Evidence tier: stub-verified. The simulator is pure Lua over the K-table; it measures the design's arithmetic,
-- not the client. Nothing here is client-verified.
--
-- Seams (fixed by the slice brief): P.constants() (ns.K through the addon loader), P.run (one simulated player),
-- P.sinks (the one-time sinks in their order) and P.report (the printed table, also the golden file).
local T = ...
local P = dofile("tools/pacing.lua")
local K = P.constants()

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
local KRUNS = {}
for _, C in ipairs({ 40, 80, 120 }) do KRUNS[C] = P.run(K, { C = C }) end

-- P.INTERIM: readings both models share until the code track lands (docs/design/consolidation.md section 6.7).
T.describe("readings both models share", function()
  -- K27 now points to K101 (gdd.md:206), but section 6.4's levels are "on K27, as published" (gdd.md:373), and K101
  -- comes with level purses the tool does not model yet. The published row's totals (gdd.md at 2568ef7, line 166)
  -- are an independent check on the transcription of its formula (keepers-path.md:58).
  T.it("levels on K27 as published: 25 + 12 L^1.5, giving its published cumulative XP", function()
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
  T.it("a grown fry needs Reserve room: kept, a full Reserve stops breeding; else the player releases", function()
    local kept = P.run(K, { C = 40, release = false })
    T.eq(kept.released, 0, "nothing released")
    -- every Reserve upgrade is bought, so it fills to 10 + 5 x 10 = 60; then a grown fry waits in each of the 4
    -- Nursery slots (1 + 3 bought) and no slot is free to spawn into
    T.eq(kept.reserveHeld, 60, "the Reserve fills to K24's 60")
    -- Codex review, pass 3: clutches still started after that. Section 6.5: "A full aquarium plus a full Reserve
    -- means no pairing" (the display is always full here: the Keep rule fills a free slot with the next catch).
    T.truthy(kept.reserveFullAt and kept.breeding.lastSpawn <= kept.reserveFullAt, "no clutch once the Reserve is full")
    local waiting = kept.breeding.grown - kept.reserveHeld
    T.truthy(waiting >= 0 and waiting <= K.K23.withBandedCask + #K.K23.costs, "the rest wait in their Nursery slots")
    local default = KRUNS[40]
    T.truthy(default.reserveHeld <= K.K24.free + #K.K24.costs * K.K24.step, "the default Reserve holds at most 60")
    T.eq(default.breeding.grown, default.reserveHeld + default.released, "every grown fry has a Reserve slot")
    T.truthy(default.released > 0, "the default player made room by releasing")
  end)

  -- Codex review, pass 2: a peckish fish counted toward the pair that starts a clutch. Section 6.5: "two Content
  -- adults". C = 6, unfed: at 0:55 only the 4th fish (caught 0:40, fed for K4's 20 min) is still Content.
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
    for i, name in ipairs(P.TERMS) do T.eq(steps[i + 1].term, name, "step " .. i) end
  end)

  -- The golden table is the simulator's own output for C = 40 / 80 / 120. When a K value or a rule changes, the
  -- diff of fixtures/pacing/golden.txt shows what moved. Regenerate it, from the repository root, with:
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

  T.it("gates: Nursery and Reserve slots carry no Keeper gate (K23, K24; the section 6.4 model had 8 and 5)", function()
    local function gates(model)
      local out = {}
      for _, sink in ipairs(P.sinks(K, model)) do
        if sink.key:find("^Nursery") or sink.key:find("^Reserve") then out[#out + 1] = sink.keeper end
      end
      return table.concat(out, " ")
    end
    T.eq(gates("k"), "1 1 1 1 1 1 1 1", "K23, K24")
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

T.describe("what the report leaves out", function()
  T.it("says the K69 sink check leaves out K106/K107's purses and K108's deed slots, and two unmodelled items", function()
    local text = P.report(K, { run(40, "k") })
    T.truthy(text:find("K69's sink check leaves out K106 and K107's purses and K108's deed slots", 1, true), text:sub(1, 600))
    T.truthy(text:find("D55's release default and F-21 are not modelled yet", 1, true))
  end)
end)
