-- Data/Quests.lua, Data/Encounters.lua and Data/Factions.lua: the IDs behind quests, dungeon clears and home cities
-- (docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01; the rules are docs/design/gdd.md:244 and :557-561).
-- Evidence tier: stub-verified. The tables are held against the documents' own lines; nothing here is client-verified.
local T = ...

local ns = {}
for _, file in ipairs({ "Core/Util.lua", "Data/Constants.lua", "Data/Pages.lua", "Data/Catalog.lua", "Data/Decor.lua",
  "Data/Visitors.lua", "Data/Quests.lua", "Data/Encounters.lua", "Data/Factions.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end

local DOCS = {}
-- What a source names: a line of a document of ours, or nil and how many lines it names in a table of the client. Anything else
-- is no source. This file cannot open the client's tables: they are no part of the repository.
local function cited(src, clientTable)
  local path, number = tostring(src):match("^(docs/[%w%-/]+%.md):(%d+)$")
  if path then
    if not DOCS[path] then
      DOCS[path] = {}
      for text in io.lines(path) do table.insert(DOCS[path], text) end
    end
    return assert(DOCS[path][tonumber(number)], src .. " is past the end")
  end
  local lines = tostring(src):match("^https://wago%.tools/db2/" .. (clientTable or "none") .. "/csv%?build=1%.60%.1%.71139, lines? ([%d, ]+)$")
  assert(lines, "no source: " .. tostring(src))
  return nil, select(2, lines:gsub("%d+", ""))
end

-- Whether a text names this very number, and not a longer one that holds it.
local function names(text, number) return (" " .. text .. " "):find("%D" .. number .. "%D") ~= nil end

-- The rows by map, without the function that is there too.
local function byMap()
  local rows = {}
  for map, row in pairs(ns.Encounters) do
    if type(map) == "number" then rows[map] = row end
  end
  return rows
end

T.describe("A boss with several encounter IDs", function()
  T.it("has one key, the lowest of them, whichever fires", function()
    for _, id in ipairs({ 2910, 2767, 2891 }) do T.eq(ns.Encounters.key(id), 2767, "Aku'mai by " .. id) end
  end)

  T.it("is any boss of Blackfathom, Gnomeregan or Sunken Temple, and each counts for itself", function()
    -- docs/design/depths-and-shores.md:192, and the names of the client's own table for the bosses that line leaves out.
    local bosses = {
      { 2697, 2761, 2916 }, { 2699, 2762, 2915 }, { 2704, 2763, 2914 }, { 2710, 2764, 2913 }, { 2765, 2912 }, { 2766, 2825, 2911 },
      { 2768, 2925 }, { 2769, 2928 }, { 2770, 2927 }, { 2771, 2899 }, { 2772, 2940 },
      { 2814, 2952, 3582 }, { 492, 2956, 3583 }, { 493, 2959, 3584 }, { 491, 3585 }, { 490, 3586 }, { 487, 3587 }, { 486, 3588 },
      { 488, 3589 },
    }
    for _, ids in ipairs(bosses) do
      for _, id in ipairs(ids) do T.eq(ns.Encounters.key(id), ids[1], "encounter " .. id) end
    end
  end)

  T.it("leaves the ID of any other encounter as it is", function()
    for _, id in ipairs({ 592, 3479, 2694, 2955, 990001 }) do T.eq(ns.Encounters.key(id), id) end
  end)
end)

T.describe("The last fight of a dungeon", function()
  T.it("is known for five maps and for no other", function()
    local finals = {}
    for map, row in pairs(byMap()) do finals[map] = row.final end
    T.deepEq(finals, { [48] = { 2910, 2767, 2891 }, [2970] = { 3479 }, [43] = { 592 }, [2974] = { 3334 }, [3039] = { 3451 } })
  end)
end)

T.describe("A dungeon's relic", function()
  -- docs/design/gdd.md:244 (K65): a theme, 2 pieces and a visitor.
  T.it("comes with every last fight and with nothing else, and has a theme, two pieces and a visitor", function()
    local themes = {}
    for map, row in pairs(byMap()) do
      T.eq(row.relic ~= nil, row.final ~= nil, "map " .. map)
      if row.relic then
        T.eq(#row.relic.pieces, 2, "map " .. map)
        T.eq(type(row.relic.visitor), "table", "map " .. map)
        themes[map] = row.relic.theme
      end
    end
    T.deepEq(themes, { [48] = "blackfathom", [2970] = "drownedCity", [43] = "wailingCaverns", [2974] = "blackmawHold", [3039] = "kroldok" })
  end)

  T.it("has nothing with an ID but Blackfathom's statue, and is held as long as it has nothing", function()
    for map, row in pairs(byMap()) do
      local relic, known = row.relic, {}
      if relic then
        for _, part in ipairs({ relic.pieces[1], relic.pieces[2], relic.visitor }) do
          T.eq(part.id == nil, part.held == true, "map " .. map .. ": either an ID or held")
          known[#known + 1] = part.id
        end
        T.deepEq(known, map == 48 and { 201452 } or {}, "map " .. map)
        T.eq(relic.held == true, #known == 0, "map " .. map)
      end
    end
  end)

  T.it("agrees with the relic sets of the decor, and the naga's relic can be had", function()
    local themes = {}
    for _, row in pairs(byMap()) do
      if row.relic then themes[row.relic.theme] = row.relic end
    end
    for _, set in ipairs(ns.DecorData.sets) do
      T.eq(themes[set.id] ~= nil, set.source == "relic", set.id)
      for i, piece in ipairs(set.source == "relic" and set.pieces or {}) do
        T.eq(themes[set.id].pieces[i].id, piece.id, set.id .. " piece " .. i)
      end
    end
    for theme in pairs(themes) do T.eq(ns.Pages.byID[theme], nil, theme .. " is a zone's theme too") end
    for _, visitor in ipairs(ns.VisitorsData.rows) do
      local relic = visitor.unlock.relic
      T.truthy(relic == nil or themes[relic], visitor.id .. " waits for a relic that no dungeon gives")
    end
  end)
end)

T.describe("A quest", function()
  -- docs/design/gdd.md:557 and :559.
  T.it("brings what the design says: two relics, three plaques and the Feat of Strength for the Extravaganza", function()
    local brings = {}
    for id, quest in pairs(ns.Quests) do
      brings[id] = quest.kind .. ": " .. (quest.feat or quest.relic and quest.relic.set or table.concat(quest.plaques, ", "))
    end
    T.deepEq(brings, {
      [6607] = "relic: anglersTackle", [99143] = "relic: coinFountain",
      [97065] = "plaque: quest:97065", [97066] = "plaque: quest:97066", [97067] = "plaque: quest:97067",
      [8193] = "feat: FS1",
    })
  end)
end)

T.describe("A home city", function()
  -- The eight home factions of Classic. The Skyborne's two are in the client too, and no document says that one is a home city.
  T.it("is one of eight, and each has a decor set and a trim to come", function()
    local cities, held = {}, {}
    for id, faction in pairs(ns.Factions) do
      if faction.held then
        held[#held + 1] = id
        T.eq(faction.city or faction.decor or faction.trim, nil, "faction " .. id)
      else
        cities[id] = faction.city
        for _, part in ipairs({ "decor", "trim" }) do
          T.eq(faction[part].held, true, "faction " .. id)
          T.eq(faction[part].id, nil, "faction " .. id)
        end
      end
    end
    T.deepEq(cities, { [47] = "ironforge", [54] = "gnomeregan", [68] = "undercity", [69] = "darnassus", [72] = "stormwind",
      [76] = "orgrimmar", [81] = "thunderBluff", [530] = "darkspear" })
    table.sort(held)
    T.deepEq(held, { 2778, 2779 })
  end)
end)

T.describe("The source of an ID", function()
  local lines = {} -- the lines of the client's tables that somebody cites
  local function check(ids, src, clientTable)
    local text, count = cited(src, clientTable)
    if text then
      for _, id in ipairs(ids) do T.truthy(names(text, id), src .. " does not name " .. id) end
      return
    end
    T.eq(count, #ids, src)
    for line in src:match(", lines? (.+)$"):gmatch("%d+") do
      T.eq(lines[clientTable .. line], nil, src .. " is cited twice")
      lines[clientTable .. line] = true
    end
  end
  -- A part without an ID names the line of the design that asks for it.
  local function checkPart(part)
    if part.id then return check({ part.id }, part.src) end
    local text = cited(part.src)
    T.truthy(text:find("K65", 1, true) or text:find("TBD", 1, true), part.src .. " asks for nothing")
  end

  T.it("names each encounter of a set, and no encounter is in two sets", function()
    local sets = {}
    local function add(ids, src)
      check(ids, src, "DungeonEncounter")
      for _, id in ipairs(ids) do
        T.eq(sets[id], nil, "encounter " .. id .. " is there twice")
        sets[id] = ids
      end
    end
    for _, row in pairs(byMap()) do
      if row.final then add(row.final, row.src) end
      for _, ids in ipairs(row.others or {}) do add(ids, ids.src) end
      cited(row.src)
      if row.relic then
        checkPart(row.relic.pieces[1])
        checkPart(row.relic.pieces[2])
        checkPart(row.relic.visitor)
      end
    end
  end)

  T.it("names the quest, and the faction", function()
    for id, quest in pairs(ns.Quests) do
      check({ id }, quest.src)
      T.eq(quest.held == true, quest.relic ~= nil, "quest " .. id)
      for _, piece in ipairs(quest.relic and quest.relic.pieces or {}) do
        T.eq(piece.held, true, "quest " .. id)
        checkPart(piece)
      end
    end
    for id, faction in pairs(ns.Factions) do
      check({ id }, faction.src, "Faction")
      if not faction.held then
        checkPart(faction.decor)
        checkPart(faction.trim)
      end
    end
  end)
end)
