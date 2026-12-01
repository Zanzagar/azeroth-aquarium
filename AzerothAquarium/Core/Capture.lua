-- Pure client-evidence recorder. Stores sanitized records into a SavedVariables table so a
-- /reload or logout writes them to WTF/.../SavedVariables/AzerothAquarium.lua, where they
-- become test fixtures. Never stores functions, userdata, secret values or other players' names.
local _, ns = ...
local Util = ns.Util

local Capture = {}
Capture.__index = Capture
ns.Capture = Capture

local MAX_EVENTS = 600
local MAX_CATCHES = 2000
local MAX_DEPTH = 3
local MAX_STRING = 300

-- opts: isSecret(v)->bool, now()->number (session clock), maxEvents, maxCatches
function Capture.new(store, opts)
  opts = opts or {}
  local self = setmetatable({
    store = store,
    isSecret = opts.isSecret or function() return false end,
    now = opts.now or function() return 0 end,
    maxEvents = opts.maxEvents or MAX_EVENTS,
    maxCatches = opts.maxCatches or MAX_CATCHES,
  }, Capture)
  store.events = store.events or {}
  store.catches = store.catches or {}
  store.meta = store.meta or {}
  store.apiPresence = store.apiPresence or {}
  return self
end

function Capture:Enabled() return self.store.enabled ~= false end

function Capture:Sanitize(v, depth)
  depth = depth or 0
  if self.isSecret(v) then return "<secret>" end
  local tv = type(v)
  if tv == "nil" or tv == "boolean" then return v end
  if tv == "number" then
    if v ~= v then return "<nan>" end
    if v == math.huge or v == -math.huge then return tostring(v) end
    return v
  end
  if tv == "string" then
    if #v > MAX_STRING then return v:sub(1, MAX_STRING) .. "..." end
    return v
  end
  if tv == "table" then
    if depth >= MAX_DEPTH then return "<table>" end
    local out, n = {}, 0
    for k, val in pairs(v) do
      n = n + 1
      if n > 64 then out["<truncated>"] = true; break end
      local sk = (type(k) == "string" or type(k) == "number") and k or tostring(k)
      out[sk] = self:Sanitize(val, depth + 1)
    end
    return out
  end
  return "<" .. tv .. ">"
end

-- Pack varargs into a sanitized array that preserves nil positions via n.
function Capture:Pack(...)
  local n = select("#", ...)
  local out = { n = n }
  for i = 1, n do out[i] = self:Sanitize((select(i, ...))) end
  return out
end

function Capture:Event(name, fields)
  if not self:Enabled() then return end
  local rec = { t = Util.round(self.now(), 3), e = name }
  if fields then
    for k, v in pairs(fields) do rec[k] = self:Sanitize(v) end
  end
  Util.pushCapped(self.store.events, rec, self.maxEvents)
  return rec
end

function Capture:Catch(record)
  if not self:Enabled() then return end
  local rec = self:Sanitize(record)
  Util.pushCapped(self.store.catches, rec, self.maxCatches)
  return rec
end

function Capture:SetMeta(key, value) self.store.meta[key] = self:Sanitize(value) end

function Capture:SetApiPresence(map)
  local out = {}
  for k, v in pairs(map) do out[k] = v end
  self.store.apiPresence = out
end

function Capture:Clear()
  self.store.events = {}
  self.store.catches = {}
end
