-- The running game: it owns the living part of the save, turns one confirmed catch into one complete, saved result, and
-- shows the windows a copy of all there is. Its actions and the passing of a second are the slice game-tick's.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01: fish live in the tank, and everything else that was
-- fished is counted until R2 gives it a home. Shapes: docs/design/living-barrel.md sections 1 to 3 and 7.
-- Pure: no WoW API and no clock. The client reaches it only through ns.Living, which answers for ns.readOnly: it gives a
-- read-only session's game a copy to play on.
--   Game.newState()     -> the tables of a new account
--   Game.repair(db)     -> notes. Mends those tables in an existing save, where they stand. It grants nothing.
--   Game.new(db)        -> game. db: the account save, or any table of that shape. What the game changes is that table.
--   game:Catch(ev)      -> results, one a unit (section 2), once the save holds them all. When it raises, the save is as it was.
--       ev = { itemID, qty, kind, name, icon, quality, map, ts, slot, character, who }. kind: ns.Classify's answer.
--         character: only hashed into the roll, never saved. who: Env.who(), which may be.
--   game:View(serverTime) -> what the windows show (section 3). serverTime: the server's, for `released` alone, which is
--       empty without it.
--   game:Favor(speciesID) -> ns.Pity.view's rows for a tooltip
local _, ns = ...

local Game = {}
ns.Game = Game
Game.__index = Game

local floor, max, min = math.floor, math.max, math.min

-- TUNABLE: a number that no document gives. Provisional default.
Game.TUNABLE = {
  provisional = true,
  stackMax = 100, -- units in one catch: far more than a Luremaster stack, and few enough to roll at once
}

local SOUND, COLOSSAL, LUNKER = 3, 6, 7 -- grades (ns.Resident.GRADES)
local ADULT = 3 -- a resident's stage
local GLIMMER = 3600000 -- units of a fish's acc in one Glimmer (living-barrel.md section 1)

function Game.newState()
  return {
    seed = 0, -- until the first login writes it
    clock = ns.Clock.new(), wallet = { glimmer = 0 }, keeper = ns.Keeper.new(), counts = { live = 0, feedHour = 0, feedXP = 0 },
    pity = ns.Pity.new(), rested = ns.Rested.new(), kinship = {}, aquarium = ns.Aquarium.new(), codex = ns.Codex.new(),
    logs = ns.Log.new(),
  }
end

function Game.new(db)
  -- facts: what each fish is, by its record. It never changes, and the entry goes when the record does.
  return setmetatable({ db = db, facts = setmetatable({}, { __mode = "k" }), fast = false }, Game)
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == floor(v) end
local function isID(v) return sound(v) and v > 0 end
local function known(v) return sound(v) and v or 0 end

-- Where a fish of R1 can live. Whatever is anywhere else is a later rung's.
local function isPlace(at) return at == "brook" or at == "reserve" end

-- The highest catch number in the log, whose newest row has the account's own.
local function lastLogged(logs)
  local last = 0
  for _, row in ipairs(logs.catchLog) do
    local n = tonumber(row:match("^(%d+);"))
    if sound(n) then last = max(last, n) end
  end
  return last
end

-- A Lunker counts as Colossal here, and has XP of its own (K28, K102).
local function gradeXP(grade)
  local xp = max(0, min(grade, COLOSSAL) - SOUND) * ns.K.K28.perGradeAboveSound
  return grade == LUNKER and xp + ns.KP.K102.lunkerXP or xp
end

local TABLES = { "clock", "wallet", "keeper", "counts", "pity", "rested", "kinship", "aquarium", "codex", "logs" }

