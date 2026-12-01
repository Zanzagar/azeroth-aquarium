-- Pure helpers shared by Core, Sim and UI. No WoW API calls.
local _, ns = ...

local Util = {}
ns.Util = Util

local floor, type, pairs, next = math.floor, type, pairs, next

function Util.clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

function Util.lerp(a, b, t) return a + (b - a) * t end

function Util.round(v, places)
  local m = 10 ^ (places or 0)
  return floor(v * m + 0.5) / m
end

function Util.shallowCopy(t)
  local out = {}
  for k, v in pairs(t) do out[k] = v end
  return out
end

function Util.deepCopy(t, seen)
  if type(t) ~= "table" then return t end
  seen = seen or {}
  if seen[t] then return seen[t] end
  local out = {}
  seen[t] = out
  for k, v in pairs(t) do out[Util.deepCopy(k, seen)] = Util.deepCopy(v, seen) end
  return out
end

-- Fill keys missing from dst with deep copies of defaults (recursively for tables).
-- Existing non-table values in dst always win; a type mismatch keeps dst's value.
function Util.mergeDefaults(dst, defaults)
  for k, dv in pairs(defaults) do
    local cur = dst[k]
    if cur == nil then
      dst[k] = Util.deepCopy(dv)
    elseif type(cur) == "table" and type(dv) == "table" then
      Util.mergeDefaults(cur, dv)
    end
  end
  return dst
end

function Util.isEmpty(t) return next(t) == nil end

-- Append to an array, dropping the oldest entries beyond max. Returns the array.
function Util.pushCapped(arr, item, max)
  arr[#arr + 1] = item
  local over = #arr - max
  if over > 0 then
    for i = 1, #arr - over do arr[i] = arr[i + over] end
    for i = #arr, #arr - over + 1, -1 do arr[i] = nil end
  end
  return arr
end

-- Weighted pick from { {weight=w, ...}, ... } using an injected rng() in [0,1).
function Util.weightedPick(entries, rng, weightKey)
  weightKey = weightKey or "weight"
  local total = 0
  for i = 1, #entries do total = total + (entries[i][weightKey] or 0) end
  if total <= 0 then return nil end
  local r = rng() * total
  for i = 1, #entries do
    r = r - (entries[i][weightKey] or 0)
    if r < 0 then return entries[i], i end
  end
  return entries[#entries], #entries
end
