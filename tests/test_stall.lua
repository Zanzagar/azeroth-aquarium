-- Sim/Stall.lua: the stall whose stock changes with the server day
-- (docs/design/owner-forks.md#decided-defaults-audit-2026-12-08, V12; the rules are docs/design/gdd.md:710, K54 and
-- docs/design/keepers-path.md:205 and :224).
-- Evidence tier: stub-verified. Pure arithmetic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local function load()
  local ns = {}
  for _, file in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Talents.lua", "Sim/Stall.lua", "Sim/Offers.lua",
    "Data/Constants.lua", "Data/Catalog.lua", "Data/Species.lua", "Data/Pages.lua", "Data/Talents.lua", "Data/Decor.lua" }) do
    assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
  end
  return ns
end
local ns = load()
local Stall = ns.Stall

local SEED, DAY = 2718281828, 20800 -- a made-up account seed, and the number of a server day

-- A made-up pool of n pieces, 990001 and up, at 100 Glimmer and up.
local function pool(n)
  local entries = {}
  for i = 1, n do entries[i] = { id = 990000 + i, kind = i % 2 == 0 and "icon" or "model", price = 100 * i } end
  return entries
end

-- What a caller passes in, with any field changed.
local function ctx(changes)
  local c = { seed = SEED, pool = pool(20), owned = {}, talents = {}, glimmer = 100000 }
  for field, value in pairs(changes or {}) do c[field] = value end
  return c
end

local function ids(rows)
  local list = {}
  for i, row in ipairs(rows) do list[i] = row.id end
  return list
end

-- A player who pays: the wallet, the free stall items and the pieces are the caller's to keep, as in the addon.
local function player(changes)
  local me = ctx(changes)
  me.state, me.freeItems = Stall.newState(), 0
  function me.buy(day, id, free)
    me.free = free
    local cost, how = Stall.buy(me.state, day, id, me)
    if not cost then return cost, how end
    me.glimmer = me.glimmer - cost
    if how == "free" then me.freeItems = me.freeItems - 1 end
    me.owned[id] = (me.owned[id] or 0) + 1
    return cost
  end
  function me.look(day) return Stall.today(me.state, day, me) end
  return me
end

-- Nothing that is refused costs or gives anything, or changes what the stall holds.
local function refused(me, day, id, reason, free)
  local function has() return ns.Util.deepCopy({ me.state, me.glimmer, me.freeItems, me.owned }) end
  local before = has()
  local cost, why = me.buy(day, id, free)
  T.eq(cost, nil)
  T.eq(why, reason)
  T.deepEq(has(), before)
end

