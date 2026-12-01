-- Pure tank population (first slice): swimmers made from classified fishing catches, capped capacity,
-- stepped by Motion. Rendering lives in UI/; persistence comes with the progression design.
-- Classification is passed in (Main.lua runs Sim/Classify with Data/Catalog), so this file needs
-- neither at load time. docs/design/owner-forks.md#decided-catch-types-2026-12-01: fish live in the
-- tank; every other catch is kept as a find until its own home (decor, collections, trophy wall) exists.
local _, ns = ...
local Motion = ns.Motion
local Util = ns.Util

local Tank = {}
Tank.__index = Tank
ns.Tank = Tank

Tank.DEFAULT_CAPACITY = 12
Tank.MAX_FINDS = 50 -- finds kept in memory (not saved); the oldest goes first

-- Movement style per item subclass is a placeholder until species data exists; default midwater.
local STYLE_BY_QUALITY = { [0] = "bottom", [1] = "midwater", [2] = "darter", [3] = "surface", [4] = "lurker", [5] = "drifter" }

-- Whether a classified catch lives in the tank: kind "fish", or a trophy the classifier sends to the
-- tank as a living fish. Sim/Classify.lua sends fish to "tank" and trophies only to "trophyWall", so
-- today no trophy swims. Junk, coins, treasure and the rest never do.
function Tank.IsResident(kind, details)
  if kind == "fish" then return true end
  if kind ~= "trophy" or type(details) ~= "table" or type(details.destinations) ~= "table" then return false end
  for _, where in ipairs(details.destinations) do
    if where == "tank" then return true end
  end
  return false
end

function Tank.new(rng, capacity)
  return setmetatable({ rng = rng, capacity = capacity or Tank.DEFAULT_CAPACITY, swimmers = {}, nextId = 0,
    finds = {}, maxFinds = Tank.MAX_FINDS }, Tank)
end

-- catch: Catch's CATCH_CONFIRMED event (flat icon) or a capture record { itemID, name, quality,
-- item = { icon, ... } }; kind and details: Classify.catch's answer for it.
-- Returns one new swimmer carrying kind and details, or nil when the catch has no item or its kind
-- does not live in the tank (Tank.IsResident). The oldest swimmer leaves once the tank is full.
function Tank:AddFromCatch(catch, kind, details)
  if type(catch) ~= "table" or not catch.itemID or not Tank.IsResident(kind, details) then return nil end
  local icon = (type(catch.item) == "table" and catch.item.icon) or catch.icon or catch.texture
  self.nextId = self.nextId + 1
  local s = Motion.newSwimmer(self.rng, STYLE_BY_QUALITY[catch.quality or 1] or "midwater")
  s.id = self.nextId
  s.itemID, s.name, s.quality, s.icon = catch.itemID, catch.name, catch.quality, icon
  s.kind, s.details = kind, details
  self.swimmers[#self.swimmers + 1] = s
  while #self.swimmers > self.capacity do table.remove(self.swimmers, 1) end
  return s
end

-- How many fish a catch is: its qty (a Luremaster stack is several fish; docs/design/gdd.md:221 rolls
-- once per fish), at least 1, and never more than the tank holds.
function Tank:UnitsOf(catch)
  local qty = tonumber(catch.qty)
  if not qty or qty ~= qty or qty < 1 then return 1 end
  return math.min(math.floor(qty), self.capacity)
end

-- Admit(catch, kind, details) -> "swim", { swimmer, ... } | "find", find | nil (no item).
-- A resident adds one swimmer per unit; anything else is kept in the capped finds list, which the
-- tank window does not draw. A find is a copy of the catch plus its kind and details.
function Tank:Admit(catch, kind, details)
  if type(catch) ~= "table" or not catch.itemID then return nil end
  if Tank.IsResident(kind, details) then
    local added = {}
    for i = 1, self:UnitsOf(catch) do added[i] = self:AddFromCatch(catch, kind, details) end
    return "swim", added
  end
  local find = Util.shallowCopy(catch)
  find.kind, find.details = kind, details
  Util.pushCapped(self.finds, find, self.maxFinds)
  return "find", find
end

function Tank:Step(dt)
  for i = 1, #self.swimmers do Motion.step(self.swimmers[i], dt, self.rng) end
end

function Tank:Count() return #self.swimmers end