-- It mends what is broken, where it stands, and rebuilds nothing that is gone: a missing species or page of the Codex reads as
-- never there (living-barrel.md section 7).
function Game.repair(db)
  local notes, new = {}, Game.newState()
  local function mend(t, field, path, value)
    t[field] = value
    notes[#notes + 1] = path .. " was damaged: now " .. (type(value) == "table" and "a new one" or ("%.0f"):format(value))
  end
  local function add(more)
    for _, line in ipairs(more) do notes[#notes + 1] = line end
  end

  local played = type(db.clock) == "table" and db.clock.played or nil
  new.rested.centiHours = 0 -- the four starting hours are given once
  for _, name in ipairs(TABLES) do
    if type(db[name]) ~= "table" then mend(db, name, name, new[name]) end
  end

  add(ns.Clock.repair(db.clock))
  local now = db.clock.played
  local rebuilt = now ~= played -- then nobody knows how long ago anything was
  add(ns.Production.repair(db.kinship, now, rebuilt))
  add(ns.Keeper.repair(db.keeper))
  add((ns.Pity.repair(db.pity)))
  add(ns.Rested.repair(db.rested))
  add(ns.Aquarium.repair(db.aquarium, ns.Resident.check))
  add(ns.Codex.repair(db.codex))
  add(ns.Log.repair(db.logs))

  if not (sound(db.seed) and db.seed < 2 ^ 32) then mend(db, "seed", "seed", 0) end
  if not sound(db.wallet.glimmer) then mend(db.wallet, "glimmer", "wallet.glimmer", 0) end
  local counts, last = db.counts, lastLogged(db.logs)
  -- What feeding has paid in this hour is lost with either number, so it counts as all of it (K28).
  if not sound(counts.feedHour) then mend(counts, "feedHour", "counts.feedHour", floor(now / 3600)) end
  if not sound(counts.feedXP) then mend(counts, "feedXP", "counts.feedXP", ns.K.K28.feedingPerHourMax) end
  -- Counted from 0 again, the first ten catches would pay their bonus twice.
  if not sound(counts.live) or counts.live < last then mend(counts, "live", "counts.live", last) end
  -- No meal outlasts the clock that timed it, and none ends later than the longest one could (K1).
  local latest = now + (ns.K.K1.mealMin + ns.K.K1.hardyDeltaMin) * 60
  local function mendMeal(r, list, id)
    if r.at ~= "brook" or r.fedUntil == 0 or not rebuilt and r.fedUntil <= latest then return end
    mend(r, "fedUntil", ("aquarium.%s.%.0f.fedUntil"):format(list, id), 0)
    r.makeUntil = 0
  end
  local aq = db.aquarium
  for _, id in ipairs(ns.Aquarium.ids(aq, "brook")) do mendMeal(aq.residents[id], "residents", id) end
  for _, row in ipairs(aq.released) do mendMeal(row.r, "released", row.id) end
  return notes
end

-- What catch number n pays beyond the flat rate (K11): any of the first ten, and a fish from each of the three steps on.
local function firstBonus(n) return n <= ns.K.K11.firstCount and ns.K.K11.firstBonus or 0 end
local function stepBonus(n)
  local K11, bonus = ns.K.K11, 0
  for i, from in ipairs(K11.bandFrom) do
    if n >= from then bonus = K11.bandBonus[i] end
  end
  return bonus
end

-- What a catch result takes over from ns.CatchRoll's.
local ROLLED = { "item", "bloated", "home", "grade", "w", "q", "score", "parts", "sheen", "lunker", "forced" }

-- One fish: rolled, recorded, then kept or put back. Completes the result, and returns what it pays.
local function catchFish(save, ev, mode, out)
  local n, aq = out.n, save.aquarium
  local where = { map = ev.map, ts = ev.ts, who = ev.who, n = n, slot = ev.slot }
  local roll = ns.CatchRoll.roll({ character = ev.character, item = ev.item, time = ev.ts, n = n, slot = ev.slot, map = ev.map },
    save.pity)
  local firsts, paid, page = ns.Codex.record(save.codex, roll, where, true)
  -- TUNABLE, no document says it: the first live catch of a species that was only seeded is kept as a first one too, so the
  -- player's own first fish always is (living-barrel.md section 6).
  local species = firsts.species or save.codex.species[roll.item].live == 1
  local keep = ns.KeepRule.decide({ firsts = { species = species, grade = firsts.grade, sheen = firsts.sheen }, q = roll.q,
    lunker = roll.lunker }, { display = ns.Aquarium.free(aq, "brook"), reserve = ns.Aquarium.free(aq, "reserve") }, mode)
  if keep.action ~= "restock" then
    local at = keep.action == "display" and "brook" or "reserve"
    local r = ns.Resident.new(roll, at, where)
    if at == "brook" then ns.Care.arrive(r, save.clock.played) end
    if not ns.Catalog.byID[ev.item] then r.iq = ev.quality end
    out.id = ns.Aquarium.add(aq, r, at)
  end

  for _, field in ipairs(ROLLED) do out[field] = roll[field] end
  out.unknown = out.unknown or roll.unknown
  out.action, out.reason, out.wanted = keep.action, keep.reason, keep.wanted
  out.firsts, out.paidSpecies, out.page = firsts, paid, page

  local K11, K28 = ns.K.K11, ns.K.K28
  local glimmer, xp = ns.Codex.reward(paid, page, roll.item)
  glimmer, xp = glimmer + K11.perFish + stepBonus(n), xp + K28.catch + gradeXP(roll.grade)
  if keep.action == "restock" then glimmer, xp = glimmer + K11.restockGlimmer, xp + K28.restock end
  return glimmer, xp
end

-- One unit of anything else: counted and logged until R2 gives it a home (docs/design/gdd.md:926).
-- TUNABLE, no document says it: it earns the 3 XP of a catch (living-barrel.md section 6).
local function catchOther(save, ev)
  ns.Codex.count(save.codex, ev.item, ev, true)
  return ns.K.K11.perNonFish, ns.K.K28.catch
end

-- One unit, from its number to its rows in the logs.
local function catchUnit(save, ev, mode)
  local n = save.counts.live + 1
  local out = { kind = ev.kind, n = n, item = ev.item, name = ev.name, map = ev.map, ts = ev.ts, bloated = false, home = false,
    unknown = ev.item ~= nil and not ns.Catalog.byID[ev.item], lunker = false, action = "log",
    firsts = { species = false, grade = false, sheen = false }, paidSpecies = false }
  local isFish = ev.kind == "fish"
  local glimmer, xp
  if isFish then glimmer, xp = catchFish(save, ev, mode, out) else glimmer, xp = catchOther(save, ev) end

  local levels, purses = ns.Keeper.add(save.keeper, xp)
  out.glimmer, out.xp, out.levels = glimmer + firstBonus(n) + purses, xp, levels
  save.wallet.glimmer = save.wallet.glimmer + out.glimmer
  ns.Production.note(save.kinship, isFish and out.item or 0, save.clock.played)
  ns.Clock.fished(save.clock)
  save.counts.live = n

  -- The logs hold the item as it was caught: ns.Species.of gives its species, and a Bloated fish can still be told.
  ns.Log.add(save.logs, "catchLog", n, ev.ts, ev.kind, ev.item, out.grade, out.w, out.q, out.action, ev.map)
  if out.action == "restock" then ns.Log.add(save.logs, "restock", n, ev.ts, ev.item, out.grade, out.w, out.q, ev.map) end
  if out.unknown then ns.Log.add(save.logs, "unknownIDs", ev.item, ev.name, ev.map, ev.ts) end
  return out
end

-- The event with a sound value in every field. What the client did not give is unknown (living-barrel.md section 7).
local function read(ev)
  local item = isID(ev.itemID) and ev.itemID or nil
  return { item = item, kind = (ev.kind ~= "fish" or item) and ev.kind or "other", -- without an item ID there is no roll
    name = ev.name, quality = sound(ev.quality) and ev.quality <= 7 and ev.quality or nil, -- Env.itemQuality's range
    map = known(ev.map), ts = known(ev.ts), slot = known(ev.slot), who = known(ev.who), character = ev.character or "" }
end

-- The player's choice in Options. ns.KeepRule reads any other word as "rule".
local function keepMode(db)
  local keep = type(db.settings) == "table" and db.settings.keep
  return type(keep) == "table" and keep.mode or "rule"
end

-- The tables that a catch writes.
local WRITTEN = { "clock", "wallet", "keeper", "counts", "pity", "kinship", "aquarium", "codex", "logs" }

-- Makes each table of the save equal to its copy. copies = { [table of the save] = its copy }, for every table there was. So
-- whoever holds a part of the save still does. Nothing in it can fail.
local function settle(copies)
  local original = {}
  for own, copy in pairs(copies) do original[copy] = own end
  for own, copy in pairs(copies) do
    for key in pairs(own) do
      if copy[key] == nil then own[key] = nil end
    end
    for key, value in pairs(copy) do own[key] = original[value] or value end
  end
end

function Game:Catch(ev)
  local db, draft, copies, results = self.db, {}, {}, {}
  -- Every module works on this draft. The save changes only when the whole stack is done.
  for _, name in ipairs(WRITTEN) do draft[name] = ns.Util.deepCopy(db[name], copies) end
  local caught, mode = read(ev), keepMode(db)
  local units = sound(ev.qty) and ev.qty >= 1 and ev.qty <= Game.TUNABLE.stackMax and ev.qty or 1
  for i = 1, units do results[i] = catchUnit(draft, caught, mode) end
  settle(copies)
  return results
end

function Game:Favor(speciesID) return ns.Pity.view(self.db.pity, speciesID, self.db.counts.live) end

local function factsOf(game, r)
  local facts = game.facts[r]
  if not facts then
    facts = ns.Resident.facts(r)
    game.facts[r] = facts
  end
  return facts
end

-- What a window shows of a fish wherever it lives. In the Reserve that is all: it has no mood and makes nothing (gdd.md:313).
local function rowOf(id, r, facts)
  local copy = ns.Util.deepCopy
  return { id = id, item = r.item, name = r.name, grade = r.grade, w = r.w, q = facts.q, score = facts.score,
    parts = copy(facts.parts), perHour = 0, hardy = facts.hardy, temperament = facts.temperament, sheen = facts.sheen,
    mark = facts.mark, carrier = facts.carrier, style = facts.style, lunker = facts.lunker, bloated = facts.bloated,
    seasonal = facts.seasonal, at = r.at, origin = copy(r.origin) }
end

-- The released fish that ns.Aquarium.undo would bring back, and the seconds left of their 24 hours (K60). While the server's
-- time is unknown (0) or earlier than the release, none of them has passed.
local function releasedRows(game, serverTime)
  local rows, hours = {}, ns.K.K60.undoHours * 3600
  for _, row in ipairs(game.db.aquarium.released) do
    local r, passed = row.r, row.at > 0 and max(0, serverTime - row.at) or 0
    if passed < hours and isPlace(r.at) then
      rows[#rows + 1] = { id = row.id, item = r.item, q = factsOf(game, r).q, grade = r.grade, w = r.w, left = hours - passed }
    end
  end
  return rows
end

-- The first pair that would spawn: two Content adults of one species (docs/design/gdd.md:428).
local function courting(rows, residents)
  local function ready(row) return row.mood == "content" and residents[row.id].stage == ADULT end
  for i, row in ipairs(rows) do
    for j = i + 1, #rows do
      if row.item == rows[j].item and ready(row) and ready(rows[j]) then return { row.id, rows[j].id } end
    end
  end
end

function Game:View(serverTime)
  local db = self.db
  local aq, clock, rested = db.aquarium, db.clock, db.rested
  local residents, now, fishing = aq.residents, clock.played, ns.Clock.isFishing(clock)
  local active = fishing and rested.centiHours > 0

  local display, makers, hungry = {}, {}, 0
  for i, id in ipairs(ns.Aquarium.ids(aq, "brook")) do
    local facts = factsOf(self, residents[id])
    local row = rowOf(id, residents[id], facts)
    row.mood, row.moodLeft = ns.Care.mood(residents[id], now)
    if row.mood == "peckish" or row.mood == "sulking" then hungry = hungry + 1 end
    display[i], makers[i] = row, { id = id, facts = facts, output = ns.Care.output(row.mood) }
  end
  local kept = {}
  for i, id in ipairs(ns.Aquarium.ids(aq, "reserve")) do kept[i] = rowOf(id, residents[id], factsOf(self, residents[id])) end

  local rates = ns.Production.rates(makers, { kinship = db.kinship, now = now, fishing = fishing,
    rested = active and ns.K.K32.production or 1 })
  local owns = {}
  for i, row in ipairs(display) do row.perHour, owns[i] = rates[row.id].perHour, rates[row.id].own end

  -- Shedding also pauses for a finished mote that has no room (K9). With motes above 1 that can be short of the limit.
  local lying, cap = aq.chambers.brook.floor, ns.Motes.cap(owns)
  local full = cap > 0 and lying >= cap
  for _, row in ipairs(display) do
    local value = ns.Motes.value(rates[row.id].own)
    if rates[row.id].units > 0 and residents[row.id].acc >= value * GLIMMER and lying + value > cap then full = true end
  end

  local frame, level = ns.Aquarium.frame(aq)
  return {
    chamber = { id = "brook", name = ns.K.K26.chambers[1].name, frame = frame, level = level, capacity = ns.Aquarium.capacity(aq) },
    display = display, reserve = { slots = aq.reserve.slots, rows = kept },
    released = serverTime and releasedRows(self, serverTime) or {},
    glimmer = db.wallet.glimmer, floor = { glimmer = lying, cap = cap, full = full }, keeper = ns.Keeper.view(db.keeper),
    rested = { centiHours = rested.centiHours, max = ns.K.K31.cap * 100, active = active }, fishing = fishing,
    paused = self.paused, hungry = hungry, nextFrame = ns.Aquarium.nextFrame(aq, db.wallet, db.keeper.level),
    courting = courting(display, residents), live = db.counts.live, fast = self.fast,
  }
end
