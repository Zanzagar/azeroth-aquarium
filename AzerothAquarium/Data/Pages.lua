-- The Codex's pages by map: every zone whose water the research knows. Implements docs/design/brief.md#decided-brief-2026-12-01
-- and #decided-gdd-plan-2026-12-01 (docs/design/gdd.md:462-464). Pure data, no WoW API.
-- Client: WoW Forever build 1.60.1.71139. Table (wago.tools DB2 CSV export):
--   UiMap https://wago.tools/db2/UiMap/csv?build=1.60.1.71139 (sha256 1f4aac70eaac015b1d2d0ea0faf6e3d7fb2cf7afdf45e5bb6772d9b80a72346b): ID, Name_lang, ParentUiMapID
-- Zones and fish: docs/research/forever-fishing.md ("ffish" here). Most of it is Classic data carried into Forever, so it is
-- a lead until a catch confirms it. Names are enUS: read them at runtime.
--   Pages.all         every page, from the easiest waters to the hardest
--   Pages.list        the seven starter pages alone: those that Living Barrel's window has room for (UI/CodexWindow.lua)
--   Pages.held        pages that are ready and wait for the rung's wiring: no map and no ID finds them
--   Pages.byID[id]
--   Pages.of(uiMapID) -> page or nil
--       page = { id, name, band, skill, region, forever, maps = { uiMapID, ... }, required = { speciesID, ... },
--         also = { speciesID, ... }, info = { [speciesID] = { tag, pool, src } } }
--       band: K12's pay class, "starter", "mid" or "high". skill: 1 to 6, the zone's place in ffish:158-163, or nil if no
--       source gives one. region: "ek", "kalimdor" or "none", by the parent of its map.
--       forever: true for the five zones that Classic does not have (docs/research/fishing-log-addon.md:376), else nil.
--       required: the fish its stars ask for. also: other fish caught there. info has both: tag is "classic" for a fish of the
--       Classic lists and "sampled" for one that only a Forever sample puts there (gdd.md:463), pool is true if the research
--       knows a school of it, else nil, and src is the line of the research.
--       Every caller gets the same page, so nobody may change it.
--   Pages.isHome(uiMapID, speciesID) -> whether a fish caught there is in its home water, where alone it can be a
--       Lunker. speciesID: a Bloated fish's parent (ns.Species.of), never the Bloated fish itself.
-- A page's id is saved (docs/design/living-barrel.md, codex.pages), so it never changes.
local _, ns = ...

local Pages = {}
ns.Pages = Pages

-- TUNABLE [T]: rules that no document gives. Provisional defaults.
Pages.TUNABLE = {
  provisional = true,
  -- gdd.md:295 says "home pages only", but not every map has a page, and two pages list no fish.
  homeWithoutPage = true,
  -- Whether a fish is at home on a page that does not list it, when the research does not know all its zones. Never on a
  -- starter page: Living Barrel's rule stays what it was there.
  homeWhereUnsettled = true,
  -- K12 pays by three classes and the research has six skill bands. Nothing says which band is in which class.
  bandOfSkill = { "starter", "mid", "mid", "mid", "high", "high" },
  bandWithoutSkill = "mid", -- the three zones whose skill no source gives
}

