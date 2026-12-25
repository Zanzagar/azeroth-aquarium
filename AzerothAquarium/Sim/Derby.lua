-- Derby: a fishing derby on flat water that every receiver can check by itself.
-- Implements docs/design/owner-forks.md#decided-social-2026-12-01 (rules: gdd.md:577, gdd.md:606-607, K66).
-- Evidence: stub-verified only (tests/test_derby.lua).
-- Pure: the server's clock, the host's salt and the species' ranges come in as arguments. A derby is a table that lives
-- for its window and is never saved. What counts is worked out from all that was sent, never from the order it came in.
--   open({ host, salt, start, minutes, route }) -> derby, or nil and the field that is wrong. salt: any whole number from
--       0; start: server time in seconds; minutes: 30 or 60 (K66); route: "GUILD", "PARTY" or "RAID".
--   status(derby, now) -> "waiting" | "open" | "over"
--   weight(salt, sender, seq, item, { lo, hi, skew }) -> hundredths of a pound: what an angler's own client sends as w.
--       seq: his own number for the catch. Every fish he catches in the derby gets the next one, from 1.
--       skew: the exponent R1 rolls weights with. Only 2 gives every client the same bits, so any other is an error.
--   add(derby, sender, { { seq, item, at, w }, ... }, ctx) -> how many could be true, { { seq, reason }, ... } for the
--       rest: "malformed", "unknown", "window", "ceiling" or "weight"; without a seq "sender" or "batch" for a message
--       refused whole. ctx = { range = function(item) -> lo, hi, species; or nil for no fish we know; skew }: R1's
--       species table. species: what a Bloated fish counts as (gdd.md:271), else the item itself.
--       A catch that add refuses is as if it had never been sent: it uses up no number and no room in a burst.
--   refused(derby) -> { { sender, seq, reason }, ... }: "burst" or "number", which only the whole set can tell, so a
--       later message may still change it. What add refused is not in it.
--   table(derby) -> { { sender, fish, species, place }, ... }, best first
--   heaviest(derby) -> { sender, item, w, badge = "rolled" }, or nil
--   finishers(derby) -> a number; hash(derby) -> a whole number in [0, 2^32) for the END message
-- The words returned are keys; the text on screen comes from Locales.
local _, ns = ...

local Derby = {}
ns.Derby = Derby

local type, pairs, error, tostring, floor, sort = type, pairs, error, tostring, math.floor, table.sort

local MAX_INT = 9007199254740992 -- 2^53: whole numbers below it are exact, and are all Sim/Rolls hashes

-- GUILD, PARTY or RAID (gdd.md:592): Adapters/Comm sends to RAID once a party has become a raid.
local ROUTES = { GUILD = true, PARTY = true, RAID = true }

-- A whole number of at least lo.
local function whole(v, lo) return type(v) == "number" and v == floor(v) and v >= lo and v < MAX_INT end

local function lengthAllowed(minutes)
  local allowed = ns.K.K66.minutes
  for i = 1, #allowed do
    if minutes == allowed[i] then return true end
  end
  return false
end

function Derby.open(o)
  local host = ns.SocialModel.key(o.host)
  if not host then return nil, "host" end
  if not whole(o.salt, 0) then return nil, "salt" end
  if not whole(o.start, 0) then return nil, "start" end
  if not lengthAllowed(o.minutes) then return nil, "minutes" end
  if not ROUTES[o.route] then return nil, "route" end
  return { host = host, salt = o.salt, start = o.start, minutes = o.minutes, route = o.route, anglers = {} }
end

-- The first second after the derby.
local function finish(derby) return derby.start + derby.minutes * 60 end

function Derby.status(derby, now)
  if now < derby.start then return "waiting" end
  return now < finish(derby) and "open" or "over"
end

-- One skewed roll over the species' own range, from facts everybody has (gdd.md:606). Nothing else goes in: no skill,
-- pity, floor or Lunker. nil without a full name. The receiver compares it exactly, so the skew is a product and not
-- Rolls.skewed, whose pow may differ in the last bit between clients (Sim/Rolls.lua:35-37). Hence no exponent but 2.
function Derby.weight(salt, sender, seq, item, range)
  if range.skew ~= 2 then error("Derby.weight: the exponent must be 2, got " .. tostring(range.skew), 2) end
  local who, Rolls = ns.SocialModel.key(sender), ns.Rolls
  if not who then return nil end
  local u = Rolls.newStream(Rolls.seedFrom("derby", salt, who, seq, item))()
  return floor(range.lo + (range.hi - range.lo) * (u * u) + 0.5)
end

------------------------------------------------------------------------------------------------
-- What arrives.

-- The most catches a derby has room for: K66's three in three seconds, from the first second to the last. No honest
-- number is higher, so nobody can make us keep more than that.
local function mostCatches(derby)
  local K66 = ns.K.K66
  return floor(derby.minutes * 60 / K66.perSeconds) * K66.maxCatches
end

-- Why a catch can be refused by itself, or nil and what is kept of it. Looks at nothing that arrived before.
local function check(derby, who, c, ctx)
  if type(c) ~= "table" or not whole(c.seq, 1) or c.seq > mostCatches(derby) then return "malformed" end
  if not (whole(c.item, 1) and whole(c.at, 0) and whole(c.w, 1)) then return "malformed" end
  local lo, hi, species = ctx.range(c.item)
  if not lo then return "unknown" end
  if c.at < derby.start or c.at >= finish(derby) then return "window" end
  if c.w > hi then return "ceiling" end
  local own = Derby.weight(derby.salt, who, c.seq, c.item, { lo = lo, hi = hi, skew = ctx.skew })
  if c.w ~= own then return "weight" end -- weight() is the same number on every client (gdd.md:606)
  return nil, { seq = c.seq, item = c.item, at = c.at, w = c.w, species = species or c.item,
    mark = ns.Rolls.seedFrom(who, c.seq, c.item, c.at, c.w) }
