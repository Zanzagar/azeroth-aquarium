-- The running game: it owns the living part of the save, turns one confirmed catch into one complete, saved result, moves the
-- tank on by a second of played time, carries out what the player does, and shows the windows a copy of all there is.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01: fish live in the tank, and everything else that was
-- fished is counted until R2 gives it a home. And #decided-afk-choice-2026-12-07: time passes through game:Tick alone, so a tank
-- that nobody ticks (AFK, an instance, a logout) stands still, and nothing ever catches up on the time between.
-- Shapes: docs/design/living-barrel.md sections 1 to 7.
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
--   game:Tick(sec, opts) -> { motes, fishing, reminder, changed }: sec whole seconds of played time, one after the other.
--       opts.fast: a whole number of times that the played clock runs (/aquarium fast), or nil.
--       motes: { { id, from = resident id, value }, ... }, shed in them. fishing: true or false when "while fishing" began or
--       lapsed since the last Tick, else nil. A new game does not tell what its save already says: View().fishing does.
--       reminder: the first fish turned hungry. changed: the view shows something new, beyond the seconds left of each mood.
--   game:Cast()          a Fishing cast, now
--   game:FeedAll()       -> how many fish ate, XP (none under /aquarium fast), levels as in a catch result
--   game:Click(moteID)   -> Glimmer, or nil when that mote is out of the water
--   game:Sweep()         -> Glimmer
--   game:Settle()        nobody sees the water any more, so its motes have landed -> whether there were any
--   game:Buy(), BuyReserve(slots), Move(id, "brook" or "reserve"), Swap(inID, outID), Rename(id, text), Release(id, serverTime), Undo(id, serverTime),
--   Expire(serverTime)   -> true, or nil and ns.Aquarium's reason, and then nothing has changed. serverTime: 0 when unknown.
--       Release and Expire write logs.pedigree for the fish whose 24 hours are over. Call Expire at each login.
--   game:SetDay(day), NextDay(), SetPaused(reason or nil)   -> true. The reason is only shown: a paused caller does not Tick.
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
  local aquarium = ns.Aquarium.new()
  aquarium.decor, aquarium.companions = ns.Decor.newState(), ns.Companions.newState()
  return {
    seed = 0, -- until the first login writes it
    clock = ns.Clock.new(), wallet = { glimmer = 0 },
    keeper = ns.Util.mergeDefaults(ns.Keeper.new(), ns.Keeper.newPath()), counts = { live = 0, feedHour = 0, feedXP = 0 },
    pity = ns.Pity.new(), rested = ns.Rested.new(), kinship = {}, aquarium = aquarium,
    codex = ns.Util.mergeDefaults(ns.Codex.new(), ns.Collections.newState()),
    orders = ns.Orders.newState(), food = ns.Pantry.newState(), stall = ns.Stall.newState(), feats = ns.Feats.newState(),
    logs = ns.Log.new(),
  }
end

function Game.new(db)
  -- facts: what each fish is, by its record. It never changes, and the entry goes when the record does.
  -- flight: the motes that can be clicked, one list for the whole session (ns.Motes). It is never saved.
  -- fishing: what the last Tick left it at (K46), so that the next one can tell of a cast, a catch or a lapse since.
  return setmetatable({ db = db, facts = setmetatable({}, { __mode = "k" }), flight = {},
    fishing = ns.Clock.isFishing(db.clock), fast = false }, Game)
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

-- K104 matches only the grade through Colossal. A Lunker's own award is separate.
local function gradeXP(grade)
  return max(0, min(grade, COLOSSAL) - SOUND) * ns.K.K28.perGradeAboveSound
end

