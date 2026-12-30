-- Tide's Favor: the bad-luck counters and their guarantees (K15, docs/design/gdd.md:194).
-- Implements docs/design/owner-forks.md#decided-ground-rules-2026-12-01: "Rare rolls get visible bad-luck protection.
-- Glimmer never buys better odds". So nothing here takes Glimmer.
-- Pure: no WoW API, no clock. The save's `pity` counts misses since the last hit in eighths (living-barrel.md section 11).
-- firstSheen = 1 once a live fish showed a sheen. Its caller answers for ns.readOnly.
-- An id is "prize" (Prize or better, one counter a species), "sheen", "lunker" or "legendary".
--   Pity.new()                              -> an empty table of counters
--   Pity.config()                           -> { [id] = what ns.Rolls.pity takes }, the caller's own
--   Pity.trial(rng, pity, id, speciesID, n) -> hit, byPity. 1 draw. n: the account's live catch number.
--       byPity: only the guarantee made it hit. Without a pity table: the natural chance, and byPity is false.
--   Pity.reset(pity, id, speciesID)         the fish got it without that trial, so its counter starts again
--   Pity.view(pity, speciesID, live)        -> { { id, label, count, within }, ... } for a tooltip, where alone it shows
--       (docs/design/brief.md#decided-lean-ups-2026-12-01). count: whole misses so far. Attempt number `within` is certain.
--       Without a speciesID there is no "prize" row. live: the account's live catches so far.
--   Pity.repair(pity)                       -> notes, pity. It mends the table where it stands; a new one if it is none.
local _, ns = ...

local Pity = {}
ns.Pity = Pity

local floor, min, sort = math.floor, math.min, table.sort
local ipairs, pairs, tostring, type = ipairs, pairs, tostring, type

local IDS = { "prize", "sheen", "lunker", "legendary" }
local LABELS = { prize = "Prize or better", sheen = "Sheen", lunker = "Lunker in home waters", legendary = "Legendary" }
local PRIZE, COLOSSAL = 5, 6 -- grades: their places in K13
local UNITS = 8 -- a whole miss

function Pity.new() return {} end

function Pity.config()
  local K13, K15, K41, K49 = ns.K.K13, ns.K.K15, ns.K.K41, ns.K.K49
  local shows = K49.gleamCopy + K49.ghostCopy -- a sheen shows when neither copy is Plain
  return {
    prize = { base = K13.odds[PRIZE] + K13.odds[COLOSSAL], cap = K15.prizeWithin, units = UNITS },
    sheen = { base = shows * shows, cap = K15.sheenWithin, units = UNITS },
    lunker = { base = K41.chance, cap = K15.lunkerWithin, units = UNITS },
    legendary = { base = 0, cap = K15.legendaryWithin, units = UNITS }, -- natural Legendaries come from the other rolls
  }
end

local function keyOf(id, speciesID) return id == "prize" and "prize:" .. speciesID or id end

-- K15 promises a new account a sheen by an early catch.
local function awaitsFirstSheen(pity) return pity.firstSheen == nil end

function Pity.trial(rng, pity, id, speciesID, n)
  local cfg = Pity.config()[id]
  if not pity then return ns.Rolls.chance(rng, cfg.base), false end
  if id == "sheen" and awaitsFirstSheen(pity) and n >= ns.K.K15.newAccountSheenBy then cfg.cap = 1 end -- certain now
  local hit, byPity = ns.Rolls.pity.trial(rng, cfg, pity, keyOf(id, speciesID))
  if hit then Pity.reset(pity, id, speciesID) end
  return hit, byPity
end

function Pity.reset(pity, id, speciesID)
  if not pity then return end
  pity[keyOf(id, speciesID)] = 0
  if id == "sheen" then pity.firstSheen = 1 end
end

function Pity.view(pity, speciesID, live)
  local config, rows = Pity.config(), {}
  for _, id in ipairs(IDS) do
    if id ~= "prize" or speciesID then
      -- At 28 and a half misses a Prize can still take two fish.
      local count = floor((pity[keyOf(id, speciesID)] or 0) / config[id].units)
      local within = config[id].cap
      -- The first sheen counts every catch, so with few fish among them its number can be long past.
      if id == "sheen" and awaitsFirstSheen(pity) then count, within = live, ns.K.K15.newAccountSheenBy end
      rows[#rows + 1] = { id = id, label = LABELS[id], count = min(count, within - 1), within = within }
    end
  end
  return rows
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 9007199254740992 and v == floor(v) end

-- Rolls.pity.trial raises for a counter that is not sound, so one bad number would lose every later catch.
function Pity.repair(pity)
  if type(pity) ~= "table" then return { "pity was damaged: now empty" }, Pity.new() end
  local damaged, notes = {}, {}
  for key, value in pairs(pity) do
    if not sound(value) or (key == "firstSheen" and value ~= 1) then damaged[#damaged + 1] = key end
  end
  sort(damaged, function(a, b) return tostring(a) < tostring(b) end)
  for i, key in ipairs(damaged) do
    -- Something stands under firstSheen only once a fish has shown one, and no repair may grant a second first sheen.
    pity[key] = key == "firstSheen" and 1 or 0
    notes[i] = "pity." .. tostring(key) .. " was damaged: now " .. pity[key]
  end
  return notes, pity
end
