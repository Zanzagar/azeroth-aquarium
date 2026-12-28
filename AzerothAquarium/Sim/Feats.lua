-- Feats: one list of achievements, their points, the 19 point milestones and the XP a Feat pays. Pure.
-- Implements docs/design/brief.md#decided-lean-ups-2026-12-01: "Tidemarks fold into Feats. One WoW-style achievement list with
-- titles; no separate deed track." Rules: docs/design/feats.md (feats below) sections 2, 3.11, 4 and 10; K203 and K205 in ns.KP.
-- This file knows no single Feat: the list and what each asks for are Data/Feats.lua, and what is true now comes in as facts.
--
-- A row of the list: { id, key, cat, points, need, rung, retro, outside }
--   id: a whole number that never changes, for saves hold it. key: the name of its texts. rung: the rung that ships its content.
--   retro: true when it gets credit from before the install. outside: true when it scores but lies outside the reachable base.
--   need is one of these:
--     { fact = name, atLeast = n }      a count: facts[name] is a number, or nil for 0
--     { every = name, of = { keys } }   a list: facts[name] is { [key] = true }, or nil for none. No other mark counts
--     { all = { ids } }                 a meta: these Feats are earned
--     { any = { needs } }               one of several ways
--   A fact can be true for one moment only, such as that of a catch: an earned Feat is never taken back.
-- state is the saved `feats` (feats:503-513):
--   { v, earned = { [id] = { d = the server's day, r = true for credit from before the install, s = true when the old captures
--       brought it } }, crit = { [id] = { [index] = true } }, milestones = { [n] = the day it was crossed },
--     seen = { feats = { [id] = true }, milestone = the last one viewed }, track = up to 3 pinned ids, featured = up to 3 ids,
--     crest = an emblem's id or nil }
--   A day is 0 when nobody knew it. crit, featured and crest wait for their users: here only repair reads them.
--   s is not in feats:505: without it a later meta of such Feats would pay once the facts behind them are gone.
--   The save names no character (living-barrel.md section 7), so `by` and `retro` of feats:505 and :512, which hold
--   "First-Last", are not here. The marker of the credit that a character has had belongs in that character's own save.
-- The caller answers for ns.readOnly: evaluate, pin, view, viewMilestones and repair write.
--   Feats.newState()                  -> the state of an account without a Feat
--   Feats.repair(state)               -> notes. It mends the state where it stands and grants nothing. A Feat or a point
--       milestone whose record is damaged stays, with day 0, so that it never pays again. One whose key is gone, or that is
--       false, was never there.
--   Feats.check(rows)                 -> problems, a list of texts, empty for a sound list
--   Feats.evaluate(state, rows, facts, ctx) -> { earned = { ids }, xp, banked, milestones = { n, ... } }: what is new. xp goes to
--       the Keeper now, banked into the Wayfarer bank past its cap (ns.Bank.credit). The caller pays out both at once: the state
--       keeps no note of them. A part stands before its meta in earned. A fact of the wrong type raises, and nothing is saved.
--       ctx = { rung = the one that has shipped, day = the server's or nil,
--         retro = true:  credit from before the install. It judges only the rows marked for it, and all their XP is banked,
--         seeded = true: the facts are those of the old captures alone. What they meet is earned, but pays no XP. A meta is
--                        met by them only when they meet each of its parts, now or when it was earned }
--       A login looks in this order: seeded, then retro where this character has not had it, then plain. The plain look pays in
--       full for whatever the two before it left, so the seeded one comes at every login: a new rung or a longer list can bring
--       rows that the old captures meet.
--   Feats.points(state, rows)         -> the points of all that is earned
--   Feats.counts(state, rows)         -> { [cat] = { earned, total } }
--   Feats.progress(state, row, facts) -> have, need: the bar of its card
--   Feats.nextMilestone(state, rows, rung) -> n, at: the first point milestone not crossed and its points. After the last one:
--       nil, nil and the row of the nearest unearned meta, or nothing. rung as in ctx: a meta of a later one is passed over.
--   Feats.pin(state, id)              -> true, or false and "full" or "earned". For a pinned one it takes the pin away
--   Feats.view(state, id)             -> whether it was new. The player has looked at this Feat now
--   Feats.viewMilestones(state)       The player has looked at the point milestones now
local _, ns = ...

local Feats = {}
ns.Feats = Feats

local error, ipairs, pairs, tostring, type = error, ipairs, pairs, tostring, type
local floor, min = math.floor, math.min

local VERSION = 1 -- of the list, Data/Feats.lua (feats:504)
local MOST_PINS = 3 -- K213 (feats:559)
local MOST_FEATURED = 3 -- feats:491
local POINTS = { [0] = true, [5] = true, [10] = true, [25] = true, [50] = true } -- K201 (feats:547)

function Feats.newState()
  return { v = VERSION, earned = {}, crit = {}, milestones = {}, seen = { feats = {}, milestone = 0 }, track = {}, featured = {} }
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == floor(v) end
local function isID(v) return sound(v) and v > 0 end

-- A fact that the caller gave, or `none` where it gave none. A wrong type is a mistake in our own code, so it is told.
local function factOf(facts, name, none)
  local fact = facts[name]
  if fact == nil then return none end
  if type(fact) ~= type(none) then error("Feats: the fact " .. name .. " is a " .. type(fact), 0) end
  return fact
end

-- How far a need is: have of need, never past it. It is met when the two are the same, so a full bar and an earned Feat go
-- together. earned: { [id] = anything } of the Feats that count as earned. Of several ways the nearest one speaks.
local function tally(need, facts, earned)
  local have = 0
  if need.all then
    for _, id in ipairs(need.all) do
      if earned[id] then have = have + 1 end
    end
    return have, #need.all
  elseif need.every then
    local there = factOf(facts, need.every, {})
    for _, key in ipairs(need.of) do
      if there[key] == true then have = have + 1 end
    end
    return have, #need.of
  elseif need.any then
    local most
    for _, way in ipairs(need.any) do
      local h, n = tally(way, facts, earned)
      if not most or h / n > have / most then have, most = h, n end
    end
    return have, most
  end
  return min(factOf(facts, need.fact, 0), need.atLeast), need.atLeast
end

-- Where a Feat's XP goes, xp or banked. K203: at once for the six water categories, and into the bank for every other.
local function purse(cat, retro)
  for _, each in ipairs(ns.KP.K203.paidAtOnce) do
    if each == cat and not retro then return "xp" end
  end
  return "banked"
end

-- The first `most` entries of a list that are ids, each once, without those in `except`. Says whether the list was just that.
local function idList(list, most, except)
  local out, had, entries = {}, {}, 0
  for i = 1, most do
    local id = list[i]
    if isID(id) and not had[id] and not (except and except[id]) then
      out[#out + 1], had[id] = id, true
    end
  end
  local same = true
  for i, id in pairs(list) do
    entries = entries + 1
    if out[i] ~= id then same = false end
  end
  return out, same and entries == #out
end

function Feats.evaluate(state, rows, facts, ctx)
  local got = { earned = {}, xp = 0, banked = 0, milestones = {} }
  -- Everything is judged before anything is saved: a bad fact that raised in between would cost what was earned before it.
  local met = {}
  for id, record in pairs(state.earned) do
    -- The old captures alone have to meet a meta's parts too: those that were earned in play do not count for a seeded look.
    if record.s or not ctx.seeded then met[id] = true end
  end
  local again
  repeat -- until a round meets nothing new: a meta can stand before its parts
    again = false
    for _, row in ipairs(rows) do
      if not met[row.id] and row.rung <= ctx.rung and (row.retro or not ctx.retro) then
        local have, need = tally(row.need, facts, met)
        if have >= need then
          met[row.id], again = true, true
          if not state.earned[row.id] then got.earned[#got.earned + 1] = row.id end
          if not ctx.seeded then
            local to = purse(row.cat, ctx.retro)
            got[to] = got[to] + row.points * ns.KP.K203.xpPerPoint
          end
        end
      end
    end
  until not again
  local day = ctx.day or 0
  for _, id in ipairs(got.earned) do
    state.earned[id] = { d = day, r = ctx.retro and true or nil, s = ctx.seeded and true or nil }
  end
  if #got.earned > 0 then state.track = idList(state.track, MOST_PINS, state.earned) end
  local points = Feats.points(state, rows)
  for n, at in ipairs(ns.KP.K205.points) do
    if points >= at and not state.milestones[n] then
      state.milestones[n] = day
      got.milestones[#got.milestones + 1] = n
    end
  end
  return got
end

function Feats.points(state, rows)
  local sum = 0
  for _, row in ipairs(rows) do
    if state.earned[row.id] then sum = sum + row.points end
  end
  return sum
end

function Feats.counts(state, rows)
  local counts = {}
  for _, row in ipairs(rows) do
    local count = counts[row.cat] or { earned = 0, total = 0 }
    counts[row.cat] = count
    count.total = count.total + 1
    if state.earned[row.id] then count.earned = count.earned + 1 end
  end
  return counts
end

function Feats.progress(state, row, facts)
  local have, need = tally(row.need, facts, state.earned)
  if state.earned[row.id] then have = need end
  return have, need
end

-- How many Feats stand between the player and this meta: its unearned parts, and theirs where a part is a meta itself.
local function missing(state, meta, byID)
  local n = 0
  for _, id in ipairs(meta.need.all) do
    if not state.earned[id] then
      local part = byID[id]
      n = n + 1
      if part and part.need.all then n = n + missing(state, part, byID) end
    end
  end
  return n
end

-- TUNABLE [T]: feats:343 says "the nearest unearned meta" and not how near is counted. Here it is by Feats, for that is what the
-- player can count on the card; of two as near it is the first of the list.
function Feats.nextMilestone(state, rows, rung)
  for n, at in ipairs(ns.KP.K205.points) do
    if not state.milestones[n] then return n, at end
  end
  local byID, nearest, fewest = {}, nil, nil
  for _, row in ipairs(rows) do byID[row.id] = row end
  for _, row in ipairs(rows) do
    if row.need.all and not state.earned[row.id] and row.rung <= (rung or row.rung) then
      local n = missing(state, row, byID)
      if not fewest or n < fewest then nearest, fewest = row, n end
    end
  end
  return nil, nil, nearest
end

-- TUNABLE [T]: no document says what becomes of the pin of an earned Feat. It goes, for a pin is a goal (feats:473), and three
-- finished ones would leave no place for the next.
function Feats.pin(state, id)
  for i, each in ipairs(state.track) do
    if each == id then
      table.remove(state.track, i)
      return true
    end
  end
  if state.earned[id] then return false, "earned" end
  if #state.track >= MOST_PINS then return false, "full" end
  state.track[#state.track + 1] = id
  return true
end

function Feats.view(state, id)
  if not state.earned[id] or state.seen.feats[id] then return false end
  state.seen.feats[id] = true
  return true
end

function Feats.viewMilestones(state)
  for n in pairs(state.milestones) do
    if n > state.seen.milestone then state.seen.milestone = n end
  end
end

-- Whether v is a list with something in it, and without a gap.
local function isList(v)
  if type(v) ~= "table" then return false end
  local entries = 0
  for _ in pairs(v) do entries = entries + 1 end
  for i = 1, entries do
    if v[i] == nil then return false end
  end
  return entries > 0
end

-- Whether a need is exactly one of the four kinds and asks for something.
local function isNeed(need)
  if type(need) ~= "table" then return false end
  local kinds = 0
  for _, kind in ipairs({ "fact", "every", "all", "any" }) do
    if need[kind] ~= nil then kinds = kinds + 1 end
  end
  if kinds ~= 1 then return false end
  if need.fact ~= nil then return type(need.fact) == "string" and isID(need.atLeast) end
  if need.every ~= nil then return type(need.every) == "string" and isList(need.of) end
  if need.all ~= nil then return isList(need.all) end
  if not isList(need.any) then return false end
  for _, way in ipairs(need.any) do
    if not isNeed(way) then return false end
  end
  return true
end

-- Collects the facts that a need asks for, each with its kind, and the ids of the Feats, those of its several ways too.
local function asks(need, facts, ids)
  local name = need.fact or need.every
  if name then facts[#facts + 1] = { name = name, kind = need.fact and "count" or "list" } end
  for _, id in ipairs(need.all or {}) do ids[#ids + 1] = id end
  for _, way in ipairs(need.any or {}) do asks(way, facts, ids) end
  return facts, ids
end

-- feats:38-39: no Feat counts hours played, idle or watched, logins or days in a row. TUNABLE [T]: the words that give it away.
local TIME = { "hour", "hours", "minute", "minutes", "seconds", "day", "days", "time", "playtime", "played", "idle", "watched",
  "login", "logins", "log in", "log ins", "logged in", "logon", "logons", "session", "sessions", "streak", "in a row",
  "consecutive" }

-- A name such as nightsInARow is read as the words "nights in a row".
local function isAboutTime(fact)
  local words = fact:gsub("(%l)(%u)", "%1 %2"):gsub("(%u)(%u%l)", "%1 %2"):gsub("%A+", " "):lower()
  for _, each in ipairs(TIME) do
    if (" " .. words .. " "):find(" " .. each .. " ", 1, true) then return true end
  end
  return false
end

function Feats.check(rows)
  local problems, byID, keys, needs, kinds = {}, {}, {}, {}, {}
  local function say(row, text) problems[#problems + 1] = "Feat " .. tostring(row.id) .. ": " .. text end
  for _, row in ipairs(rows) do
    if not isID(row.id) then
      say(row, "its id is no whole number above 0")
    elseif byID[row.id] then
      say(row, "its id is there twice")
    else
      byID[row.id] = row
    end
    if type(row.key) ~= "string" or row.key == "" then
      say(row, "it has no key")
    elseif keys[row.key] then
      say(row, "its key is there twice")
    else
      keys[row.key] = true
    end
    if type(row.cat) ~= "string" or row.cat == "" then say(row, "it has no category") end
    if not POINTS[row.points or ""] then say(row, "it is worth " .. tostring(row.points) .. " points") end
    if not isID(row.rung) then say(row, "it has no rung") end
    if isNeed(row.need) then
      local facts, ids = asks(row.need, {}, {})
      needs[row] = ids
      for _, fact in ipairs(facts) do
        local name = fact.name
        kinds[name] = kinds[name] or fact.kind
        if kinds[name] ~= fact.kind then say(row, "its fact " .. name .. " is a " .. kinds[name] .. " elsewhere") end
        if isAboutTime(name) then say(row, "its fact " .. name .. " is about time") end
      end
    else
      say(row, "its need is none of the four kinds")
    end
  end

  -- Whether the way from this row through its parts leads to that id.
  local function leads(row, to, been)
    for _, id in ipairs(needs[row] or {}) do
      if id == to then return true end
      local part = byID[id]
      if part and not been[part] then
        been[part] = true
        if leads(part, to, been) then return true end
      end
    end
    return false
  end

  for _, row in ipairs(rows) do
    for _, id in ipairs(needs[row] or {}) do
      local part = byID[id]
      if not part then
        say(row, "it needs Feat " .. tostring(id) .. ", which is not in the list")
      else
        if isID(row.rung) and isID(part.rung) and part.rung > row.rung then
          say(row, "it comes before Feat " .. id .. ", which it needs")
        end
        if part.outside then say(row, "it needs Feat " .. id .. ", which lies outside the reachable base") end
      end
    end
    if leads(row, row.id, {}) then say(row, "it needs itself") end
  end
  return problems
end

function Feats.repair(state)
  local notes = {}
  local function mend(t, key, value, path)
    t[key] = value
    local text = type(value) == "table" and "a new one" or value == nil and "gone" or tostring(value)
    notes[#notes + 1] = path .. "." .. tostring(key) .. " was damaged: now " .. text
  end

  local new = Feats.newState()
  if not isID(state.v) then mend(state, "v", new.v, "feats") end
  for _, field in ipairs({ "earned", "crit", "milestones", "seen", "track", "featured" }) do
    if type(state[field]) ~= "table" then mend(state, field, new[field], "feats") end
  end
  if type(state.seen.feats) ~= "table" then mend(state.seen, "feats", {}, "feats.seen") end
  if not sound(state.seen.milestone) then mend(state.seen, "milestone", 0, "feats.seen") end
  if state.crest ~= nil and not isID(state.crest) then mend(state, "crest", nil, "feats") end

  for id, record in pairs(state.earned) do
    local path = "feats.earned." .. tostring(id)
    if not isID(id) or not record then
      mend(state.earned, id, nil, "feats.earned")
    elseif type(record) ~= "table" then
      mend(state.earned, id, { d = 0 }, "feats.earned")
    else
      if not sound(record.d) then mend(record, "d", 0, path) end
      for _, mark in ipairs({ "r", "s" }) do
        if record[mark] ~= nil and record[mark] ~= true then mend(record, mark, nil, path) end
      end
    end
  end
  for n, day in pairs(state.milestones) do
    if not isID(n) or not day then
      mend(state.milestones, n, nil, "feats.milestones")
    elseif not sound(day) then
      mend(state.milestones, n, 0, "feats.milestones")
    end
  end
  for id, mark in pairs(state.seen.feats) do
    if not isID(id) or mark ~= true then mend(state.seen.feats, id, nil, "feats.seen.feats") end
  end
  for id, marks in pairs(state.crit) do
    if not isID(id) or type(marks) ~= "table" then
      mend(state.crit, id, nil, "feats.crit")
    else
      for index, mark in pairs(marks) do
        if mark ~= true then mend(marks, index, nil, "feats.crit." .. id) end
      end
    end
  end
  for _, part in ipairs({ { "track", MOST_PINS, state.earned }, { "featured", MOST_FEATURED } }) do
    local field = part[1]
    local list, same = idList(state[field], part[2], part[3])
    if not same then notes[#notes + 1] = "feats." .. field .. " was damaged: now " .. #list .. " of them" end
    state[field] = list
  end
  return notes
end