local TABLES = { "clock", "wallet", "keeper", "counts", "pity", "rested", "kinship", "aquarium", "codex",
  "orders", "food", "stall", "feats", "logs" }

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
  add(ns.Keeper.repairPath(db.keeper, ns.Clock.week(db.clock)))
  add((ns.Pity.repair(db.pity)))
  add(ns.Rested.repair(db.rested))
  add(ns.Aquarium.repair(db.aquarium, ns.Resident.check))
  add(ns.Decor.repair(db.aquarium))
  if type(db.aquarium.companions) ~= "table" then
    mend(db.aquarium, "companions", "aquarium.companions", new.aquarium.companions)
  end
  add(ns.Companions.repair(db.aquarium.companions, db.keeper.level, ns.KeeperPath.shipped))
  add(ns.Codex.repair(db.codex))
  add(ns.Collections.repair(db.codex))
  add(ns.Orders.repair(db.orders))
  add(ns.Pantry.repair(db.food, rebuilt))
  add(ns.Stall.repair(db.stall))
  add(ns.Feats.repair(db.feats))
  add(ns.Log.repair(db.logs))

  if not (sound(db.seed) and db.seed < 2 ^ 32) then mend(db, "seed", "seed", 0) end
  if not sound(db.wallet.glimmer) then mend(db.wallet, "glimmer", "wallet.glimmer", 0) end
  local counts, last = db.counts, lastLogged(db.logs)
  -- What feeding has paid in this hour is lost with either number, so it counts as all of it (K28). An hour that the clock has
  -- not reached, and more XP than an hour pays, are damage too.
  local hour, spent = floor(now / 3600), ns.K.K28.feedingPerHourMax
  local function upTo(v, most) return sound(v) and v <= most end
  if not (upTo(counts.feedHour, hour) and upTo(counts.feedXP, spent)) then
    if counts.feedHour ~= hour then mend(counts, "feedHour", "counts.feedHour", hour) end
    if counts.feedXP ~= spent then mend(counts, "feedXP", "counts.feedXP", spent) end
  end
  -- Counted from 0 again, the first ten catches would pay their bonus twice.
  if not sound(counts.live) or counts.live < last then mend(counts, "live", "counts.live", last) end
  -- No meal outlasts the clock that timed it, and none ends later than the longest one could (K1).
  local latest = now + ns.Care.longest() * 60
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

-- First evening 1D. Count the fish already recorded, including this one. counts.live also includes junk.
-- This way a migration, an alt or a reload never starts another allowance.
local function firstFishXP(codex)
  local K28, total = ns.K.K28, 0
  for id, row in pairs(codex.species) do
    if isID(id) then -- other keys are preserved for later builds, as in Codex.repair
      total = total + row.live
      if total > K28.firstFish then return 0 end
    end
  end
  return K28.firstFishXP
end

-- Skill XP has no catch number. No roll, fishing clock, rested time or log changes with it.
function Game:Skills(read, first)
  local db = self.db
  local xp = ns.Keeper.fishing(db.keeper, read.fishing, first)
  if not xp then return nil end
  if xp == 0 then return 0, {} end
  local levels, _, paid = ns.Path.gain(db, xp, self.offerMode)
  return paid, levels
end

-- One fish: rolled, recorded, then kept or put back. Completes the result, and returns what it pays.
local function catchFish(save, ev, mode, out)
  local n, aq = out.n, save.aquarium
  local where = { map = ev.map, ts = ev.ts, who = ev.who, n = n, slot = ev.slot }
  local roll = ns.CatchRoll.roll({ character = ev.character, item = ev.item, time = ev.ts, n = n, slot = ev.slot, map = ev.map },
    save.pity)
  local firsts, paid, page = ns.Codex.record(save.codex, roll, where, true)
  -- TUNABLE, no document says it: the first live catch of a species that was only seeded is kept as a first one too, so the
  -- player's own first fish always is (living-barrel.md section 6).
  local isFirstLive = save.codex.species[roll.item].live == 1
  local species = firsts.species or isFirstLive
  local keep = ns.KeepRule.decide({ firsts = { species = species, grade = firsts.grade, sheen = firsts.sheen }, q = roll.q,
    grade = roll.grade, lunker = roll.lunker }, { display = ns.Aquarium.free(aq, "brook"), reserve = ns.Aquarium.free(aq, "reserve") }, mode)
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
  out.firsts, out.firstLive, out.paidSpecies, out.page = firsts, isFirstLive, paid, page

  local K11, K28 = ns.K.K11, ns.K.K28
  local glimmer, xp = ns.Codex.reward(paid, page, roll.item)
  local eligible = K28.catch + gradeXP(roll.grade)
  if keep.action == "restock" then glimmer, eligible = glimmer + K11.restockGlimmer, eligible + K28.restock end
  if roll.grade == LUNKER then xp = xp + ns.KP.K102.lunkerXP end
  return glimmer + K11.perFish + stepBonus(n), xp + firstFishXP(save.codex), eligible
end

