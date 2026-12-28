-- Sim/Orders.lua and Data/Orders.lua: three weekly orders, and one daily that banks up to three days.
-- Implements docs/design/owner-forks.md#decided-orders-cadence-2026-12-01: "Weekly + 1 banked daily". Rules: K29
-- (docs/design/gdd.md:208) and docs/design/gdd.md:453; docs/design/keepers-path.md:125 and :318 (kp below).
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local function modules()
  local ns = {}
  for _, file in ipairs({ "Sim/Rolls.lua", "Sim/Orders.lua", "Data/Constants.lua", "Data/Species.lua", "Data/Pages.lua",
    "Data/Orders.lua" }) do
    assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
  end
  return ns
end
local Orders = modules().Orders

local SMALLFISH, MACKEREL = 6291, 6303 -- Data/Species.lua
local SEED, WEEK, DAY = 4711, 2900, 20400

local function page(id, stars, ...) return { id = id, stars = stars, caught = { ... } } end

-- A level 5 account that fished in one zone.
local function facts(change)
  local ctx = { seed = SEED, level = 5, rung = 2, pages = { page("elwynn", 1, SMALLFISH) } }
  for key, value in pairs(change or {}) do ctx[key] = value end
  return ctx
end

local function at(week, day) return { week = week, day = day } end