-- One row a page. A zone in two bands has the lower one, since no text may tell its parts apart (gdd.md:900).
-- held = true: written, and not in the game yet. Living Barrel's tests take Stormwind City and Orgrimmar for maps without a page
-- (tests/test_seed.lua, tests/test_codexwindow.lua), so the slice that changes those takes these four marks away.
local ZONES = {
  -- 1/25 (ffish:158). Zephras Isle, which has two maps: ffish:165, docs/research/fishing-log-addon.md:376.
  { id = "elwynn", name = "Elwynn Forest", skill = 1, region = "ek", maps = { 1429 } },
  { id = "dunmorogh", name = "Dun Morogh", skill = 1, region = "ek", maps = { 1426 } },
  { id = "tirisfal", name = "Tirisfal Glades", skill = 1, region = "ek", maps = { 1420 } },
  { id = "mulgore", name = "Mulgore", skill = 1, region = "kalimdor", maps = { 1412 } },
  { id = "durotar", name = "Durotar", skill = 1, region = "kalimdor", maps = { 1411 } },
  { id = "teldrassil", name = "Teldrassil", skill = 1, region = "kalimdor", maps = { 1438 } },
  { id = "zephras", name = "Zephras Isle", skill = 1, region = "none", forever = true, maps = { 2521, 2665 } },
  -- 1/75 (ffish:159)
  { id = "barrens", name = "The Barrens", skill = 2, region = "kalimdor", maps = { 1413 } },
  { id = "darkshore", name = "Darkshore", skill = 2, region = "kalimdor", maps = { 1439 } },
  { id = "lochmodan", name = "Loch Modan", skill = 2, region = "ek", maps = { 1432 } },
  { id = "silverpine", name = "Silverpine Forest", skill = 2, region = "ek", maps = { 1421 } },
  { id = "westfall", name = "Westfall", skill = 2, region = "ek", maps = { 1436 } },
  { id = "stormwind", name = "Stormwind City", skill = 2, region = "ek", held = true, maps = { 1453 } },
  { id = "orgrimmar", name = "Orgrimmar", skill = 2, region = "kalimdor", held = true, maps = { 1454 } },
  { id = "thunderbluff", name = "Thunder Bluff", skill = 2, region = "kalimdor", held = true, maps = { 1456 } },
  { id = "darnassus", name = "Darnassus", skill = 2, region = "kalimdor", held = true, maps = { 1457 } },
  -- 55/150 (ffish:160)
  { id = "ashenvale", name = "Ashenvale", skill = 3, region = "kalimdor", maps = { 1440 } },
  { id = "duskwood", name = "Duskwood", skill = 3, region = "ek", maps = { 1431 } },
  { id = "hillsbrad", name = "Hillsbrad Foothills", skill = 3, region = "ek", maps = { 1424 } },
  { id = "redridge", name = "Redridge Mountains", skill = 3, region = "ek", maps = { 1433 } },
  { id = "stonetalon", name = "Stonetalon Mountains", skill = 3, region = "kalimdor", maps = { 1442 } },
  { id = "wetlands", name = "Wetlands", skill = 3, region = "ek", maps = { 1437 } },
  -- 130/225 (ffish:161). Riverglades: 126/225 in the guide of ffish:165.
  { id = "alterac", name = "Alterac Mountains", skill = 4, region = "ek", maps = { 1416 } },
  { id = "arathi", name = "Arathi Highlands", skill = 4, region = "ek", maps = { 1417 } },
  { id = "desolace", name = "Desolace", skill = 4, region = "kalimdor", maps = { 1443 } },
  { id = "dustwallow", name = "Dustwallow Marsh", skill = 4, region = "kalimdor", maps = { 1445 } },
  { id = "stranglethorn", name = "Stranglethorn Vale", skill = 4, region = "ek", maps = { 1434 } },
  { id = "swampofsorrows", name = "Swamp of Sorrows", skill = 4, region = "ek", maps = { 1435 } },
  { id = "thousandneedles", name = "Thousand Needles", skill = 4, region = "kalimdor", maps = { 1441 } },
  { id = "riverglades", name = "Riverglades", skill = 4, region = "ek", forever = true, maps = { 2548 } },
  -- 205/300 (ffish:162). Azshara's Bay of Storms and Feralas's Jademir Lake are 330/425 (ffish:163).
  { id = "azshara", name = "Azshara", skill = 5, region = "kalimdor", maps = { 1447 } },
  { id = "felwood", name = "Felwood", skill = 5, region = "kalimdor", maps = { 1448 } },
  { id = "feralas", name = "Feralas", skill = 5, region = "kalimdor", maps = { 1444 } },
  { id = "hinterlands", name = "The Hinterlands", skill = 5, region = "ek", maps = { 1425 } },
  { id = "moonglade", name = "Moonglade", skill = 5, region = "kalimdor", maps = { 1450 } },
  { id = "tanaris", name = "Tanaris", skill = 5, region = "kalimdor", maps = { 1446 } },
  { id = "ungoro", name = "Un'Goro Crater", skill = 5, region = "kalimdor", maps = { 1449 } },
  { id = "westernplaguelands", name = "Western Plaguelands", skill = 5, region = "ek", maps = { 1422 } },
  -- 330/425 (ffish:163). Mount Hyjal: 326/425 in the guide of ffish:165.
  { id = "burningsteppes", name = "Burning Steppes", skill = 6, region = "ek", maps = { 1428 } },
  { id = "deadwind", name = "Deadwind Pass", skill = 6, region = "ek", maps = { 1430 } },
  { id = "easternplaguelands", name = "Eastern Plaguelands", skill = 6, region = "ek", maps = { 1423 } },
  { id = "silithus", name = "Silithus", skill = 6, region = "kalimdor", maps = { 1451 } },
  { id = "winterspring", name = "Winterspring", skill = 6, region = "kalimdor", maps = { 1452 } },
  { id = "hyjal", name = "Mount Hyjal", skill = 6, region = "kalimdor", forever = true, maps = { 2482 } },
  -- No source gives a skill: ffish:218 for the Blasted Lands, whose water holds wreckage; docs/research/fishing-log-addon.md:376
  -- and ffish:135 for the other two
  { id = "blastedlands", name = "Blasted Lands", region = "ek", maps = { 1419 } },
  { id = "darkspear", name = "Darkspear Islands", region = "kalimdor", forever = true, maps = { 2524 } },
  { id = "shendralas", name = "Shen'dralas", region = "kalimdor", forever = true, maps = { 2652 } },
}