-- One unit of anything else: counted and logged until R2 gives it a home (docs/design/gdd.md:926).
-- Provisional until the owner decides: its ordinary 3 catch XP also draws from the bank.
local function catchOther(save, ev)
  ns.Codex.count(save.codex, ev.item, ev, true)
  return ns.K.K11.perNonFish, 0, ns.K.K28.catch
end

-- One unit, from its number to its rows in the logs.
local function catchUnit(save, ev, mode, offerMode)
  local n = save.counts.live + 1
  local out = { kind = ev.kind, n = n, item = ev.item, caught = ev.item, name = ev.name, map = ev.map, ts = ev.ts,
    bloated = false, home = false, unknown = ev.item ~= nil and not ns.Catalog.byID[ev.item], lunker = false, action = "log",
    firsts = { species = false, grade = false, sheen = false }, firstLive = false, paidSpecies = false }
  local isFish = ev.kind == "fish"
  local reward = isFish and catchFish or catchOther
  local glimmer, extra, eligible = reward(save, ev, mode, out)
  local purses
  out.levels, purses, out.xp, out.banked = ns.Path.gain(save, eligible + extra, offerMode, eligible)
  glimmer = ns.Path.credit(save, glimmer + firstBonus(n))
  out.glimmer = glimmer + purses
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
local WRITTEN = { "clock", "wallet", "keeper", "counts", "pity", "kinship", "aquarium", "codex",
  "orders", "food", "feats", "logs" }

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
  local db, draft, copies, results = self.db, { seed = self.db.seed }, {}, {}
  -- Every module works on this draft. The save changes only when the whole stack is done.
  for _, name in ipairs(WRITTEN) do draft[name] = ns.Util.deepCopy(db[name], copies) end
  local caught, mode = read(ev), keepMode(db)
  local units = sound(ev.qty) and ev.qty >= 1 and ev.qty <= Game.TUNABLE.stackMax and ev.qty or 1
  for i = 1, units do results[i] = catchUnit(draft, caught, mode, self.offerMode) end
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
    seeded = facts.seeded, unreadable = facts.unreadable, seasonal = facts.seasonal, at = r.at, origin = copy(r.origin) }
end

-- The released fish that ns.Aquarium.undo would bring back, and the seconds left of their 24 hours (K60). While the server's
-- time is unknown (0) or earlier than the release, none of them has passed.
local function releasedRows(game, serverTime)
  local rows, hours = {}, ns.K.K60.undoHours * 3600
  for _, row in ipairs(game.db.aquarium.released) do
    local r, passed = row.r, row.at > 0 and max(0, serverTime - row.at) or 0
    if passed < hours and isPlace(r.at) then
      rows[#rows + 1] = { id = row.id, item = r.item, name = r.name, q = factsOf(game, r).q, grade = r.grade, w = r.w,
        left = hours - passed }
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

local function isHungry(mood) return mood == "peckish" or mood == "sulking" end

-- The fish on display in the present second: their moods, and what they make in it. rested: the bonus ns.Rested.spend gives.
-- Returns { fish = { { id, r, facts, mood, moodLeft, output, own, perHour, units }, ... }, ascending, hungry = how many, cap =
-- what the floor holds }.
local function look(game, fishing, rested)
  local db = game.db
  local now, fish, hungry, owns = db.clock.played, {}, 0, {}
  for i, id in ipairs(ns.Aquarium.ids(db.aquarium, "brook")) do
    local r = db.aquarium.residents[id]
    local mood, left = ns.Care.mood(r, now)
    if isHungry(mood) then hungry = hungry + 1 end
    fish[i] = { id = id, r = r, facts = factsOf(game, r), mood = mood, moodLeft = left, output = ns.Care.output(mood) }
  end
  local rates = ns.Production.rates(fish, { kinship = db.kinship, now = now, fishing = fishing, rested = rested })
  for i, one in ipairs(fish) do
    local rate = rates[one.id]
    one.own, one.perHour, one.units, owns[i] = rate.own, rate.perHour, rate.units, rate.own
  end
  return { fish = fish, hungry = hungry, cap = ns.Motes.cap(owns) }
end

-- Shedding also pauses for a finished mote that has no room (K9). With motes above 1 that can be short of the limit.
local function isFull(tank, lying)
  if tank.cap > 0 and lying >= tank.cap then return true end
  for _, one in ipairs(tank.fish) do
    local value = ns.Motes.value(one.own)
    if one.units > 0 and one.r.acc >= value * GLIMMER and lying + value > tank.cap then return true end
  end
  return false
