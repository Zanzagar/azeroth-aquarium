-- The stall: a few pieces of decor for Glimmer, others each server day. Pure.
-- Implements docs/design/owner-forks.md#decided-defaults-audit-2026-12-08, V12: "The stall rotates daily again, with the
-- Stallholder talent". The rules are docs/design/gdd.md:710, K54 and docs/design/keepers-path.md:205 and :224 (kp below).
-- A visit earns nothing and a missed day costs nothing (docs/design/brief.md:111-112): the save has today's stock and no more.
--
-- state is the saved `stall`: { day = the server day of its stock, rows = the ids of the day's pieces in their order,
-- bought = { [id] = true } }. rows also holds the piece that only Stallholder's slot shows, so that the talent learned in
-- mid-day adds a row and moves none. The day's first look draws the stock, and it stands until a later day: neither a piece
-- that the player gets nor a change of the pool moves it. A day before state.day is that of a clock gone back: the stall
-- goes on with the stock it has, and sells it, until a later day than state.day comes.
-- Nothing here touches the wallet, a free stall item or the player's pieces. The caller answers for ns.readOnly.
-- ctx = { seed = the save's `seed`, pool = what Stall.pool gives, owned = { [id] = how many }, as aquarium.decor has it,
--   talents = what ns.Talents.effects gives, nil for none, glimmer = what is in the wallet,
--   free = true when the player chose to pay with a free stall item (kp:224) }
--   Stall.newState()                -> a stall that nobody has looked at yet
--   Stall.pool(decor, rung)         -> the pieces it can sell once that rung has shipped. decor: ns.DecorData
--   Stall.today(state, day, ctx)    -> { { id, price, sold }, ... }, the caller's own. day: ns.Clock.day. A row whose piece
--       has left the pool is { id, sold, gone = true }. Empty, with nothing saved, on a day that no save can hold,
--       and on a new day while there is no seed: it is 0 until the first login writes it
--   Stall.buy(state, day, id, ctx)  -> the cost, which the caller takes from the wallet; or 0 and "free", and he takes the
--       free item instead. Either way he then gives the piece. Or nil and a reason: "gone" (no such piece shows today,
--       whatever the window still says), "sold" or "glimmer". It is a look as well: after a reset it opens the new day,
--       bought or not. A refusal changes nothing else
--   Stall.repair(state)             -> notes
-- A pool with anything but decor in it is a mistake in our data, and an error in today and buy.
local _, ns = ...

local Stall = {}
ns.Stall = Stall

-- TUNABLE [T]: what no document gives. Three rules of the same kind are at price, draw and Stall.today.
local TUNE = {
  slots = 4, -- kp:205 only says that Stallholder adds one. The merchant window has places for ten (ui-style.md:299)
}

function Stall.newState() return { day = 0, rows = {}, bought = {} } end

