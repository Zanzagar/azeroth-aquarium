-- WoW glue: the one place that resolves client API functions by name. Everything here
-- tolerates a missing function (the client build may differ from the dump we coded against).
local _, ns = ...

local Env = {}
ns.Env = Env

-- Resolve "GetTime" or "C_Item.GetItemInfo" from the global table without erroring.
function Env.resolve(path)
  local cur = _G
  for part in string.gmatch(path, "[^%.]+") do
    if type(cur) ~= "table" then return nil end
    cur = cur[part]
  end
  return cur
end

-- Call an API by name; returns nothing if it is missing or errors (errors are counted).
Env.failures = {}
function Env.call(path, ...)
  local fn = Env.resolve(path)
  if type(fn) ~= "function" then return end
  local results = { pcall(fn, ...) }
  if not results[1] then
    Env.failures[path] = (Env.failures[path] or 0) + 1
    return
  end
  return unpack(results, 2, table.maxn(results))
end

function Env.presence(paths)
  local out = {}
  for i = 1, #paths do out[paths[i]] = type(Env.resolve(paths[i])) end
  return out
end

function Env.isSecret(v)
  local f = issecretvalue
  if type(f) ~= "function" then return false end
  local ok, res = pcall(f, v)
  return ok and res == true
end

function Env.now() return GetTime() end

-- GUID "Type-a-b-c-d-ID-spawn" -> type, numeric ID (creatures/gameobjects); drops server/spawn parts.
function Env.guidKind(guid)
  if type(guid) ~= "string" or Env.isSecret(guid) then return nil end
  local parts = {}
  for p in string.gmatch(guid, "[^%-]+") do parts[#parts + 1] = p end
  local kind = parts[1]
  local id
  if kind == "Creature" or kind == "GameObject" or kind == "Vehicle" or kind == "Pet" then
    id = tonumber(parts[6])
  end
  return kind, id
end

function Env.itemIDFromLink(link)
  if type(link) ~= "string" or Env.isSecret(link) then return nil end
  return tonumber(link:match("item:(%d+)"))
end

function Env.print(msg)
  local frame = DEFAULT_CHAT_FRAME
  local line = "|cff33ccffAzeroth Aquarium|r: " .. tostring(msg)
  if frame and frame.AddMessage then frame:AddMessage(line) else print(line) end
end