T.describe("Orders", function()
  -- gdd.md:208: "from Keeper 5".
  T.it("begin at Keeper 5, in the middle of a week too", function()
    local state = Orders.newState()
    Orders.roll(state, at(WEEK, DAY), facts({ level = 4 }))
    T.deepEq(state, Orders.newState(), "level 4 leaves no trace")
    Orders.roll(state, at(WEEK, DAY + 2), facts({ level = 5 }))
    T.eq(#state.weekly.list, 3, "weekly orders")
    T.eq(#state.daily.list, 1, "daily orders")
    T.eq(state.weekly.week, WEEK)
    T.eq(state.daily.day, DAY + 2)
  end)
end)

-- The first draw of each of so many accounts, one list of orders an account. Rules are held against all of them.
local function draws(cadence, change, accounts)
  local out = {}
  for i = 1, accounts or 60 do
    local state, ctx = Orders.newState(), facts(change)
    ctx.seed = SEED + i
    Orders.roll(state, at(WEEK, DAY), ctx)
    out[i] = state[cadence].list
  end
  return out
end

-- How often each template came up in them.
local function tally(lists)
  local n = {}
  for _, list in ipairs(lists) do
    for _, order in ipairs(list) do n[order.t] = (n[order.t] or 0) + 1 end
  end
  return n
end

local function each(lists, fn)
  for _, list in ipairs(lists) do
    for _, order in ipairs(list) do fn(order) end
  end
end

T.describe("What an order asks for", function()
  -- gdd.md:453: "drawn only from zones the account visits".
  T.it("is on pages that the account has visited, and on each of them", function()
    local pages = { page("elwynn", 1, SMALLFISH), page("durotar", 0), page("teldrassil", 2, MACKEREL, SMALLFISH) }
    for _, cadence in ipairs({ "weekly", "daily" }) do
      local seen = {}
      each(draws(cadence, { pages = pages }), function(order) if order.page then seen[order.page] = true end end)
      T.deepEq(seen, { elwynn = true, durotar = true, teldrassil = true }, cadence)
    end
  end)

  -- The last case is a Codex that lost its fish but not its stars: only two templates are left, so one stands for both pages.
  T.it("differs between the three weekly orders, in template or page", function()
    for _, pages in ipairs({ { page("elwynn", 0) }, { page("elwynn", 0, SMALLFISH) }, { page("elwynn", 2, SMALLFISH, MACKEREL) },
      { page("elwynn", 1, SMALLFISH), page("durotar", 1, MACKEREL) }, { page("elwynn", 2), page("durotar", 2) } }) do
      for _, list in ipairs(draws("weekly", { pages = pages })) do
        T.eq(#list, 3)
        local seen = {}
        for _, order in ipairs(list) do
          local key = order.t .. " " .. tostring(order.page)
          T.falsy(seen[key], key .. " twice")
          seen[key] = true
        end
      end
    end
  end)

  -- docs/design/gdd.md section 14: breeding is rung 5's.
  T.it("is a hatched fry from rung 5 on only", function()
    T.eq(tally(draws("weekly", { rung = 4 })).hatch, nil)
    T.truthy(tally(draws("weekly", { rung = 5 })).hatch)
  end)

  T.it("is a second star only while a visited page lacks it", function()
    T.eq(tally(draws("weekly", { pages = { page("elwynn", 2, SMALLFISH), page("durotar", 3, MACKEREL) } })).secondStar, nil)
    T.truthy(tally(draws("weekly", { pages = { page("elwynn", 2, SMALLFISH), page("durotar", 1, MACKEREL) } })).secondStar)
  end)

  -- The page lists are unproven leads, so an order never names a fish that nobody has caught there.
  T.it("is one species only where the account has caught it", function()
    T.eq(tally(draws("weekly", { pages = { page("elwynn", 0), page("durotar", 0) } })).speciesFish, nil)
    local seen = {}
    local pages = { page("elwynn", 1, SMALLFISH), page("durotar", 1, MACKEREL, SMALLFISH), page("mulgore", 0) }
    each(draws("weekly", { pages = pages }), function(order)
      T.eq(order.item ~= nil, order.t == "speciesFish", order.t)
      if order.item then seen[order.page .. " " .. order.item] = true end
    end)
    T.deepEq(seen, { ["elwynn 6291"] = true, ["durotar 6291"] = true, ["durotar 6303"] = true })
  end)

  -- Raw Winter Squid and Raw Summer Bass are each away for half the year (docs/research/forever-fishing.md:361-362), so an
  -- order for one could be impossible all week.
  -- Junk 6301 and a Bloated fish 6643 (docs/research/forever-fishing.md:285, :235) are no species of a catch.
  -- 19803 is a tournament fish: it bites on Sundays only, and no page asks for it.
  T.it("is never a seasonal species or a tournament fish, nor an item that Data/Species.lua does not know as one", function()
    T.eq(modules().Species.of(19803).court, true)
    T.eq(tally(draws("weekly", { pages = { page("elwynn", 1, 13755, 13756, 6301, 6643, 19803) } })).speciesFish, nil)
    local found = 0
    each(draws("weekly", { pages = { page("elwynn", 1, 13755, SMALLFISH, 13756, 6301, 6643) } }), function(order)
      if order.item then found = found + 1; T.eq(order.item, SMALLFISH) end
    end)
    T.truthy(found > 0)
  end)
end)

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for key, value in pairs(v) do out[key] = copy(value) end
  return out
end

-- A state after its first draw.
local function begun(change, week, day)
  local state = Orders.newState()
  Orders.roll(state, at(week or WEEK, day or DAY), facts(change))
  return state
end

local MANY = { page("elwynn", 1, SMALLFISH, MACKEREL), page("durotar", 1, MACKEREL), page("mulgore", 0), page("tirisfal", 0) }

T.describe("The draw", function()
  -- gdd.md:453: "derived from server time".
  T.it("is the same for the same account, time and facts, in whatever order the facts come", function()
    for seed = 1, 20 do
      local backwards = { page("tirisfal", 0), page("mulgore", 0), page("durotar", 1, MACKEREL),
        page("elwynn", 1, MACKEREL, SMALLFISH) }
      T.deepEq(begun({ seed = seed, pages = backwards }), begun({ seed = seed, pages = MANY }))
    end
  end)

  T.it("differs with the account, the week and the day", function()
    local function kinds(cadence, change)
      local seen, n = {}, 0
      for i = 1, 30 do
        local ctx, week, day = change(i)
        local text = ""
        for _, order in ipairs(begun(ctx, week, day)[cadence].list) do
          text = text .. order.t .. " " .. tostring(order.page) .. " " .. tostring(order.item) .. ";"
        end
        if not seen[text] then seen[text], n = true, n + 1 end
      end
      return n
    end
    T.truthy(kinds("weekly", function(i) return { seed = i, pages = MANY } end) > 5, "30 accounts, one week")
    T.truthy(kinds("weekly", function(i) return { pages = MANY }, WEEK + i end) > 5, "one account, 30 weeks")
    T.truthy(kinds("daily", function(i) return { seed = i, pages = MANY } end) > 3, "30 accounts, one day")
    T.truthy(kinds("daily", function(i) return { pages = MANY }, WEEK, DAY + i end) > 3, "one account, 30 days")
    T.eq(kinds("weekly", function(i) return { pages = MANY }, WEEK, DAY + i end), 1, "the day changes no weekly order")
    T.eq(kinds("daily", function(i) return { pages = MANY }, WEEK + i end), 1, "nor the week a daily one")
  end)

  T.it("stands for its week, whatever the account does later in it", function()
    local state = begun()
    local before = copy(state)
    local later = { pages = MANY, level = 50, rung = 5 }
    T.deepEq(Orders.roll(state, at(WEEK, DAY), facts(later)), {})
    T.deepEq(state, before)
    Orders.roll(state, at(WEEK, DAY + 1), facts(later))
    T.deepEq(state.weekly, before.weekly, "a new day in the same week")
    T.deepEq(state.daily.list[1], before.daily.list[1], "and the open daily")
  end)

  -- With nothing visited there are not three weekly orders to be had: a short week would lose the others for good.
  T.it("waits in a week until there are three orders to set", function()
    local state = begun({ pages = {} })
    T.deepEq(state.weekly, { week = 0, list = {} })
    T.eq(#state.daily.list, 1, "a daily needs no page")
    Orders.roll(state, at(WEEK, DAY), facts())
    T.eq(#state.weekly.list, 3)
    T.eq(state.weekly.week, WEEK)
  end)

  T.it("takes a page or a species that the caller lists twice for one", function()
    for seed = 1, 20 do
      local twice = { page("elwynn", 2, SMALLFISH, SMALLFISH), page("durotar", 2, MACKEREL), page("elwynn", 2, SMALLFISH) }
      local once = { page("elwynn", 2, SMALLFISH), page("durotar", 2, MACKEREL) }
      T.deepEq(begun({ seed = seed, pages = twice }), begun({ seed = seed, pages = once }))
    end
  end)

  -- docs/design/living-barrel.md section 7: the account seed is 0 until the first login writes it, "before anything draws".
  T.it("waits for the account's seed", function()
    T.deepEq(begun({ seed = 0 }), Orders.newState())
  end)
end)

-- An account that drew the order in question: the first one among many accounts. Returns its state and the order.
local function drawn(cadence, template, change)
  for seed = 1, 200 do
    local ctx = facts({ seed = seed, rung = 5 })
    for key, value in pairs(change or {}) do ctx[key] = value end
    local state = Orders.newState()
    Orders.roll(state, at(WEEK, DAY), ctx)
    for i, order in ipairs(state[cadence].list) do
      if order.t == template then return state, order, i, ctx end
    end
  end
  error("nobody drew " .. template)
end

local function fish(where, grade, item) return { act = "catch", page = where, grade = grade or 3, item = item or SMALLFISH } end

-- Sends the same event so many times. Returns how often the order was among those that an event finished.
local function send(state, order, times, ev)
  local finished = 0
  for _ = 1, times do
    for _, done in ipairs(Orders.event(state, ev)) do
      if done == order then finished = finished + 1 end
    end
  end
  return finished
end

T.describe("An order's progress", function()
  -- gdd.md:453: "catch 20 fish in Westfall".
  T.it("ends with the 20th fish of its page, once, and no fish of another page counts", function()
    local state, order = drawn("weekly", "pageFish")
    T.eq(order.target, 20)
    T.eq(send(state, order, 30, fish("durotar")), 0, "elsewhere")
    T.eq(send(state, order, 5, fish(nil)), 0, "on a map without a page")
    T.eq(order.n, 0)
    T.eq(send(state, order, 19, fish("elwynn")), 0)
    T.eq(order.n, 19)
    T.falsy(order.done)
    T.eq(send(state, order, 1, fish("elwynn")), 1, "the 20th")
    T.eq(order.done, true)
    T.eq(send(state, order, 5, fish("elwynn")), 0, "the 21st and later ones")
    T.eq(order.n, 20)
  end)

  T.it("is one fry, or a page's second star, whichever page", function()
    local state, order = drawn("weekly", "hatch")
    T.eq(send(state, order, 1, { act = "hatch" }), 1)
    state, order = drawn("weekly", "secondStar")
    T.eq(order.page, nil, "it names no page")
    T.eq(send(state, order, 1, { act = "star", page = "elwynn", stars = 1 }), 0, "a first star")
    T.eq(send(state, order, 1, { act = "star", page = "teldrassil", stars = 3 }), 0, "a Legend, whose page had its second")
    T.eq(send(state, order, 1, { act = "star", page = "durotar", stars = 2 }), 1)
  end)

  -- Hefty is grade 4 and a Lunker 7 (docs/design/living-barrel.md section 1).
  T.it("is five fish of Hefty or better, anywhere", function()
    local state, order = drawn("weekly", "heftyFish")
    T.eq(send(state, order, 9, fish("elwynn", 3)), 0, "Sound")
    T.eq(order.n, 0)
    T.eq(send(state, order, 2, fish("elwynn", 4)), 0)
    T.eq(send(state, order, 1, fish("durotar", 5)) + send(state, order, 1, fish(nil, 7)), 0)
    T.eq(send(state, order, 1, fish("mulgore", 4)), 1, "the fifth")
  end)

  T.it("is ten of one species on one page", function()
    local state, order = drawn("weekly", "speciesFish")
    T.eq(send(state, order, 10, fish("elwynn", 3, MACKEREL)) + send(state, order, 10, fish("durotar")), 0)
    T.eq(order.n, 0)
    T.eq(send(state, order, 9, fish("elwynn")), 0)
    T.eq(send(state, order, 1, fish("elwynn")), 1)
  end)

  T.it("is ten fish anywhere in a day, or eight on a page", function()
    local state, order = drawn("daily", "anyFish")
    T.eq(send(state, order, 5, fish("elwynn")) + send(state, order, 4, fish(nil)), 0)
    T.eq(send(state, order, 1, fish("durotar")), 1)
    state, order = drawn("daily", "dailyPageFish")
    T.eq(send(state, order, 9, fish("durotar")) + send(state, order, 7, fish("elwynn")), 0)
    T.eq(send(state, order, 1, fish("elwynn")), 1)
  end)

  -- A steward would otherwise leave nothing to feed.
  T.it("is five meals, whoever feeds", function()
    local state, order = drawn("daily", "meals")
    T.eq(send(state, order, 4, { act = "feed", by = "steward" }), 0)
    T.eq(send(state, order, 1, { act = "feed", by = "steward" }), 1)
  end)

  -- A catch result without a grade is junk, a coin or the like (living-barrel.md section 2).
  T.it("takes no count of a catch that is no fish", function()
    for _, case in ipairs({ { "weekly", "pageFish" }, { "weekly", "heftyFish" }, { "daily", "anyFish" } }) do
      local state, order = drawn(case[1], case[2])
      T.eq(send(state, order, 20, { act = "catch", page = "elwynn", item = 6301 }), 0)
      T.eq(order.n, 0, case[2])
    end
  end)

  T.it("counts one fish for every order that it fits, and tells which ones it finished", function()
    local state = begun({ pages = MANY })
    local open, finished = 4, {}
    for _ = 1, 20 do
      for _, act in ipairs({ { act = "feed" }, { act = "star", stars = 2 }, fish("elwynn", 4), fish("elwynn", 4, MACKEREL),
        fish("durotar", 4, MACKEREL), fish("mulgore", 4), fish("tirisfal", 4) }) do
        for _, order in ipairs(Orders.event(state, act)) do finished[order] = (finished[order] or 0) + 1 end
      end
    end
    for _, cadence in ipairs({ "weekly", "daily" }) do
      for _, order in ipairs(state[cadence].list) do
        T.eq(order.done, true)
        T.eq(finished[order], 1)
        open = open - 1
      end
    end
    T.eq(open, 0)

    local onPage = { t = "pageFish", page = "elwynn", target = 20, n = 19, done = false, paid = false }
    local any = { t = "anyFish", target = 10, n = 9, done = false, paid = false }
    state = { weekly = { week = WEEK, list = { onPage } }, daily = { day = DAY, list = { any } } }
    local both = Orders.event(state, fish("elwynn"))
    T.eq(#both, 2, "one fish that ends two orders")
    T.truthy(both[1] == onPage and both[2] == any)
    T.deepEq(Orders.event(Orders.newState(), fish("elwynn")), {}, "nothing drawn yet")
  end)
end)

-- Everything that any order here can ask for, until nothing is open.
local function finishAll(state)
  for _ = 1, 20 do
    for _, ev in ipairs({ { act = "feed" }, { act = "star", stars = 2 }, { act = "hatch" }, fish("elwynn", 4) }) do
      Orders.event(state, ev)
    end
  end
end

local WEEKLY, DAILY = { glimmer = 250, xp = 200 }, { glimmer = 40, xp = 40 } -- gdd.md:208

T.describe("An order's pay", function()
  T.it("comes with a claim, once, and only when the order is done", function()
    for cadence, pay in pairs({ weekly = WEEKLY, daily = DAILY }) do
      local state = begun()
      T.eq(Orders.claim(state, cadence, 1), nil, "not done")
      finishAll(state)
      T.deepEq(Orders.claim(state, cadence, 1), pay, cadence)
      T.eq(state[cadence].list[1].paid, true)
      T.eq(Orders.claim(state, cadence, 1), nil, "twice")
      T.eq(Orders.claim(state, cadence, 9), nil, "an order that there is not")
    end
    T.eq(Orders.claim(begun(), "monthly", 1), nil, "a cadence that there is not")
  end)

  -- gdd.md:453: "An order that expires after completion still pays".
  T.it("comes by itself at the week's change for a weekly order that nobody claimed, and never twice", function()
    local state = begun()
    finishAll(state)
    T.truthy(Orders.claim(state, "weekly", 2))
    T.deepEq(Orders.roll(state, at(WEEK + 1, DAY), facts()), { WEEKLY, WEEKLY })
    T.eq(#state.weekly.list, 3, "three new ones")
    for i, order in ipairs(state.weekly.list) do
      T.deepEq({ order.n, order.done, order.paid }, { 0, false, false })
      T.eq(Orders.claim(state, "weekly", i), nil)
    end
    T.deepEq(Orders.roll(state, at(WEEK + 1, DAY), facts()), {}, "the same moment again")
    T.deepEq(Orders.roll(state, at(WEEK + 5, DAY), facts()), {}, "unfinished ones go with their week, unpaid")
  end)

  T.it("comes at the week's change even when no new order can be drawn, and only once", function()
    for _, change in ipairs({ { pages = {} }, { level = 1 }, { seed = 0 } }) do
      local state = begun()
      finishAll(state)
      T.deepEq(Orders.roll(state, at(WEEK + 1, DAY), facts(change)), { WEEKLY, WEEKLY, WEEKLY })
      T.deepEq(state.weekly.list, {})
      T.deepEq(Orders.roll(state, at(WEEK + 1, DAY), facts(change)), {})
      T.deepEq(Orders.roll(state, at(WEEK + 1, DAY), facts()), {})
      T.eq(#state.weekly.list, 3, "drawn as soon as it can be")
    end
  end)

  T.it("comes for each banked daily, by a claim at its place or by itself, beside the weekly ones", function()
    for place = 1, 3 do
      local state = begun()
      Orders.roll(state, at(WEEK, DAY + 2), facts())
      finishAll(state)
      T.deepEq(Orders.claim(state, "daily", place), DAILY)
      for i = 1, 3 do T.eq(state.daily.list[i].paid, i == place, i .. " of 3") end
      T.eq(Orders.claim(state, "daily", place), nil)
      T.deepEq(Orders.roll(state, at(WEEK + 1, DAY + 3), facts()), { WEEKLY, WEEKLY, WEEKLY, DAILY, DAILY })
    end
  end)

  -- The caller pays only what roll returns, so a roll that raises must leave what was earned for the next one.
  T.it("is not lost when a draw fails", function()
    for _, week in ipairs({ WEEK, WEEK + 1 }) do
      local state = begun()
      finishAll(state)
      local before = copy(state)
      T.falsy(pcall(Orders.roll, state, at(week, DAY + 1), facts({ seed = 0.5 })), "a seed that Rolls refuses")
      T.deepEq(state, before)
      T.deepEq(Orders.roll(state, at(WEEK + 1, DAY + 1), facts()), { WEEKLY, WEEKLY, WEEKLY, DAILY })
    end
  end)

  -- The weekly draw is good here: a roll that saved it at once would lose what the week's old orders earned.
  T.it("is not lost when only the daily draw fails while the week and the day change together", function()
    local state, failing = begun(), modules()
    finishAll(state)
    local before, seedFrom = copy(state), failing.Rolls.seedFrom
    failing.Rolls.seedFrom = function(...)
      if select(3, ...) == "daily" then error("no daily today") end
      return seedFrom(...)
    end
    local ok, why = pcall(failing.Orders.roll, state, at(WEEK + 1, DAY + 1), facts())
    T.falsy(ok)
    T.truthy(tostring(why):find("no daily today", 1, true), "the weekly draw did not fail")
    T.deepEq(state, before)
    T.deepEq(Orders.roll(state, at(WEEK + 1, DAY + 1), facts()), { WEEKLY, WEEKLY, WEEKLY, DAILY })
    T.deepEq({ #state.weekly.list, Orders.banked(state) }, { 3, 1 }, "and new ones are there")
  end)

  -- A done daily holds no place in the bank, claimed or not, so nothing earned is lost.
  T.it("comes by itself the next day for a daily that nobody claimed", function()
    local state = begun()
    finishAll(state)
    T.deepEq(Orders.roll(state, at(WEEK, DAY + 1), facts()), { DAILY })
    T.eq(#state.daily.list, 1)
    finishAll(state)
    T.truthy(Orders.claim(state, "daily", 1))
    T.deepEq(Orders.roll(state, at(WEEK, DAY + 2), facts()), {}, "a claimed one is not paid again")
    T.eq(#state.daily.list, 1)
  end)

  -- gdd.md:214 (K35): "K29 at 2 h a day: 1,030 a week over 14 h".
  T.it("is 1,030 Glimmer and 880 XP for a full week", function()
    local state, glimmer, xp = Orders.newState(), 0, 0
    local function take(pay)
      if pay then glimmer, xp = glimmer + pay.glimmer, xp + pay.xp end
    end
    for day = 1, 7 do
      for _, pay in ipairs(Orders.roll(state, at(WEEK, DAY + day), facts())) do take(pay) end
      finishAll(state)
      for i = 1, 3 do take(Orders.claim(state, "weekly", i)) end
      take(Orders.claim(state, "daily", 1))
    end
    T.eq(glimmer, 1030)
    T.eq(xp, 880)
  end)
end)

T.describe("The daily order", function()
  -- gdd.md:453: "one daily that banks up to three days, so a player who returns within three days loses nothing".
  T.it("comes once for each day away, up to three", function()
    for away, open in pairs({ [1] = 1, [2] = 2, [3] = 3, [10] = 3, [100000000] = 3 }) do
      local state = begun()
      finishAll(state)
      Orders.claim(state, "daily", 1)
      T.eq(Orders.banked(state), 0)
      Orders.roll(state, at(WEEK, DAY + away), facts())
      T.eq(Orders.banked(state), open, away .. " days away")
      T.eq(#state.daily.list, open)
      T.eq(state.daily.day, DAY + away)
    end
  end)

  T.it("stays until it is done, and at three open ones a new day adds none", function()
    local state = begun()
    local first = copy(state.daily.list[1])
    Orders.roll(state, at(WEEK, DAY + 1), facts())
    T.eq(Orders.banked(state), 2)
    Orders.roll(state, at(WEEK + 1, DAY + 9), facts())
    T.eq(Orders.banked(state), 3)
    T.deepEq(state.daily.list[1], first)
    local three = copy(state.daily.list)
    Orders.roll(state, at(WEEK + 1, DAY + 10), facts())
    T.deepEq(state.daily.list, three)
    finishAll(state)
    T.eq(Orders.banked(state), 0, "done ones are no longer in the bank")
    Orders.roll(state, at(WEEK + 1, DAY + 11), facts())
    T.eq(Orders.banked(state), 1, "the days that found it full are gone")
  end)

  -- K29's cap (gdd.md:208). The open ones hold their places, so the oldest of the days away fill what is left.
  T.it("fills the bank after three days away beside one or two open ones, and the newest days add none", function()
    for seed = 1, 20 do
      local here = facts({ seed = seed, pages = MANY })
      for open = 1, 2 do
        local state, label = begun(here), open .. " open, account " .. seed
        if open == 2 then Orders.roll(state, at(WEEK, DAY + 1), here) end
        T.eq(Orders.banked(state), open, label)
        local full = copy(state)
        Orders.roll(full, at(WEEK, DAY + 2), here) -- the day that brings the third
        T.eq(Orders.banked(full), 3, label)
        Orders.roll(state, at(WEEK, DAY + open + 2), here) -- three days after the last look
        T.deepEq(state.daily.list, full.daily.list, label)
        T.eq(state.daily.day, DAY + open + 2, label)
      end
    end
  end)

  T.it("goes on where it stood on the days after, in a new week too", function()
    local state, order = drawn("daily", "anyFish")
    send(state, order, 7, fish("elwynn"))
    Orders.roll(state, at(WEEK, DAY + 1), facts())
    Orders.roll(state, at(WEEK + 1, DAY + 5), facts())
    T.eq(state.daily.list[1].t, "anyFish")
    T.eq(state.daily.list[1].n, 7)
    T.eq(send(state, state.daily.list[1], 3, fish("elwynn")), 1, "the tenth fish")
  end)

  T.it("is the same after days away as for a player who looks in every day", function()
    for seed = 1, 20 do
      local here, away = facts({ seed = seed, pages = MANY }), Orders.newState()
      local daily = Orders.newState()
      Orders.roll(daily, at(WEEK, DAY), here)
      Orders.roll(away, at(WEEK, DAY), here)
      for day = 1, 5 do Orders.roll(daily, at(WEEK, DAY + day), here) end
      Orders.roll(away, at(WEEK, DAY + 5), here)
      T.deepEq(away, daily)
    end
  end)

  T.it("differs from the open ones while there is another to give", function()
    for seed = 1, 40 do
      local state, seen = begun({ seed = seed }), {}
      Orders.roll(state, at(WEEK, DAY + 2), facts({ seed = seed }))
      for _, order in ipairs(state.daily.list) do
        T.falsy(seen[order.t], order.t .. " twice")
        seen[order.t] = true
      end
      state = begun({ seed = seed, pages = {} })
      Orders.roll(state, at(WEEK, DAY + 2), facts({ seed = seed, pages = {} }))
      T.eq(Orders.banked(state), 3, "with two kinds to give, a third daily all the same")
    end
  end)
end)

T.describe("Orders and the server's clock", function()
  T.it("change nothing at an earlier week or day than the saved one, or at an unknown one", function()
    local state = begun()
    finishAll(state)
    local before = copy(state)
    for _, now in ipairs({ at(WEEK - 1, DAY - 1), at(0, 0), at(WEEK, DAY) }) do
      T.deepEq(Orders.roll(state, now, facts({ pages = MANY })), {})
      T.deepEq(state, before)
    end
    local fresh = Orders.newState()
    Orders.roll(fresh, at(0, 0), facts())
    T.deepEq(fresh, Orders.newState())
  end)

  -- The clock went back, even if only one of the two shows it. A week drawn then would pay a second time for the same days.
  T.it("change nothing when either of the two is earlier than the saved one", function()
    local state = begun()
    finishAll(state)
    local before = copy(state)
    for _, now in ipairs({ at(WEEK - 1, DAY + 1), at(WEEK + 1, DAY - 1), at(0, DAY + 1), at(WEEK + 1, 0) }) do
      T.deepEq(Orders.roll(state, now, facts({ pages = MANY })), {})
      T.deepEq(state, before)
    end
    state = begun({ pages = {} }) -- its week still waits for orders, so only the day tells
    before = copy(state)
    Orders.roll(state, at(WEEK - 1, DAY - 7), facts())
    T.deepEq(state, before)
  end)
end)

-- docs/design/living-barrel.md section 7: "No repair grants anything by itself". Its section 1 says what a number may be.
T.describe("A repair of saved orders", function()
  local function weekly(change)
    local order = { t = "pageFish", page = "elwynn", target = 20, n = 7, done = false, paid = false }
    for key, value in pairs(change or {}) do order[key] = value end
    return order
  end
  local function saved(...) return { weekly = { week = WEEK, list = { ... } }, daily = { day = DAY, list = {} } } end

  T.it("leaves sound ones as they are, drawn, half done, done and paid", function()
    for seed = 1, 20 do
      local state = begun({ seed = seed, pages = MANY, rung = 5 })
      Orders.event(state, fish("elwynn"))
      local before = copy(state)
      T.deepEq(Orders.repair(state), {})
      T.deepEq(state, before)
      finishAll(state)
      Orders.claim(state, "weekly", 1)
      before = copy(state)
      T.deepEq(Orders.repair(state), {})
      T.deepEq(state, before)
    end
    T.deepEq(Orders.repair(Orders.newState()), {})
    T.deepEq(Orders.repair(saved(weekly({ target = 10 }))), {}, "one drawn when its template asked for less")
  end)

  T.it("brings back a lost part empty", function()
    local state = { weekly = 3 }
    T.deepEq(Orders.repair(state), { "orders.weekly was damaged: now a new one", "orders.daily was damaged: now a new one" })
    T.deepEq(state, Orders.newState())
    state = { weekly = { week = -1, list = "x" }, daily = { day = 0 / 0 } }
    T.deepEq(Orders.repair(state), { "orders.weekly.week was damaged: now 0", "orders.weekly.list was damaged: now a new one",
      "orders.daily.day was damaged: now 0", "orders.daily.list was damaged: now a new one" })
    T.deepEq(state, Orders.newState())
  end)

  -- Or the orders of the week and the day could be drawn, done and paid once more.
  T.it("leaves orders that lost their week or day to the first one that comes, which draws nothing", function()
    for _, damage in ipairs({ 0, 2.5 }) do
      local state = begun()
      finishAll(state)
      for i = 1, 3 do Orders.claim(state, "weekly", i) end
      local whole = copy(state)
      state.weekly.week, state.daily.day = damage, damage
      Orders.repair(state)
      T.deepEq(Orders.roll(state, at(0, 0), facts()), {}, "nobody knows the time")
      T.deepEq(Orders.roll(state, at(WEEK, DAY), facts()), {})
      T.deepEq(state, whole)
      T.deepEq(Orders.roll(state, at(WEEK + 1, DAY + 1), facts()), { DAILY }, "the unclaimed one")
      T.eq(#state.weekly.list, 3)
      T.eq(Orders.banked(state), 1)
    end
  end)

  T.it("mends an order's numbers and marks by what the others prove, and by no more", function()
    local cases = {
      { { n = "7" }, { n = 0 }, "n was damaged: now 0" },
      { { n = 20 }, { n = 0 }, "n was damaged: now 0" }, -- not done, so not proven
      { { n = -1 }, { n = 0 }, "n was damaged: now 0" },
      { { target = 0 }, { target = 20 }, "target was damaged: now 20" },
      { { target = 1.5 }, { target = 20 }, "target was damaged: now 20" },
      { { target = 21 }, { target = 20 }, "target was damaged: now 20" }, -- more than its template ever asked
      { { n = 3, done = true }, { n = 20, done = true }, "n was damaged: now 20" },
      { { done = "yes" }, { done = false }, "done was damaged: now false" },
      { { n = 20, done = "yes" }, { n = 20, done = true }, "done was damaged: now true" },
      { { n = 20, paid = true }, { n = 20, done = true, paid = true }, "done was damaged: now true" },
      { { paid = "yes" }, { paid = false }, "paid was damaged: now false" },
      -- Nobody knows whether this one was paid, and it must not pay twice.
      { { n = 20, done = true, paid = "yes" }, { n = 20, done = true, paid = true }, "paid was damaged: now true" },
    }
    for i, case in ipairs(cases) do
      local other = weekly({ page = "durotar" })
      local state = saved(copy(other), weekly(case[1]))
      T.deepEq(Orders.repair(state), { "orders.weekly.list.2." .. case[3] }, "case " .. i)
      T.deepEq(state, saved(other, weekly(case[2])), "case " .. i)
      T.deepEq(Orders.repair(state), {}, "case " .. i .. ", once more")
    end
  end)

  -- Data/Orders.lua may ask for less in a later version than a saved order does. Only an event finishes an order.
  T.it("brings an order down to what an update asks for, and keeps its count, one short of that at most", function()
    local update = modules()
    update.OrdersData.byID.pageFish.target = 15
    for _, case in ipairs({ { 17, 14 }, { 19, 14 }, { 15, 14 }, { 14, 14 }, { 7, 7 } }) do
      local state, label = saved(weekly({ n = case[1] })), case[1] .. " of 20"
      T.eq(#update.Orders.repair(state), case[1] == case[2] and 1 or 2, label)
      T.deepEq(state, saved(weekly({ target = 15, n = case[2] })), label)
      T.deepEq(update.Orders.repair(state), {}, label .. ", once more")
      T.deepEq(state, saved(weekly({ target = 15, n = case[2] })), label .. ", once more")
      T.eq(update.Orders.claim(state, "weekly", 1), nil, label .. " pays nothing yet")
      T.eq(send(state, state.weekly.list[1], 15 - case[2], fish("elwynn")), 1, label .. ", then the rest")
      T.deepEq(update.Orders.claim(state, "weekly", 1), WEEKLY)
    end
  end)

  T.it("leaves a finished order finished when an update asks for less, and paid if it was, and a false count false", function()
    local update = modules()
    update.OrdersData.byID.pageFish.target = 15
    for i, case in ipairs({
      { { n = 20, done = true, paid = true }, { n = 15, done = true, paid = true }, {} },
      { { n = 20, done = true }, { n = 15, done = true }, { WEEKLY } },
      { { n = 20 }, { n = 0 }, {} }, -- not done, so not proven: as before the update
      { { n = "17" }, { n = 0 }, {} },
      { { n = 16.5 }, { n = 0 }, {} },
    }) do
      local state, mended = saved(weekly(case[1])), saved(weekly(case[2]))
      mended.weekly.list[1].target = 15
      T.eq(#update.Orders.repair(state), 2, "case " .. i)
      T.deepEq(state, mended, "case " .. i)
      T.deepEq(update.Orders.repair(state), {}, "case " .. i .. ", once more")
      T.deepEq(state, mended, "case " .. i .. ", once more")
      T.deepEq(update.Orders.roll(state, at(WEEK + 1, DAY), facts()), case[3], "case " .. i .. ", its pay")
    end
  end)

  -- No event counts beyond a target, and 15 of 20 is no finished order when an update asks for 15.
  T.it("takes an order that lost its done mark for done only when it is paid, or its count is at the target it was kept against", function()
    local update = modules()
    update.OrdersData.byID.pageFish.target = 15
    for i, case in ipairs({
      { Orders, { n = 21 }, { n = 0 }, {} },
      { Orders, { n = 20 }, { n = 20, done = true }, { WEEKLY } },
      { Orders, { n = 7, paid = true }, { n = 20, done = true, paid = true }, {} }, -- only a done one is ever paid
      { update.Orders, { n = 15 }, { n = 14, target = 15 }, {} },
      { update.Orders, { n = 20 }, { n = 15, done = true, target = 15 }, { WEEKLY } },
      { Orders, { n = 20, target = "x" }, { n = 19 }, {} }, -- nobody knows what it asked for
      { Orders, { n = 1 / 0, target = "x" }, { n = 0 }, {} },
    }) do
      local state = saved(weekly(case[2]))
      state.weekly.list[1].done = nil
      case[1].repair(state)
      T.deepEq(state, saved(weekly(case[3])), "case " .. i)
      T.deepEq(case[1].repair(state), {}, "case " .. i .. ", once more")
      T.deepEq(case[1].roll(state, at(WEEK + 1, DAY), facts()), case[4], "case " .. i .. ", its pay")
    end
  end)

  -- It could never be finished, and a daily like that would hold its place in the bank for good.
  T.it("takes out an order that nobody could finish", function()
    local function daily(change)
      local order = { t = "meals", target = 5, n = 0, done = false, paid = false }
      for key, value in pairs(change or {}) do order[key] = value end
      return order
    end
    local function onPage(where) return daily({ t = "dailyPageFish", target = 8, page = where }) end
    for _, bad in ipairs({ 5, "meals", {}, daily({ t = "noSuch" }), weekly(), daily({ page = "elwynn" }),
      daily({ item = SMALLFISH }), onPage(nil), onPage(""), onPage(1429), onPage("elwyn") }) do
      local state = Orders.newState()
      state.daily = { day = DAY, list = { daily(), bad, daily({ t = "anyFish", target = 10 }) } }
      T.deepEq(Orders.repair(state), { "orders.daily.list.2 was damaged: now gone" })
      T.deepEq(state.daily.list, { daily(), daily({ t = "anyFish", target = 10 }) })
      T.deepEq(Orders.repair(state), {})
    end
    for _, item in ipairs({ 0, "6291", 6291.5, 6301, 6643, 13755, 19803 }) do -- the last four: junk, a Bloated, a seasonal and a tournament fish
      local state = saved(weekly({ t = "speciesFish", target = 10, item = item }))
      T.deepEq(Orders.repair(state), { "orders.weekly.list.1 was damaged: now gone" })
    end
    T.deepEq(Orders.repair(saved(weekly({ t = "speciesFish", target = 10 }))), { "orders.weekly.list.1 was damaged: now gone" })
    T.deepEq(Orders.repair(saved(weekly({ item = SMALLFISH }))), { "orders.weekly.list.1 was damaged: now gone" })
  end)

  -- No draw gives two weekly orders alike, and a copy would pay again. Two dailies can be alike: see "differs from the open ones".
  T.it("takes out a copy of a weekly order, and keeps the paid one of the two", function()
    local done, paid = { n = 20, done = true }, { n = 20, done = true, paid = true }
    for i, case in ipairs({ { done, done, done }, { done, paid, paid }, { paid, done, paid }, { nil, done, nil } }) do
      local state = saved(weekly(case[1]), weekly({ page = "durotar" }), weekly(case[2]))
      T.deepEq(Orders.repair(state), { "orders.weekly.list.3 was damaged: now gone" }, "case " .. i)
      T.deepEq(state, saved(weekly(case[3]), weekly({ page = "durotar" })), "case " .. i)
      T.deepEq(Orders.repair(state), {})
    end
    local meals = { t = "meals", target = 5, n = 5, done = true, paid = false }
    local state = saved()
    state.daily.list = { meals, copy(meals), copy(meals) }
    T.deepEq(Orders.repair(state), {})
    T.eq(#state.daily.list, 3)
  end)

  T.it("closes a gap in a list, and takes out what is beyond its three places", function()
    local state = saved(weekly(), nil, weekly({ page = "durotar" }))
    T.deepEq(Orders.repair(state), { "orders.weekly.list had orders out of place: now 2 of them" })
    T.deepEq(state, saved(weekly(), weekly({ page = "durotar" })))
    local function onPages(...)
      local list = {}
      for i, where in ipairs({ ... }) do list[i] = weekly({ page = where }) end
      return saved(unpack(list))
    end
    state = onPages("elwynn", "durotar", "mulgore", "tirisfal")
    state.weekly.list.extra = weekly({ page = "teldrassil" })
    T.deepEq(Orders.repair(state), { "orders.weekly.list had orders out of place: now 3 of them" })
    T.deepEq(state, onPages("elwynn", "durotar", "mulgore"))
  end)
end)
