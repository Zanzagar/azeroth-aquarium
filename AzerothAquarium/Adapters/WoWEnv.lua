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
  -- FrameScript.md:297-303. If the check itself is refused, the value is unsafe to inspect or save.
  if type(f) ~= "function" then return true end
  local ok, res = pcall(f, v)
  return not ok or res ~= false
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

-- What the Living Barrel asks the client (docs/design/living-barrel.md). Each answer is plain and safe to keep: a secret,
-- a missing API, an error and a value of the wrong kind all count as no answer, and the next source is asked.
-- Signatures: ForeverAPI d7ba56e, docs/systems/.

-- The value if it is a plain, non-empty string, else nil.
local function text(v)
  if Env.isSecret(v) or type(v) ~= "string" or v == "" then return nil end
  return v
end

-- The value as a whole number if it is a plain number from min to max, else nil. The save and Rolls.seedFrom take whole
-- numbers only, below 2^53 (gdd.md:732; Sim/Rolls.lua).
local function whole(v, min, max)
  if Env.isSecret(v) or type(v) ~= "number" or not (v >= min and v <= (max or 2^53 - 1)) then return nil end
  return math.floor(v)
end

-- What to ask the client, and the item's row in Data/Catalog.lua or an empty one. Both nil without a usable item ID: the
-- client's item calls refuse nil, and a secret cannot be looked up.
local function item(itemID)
  local id = whole(itemID, 1)
  if not id or id ~= itemID then return nil end
  return id, ns.Catalog.byID[id] or {}
end

-- The client's name (Item.md:547-549), which it may not have yet; else the catalogue's; else "Item <id>".
function Env.itemName(itemID)
  local id, row = item(itemID)
  if not id then return "Item ?" end
  return text((Env.call("C_Item.GetItemInfo", id))) or row.name or "Item " .. id
end

-- The client's icon, a file ID (Item.md:537-539); else the catalogue's; else INV_Misc_Fish_02, the TOC's own icon.
local FISH_ICON = 133888
function Env.itemIcon(itemID)
  local id, row = item(itemID)
  if not id then return FISH_ICON end
  return whole(Env.call("C_Item.GetItemIconByID", id), 1) or row.icon or FISH_ICON
end

-- The client's quality, 0 Poor to 7 Heirloom (Enum.ItemQuality; its 8 is the WoW Token, no quality of a catch); else the
-- catalogue's; else Common.
local COMMON = 1
function Env.itemQuality(itemID)
  local id, row = item(itemID)
  if not id then return COMMON end
  local _, _, quality = Env.call("C_Item.GetItemInfo", id)
  return whole(quality, 0, 7) or row.quality or COMMON
end

-- "First-Last": Forever's UnitFullName gives the last name in the realm's place (Unit.md:976-978; docs/research/
-- fishing-log-addon.md:421; Comm:IsSelf has the other forms). The first name alone while the client gives no last one, as
-- early in loading, so ask again for each roll. "?" without a first name.
-- PRIVATE: only to be hashed into a roll's seed. Never store, print, log or export it.
function Env.characterName()
  local first, last = Env.call("UnitFullName", "player")
  first, last = text(first), text(last)
  if not first then return "?" end
  return last and first .. "-" .. last or first
end

-- Which kind of character caught a fish, naming nobody (living-barrel.md section 7): class ID x 1000 + race ID, the third
-- values of UnitClass and UnitRace (Unit.md:779-781, 2092-2094). 0: unknown. Always below 100000.
function Env.who()
  local _, _, class = Env.call("UnitClass", "player")
  local _, _, race = Env.call("UnitRace", "player")
  class, race = whole(class, 1, 99), whole(race, 1, 999)
  return class and race and class * 1000 + race or 0
end

-- Whether the character is in an instance: IsInInstance's first value (Instance.md:135-142). nil: unknown, which is no "no".
function Env.inInstance()
  local inside = Env.call("IsInInstance")
  if Env.isSecret(inside) or type(inside) ~= "boolean" then return nil end
  return inside
end

-- The server's time in whole seconds (SystemTime.md:33-35), or 0, the contract's unknown time, when the client does not say.
-- Never the PC's own clock: one wrong reading would end a released fish's 24 hours for good (ns.Aquarium.expire).
function Env.serverTime()
  return whole(Env.call("GetServerTime"), 1) or 0
end

-- Whole seconds until the daily reset (DateAndTime.md:71-73), or nil when the client does not say.
function Env.untilDailyReset()
  return whole(Env.call("C_DateAndTime.GetSecondsUntilDailyReset"), 0)