end

-- How many catches a message holds: at most K67's five, in a list without holes (# would not see one); else nil.
local function batchSize(catches)
  if type(catches) ~= "table" then return nil end
  local n = 0
  for _ in pairs(catches) do n = n + 1 end
  if n > ns.K.K67.derby.batch then return nil end
  for i = 1, n do
    if catches[i] == nil then return nil end
  end
  return n
end

-- What we hold under one number: the catch, or a clash for good once two different ones have come (then neither counts
-- [T]). So the order of arrival leaves no trace, a resend changes nothing, and a number holds one catch at most. The
-- weight needs no look: check() keeps only the one that follows from the number and the item.
local function merged(held, c)
  if not held or held.item == c.item and held.at == c.at then return c end
  return { clash = true }
end

function Derby.add(derby, sender, catches, ctx)
  local who = ns.SocialModel.key(sender)
  if not who then return 0, { { reason = "sender" } } end
  local n = batchSize(catches)
  if not n then return 0, { { reason = "batch" } } end
  local kept, refusals = 0, {}
  for i = 1, n do
    local c = catches[i]
    local reason, own = check(derby, who, c, ctx)
    if reason then
      refusals[#refusals + 1] = { seq = type(c) == "table" and whole(c.seq, 1) and c.seq or nil, reason = reason }
    else
      local held = derby.anglers[who] or {}
      derby.anglers[who] = held
      held[own.seq] = merged(held[own.seq], own)
      kept = kept + 1
    end
  end
  return kept, refusals
end

------------------------------------------------------------------------------------------------
-- What it comes to.

local function byTime(a, b)
  if a.at ~= b.at then return a.at < b.at end
  return a.seq < b.seq
end

-- One angler's catches that count, by time and then number, and the ones that do not: { { seq, reason } }. A catch is
-- one too many when three that count came in the same three seconds.
local function settle(catches)
  local K66, list, good, bad = ns.K.K66, {}, {}, {}
  for seq, c in pairs(catches) do
    if c.clash then bad[#bad + 1] = { seq = seq, reason = "number" } else list[#list + 1] = c end
  end
  sort(list, byTime)
  for i = 1, #list do
    local c, third = list[i], good[#good - K66.maxCatches + 1]
    if third and c.at - third.at < K66.perSeconds then
      bad[#bad + 1] = { seq = c.seq, reason = "burst" }
    else
      good[#good + 1] = c
    end
  end
  return good, bad
end

function Derby.refused(derby)
  local out = {}
  for who, catches in pairs(derby.anglers) do
    local _, bad = settle(catches)
    for i = 1, #bad do out[#out + 1] = { sender = who, seq = bad[i].seq, reason = bad[i].reason } end
  end
  sort(out, function(a, b)
    if a.sender ~= b.sender then return ns.SocialModel.before(a.sender, b.sender) end
    return a.seq < b.seq
  end)
  return out
end

-- Two anglers' rows, better first: more fish, then more species, then the earlier last fish [T].
local function better(a, b)
  if a.fish ~= b.fish then return a.fish > b.fish end
  if a.species ~= b.species then return a.species > b.species end
  return a.last < b.last
end

-- The places rest on real-item facts alone; a rolled weight never earns one (gdd.md:607). Equal rows share a place and
-- the next one is skipped [T].
function Derby.table(derby)
  local rows = {}
  for who, catches in pairs(derby.anglers) do
    local good = settle(catches)
    if #good > 0 then
      local seen, species = {}, 0
      for i = 1, #good do
        local id = good[i].species
        if not seen[id] then seen[id], species = true, species + 1 end
      end
      rows[#rows + 1] = { sender = who, fish = #good, species = species, last = good[#good].at }
    end
  end
  sort(rows, function(a, b)
    if better(a, b) then return true end
    return not better(b, a) and ns.SocialModel.before(a.sender, b.sender)
  end)
  for i = 1, #rows do
    rows[i].place = i > 1 and not better(rows[i - 1], rows[i]) and rows[i - 1].place or i
  end
  for i = 1, #rows do rows[i].last = nil end
  return rows
end

-- The heaviest fish that counts, for a badge beside the table. Of equals the first: by time, name, then number.
function Derby.heaviest(derby)
  local best, by
  for who, catches in pairs(derby.anglers) do
    local good = settle(catches)
    for i = 1, #good do
      local c = good[i]
      if not best or c.w > best.w or c.w == best.w and (c.at < best.at
        or c.at == best.at and ns.SocialModel.before(who, by)) then
        best, by = c, who
      end
    end
  end
  return best and { sender = by, item = best.item, w = best.w, badge = "rolled" } or nil
end

-- How many anglers have at least one fish that counts (feats.md:243).
function Derby.finishers(derby) return #Derby.table(derby) end

-- What the END message carries (gdd.md:592), in [0, 2^32): two clients that hold the same derby and count the same
-- catches get the same number. A sum, so that no order matters.
function Derby.hash(derby)
  local h = ns.Rolls.seedFrom("derby-end", derby.host, derby.salt, derby.start, derby.minutes)
  for _, catches in pairs(derby.anglers) do
    local good = settle(catches)
    for i = 1, #good do h = (h + good[i].mark) % 4294967296 end
  end
  return h
end