-- One row a fish, as ffish:180-203 and :111 have them: where the Classic lists have it, and where Wowhead's Forever samples add it
-- ("+WH-F", ffish:169). Nothing is here that its line does not state: "cities" and "17 coastal zones" name no zone. more = true:
-- its line says that there are other zones.
-- Dalaran and Krol'dok Stronghold have no map in the client's table, so no page (ffish:134, ffish:137). Badlands has none either:
-- one disputed line has a seasonal fish there (ffish:361), and nothing else says that it has water.
local FISH = {
  { id = 6291, line = 180, more = true, classic = { "elwynn", "dunmorogh", "tirisfal", "mulgore" },
    sampled = { "zephras", "durotar", "teldrassil", "darkshore" } },
  { id = 6303, line = 181, classic = { "durotar", "teldrassil" } },
  { id = 6289, line = 182, classic = { "stormwind", "orgrimmar", "thunderbluff", "darnassus" } },
  { id = 6361, line = 183, classic = { "barrens", "silverpine", "hillsbrad", "westfall", "wetlands", "darkshore", "ashenvale" } },
  { id = 6317, line = 184, classic = { "lochmodan" } },
  { id = 6308, line = 185, classic = { "duskwood", "redridge", "ashenvale", "stonetalon" } },
  { id = 21071, line = 186, pool = true, classic = { "silverpine", "hillsbrad", "lochmodan", "ashenvale", "stonetalon" } },
  { id = 251524, line = 111, pool = true, sampled = { "redridge" } }, -- new in Forever; its school: fishing-log-addon.md:379
  { id = 6522, line = 188, pool = true, classic = { "barrens" } },
  { id = 6362, line = 189, classic = { "swampofsorrows", "dustwallow" } },
  { id = 8365, line = 190, more = true, classic = { "arathi", "thousandneedles" },
    sampled = { "riverglades", "shendralas", "alterac", "stranglethorn", "westernplaguelands", "dustwallow", "desolace" } },
  { id = 21153, line = 191, pool = true, classic = { "alterac", "stranglethorn" } },
  { id = 4603, line = 192, classic = { "hinterlands", "swampofsorrows", "tanaris" } },
  { id = 13754, line = 193, classic = { "hinterlands", "feralas", "tanaris", "azshara" }, sampled = { "stranglethorn" } },
  { id = 13758, line = 194, classic = { "westernplaguelands", "felwood", "ungoro", "moonglade" },
    sampled = { "hyjal", "feralas", "hinterlands", "azshara", "easternplaguelands", "winterspring" } },
  { id = 13759, line = 195, classic = { "westernplaguelands", "easternplaguelands", "deadwind", "feralas", "felwood", "ungoro",
    "moonglade", "winterspring" } },
  { id = 13760, line = 196, classic = { "feralas", "moonglade", "winterspring", "westernplaguelands", "easternplaguelands" } },
  { id = 13889, line = 198, classic = { "easternplaguelands", "deadwind", "silithus", "winterspring" }, sampled = { "hyjal", "feralas" } },
  { id = 13888, line = 199, classic = { "azshara" } },
  { id = 13893, line = 199, classic = { "azshara" }, sampled = { "easternplaguelands" } },
  { id = 13890, line = 200, classic = { "easternplaguelands", "winterspring", "feralas" } },
  { id = 13422, line = 201, pool = true, classic = { "hinterlands", "stranglethorn", "feralas", "tanaris", "azshara" } },
  { id = 13757, line = 202, classic = { "easternplaguelands", "burningsteppes", "deadwind", "winterspring" } },
  { id = 6358, line = 203, pool = true, more = true, classic = { "barrens", "azshara" } },
  { id = 6359, line = 203, pool = true, more = true, classic = { "barrens", "azshara" } },
  -- The two in season half the year: the zones of the Forever database, as for every other fish here (ffish:169). ffish:361 also
  -- has another source for the Squid, which disagrees and is left out.
  { id = 13755, line = 361, seasonal = true, classic = { "azshara", "tanaris", "hinterlands", "feralas", "stranglethorn" } },
  { id = 13756, line = 362, seasonal = true, classic = { "azshara", "tanaris", "hinterlands", "feralas", "stranglethorn" } },
}