end

function Env.print(msg)
  local frame = DEFAULT_CHAT_FRAME
  local line = "|cff33ccffAzeroth Aquarium|r: " .. tostring(msg)
  if frame and frame.AddMessage then frame:AddMessage(line) else print(line) end
end

-- Keeper's Path. Stub-verified against ForeverAPI d7ba56e, docs/systems/. The client probes remain open.
-- DateAndTime.md:80. The reset may be due now.
function Env.untilWeeklyReset()
  return whole(Env.call("C_DateAndTime.GetSecondsUntilWeeklyReset"), 0)
end

local function boolean(v)
  if not Env.isSecret(v) and type(v) == "boolean" then return v end
  return nil
end

-- PlayerScript.md:1519. P9 must still check the last answer at logout.
function Env.resting() return boolean(Env.call("IsResting")) end

local function positive(v)
  local n = whole(v, 1)
  if n and n == v then return n end
  return nil
end

-- GetProfessions and GetProfessionInfo (docs/research/forever-api.md:181-189, Capture/Probe.lua:316-320).
-- P10 remains open. Missing may mean unlearned or just not ready. Never take it as a rank or a baseline.
local function rank(index)
  if not positive(index) then return nil end
  local _, _, value = Env.call("GetProfessionInfo", index)
  return positive(value)
end

function Env.skills()
  local _, _, _, fishing, cooking = Env.call("GetProfessions")
  return { fishing = rank(fishing), cooking = rank(cooking) }
end

-- Title.md:39. P29 must still check Master Angler (mask 37, docs/research/boss-and-shore-assets.md:351).
function Env.titleKnown(maskID)
  if not positive(maskID) then return nil end
  return boolean(Env.call("IsTitleKnown", maskID))
end

-- UI_ERROR_MESSAGE, as heard by Adapters/Line.lua. P14 still needs a real escape.
function Env.gotAway(_, message)
  return text(message) ~= nil and message == text(Env.resolve("ERR_FISH_ESCAPED"))
end

-- CHAT_MSG_LOOT, P10. Match the whole localized format, quoting literal punctuation. The item field may
-- carry the client's colour prefix and reset. Support reordered %1$s and %2$d as well as %s and %d.
local function linkID(line)
  local payload = line:match("|Hitem:([^|]+)|h[^|]*|h")
  local digits = payload and (payload:match("^(%d+):") or payload:match("^(%d+)$"))
  return digits and positive(tonumber(digits))
end

local function creation(line, format)
  if not text(format) then return nil end
  local pattern, field, count = {}, false, false
  local fmt = format:gsub("%%1%$s", "%%s"):gsub("%%2%$d", "%%d")
  local i = 1
  while i <= #fmt do
    local c = fmt:sub(i, i)
    if c == "%" then
      i = i + 1
      local code = fmt:sub(i, i)
      if code == "s" and not field then field, c = true, "(.+)"
      elseif code == "d" and not count then count, c = true, "[1-9]%d*"
      elseif code == "%" then c = "%%"
      else return nil end
    elseif c:find("[%(%)%.%+%-%*%?%[%]%^%$]") then
      c = "%" .. c
    end
    pattern[#pattern + 1] = c
    i = i + 1
  end
  if not field then return nil end
  local link = line:match("^" .. table.concat(pattern) .. "$")
  if not link then return nil end
  link = link:gsub("^|cn[%w_]+:", ""):gsub("^|c%x%x%x%x%x%x%x%x", ""):gsub("|r$", "")
  if link:match("^|Hitem:%d+[^|]*|h[^|]*|h$") then return linkID(link) end
end

function Env.createdItem(line)
  if not text(line) then return nil end
  return creation(line, Env.resolve("LOOT_ITEM_CREATED_SELF"))
    or creation(line, Env.resolve("LOOT_ITEM_CREATED_SELF_MULTIPLE"))
end

-- The 12th payload value identifies the player (Adapters/Catch.lua:391). Loot alone is no catch.
function Env.lootedItem(line, guid)
  if not text(line) or not text(guid) or guid ~= text(Env.call("UnitGUID", "player")) then return nil end
  return linkID(line)
end

-- Called only by a click. P15 checks whether the client's reload really follows the request.
function Env.reload()
  if boolean(Env.call("InCombatLockdown")) ~= false then return false end
  local reload = Env.resolve("ReloadUI")
  if type(reload) ~= "function" then return false end
  local ok = pcall(reload)
  return ok
end
