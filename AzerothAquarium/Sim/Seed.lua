-- What account migration 4 to 5 takes from the old evidence: the catches that the capture probe saw before a tank was saved.
-- Implements docs/design/brief.md#decided-gdd-plan-2026-12-01. The rules are docs/design/gdd.md:249 (K70: "history only") and
-- :773, and docs/design/living-barrel.md section 7.
-- Pure: no WoW API, no clock. It writes to no save and never changes the list: its caller keeps what it returns.
--   Seed.living(catches) -> state, info
--       catches: capture.catches as found, any value a save can hold.
--       state: what ns.Game.newState() gives, with the oldest four fish in the tank and every old catch that names its item
--         counted in the Codex. None of it is live: no Glimmer, XP, star or counter of Tide's Favor comes from it, and the first
--         live catch of each species still pays in full.
--       info = { damaged, rows, fish, residents }. damaged: the list is missing, or ns.Capture.ValidCatches refuses it, and then
--         nothing was seeded. rows: how many were read. fish: how many fish were in them. residents: how many live in the tank.
local _, ns = ...

local Seed = {}
ns.Seed = Seed

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

local function isID(v) return sound(v) and v > 0 end
local function known(v) return sound(v) and v or 0 end
local function fieldsOf(v) return type(v) == "table" and v or {} end

-- The first of the three that is a finite number. The marker of a value that the client hid is none, and neither is the text
-- "inf", which tonumber takes for one (Core/Capture.lua, Sanitize).
local function finite(v)
  v = tonumber(v)
  return v and v - v == 0 and v or nil
end
local function number(a, b, c) return finite(a) or finite(b) or finite(c) end

-- A row with a sound value in every field, or nil when it names no item. What the client did not give is unknown, as in
-- game:Catch. The class stands in the row itself, in `item` from the loot window (subClassID), or in `itemInfo`, which came
-- later (subclassID): Capture/Probe.lua.
local function read(rec)
  if not isID(rec.itemID) then return nil end
  local item, info = fieldsOf(rec.item), fieldsOf(rec.itemInfo)
  local quality = number(rec.quality, info.quality)
  local kind = ns.Classify.catch({ itemID = rec.itemID, quality = quality,
    classID = number(rec.classID, item.classID, info.classID),
    subclassID = number(rec.subclassID, item.subClassID, info.subclassID) }, ns.Catalog)
  return { item = rec.itemID, isFish = kind == "fish", quality = sound(quality) and quality <= 7 and quality or nil,
    map = known(rec.map), ts = known(rec.ts), units = isID(rec.qty) and rec.qty <= ns.Game.TUNABLE.stackMax and rec.qty or 1 }
end

function Seed.living(catches)
  local state, info = ns.Game.newState(), { damaged = false, rows = 0, fish = 0, residents = 0 }
  if not ns.Capture.ValidCatches(catches) then
    info.damaged = true
    return state, info
  end

  local function addFish(row, where)
    local unit = { item = row.item } -- without a grade it only counts
    if info.residents < ns.K.K70.residents then
      -- Without the counters of Tide's Favor nothing is forced and none of them moves. n is the row's place: these fish have no
      -- catch number, and flag "seeded" with n = 0 in the origin says that nobody can check them.
      unit = ns.CatchRoll.roll({ character = "", item = row.item, time = where.ts, n = info.rows, slot = where.slot,
        map = where.map })
      local r = ns.Resident.new(unit, "brook", where)
      ns.Resident.set(r, "seeded")
      ns.Care.arrive(r, state.clock.played)
      if not ns.Catalog.byID[row.item] then r.iq = row.quality end
      ns.Aquarium.add(state.aquarium, r, "brook")
      info.residents = info.residents + 1
    end
    ns.Codex.record(state.codex, unit, where, false)
    info.fish = info.fish + 1
  end

  for i, rec in ipairs(catches) do -- as they were recorded, so the oldest come first
    info.rows = i
    local row = read(rec)
    for slot = 1, row and row.units or 0 do
      local where = { map = row.map, ts = row.ts, slot = slot }
      if row.isFish then addFish(row, where) else ns.Codex.count(state.codex, row.item, where, false) end
    end
  end
  return state, info
end
