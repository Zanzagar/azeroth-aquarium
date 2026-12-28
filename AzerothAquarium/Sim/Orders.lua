-- Orders: three weekly ones, and a daily one that banks up to three days. Pure.
-- Implements docs/design/owner-forks.md#decided-orders-cadence-2026-12-01: "Weekly + 1 banked daily". Rules:
-- docs/design/gdd.md:453, and K29 in Data/Constants.lua. What an order can ask for is Data/Orders.lua.
-- state is the saved `orders` (gdd.md:758): { weekly = { week, list }, daily = { day, list } }, each list with up to three
--   { t = the template's id, page = its page or nil, item = its species or nil, target, n = how far it is, done, paid }.
-- The caller answers for ns.readOnly. It calls roll at login, at a level-up and at each new day, before the events of that day,
-- and pays out what comes back at once: roll keeps no note of it. Calling it more often changes nothing. Neither does a week or
-- a day before the saved one.
--   Orders.newState()             -> the state before the first order
--   Orders.roll(state, now, ctx)  -> late payouts, a list of { glimmer, xp }: for done orders that nobody claimed in time
--       now = { week, day }: the numbers of the server's week and day, 0 when unknown
--       ctx = { seed = the account's, level = the Keeper's, rung = the one that has shipped,
--               pages = { { id, stars, caught = { species caught there, ... } }, ... }, those that the account has visited }
--   Orders.event(state, ev)       -> the orders that it finished, a list of the saved tables themselves
--       ev = { act = "catch", item = the species, page = the page's id or nil, grade }, one a fish
--         or { act = "star", page, stars = how many it has now }, { act = "hatch" }, one a fry, { act = "feed" }, one a meal
--   Orders.claim(state, cadence, index) -> { glimmer, xp }, or nil when there is nothing to claim there
--   Orders.banked(state)          -> how many dailies are open, of K29.daily.bankDays. It is no streak (ui-style.md:272)
--   Orders.repair(state)          -> notes. It mends the state where it stands, and grants nothing: an order that nobody
--       could finish goes, and so does the copy of a weekly one. A false number that could be true stays: nothing tells it.
--       An order whose template asks for less since an update is brought down to that, and stays unfinished if it was.
-- XP from an order goes straight to the Keeper (docs/design/keepers-path.md:125), never through the Wayfarer bank.
local _, ns = ...

local Orders = {}
ns.Orders = Orders

local ipairs, pairs, type = ipairs, pairs, type
local floor, huge, min, sort = math.floor, math.huge, math.min, table.sort

function Orders.newState()
  return { weekly = { week = 0, list = {} }, daily = { day = 0, list = {} } }
end

-- Orders that share a mark would ask for much the same: three weekly ones never do. [T] No document says how they differ.
local function mark(t, page) return t .. ":" .. (page or "") end

-- Whether an order may name this item. A seasonal fish is away for half the year (docs/research/forever-fishing.md:361-362).
-- [T] Only a fish that Data/Species.lua knows: nothing else here tells a new fish from junk.
local function canName(item)
  local species, bloated, known = ns.Species.of(item)
  return known and not bloated and not species.seasonal and not species.court
end

-- Calls add(page, item) for each thing that an order of this template could name now, or add() once if it names nothing.
local function choices(row, ctx, add)
  if not row.needs then return add() end
  for _, page in ipairs(ctx.pages) do
    if row.needs == "page" then
      add(page.id)
    elseif row.needs == "species" then
      for _, item in ipairs(page.caught) do
        if canName(item) then add(page.id, item) end
      end
    elseif page.stars < row.stars then
      return add()
    end
  end
end

-- One order, unlike any of those marked in `standing`, or nil when there is none to give. Every draw has a stream of its own.
-- [T] Each template is as likely as the others, and so is each thing that it can name.
local function draw(ctx, cadence, when, i, standing)
  local ids, pools = {}, {}
  for _, row in ipairs(ns.OrdersData.list) do
    if row.cadence == cadence and row.rung <= ctx.rung then
      local keys, named = {}, {}
      choices(row, ctx, function(page, item)
        local key = (page or "") .. ":" .. (item or "")
        if standing[mark(row.id, page)] or named[key] then return end
        keys[#keys + 1], named[key] = key, { page = page, item = item }
      end)
      sort(keys) -- the caller's lists may come in any order
      if #keys > 0 then ids[#ids + 1], pools[row.id] = row.id, { keys = keys, named = named, target = row.target } end
    end
  end
  local rng = ns.Rolls.newStream(ns.Rolls.seedFrom("order", ctx.seed, cadence, when, i))
  local t = ns.Rolls.sample(rng, ids, 1)[1]
  if not t then return nil end
  local pool = pools[t]
  local named = pool.named[ns.Rolls.sample(rng, pool.keys, 1)[1]]
  return { t = t, page = named.page, item = named.item, target = pool.target, n = 0, done = false, paid = false }
end

-- The week's orders, or nil while there are not enough different ones to give. [T] Then the week waits for them: an account
-- without a visited page would lose those that are missing until the next week.
local function drawWeek(ctx, week)
  local list, standing = {}, {}
  for i = 1, ns.K.K29.weekly.count do
    local order = draw(ctx, "weekly", week, i, standing)
    if not order then return nil end
    list[i], standing[mark(order.t, order.page)] = order, true
  end
  return list
end

-- Adds to the open dailies one for each day since `last`, oldest first, while there is room: what a player who looks in every
-- day gets. The first ever is today's alone. [T] A new one is unlike the open ones, unless there is nothing else to give.
local function drawDays(ctx, open, last, day)
  local from = last == 0 and day or last + 1
  local room = ns.K.K29.daily.bankDays - #open
  for when = from, min(day, from + room - 1) do
    local standing = {}
    for _, order in ipairs(open) do standing[mark(order.t, order.page)] = true end
    open[#open + 1] = draw(ctx, "daily", when, 1, standing) or draw(ctx, "daily", when, 1, {})
  end
end

local function payOf(cadence)
  local row = ns.K.K29[cadence]
  return { glimmer = row.glimmer, xp = row.xp }
end

-- Returns the open orders of a list. What nobody claimed of the done ones is paid into `late`.
local function settle(list, cadence, late)
  local open = {}
  for _, order in ipairs(list) do
    if not order.done then
      open[#open + 1] = order
    elseif not order.paid then
      late[#late + 1] = payOf(cadence)
    end
  end
  return open
end

function Orders.roll(state, now, ctx)
  local late, weekly, daily = {}, state.weekly, state.daily
  if now.week < weekly.week or now.day < daily.day then return late end -- the clock went back, or nobody knows the time
  -- Orders whose week or day is 0 lost it to damage. They count as those of now: new ones would pay for it a second time.
  if weekly.week == 0 and #weekly.list > 0 then weekly.week = now.week end
  if daily.day == 0 and #daily.list > 0 then daily.day = now.day end
  -- Until both are there nothing is drawn, and the week or day is not taken as seen. The seed is 0 only before the first
  -- login writes it (docs/design/living-barrel.md section 7).
  local ready = ctx.level >= ns.K.K29.fromKeeper and ctx.seed ~= 0
  -- Everything is drawn before anything is saved: a draw that raised in between would cost what the old orders earned.
  local week, days
  if now.week > weekly.week then
    settle(weekly.list, "weekly", late) -- an unfinished one goes with its week
    week = ready and drawWeek(ctx, now.week) or {}
  end
  if now.day > daily.day then
    -- [T] A done daily is settled as a weekly one is: held until its claim, it would take a new day's place.
    days = settle(daily.list, "daily", late)
    if ready then drawDays(ctx, days, daily.day, now.day) end
  end
  if week then
    weekly.list = week
    if #week > 0 then weekly.week = now.week end -- a week without orders still waits for them
  end
  if days then
    daily.list = days
    if ready then daily.day = now.day end
  end
  return late
end

-- A catch without a grade is no fish (docs/design/living-barrel.md section 2).
local function counts(order, ev)
  local row = ns.OrdersData.byID[order.t]
  return row.act == ev.act and (ev.act ~= "catch" or ev.grade ~= nil)
    and (not order.page or order.page == ev.page) and (not order.item or order.item == ev.item)
    and (not row.grade or ev.grade >= row.grade) and (not row.stars or ev.stars == row.stars)
end

function Orders.event(state, ev)
  local finished = {}
  for _, cadence in ipairs({ "weekly", "daily" }) do
    for _, order in ipairs(state[cadence].list) do
      if not order.done and counts(order, ev) then
        order.n = order.n + 1
        if order.n >= order.target then
          order.done = true
          finished[#finished + 1] = order
        end
      end
    end
  end
  return finished
end

function Orders.claim(state, cadence, index)
  local order = state[cadence] and state[cadence].list[index]
  if not order or not order.done or order.paid then return nil end
  order.paid = true
  return payOf(cadence)
end

function Orders.banked(state)
  local open = 0
  for _, order in ipairs(state.daily.list) do
    if not order.done then open = open + 1 end
  end
  return open
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == floor(v) end

-- Whether anybody could finish it: a template of this cadence, which names a page or species that there is if it has to, and
-- nothing else.
local function canBeDone(order, cadence)
  local row = type(order) == "table" and ns.OrdersData.byID[order.t]
  if not row or row.cadence ~= cadence then return false end
  local item = row.needs == "species"
  local page = item or row.needs == "page"
  if page and not ns.Pages.byID[order.page] or not page and order.page ~= nil then return false end
  return item and canName(order.item) or not item and order.item == nil
end

function Orders.repair(state)
  local notes = {}
  local function mend(t, field, value, path)
    t[field] = value
    local text = type(value) == "table" and "a new one" or tostring(value)
    notes[#notes + 1] = path .. "." .. field .. " was damaged: now " .. text
  end

  -- Marks go by what the others prove: a paid order was done, and a done one is at its target. Whether a done one was paid
  -- is lost with its mark, so it counts as paid. An update can lower what a template asks: a sound count stays then, one short
  -- of the new target at most, so that only an event finishes the order.
  local function mendOrder(order, path)
    local target = ns.OrdersData.byID[order.t].target
    -- What the order asked for while it counted, and so what its count is held against. Nobody knows a lost one.
    local asked = sound(order.target) and order.target > 0 and order.target or huge
    if asked > target then mend(order, "target", target, path) end
    if type(order.done) ~= "boolean" then
      mend(order, "done", order.paid == true or sound(order.n) and order.n == asked, path)
    elseif order.paid == true and not order.done then
      mend(order, "done", true, path)
    end
    if type(order.paid) ~= "boolean" then mend(order, "paid", order.done, path) end
    if order.done then
      if order.n ~= order.target then mend(order, "n", order.target, path) end
    elseif not sound(order.n) or order.n >= asked then
      mend(order, "n", 0, path)
    elseif order.n >= order.target then
      mend(order, "n", order.target - 1, path)
    end
  end

  local new = Orders.newState()
  for _, part in ipairs({ { "weekly", "week", ns.K.K29.weekly.count }, { "daily", "day", ns.K.K29.daily.bankDays } }) do
    local cadence, number, most = part[1], part[2], part[3]
    if type(state[cadence]) ~= "table" then mend(state, cadence, new[cadence], "orders") end
    local book, path = state[cadence], "orders." .. cadence
    if not sound(book[number]) then mend(book, number, 0, path) end
    if type(book.list) ~= "table" then mend(book, "list", {}, path) end
    local kept, places, others, gap, moved = {}, {}, 0, false, false
    for _ in pairs(book.list) do others = others + 1 end
    for i = 1, most do
      local order = book.list[i]
      if order == nil then
        gap = true
      else
        others, moved = others - 1, moved or gap
        local sane = canBeDone(order, cadence)
        if sane then mendOrder(order, path .. ".list." .. i) end
        -- Two weekly ones alike are one and its copy, and the copy would pay again.
        local key = sane and cadence == "weekly" and mark(order.t, order.page)
        local twin = key and places[key]
        if sane and not twin then
          kept[#kept + 1] = order
          if key then places[key] = #kept end
        else
          if twin and order.paid then kept[twin] = order end
          notes[#notes + 1] = path .. ".list." .. i .. " was damaged: now gone"
        end
      end
    end
    if moved or others > 0 then
      notes[#notes + 1] = path .. ".list had orders out of place: now " .. #kept .. " of them"
    end
    book.list = kept
  end
  return notes
end
