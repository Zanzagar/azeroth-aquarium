-- The Keeper's Path: what a level costs, for all 50, and what it brings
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

-- Levels 11-50, from the table at kp:172-184 in its order, with the talent point of every level (kp:158). They come with R2,
-- so no part of theirs is R1's: ranks, frames, pantry tiers, talent points and choices R2 (gdd.md:929), companions, their
-- slots and the deeds R6 (gdd.md:959), Legend trails R7 (gdd.md:966), the Shore's deed R11 (depths-and-shores.md:521).
local LATER = {
  [12] = "companion slot 2 (arrives with R6) · the Grand Basin on sale (arrives with R2) · a talent point (arrives with R2)",
  [14] = "the croaker, a free companion (arrives with R6) · a talent point (arrives with R2)",
  [15] = "Legend trails (arrives with R7) · the makrura valet on sale (arrives with R6) · "
    .. "a choice and a talent point (arrives with R2)",
  [18] = "the kelp tender on sale (arrives with R6) · a talent point (arrives with R2)",
  [20] = "the rank of Expert Keeper (arrives with R2) · "
    .. "its title, pantry tier 3, a choice and a talent point (arrives with R2) · "
    .. "the Twilight Grotto deed (arrives with R6)",
  [24] = "companion slot 3 (arrives with R6) · a talent point (arrives with R2)",
  [25] = "the Wildwater Basin deed, once its key is met (arrives with R6) · a choice and a talent point (arrives with R2)",
  [30] = "the rank of Artisan Keeper (arrives with R2) · "
    .. "its title, pantry tier 4, a choice and a talent point (arrives with R2) · the Tidal Court deed (arrives with R6)",
  [35] = "the Shore's deed (arrives with R11) · a choice and a talent point (arrives with R2)",
  [36] = "companion slot 4 (arrives with R6) · the tide spirit on sale (arrives with R6) · a talent point (arrives with R2)",
  [40] = "the rank of Master Keeper (arrives with R2) · "
    .. "its title, pantry tier 5, a choice and a talent point (arrives with R2)",
  [45] = "a choice and a talent point (arrives with R2)",
  [50] = "the title of Grand Keeper (arrives with R2) · a choice and a talent point (arrives with R2)",
}

