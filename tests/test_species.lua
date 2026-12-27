-- Data/Species.lua and Data/Pages.lua: what the sim must know about a fish and about a zone with water.
-- Implements docs/design/brief.md#decided-gdd-plan-2026-12-01 (stub-verified: pure Lua, no WoW API).
-- Expected values are written out from docs/research/forever-fishing.md ("ffish" below) and docs/design/gdd.md, or come
-- from the generated catalogue and K6. They are never read back from the tables under test.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Species = ns.Species

local function catalogue(isFish)
  local out = {}
  for _, item in ipairs(ns.Catalog.items) do
    if (item.kind == "fish") == isFish then out[#out + 1] = item end
  end
  return out
end

-- The catalogue's raw fish by tier: the lowest skill band (ffish:158-163) among each row's own zones (ffish:180-204).
local TIERS = {
  { 6291, 6303, 6289, 6361, 6317, 21071, 6522, 6358, 6359, -- 1/25 and 1/75
    6458, 13755, 13756 }, -- no band: "inland lakes" (ffish:225), and the two seasonal fish
  { 6308, 251524 }, -- 55/150
  { 6362, 8365, 21153, 4603, 13422 }, -- 130/225
  { 13754, 13758, 13759, 13760, -- 205/300
    8959 }, -- no band: "higher-level waters" (ffish:204)
  { 13889, 13888, 13893, 13890, 13757 }, -- 330/425
}

T.describe("Species.of", function()
  T.it("knows each of the catalogue's 41 fish: 29 by a row of their own, 12 by their parent's", function()
    local own, parents = 0, 0
    for _, fish in ipairs(catalogue(true)) do
      local row, bloated, known = Species.of(fish.id)
      T.eq(known, true, fish.name .. " is known")
      T.eq(bloated, fish.name:find("^Bloated ") ~= nil, fish.name .. " is bloated")
      if bloated then parents = parents + 1 else own = own + 1 end
      T.eq(row.id == fish.id, not bloated, fish.name .. " has a row of its own")
    end
    T.eq(own, 29, "raw fish")
    T.eq(parents, 12, "bloated fish")
  end)

  T.it("ranks each fish by the lowest skill band it is caught in", function()
    local n = 0
    for tier, ids in ipairs(TIERS) do
      for _, id in ipairs(ids) do
        T.eq(Species.of(id).tier, tier, "tier of " .. id)
        n = n + 1
      end
    end
    T.eq(n, 29, "fish ranked")
  end)

  T.it("gives each fish a weight range in whole hundredths of a pound", function()
    for _, fish in ipairs(catalogue(true)) do
      local row = Species.of(fish.id)
      T.eq(row.lo, math.floor(row.lo), fish.name .. " lo is whole")
      T.eq(row.hi, math.floor(row.hi), fish.name .. " hi is whole")
      T.truthy(0 < row.lo and row.lo < row.hi, fish.name .. ": " .. row.lo .. " to " .. row.hi)
    end
  end)

  -- K41: a Lunker weighs the species' maximum x 1.2 to 1.6. The trophies are the client's own items; which fish belongs
  -- to which family is inferred (ffish:268-278).
  T.it("puts the heaviest Lunker within a tenth of a pound under its family's heaviest trophy", function()
    local heaviest = {}
    for _, item in ipairs(ns.Catalog.items) do
      local pounds, family = (item.name or ""):match("^(%d+) Pound (.+)$")
      if item.kind == "trophy" and pounds then heaviest[family] = math.max(heaviest[family] or 0, tonumber(pounds)) end
    end
    local families = { [6289] = "Mud Snapper", [6308] = "Catfish", [13760] = "Salmon", [13889] = "Salmon", [13758] = "Redgill",
      [4603] = "Yellowtail", [13888] = "Lobster", [13893] = "Mightfish" }
    for id, family in pairs(families) do
      local gap = heaviest[family] * 100 - Species.of(id).hi * 1.6
      T.truthy(gap >= 0 and gap < 10, family .. " " .. id .. ": " .. gap .. " hundredths under")
    end
  end)

  T.it("names a water only where a source does (ffish:172-174)", function()
    local sourced = {}
    for _, id in ipairs({ 6303, 6358, 6359, 13422, 13755, 13756 }) do sourced[id] = "salt" end
    for _, id in ipairs({ 6289, 6308, 8365, 13758, 13759, 13760 }) do sourced[id] = "fresh" end
    for _, ids in ipairs(TIERS) do
      for _, id in ipairs(ids) do T.eq(Species.of(id).water, sourced[id], "water of " .. id) end
    end
  end)

  T.it("marks exactly K6's two seasonal fish", function()
    local seasonal = {}
    for _, ids in ipairs(TIERS) do
      for _, id in ipairs(ids) do
        if Species.of(id).seasonal then seasonal[#seasonal + 1] = id end
      end
    end
    table.sort(seasonal)
    T.deepEq(seasonal, { 13755, 13756 })
    T.deepEq(seasonal, ns.K.K6.seasonalItemIDs)
  end)

  T.it("gives an unknown item a tier I row of its own", function()
    local row, bloated, known = Species.of(990001)
    T.deepEq(row, { id = 990001, tier = 1, lo = 20, hi = 500 })
    T.eq(bloated, false, "bloated")
    T.eq(known, false, "known")
    row.hi = 1
    T.eq(Species.of(990001).hi, 500, "a second fish has another row")
  end)

  -- The tournament fish of ffish:304 and :288, trophies in the catalogue, may live in the Tidal Court (gdd.md:274).
  local COURT = { [19803] = true, [19805] = true, [19806] = true, [19807] = true, [19808] = true }

  T.it("knows nothing in the catalogue that is no fish, but for the five tournament fish", function()
    local five = 0
    for _, item in ipairs(catalogue(false)) do
      local row, bloated, known = Species.of(item.id)
      T.eq(known, COURT[item.id] == true, item.kind .. " " .. item.id)
      T.eq(bloated, false, item.kind .. " " .. item.id .. " is bloated")
      if known then
        -- What Living Barrel's code gave them, since a damaged save can hold one: no document has numbers of their own.
        T.deepEq(row, { id = item.id, tier = 1, lo = 20, hi = 500, court = true }, "an unknown fish's numbers")
        five = five + 1
      end
    end
    T.eq(five, 5)
  end)

  T.it("lets a tournament fish in a damaged save live on as Living Barrel has it", function()
    local function makes(item)
      local fish = ns.Resident.new({ item = item, grade = 4, w = 90, q = 1, traits = "" }, "brook", {})
      return ns.Production.own(ns.Resident.facts(fish))
    end
    for id in pairs(COURT) do T.eq(makes(id), makes(990001), "Glimmer of " .. id) end
  end)

  -- What R6's chambers read (Sim/Habitat.lua, branch rung/r6-waters): gdd.md:493 for the Wildwater Basin, ffish:195-196 for
  -- the hours. Armorfish 13890 and Lightning Eel 13757 only prefer a time (ffish:363).
  T.it("marks the fish of the wild water, of the night, of the day and of the court, and no other", function()
    local marks = { wild = {}, time = {}, court = {} }
    for _, item in ipairs(ns.Catalog.items) do
      local row, bloated = Species.of(item.id)
      for field, found in pairs(marks) do
        if not bloated then found[item.id] = row[field] end
      end
    end
    T.deepEq(marks, { wild = { [6522] = true, [13422] = true, [13757] = true }, time = { [13759] = "night", [13760] = "day" },
      court = COURT })
  end)

  T.it("counts each Bloated fish as its parent (gdd.md:271; pairs ffish:235-246)", function()
    local parents = { [6643] = 6291, [6644] = 6303, [6645] = 6289, [6646] = 6361, [6647] = 6308, [8366] = 8365,
      [21162] = 6358, [21163] = 6359, [21164] = 6362, [13881] = 13758, [13891] = 13889, [21243] = 13754 }
    for id, parent in pairs(parents) do
      local row, bloated = Species.of(id)
      T.eq(row, Species.of(parent), "row of " .. id)
      T.eq(row.id, parent, "parent of " .. id)
      T.eq(bloated, true, id .. " is bloated")
    end
  end)
end)

T.describe("Species.list", function()
  T.it("holds the 29 raw fish of the catalogue and nothing else, in ascending order", function()
    local raw = {}
    for _, fish in ipairs(catalogue(true)) do
      if not fish.name:find("^Bloated ") then raw[#raw + 1] = fish.id end
    end
    table.sort(raw)
    local ids = {}
    for i, row in ipairs(Species.list) do ids[i] = row.id end
    T.deepEq(ids, raw)
  end)
end)

T.describe("Species.SKEW", function()
  -- Derby.weight (branch rung/r3-guild-waters) multiplies u by itself, so that every client gets the same bits, and
  -- raises for any other exponent.
  T.it("is the number 2", function() T.eq(Species.SKEW, 2) end)
end)

-- Two clients can check each other's fish only with the same species data, so a guild message can carry this number.
T.describe("Species.VERSION", function()
  -- The version of the file with one piece of its text changed.
  local function versionWith(old, new)
    local f = assert(io.open("AzerothAquarium/Data/Species.lua", "rb"))
    local source = f:read("*a")
    f:close()
    local from, to = source:find(old, 1, true)
    T.truthy(from, "the file holds " .. old)
    T.falsy(source:find(old, to + 1, true), "a second " .. old)
    local other = { Rolls = ns.Rolls }
    assert(loadstring(source:sub(1, from - 1) .. new .. source:sub(to + 1), "Species.lua"))("AzerothAquarium", other)
    return other.Species.VERSION
  end

  -- Worked out apart from the addon, from the same numbers and the description beside VERSION. Whoever changes the data on
  -- purpose puts the new number here: from then on, players with an older addon cannot check these fish.
  T.it("is this number for this data, on every client", function() T.eq(Species.VERSION, 3804473852) end)

  T.it("changes with every part of the data", function()
    local seen = { [Species.VERSION] = "the file as it is" }
    for _, edit in ipairs({
      { "skew = 2", "skew = 3" },
      { "unknown = { tier = 1, lo = 20, hi = 500 }", "unknown = { tier = 2, lo = 20, hi = 500 }" },
      { "unknown = { tier = 1, lo = 20, hi = 500 }", "unknown = { tier = 1, lo = 21, hi = 500 }" },
      { "unknown = { tier = 1, lo = 20, hi = 500 }", "unknown = { tier = 1, lo = 20, hi = 501 }" },
      { "id = 6291, tier = 1", "id = 6292, tier = 1" },
      { "id = 6291, tier = 1", "id = 6291, tier = 2" },
      { "lo = 10, hi = 200 }", "lo = 11, hi = 200 }" },
      { "lo = 10, hi = 200 }", "lo = 10, hi = 201 }" },
      { "lo = 10, hi = 200 }", 'lo = 10, hi = 200, water = "fresh" }' },
      { "lo = 10, hi = 200 }", "lo = 10, hi = 200, seasonal = true }" },
      { "{ 6643, 6291 }", "{ 6642, 6291 }" },
      { "{ 6643, 6291 }", "{ 6643, 6303 }" },
    }) do
      local version = versionWith(edit[1], edit[2])
      T.eq(seen[version], nil, edit[2] .. " has the version of")
      seen[version] = edit[2]
    end
  end)
end)

-- The six starting zones (ffish:158) and Zephras Isle (ffish:165; both maps: gdd.md:462), with the client's own names and
-- IDs (table UiMap, build 1.60.1.71139). Searing Gorge is one of its maps without a page: no line of the research has its water.
local SEARING_GORGE = 1427
local SMALLFISH, MACKEREL, ALBACORE = 6291, 6303, 6361
local ZONES = { -- fish: ffish:180-181
  { "Elwynn Forest", maps = { 1429 }, required = { SMALLFISH }, also = {} },
  { "Dun Morogh", maps = { 1426 }, required = { SMALLFISH }, also = {} },
  { "Tirisfal Glades", maps = { 1420 }, required = { SMALLFISH }, also = {} },
  { "Mulgore", maps = { 1412 }, required = { SMALLFISH }, also = {} },
  { "Durotar", maps = { 1411 }, required = { MACKEREL }, also = { SMALLFISH } },
  { "Teldrassil", maps = { 1438 }, required = { MACKEREL }, also = { SMALLFISH } },
  { "Zephras Isle", maps = { 2521, 2665 }, required = { SMALLFISH }, also = {} },
}

T.describe("Pages.of", function()
  T.it("finds the page of each starter map, with its fish", function()
    for _, zone in ipairs(ZONES) do
      for _, map in ipairs(zone.maps) do
        local page = ns.Pages.of(map)
        T.truthy(page, zone[1] .. " has a page for map " .. map)
        T.eq(page.name, zone[1])
        T.eq(page.band, "starter", zone[1])
        T.deepEq(page.maps, zone.maps, zone[1] .. " maps")
        T.deepEq(page.required, zone.required, zone[1] .. " required")
        T.deepEq(page.also, zone.also, zone[1] .. " also")
      end
    end
  end)

  T.it("finds one page by either map of Zephras Isle", function()
    T.eq(ns.Pages.of(2521), ns.Pages.of(2665))
  end)

  T.it("finds none for another map, or for no map", function()
    T.eq(ns.Pages.of(SEARING_GORGE), nil)
    T.eq(ns.Pages.of(947), nil, "the world map")
    T.eq(ns.Pages.of(990001), nil, "an unknown map")
    T.eq(ns.Pages.of(nil), nil)
  end)
end)

T.describe("Pages.list", function()
  T.it("holds the seven starter pages and nothing else, each under an ID and maps of its own", function()
    local ids, pageOfMap = {}, {}
    for i, page in ipairs(ns.Pages.list) do
      ids[i] = page.id
      T.eq(ns.Pages.byID[page.id], page, page.id .. " by its ID")
      for _, map in ipairs(page.maps) do
        T.eq(pageOfMap[map], nil, "map " .. map .. " of " .. page.id .. " is also on")
        pageOfMap[map] = page.id
      end
    end
    -- These IDs are saved (docs/design/living-barrel.md, codex.pages): a page that changes its ID loses its stars.
    T.deepEq(ids, { "elwynn", "dunmorogh", "tirisfal", "mulgore", "durotar", "teldrassil", "zephras" })
  end)

  T.it("names only fish we know, no Bloated one, and each once on a page", function()
    for _, page in ipairs(ns.Pages.list) do
      local seen = {}
      for _, fish in ipairs({ page.required, page.also }) do
        for _, id in ipairs(fish) do
          local _, bloated, known = Species.of(id)
          T.truthy(known and not bloated, page.id .. " lists " .. id)
          T.falsy(seen[id], page.id .. " lists " .. id .. " twice")
          seen[id] = true
        end
      end
      T.truthy(#page.required > 0, page.id .. " requires a fish")
    end
  end)
end)

-- Every page by hand from the research, zone by zone: skill bands ffish:158-165, fish ffish:180-203, seasons ffish:361-362.
-- The data has it fish by fish, so a slip in either shows here. Maps and continents: the client's UiMap table.
local FRENZY, SNAPPER, CATFISH, SAGEFISH, GREATER_SAGEFISH, WHIMSYFIN, DEVIATE = 6317, 6289, 6308, 21071, 21153, 251524, 6522
local COD, TROUT, YELLOWTAIL, GLOSSY, REDGILL, NIGHTFIN, SUNSCALE = 6362, 8365, 4603, 13754, 13758, 13759, 13760
local WHITESCALE, LOBSTER, LARGE_MIGHTFISH, ARMORFISH, STONESCALE, LIGHTNING = 13889, 13888, 13893, 13890, 13422, 13757
local BLACKMOUTH, FIREFIN, SQUID, BASS = 6358, 6359, 13755, 13756
local EVERY = {
  { "elwynn", "Elwynn Forest", 1, "ek", { 1429 }, { SMALLFISH } },
  { "dunmorogh", "Dun Morogh", 1, "ek", { 1426 }, { SMALLFISH } },
  { "tirisfal", "Tirisfal Glades", 1, "ek", { 1420 }, { SMALLFISH } },
  { "mulgore", "Mulgore", 1, "kalimdor", { 1412 }, { SMALLFISH } },
  { "durotar", "Durotar", 1, "kalimdor", { 1411 }, { MACKEREL }, { SMALLFISH } },
  { "teldrassil", "Teldrassil", 1, "kalimdor", { 1438 }, { MACKEREL }, { SMALLFISH } },
  { "zephras", "Zephras Isle", 1, "none", { 2521, 2665 }, { SMALLFISH } }, -- a sample, and its only fish
  { "barrens", "The Barrens", 2, "kalimdor", { 1413 }, { ALBACORE, DEVIATE, BLACKMOUTH, FIREFIN } },
  { "darkshore", "Darkshore", 2, "kalimdor", { 1439 }, { ALBACORE }, { SMALLFISH } },
  { "lochmodan", "Loch Modan", 2, "ek", { 1432 }, { FRENZY, SAGEFISH } },
  { "silverpine", "Silverpine Forest", 2, "ek", { 1421 }, { ALBACORE, SAGEFISH } },
  { "westfall", "Westfall", 2, "ek", { 1436 }, { ALBACORE } },
  { "ashenvale", "Ashenvale", 3, "kalimdor", { 1440 }, { ALBACORE, CATFISH, SAGEFISH } },
  { "duskwood", "Duskwood", 3, "ek", { 1431 }, { CATFISH } },
  { "hillsbrad", "Hillsbrad Foothills", 3, "ek", { 1424 }, { ALBACORE, SAGEFISH } },
  { "redridge", "Redridge Mountains", 3, "ek", { 1433 }, { CATFISH }, { WHIMSYFIN } }, -- a new fish, sampled there (ffish:111)
  { "stonetalon", "Stonetalon Mountains", 3, "kalimdor", { 1442 }, { CATFISH, SAGEFISH } },
  { "wetlands", "Wetlands", 3, "ek", { 1437 }, { ALBACORE } },
  { "alterac", "Alterac Mountains", 4, "ek", { 1416 }, { GREATER_SAGEFISH }, { TROUT } },
  { "arathi", "Arathi Highlands", 4, "ek", { 1417 }, { TROUT } },
  { "desolace", "Desolace", 4, "kalimdor", { 1443 }, { TROUT } }, -- a sample, and its only fish
  { "dustwallow", "Dustwallow Marsh", 4, "kalimdor", { 1445 }, { COD }, { TROUT } },
  { "stranglethorn", "Stranglethorn Vale", 4, "ek", { 1434 }, { GREATER_SAGEFISH, STONESCALE }, { TROUT, GLOSSY, SQUID, BASS } },
  { "swampofsorrows", "Swamp of Sorrows", 4, "ek", { 1435 }, { COD, YELLOWTAIL } },
  { "thousandneedles", "Thousand Needles", 4, "kalimdor", { 1441 }, { TROUT } },
  { "riverglades", "Riverglades", 4, "ek", { 2548 }, { TROUT } }, -- a sample, and its only fish
  { "azshara", "Azshara", 5, "kalimdor", { 1447 }, { GLOSSY, LOBSTER, LARGE_MIGHTFISH, STONESCALE, BLACKMOUTH, FIREFIN },
    { REDGILL, SQUID, BASS } },
  { "felwood", "Felwood", 5, "kalimdor", { 1448 }, { REDGILL, NIGHTFIN } },
  { "feralas", "Feralas", 5, "kalimdor", { 1444 }, { GLOSSY, NIGHTFIN, SUNSCALE, ARMORFISH, STONESCALE },
    { REDGILL, WHITESCALE, SQUID, BASS } },
  { "hinterlands", "The Hinterlands", 5, "ek", { 1425 }, { YELLOWTAIL, GLOSSY, STONESCALE }, { REDGILL, SQUID, BASS } },
  { "moonglade", "Moonglade", 5, "kalimdor", { 1450 }, { REDGILL, NIGHTFIN, SUNSCALE } },
  { "tanaris", "Tanaris", 5, "kalimdor", { 1446 }, { YELLOWTAIL, GLOSSY, STONESCALE }, { SQUID, BASS } },
  { "ungoro", "Un'Goro Crater", 5, "kalimdor", { 1449 }, { REDGILL, NIGHTFIN } },
  { "westernplaguelands", "Western Plaguelands", 5, "ek", { 1422 }, { REDGILL, NIGHTFIN, SUNSCALE }, { TROUT } },
  { "burningsteppes", "Burning Steppes", 6, "ek", { 1428 }, { LIGHTNING } },
  { "deadwind", "Deadwind Pass", 6, "ek", { 1430 }, { NIGHTFIN, WHITESCALE, LIGHTNING } },
  { "easternplaguelands", "Eastern Plaguelands", 6, "ek", { 1423 }, { NIGHTFIN, SUNSCALE, WHITESCALE, ARMORFISH, LIGHTNING },
    { REDGILL, LARGE_MIGHTFISH } },
  { "silithus", "Silithus", 6, "kalimdor", { 1451 }, { WHITESCALE } },
  { "winterspring", "Winterspring", 6, "kalimdor", { 1452 }, { NIGHTFIN, SUNSCALE, WHITESCALE, ARMORFISH, LIGHTNING }, { REDGILL } },
  { "hyjal", "Mount Hyjal", 6, "kalimdor", { 2482 }, { REDGILL, WHITESCALE } }, -- samples, and its only fish
  { "blastedlands", "Blasted Lands", nil, "ek", { 1419 }, {} }, -- wreckage in its water (ffish:218), and no source for a fish
  { "darkspear", "Darkspear Islands", nil, "kalimdor", { 2524 }, {} }, -- no source has a fish of its waters
  { "shendralas", "Shen'dralas", nil, "kalimdor", { 2652 }, { TROUT } }, -- a sample, and its only fish
}

T.describe("Pages.all", function()
  T.it("holds every page the research supports, from the easiest waters to the hardest", function()
    for i, want in ipairs(EVERY) do
      local page = ns.Pages.all[i] or {}
      T.deepEq({ page.id, page.name, page.skill or "none", page.region }, { want[1], want[2], want[3] or "none", want[4] }, "page " .. i)
      T.deepEq(page.maps, want[5], page.id .. " maps")
      T.deepEq(page.required, want[6], page.id .. " required")
      T.deepEq(page.also, want[7] or {}, page.id .. " also")
    end
    T.eq(#ns.Pages.all, #EVERY)
  end)

  T.it("finds each by its ID and by each of its maps, and has its fish at home there", function()
    for _, want in ipairs(EVERY) do
      local page = ns.Pages.byID[want[1]]
      T.eq(page and page.id, want[1])
      for _, map in ipairs(want[5]) do
        T.eq(ns.Pages.of(map), page, "map " .. map)
        for _, fish in ipairs({ want[6], want[7] or {} }) do
          for _, id in ipairs(fish) do T.eq(ns.Pages.isHome(map, id), true, id .. " on map " .. map) end
        end
      end
    end
  end)

  T.it("pays the lowest skill band as starter, the next three as mid and the last two as high, and an unknown one as mid", function()
    local BANDS = { "starter", "mid", "mid", "mid", "high", "high" }
    for i, want in ipairs(EVERY) do T.eq(ns.Pages.all[i].band, want[3] and BANDS[want[3]] or "mid", want[1]) end
  end)

  -- The feat New Shores (feats.md:113): a catch on each of Forever's own pages.
  T.it("marks Forever's own five waters", function()
    local own = {}
    for _, page in ipairs(ns.Pages.all) do
      if page.forever ~= nil then own[page.id] = page.forever end
    end
    T.deepEq(own, { hyjal = true, zephras = true, darkspear = true, riverglades = true, shendralas = true })
    for _, map in ipairs({ 2482, 2521, 2665, 2524, 2548, 2652 }) do T.eq(ns.Pages.of(map).forever, true, "map " .. map) end
  end)
end)

-- The capitals of ffish:182. Living Barrel's tests of the window (Orgrimmar) and of the seeded fish (Stormwind City) want a map
-- without a page there, so these four wait for the rung's wiring.
T.describe("Pages.held", function()
  T.it("holds the four capitals with their one fish, and nothing else finds them", function()
    local rows = {}
    for i, page in ipairs(ns.Pages.held) do
      rows[i] = { page.id, page.name, page.skill, page.band, page.region, page.maps[1], page.required[1], page.info[SNAPPER].src }
      T.deepEq({ #page.maps, #page.required, #page.also }, { 1, 1, 0 }, page.id)
      T.eq(ns.Pages.of(page.maps[1]), nil, page.id .. " by its map")
      T.eq(ns.Pages.byID[page.id], nil, page.id .. " by its ID")
    end
    local src = "docs/research/forever-fishing.md:182"
    T.deepEq(rows, {
      { "stormwind", "Stormwind City", 2, "mid", "ek", 1453, SNAPPER, src },
      { "orgrimmar", "Orgrimmar", 2, "mid", "kalimdor", 1454, SNAPPER, src },
      { "thunderbluff", "Thunder Bluff", 2, "mid", "kalimdor", 1456, SNAPPER, src },
      { "darnassus", "Darnassus", 2, "mid", "kalimdor", 1457, SNAPPER, src },
    })
  end)
end)

-- How the research writes the zones that it does not write as the client does.
local WRITTEN = { barrens = { "Barrens" }, hinterlands = { "Hinterlands" }, silverpine = { "Silverpine" }, hillsbrad = { "Hillsbrad" },
  elwynn = { "Elwynn" }, tirisfal = { "Tirisfal" }, redridge = { "Redridge" }, stonetalon = { "Stonetalon" }, alterac = { "Alterac" },
  arathi = { "Arathi" }, dustwallow = { "Dustwallow" }, stranglethorn = { "STV" }, swampofsorrows = { "Swamp" }, ungoro = { "Un'Goro" },
  westernplaguelands = { "WPL", "Plaguelands" }, easternplaguelands = { "EPL", "Plaguelands" }, deadwind = { "Deadwind" },
  feralas = { "Feralas", "Jademir Lake" }, stormwind = { "Stormwind" } }

-- Calls visit(page, id, info) for each fish of each page, those that wait included.
local function eachFish(visit)
  for _, pages in ipairs({ ns.Pages.all, ns.Pages.held }) do
    for _, page in ipairs(pages) do
      for _, list in ipairs({ page.required, page.also }) do
        for _, id in ipairs(list) do visit(page, id, page.info[id]) end
      end
    end
  end
end

T.describe("What a page knows of each fish", function()
  local lines = {}
  for line in io.lines("docs/research/forever-fishing.md") do lines[#lines + 1] = line end

  T.it("is the line of the research that has both, and whether a Classic list or a Forever sample puts it there", function()
    local rows, told = 0, 0
    eachFish(function(page, id, info)
      local where = page.id .. ", " .. id
      local number = tonumber(info.src:match("^docs/research/forever%-fishing%.md:(%d+)$"))
      local line = lines[number]
      T.truthy(line:find(tostring(id), 1, true) or line:find(ns.Catalog.byID[id].name, 1, true), where .. ": the line has the fish")
      if line:find("same five zones", 1, true) then line = lines[number - 1] end -- the Bass's, after the Squid's
      -- "+WH-F" and "(+STV)" begin what the samples add (ffish:169). "Redridge (WH-F" is one too.
      local from = line:find("+WH-F", 1, true) or line:find("(+", 1, true) or line:find("Redridge (WH-F", 1, true) or #line + 1
      local part = info.tag == "sampled" and line:sub(from) or line:sub(1, from - 1)
      local found = false
      for _, words in ipairs(WRITTEN[page.id] or { page.name }) do found = found or part:find(words, 1, true) ~= nil end
      T.truthy(found, where .. ": the line has the zone, as " .. info.tag)
      T.truthy(info.tag == "classic" or info.tag == "sampled", where .. ": " .. info.tag)
      rows = rows + 1
    end)
    T.eq(rows, 112)
    for _, pages in ipairs({ ns.Pages.all, ns.Pages.held }) do
      for _, page in ipairs(pages) do
        for _ in pairs(page.info) do told = told + 1 end
      end
    end
    T.eq(told, rows, "of no fish that its page does not list")
  end)

  -- ffish:186, :188, :191, :201 and :203 name the school; ffish:215-226 have its objects. Whimsyfin's: fishing-log-addon.md:379.
  T.it("says on every page which have a school of their own", function()
    local POOL = { [SAGEFISH] = true, [DEVIATE] = true, [GREATER_SAGEFISH] = true, [STONESCALE] = true, [BLACKMOUTH] = true,
      [FIREFIN] = true, [WHIMSYFIN] = true }
    eachFish(function(page, id, info) T.eq(info.pool, POOL[id], page.id .. ", " .. id) end)
  end)
end)

T.describe("Pages.Check", function()
  local function check(change)
    local own = {}
    for _, file in ipairs({ "Sim/Rolls.lua", "Data/Catalog.lua", "Data/Species.lua", "Data/Pages.lua" }) do
      assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", own)
    end
    change(own.Pages.byID, own)
    return own.Pages.Check(own.Catalog, own.Species)
  end

  T.it("finds nothing wrong with the pages", function() T.deepEq(check(function() end), {}) end)

  T.it("names each slip, on a page that waits too", function()
    for problem, change in pairs({
      ["page elwynn: a second one of this ID"] = function(p) p.tirisfal.id = "elwynn" end,
      ["page tirisfal: no name"] = function(p) p.tirisfal.name = "" end,
      ["page hyjal: no map"] = function(p) p.hyjal.maps = {} end,
      ["page hyjal: map 1429 is on page elwynn too"] = function(p) p.hyjal.maps = { 2482, 1429 } end,
      ["page stormwind: map 1429 is on page elwynn too"] = function(_, own) own.Pages.held[1].maps = { 1429 } end,
      ["page hyjal: region east"] = function(p) p.hyjal.region = "east" end,
      ["page hyjal: skill 7"] = function(p) p.hyjal.skill, p.hyjal.band = 7, "mid" end,
      ["page westfall: band starter with skill 2"] = function(p) p.westfall.band = "starter" end,
      ["page darkspear: band high with skill nil"] = function(p) p.darkspear.band = "high" end,
      ["page westfall: 19803 is no fish of the catalogue"] = function(p) p.westfall.required[1] = 19803 end,
      ["page westfall: 6646 has no species of its own"] = function(p) p.westfall.required[1] = 6646 end,
      ["page westfall: 6361 is there twice"] = function(p) p.westfall.also[1] = 6361 end,
      ["page tanaris: 13755 is away for half the year"] = function(p) p.tanaris.required, p.tanaris.also = p.tanaris.also, {} end,
      ["page westfall: 6361 has the tag observed"] = function(p) p.westfall.info[6361].tag = "observed" end,
      ["page westfall: 6361 has no line of the research"] = function(p) p.westfall.info[6361].src = "a guess" end,
      ["page westfall: 6317 has no source"] = function(p) p.westfall.also[1] = 6317 end,
    }) do
      local found, all = false, check(change)
      for _, text in ipairs(all) do found = found or text == problem end
      T.truthy(found, problem .. ", not: " .. table.concat(all, "; "))
    end
  end)
end)

-- Home water is where a fish can be a Lunker (gdd.md:295, "home pages only").
T.describe("Pages.isHome", function()
  T.it("is true for a fish the page requires or also lists, by any of its maps", function()
    for _, zone in ipairs(ZONES) do
      for _, map in ipairs(zone.maps) do
        for _, id in ipairs(zone.required) do T.eq(ns.Pages.isHome(map, id), true, id .. " in " .. zone[1]) end
        for _, id in ipairs(zone.also) do T.eq(ns.Pages.isHome(map, id), true, id .. " also in " .. zone[1]) end
      end
    end
  end)

  T.it("is false for a stranger on a page", function()
    T.eq(ns.Pages.isHome(1429, MACKEREL), false, "Mackerel in Elwynn Forest")
    T.eq(ns.Pages.isHome(2665, MACKEREL), false, "Mackerel on Zephras Isle")
    T.eq(ns.Pages.isHome(1411, ALBACORE), false, "Albacore in Durotar")
    T.eq(ns.Pages.isHome(1429, 990001), false, "an unknown item in Elwynn Forest")
  end)

  -- Without a page every water was home. A page must not take that from a fish that the research does not follow to all its
  -- zones: "17 coastal zones" (ffish:203), "cities, ... Darkshore..." (:180), "Desolace..." (:190), or no zone at all (:204,
  -- :225). The seven starter pages stay as they were.
  T.it("is true off the starter pages for a fish whose zones are not all known, and false for another", function()
    local WESTFALL, WINTERSPRING = 1436, 1452
    for _, map in ipairs({ WESTFALL, WINTERSPRING }) do
      for _, id in ipairs({ SMALLFISH, TROUT, BLACKMOUTH, FIREFIN, 6458, 8959, 990001 }) do
        T.eq(ns.Pages.isHome(map, id), true, id .. " on map " .. map)
        T.eq(ns.Pages.isHome(1429, id), id == SMALLFISH, id .. " in Elwynn Forest")
      end
      for _, id in ipairs({ MACKEREL, COD, SQUID, BASS, DEVIATE }) do T.eq(ns.Pages.isHome(map, id), false, id .. " on map " .. map) end
    end
    T.eq(ns.Pages.isHome(WESTFALL, ALBACORE), true, "listed there")
    T.eq(ns.Pages.isHome(WINTERSPRING, ALBACORE), false)
    T.eq(ns.Pages.isHome(WINTERSPRING, REDGILL), true, "listed there, as an extra")
  end)

  T.it("is true for every fish on a page that lists none", function()
    for _, map in ipairs({ 2524, 1419 }) do
      for _, id in ipairs({ MACKEREL, REDGILL, 990001 }) do T.eq(ns.Pages.isHome(map, id), true, id .. " on map " .. map) end
    end
  end)

  T.it("is true for every fish where the map has no page, or is not known", function()
    T.eq(ns.Pages.isHome(SEARING_GORGE, 13758), true)
    T.eq(ns.Pages.isHome(SEARING_GORGE, SMALLFISH), true)
    T.eq(ns.Pages.isHome(nil, SMALLFISH), true)
  end)
end)

T.describe("the numbers and rules no document gives", function()
  T.it("are marked as provisional", function()
    T.eq(Species.TUNABLE.provisional, true, "Species")
    T.eq(ns.Pages.TUNABLE.provisional, true, "Pages")
  end)
end)
