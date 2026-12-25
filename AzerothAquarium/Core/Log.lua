-- Capped logs: short rows of values, each saved as one string. Pure.
-- Shape: docs/design/living-barrel.md section 1, `logs`. Implements docs/design/brief.md#decided-level-progression-2026-12-01.
local _, ns = ...

local Log = {}
ns.Log = Log

-- The caps of docs/design/gdd.md:223 (K44), under the names it has in ns.K.
local K44_NAME = { restock = "restockLog", catchLog = "catchLog", unknownIDs = "unknownIDLog", pedigree = "pedigreeStubs" }

-- TUNABLE: no document gives a number for this one.
Log.DEFAULTS = {
  clockRows = 200, -- a row for each pause and each return: weeks of evenings, in about 8 KB
  provisional = true,
}

local function cap(name)
  if name == "clock" then return Log.DEFAULTS.clockRows end
  return ns.K.K44[K44_NAME[name]]
end

function Log.new()
  return { restock = {}, catchLog = {}, unknownIDs = {}, clock = {}, pedigree = {}, dropped = {} }
end

-- A value as a row holds it. tostring would round a whole number to 14 digits.
local function text(value)
  if value == nil then return "" end
  if type(value) == "number" and value == math.floor(value) then return string.format("%.0f", value) end
  return (tostring(value):gsub("[;\r\n]", " "))
end

-- Adds one row to a log. The oldest rows make way beyond its cap, and `dropped` counts them.
function Log.add(logs, name, ...)
  local rows, parts = logs[name], {}
  for i = 1, select("#", ...) do parts[i] = text((select(i, ...))) end
  local n = #rows + 1
  ns.Util.pushCapped(rows, table.concat(parts, ";"), cap(name))
  if #rows < n then logs.dropped[name] = (logs.dropped[name] or 0) + (n - #rows) end
end

-- Every row of a log, split into its values (strings), oldest first.
function Log.rows(logs, name)
  local out = {}
  for i, row in ipairs(logs[name]) do
    local parts = {}
    for part in (row .. ";"):gmatch("([^;]*);") do parts[#parts + 1] = part end
    out[i] = parts
  end
  return out
end

local NAMES = { "restock", "catchLog", "unknownIDs", "clock", "pedigree" }

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- True for a list of strings without a hole and with nothing beside it.
local function isList(rows)
  if type(rows) ~= "table" then return false end
  local n = 0
  for _ in pairs(rows) do n = n + 1 end
  for i = 1, n do
    if type(rows[i]) ~= "string" then return false end
  end
  return true
end

-- The rows that can still be read, in their old order.
local function readable(rows)
  local places, out = {}, {}
  if type(rows) ~= "table" then return out end
  for place, row in pairs(rows) do
    if type(place) == "number" and type(row) == "string" then places[#places + 1] = place end
  end
  table.sort(places)
  for i, place in ipairs(places) do out[i] = rows[place] end
  return out
end

-- Mends the logs out of a save where they stand. Returns a list of notes, empty when nothing was wrong.
function Log.repair(logs)
  local notes = {}
  for _, name in ipairs(NAMES) do
    if not isList(logs[name]) then
      logs[name] = readable(logs[name])
      notes[#notes + 1] = "logs." .. name .. " was damaged: " .. #logs[name] .. " rows kept"
    end
  end
  if type(logs.dropped) ~= "table" then
    logs.dropped = {}
    notes[#notes + 1] = "logs.dropped was damaged: now empty"
  end
  for name, count in pairs(logs.dropped) do
    if not sound(count) then
      logs.dropped[name] = nil
      notes[#notes + 1] = "logs.dropped." .. tostring(name) .. " was damaged: now 0"
    end
  end
  return notes
end
