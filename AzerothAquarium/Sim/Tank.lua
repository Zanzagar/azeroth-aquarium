-- Pure tank population (first slice): swimmers made from fishing catches, capped capacity,
-- stepped by Motion. Rendering lives in UI/; persistence comes with the progression design.
local _, ns = ...
local Motion = ns.Motion

local Tank = {}
Tank.__index = Tank
ns.Tank = Tank

Tank.DEFAULT_CAPACITY = 12

-- Movement style per item subclass is a placeholder until species data exists; default midwater.
local STYLE_BY_QUALITY = { [0] = "bottom", [1] = "midwater", [2] = "darter", [3] = "surface", [4] = "lurker", [5] = "drifter" }

function Tank.new(rng, capacity)
  return setmetatable({ rng = rng, capacity = capacity or Tank.DEFAULT_CAPACITY, swimmers = {}, nextId = 0 }, Tank)
end

-- catch: a capture/catch record { itemID, name, quality, item = { icon, classID, subClassID } }.
-- Returns the swimmer, or nil when the catch has nothing to show (no item).
function Tank:AddFromCatch(catch)
  if type(catch) ~= "table" or not catch.itemID then return nil end
  local icon = (catch.item and catch.item.icon) or catch.texture
  self.nextId = self.nextId + 1
  local s = Motion.newSwimmer(self.rng, STYLE_BY_QUALITY[catch.quality or 1] or "midwater")
  s.id = self.nextId
  s.itemID, s.name, s.quality, s.icon = catch.itemID, catch.name, catch.quality, icon
  self.swimmers[#self.swimmers + 1] = s
  while #self.swimmers > self.capacity do table.remove(self.swimmers, 1) end
  return s
end

function Tank:Step(dt)
  for i = 1, #self.swimmers do Motion.step(self.swimmers[i], dt, self.rng) end
end

function Tank:Count() return #self.swimmers end
