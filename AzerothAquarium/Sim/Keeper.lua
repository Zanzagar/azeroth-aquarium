-- Keeper XP, levels and purses. Pure. Shape: docs/design/living-barrel.md section 1, `keeper`.
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01: "so there is always something exciting to be
-- progressing toward". What a level costs is ns.KP.need (K101), what it brings is ns.KeeperPath.
local _, ns = ...

local Keeper = {}
ns.Keeper = Keeper

-- xp is what is left inside the present level, so that a later curve keeps every earned level
-- (docs/design/consolidation.md:258-261). total is the lifetime sum.
function Keeper.new() return { level = 1, xp = 0, total = 0 } end

-- Adds XP, a whole number. Returns the levels it made, in order, and the Glimmer of their purses (K106) in all.
-- Repair also uses the old ceiling while reading an older save, before any purse has been paid.
local function add(k, xp, cap)
  local path, levels, glimmer = ns.KeeperPath, {}, 0
  k.xp, k.total = k.xp + xp, k.total + xp
  while k.level < cap and k.xp >= ns.KP.need(k.level) do
    k.xp = k.xp - ns.KP.need(k.level)
    k.level = k.level + 1
    local purse = ns.KP.K106.glimmerPerLevel * k.level
    glimmer = glimmer + purse
    levels[#levels + 1] = { level = k.level, purse = purse, reward = path.line(k.level),
      rung = path.future(k.level) }
  end
  return levels, glimmer
end

function Keeper.add(k, xp) return add(k, xp, ns.KeeperPath.cap()) end

-- What the windows show. next is nil at the last level.
function Keeper.view(k)
  local path, after = ns.KeeperPath, k.level + 1
  local capped = k.level >= path.cap()
  return {
    level = k.level, xp = k.xp, need = ns.KP.need(k.level), total = k.total, capped = capped, rank = path.rank(k.level),
    next = not capped and { level = after, reward = path.head(after), rung = path.future(after) } or nil,
  }
end

-- A number a save may hold (living-barrel.md section 1).
local function sound(v) return type(v) == "number" and v >= 0 and v < 2 ^ 53 and v == math.floor(v) end

-- First evening 1D. Keep the actual high-water mark even above K102's last paying point.
-- A character's first reading raises the account best without paying for any of those points.
function Keeper.fishing(k, rank, first)
  if not sound(rank) or rank < 1 then return nil end
  k.skills = k.skills or {}
  local best = k.skills.fishing
  if best and rank <= best then return 0 end
  k.skills.fishing = rank
  if first or not best then return 0 end
  return (math.min(rank, 300) - math.min(best, 300)) * ns.KP.K102.skillPointXP
end

-- Mends a Keeper out of a save where it stands. Returns a list of notes, empty when nothing was wrong.
-- In R1 total is the cost of the levels and xp together, so either half brings back the other. A level put back too low,
-- or xp that covers the next level, would pay a purse for nothing, and no repair grants anything (living-barrel.md
-- section 7). A later rung that raises the last level or changes the curve first settles xp in its migration.
function Keeper.repair(k, oldCap)
  local cap, need, notes = oldCap or ns.KeeperPath.cap(), ns.KP.need, {}
  local level = sound(k.level) and k.level >= 1 and k.level <= cap and k.level or nil
  local xp, total = sound(k.xp) and k.xp or nil, sound(k.total) and k.total or nil
  local function covers(l) return l < cap and xp ~= nil and xp >= need(l) end
  local again = Keeper.new()
  add(again, total or 0, cap)
  if not level then
    level = again.level
    while not total and covers(level) do level = level + 1 end -- the lowest one that can hold this much
  end
  -- total places the Keeper when xp is lost, does not fit the level or agrees with it, but never on a lower level.
  if (not xp or covers(level) or xp == again.xp) and again.level >= level then level, xp = again.level, again.xp end
  if not xp or covers(level) then xp = 0 end
  -- Only at the old cap could XP have piled up for new levels. Settle it through Keeper.add before
  -- ordinary repair can match the same leftover XP at a higher level and skip that level's purse.
  if oldCap and again.level == oldCap and again.xp >= need(oldCap) then
    if level == oldCap then
      xp = math.max(xp, again.xp)
    else
      total = nil -- a lower level and its fitting XP contradict the lifetime sum
    end
  end
  if not total then
    total = xp
    for l = 1, level - 1 do total = total + need(l) end
    total = math.min(total, 2 ^ 53 - 1)
  end
  for _, field in ipairs({ { "level", level }, { "xp", xp }, { "total", total } }) do
    local name, value = field[1], field[2]
    if k[name] ~= value then
      k[name] = value
      notes[#notes + 1] = "keeper." .. name .. " was damaged: now " .. ("%.0f"):format(value)
    end
  end
  return notes
end

-- The Path's records live alongside level and XP. A lost choice, rank or credit never pays a reward.
function Keeper.newPath()
  local path = ns.Bank.newState()
  path.offers, path.skills, path.free = ns.Offers.newState(), {}, { respec = 0, stall = {} }
  return ns.Util.mergeDefaults(path, ns.Talents.newState())
end

local function credits(list)
  local keys, count = {}, 0
  for i, price in pairs(list) do
    count = count + 1
    if sound(i) and i > 0 and sound(price) and price > 0 then keys[#keys + 1] = i end
  end
  table.sort(keys)
  if #keys == count and (count == 0 or keys[count] == count) then return list end
  local kept = {}
  for i, key in ipairs(keys) do kept[i] = list[key] end
  return kept
end

function Keeper.repairPath(k, week)
  local notes = {}
  local function mend(t, name, value, prefix)
    t[name] = value
    notes[#notes + 1] = "keeper." .. (prefix or "") .. name .. " was damaged: " ..
      (value == nil and "dropped" or type(value) == "table" and "repaired" or "now 0")
  end
  if not ns.Talents.valid(k.talents, k.level) then mend(k, "talents", {}) end
  if not sound(k.respecFeeAt) then mend(k, "respecFeeAt", 0) end
  if type(k.offers) ~= "table" then mend(k, "offers", ns.Offers.newState()) end
  if next(k.offers) ~= nil then
    local rung = ns.KeeperPath.shipped
    local pool = ns.Stall.pool(ns.DecorData, rung)
    for _, line in ipairs(ns.Offers.repair(k.offers, rung, k.level, pool)) do notes[#notes + 1] = line end
  end
  for _, line in ipairs(ns.Bank.repair(k, week)) do notes[#notes + 1] = line end
  if k.title ~= nil and (type(k.title) ~= "string" or k.title == "") then mend(k, "title", nil) end
  if type(k.skills) ~= "table" then mend(k, "skills", {}) end
  for _, skill in ipairs({ "fishing", "cooking" }) do
    local best = k.skills[skill]
    if best ~= nil and (not sound(best) or best < 1) then mend(k.skills, skill, nil, "skills.") end
  end
  if type(k.free) ~= "table" then mend(k, "free", { respec = 0, stall = {} }) end
  if not sound(k.free.respec) then mend(k.free, "respec", 0, "free.") end
  local kept = type(k.free.stall) == "table" and credits(k.free.stall) or {}
  if kept ~= k.free.stall then mend(k.free, "stall", kept, "free.") end
  return notes
end