Pages.all, Pages.list, Pages.held, Pages.byID = {}, {}, {}, {}
local zones, byMap = {}, {}
local settled = {} -- the fish whose zones the research has in full
for _, page in ipairs(ZONES) do
  page.band = Pages.TUNABLE.bandOfSkill[page.skill] or Pages.TUNABLE.bandWithoutSkill
  page.required, page.also, page.info = {}, {}, {}
  zones[page.id] = page
  if page.held then
    Pages.held[#Pages.held + 1] = page
  else
    Pages.all[#Pages.all + 1] = page
    if page.band == "starter" then Pages.list[#Pages.list + 1] = page end
    Pages.byID[page.id] = page
    for _, map in ipairs(page.maps) do byMap[map] = page end
  end
end

-- A page asks for the fish that the Classic lists give its zone. [T] The samples' fish are extras, except where a page would ask
-- for nothing without them. It never asks for one that is away for half the year (gdd.md:480).
for _, fish in ipairs(FISH) do
  settled[fish.id] = not fish.more
  for _, tag in ipairs({ "classic", "sampled" }) do
    local info = { tag = tag, pool = fish.pool, src = "docs/research/forever-fishing.md:" .. fish.line }
    for _, id in ipairs(fish[tag] or {}) do
      local page = zones[id]
      local list = tag == "classic" and not fish.seasonal and page.required or page.also
      list[#list + 1] = fish.id
      page.info[fish.id] = info
    end
  end
end
for _, page in ipairs(ZONES) do
  if #page.required == 0 then page.required, page.also = page.also, page.required end
end

function Pages.of(uiMapID) return byMap[uiMapID] end

local function has(list, id)
  for _, v in ipairs(list) do
    if v == id then return true end
  end
  return false
end

function Pages.isHome(uiMapID, speciesID)
  local page = byMap[uiMapID]
  if not page or #page.required + #page.also == 0 then return Pages.TUNABLE.homeWithoutPage end
  if has(page.required, speciesID) or has(page.also, speciesID) then return true end
  return page.band ~= "starter" and not settled[speciesID] and Pages.TUNABLE.homeWhereUnsettled
end

local REGION = { ek = true, kalimdor = true, none = true }
local TAG = { classic = true, sampled = true }

-- Check(ns.Catalog, ns.Species) -> list of problems, empty when the pages are sound. It reads those that wait as well.
function Pages.Check(catalog, species)
  local problems, pageOfID, pageOfMap = {}, {}, {}
  local function checkFish(bad, page, id, asked)
    local item, info = catalog.byID[id], page.info[id]
    local row, bloated, known = species.of(id)
    if not item or item.kind ~= "fish" then bad("%s is no fish of the catalogue", id) end
    if bloated or not known then bad("%s has no species of its own", id) end
    if asked and row.seasonal then bad("%s is away for half the year", id) end
    if not info then return bad("%s has no source", id) end
    if not TAG[info.tag] then bad("%s has the tag %s", id, info.tag) end
    if not tostring(info.src):find("^docs/research/[%w%-]+%.md:%d+$") then bad("%s has no line of the research", id) end
  end
  local function checkPage(page)
    local function bad(fmt, ...)
      local words = { ... }
      for i = 1, select("#", ...) do words[i] = tostring(words[i]) end
      problems[#problems + 1] = "page " .. tostring(page.id) .. ": " .. fmt:format(unpack(words))
    end
    if pageOfID[page.id] then bad("a second one of this ID") end
    pageOfID[page.id] = page
    if type(page.name) ~= "string" or page.name == "" then bad("no name") end
    if #page.maps == 0 then bad("no map") end
    for _, map in ipairs(page.maps) do
      if pageOfMap[map] then bad("map %s is on page %s too", map, pageOfMap[map].id) end
      pageOfMap[map] = page
    end
    if not REGION[page.region] then bad("region %s", page.region) end
    local band = Pages.TUNABLE.bandOfSkill[page.skill]
    if page.skill and not band then bad("skill %s", page.skill) end
    if page.band ~= (band or Pages.TUNABLE.bandWithoutSkill) then bad("band %s with skill %s", page.band, page.skill) end
    local listed = {}
    for _, list in ipairs({ "required", "also" }) do
      for _, id in ipairs(page[list]) do
        if listed[id] then bad("%s is there twice", id) end
        listed[id] = true
        checkFish(bad, page, id, list == "required")
      end
    end
  end
  for _, pages in ipairs({ Pages.all, Pages.held }) do
    for _, page in ipairs(pages) do checkPage(page) end
  end
  return problems
end
