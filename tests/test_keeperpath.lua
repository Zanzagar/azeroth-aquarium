-- The Keeper's Path for levels 1-10: what a level costs and what it brings
-- (docs/design/brief.md#decided-level-progression-2026-12-01; docs/design/keepers-path.md, kp below).
-- Evidence tier: stub-verified. Pure data and arithmetic held against the document; nothing here is client-verified.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))

-- keepers-path.md's row of a constant: "| K101 | ...".
local function row(code)
  for line in io.lines("docs/design/keepers-path.md") do
    if line:sub(1, #code + 4) == "| " .. code .. " |" then return line end
  end
  error("keepers-path.md has no row " .. code, 2)
end

local function number(text) return tonumber((text:gsub(",", ""))) end

T.describe("The cost of a Keeper level (K101)", function()
  T.it("is the published curve, rounded, for levels 1 to 9", function()
    local expected = { 65, 92, 128, 170, 218, 270, 328, 389, 455 }
    for level, xp in ipairs(expected) do T.eq(ns.KP.need(level), xp, "level " .. level .. " to " .. level + 1) end
  end)

  -- XP in all to reach a level: the sums the K101 row prints, "L5 455 · L10 2,115 · ... · L50 105,879" (kp:314).
  T.it("adds up to the totals the document prints for every fifth level to 50", function()
    local total, at = 0, { [1] = 0 }
    for level = 1, 49 do
      total = total + ns.KP.need(level)
      at[level + 1] = total
    end
    local printed = {}
    for level, xp in row("K101"):gmatch("L(%d+) ([%d,]+)") do
      printed[#printed + 1] = level
      T.eq(at[tonumber(level)], number(xp), "XP in all at level " .. level)
    end
    T.eq(table.concat(printed, " "), "5 10 15 20 25 30 35 40 45 50", "the totals found")
    T.eq(at[10], 2115, "Journeyman")
  end)
end)

T.describe("The Glimmer purse of a level (K106)", function()
  -- 540 to level 10: docs/design/milestone-readiness.md:52. 12,740 in all: kp:319.
  T.it("comes to 540 by level 10 and 12,740 by level 50", function()
    local total, at = 0, {}
    for level = 2, 50 do
      total = total + ns.KP.K106.glimmerPerLevel * level
      at[level] = total
    end
    T.eq(at[10], 540, "to level 10")
    T.eq(at[50], number(row("K106"):match("%(([%d,]+) in all%)")), "to level 50")
  end)
end)

-- What each level brings: keepers-path.md section 4.1, with a talent point at every level from 5 (kp:158). A part whose
-- system ships after R1 says so (kp:160): the steward, gleaner, orders, talents, choices, titles and pantry with R2
-- (gdd.md:929), visitors and the deeds with R6 (gdd.md:959).
local LINES = {
  [2] = "naming your residents",
  [3] = "companion slot 1 and the turtle steward (arrives with R2)",
  [4] = "the Glass Tank on sale",
  [5] = "more Reserve space in Residents · talents, orders and your first choice (arrives with R2)",
  [6] = "the murloc gleaner on sale (arrives with R2) · a talent point (arrives with R2)",
  [7] = "the Reef Tank on sale · a talent point (arrives with R2)",
  [8] = "visitors (arrives with R6) · a talent point (arrives with R2)",
  [9] = "a talent point (arrives with R2)",
  [10] = "the rank of Journeyman Keeper · its title, pantry tier 2, a choice and a talent point (arrives with R2) · "
    .. "the Saltreach deed (arrives with R6)",
}

-- The first part alone, for the trip summary's one line: "next: level 8 brings visitors" (kp:290).
local HEADS = {
  [2] = "naming your residents",
  [3] = "companion slot 1 and the turtle steward (arrives with R2)",
  [4] = "the Glass Tank on sale",
  [5] = "more Reserve space in Residents",
  [6] = "the murloc gleaner on sale (arrives with R2)",
  [7] = "the Reef Tank on sale",
  [8] = "visitors (arrives with R6)",
  [9] = "a talent point (arrives with R2)",
  [10] = "the rank of Journeyman Keeper",
}

T.describe("What a Keeper level brings (ns.KeeperPath)", function()
  local KeeperPath = ns.KeeperPath

  T.it("names every part of each level from 2 to 10, and the rung that brings a later one", function()
    for level = 2, 10 do T.eq(KeeperPath.line(level), LINES[level], "level " .. level) end
  end)

  T.it("gives the first part alone for a one-line text, marked the same way", function()
    for level = 2, 10 do T.eq(KeeperPath.head(level), HEADS[level], "level " .. level) end
  end)

  T.it("has nothing to say for a level outside the list", function()
    T.eq(KeeperPath.line(1), nil, "the starting level")
    T.eq(KeeperPath.line(11), nil, "past the list")
    T.eq(KeeperPath.head(1), nil, "the starting level, one line")
    T.eq(KeeperPath.head(11), nil, "past the list, one line")
  end)

  -- R1 stops at level 10 (docs/design/milestone-readiness.md:52), and each of its levels brings something.
  T.it("lists exactly the levels R1 has, each with at least one part", function()
    T.eq(KeeperPath.r1Cap, 10)
    local n = 0
    for level, parts in pairs(KeeperPath.rewards) do
      n = n + 1
      T.truthy(level >= 2 and level <= KeeperPath.r1Cap, "level " .. level)
      T.truthy(#parts > 0, "level " .. level .. " has a part")
    end
    T.eq(n, KeeperPath.r1Cap - 1, "levels listed")
  end)
end)

-- K57 (gdd.md:236): "ranks at levels 1 / 10 / 20 / 30 / 40 (Apprentice, Journeyman, Expert, Artisan, Master Keeper)".
T.describe("The Keeper's rank", function()
  T.it("starts as Apprentice and becomes Journeyman at level 10", function()
    T.eq(ns.KeeperPath.rank(1), "Apprentice")
    T.eq(ns.KeeperPath.rank(9), "Apprentice")
    T.eq(ns.KeeperPath.rank(10), "Journeyman")
  end)
  T.it("changes at every rank level of the table, and keeps the last rank to the level cap", function()
    T.eq(ns.KeeperPath.rank(19), "Journeyman")
    T.eq(ns.KeeperPath.rank(20), "Expert")
    T.eq(ns.KeeperPath.rank(30), "Artisan")
    T.eq(ns.KeeperPath.rank(40), "Master Keeper")
    T.eq(ns.KeeperPath.rank(50), "Master Keeper")
  end)
end)
