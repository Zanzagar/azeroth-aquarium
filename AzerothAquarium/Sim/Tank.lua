-- What swims: a pure list of swimmers, stepped by Motion and drawn by UI/. Two ways fill it.
-- Tank:Sync draws the saved residents (docs/design/brief.md#decided-gdd-plan-2026-12-01, docs/design/gdd.md:311-320). A
-- swimmer is a picture of a resident: it copies a few facts, and nothing here owns, keeps or saves a fish.
-- Tank:Admit takes classified catches: fish to swim, as far as there is room, for a tank without saved residents, and finds.
-- ns.Living brings it only the finds. Classification is passed in, so this file needs neither Sim/Classify nor Data/Catalog
-- at load time. docs/design/owner-forks.md#decided-catch-types-2026-12-01: fish live in the tank; every other catch is kept
-- as a find until its own home (decor, collections, trophy wall) exists.
local _, ns = ...
local Motion = ns.Motion
local Util = ns.Util

local Tank = {}
Tank.__index = Tank
ns.Tank = Tank

Tank.DEFAULT_CAPACITY = 12
Tank.MAX_FINDS = 50 -- finds kept in memory (not saved); the oldest goes first

-- TUNABLE: how the drawn fish behave, where no document gives a number. Provisional defaults.
Tank.TUNABLE = {
  provisional = true,
  surface = 0.95, -- where a new fish starts: the top of the surface dwellers' band in ns.Motion
  floor = 0.04, -- where a sulking fish lies: as deep as a bottom dweller goes in ns.Motion
  -- Parts of a fish's own speed. peckish: slower, yet still going about. sulking: a fish that seeks swims 2.2 times as
  -- fast (Motion.step), so 0.25 comes to 0.55, just below a peckish one.
  speed = { peckish = 0.6, sulking = 0.25 },
}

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
  return setmetatable({ rng = rng, capacity = capacity or Tank.DEFAULT_CAPACITY, swimmers = {}, nextId = 0, synced = false,
    finds = {}, maxFinds = Tank.MAX_FINDS }, Tank)
end

-- catch: Catch's CATCH_CONFIRMED event (flat icon) or a capture record { itemID, name, quality,
-- item = { icon, ... } }; kind and details: Classify.catch's answer for it.
-- Returns one new swimmer carrying kind and details, or nil when the catch has no item, its kind does not live in the tank
-- (Tank.IsResident), or the tank is full: nobody leaves for a newcomer (docs/design/gdd.md:313).
function Tank:AddFromCatch(catch, kind, details)
  if type(catch) ~= "table" or not catch.itemID or not Tank.IsResident(kind, details) then return nil end
  if #self.swimmers >= self.capacity then return nil end
  local icon = (type(catch.item) == "table" and catch.item.icon) or catch.icon or catch.texture
  self.nextId = self.nextId + 1
  local s = Motion.newSwimmer(self.rng, STYLE_BY_QUALITY[catch.quality or 1] or "midwater")
  s.id = -self.nextId -- below 0: a resident's id is above 0, and one id must never mean two fish
  s.itemID, s.name, s.quality, s.icon = catch.itemID, catch.name, catch.quality, icon
  s.kind, s.details = kind, details
  self.swimmers[#self.swimmers + 1] = s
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
-- A resident adds one swimmer per unit while there is room, so the list can be empty; anything else is kept in the capped finds list, which the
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

-- What a swimmer copies of its row.
local COPIED = { "itemID", "name", "icon", "quality", "mood", "q", "grade", "sheen", "mark", "lunker" }

-- Sync(list, capacity): from now on exactly the fish of the list swim, in its order.
-- list = { { id, itemID, name, icon, quality, style, mood, q, grade, sheen, mark, lunker }, ... }, one row for each resident on
-- display. id: the resident's own, above 0. style: a key of Motion.STYLES. mood: as ns.Care.mood gives it. mark: the name of a
-- matched one, else nil.
-- A fish that was here keeps its place. A new one comes down from the surface, but at the first Sync after a login nobody
-- was just caught, so everyone starts somewhere at random. capacity is only what the tank says it holds: no fish leaves
-- because of it (docs/design/gdd.md:313).
function Tank:Sync(list, capacity)
  local tunable, present, swimmers = Tank.TUNABLE, {}, {}
  for _, s in ipairs(self.swimmers) do present[s.id] = s end
  for i, row in ipairs(list) do
    local s = present[row.id]
    if not s then
      s = Motion.newSwimmer(self.rng, row.style, { y = self.synced and tunable.surface or nil })
      s.id, s.ownSpeed = row.id, s.speedScale
    elseif s.styleName ~= row.style then
      s.style, s.styleName = Motion.STYLES[row.style] or Motion.STYLES.midwater, row.style
      Motion.pickTarget(s, self.rng) -- the old target may lie outside the new style's band
    end
    for _, field in ipairs(COPIED) do s[field] = row[field] end
    s.speedScale = s.ownSpeed * (tunable.speed[s.mood] or 1)
    if s.mood == "sulking" then Motion.seek(s, s.x, tunable.floor) else Motion.seek(s, nil) end
    swimmers[i] = s
  end
  self.swimmers, self.capacity, self.synced = swimmers, capacity, true
end

function Tank:Step(dt)
  for i = 1, #self.swimmers do Motion.step(self.swimmers[i], dt, self.rng) end
end

function Tank:Count() return #self.swimmers end