-- The levels from 11 that bring only their talent point, as kp:186 counts them up: "9, 11, 13, 16-17, ... 46-49".
local function quietLevels()
  local levels = {}
  for line in io.lines("docs/design/keepers-path.md") do
    for from, to in (line:match("^The other levels %(([%d%-, ]+)%) pay their talent point") or ""):gmatch("(%d+)%-?(%d*)") do
      for level = tonumber(from), tonumber(to) or tonumber(from) do
        if level > 10 then levels[#levels + 1] = level end
      end
    end
  end
  return levels
end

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
  local old = W.loadAddon((W.new()))
  local KeeperPath = old.KeeperPath
  KeeperPath.shipped = 1

  T.it("announces available rewards now and labels only future ones in Keeper's Path", function()
    local path = ns.KeeperPath
    T.eq(path.shipped, 2)
    T.eq(path.cap(), 50)
    for level = 2, 50 do
      local words = LINES[level] or LATER[level] or "a talent point (arrives with R2)"
      if level == 12 then
        words = "the Grand Basin on sale · companion slot 2 (arrives with R6) · a talent point"
      elseif level == 30 then
        words = "the rank of Artisan Keeper · its title, pantry tier 4, a choice and a talent point · "
          .. "the Tidal Court deed, or at level 20 with its key (arrives with R6)"
      end
      T.eq(path.line(level), (words:gsub(" %(arrives with R2%)", "")), "level " .. level)
    end
    T.eq(path.head(12), "the Grand Basin on sale")
    T.eq(path.head(8), "visitors (arrives with R6)")
  end)

  T.it("names every part of each level from 2 to 10, and the rung that brings a later one", function()
    for level = 2, 10 do T.eq(KeeperPath.line(level), LINES[level], "level " .. level) end
  end)

  T.it("gives the first part alone for a one-line text, marked the same way", function()
    for level = 2, 10 do T.eq(KeeperPath.head(level), HEADS[level], "level " .. level) end
  end)

  T.it("names every part of each level from 11 to 50 the same way", function()
    local n = 0
    for level, line in pairs(LATER) do
      n = n + 1
      T.eq(KeeperPath.line(level), line, "level " .. level)
    end
    for _, level in ipairs(quietLevels()) do
      n = n + 1
      T.eq(KeeperPath.line(level), "a talent point (arrives with R2)", "level " .. level)
    end
    T.eq(n, 40, "levels held against the document")
  end)

  T.it("has nothing to say for a level outside the list", function()
    T.eq(KeeperPath.line(1), nil, "the starting level")
    T.eq(KeeperPath.line(51), nil, "past the last level")
    T.eq(KeeperPath.head(1), nil, "the starting level, one line")
    T.eq(KeeperPath.head(51), nil, "past the last level, one line")
  end)

  T.it("lists exactly the levels 2 to 50, each with at least one part", function()
    local n = 0
    for level, parts in pairs(KeeperPath.rewards) do
      n = n + 1
      T.truthy(level >= 2 and level <= ns.KP.K101.cap, "level " .. level)
      T.truthy(#parts > 0, "level " .. level .. " has a part")
    end
    T.eq(n, 49, "levels listed")
  end)
end)

-- The gates stand in the K-table and in ns.KP, and the path names each of them at its level and nowhere else.
T.describe("The Keeper's Path against the constants", function()
  local K, KP = ns.K, ns.KP

  -- The levels whose line holds these words, in order.
  local function levelsWith(words)
    local levels = {}
    for level = 2, KP.K101.cap do
      if ns.KeeperPath.line(level):lower():find(words:lower(), 1, true) then levels[#levels + 1] = level end
    end
    return table.concat(levels, " ")
  end
  local function only(words, level) T.eq(levelsWith(words), tostring(level), words) end

  T.it("names companions and their slots where K25 and K59 open them", function()
    for i, level in ipairs(K.K25.slotsAtKeeper) do only("companion slot " .. i, level) end
    local named = 0
    for _, companion in ipairs(K.K59.companions) do
      if companion.keeper then
        named = named + 1
        only(companion.name, companion.keeper)
      end
    end
    T.eq(named, 6, "all but the ray seer, which the Codex brings")
    only("croaker", KP.K109.croakerKeeper)
  end)

  T.it("names tanks, deeds and Legend trails where K26, K108 and K40 open them", function()
    local brookwater = K.K26.chambers[1]
    for i, frame in ipairs(brookwater.frames) do
      if brookwater.keeper[i] > 1 then only("the " .. frame .. " on sale", brookwater.keeper[i]) end
    end
    for _, deed in ipairs(KP.K108.deeds) do
      only(deed.name .. (deed.name == "The Shore" and "'s deed" or " deed"), deed.keeper)
    end
    only("Legend trails", K.K40.fromKeeper)
  end)

  T.it("names ranks, titles and pantry tiers at the rank levels (K57, K53)", function()
    for i = 2, #K.K57.ranks do
      only("the rank of " .. K.K57.ranks[i], K.K57.rankLevels[i])
      only("pantry tier " .. i, K.K57.rankLevels[i])
    end
    only(K.K57.capTitle, K.K57.levelCap)
  end)

  T.it("names a choice at every milestone (K107) and a talent at every level from 5 (K106)", function()
    T.eq(levelsWith("choice"), "5 10 15 20 25 30 35 40 45 50")
    for level = 2, KP.K101.cap do
      local line = ns.KeeperPath.line(level)
      T.eq(line:find("choice", 1, true) ~= nil, level % KP.K107.every == 0, "a choice at " .. level)
      T.eq(line:find("talent", 1, true) ~= nil, level >= KP.K106.talentPointFrom, "a talent at " .. level)
    end
  end)
end)

-- The release ladder: what a rung ships is in its "In" line, gdd.md section 14 or depths-and-shores.md section 7.1.
T.describe("The rungs of levels 11 to 50", function()
  local function ships(path, rung)
    local found
    for line in io.lines(path) do
      if line:sub(1, #rung + 3) == "**" .. rung .. " " then found = true
      elseif found and line:find("- *In:*", 1, true) == 1 then return line end
    end
    error(path .. " has no In line for " .. rung, 2)
  end
  local GDD, SHORE = "docs/design/gdd.md", "docs/design/depths-and-shores.md"
  -- The words of a part, the rung that ships it, and that rung's own words for it.
  local SHIPS = {
    { "talent point", 2, GDD, "talents from level 5" },
    { "choice", 2, GDD, "milestone choices" },
    { "pantry tier", 2, GDD, "the two-key pantry" },
    { "companion slot", 6, GDD, "slots 2-4" },
    { "croaker", 6, GDD, "the full companion roster" },
    { "makrura valet", 6, GDD, "the full companion roster" },
    { "kelp tender", 6, GDD, "the full companion roster" },
    { "tide spirit", 6, GDD, "the full companion roster" },
    { " deed", 6, GDD, "chamber deeds at levels 10-30 (K108)" },
    { "Legend trails", 7, GDD, "Legend trails" },
    { "the Shore's deed", 11, SHORE, "the K108 deed" },
  }

  T.it("are never earlier than the one that ships the part", function()
    T.truthy(ships(GDD, "R1"):find("Keeper levels 1-10 ", 1, true), "a level past 10 is not R1's")
    for _, rule in ipairs(SHIPS) do
      T.truthy(ships(rule[3], "R" .. rule[2]):find(rule[4], 1, true), "R" .. rule[2] .. " ships " .. rule[4])
    end
    for level = 11, ns.KP.K101.cap do
      for _, part in ipairs(ns.KeeperPath.rewards[level]) do
        local least = 2 -- ranks, titles and the Grand Basin: they need a level that R1 has not
        for _, rule in ipairs(SHIPS) do
          if part.text:find(rule[1], 1, true) then least = math.max(least, rule[2]) end
        end
        T.truthy(part.rung and part.rung >= least, ("level %d: %s names R%s, not R%d"):format(level, part.text,
          tostring(part.rung), least))
      end
    end
  end)
end)

-- R1 stops at level 10 (docs/design/milestone-readiness.md:52), though the path goes on. See tests/test_bookkeeping.lua too.
T.describe("A Keeper at R1's last level", function()
  T.it("stays at level 10, is paid for 9 levels and is promised nothing", function()
    local old = W.loadAddon((W.new()))
    old.KeeperPath.shipped = 1
    T.eq(old.KeeperPath.cap(), 10)
    local keeper = old.Keeper.new()
    local levels, glimmer = old.Keeper.add(keeper, 105879) -- all the XP of level 50 (kp:314)
    T.eq(keeper.level, 10)
    T.eq(#levels, 9, "levels gained")
    T.eq(glimmer, 540, "their purses")
    T.eq(#old.Keeper.add(keeper, 1000), 0, "nothing more")
    local view = old.Keeper.view(keeper)
    T.eq(view.capped, true)
    T.eq(view.next, nil, "the next level")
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