end

function Game:View(serverTime)
  local db = self.db
  local aq, clock, rested = db.aquarium, db.clock, db.rested
  local chamber, residents, fishing = aq.chambers.brook, aq.residents, ns.Clock.isFishing(clock)
  local active = fishing and rested.centiHours > 0

  local tank, display = look(self, fishing, active and ns.K.K32.production or 1), {}
  for i, one in ipairs(tank.fish) do
    local row = rowOf(one.id, one.r, one.facts)
    row.mood, row.moodLeft, row.perHour = one.mood, one.moodLeft, one.perHour
    display[i] = row
  end
  local kept = {}
  for i, id in ipairs(ns.Aquarium.ids(aq, "reserve")) do kept[i] = rowOf(id, residents[id], factsOf(self, residents[id])) end

  local frame, level = ns.Aquarium.frame(aq)
  return {
    chamber = { id = "brook", name = ns.K.K26.chambers[1].name, frame = frame, level = level, capacity = ns.Aquarium.capacity(aq) },
    display = display, reserve = { slots = aq.reserve.slots, rows = kept,
      offer = ns.Aquarium.nextReserve(aq, db.wallet, db.keeper.level) },
    released = serverTime and releasedRows(self, serverTime) or {},
    glimmer = db.wallet.glimmer, keeper = ns.Path.view(db.keeper),
    floor = { glimmer = chamber.floor, landed = ns.Motes.landed(chamber, self.flight), cap = tank.cap, full = isFull(tank, chamber.floor) },
    rested = { centiHours = rested.centiHours, max = ns.K.K31.cap * 100, active = active }, fishing = fishing,
    paused = self.paused, hungry = tank.hungry, nextFrame = ns.Aquarium.nextFrame(aq, db.wallet, db.keeper.level),
    courting = courting(display, residents), live = db.counts.live, fast = self.fast,
  }
end

-- Whether a catch stops counting for Kinship (K10) between these two played seconds.
local function ranOut(kinship, before, after)
  for _, catch in ipairs(kinship) do
    local last = catch.at + ns.K.K10.minutes * 60
    if before < last and after >= last then return true end
  end
  return false
end

