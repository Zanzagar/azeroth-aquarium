-- Data/Feats.lua: what the point milestones and the metas bring, held against docs/design/feats.md (feats below) sections 4 and 5.
-- Implements docs/design/owner-forks.md#decided-power-from-levels-2026-12-07: "The 19 point milestones are looks and titles."
-- Evidence tier: stub-verified. Data held against its document and against the research; no picture or model was seen in a client.
local T = ...

-- The modules in the TOC's order, Sim before Data. points: other thresholds than K205's.
local function load(points)
  local ns = {}
  for _, file in ipairs({ "Sim/Rolls.lua", "Sim/Feats.lua", "Data/Constants.lua", "Data/Catalog.lua", "Data/Pages.lua",
    "Data/Decor.lua", "Data/Feats.lua" }) do
    if points and file == "Data/Feats.lua" then ns.KP.K205.points = points end
    assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
  end
  return ns
end
local ns = load()
local milestones, rows = ns.FeatsData.milestones, ns.FeatsData.rows
local metas, singles = ns.FeatsData.metas, ns.FeatsData.singles

local function read(path)
  local lines = {}
  for line in io.lines(path) do lines[#lines + 1] = line end
  return lines
end
local FEATS = read("docs/design/feats.md")

local function cellsOf(line)
  local cells = {}
  for cell in line:gmatch("| ([^|]*)") do cells[#cells + 1] = cell:match("^(.-)%s*$") end
  return cells
end

-- The table of feats section 4: { [n] = { at, reward, kind, fallback } }, each as it is written there.
local function documentMilestones()
  local out, section = {}, nil
  for _, line in ipairs(FEATS) do
    section = line:match("^## (%d+)") or section
    local n = section == "4" and line:match("^| (%d+) |")
    if n then
      local cells = cellsOf(line)
      out[tonumber(n)] = { at = tonumber((cells[2]:gsub(",", ""))), reward = cells[3], kind = cells[4], fallback = cells[6] }
    end
  end
  return out
end
local written = documentMilestones()

T.describe("The point milestones", function()
  T.it("are the 19 of the document, each higher than the one before", function()
    T.eq(#written, 19)
    T.eq(#milestones, 19)
    T.eq(#ns.KP.K205.points, 19)
    for n, milestone in ipairs(milestones) do
      T.eq(milestone.n, n)
      T.eq(milestone.at, written[n].at, "point milestone " .. n)
      if n > 1 then T.truthy(milestone.at > milestones[n - 1].at, n .. " is not above the one before") end
    end
  end)

  -- feats:314: the thresholds will be spaced anew, in K205 alone.
  T.it("take their points from K205", function()
    local points = {}
    for n = 1, 19 do points[n] = 7 * n end
    for n, milestone in ipairs(load(points).FeatsData.milestones) do T.eq(milestone.at, 7 * n) end
  end)

  T.it("have the document's names", function()
    for n, said in ipairs(written) do
      T.eq(milestones[n].name, (said.reward:match("^%*%*(.-)%*%*"):gsub("[:,]$", ""):gsub(" %%s", "")), "point milestone " .. n)
    end
  end)

  -- The Standard hangs with an emblem, which the document counts to the banner.
  T.it("are of the document's kinds", function()
    for n, said in ipairs(written) do
      local kinds, had = {}, {}
      for _, part in ipairs(milestones[n].parts) do
        if part.kind ~= "emblem" and not had[part.kind] then kinds[#kinds + 1], had[part.kind] = part.kind, true end
      end
      T.eq(table.concat(kinds, " and "), said.kind, "point milestone " .. n)
    end
  end)

  -- "at point milestones 1, 5, 8, 12, 15 and 19" (feats K208).
  T.it("let the Heritage Reef grow in six stages", function()
    local stages = {}
    for n, milestone in ipairs(milestones) do stages[n] = milestone.reef end
    T.deepEq(stages, { [1] = 1, [5] = 2, [8] = 3, [12] = 4, [15] = 5, [19] = 6 })
  end)

  -- A title needs none. The others are "unaffected", or have the words that stand there first.
  T.it("have the document's fallbacks", function()
    for n, said in ipairs(written) do
      for _, part in ipairs(milestones[n].parts) do
        if part.title or said.fallback == "unaffected" then
          T.eq(part.fallback, nil, "point milestone " .. n)
        else
          T.truthy(part.fallback and part.fallback ~= "", "point milestone " .. n .. " has none")
          T.eq(said.fallback:sub(1, #part.fallback), part.fallback, "point milestone " .. n)
        end
      end
    end
  end)
end)

-- Every ID and every name of a piece of art that these parts give, as { kind of ID, ID, src }.
local function artOf(parts)
  local out = {}
  for _, part in ipairs(parts) do
    if part.piece then out[#out + 1] = { "piece", part.piece, part.src } end
    for _, art in ipairs(part.art or {}) do
      local entries = 0
      for what, id in pairs(art) do
        entries = entries + 1
        if what ~= "src" then out[#out + 1] = { what, id, art.src } end
      end
      T.eq(entries, 2, "an entry of art is one ID and its src")
    end
  end
  return out
end

local function sorted(set)
  local out = {}
  for key in pairs(set) do out[#out + 1] = key end
  table.sort(out)
  return out
end

-- The numbers of four digits or more in the document's words, without what stands between backticks: file names and anchors.
local function idsIn(text)
  local set = {}
  for number in text:gsub("`[^`]*`", ""):gmatch("%d%d%d%d+") do set[tonumber(number)] = true end
  return sorted(set)
end
local function idsOf(parts)
  local set = {}
  for _, entry in ipairs(artOf(parts)) do
    if type(entry[2]) == "number" then set[entry[2]] = true end
  end
  return sorted(set)
end

-- The tables and the list of feats section 5, by the ids here: { title, ids } of a meta, and ids of a single Feat.
local BLOCKS = { AN = 100, CX = 200, SP = 300, BL = 400, AQ = 500, CO = 600, AZ = 700, DP = 800, SE = 900, GW = 1000 }
local writtenMetas, writtenSingles = {}, {}
do
  local section
  for _, line in ipairs(FEATS) do
    section = line:match("^## (%d+)") or section
    if section == "5" then
      local code, number = line:match("^| (%u%u)(%d+) ")
      if code then
        local cells = cellsOf(line)
        writtenMetas[BLOCKS[code] + number] = { title = cells[2]:match('^"(.*)"$'), art = cells[3] .. " " .. cells[4] }
      end
      code, number = line:match("^%- %*%*(%u%u)(%d+) .-%*%* pays ")
      if code then writtenSingles[BLOCKS[code] + number] = line end
    end
  end
end

-- Every reward that there is, with a name for a message.
local function eachReward(fn)
  for n, milestone in ipairs(milestones) do fn("point milestone " .. n, milestone.parts) end
  for _, group in ipairs({ metas, singles }) do
    for id, reward in pairs(group) do fn("Feat " .. id, reward.parts) end
  end
end

T.describe("The metas", function()
  local FATHOMS_DEEP = 821 -- waits for the design of the Depths, as its Feat does

  T.it("bring a title, an emblem and a keepsake each, and nobody else does", function()
    local there = {}
    for _, row in ipairs(rows) do there[row.id] = row.need.all and true or nil end
    T.deepEq(sorted(metas), sorted(there))
    there[FATHOMS_DEEP] = true
    T.deepEq(sorted(writtenMetas), sorted(there))
    for id, meta in pairs(metas) do
      T.eq(#meta.parts, 3, "Feat " .. id)
      T.eq(meta.parts[1].kind, "title", "Feat " .. id)
      T.eq(meta.parts[2].kind, "emblem", "Feat " .. id)
      T.truthy(meta.parts[3].kind ~= "title" and meta.parts[3].kind ~= "emblem", "Feat " .. id .. ": no keepsake")
    end
  end)

  T.it("have the document's titles", function()
    for id, meta in pairs(metas) do T.eq(meta.parts[1].title, writtenMetas[id].title, "Feat " .. id) end
  end)
end)

-- "Single feats with their own reward": The Full Roster and The Tram's Aquarium.
T.describe("The single Feats with a reward of their own", function()
  T.it("are the two of the document, both in the list and no metas", function()
    T.deepEq(sorted(singles), { 511, 712 })
    T.deepEq(sorted(writtenSingles), { 511, 712 })
    local there = {}
    for _, row in ipairs(rows) do there[row.id] = row end
    for id in pairs(singles) do T.eq(there[id] and there[id].need.all, nil, "Feat " .. id) end
    T.truthy(there[511] and there[712])
  end)
end)

-- What rung 2 can show: "the titles", and what has its row in Data/Decor.lua. The rest is granted and "arrives with R6" (feats:288).
T.describe("A part of a reward", function()
  local function pick(parts, wanted)
    local out = {}
    for _, part in ipairs(parts) do
      if wanted(part) then out[#out + 1] = part.piece or part.kind end
    end
    return out
  end

  T.it("is there to see at rung 2, or comes with rung 6", function()
    local NOW = { [1] = { 201354 }, [3] = { "title" }, [8] = { 201355 }, [10] = { "banner", "emblem" }, [15] = { "title" },
      [19] = { "title" } }
    local function now(part) return part.rung == 2 end
    for n, milestone in ipairs(milestones) do T.deepEq(pick(milestone.parts, now), NOW[n] or {}, "point milestone " .. n) end
    for id, meta in pairs(metas) do T.deepEq(pick(meta.parts, now), { "title", "emblem" }, "Feat " .. id) end
    for id, single in pairs(singles) do T.deepEq(pick(single.parts, now), {}, "Feat " .. id) end
    eachReward(function(name, parts)
      for _, part in ipairs(parts) do T.truthy(part.rung == 2 or part.rung == 6, name .. ": rung " .. tostring(part.rung)) end
    end)
  end)

  -- X1 and X2 (owner-forks.md:337-338): the crest with its emblems, the Standard, and the Codex cover. No window shows them yet.
  T.it("waits for its row in ui-style.md when it is of the crest or a cover of the Codex", function()
    eachReward(function(name, parts)
      for _, part in ipairs(parts) do
        local waits = part.kind == "banner" or part.kind == "emblem" or part.kind == "Codex cover"
        T.eq(part.needsStyleRow, waits and true or nil, name .. ": " .. part.kind)
      end
    end)
  end)

  T.it("is a piece of decor for each one that the Feats give at rung 2, and those are display decor", function()
    local given, there = {}, {}
    eachReward(function(name, parts)
      for _, part in ipairs(parts) do
        if part.piece then
          T.eq(given[part.piece], nil, name .. ": given twice")
          given[part.piece] = true
          T.eq(part.art, nil, name .. ": its row has the art")
        end
      end
    end)
    for _, row in ipairs(ns.DecorData.rows) do
      if row.source == "Feats" and row.rung == 2 then there[row.id] = row.display and not row.held or nil end
    end
    T.deepEq(given, there)
  end)

  -- { kind, fallback } of a keepsake and of what the single Feats bring. The kinds are the document's own words for them, those of
  -- section 4 where it has one. The fallbacks: feats:316 speaks of the bubble column, feats section 5 of the chart, and gdd.md
  -- section 6.8 of decor, of a companion, of a backdrop and of a sound. No document has one for living decor.
  T.it("is the keepsake that the document describes, with the fallback that some document gives it", function()
    local SAID = {
      [118] = { "cosmetic", "decor icons" }, [219] = { "Codex cover", "the page of the quest log" }, [309] = { "living decor" },
      [412] = { "livery", "an icon sprite" }, [521] = { "effect", "decor icons" }, [522] = { "living decor" },
      [610] = { "cosmetic", "decor icons" }, [717] = { "livery", "an icon sprite" }, [906] = { "living decor" },
      [1006] = { "cosmetic", "decor icons" },
    }
    for id, meta in pairs(metas) do
      T.eq(meta.parts[1].fallback, nil)
      T.eq(meta.parts[2].fallback, nil)
      T.deepEq({ meta.parts[3].kind, meta.parts[3].fallback }, SAID[id], "Feat " .. id)
    end
    local function said(id)
      local out = {}
      for i, part in ipairs(singles[id].parts) do out[i] = { part.kind, part.fallback } end
      return out
    end
    T.deepEq(said(511), { { "livery", "an icon sprite" } })
    T.deepEq(said(712), { { "backdrop", "today's water gradient" }, { "ambience" } }) -- "a kit that fails plays nothing"
  end)
end)

-- feats:354, with the owner's choice for the last one (docs/design/owner-forks.md#decided-top-title-2026-12-07).
local TITLES = {
  { key = "milestone:3", text = "Aquarist %s", milestone = 3 },
  { key = "milestone:15", text = "%s the Reefwright", milestone = 15 },
  { key = "milestone:19", text = "%s the Reefwarden", milestone = 19 },
  { key = "feat:118", text = "%s the Unhurried", feat = 118 },
  { key = "feat:219", text = "%s the Chartmaker", feat = 219 },
  { key = "feat:309", text = "%s the Discerning", feat = 309 },
  { key = "feat:412", text = "Bloodline Sage %s", feat = 412 },
  { key = "feat:521", text = "%s of the Glass", feat = 521 },
  { key = "feat:522", text = "%s of the Endless Tide", feat = 522 },
  { key = "feat:610", text = "Hoardwarden %s", feat = 610 },
  { key = "feat:717", text = "%s the Well-Travelled", feat = 717 },
  { key = "feat:906", text = "%s of Four Seasons", feat = 906 },
  { key = "feat:1006", text = "%s the Neighbourly", feat = 1006 },
}

T.describe("The titles", function()
  local titles = ns.FeatsData.titles
  local function bare(text) return (text:lower():gsub("%%s", ""):gsub("^%s*the ", ""):gsub("^%s+", ""):gsub("%s+$", "")) end

  T.it("are those of the point milestones and then of the metas, each with the key that a save holds", function()
    T.deepEq(titles(), TITLES)
  end)

  T.it("have one place for the name, and no other sign that format would read", function()
    for _, title in ipairs(titles()) do
      local _, signs = title.text:gsub("%%", "")
      T.eq(signs, 1, title.text)
      T.truthy(title.text:find("^%%s [%w%- ]+$") or title.text:find("^[%w%- ]+ %%s$"), title.text)
    end
  end)

  -- "None clashes with Forever's CharTitles, The Fishing Log's ranks or the Keeper ranks, and none uses "Legacy"." The ranks of the
  -- other addon and the two titles of the client that have to do with water are read out of the research.
  T.it("are all different, and none is a rank or a title that somebody else has", function()
    local taken, others = {}, 0
    local function take(name) taken[bare(name)], others = true, others + 1 end
    for _, rank in ipairs(ns.K.K57.ranks) do
      take(rank)
      take(rank .. " Keeper")
    end
    take(ns.K.K57.capTitle)
    local log = read("docs/research/fishing-log-addon.md")
    for i = 157, 160 do
      for rank in log[i]:gmatch("(%u[%a ]-) [%d,]+%f[^%d,]") do take(rank) end
    end
    for title in read("docs/research/boss-and-shore-assets.md")[351]:gmatch('"([%a ]+%%s)"') do take(title) end
    T.eq(others, 2 * 5 + 1 + 20 + 2)
    for _, title in ipairs(titles()) do
      local name = bare(title.text)
      T.eq(taken[name], nil, title.text)
      T.falsy(name:find("legacy", 1, true), title.text)
      taken[name] = true
    end
  end)

  T.it("come in a new list each time, so nobody changes them for the next", function()
    local first = titles()
    first[1].text, first[2] = "mine", nil
    T.deepEq(titles(), TITLES)
  end)
end)

T.describe("The art of a reward", function()
  T.it("is what the document names, for a point milestone", function()
    for n, said in ipairs(written) do T.deepEq(idsOf(milestones[n].parts), idsIn(said.reward), "point milestone " .. n) end
  end)

  T.it("is what the document names, for a meta and a single Feat", function()
    for id, meta in pairs(metas) do T.deepEq(idsOf(meta.parts), idsIn(writtenMetas[id].art), "Feat " .. id) end
    for id, single in pairs(singles) do T.deepEq(idsOf(single.parts), idsIn(writtenSingles[id]), "Feat " .. id) end
  end)

  -- AGENTS.md: "No invented IDs". The line that src names has it. A source by section is one whose lines move: the file has it.
  T.it("has a source that holds its ID", function()
    local files = {}
    local function holds(line, id)
      if type(id) == "number" then return (" " .. line .. " "):find("%D" .. id .. "%D") ~= nil end
      -- The research writes the three parts of the banner as "BossBanner-BgBanner-Top/Mid/Bottom".
      local stem, last = id:match("^(.*%-)(%a+)$")
      return line:find(id, 1, true) ~= nil or stem ~= nil and line:find(stem, 1, true) ~= nil and line:find("/" .. last, 1, true) ~= nil
    end
    eachReward(function(name, parts)
      for _, entry in ipairs(artOf(parts)) do
        local what, id, src = entry[1], entry[2], entry[3]
        local path, at = src:match("^(docs/research/[%w%-]+%.md):(%d+)$")
        path = path or src:match("^(docs/design/ui%-style%.md), section 3$")
        T.truthy(path, ("%s: %s %s has the source %s"):format(name, what, id, src))
        files[path] = files[path] or read(path)
        local held = false
        for i, line in ipairs(files[path]) do held = held or (not at or i == tonumber(at)) and holds(line, id) end
        T.truthy(held, ("%s: %s has no %s"):format(name, src, id))
      end
    end)
  end)

  -- A number means another thing in each of the client's tables, so its kind matters as much. Every number that is not here is the
  -- fileID of a model.
  T.it("says what kind of ID each is", function()
    local KINDS = { piece = { 201354, 201355 }, display = { 2307, 4591, 6297, 11686, 12198, 15396, 112666, 129919, 129920, 138221, 147042 },
      visual = { 247439 }, sound = { 6755, 8437 }, texture = { 130660, 130661, 130672, 131834, 1093802, 4723316 },
      icon = { 132931, 133784, 134120, 134122, 134431, 134433, 136245, 236573, 237382, 2743564, 2743565 } }
    local kindOf = {}
    for kind, ids in pairs(KINDS) do
      for _, id in ipairs(ids) do kindOf[id] = kind end
    end
    local names = {}
    eachReward(function(name, parts)
      for _, entry in ipairs(artOf(parts)) do
        if type(entry[2]) == "number" then
          T.eq(entry[1], kindOf[entry[2]] or "model", name .. ": " .. entry[2])
        else
          names[entry[2]] = entry[1]
        end
      end
    end)
    T.deepEq(names, { Dialog = "layout", ["BossBanner-BgBanner-Top"] = "atlas", ["BossBanner-BgBanner-Mid"] = "atlas",
      ["BossBanner-BgBanner-Bottom"] = "atlas", ["delve-entrance-background-the-waterworks"] = "atlas",
      ["QuestLog-main-background"] = "atlas" })
  end)

  -- A lighting mood is made of the scene's own light and fog, and a title of letters.
  T.it("is there for every part but a title, a piece and a lighting mood", function()
    eachReward(function(name, parts)
      for _, part in ipairs(parts) do
        local without = part.kind == "title" or part.kind == "lighting" or part.piece ~= nil
        T.eq(part.art == nil or #part.art == 0, without, name .. ": " .. part.kind)
      end
    end)
  end)
end)

T.describe("The words of a reward", function()
  local function eachText(fn)
    for _, milestone in ipairs(milestones) do fn(milestone.name) end
    eachReward(function(_, parts)
      for _, part in ipairs(parts) do fn(part.text, part) end
    end)
  end

  -- A window writes them as Data/KeeperPath.lua's: "brings coral · rising bubbles (arrives with R6)". So a sign for format has no
  -- place in them, and a title stands there without the player's name.
  T.it("are there for each part, plain and ready to show", function()
    eachText(function(text)
      T.truthy(type(text) == "string" and text:find("^[%w].*[%w\"]$"), tostring(text))
      T.falsy(text:find("[^ -~]") or text:find("%%"), text)
    end)
    eachReward(function(name, parts)
      for _, part in ipairs(parts) do T.truthy(part.text:find("^%l"), name .. ": " .. part.text) end
    end)
    T.eq(milestones[3].parts[1].text, 'the title "Aquarist"')
    T.eq(milestones[15].parts[3].text, 'the title "the Reefwright"')
    T.eq(metas[521].parts[1].text, 'the title "of the Glass"')
  end)

  -- own#decided-power-from-levels-2026-12-07: "Keeper levels hold all power; Feats hold looks".
  T.it("promise no power", function()
    eachText(function(text)
      for word in text:lower():gmatch("%a+") do
        for _, power in ipairs({ "glimmer", "xp", "experience", "talent", "odds", "chance", "luck", "slot", "slots", "point", "points",
          "pity", "rested", "comfort", "yield", "faster", "more" }) do
          T.truthy(word ~= power, text)
        end
      end
    end)
  end)
end)
