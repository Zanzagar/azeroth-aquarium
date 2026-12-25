-- Rested hours: a pool that raises production, and what spends it. Pure. r is the saved table, in hundredths of an hour.
-- Shape: docs/design/living-barrel.md section 1, `rested`. Implements docs/design/owner-forks.md#decided-rested-spend-2026-12-01:
-- "Only while fishing". The rules are docs/design/gdd.md:210-211 (K31, K32). Nothing fills the pool in Living Barrel: that
-- comes with R2 (gdd.md:923). The caller answers for ns.readOnly.
local _, ns = ...

local Rested = {}
ns.Rested = Rested

-- The seconds of fishing that use up a hundredth of an hour.
local function centiHour() return 36 / ns.K.K32.usedPerHour end

function Rested.new() return { centiHours = ns.K.K31.newInstall * 100, sec = 0 } end

-- sec real seconds pass. Returns what production is multiplied by in them: 1.5 while fishing with hours left, else 1.
-- A step that begins on rested time is paid as rested to its end, so the last second of the pool still pays.
function Rested.spend(r, sec, fishing)
  if not fishing or r.centiHours <= 0 then return 1 end
  local used = r.sec + sec
  r.centiHours, r.sec = r.centiHours - math.floor(used / centiHour()), used % centiHour()
  if r.centiHours <= 0 then r.centiHours, r.sec = 0, 0 end
  return ns.K.K32.production
end

-- The hours left. The hundredth in use counts as a whole one.
function Rested.hours(r) return r.centiHours / 100 end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- Mends a pool out of a save where it stands. Returns a list of notes, empty when nothing was wrong. No repair grants
-- anything (living-barrel.md section 7): lost hours stay lost, and of a hundredth in use only the last second is left.
function Rested.repair(r)
  local notes, max = {}, ns.K.K31.cap * 100
  local function mend(field, value)
    r[field] = value
    notes[#notes + 1] = "rested." .. field .. " was damaged: now " .. value
  end
  if not sound(r.centiHours) then
    mend("centiHours", 0)
  elseif r.centiHours > max then
    mend("centiHours", max)
  end
  local last = r.centiHours > 0 and centiHour() - 1 or 0
  if not sound(r.sec) or r.sec > last then mend("sec", last) end
  return notes
end
