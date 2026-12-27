-- The chambers: which are open, what they hold, and what the next tier costs. Pure.
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01: "Levels grant talent points, tank expansions, and
-- goals". The rules are docs/design/keepers-path.md:210-216 (kp below) and docs/design/gdd.md:486-496; the chambers, their
-- deeds, keys and tiers are ns.Chambers. Brookwater's frames stay ns.Aquarium's, which this file asks for them.
--
-- state is the saved `aquarium`. A chamber with its deed is chambers[id] = { level, floor, half }, in Brookwater's shape
-- (living-barrel.md section 1): level is its tier, 0 for the deed alone; floor and half are ns.Motes'. One without is not in
-- the save. Nothing here touches a fish or the wallet, and the caller answers for ns.readOnly.
-- ctx = { level = the Keeper's, glimmer = what is in the wallet,
--   wildSpecies = the wild-water species caught, wcClear = a Wailing Caverns clear (false until rung 7 can tell: gdd.md:960),
--   tournamentFish = those caught, trophies = those won, each over the account's life, so that a key once met stays met,
--   builder = the amount chamberCostShare of ns.Talents.effects, or nil }
--   Chamber.status(id, ctx)        -> "open", or "locked" (the level is too low) or "key" (only the key is missing), and need
--       need = { level = the Keeper level its deed waits for, key = the ways to its key, orLevel = the level that needs no key },
--       each only while it is missing. status knows no save: a chamber that is in it stays open, whatever this says.
--   Chamber.grants(old, new, ctx)  -> the ids of the deeds that going from one Keeper level to another brings, for the banner
--   Chamber.newState()             -> a chamber as its deed opens it
--   Chamber.open(state, ctx)       -> the ids of the chambers it opened: every one whose deed is here and that is not open yet.
--       The caller asks at login, at a level-up and when a key comes, so nothing expires (kp:213) and nothing comes twice.
--   Chamber.capacity(id, tier)     -> how many fish it shows. tier is its saved level, nil while it is closed
--   Chamber.next(state, id, ctx)   -> { tier, slots, cost, level }, or nil and "locked", "key" or "max". level: the Keeper's
--   Chamber.buy(state, id, ctx)    -> the cost, which the caller takes from the wallet, or nil and next's reason, "keeper" or
--       "glimmer", and then nothing has changed. For next and buy, a chamber whose deed is here is open before Chamber.open
--       has saved it, so the order of the calls never refuses a player his chamber; buy then saves it, and a later open does not
--       name it: ask open first, for the banner. A tier raises the chamber's Comfort budget too (Sim/Decor.lua)
--   Chamber.repair(state)          -> notes. It comes after ns.Aquarium.repair, which sees to Brookwater, and before open
local _, ns = ...

local Chamber = {}
ns.Chamber = Chamber

-- Whether one way of a key is met. true counts as one.
local function isMet(key, ctx)
  for _, way in ipairs(key) do
    local have = ctx[way.what]
    if (have == true and 1 or have or 0) >= way.count then return true end
  end
  return false
end

function Chamber.status(id, ctx)
  local deed = ns.Chambers.byID[id].deed
  if not deed then return "open" end
  local first, key = deed.altLevel or deed.level, deed.key
  if key and isMet(key, ctx) then key = nil end
  local orLevel = key and deed.altLevel and deed.level or nil
  if ctx.level < first then return "locked", { level = first, key = key, orLevel = orLevel } end
  if key and not (orLevel and ctx.level >= orLevel) then return "key", { key = key, orLevel = orLevel } end
  return "open"
end

function Chamber.grants(oldLevel, newLevel, ctx)
  local ids, before, after = {}, ns.Util.shallowCopy(ctx), ns.Util.shallowCopy(ctx)
  before.level, after.level = oldLevel, newLevel
  for _, row in ipairs(ns.Chambers.rows) do
    if Chamber.status(row.id, before) ~= "open" and Chamber.status(row.id, after) == "open" then ids[#ids + 1] = row.id end
  end
  return ids
end

function Chamber.newState() return { level = 0, floor = 0, half = 0 } end

function Chamber.open(state, ctx)
  local ids = {}
  for _, row in ipairs(ns.Chambers.rows) do
    if not state.chambers[row.id] and Chamber.status(row.id, ctx) == "open" then
      state.chambers[row.id] = Chamber.newState()
      ids[#ids + 1] = row.id
    end
  end
  return ids
end

function Chamber.capacity(id, tier)
  local row = ns.Chambers.byID[id]
  local step = tier == 0 and row.deed or row.tiers[tier]
  return step and step.slots or 0
end

-- TUNABLE [T]: no document says how Shrewd Builder's price is rounded. It is cut to a whole number, in the player's favour.
local function priced(cost, ctx) return math.floor(cost * (1 + (ctx.builder or 0))) end

function Chamber.next(state, id, ctx)
  if id == "brook" then
    local frame = ns.Aquarium.nextFrame(state, { glimmer = 0 }, ctx.level) -- whether it can be bought is for buy to say
    if not frame then return nil, "max" end
    return { tier = frame.level, slots = frame.capacity, cost = priced(frame.cost, ctx), level = frame.keeper }
  end
  local chamber = state.chambers[id]
  local status = chamber and "open" or Chamber.status(id, ctx)
  if status ~= "open" then return nil, status end
  local tier = (chamber and chamber.level or 0) + 1
  local row = ns.Chambers.byID[id].tiers[tier]
  if not row then return nil, "max" end
  return { tier = tier, slots = row.slots, cost = priced(row.cost, ctx), level = row.level }
end

function Chamber.buy(state, id, ctx)
  local offer, why = Chamber.next(state, id, ctx)
  if not offer then return nil, why end
  if ctx.level < offer.level then return nil, "keeper" end
  if ctx.glimmer < offer.cost then return nil, "glimmer" end
  if id == "brook" then
    ns.Aquarium.buy(state, { glimmer = math.huge }, ctx.level) -- a wallet of its own: Living Barrel knows no Shrewd Builder
  else
    state.chambers[id] = state.chambers[id] or Chamber.newState()
    state.chambers[id].level = offer.tier
  end
  return offer.cost
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- Mends the chambers behind a deed where they stand. Returns a list of notes, empty when nothing was wrong. No repair grants
-- anything (living-barrel.md section 7): a lost tier becomes the deed alone, as ns.Aquarium.repair puts Brookwater back to its
-- first frame, and what is no chamber at all is dropped, so that Chamber.open gives it back only if its deed is here. What a
-- later rung saved in a chamber, or under an id that ns.Chambers does not have, stays as it is.
function Chamber.repair(state)
  local notes = {}
  local function note(path, now) notes[#notes + 1] = "aquarium.chambers." .. path .. " was damaged: " .. now end
  for _, row in ipairs(ns.Chambers.rows) do
    local chamber = state.chambers[row.id]
    if row.deed and type(chamber) == "table" then
      local function keep(ok, field)
        if ok then return end
        chamber[field] = 0
        note(row.id .. "." .. field, "now 0")
      end
      keep(sound(chamber.level) and chamber.level <= #row.tiers, "level")
      keep(sound(chamber.floor), "floor")
      keep(sound(chamber.half) and chamber.half <= 1, "half")
    elseif row.deed and chamber ~= nil then
      state.chambers[row.id] = nil
      note(row.id, "dropped")
    end
  end
  return notes
end
