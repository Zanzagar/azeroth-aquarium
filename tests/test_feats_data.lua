-- Data/Feats.lua: the list of Feats, held against docs/design/feats.md (feats below) row by row, and played through the engine.
-- Implements docs/design/brief.md#decided-lean-ups-2026-12-01: "Tidemarks fold into Feats. One WoW-style achievement list".
-- Evidence tier: stub-verified. A list held against its document; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data.
local ns = {}
for _, file in ipairs({ "Sim/Rolls.lua", "Sim/Feats.lua", "Data/Constants.lua", "Data/Catalog.lua", "Data/Species.lua", "Data/Pages.lua",
  "Data/Companions.lua", "Data/Chambers.lua", "Sim/Decor.lua", "Data/Decor.lua", "Data/Feats.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Feats, rows, facts = ns.Feats, ns.FeatsData.rows, ns.FeatsData.facts

local byID = {}
for _, row in ipairs(rows) do byID[row.id] = row end

-- The document's codes and what they stand for here: a category and its block of 100 ids.
local CODES = {
  AN = { "Angling", 100 }, CX = { "Codex", 200 }, SP = { "Rarities", 300 }, BL = { "Bloodlines", 400 }, AQ = { "Aquarium", 500 },
  CO = { "Collections", 600 }, AZ = { "Azeroth", 700 }, DP = { "Depths", 800 }, SE = { "Seasons", 900 },
  GW = { "Guild Waters", 1000 }, WT = { "Night Watch", 1100 }, FS = { "Feats of Strength", 1200 },
}
-- The owner's V39 and V45 change the Depths and the Night Watch (docs/design/owner-forks.md:314-317), and their design is owed. Of
-- the two only Relic Hunter is settled.
local RELIC_HUNTER = 820
local function isHeld(id) return id > 800 and id < 900 and id ~= RELIC_HUNTER or id > 1100 and id < 1200 end

-- What feats.md says of each Feat, by its id here: { cat, name, last, points, criteria, outside, retro }. A row such as "AN2-5" is
-- several Feats, with their names and points between slashes; name is then this one's part of it, and criteria are those of all.
-- held: those whose text is not settled.
local function document()
  local listed, held, section = {}, {}, nil
  for line in io.lines("docs/design/feats.md") do
    section = line:match("^## (%d+)") or section
    local code, from, to = line:match("^| (%u%u)(%d+)%-?(%d*) |")
    if code and CODES[code] and (section == "3" or section == "6") then
      local cells = {}
      for cell in line:gmatch("| ([^|]*)") do cells[#cells + 1] = cell:match("^(.-)%s*$") end
      local names, points = {}, {}
      for part in (cells[2]:gsub("◇ ", ""):gsub("%*%*", ""):gsub(" %b()$", "") .. " / "):gmatch("(.-) / ") do names[#names + 1] = part end
      for part in cells[3]:gmatch("%d+") do points[#points + 1] = tonumber(part) end
      local scores = cells[3]:find("^[%d /]+$") or cells[3]:find("^%d+ each$")
      from, to = tonumber(from), tonumber(to) or tonumber(from)
      for n = from, to do
        local i = n - from + 1
        local id = CODES[code][2] + n
        local list = isHeld(id) and held or listed
        list[id] = { cat = CODES[code][1], name = names[i] or names[1], last = n == to, criteria = cells[#cells - 1],
          points = scores and (points[i] or points[1]) or 0,
          outside = cells[2]:find("◇", 1, true) ~= nil, retro = cells[#cells]:find("↺", 1, true) ~= nil }
      end
    end
  end
  return listed, held
end
local listed, held = document()

local function ids(list)
  local out = {}
  for id in pairs(list) do out[#out + 1] = id end
  table.sort(out)
  return out
end

T.describe("The list of Feats", function()
  T.it("is one that the engine accepts", function() T.deepEq(Feats.check(rows), {}) end)

  T.it("has each settled Feat of the document once, in its order", function()
    local here = {}
    for i, row in ipairs(rows) do here[i] = row.id end
    T.deepEq(here, ids(listed))
  end)

  -- "129 of the 155 rows": 118 of section 3 and the 11 Feats of Strength.
  T.it("has 129 of the 155, and leaves the ids of the other 26 free", function()
    T.eq(#rows, 129)
    T.eq(#ids(byID), 129)
    T.eq(#ids(held), 26)
    for id in pairs(held) do T.eq(byID[id], nil, "Feat " .. id) end
  end)

  -- The headings of feats section 3, and its totals: 1,355 for v1.0 without those outside of the reachable base.
  T.it("is worth what the document says", function()
    local points, outside = {}, 0
    for _, row in ipairs(rows) do
      points[row.cat] = (points[row.cat] or 0) + row.points
      if row.outside then outside = outside + row.points end
    end
    T.deepEq(points, { Angling = 230, Codex = 350, Rarities = 105, Bloodlines = 220, Aquarium = 290, Collections = 120,
      Azeroth = 165, Depths = 10, Seasons = 0, ["Guild Waters"] = 0, ["Feats of Strength"] = 0 })
    local all = {}
    for _, row in ipairs(rows) do all[row.id] = { d = 0 } end
    T.eq(Feats.points({ earned = all }, rows), 1490)
    T.eq(1490 - outside, 1355)
  end)

  -- feats K210: "hidden until earned".
  T.it("hides the Feats of Strength, and no other", function()
    for _, row in ipairs(rows) do T.eq(row.hidden == true, row.cat == "Feats of Strength", "Feat " .. row.id) end
  end)

  T.it("has the category, the points and the marks of the document", function()
    for id, said in pairs(listed) do
      local row = byID[id]
      T.eq(row.cat, said.cat, id .. ": category")
      T.eq(row.points, said.points, id .. ": points")
      T.eq(row.outside == true, said.outside, id .. ": outside the reachable base")
      T.eq(row.retro == true, said.retro, id .. ": credit from before the install")
    end
  end)

  -- "Apprentice / Journeyman / Expert / Artisan of the Line": the last one is written in full, the others as far as they differ.
  T.it("has the document's names", function()
    for id, said in pairs(listed) do
      local name = byID[id].name
      if said.last then T.eq(name, said.name, "Feat " .. id) else T.eq(name:sub(1, #said.name), said.name, "Feat " .. id) end
    end
  end)
end)

-- What each Feat asks for, by the fact: { id, how many } for a count, { id, keys } for a list. Written from feats sections 3 and 6.
local COUNTS = {
  residents = { { 101, 1 } }, -- "into the aquarium": a fish that was put back is none
  species = { { 201, 5 }, { 202, 10 }, { 203, 20 }, { 204, 30 } },
  fishing = { { 102, 75 }, { 103, 150 }, { 104, 225 }, { 105, 300 } },
  catches = { { 106, 100 }, { 107, 1000 }, { 108, 5000 } },
  pagesFished = { { 109, 10 }, { 110, 20 }, { 111, 30 } },
  lunkerPages = { { 117, 5 } },
  pagesCharted = { { 205, 3 }, { 206, 10 } },
  pagesSurveyed = { { 207, 3 }, { 208, 10 }, { 209, 25 } },
  legends = { { 210, 1 }, { 211, 5 }, { 212, 10 }, { 213, 15 } },
  sheensCaught = { { 305, 1 } },
  rareChambers = { { 307, 1 } },
  legendaries = { { 308, 5 } },
  hatched = { { 401, 1 } }, raised = { { 402, 1 } }, sheensHatched = { { 403, 1 } }, starlitHatched = { { 406, 1 } },
  generations = { { 404, 3 }, { 405, 5 } },
  legendariesRaised = { { 407, 1 } },
  fullyRead = { { 408, 1 } },
  frailCleared = { { 409, 1 } },
  paragons = { { 410, 1 }, { 411, 6 } },
  frames = { { 501, 1 }, { 502, 2 }, { 503, 3 }, { 504, 4 } },
  companions = { { 509, 1 }, { 510, 4 }, { 511, 7 } },
  decor = { { 512, 25 }, { 513, 50 }, { 514, 75 } },
  sets = { { 515, 1 }, { 516, 4 } },
  comfortEverywhere = { { 517, 1 } },
  visitors = { { 518, 1 }, { 519, 10 } },
  allVisitors = { { 520, 1 } },
  coins = { { 601, 10 }, { 602, 20 }, { 603, 30 } },
  finds = { { 604, 5 }, { 605, 15 } },
  trophies = { { 606, 5 }, { 607, 15 } },
  plaques = { { 608, 10 } },
  cooking = { { 701, 75 }, { 702, 150 }, { 703, 225 }, { 704, 300 } },
  fishDishes = { { 705, 25 } },
  pickyMeals = { { 706, 1 } },
  foodTier = { { 707, 5 } }, -- docs/design/gdd.md:232 (K53): the fifth takes Cooking 300 and a Master Keeper
  restZones = { { 708, 10 } },
  postcards = { { 709, 10 }, { 710, 25 }, { 711, 40 } },
  tramVisits = { { 712, 1 } },
  honoredCities = { { 714, 1 }, { 715, 3 } },
  exaltedCities = { { 716, 1 } },
  relicSets = { { 820, 5 } },
  guildVisits = { { 1001, 5 } },
  derbies = { { 1002, 1 } }, derbiesHosted = { { 1003, 1 } }, derbiesWon = { { 1202, 1 } },
  geneGifts = { { 1004, 1 } },
  guildCrosses = { { 1005, 1 } },
  masterAngler = { { 1201, 1 } },
  starlitCatch = { { 1203, 1 } },
  greatLunker = { { 1204, 1 } },
  sheenedGiant = { { 1205, 1 } },
  fishInSlot = { { 1206, 2 } },
  owedLegendary = { { 1207, 1 } },
  fishCaught = { { 1210, 10000 } },
}
local LISTS = {
  bandsFished = { { 112, { 1, 2, 3, 4, 5, 6 } } }, -- docs/research/forever-fishing.md:158-163
  fished = { { 113, { "zephras", "riverglades", "hyjal", "darkspear", "shendralas" } } },
  grades = { { 114, { 5 } }, { 115, { 6 } }, { 116, { 7 } } }, -- Prize, Colossal, Lunker (living-barrel.md section 1)
  charted = {
    { 214, { "elwynn", "dunmorogh", "tirisfal", "lochmodan", "silverpine", "westfall", "stormwind", "duskwood", "hillsbrad",
      "redridge", "wetlands", "alterac", "arathi", "stranglethorn", "swampofsorrows", "riverglades", "hinterlands",
      "westernplaguelands", "burningsteppes", "deadwind", "easternplaguelands", "blastedlands" } },
    { 215, { "mulgore", "durotar", "teldrassil", "barrens", "darkshore", "orgrimmar", "thunderbluff", "darnassus", "ashenvale",
      "stonetalon", "desolace", "dustwallow", "thousandneedles", "azshara", "felwood", "feralas", "moonglade", "tanaris",
      "ungoro", "silithus", "winterspring", "hyjal", "darkspear", "shendralas" } },
    { 216, { "zephras", "riverglades", "hyjal", "darkspear", "shendralas" } },
  },
  tiers = { { 301, { 2 } }, { 302, { 3 } }, { 303, { 4 } }, { 304, { 5 } } }, -- Uncommon to Legendary
  sheens = { { 306, { "Opaline", "Gleam", "Ghost" } } },
  fullChambers = { { 505, { "saltreach" } }, { 506, { "grotto" } }, { 507, { "wildwater" } }, { 508, { "court" } } },
  -- Of Tournament Catch and Blueprint Bearer any one is enough.
  caught = { { 609, { 19803 } }, { 609, { 19805 } }, { 609, { 19806 } }, { 609, { 19808 } }, { 905, { 13755, 13756 } }, { 1209, { 8350 } } },
  quests = { { 713, { 6607 } }, { 1201, { 8193 } } },
  seasons = { { 901, { "winter" } }, { 902, { "spring" } }, { 903, { "summer" } }, { 904, { "autumn" } } },
  looted = { { 1211, { 273141 } }, { 1211, { 273119 } }, { 1212, { 285094 } } },
}
local METAS = {
  [118] = { 105, 107, 110, 115, 117 },
  [219] = { 204, 208, 211, 214, 215 },
  [309] = { 304, 306, 307, 308 },
  [412] = { 402, 403, 405, 406, 407 },
  [521] = { 504, 505, 506, 507, 508, 511, 513 },
  [522] = { 118, 219, 309, 412, 521, 610 },
  [610] = { 605, 607, 608 }, -- "CO2 joins once coins are confirmed fishable"
  [717] = { 704, 708, 710, 713, 716 },
  [906] = { 901, 902, 903, 904, 905 },
  [1006] = { 1001, 1002, 1003, 1004, 1005 },
}

-- The Feats that these facts bring to a new account once `rung` has shipped, as { [id] = true }.
local function earned(given, rung)
  local out = {}
  for _, id in ipairs(Feats.evaluate(Feats.newState(), rows, given, { rung = rung or 8, day = 20450 }).earned) do out[id] = true end
  return out
end

local function keySet(keys, without)
  local set = {}
  for _, key in ipairs(keys) do set[key] = key ~= without or nil end
  return set
end

T.describe("What a Feat asks for", function()
  T.it("is a number that is just enough, one less is not, and it brings no other Feat", function()
    for fact, steps in pairs(COUNTS) do
      local so = {}
      for _, step in ipairs(steps) do -- in rising order
        local id, n = step[1], step[2]
        T.deepEq(earned({ [fact] = n - 1 }), so, ("%s %d"):format(fact, n - 1))
        so[id] = true
        T.deepEq(earned({ [fact] = n }), so, ("%s %d"):format(fact, n))
      end
    end
  end)

  T.it("is a list to the last of its keys", function()
    for fact, steps in pairs(LISTS) do
      for _, step in ipairs(steps) do
        local id, keys = step[1], step[2]
        T.truthy(earned({ [fact] = keySet(keys) })[id], ("Feat %d with all of %s"):format(id, fact))
        local _, need = Feats.progress(Feats.newState(), byID[id], {})
        T.eq(need, #keys, ("Feat %d: the end of its bar"):format(id))
        for _, key in ipairs(keys) do
          T.falsy(earned({ [fact] = keySet(keys, key) })[id], ("Feat %d without %s"):format(id, tostring(key)))
        end
      end
    end
  end)

  T.it("is the other Feats that the document names, for a meta", function()
    for id, parts in pairs(METAS) do T.deepEq(byID[id].need, { all = parts }, "Feat " .. id) end
  end)

  T.it("is written down here for each one", function()
    local told = {}
    for _, kind in ipairs({ COUNTS, LISTS }) do
      for _, steps in pairs(kind) do
        for _, step in ipairs(steps) do told[step[1]] = true end
      end
    end
    for id in pairs(METAS) do told[id] = true end
    T.deepEq(ids(told), ids(byID))
  end)
end)

-- The Feats whose content comes later than rung 2 (docs/design/gdd.md section 14): derbies 3; breeding and gifts 5; the other
-- chambers, companions past the second, sets, visitors and Comfort 6; Legends, postcards, quests, standings, relic sets, picky
-- eaters, holidays and visits 7; Paragons 8. A meta comes with the last of its parts.
local LATER = {
  [3] = { 1002, 1003, 1202 },
  [5] = { 401, 402, 403, 404, 405, 406, 407, 408, 409, 412, 1004, 1005 },
  [6] = { 505, 506, 507, 508, 510, 511, 515, 516, 517, 518, 519, 520, 521 },
  [7] = { 210, 211, 212, 213, 219, 522, 706, 709, 710, 711, 712, 713, 714, 715, 716, 717, 820, 901, 902, 903, 904, 906, 1001, 1006,
    1210, 514 },
  [8] = { 410, 411 },
}

-- The needs of a row: those of an `any` are several.
local function waysOf(row) return row.need.any or { row.need } end

-- Every fact of the rungs up to this one, as high as a save can hold it and with every key that some Feat asks for.
local function most(rung)
  local given = {}
  for _, row in ipairs(rows) do
    for _, way in ipairs(waysOf(row)) do
      local name = way.fact or way.every
      if name and facts[name].rung <= rung then
        given[name] = way.fact and 2 ^ 53 - 1 or given[name] or {}
        for _, key in ipairs(way.of or {}) do given[name][key] = true end
      end
    end
  end
  return given
end

T.describe("A rung", function()
  -- The counts of the tables, where a Feat asks for so many of something. most() below gives any number and proves the rung alone.
  T.it("has as many species and pieces of decor as its Feats ask for, but for one that waits for more fish", function()
    local function there(rung)
      local species, owned = 0, {}
      for _, row in ipairs(ns.Species.list) do species = species + (row.seasonal and 0 or 1) end
      for _, piece in ipairs(ns.DecorData.rows) do
        -- The three gold piles ask for coins of which nobody knows that Forever has 30 (docs/design/feats.md:178).
        if not piece.held and piece.rung <= rung and piece.source ~= "coins" then owned[piece.id] = 1 end
      end
      return { species = species, decor = ns.Decor.unique(owned) }
    end
    local short = {}
    for _, row in ipairs(rows) do
      for _, way in ipairs(waysOf(row)) do
        local has = way.atLeast and there(row.rung or 2)[way.fact]
        if has and has < way.atLeast then short[#short + 1] = ("%d: %d of %d"):format(row.id, has, way.atLeast) end
      end
    end
    T.deepEq(short, { "204: 27 of 30" })
  end)

  local shipped = keySet(ids(byID))
  for _, list in pairs(LATER) do
    for _, id in ipairs(list) do shipped[id] = nil end
  end

  -- With the facts of every rung there, only the Feat's own rung holds it back. And no Feat has to wait for a fact of a later one.
  T.it("brings its own Feats when all is done, and no later one", function()
    for rung = 2, 8 do
      for _, id in ipairs(LATER[rung] or {}) do shipped[id] = true end
      T.deepEq(earned(most(8), rung), shipped, "rung " .. rung)
      local now = earned(most(rung), rung)
      for id in pairs(shipped) do T.truthy(now[id], ("Feat %d with the facts of rung %d"):format(id, rung)) end
    end
    T.eq(#ids(shipped), 129)
    T.deepEq(earned(most(8), 1), {}, "nothing in Living Barrel")
  end)

  T.it("brings none to an account that has done nothing", function()
    local nothing = {}
    for name, fact in pairs(facts) do nothing[name] = fact.kind == "count" and 0 or {} end
    T.deepEq(earned(nothing), {})
    T.deepEq(earned({}), {})
  end)
end)

T.describe("A fact", function()
  T.it("is declared with its kind, and each one is used", function()
    local used, declared = {}, {}
    for _, row in ipairs(rows) do
      for _, way in ipairs(waysOf(row)) do
        if way.fact then used[way.fact] = "count" end
        if way.every then used[way.every] = "list" end
      end
    end
    for name, fact in pairs(facts) do declared[name] = fact.kind end
    T.deepEq(declared, used)
  end)

  -- A later rung than that would leave a Feat without its fact, and an earlier one would ask Sim/FeatFacts.lua for what cannot be yet.
  T.it("comes with the first rung that has a Feat for it", function()
    local first = {}
    local function note(name, rung) first[name] = math.min(first[name] or rung, rung) end
    for _, row in ipairs(rows) do
      local name = row.need.fact or row.need.every
      if name then note(name, row.rung) end
    end
    note("masterAngler", byID[1201].rung) -- which has a second way, quests, from rung 7 on (feats K204)
    for name, fact in pairs(facts) do T.eq(fact.rung, first[name], name) end
  end)

  -- FS3 to FS7, FS11 and FS12. The rung of such a Feat is its fact's, or the moments before it would be lost.
  T.it("is of one moment for seven Feats of Strength alone", function()
    local moments = {}
    for _, row in ipairs(rows) do
      for _, way in ipairs(waysOf(row)) do
        local fact = facts[way.fact or way.every]
        if fact and fact.moment then
          moments[row.id] = true
          T.eq(row.rung, fact.rung, "Feat " .. row.id)
        end
      end
    end
    T.deepEq(ids(moments), { 1203, 1204, 1205, 1206, 1207, 1211, 1212 })
  end)
end)

T.describe("The words of a card", function()
  -- Blizzard's card is 516 wide. Its title begins 75 from the left, on a ribbon that ends 80 from the right: 361 are free, for
  -- GameFontHighlightLarge, whose letters are 16 high (Blizzard_LegacySystemTemplates.xml:164-207 and Fonts.xml:597-599 of the
  -- Forever client). The line below it is 400 wide (Blizzard_LegacyChallengeButton.lua:2), with letters 12 high (Fonts.xml:275-277).
  -- No file of the font is at hand to measure with, so both bounds are guesses on the safe side: a name's letters 0.9 of their
  -- height wide each, which only an M or a W is, and a line's 0.6 on average, where such a font has about 0.5.
  T.it("fit on it in one line each", function()
    for _, row in ipairs(rows) do
      T.truthy(row.name ~= "" and #row.name * 16 * 0.9 <= 361, ("%s: %d letters"):format(row.name, #row.name))
      T.truthy(row.text:find("^%u.*%.$") and #row.text * 12 * 0.6 <= 400, ("%s: %d letters"):format(row.text, #row.text))
      T.falsy((row.name .. row.text):find("[^ -~]"), row.name .. ": a letter that is two bytes long, or a new line")
    end
  end)

  -- The player reads the number on the card, and the engine asks for the other one. Any further number is the document's.
  T.it("name the number that the Feat asks for, and no wrong one", function()
    local OWN_WORDS = { frames = true, foodTier = true, fishInSlot = true } -- "the Glass Tank", "Master Keeper", "two or more"
    local function numbers(text) return text:gsub("(%d),(%d)", "%1%2"):gmatch("%d+") end
    for id, said in pairs(listed) do
      local row, there = byID[id], {}
      local asked = row.need.all and #row.need.all or row.need.atLeast
      if asked and asked > 1 and not OWN_WORDS[row.need.fact] then T.eq(tonumber(numbers(row.text)()), asked, row.name) end
      for number in numbers(said.criteria) do there[tonumber(number)] = true end
      for number in numbers(row.text) do
        T.truthy(tonumber(number) == asked or there[tonumber(number)], ("%s: %s"):format(row.name, number))
      end
    end
  end)
end)

T.describe("What the Feats take from the other lists", function()
  T.it("is there: the frames, the companions, the chambers at their full size, and enough pages", function()
    local frames = ns.K.K26.chambers[1].frames
    for i = 1, 4 do T.eq(byID[500 + i].name, frames[i + 1]) end
    T.eq(#frames, 5)
    T.eq(byID[511].need.atLeast, #ns.CompanionsData.list)
    for id = 505, 508 do
      local tiers = ns.Chambers.byID[byID[id].need.of[1]].tiers
      T.eq(tonumber(byID[id].text:match("%d+")), tiers[#tiers].slots, byID[id].name)
    end
    T.truthy(#ns.Pages.all >= byID[111].need.atLeast)
  end)

  -- AGENTS.md: "No invented IDs". Each stands in the line of the research that Data/Feats.lua names beside it.
  T.it("is an ID with a source", function()
    local SOURCE = { [19803] = 102, [19805] = 102, [19806] = 102, [19808] = 102, [13755] = 197, [13756] = 197, [8350] = 289,
      [273141] = 78, [273119] = 79, [285094] = 116, [6607] = 59, [8193] = 92 }
    local lines, used = {}, {}
    for line in io.lines("docs/research/forever-fishing.md") do lines[#lines + 1] = line end
    for _, row in ipairs(rows) do
      for _, way in ipairs(waysOf(row)) do
        if way.every == "caught" or way.every == "looted" or way.every == "quests" then
          for _, id in ipairs(way.of) do used[id] = true end
        end
      end
    end
    T.deepEq(ids(used), ids(SOURCE))
    for id, at in pairs(SOURCE) do
      T.truthy((" " .. lines[at] .. " "):find("%D" .. id .. "%D"), id .. " in line " .. at)
    end
  end)
end)
