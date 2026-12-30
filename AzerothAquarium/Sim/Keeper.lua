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
-- TUNABLE: at R1's last level XP still goes into xp and total, and pays nothing. R2 decides what it buys.
function Keeper.add(k, xp)
  local path, levels, glimmer = ns.KeeperPath, {}, 0
  k.xp, k.total = k.xp + xp, k.total + xp
  while k.level < path.r1Cap and k.xp >= ns.KP.need(k.level) do
    k.xp = k.xp - ns.KP.need(k.level)
    k.level = k.level + 1
    local purse = ns.KP.K106.glimmerPerLevel * k.level
    glimmer = glimmer + purse
    levels[#levels + 1] = { level = k.level, purse = purse, reward = path.line(k.level),
      rung = path.rewards[k.level][1].rung }
  end
  return levels, glimmer
end

-- What the windows show. next is nil at R1's last level.
function Keeper.view(k)
  local path, after = ns.KeeperPath, k.level + 1
  local capped = k.level >= path.r1Cap
  return {
    level = k.level, xp = k.xp, need = ns.KP.need(k.level), total = k.total, capped = capped, rank = path.rank(k.level),
    next = not capped and { level = after, reward = path.head(after), rung = path.rewards[after][1].rung } or nil,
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
function Keeper.repair(k)
  local cap, need, notes = ns.KeeperPath.r1Cap, ns.KP.need, {}
  if k.skills ~= nil and type(k.skills) ~= "table" then
    k.skills = nil
    notes[#notes + 1] = "keeper.skills was damaged: waiting for a new baseline"
  elseif k.skills and k.skills.fishing ~= nil and (not sound(k.skills.fishing) or k.skills.fishing < 1) then
    k.skills.fishing = nil
    notes[#notes + 1] = "keeper.skills.fishing was damaged: waiting for a new baseline"
  end
  local level = sound(k.level) and k.level >= 1 and k.level <= cap and k.level or nil
  local xp, total = sound(k.xp) and k.xp or nil, sound(k.total) and k.total or nil
  local function covers(l) return l < cap and xp ~= nil and xp >= need(l) end
  local again = Keeper.new()
  Keeper.add(again, total or 0)
  if not level then
    level = again.level
    while not total and covers(level) do level = level + 1 end -- the lowest one that can hold this much
  end
  -- total places the Keeper when xp is lost, does not fit the level or agrees with it, but never on a lower level.
  if (not xp or covers(level) or xp == again.xp) and again.level >= level then level, xp = again.level, again.xp end
  if not xp or covers(level) then xp = 0 end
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
