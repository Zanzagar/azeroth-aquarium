-- Data/Species.lua and Data/Pages.lua: what the sim must know about a fish and about a starter zone.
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

  T.it("knows nothing in the catalogue that is no fish", function()
    for _, item in ipairs(catalogue(false)) do
      local _, bloated, known = Species.of(item.id)
      T.eq(known, false, item.kind .. " " .. item.id)
      T.eq(bloated, false, item.kind .. " " .. item.id .. " is bloated")
    end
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
-- IDs (table UiMap, build 1.60.1.71139). Felwood is one of its maps without a page.
local FELWOOD = 1448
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
    T.eq(ns.Pages.of(FELWOOD), nil)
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

  T.it("is true for every fish where the map has no page, or is not known", function()
    T.eq(ns.Pages.isHome(FELWOOD, 13758), true)
    T.eq(ns.Pages.isHome(FELWOOD, SMALLFISH), true)
    T.eq(ns.Pages.isHome(nil, SMALLFISH), true)
  end)
end)

T.describe("the numbers and rules no document gives", function()
  T.it("are marked as provisional", function()
    T.eq(Species.TUNABLE.provisional, true, "Species")
    T.eq(ns.Pages.TUNABLE.provisional, true, "Pages")
  end)
end)