-- One second. The moods, the rates and "while fishing" are those of its beginning. factor: how far the played clock goes on
-- in it (/aquarium fast). Hours of care go with it, for they are played hours (K5). Production, rested hours and motes in
-- flight do not (living-barrel.md section 6), so nobody gets rich by it. Accepted: the second pays the real rate for the mood
-- of that moment. Making up after a sulk (K3) takes 45 seconds then, so a fish can earn a little more, once per sulk.
local function step(game, factor, out)
  local db = game.db
  local clock, chamber, rested = db.clock, db.aquarium.chambers.brook, db.rested
  local now, hours, fishing = clock.played, rested.centiHours, ns.Clock.isFishing(clock)
  local tank = look(game, fishing, ns.Rested.spend(rested, 1, fishing))
  local full, landed = isFull(tank, chamber.floor), ns.Motes.landed(chamber, game.flight)

  local motes = ns.Motes.shed(chamber, tank.fish, 1, tank.cap)
  ns.Motes.fly(game.flight, motes, 1)
  for _, mote in ipairs(motes) do out.motes[#out.motes + 1] = mote end
  for _, one in ipairs(tank.fish) do ns.Care.step(one.r, one.mood, factor) end
  ns.Clock.advance(clock, 1, factor)

  -- From here on it is the next second, and what can be seen in it is what the caller is told of.
  local still = ns.Clock.isFishing(clock)
  if still ~= game.fishing then game.fishing, out.fishing, out.changed = still, still, true end
  if #motes > 0 or ns.Motes.landed(chamber, game.flight) ~= landed or rested.centiHours ~= hours
    or isFull(tank, chamber.floor) ~= full or fishing and ranOut(db.kinship, now, clock.played) then out.changed = true end
  for _, one in ipairs(tank.fish) do
    local mood = ns.Care.mood(one.r, clock.played)
    if mood ~= one.mood then out.changed = true end
    if tank.hungry == 0 and isHungry(mood) then out.reminder = true end
  end
end

function Game:Tick(sec, opts)
  local factor = opts and opts.fast or 1
  local fast = factor > 1
  local out = { motes = {}, reminder = false, changed = fast ~= self.fast }
  self.fast = fast
  for _ = 1, sec do step(self, factor, out) end
  return out
end

function Game:Cast() ns.Clock.fished(self.db.clock) end

function Game:FeedAll()
  local db, list = self.db, {}
  for i, id in ipairs(ns.Aquarium.ids(db.aquarium, "brook")) do
    local r = db.aquarium.residents[id]
    list[i] = { r = r, hardy = factsOf(self, r).hardy }
  end
  local meal = ns.Care.feedAll(list, db.clock.played, db.counts)
  -- The played hour of K28 comes round 20 times as fast under /aquarium fast, so a meal then earns nothing. It still counts in
  -- its hour.
  if self.fast then meal.xp = 0 end
  local levels, _, paid = ns.Path.gain(db, meal.xp, self.offerMode)
  return meal.fed, paid, levels
end

-- Any whole Glimmer that could not be collected stays on the floor, including the click bonus.
local function collect(db, chamber, amount)
  if not amount then return nil end
  local paid = ns.Path.credit(db, amount)
  chamber.floor = min(2 ^ 53 - 1, chamber.floor + (amount - paid))
  return paid
end

function Game:Click(moteID)
  local chamber = self.db.aquarium.chambers.brook
  return collect(self.db, chamber, ns.Motes.click(chamber, self.flight, moteID))
end

function Game:Settle() return ns.Motes.settle(self.flight) end

function Game:Sweep()
  local chamber = self.db.aquarium.chambers.brook
  return collect(self.db, chamber, ns.Motes.sweep(chamber, self.flight))
end

-- A fish that comes into the tank from the Reserve is a new arrival (living-barrel.md section 6). What it had made before
-- stays with it, in the Reserve as well.
local function enter(game, id) ns.Care.arrive(game.db.aquarium.residents[id], game.db.clock.played) end

function Game:Move(id, where)
  local ok, why = ns.Aquarium.move(self.db.aquarium, id, where)
  if not ok then return nil, why end
  if where == "brook" then enter(self, id) end
  return true
end

function Game:Swap(inID, outID)
  local ok, why = ns.Aquarium.swap(self.db.aquarium, inID, outID)
  if not ok then return nil, why end
  enter(self, inID)
  return true
end

-- Every released fish whose 24 hours are over (K60) leaves its row of the pedigree, and is gone.
function Game:Expire(serverTime)
  for _, stub in ipairs(ns.Aquarium.expire(self.db.aquarium, known(serverTime))) do
    local values = {} -- one by one, because ns.Log.add takes a ";" out of a value
    for value in stub:gmatch("[^;]+") do values[#values + 1] = value end
    ns.Log.add(self.db.logs, "pedigree", unpack(values))
  end
  return true
end

-- It lets go of the older ones as well, so none waits for the next login, but only once this one is released: a refused
-- action changes nothing.
function Game:Release(id, serverTime)
  local ok, why = ns.Aquarium.release(self.db.aquarium, id, known(serverTime))
  if not ok then return nil, why end
  return self:Expire(serverTime)
end

function Game:Undo(id, serverTime)
  local aq, left = self.db.aquarium, nil
  for _, row in ipairs(aq.released) do
    if row.id == id then left = row.r.at end
  end
  local ok, why = ns.Aquarium.undo(aq, id, known(serverTime))
  if not ok then return nil, why end
  if left == "reserve" and aq.residents[id].at == "brook" then enter(self, id) end
  return true
end

function Game:BuyReserve(slots)
  return ns.Aquarium.buyReserve(self.db.aquarium, self.db.wallet, self.db.keeper.level, slots)
end

function Game:Buy() return ns.Aquarium.buy(self.db.aquarium, self.db.wallet, self.db.keeper.level) end

function Game:Rename(id, text) return ns.Aquarium.rename(self.db.aquarium, id, text, self.db.keeper.level) end

function Game:SetDay(day)
  ns.Clock.setDay(self.db.clock, day)
  return true
end

function Game:NextDay()
  self.db.clock.dayOffset = self.db.clock.dayOffset + 1
  return true
end

function Game:SetPaused(reason)
  self.paused = reason
  return true
end
