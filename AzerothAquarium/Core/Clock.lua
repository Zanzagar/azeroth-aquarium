-- The played clock: played seconds, "while fishing" and the server day. Pure: the caller brings every second and time.
-- Shape: docs/design/living-barrel.md section 1, `clock`. Implements docs/design/brief.md#decided-level-progression-2026-12-01.
local _, ns = ...

local Clock = {}
ns.Clock = Clock

function Clock.new()
  return { played = 0, serverDay = 0, serverWeek = 0, dayOffset = 0, lastLogout = 0, fastSec = 0 }
end

-- sec real seconds pass, at `factor` times their length (/aquarium fast): 1 when nil, never less. Both are whole numbers.
function Clock.advance(c, sec, factor)
  factor = factor or 1
  c.played = c.played + sec * factor
  c.fastSec = c.fastSec + sec * (factor - 1)
end

-- A Fishing cast or a catch, now.
function Clock.fished(c) c.fishedAt = c.played end

-- "While fishing" (K46, docs/design/gdd.md:225): a cast or a catch less than 5 played minutes ago.
function Clock.isFishing(c)
  return c.fishedAt ~= nil and c.played - c.fishedAt < ns.K.K46.catchWithinMin * 60
end

-- The number of the server day that ends at the next daily reset, `untilReset` seconds from now. The client's seconds
-- can be out by one either way, so the reset is taken at its nearest full hour (UTC).
local function resetHour(serverTime, remaining)
  return math.floor((serverTime + remaining + 1800) / 3600)
end

function Clock.dayOf(serverTime, untilReset) return math.floor(resetHour(serverTime, untilReset) / 24) end
function Clock.weekOf(serverTime, untilWeekly) return math.floor(resetHour(serverTime, untilWeekly) / 168) end

-- A cached calendar expires at the earlier of the reported reset and the hour used to number it.
-- Even a zero countdown is valid for the reading itself.
function Clock.resetDeadline(serverTime, remaining)
  local hour = resetHour(serverTime, remaining) * 3600
  return math.max(serverTime + 1, math.min(serverTime + remaining, hour))
end

function Clock.setDay(c, day) c.serverDay = day end

-- The day the tank counts by: the server's, and the days /aquarium day added.
function Clock.day(c) return c.serverDay + c.dayOffset end
function Clock.week(c) return c.serverWeek + math.floor(c.dayOffset / 7) end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- Mends a clock out of a save where it stands. Returns a list of notes, empty when nothing was wrong.
function Clock.repair(c)
  local notes = {}
  local function mend(field, value)
    c[field] = value
    notes[#notes + 1] = "clock." .. field .. " was damaged: now " .. (value and ("%.0f"):format(value) or "never")
  end
  for _, field in ipairs({ "serverDay", "serverWeek", "dayOffset", "lastLogout", "fastSec" }) do
    if not sound(c[field]) then mend(field, 0) end
  end
  if c.lastResting ~= nil and c.lastResting ~= true then mend("lastResting", nil) end
  -- Optional in schema 7. An unreadable logout preserves an online bound but starts no absence.
  if c.restThrough ~= nil and not sound(c.restThrough) then mend("restThrough", nil) end
  if not sound(c.played) or c.played < c.fastSec then
    -- The latest second known to have been played: the last cast, or all that fast added, which was played as well. How
    -- long ago the cast was is lost, so one that would count as fishing goes.
    local cast = sound(c.fishedAt) and c.fishedAt or nil
    mend("played", math.max(cast or 0, c.fastSec))
    if cast and Clock.isFishing(c) then c.fishedAt = nil end
  end
  if c.fishedAt ~= nil and not (sound(c.fishedAt) and c.fishedAt <= c.played) then mend("fishedAt", nil) end
  return notes
end
