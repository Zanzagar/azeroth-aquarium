-- The companions: who may join and for how much, who is in a slot, and what those do as played time passes. Pure.
-- Implements docs/design/brief.md#decided-brief-2026-12-01, points 2 and 5: the core loop of a virtual tank, its helpers'
-- mechanics only, and a progression that expands the tank. The rules are docs/design/gdd.md:204 (K25), :238 (K59) and
-- :525-535; the seven are Data/Companions.lua. Only those in a slot do anything. None of them pairs fish, picks roe or spends
-- Glimmer (gdd.md:525): what comes out of here is for the caller to carry out, and nothing in it asks for one of the three.
-- state is the saved aquarium.companions: { owned = { [id] = true }, slotted = { id, ... }, clock = { croaker, seer } }, the
--   clocks in played seconds since their companion's time last came round.
-- ctx = { level = the Keeper's, rung = the one that has shipped, glimmer = what is in the wallet, pagesAtOne = the Codex pages
--   with one star or more, relicSets = the dungeon relic sets owned, fish = { { id, mood = ns.Care.mood's, seasonal }, ... } }
-- The caller answers for ns.readOnly.
--   Companions.newState()             -> the state of a new account
--   Companions.slots(level, rung)     -> how many may be in a slot, 0 to 4, in the whole aquarium
--   Companions.status(state, id, ctx) -> "owned"; "open" (it can join, for its price); "locked" and what is missing; or
--       "unknown". Missing is { rung } before its rung, else what each road asks for, by its name in ctx: any one is enough
--   Companions.join(state, id, ctx)   -> the Glimmer for the caller to take out of the wallet, 0 for one without a price; or
--       nil and "unknown", "owned", "locked" or "glimmer" (not enough), and then nothing has changed. It waits outside the slots
--       until it is placed
--   Companions.place(state, ids, level, rung) -> true, and just these are in the slots, in this order; or false and "slots" (more
--       than there are), "unowned", "rung" (it has not shipped) or "twice", and then nothing has changed
--   Companions.step(state, seconds, ctx) -> { feed, sweep, extra, reveal } for so many whole seconds of played time. Of ctx it
--       reads the fish on display alone:
--       feed    the ids of the hungry fish that the steward gives basic food: ns.Care.feed each. It pays no XP
--               (docs/design/keepers-path.md:122), so not ns.Care.feedAll. The care counts like any other (gdd.md:184)
--       sweep   whether the gleaner collects: ns.Motes.sweep, which pays what has settled at its plain worth
--       extra   one id for each extra mote that the croaker draws, so a fish comes up once for every five minutes. Only a
--               Content fish gives one, none that is still making up after a sulk (gdd.md:182), and never a seasonal one
--       reveal  how many hidden traits the ray seer sees. ns.Reveal.next has which trait
--   Companions.effects(state)         -> { spawnTime, roe, comfort, setBonus, visitorRolls }: what those in the slots add, in K59's
--       units, 0 for nothing. visitorRolls is a factor, so there 1 is nothing. ns.Breeding reads the kelp tender's two out of K59
--       itself: tell it extras.kelpTender, and add neither again
--   Companions.repair(state, level, rung) -> notes. It mends the state where it stands and grants nothing. Call it once the
--       Keeper is mended
local _, ns = ...

local Companions = {}
ns.Companions = Companions

local ipairs, pairs, tostring, type = ipairs, pairs, tostring, type
local floor, concat, sort = math.floor, table.concat, table.sort

function Companions.newState() return { owned = {}, slotted = {}, clock = { croaker = 0, seer = 0 } } end

function Companions.slots(level, rung)
  local n = 0
  for i, from in ipairs(ns.K.K25.slotsAtKeeper) do
    if level >= from and rung >= ns.CompanionsData.slotRungs[i] then n = n + 1 end
  end
  return n
end

function Companions.status(state, id, ctx)
  local row = ns.CompanionsData.byID[id]
  if not row then return "unknown" end
  if state.owned[id] then return "owned" end
  if row.rung > ctx.rung then return "locked", { rung = row.rung } end
  local missing = {}
  for key, need in pairs(row.needs) do
    if ctx[key] >= need then return "open" end
    missing[key] = need
  end
  return "locked", missing
end

function Companions.join(state, id, ctx)
  local status = Companions.status(state, id, ctx)
  if status ~= "open" then return nil, status end
  local price = ns.CompanionsData.byID[id].price
  if ctx.glimmer < price then return nil, "glimmer" end
  state.owned[id] = true
  return price
end

function Companions.place(state, ids, level, rung)
  if #ids > Companions.slots(level, rung) then return false, "slots" end
  local slotted, seen = {}, {}
  for i, id in ipairs(ids) do
    if not state.owned[id] then return false, "unowned" end
    if ns.CompanionsData.byID[id].rung > rung then return false, "rung" end
    if seen[id] then return false, "twice" end
    slotted[i], seen[id] = id, true
  end
  state.slotted = slotted
  return true
end

local function isSlotted(state, id)
  for _, slotted in ipairs(state.slotted) do
    if slotted == id then return true end
  end
  return false
end

-- How often a companion's time comes round in these seconds. The rest stays on its clock, also while it is out of its slot [T].
local function rounds(state, id, seconds)
  if not isSlotted(state, id) then return 0 end
  local every, total = ns.CompanionsData.byID[id].every, state.clock[id] + seconds
  state.clock[id] = total % every
  return floor(total / every)
end

-- The moods are those that the caller found: a fish that is fed in this step gives its next mote as a Content one later.
function Companions.step(state, seconds, ctx)
  local feed, extra = {}, {}
  if isSlotted(state, "steward") then
    for _, fish in ipairs(ctx.fish) do
      if fish.mood == "peckish" or fish.mood == "sulking" then feed[#feed + 1] = fish.id end
    end
  end
  for _ = 1, rounds(state, "croaker", seconds) do
    for _, fish in ipairs(ctx.fish) do
      if fish.mood == "content" and not fish.seasonal then extra[#extra + 1] = fish.id end
    end
  end
  return { feed = feed, sweep = isSlotted(state, "gleaner"), extra = extra, reveal = rounds(state, "seer", seconds) }
end

function Companions.effects(state)
  local out = { spawnTime = 0, roe = 0, comfort = 0, setBonus = 0, visitorRolls = 1 }
  for _, id in ipairs(state.slotted) do
    for effect, amount in pairs(ns.CompanionsData.byID[id].effects or {}) do out[effect] = amount end
  end
  return out
end

-- Whether it is a clock that has not reached this second yet. A higher one would pay for time that nobody spent in a slot.
local function runs(at, second) return type(at) == "number" and at >= 0 and at < second and at == floor(at) end

-- Whoever is owned stays, also below the level it came at: its price was paid. So a repair takes it out of its slot at most.
function Companions.repair(state, level, rung)
  local notes, new, byID = {}, Companions.newState(), ns.CompanionsData.byID
  local function mend(t, field, path, value, shown)
    t[field] = value
    notes[#notes + 1] = "companions." .. path .. " was damaged: now " .. shown
  end
  for _, field in ipairs({ "owned", "slotted", "clock" }) do
    if type(state[field]) ~= "table" then mend(state, field, field, new[field], "a new one") end
  end

  local gone = {}
  for id, owned in pairs(state.owned) do
    if owned ~= true or not byID[id] then gone[#gone + 1] = id end
  end
  sort(gone, function(a, b) return tostring(a) < tostring(b) end)
  for _, id in ipairs(gone) do mend(state.owned, id, "owned." .. tostring(id), nil, "gone") end

  local kept, seen, slots = {}, {}, Companions.slots(level, rung)
  for i = 1, #ns.K.K25.slotsAtKeeper do
    local id = state.slotted[i]
    if #kept < slots and state.owned[id] and byID[id].rung <= rung and not seen[id] then kept[#kept + 1], seen[id] = id, true end
  end
  for i, id in pairs(state.slotted) do
    if kept[i] ~= id then
      mend(state, "slotted", "slotted", kept, #kept > 0 and concat(kept, " ") or "empty")
      break
    end
  end

  -- One that nobody owns never had a slot to spend time in, so its clock is at 0.
  for _, row in ipairs(ns.CompanionsData.list) do
    local most = state.owned[row.id] and row.every or 1
    if row.every and not runs(state.clock[row.id], most) then mend(state.clock, row.id, "clock." .. row.id, 0, "0") end
  end
  return notes
end
