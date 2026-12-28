-- Data/Dishes.lua: which cooked items are fish dishes, held against docs/research/cooked-fish.md and the lists of what is caught.
-- Implements docs/design/owner-forks.md#decided-food-pantry-2026-12-01: "Cooking a real dish is only observed, never consumed,
-- and grants a free serving".
-- Evidence tier: stub-verified. Nobody has cooked one of these in the client while the addon looked on.
local T = ...

-- The modules in the TOC's order, Sim before Data.
local ns = {}
for _, file in ipairs({ "Sim/Rolls.lua", "Data/Constants.lua", "Data/Catalog.lua", "Data/Species.lua", "Data/Dishes.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end

-- The rows of the research, by line: "| dish | name | fish | ...". No other table there begins with two IDs around a name.
local cited, many = {}, 0
do
  local number = 0
  for line in io.lines("docs/research/cooked-fish.md") do
    number = number + 1
    local dish, fish = line:match("^| (%d+) | [^|]+ | (%d+) |")
    if dish then
      cited["docs/research/cooked-fish.md:" .. number] = { dish = tonumber(dish), fish = tonumber(fish) }
      many = many + 1
    end
  end
end

T.describe("The fish dishes", function()
  T.it("say which fish each is made from, one new in Forever too", function()
    for _, case in ipairs({
      { 251525, 251524 }, -- docs/research/forever-fishing.md:111: Whimsyfin "Cooks into Savory Whimsyfin Delight (251525"
      { 286152, 13890 }, -- forever-fishing.md:122 and :200: Plated Armorfish, cooked and raw
      { 4593, 6308 }, -- fishing-log-addon.md:385 and forever-fishing.md:185: Bristle Whisker Catfish
      { 13930, 13758 }, -- fishing-log-addon.md:385 and forever-fishing.md:194: Filet of Redgill
      { 8957, 8959 }, -- fishing-log-addon.md:385 and forever-fishing.md:204: Spinefin Halibut
    }) do
      T.eq((ns.Dishes[case[1]] or {}).fish, case[2], "dish " .. case[1])
    end
  end)

  -- AGENTS.md, "No invented IDs".
  T.it("are the 28 of the research, each once and citing its own row there", function()
    local count = 0
    for id, row in pairs(ns.Dishes) do
      count = count + 1
      T.deepEq(cited[row.src], { dish = id, fish = row.fish }, "dish " .. id .. " at " .. tostring(row.src))
    end
    T.eq(count, 28, "dishes in the list")
    T.eq(many, 28, "rows in the research")
  end)

  T.it("are each made from a raw fish that the tank knows", function()
    local raw = {}
    for _, row in ipairs(ns.Species.list) do raw[row.id] = true end
    for id, row in pairs(ns.Dishes) do T.truthy(raw[row.fish], "dish " .. id .. " from " .. tostring(row.fish)) end
  end)

  -- The catalogue holds everything known to be caught. Data/Finds.lua and Data/Species.lua have no ID that it lacks.
  T.it("are nothing that is caught: no raw fish, find, coin or trophy", function()
    for _, item in ipairs(ns.Catalog.items) do T.eq(ns.Dishes[item.id], nil, item.kind .. " " .. item.id) end
  end)
end)