function Stall.pool(decor, rung)
  local entries = {}
  for _, piece in ipairs(decor.rows) do
    if piece.source == "stall" and piece.rung <= rung and not piece.held then entries[#entries + 1] = piece end
  end
  return entries
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

local function isId(v) return type(v) == "string" or sound(v) end

-- How many entries a table has. A list with a gap has more than ipairs finds.
local function size(t)
  local n = 0
  for _ in pairs(t) do n = n + 1 end
  return n
end

-- The kinds of ns.DecorData, and the only ones for sale: never a fish, roe or odds (gdd.md:710, owner-forks.md:100-101).
local SELLS = { model = true, icon = true }

-- [T] K54's price less Decorator's Eye is cut to a whole number, in the player's favour. No document says how it is rounded.
local function price(entry, talents) return math.floor(entry.price * (1 + (talents.decorCostShare or 0))) end

-- The price of each piece in the pool: { [id] = Glimmer }.
local function pricesOf(pool, talents)
  local prices, K54 = {}, ns.K.K54
  for i = 1, size(pool) do
    local entry = pool[i]
    if not entry then error("Stall: the pool has a gap") end
    local id = tostring(entry.id)
    if not isId(entry.id) then error("Stall: a piece has no id: " .. id) end
    if not SELLS[entry.kind] then error("Stall: " .. id .. " is no decor: " .. tostring(entry.kind)) end
    local isPriced = entry.price and entry.price >= K54.min and entry.price <= K54.max
    if not isPriced then error("Stall: " .. id .. " has no price of K54") end
    if prices[entry.id] then error("Stall: " .. id .. " is in the pool twice") end
    prices[entry.id] = price(entry, talents)
  end
  return prices
end

-- The slots of a player who has every rank of Stallholder.
local function mostSlots()
  local most = TUNE.slots
  for _, node in ipairs(ns.TalentsData.nodes) do
    if node.effect == "stallSlots" then most = most + node.ranks * node.perRank end
  end
  return most
end

-- The stock of a day, from the account and the day (gdd.md:738). [T] What the player owns comes last, so a new piece shows while
-- there is one. But where all the new ones would just fit into the slots, one of them waits for another day, if he owns enough to
-- fill its place: else the stall would show the same pieces each day until he buys one (V12: "looking at the store each day").
-- Among the new pieces each is as likely as the others, and so is each among his own.
local function draw(state, day, ctx)
  local new, owned = {}, {}
  for _, entry in ipairs(ctx.pool) do
    local list = (ctx.owned[entry.id] or 0) > 0 and owned or new
    list[#list + 1] = entry.id
  end
  local rng, most = ns.Rolls.newStream(ns.Rolls.seedFrom("stall", ctx.seed, day)), mostSlots()
  local waits = #new >= TUNE.slots and #new <= most and #new + #owned > most
  local rows = ns.Rolls.sample(rng, new, waits and #new - 1 or most)
  for _, id in ipairs(ns.Rolls.sample(rng, owned, most - #rows)) do rows[#rows + 1] = id end
  state.day, state.rows, state.bought = day, rows, {}
end

-- [T] A respec that takes Stallholder back closes its slot at once, but a piece that was bought there still shows, sold.
function Stall.today(state, day, ctx)
  local talents = ctx.talents or {}
  local prices, slots, rows = pricesOf(ctx.pool, talents), TUNE.slots + (talents.stallSlots or 0), {}
  local isNew = sound(day) and day > state.day
  if not sound(day) or isNew and ctx.seed == 0 then return rows end
  if isNew then draw(state, day, ctx) end
  for i, id in ipairs(state.rows) do
    local sold = state.bought[id] ~= nil
    if i <= slots or sold then
      rows[#rows + 1] = { id = id, price = prices[id], sold = sold, gone = not prices[id] or nil }
    end
  end
  return rows
end

function Stall.buy(state, day, id, ctx)
  local isFree = ctx.free == true
  for _, row in ipairs(Stall.today(state, day, ctx)) do
    if row.id == id and not row.gone then
      if row.sold then return nil, "sold" end
      if not isFree and ctx.glimmer < row.price then return nil, "glimmer" end
      state.bought[id] = true
      if isFree then return 0, "free" end
      return row.price
    end
  end
  return nil, "gone"
end

-- Whether it is a list of pieces and nothing else, each in it once.
local function isStock(rows)
  if type(rows) ~= "table" then return false end
  local seen = {}
  for i = 1, size(rows) do
    local id = rows[i]
    if not isId(id) or seen[id] then return false end
    seen[id] = true
  end
  return true
end

-- Mends a stall out of a save where it stands. Returns a list of notes, empty when nothing was wrong. It grants nothing: a stock
-- with anything wrong in it is dropped, and the stall is empty until the next day. What is left of a sold row keeps it sold. Only
-- when nobody knows the day of the stock does the next look draw it anew.
function Stall.repair(state)
  local notes = {}
  local function mend(field, value, now)
    state[field] = value
    notes[#notes + 1] = "stall." .. field .. " was damaged: now " .. now
  end
  if not sound(state.day) then mend("day", 0, "0") end
  if not isStock(state.rows) then mend("rows", {}, "empty") end
  if type(state.bought) ~= "table" then mend("bought", {}, "empty") end
  return notes
end
