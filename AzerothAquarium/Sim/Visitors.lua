-- Visitors: creatures that drop by a chamber, their log, and the Lurker. Pure.
-- Implements docs/design/brief.md#decided-brief-2026-12-01, points 2 and 5: a virtual tank's mechanics, and a progression that expands
-- the tank. The rules are K30 and K63 (docs/design/gdd.md:209, :242) and docs/design/gdd.md:477, :541-543; who can come is
-- Data/Visitors.lua. A visitor is never owned, and nothing here touches a fish, the wallet or the player's pieces.
--
-- state is any table with the three fields of newState(): rung 6 puts visitors into the saved `codex` (gdd.md:757).
--   visit     = { [chamber] = { id = the row's, till, clicks } }: who is there now
--   visitRoll = { n, wait }: the 20-minute rolls so far, and the seconds since the last. Together they are the clock that `till` is on
--   visitors  = { [id] = how often it came }. 0 is one that was invited and has not come yet: its entry is there already, and
--               no other field says that it is due
-- ctx = { seed = the save's, level = the Keeper's, rung = the one that has shipped, chamber = the one on view, or that was last while the
--   window is closed, theme = its theme, decor = its saved list of placed pieces, talents = what ns.Talents.effects gives, tideSpirit =
--   whether the spirit has a companion slot, optIn = whether the player switched the Lurker on, feats = his Feat points, relics =
--   { [id] = true }, pieces = the ids of the pieces of decor that a visitor may leave: a list in a fixed order, of those that the player
--   does not have }. From theme on, each may be nil: there is none.
--   Only true counts as yes.
-- The same calls give the same visitors, and time may pass in steps of any length. The caller answers for ns.readOnly.
--   Visitors.newState()             -> the state before the first visitor
--   Visitors.step(state, seconds, ctx) -> what happened in so many whole seconds of played time, in its order: a list of
--         { kind = "came", chamber, id, first, xp }: first is the creature's first visit; xp goes to the Keeper, 0 for most
--         { kind = "left", chamber, id, gift }: gift = { glimmer = n } or { piece = id } for the caller to give, or nil
--       Below Keeper 8 no time passes here.
--   Visitors.present(state, chamber) -> the id of who is there, the seconds left, the clicks so far; or nil
--   Visitors.click(state, chamber, ctx) -> the Lurker's purse in Glimmer, at the fifth click: it is gone then, without an event. Else nil.
--       Of ctx it reads the seed and the talents
--   Visitors.invite(state, id)      -> whether it will come: the next roll that finds the chamber on view empty brings it, if its rung
--       has shipped. It asks for no other unlock, so the caller invites who was earned: the hammerhead of the 16th point milestone
--       (docs/design/feats.md:307), which can come again from then on. false for one in the log, so a second call does nothing
--   Visitors.log(state, rung)       -> { met, base, total, stage }. met: the creatures in the log, without those of holidays and the
--       night. base: those of the base roster, of `total` that have shipped. stage: for each of K61's three steps, 5, 10 and the
--       whole base roster, whether it is reached. That roster has fewer than 10 creatures, so its step can come before the
--       second; and it grows with a later rung, so its step can open again: give a step's piece only to who does not have it
--   Visitors.repair(state)          -> notes. It mends the state where it stands and grants nothing
local _, ns = ...

local Visitors = {}
ns.Visitors = Visitors

local ipairs, pairs, tostring, type = ipairs, pairs, tostring, type
local floor, min, sort = math.floor, math.min, table.sort

function Visitors.newState() return { visit = {}, visitRoll = { n = 0, wait = 0 }, visitors = {} } end

-- The seconds from one 20-minute roll to the next.
local function every() return ns.K.K30.rollEveryMin * 60 end

-- The seconds of played time that the rolls have seen. Every visit's end is on this clock. An update that changes K30's 20 minutes
-- moves it, and Visitors.repair then ends a visit that would last too long.
local function clock(state) return state.visitRoll.n * every() + state.visitRoll.wait end

-- A whole number from lo to hi, each as likely as the others. 1 draw.
local function between(rng, lo, hi) return lo + floor(rng() * (hi - lo + 1)) end

-- Whether it is the Lurker, who circles and can be driven off. A visitor that this version does not know is none.
local function isLurker(id)
  local row = ns.VisitorsData.byID[id]
  return row ~= nil and row.tag == "Lurker"
end

-- Whether a roll here can ever bring this row. The night's come only during the watch, which has a table of its own (K30).
local function isDrawn(row) return not row.held and row.tag ~= "night" end

-- Whether anybody can invite it. The Lurker comes only to who switched it on.
local function isInvitable(row) return isDrawn(row) and row.tag ~= "Lurker" end

local function isUnlocked(state, row, ctx)
  local unlock = row.unlock
  return unlock.rung <= ctx.rung
    and (not unlock.relic or ctx.relics ~= nil and ctx.relics[unlock.relic] == true)
    -- Whoever has it in his log crossed its milestone once, and no milestone is ever revoked (docs/design/feats.md:281).
    and (not unlock.feats or state.visitors[row.id] ~= nil or (ctx.feats or 0) >= unlock.feats)
    and (not unlock.optIn or ctx.optIn == true)
end

-- Whether the chamber on view has the row's theme, or a piece of that theme's set: the "decor tags" of gdd.md:541.
local function likes(row, ctx)
  if row.themes[ctx.theme] then return true end
  for _, each in ipairs(ctx.decor or {}) do
    local piece = ns.DecorData.byID[each.id]
    if piece and row.themes[piece.set] then return true end
  end
  return false
end

-- The rows that a roll can bring now, each as { row, weight }: just the one that was invited, if there is one.
local function poolOf(state, ctx)
  local pool = {}
  for _, row in ipairs(ns.VisitorsData.rows) do
    local isInvited = state.visitors[row.id] == 0 and isInvitable(row) and row.unlock.rung <= ctx.rung
    if isInvited then return { { row = row, weight = 1 } } end
    if isDrawn(row) and isUnlocked(state, row, ctx) then
      pool[#pool + 1] = { row = row, weight = row.weight * (likes(row, ctx) and ns.VisitorsData.TUNE.themeFactor or 1) }
    end
  end
  return pool
end

-- Keeper XP for the first visit of this row (K28).
local function firstXP(row)
  local K28 = ns.K.K28
  for _, tag in ipairs(K28.firstVisitNone) do
    if row.tag == tag then return 0 end
  end
  return K28.firstVisit
end

-- What a visitor leaves behind, or nil. given: the pieces that others left in this step. 4 draws, whatever it is.
local function giftOf(rng, ctx, given)
  local K30 = ns.K.K30
  local leaves, isPiece = ns.Rolls.chance(rng, K30.giftChance), ns.Rolls.chance(rng, ns.VisitorsData.TUNE.pieceShare)
  local glimmer, free = between(rng, K30.giftGlimmer[1], K30.giftGlimmer[2]), {}
  for _, id in ipairs(ctx.pieces or {}) do
    if not given[id] then free[#free + 1] = id end
  end
  local piece = free[between(rng, 1, #free)]
  if not leaves then return nil end
  if not isPiece or not piece then return { glimmer = glimmer } end
  given[piece] = true
  return { piece = piece }
end

-- The second of the next roll after `at`, and its chance to happen at all.
local function nextRoll(at, ctx)
  local TUNE, share, hasSpirit = ns.VisitorsData.TUNE, ctx.talents and ctx.talents.visitorRollShare or 0, ctx.tideSpirit == true
  local last = at - at % every()
  local spirits, extra = last + TUNE.spiritRollMin * 60, last + TUNE.extraRollMin * 60
  if hasSpirit and at < spirits then return spirits, share * TUNE.besideSpirit end
  if at < extra then return extra, hasSpirit and 1 or share end
  return last + every(), 1
end

-- The roll of second `at`, which finds the chamber empty. It brings a visitor if it happens and any row is unlocked.
local function roll(state, at, chance, ctx, events)
  local K30, rng = ns.K.K30, ns.Rolls.newStream(ns.Rolls.seedFrom("visitor", ctx.seed, at))
  if not ns.Rolls.chance(rng, chance) then return end
  local _, drawn = ns.Rolls.pick(rng, poolOf(state, ctx), "weight")
  if not drawn then return end
  local row = drawn.row
  local longer = ctx.talents and ctx.talents.visitorStayMin or 0
  local stay = between(rng, (K30.stayMin[1] + longer) * 60, (K30.stayMin[2] + longer) * 60)
  if isLurker(row.id) then stay = ns.K.K63.circleSec end
  state.visit[ctx.chamber] = { id = row.id, till = at + stay, clicks = 0 }
  local count = state.visitors[row.id] or 0
  state.visitors[row.id] = min(count + 1, 2 ^ 53 - 1)
  events[#events + 1] = { kind = "came", chamber = ctx.chamber, id = row.id, first = count == 0, xp = count == 0 and firstXP(row) or 0 }
end

-- Every visit that is over by second `at` ends, in the order of time.
local function leave(state, at, ctx, given, events)
  local over = {}
  for chamber, visit in pairs(state.visit) do
    if visit.till <= at then over[#over + 1] = { chamber = chamber, visit = visit } end
  end
  sort(over, function(a, b)
    if a.visit.till ~= b.visit.till then return a.visit.till < b.visit.till end
    return a.chamber < b.chamber
  end)
  for _, each in ipairs(over) do
    local chamber, visit = each.chamber, each.visit
    local rng = ns.Rolls.newStream(ns.Rolls.seedFrom("visitor gift", ctx.seed, chamber, visit.till))
    local gift = not isLurker(visit.id) and giftOf(rng, ctx, given) or nil
    state.visit[chamber] = nil
    events[#events + 1] = { kind = "left", chamber = chamber, id = visit.id, gift = gift }
  end
end

function Visitors.step(state, seconds, ctx)
  local events, given = {}, {}
  if ctx.level < ns.K.K30.fromKeeper then return events end
  local at = clock(state)
  local finish = at + seconds
  while at < finish do
    local mark, chance = nextRoll(at, ctx)
    at = min(mark, finish)
    leave(state, at, ctx, given, events)
    if at == mark and chance > 0 and not state.visit[ctx.chamber] then roll(state, at, chance, ctx, events) end
  end
  state.visitRoll.n, state.visitRoll.wait = floor(at / every()), at % every()
  return events
end

function Visitors.present(state, chamber)
  local visit = state.visit[chamber]
  if not visit then return nil end
  return visit.id, visit.till - clock(state), visit.clicks
end

function Visitors.click(state, chamber, ctx)
  local visit, K63 = state.visit[chamber], ns.K.K63
  if not visit or not isLurker(visit.id) then return nil end
  visit.clicks = visit.clicks + 1
  if visit.clicks < K63.clicks then return nil end
  state.visit[chamber] = nil
  local rng = ns.Rolls.newStream(ns.Rolls.seedFrom("lurker purse", ctx.seed, chamber, visit.till))
  local more = ctx.talents and ctx.talents.lurkerPurseShare or 0
  return floor(between(rng, K63.purse[1], K63.purse[2]) * (1 + more) + 0.5) -- [T] to the nearest whole Glimmer
end

-- [T] Whether "its entry appears at once" (feats.md:307) means now or with the visit, no document says. It is now, and the first visit
-- still pays when it comes.
function Visitors.invite(state, id)
  local row = ns.VisitorsData.byID[id]
  if not row or not isInvitable(row) or state.visitors[id] then return false end
  state.visitors[id] = 0
  return true
end

-- The tags that no completion total counts: docs/design/gdd.md:480, and docs/design/idle-progression.md:387 (K306).
local OUTSIDE = { holiday = true, night = true }

function Visitors.log(state, rung)
  local met, base, total, stage = 0, 0, 0, {}
  for _, row in ipairs(ns.VisitorsData.rows) do
    local isMet = state.visitors[row.id] ~= nil
    if isMet and not OUTSIDE[row.tag] then met = met + 1 end
    if row.tag == "base" and not row.held and row.unlock.rung <= rung then
      total = total + 1
      if isMet then base = base + 1 end
    end
  end
  for i, step in ipairs(ns.K.K61.visitorSets) do
    if step == "all" then stage[i] = total > 0 and base == total else stage[i] = met >= step end
  end
  return { met = met, base = base, total = total, stage = stage }
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == floor(v) end

-- The seconds of the longest visit: that of a player who has every rank of Open House.
local function longest()
  local minutes = ns.K.K30.stayMin[2]
  for _, node in ipairs(ns.TalentsData.nodes) do
    if node.effect == "visitorStayMin" then minutes = minutes + node.ranks * node.perRank end
  end
  return minutes * 60
end

function Visitors.repair(state)
  local notes = {}
  local function mend(t, field, path, value)
    t[field] = value
    notes[#notes + 1] = path .. " was damaged: now " .. (type(value) == "table" and "a new one" or value == nil and "gone" or value)
  end
  -- Calls see(key) for each entry, in the same order every time.
  local function each(t, see)
    local keys = {}
    for key in pairs(t) do keys[#keys + 1] = key end
    sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, key in ipairs(keys) do see(key) end
  end

  local new = Visitors.newState()
  for _, field in ipairs({ "visit", "visitRoll", "visitors" }) do
    if type(state[field]) ~= "table" then mend(state, field, field == "visitors" and "codex.visitors" or field, new[field]) end
  end

  -- The clock first: the visits end by it. It has to stay a number that a save holds for as long as anybody plays.
  local rolls = state.visitRoll
  if not sound(rolls.n) or rolls.n * every() >= 2 ^ 52 then mend(rolls, "n", "visitRoll.n", 0) end
  if not sound(rolls.wait) or rolls.wait >= every() then mend(rolls, "wait", "visitRoll.wait", 0) end

  local now = clock(state)
  each(state.visit, function(chamber)
    local visit, path = state.visit[chamber], "visit." .. tostring(chamber)
    local isVisit = type(chamber) == "string" and type(visit) == "table" and type(visit.id) == "string"
    local most = isVisit and isLurker(visit.id) and ns.K.K63.circleSec or longest()
    if not isVisit or not sound(visit.till) or visit.till <= now or visit.till > now + most then
      mend(state.visit, chamber, path)
    elseif not sound(visit.clicks) or isLurker(visit.id) and visit.clicks >= ns.K.K63.clicks then
      mend(visit, "clicks", path .. ".clicks", 0)
    end
  end)

  each(state.visitors, function(id)
    local path = "codex.visitors." .. tostring(id)
    if type(id) ~= "string" then
      mend(state.visitors, id, path)
    elseif not sound(state.visitors[id]) then
      mend(state.visitors, id, path, 1)
    end
  end)
  return notes
end
