-- What each Keeper level brings, for levels 2-10. Implements docs/design/brief.md#decided-level-progression-2026-12-01.
-- Source: docs/design/keepers-path.md:158-171 (section 4.1), without the Glimmer purse every level pays (ns.KP.K106).
-- Pure data; what a level costs is ns.KP.need (Data/Constants.lua).
local _, ns = ...

-- rewards[level] lists the level's parts, at least one each. Parts are noun phrases, so that "level 8 brings visitors"
-- reads well. rung is nil when R1 ships the part, else the number of the rung that does: R2 is docs/design/gdd.md:929,
-- R6 is gdd.md:959. A level grants its parts at once all the same, so nothing is missed (keepers-path.md:160).
ns.KeeperPath = {
  r1Cap = 10, -- the last level in R1 (docs/design/milestone-readiness.md:52)
  rewards = {
    [2] = { { text = "naming your residents" } },
    [3] = { { text = "companion slot 1 and the turtle steward", rung = 2 } },
    [4] = { { text = "the Glass Tank on sale" } },
    [5] = { { text = "more Reserve space in Residents" }, { text = "talents, orders and your first choice", rung = 2 } },
    [6] = { { text = "the murloc gleaner on sale", rung = 2 }, { text = "a talent point", rung = 2 } },
    [7] = { { text = "the Reef Tank on sale" }, { text = "a talent point", rung = 2 } },
    [8] = { { text = "visitors", rung = 6 }, { text = "a talent point", rung = 2 } },
    [9] = { { text = "a talent point", rung = 2 } },
    [10] = { { text = "the rank of Journeyman Keeper" },
      { text = "its title, pantry tier 2, a choice and a talent point", rung = 2 },
      { text = "the Saltreach deed", rung = 6 } },
  },
}
local KeeperPath = ns.KeeperPath

-- A part as every window shows it: one from a later rung says so (keepers-path.md:160).
local function shown(part)
  if part.rung then return part.text .. " (arrives with R" .. part.rung .. ")" end
  return part.text
end

-- Everything a level brings, for the banner and the Keeper bar's tooltip. nil for a level outside the list.
function KeeperPath.line(level)
  local rewards = KeeperPath.rewards[level]
  if not rewards then return nil end
  local parts = {}
  for i, part in ipairs(rewards) do parts[i] = shown(part) end
  return table.concat(parts, " · ")
end

-- The first part alone, for the trip summary's one line. nil for a level outside the list.
function KeeperPath.head(level)
  local rewards = KeeperPath.rewards[level]
  return rewards and shown(rewards[1])
end

-- The Keeper's rank at a level: K57's names (docs/design/gdd.md:236).
function KeeperPath.rank(level)
  local K57, rank = ns.K.K57, nil
  for i, from in ipairs(K57.rankLevels) do
    if level >= from then rank = K57.ranks[i] end
  end
  return rank
end