T.describe("A day at the stall", function()
  T.it("shows four pieces of the pool, each with its price and unsold", function()
    local c = ctx()
    local rows = Stall.today(Stall.newState(), DAY, c)
    T.eq(#rows, 4)
    local seen = {}
    for _, row in ipairs(rows) do
      T.eq(seen[row.id], nil, "a piece shows once")
      seen[row.id] = true
      T.deepEq(row, { id = row.id, price = 100 * (row.id - 990000), sold = false })
    end
  end)

  T.it("stays the same all day, whatever the player gets and whatever becomes of the pool", function()
    local state, c = Stall.newState(), ctx()
    local first = Stall.today(state, DAY, c)
    T.deepEq(Stall.today(state, DAY, c), first)
    c.owned = { [first[1].id] = 1, [first[3].id] = 2 } -- a keepsake, and two he had
    T.deepEq(Stall.today(state, DAY, c), first)
    c.pool = pool(30)
    for i, entry in ipairs(c.pool) do
      if entry.id ~= first[1].id and entry.id ~= first[2].id and entry.id ~= first[3].id and entry.id ~= first[4].id then
        table.remove(c.pool, i) -- one that does not show
        break
      end
    end
    T.deepEq(Stall.today(state, DAY, c), first)
    c.seed = 1
    T.deepEq(Stall.today(state, DAY, c), first)
  end)

  T.it("is the same in another session, and again after the save is lost", function()
    local state = Stall.newState()
    local first = Stall.today(state, DAY, ctx())
    local other = load().Stall
    T.deepEq(other.today(state, DAY, ctx()), first)
    T.deepEq(other.today(other.newState(), DAY, ctx()), first)
  end)
end)

T.describe("The rotation", function()
  local function lineup(state, day, c) return table.concat(ids(Stall.today(state, day, c)), " ") end

  -- Worked out apart from the addon, by a Python program written from the description at the top of Sim/Rolls.lua, with "stall",
  -- the seed and the day as its facts. The last row has three pieces of six in the player's hands.
  T.it("comes from the account and the day alone, by the hash that every roll uses", function()
    for _, row in ipairs({
      { SEED, 20800, 20, {}, "990006 990002 990019 990004 990003" },
      { SEED, 20801, 20, {}, "990010 990003 990014 990001 990012" },
      { 1, 20800, 20, {}, "990011 990010 990016 990001 990002" },
      { 4294967295, 1, 20, {}, "990013 990018 990019 990001 990020" },
      { SEED, 20800, 6, { [990001] = 1, [990002] = 1, [990003] = 1 }, "990004 990005 990006 990002 990001" },
    }) do
      local seed, day, n, owned, line = unpack(row)
      T.eq(lineup(Stall.newState(), day, ctx({ seed = seed, pool = pool(n), owned = owned, talents = { stallSlots = 1 } })), line)
    end
  end)

  T.it("gives many different line-ups in a month, and shows every piece of twenty within sixty days", function()
    for _, seed in ipairs({ 1, SEED, 4294967295 }) do
      local state, c = Stall.newState(), ctx({ seed = seed })
      local different, seen, pieces, n = {}, {}, 0, 0
      for day = DAY, DAY + 59 do
        local rows = Stall.today(state, day, c)
        local line = lineup(state, day, c)
        if day < DAY + 30 and not different[line] then different[line], n = true, n + 1 end
        for _, row in ipairs(rows) do
          if not seen[row.id] then seen[row.id], pieces = true, pieces + 1 end
        end
      end
      T.truthy(n >= 10, "only " .. n .. " line-ups in 30 days")
      T.eq(pieces, 20)
    end
  end)

  T.it("is another one for another account", function()
    local lines, n = {}, 0
    for seed = 1, 20 do
      local line = lineup(Stall.newState(), DAY, ctx({ seed = seed }))
      if not lines[line] then lines[line], n = true, n + 1 end
    end
    T.truthy(n >= 15, "only " .. n .. " line-ups for 20 accounts")
  end)

  -- brief.md:111-112: no daily login rewards, no streak pressure. A visit each day and one after a month give the same.
  T.it("knows nothing of the visits before: no day earns anything, and no day missed costs anything", function()
    local daily, rare = Stall.newState(), Stall.newState()
    Stall.today(rare, DAY, ctx())
    for day = DAY, DAY + 30 do Stall.today(daily, day, ctx()) end
    T.deepEq(Stall.today(rare, DAY + 30, ctx()), Stall.today(daily, DAY + 30, ctx()))
    T.deepEq(rare, daily)
    local fields = {}
    for field in pairs(daily) do fields[#fields + 1] = field end
    table.sort(fields)
    T.deepEq(fields, { "bought", "day", "rows" })
  end)

  -- living-barrel.md section 1: both numbers are 0 until the first login has them. 990001 is in the stock of DAY + 1.
  T.it("waits for the account's seed and for the server's day: until then the stall is empty, and nothing is saved", function()
    local function isShut(me, day)
      local before = ns.Util.deepCopy(me.state)
      T.deepEq(me.look(day), {})
      T.deepEq(me.state, before, "a look saves nothing")
      refused(me, day, 990001, "gone")
      T.deepEq(me.look(day), {})
    end
    isShut(player(), 0)
    isShut(player({ seed = 0 }), DAY)
    local me = player()
    me.look(DAY + 1)
    me.buy(DAY + 1, 990001)
    me.seed = 0 -- lost: the stock of the day stands, what was sold too, and there is none for the next
    T.eq(#me.look(DAY + 1), 4)
    isShut(me, DAY + 2)
    me.seed = SEED
    T.eq(#me.look(DAY + 2), 4)
  end)

  T.it("knows no day that a save cannot hold", function()
    local me = player()
    for _ = 1, 2 do -- before the first stock, and with one
      for _, day in ipairs({ 2 ^ 53, 1 / 0, 0 / 0, DAY + 1.5, -1, tostring(DAY + 1), false }) do
        refused(me, day, 990001, "gone")
        T.deepEq(me.look(day), {})
      end
      me.look(DAY + 1)
    end
    T.eq(me.buy(DAY + 1, 990001), 100)
  end)
end)

T.describe("The slots", function()
  -- keepers-path.md:205: "Stallholder: +1 stall slot (1)".
  T.it("are one more with Stallholder: learned in mid-day it adds a fifth piece and moves none", function()
    local state, c = Stall.newState(), ctx()
    local four = Stall.today(state, DAY, c)
    c.talents = ns.Talents.effects({ stallholder = 1 }, 2)
    local five = Stall.today(state, DAY, c)
    T.eq(#five, 5)
    for i = 1, 4 do
      T.deepEq(five[i], four[i])
      T.truthy(five[5].id ~= four[i].id, "a piece shows once")
    end
    T.deepEq(Stall.today(Stall.newState(), DAY, c), five, "learned before the first look")
  end)

  T.it("are as many as the pool has pieces for: three with three pieces, none with none", function()
    local five = ns.Talents.effects({ stallholder = 1 }, 2)
    for day = DAY, DAY + 9 do
      local rows = ids(Stall.today(Stall.newState(), day, ctx({ pool = pool(3), talents = five })))
      table.sort(rows)
      T.deepEq(rows, { 990001, 990002, 990003 })
      T.deepEq(Stall.today(Stall.newState(), day, ctx({ pool = {}, talents = five })), {})
    end
  end)
end)

T.describe("A respec", function()
  -- Of the fifth piece only a sold one is left: "A bought row stays, marked sold, until the day changes".
  T.it("that takes Stallholder back closes its slot, but what was bought there stays", function()
    local me = player({ talents = ns.Talents.effects({ stallholder = 1 }, 2) })
    local five = me.look(DAY)
    me.talents = {}
    T.deepEq(me.look(DAY), { five[1], five[2], five[3], five[4] })
    refused(me, DAY, five[5].id, "gone")
    me.talents = { stallSlots = 1 }
    T.deepEq(me.look(DAY), five)
    me.buy(DAY, five[5].id)
    five[5].sold = true
    me.talents = {}
    T.deepEq(me.look(DAY), five)
    refused(me, DAY, five[5].id, "sold")
    T.eq(#me.look(DAY + 1), 4)
  end)
end)

T.describe("What the player owns", function()
  T.it("comes last, so that a new piece shows while there is one", function()
    -- 17 of the 20 pieces are his. 990020 is not: he has none left of it.
    local owned = { [990020] = 0 }
    for i = 1, 17 do owned[990000 + i] = i end
    for day = DAY, DAY + 19 do
      local state = Stall.newState()
      local rows = ids(Stall.today(state, day, ctx({ owned = owned })))
      local new = { rows[1], rows[2], rows[3] }
      table.sort(new)
      T.deepEq(new, { 990018, 990019, 990020 })
      T.truthy(rows[4] <= 990017, "then one of his own")
      T.eq(#rows, 4)
      T.eq(#state.rows, 5, "saved with the one that only Stallholder shows")
    end
  end)
end)

T.describe("Buying", function()
  T.it("costs the price on the row, which stays where it is, marked sold, until the day is over", function()
    local me = player({ glimmer = 5000 })
    me.freeItems = 1
    local rows = me.look(DAY)
    T.eq(me.buy(DAY, rows[2].id), rows[2].price)
    T.eq(me.glimmer, 5000 - rows[2].price)
    T.eq(me.freeItems, 1, "he paid, so he keeps it")
    rows[2].sold = true
    T.deepEq(me.look(DAY), rows)
  end)

  T.it("works once for a piece a day", function()
    local me = player()
    local rows = me.look(DAY)
    me.buy(DAY, rows[1].id)
    refused(me, DAY, rows[1].id, "sold")
    refused(me, DAY, rows[1].id, "sold", true)
    T.eq(me.buy(DAY, rows[4].id), rows[4].price, "another piece of the day")
  end)

  T.it("asks for the whole price", function()
    local me = player()
    local row = me.look(DAY)[1]
    me.glimmer = row.price - 1
    refused(me, DAY, row.id, "glimmer")
    me.glimmer = row.price
    T.eq(me.buy(DAY, row.id), row.price)
    T.eq(me.glimmer, 0)
  end)

  T.it("knows only what shows today", function()
    local me = player()
    local shown = {}
    for _, row in ipairs(me.look(DAY)) do shown[row.id] = true end
    for _, entry in ipairs(me.pool) do
      if not shown[entry.id] then refused(me, DAY, entry.id, "gone") end
    end
    refused(me, DAY, 990099, "gone")
  end)

  -- keepers-path.md:224: "one free stall item".
  T.it("costs nothing with a free stall item, which is then used up", function()
    local me = player({ glimmer = 0 })
    me.freeItems = 1
    local rows = me.look(DAY)
    T.eq(me.buy(DAY, rows[1].id, true), 0)
    T.eq(me.freeItems, 0)
    T.eq(me.look(DAY)[1].sold, true)
    refused(me, DAY, rows[2].id, "glimmer", false)
    refused(me, DAY, rows[2].id, "glimmer", me.freeItems) -- a number is no choice of his, and 0 is true in Lua
  end)
end)

T.describe("The next day", function()
  T.it("brings other pieces, and every row is open again", function()
    local me = player()
    local old = me.look(DAY)
    for _, row in ipairs(old) do me.buy(DAY, row.id) end
    local rows = me.look(DAY + 1)
    for _, row in ipairs(rows) do T.eq(row.sold, false) end
    T.truthy(table.concat(ids(rows), " ") ~= table.concat(ids(old), " "), "another line-up")
    T.deepEq(me.state.bought, {})
  end)

  T.it("has begun for a purchase too, at a window that still shows the day before", function()
    local me = player({ pool = pool(3) })
    local rows = me.look(DAY)
    me.buy(DAY, rows[1].id)
    T.eq(me.buy(DAY + 1, rows[1].id), rows[1].price, "it is on sale again")
    me = player()
    local old, new = me.look(DAY), ids(Stall.today(Stall.newState(), DAY + 1, ctx()))
    local isNew = {}
    for _, id in ipairs(new) do isNew[id] = true end
    for _, row in ipairs(old) do
      if not isNew[row.id] then
        local cost, why = me.buy(DAY + 1, row.id)
        T.eq(cost, nil)
        T.eq(why, "gone")
        T.eq(me.state.day, DAY + 1)
        T.deepEq({ unpack(me.state.rows, 1, 4) }, new)
        T.deepEq({ me.state.bought, me.owned, me.freeItems }, { {}, {}, 0 }, "and nothing was given")
      end
    end
    T.eq(me.glimmer, 100000)
    T.deepEq(ids(me.look(DAY + 1)), new)
  end)
end)

T.describe("A clock that goes back", function()
  T.it("opens no sold row again, neither then nor on the day of the stock", function()
    local me = player()
    local row = me.look(DAY)[1]
    me.buy(DAY, row.id)
    local rows = me.look(DAY)
    T.deepEq(me.look(DAY - 1), rows)
    refused(me, DAY - 1, row.id, "sold")
    T.deepEq(me.look(DAY), rows)
    refused(me, DAY, row.id, "sold")
  end)

  T.it("leaves the stall open: a piece bought then is sold on the day of the stock too", function()
    local me = player()
    local rows = me.look(DAY)
    T.eq(me.buy(DAY - 1, rows[1].id), rows[1].price)
    rows[1].sold = true
    T.deepEq(me.look(DAY), rows)
    refused(me, DAY, rows[1].id, "sold")
  end)
end)

T.describe("The price", function()
  -- keepers-path.md:205: "Decorator's Eye: decor −5 % a rank (2)".
  local function priced(price, ranks)
    local c = ctx({ pool = { { id = 990001, kind = "model", price = price } },
      talents = ns.Talents.effects({ decoratorsEye = ranks }, 2) })
    return Stall.today(Stall.newState(), DAY, c)[1].price
  end

  T.it("falls by 5 % with each rank of Decorator's Eye", function()
    T.eq(priced(2000, 0), 2000)
    T.eq(priced(2000, 1), 1900)
    T.eq(priced(2000, 2), 1800)
  end)

  T.it("is cut to a whole number", function()
    T.eq(priced(250, 1), 237) -- 237.5
    T.eq(priced(255, 1), 242) -- 242.25
    T.eq(priced(59, 2), 53) -- 53.1
  end)

  -- 0.95 has no exact number in the computer, so a cut could take a Glimmer too much. Whole numbers all the way here.
  T.it("is exact for every price that K54 allows", function()
    local entry, state = { id = 990001, kind = "model" }, Stall.newState()
    for ranks = 0, 2 do
      local c = ctx({ pool = { entry }, talents = ns.Talents.effects({ decoratorsEye = ranks }, 2) })
      for price = 50, 5000 do
        entry.price = price
        local twentieths = price * (20 - ranks)
        T.eq(Stall.today(state, DAY, c)[1].price, (twentieths - twentieths % 20) / 20)
      end
    end
  end)

  T.it("is what a purchase takes and asks for", function()
    local me = player({ glimmer = 1800, talents = ns.Talents.effects({ decoratorsEye = 2 }, 2),
      pool = { { id = 990001, kind = "icon", price = 2000 } } })
    T.eq(me.buy(DAY, 990001), 1800)
    T.eq(me.glimmer, 0)
  end)

  T.it("asks for no talents", function()
    local c = ctx()
    c.talents = nil
    T.deepEq(Stall.today(Stall.newState(), DAY, c), Stall.today(Stall.newState(), DAY, ctx()))
  end)
end)

T.describe("A piece that left the pool", function()
  T.it("shows as gone in its own row, never as another piece, and cannot be bought", function()
    local me = player()
    local rows = me.look(DAY)
    me.buy(DAY, rows[3].id)
    for i = #me.pool, 1, -1 do
      if me.pool[i].id == rows[1].id or me.pool[i].id == rows[3].id then table.remove(me.pool, i) end
    end
    T.deepEq(me.look(DAY), { { id = rows[1].id, gone = true, sold = false }, rows[2],
      { id = rows[3].id, gone = true, sold = true }, rows[4] })
    refused(me, DAY, rows[1].id, "gone")
    refused(me, DAY, rows[1].id, "gone", true)
    refused(me, DAY, rows[3].id, "gone")
    T.eq(me.buy(DAY, rows[2].id), rows[2].price)
  end)
end)

T.describe("The pool", function()
  -- gdd.md:519: the Booty Bay docks are the one set with the stall as its source. The first three ids are its table's.
  T.it("is the decor whose source is the stall: the Booty Bay docks and ten more pieces, from rung 2 on", function()
    local REAL = { 189093, 189092, 189091, 201490, 200952, 219372, 195179, 201292, 200819, 200822, 194204, 189085, 189086 }
    local entries, sizes = Stall.pool(ns.DecorData, 2), {}
    T.deepEq(ids(entries), REAL)
    for _, entry in ipairs(entries) do
      T.eq(entry, ns.DecorData.byID[entry.id])
      sizes[entry.size] = true
    end
    T.deepEq(sizes, { small = true, medium = true, large = true }, "something for each purse")
    T.deepEq(ids(Stall.pool(ns.DecorData, 7)), REAL)
    T.deepEq(Stall.pool(ns.DecorData, 1), {})
  end)

  T.it("leaves out a piece that has no id yet, and one of a later rung", function()
    local decor = { rows = {
      { id = 990001, kind = "model", price = 100, source = "stall", rung = 2 },
      { held = true, kind = "model", source = "stall", rung = 2 },
      { id = 990002, kind = "model", price = 100, source = "postcard", rung = 2 },
      { id = 990003, kind = "model", price = 100, source = "stall", rung = 3 },
    } }
    T.deepEq(ids(Stall.pool(decor, 2)), { 990001 })
    T.deepEq(ids(Stall.pool(decor, 3)), { 990001, 990003 })
  end)

  T.it("sells with the real pieces", function()
    local me = player({ pool = Stall.pool(ns.DecorData, 2) })
    local rows = me.look(DAY)
    T.eq(#rows, 4)
    for _, row in ipairs(rows) do T.eq(me.buy(DAY, row.id), ns.DecorData.byID[row.id].price) end
  end)

  -- owner-forks.md, V12: "things were exciting looking at the store each day". The three pieces of the docks were the same each day.
  T.it("shows other real pieces than the day before, for sixty days, and each of them in that time", function()
    local real = Stall.pool(ns.DecorData, 2)
    for _, seed in ipairs({ 1, SEED, 4294967295 }) do
      local state, shown, before = Stall.newState(), {}, nil
      for day = DAY, DAY + 59 do
        local today = ids(Stall.today(state, day, ctx({ seed = seed, pool = real })))
        for _, id in ipairs(today) do shown[id] = true end
        table.sort(today)
        local pieces = table.concat(today, " ")
        T.truthy(pieces ~= before, "account " .. seed .. ", day " .. day .. ": " .. pieces .. " again")
        before = pieces
      end
      for _, entry in ipairs(real) do T.truthy(shown[entry.id], "account " .. seed .. " never saw " .. entry.id) end
    end
  end)

  -- Every buyer comes through the point where just as many pieces are new to him as the stall has slots.
  T.it("changes on most days however many of its pieces the player owns", function()
    local real = Stall.pool(ns.DecorData, 2)
    for _, talents in ipairs({ {}, { stallSlots = 1 } }) do
      for owns = 0, #real do
        local state, same, before, shown = Stall.newState(), 0, nil, {}
        local owned = {}
        for i = 1, owns do owned[real[i].id] = 1 end
        for day = DAY, DAY + 59 do
          local today = ids(Stall.today(state, day, ctx({ seed = SEED, pool = real, owned = owned, talents = talents })))
          for _, id in ipairs(today) do shown[id] = true end
          table.sort(today)
          local pieces = table.concat(today, " ")
          same, before = same + (pieces == before and 1 or 0), pieces
        end
        local where = owns .. " owned, " .. (talents.stallSlots or 0) .. " more slot"
        T.truthy(same <= 20, where .. ": the same on " .. same .. " of 60 days")
        for i = owns + 1, #real do T.truthy(shown[real[i].id], where .. ": never saw " .. real[i].id) end
      end
    end
  end)

  T.it("leaves no slot empty while there is a piece for it, however many of them the player owns", function()
    for size = 4, 7 do
      for owns = 0, size do
        local owned = {}
        for i = 1, owns do owned[990000 + i] = 1 end
        for day = DAY, DAY + 9 do
          local c = ctx({ pool = pool(size), owned = owned, talents = { stallSlots = 1 } })
          T.eq(#Stall.today(Stall.newState(), day, c), math.min(size, 5), size .. " pieces, " .. owns .. " owned")
        end
      end
    end
  end)

  -- docs/design/milestone-readiness.md:63-65: rung 2 opens the offers of all levels that rung 1 passed at once.
  T.it("has a keepsake for each of the ten milestone offers that open at once, and none twice", function()
    local pools = { keepsake = Stall.pool(ns.DecorData, 2), provision = ns.Offers.PROVISIONS }
    T.eq(ns.Offers.checkPools(pools), true)
    for _, seed in ipairs({ 1, SEED, 4294967295 }) do
      local offers, kept = ns.Offers.newState(), {}
      T.eq(#ns.Offers.openEarned(offers, 50, { account = seed, rung = 2, owned = {}, pools = pools }), 10)
      for level, offer in pairs(offers) do
        T.truthy(offer.k, "account " .. seed .. " has no keepsake at " .. level)
        T.eq(kept[offer.k], nil, "account " .. seed .. " has a piece twice")
        kept[offer.k] = true
        T.eq(ns.DecorData.byID[offer.k].source, "stall")
      end
    end
  end)
end)

T.describe("What the stall never sells", function()
  local function raises(entry, pattern)
    local c, state = ctx(), Stall.newState()
    c.pool[7] = entry
    T.raises(function() Stall.today(state, DAY, c) end, pattern)
    T.raises(function() Stall.buy(state, DAY, 990001, c) end, pattern)
    T.deepEq(state, Stall.newState())
  end

  -- gdd.md:710 and owner-forks.md:100-101. Food and companions are the Supply window's.
  T.it("is a fish, roe, odds, or anything else that is no decor: such a pool is an error", function()
    for _, kind in ipairs({ "fish", "roe", "odds", "food", "companion" }) do
      raises({ id = 990099, kind = kind, price = 100 }, "990099 is no decor: " .. kind)
    end
    raises({ id = 990099, price = 100 }, "990099 is no decor: nil")
  end)

  -- K54, gdd.md:233.
  T.it("is a piece without a price from 50 to 5,000: such a pool is an error too", function()
    for _, price in ipairs({ 49, 5001, 0, -100, 0 / 0 }) do
      raises({ id = 990099, kind = "model", price = price }, "990099 has no price")
    end
    raises({ id = 990099, kind = "model" }, "990099 has no price")
    local c = ctx({ pool = { { id = 990001, kind = "model", price = 50 }, { id = 990002, kind = "model", price = 5000 } } })
    T.eq(#Stall.today(Stall.newState(), DAY, c), 2)
  end)

  T.it("is a piece with an id that no save can hold", function()
    for _, id in ipairs({ -1, 1.5, 2 ^ 53, true }) do raises({ id = id, kind = "model", price = 100 }, "no id: ") end
    raises({ kind = "model", price = 100 }, "no id: nil")
  end)

  T.it("is a pool with a gap, which would hide what lies behind it", function()
    local long, short = pool(20), { [1] = pool(1)[1], [3] = { id = 990099, kind = "fish", price = 100 } }
    long[7] = nil
    for _, entries in ipairs({ long, short }) do
      T.raises(function() Stall.today(Stall.newState(), DAY, ctx({ pool = entries })) end, "the pool has a gap")
    end
  end)

  T.it("is the same piece twice", function()
    raises({ id = 990001, kind = "model", price = 100 }, "990001 is in the pool twice")
  end)
end)

T.describe("A damaged stall", function()
  -- A stall of today with a sold piece, as a save has it, then with the damage done to it.
  local function damaged(damage)
    local me = player()
    me.buy(DAY, me.look(DAY)[2].id)
    me.before = ns.Util.deepCopy(me.state)
    damage(me.state)
    return me
  end

  local function mends(damage, expected, notes)
    local me = damaged(damage)
    T.deepEq(Stall.repair(me.state), notes)
    expected(me.before)
    T.deepEq(me.state, me.before)
    T.deepEq(Stall.repair(me.state), {}, "the second repair")
    return me
  end

  T.it("is left alone when it is none: new, or in the middle of a day", function()
    local new = Stall.newState()
    T.deepEq(Stall.repair(new), {})
    T.deepEq(new, Stall.newState())
    mends(function() end, function() end, {})
  end)

  T.it("keeps what a later rung saved in it", function()
    local me = damaged(function(state) state.later = { 1, "x" } end)
    T.deepEq(Stall.repair(me.state), {})
    T.deepEq(me.state.later, { 1, "x" })
  end)

  T.it("knows the ids of both kinds of decor", function()
    local state = { day = DAY, rows = { "icon:990002", 990001 }, bought = { ["icon:990002"] = true } }
    T.deepEq(Stall.repair(state), {})
    T.deepEq(state, { day = DAY, rows = { "icon:990002", 990001 }, bought = { ["icon:990002"] = true } })
  end)

  T.it("draws the day anew when nobody knows which day it was", function()
    for _, day in ipairs({ -1, 0.5, 2 ^ 53, 1 / 0, 0 / 0, "20800", false }) do
      local me = damaged(function(state) state.day = day end)
      T.deepEq(Stall.repair(me.state), { "stall.day was damaged: now 0" })
      T.eq(me.state.day, 0)
      T.eq(#me.look(DAY), 4)
      T.eq(me.state.day, DAY)
      T.deepEq(me.state.bought, {})
    end
    local me = damaged(function(state) state.day = nil end)
    T.deepEq(Stall.repair(me.state), { "stall.day was damaged: now 0" })
    T.eq(me.state.day, 0)
  end)

  -- So no other piece moves up into a slot that it was not in.
  T.it("is empty until the next day when anything is wrong with its rows", function()
    local function drops(damage)
      local me = mends(damage, function(state) state.rows = {} end, { "stall.rows was damaged: now empty" })
      T.deepEq(me.look(DAY), {})
      T.eq(#me.look(DAY + 1), 4)
    end
    for _, rows in ipairs({ 7, "rows", false }) do drops(function(state) state.rows = rows end) end
    drops(function(state) state.rows = nil end)
    for _, junk in ipairs({ 1.5, -1, 0 / 0, true, { 990001 } }) do drops(function(state) state.rows[3] = junk end) end
    drops(function(state) state.rows[3] = nil end)
    drops(function(state) state.rows[3] = state.rows[1] end)
    drops(function(state) state.rows.x = 990001 end)
    drops(function(state) state.rows[0] = 990001 end)
  end)

  T.it("opens no sold row again while anything is left of it", function()
    for _, value in ipairs({ 1, "true", false }) do
      local me = damaged(function(state)
        for id in pairs(state.bought) do state.bought[id] = value end
      end)
      T.deepEq(Stall.repair(me.state), {})
      T.eq(me.look(DAY)[2].sold, true)
    end
    local me = mends(function(state) state.bought = 1 end, function(state) state.bought = {} end,
      { "stall.bought was damaged: now empty" })
    T.eq(me.look(DAY)[2].sold, false)
  end)
end)
