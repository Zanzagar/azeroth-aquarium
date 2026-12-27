-- Talents: spending points, checking a build, what it gives, and taking it back. Pure.
-- Implements docs/design/owner-forks.md#decided-power-from-levels-2026-12-07: "Talent points come only from levels (46 at
-- the cap)". The rules are docs/design/keepers-path.md:188-208 (kp below) and K55; the trees are ns.TalentsData.
-- ranks is a build, { [id] = rank }: the saved keeper.talents, or a copy of it while an Apply is pending.
local _, ns = ...

local Talents = {}
ns.Talents = Talents

-- state, below, is any table with these fields: rung 2 puts them into the saved `keeper` (docs/design/gdd.md:741).
-- respecFeeAt is the server day of the last paid respec, 0 for none.
function Talents.newState() return { talents = {}, respecFeeAt = 0 } end

local function find(id)
  for _, node in ipairs(ns.TalentsData.nodes) do
    if node.id == id then return node end
  end
end

-- The points a Keeper of this level has in all.
function Talents.points(level)
  local K55 = ns.K.K55
  return math.max(0, level - K55.fromKeeper + 1) * K55.perLevel
end

-- The points in one tree, or in all three when tree is nil; with a tier, only those in the tiers below it.
function Talents.spent(ranks, tree, tier)
  local sum = 0
  for _, node in ipairs(ns.TalentsData.nodes) do
    if (not tree or node.tree == tree) and (not tier or node.tier < tier) then sum = sum + (ranks[node.id] or 0) end
  end
  return sum
end

-- The points in its tree that open a tier (kp:191).
local function opensAt(tier) return ns.K.K55.pointsPerTier * (tier - 1) end

-- Whether a rank of this node can be bought now. If not, why: "unknown" (no such node), "max" (it is full), "tier" (its
-- tier is closed) or "points" (none left), the first that applies.
function Talents.canSpend(ranks, id, level)
  local node = find(id)
  if not node then return false, "unknown" end
  if (ranks[id] or 0) >= node.ranks then return false, "max" end
  if Talents.spent(ranks, node.tree) < opensAt(node.tier) then return false, "tier" end
  if Talents.spent(ranks) >= Talents.points(level) then return false, "points" end
  return true
end

-- Buys it if it can, and returns the same.
function Talents.spend(ranks, id, level)
  local ok, reason = Talents.canSpend(ranks, id, level)
  if ok then ranks[id] = (ranks[id] or 0) + 1 end
  return ok, reason
end

-- Whether points spent one by one could have made this build at this level. If not, why: canSpend's reasons, or "damaged"
-- for a rank that is no whole number or a build that is no table. A tier needs its points in the tiers below it: none in
-- the tier itself or above it can have come first.
function Talents.valid(ranks, level)
  if type(ranks) ~= "table" then return false, "damaged" end
  for id in pairs(ranks) do
    if not find(id) then return false, "unknown" end
  end
  for _, node in ipairs(ns.TalentsData.nodes) do
    local rank = ranks[node.id]
    if rank ~= nil then
      if type(rank) ~= "number" or rank < 0 or rank ~= math.floor(rank) then return false, "damaged" end
      if rank > node.ranks then return false, "max" end
    end
  end
  for _, node in ipairs(ns.TalentsData.nodes) do
    if (ranks[node.id] or 0) > 0 and Talents.spent(ranks, node.tree, node.tier) < opensAt(node.tier) then
      return false, "tier"
    end
  end
  if Talents.spent(ranks) > Talents.points(level) then return false, "points" end
  return true
end

-- What a valid build gives once the systems of R1 to `rung` have shipped: { [effect] = amount }, in the units that
-- Data/Talents.lua explains. An effect it does not give has no key.
function Talents.effects(ranks, rung)
  local effects = {}
  for _, node in ipairs(ns.TalentsData.nodes) do
    local rank = ranks[node.id] or 0
    if rank > 0 and node.rung <= rung then effects[node.effect] = node.perRank * rank end
  end
  return effects
end

-- What a respec costs today, in Glimmer. respecDay and today are numbers of server days (ns.Clock.day).
-- TUNABLE [T]: K55 says that the fee falls over 30 days, not how: it falls by the same amount each day.
function Talents.fee(respecDay, today)
  local K55, days = ns.K.K55, ns.TalentsData.TUNE.neverRespecDays
  if respecDay and respecDay > 0 then days = math.max(0, today - respecDay) end
  local fallen = (K55.respecGlimmer - K55.respecFloor) * math.min(1, days / K55.respecDays)
  return math.floor(K55.respecGlimmer - fallen + 0.5)
end

-- Takes every point back. Returns the Glimmer it costs, which the caller takes: it asks Talents.fee first. free is a
-- Provision's respec (kp:224).
-- TUNABLE [T]: a free respec, or one with no point to take back, costs nothing and leaves the fee's day as it was.
function Talents.respec(state, today, free)
  local cost = 0
  if not free and Talents.spent(state.talents) > 0 then
    cost = Talents.fee(state.respecFeeAt, today)
    state.respecFeeAt = today
  end
  for id in pairs(state.talents) do state.talents[id] = nil end
  return cost
end
