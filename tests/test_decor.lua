-- Sim/Decor.lua and Data/Decor.lua: the pieces, the Comfort budget and the sets
-- (docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01; the rules are K36, docs/design/gdd.md:215, and :514-523).
-- Evidence tier: stub-verified. Pure arithmetic held against the document; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local function load()
  local ns = {}
  for _, file in ipairs({ "Core/Util.lua", "Sim/Aquarium.lua", "Sim/Talents.lua", "Sim/Chamber.lua", "Sim/Decor.lua",
    "Data/Constants.lua", "Data/Catalog.lua", "Data/Talents.lua", "Data/Chambers.lua", "Data/Pages.lua", "Data/Decor.lua" }) do
    assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
  end
  return ns
end
local ns = load()
local Aquarium, Chamber, Decor = ns.Aquarium, ns.Chamber, ns.Decor

-- What a build gives once rung 6 ships Comfort and sets.
local function talents(ranks) return ns.Talents.effects(ranks, 6) end

local DOCS = {}
-- A line of a document, and "" past its end.
local function line(src)
  local path, number = src:match("^(docs/%l+/[%w-]+%.md):(%d+)$")
  assert(path, "no line of a document: " .. src)
  if not DOCS[path] then
    DOCS[path] = {}
    for text in io.lines(path) do table.insert(DOCS[path], text) end
  end
  return DOCS[path][tonumber(number)] or ""
end

-- Whether the line of the research names this very number, and not a longer one that holds it.
local function names(src, number)
  assert(src:find("^docs/research/"), "no line of the research: " .. src)
  return (" " .. line(src) .. " "):find("%D" .. number .. "%D") ~= nil
end

T.describe("The list of decor", function()
  -- gdd.md:518-523, with each set's source. "held": gdd.md:514 gives Blackfathom two pieces, and no document the second one's ID.
  T.it("has the six sets and their pieces", function()
    local sets = {}
    for i, set in ipairs(ns.DecorData.sets) do
      local ids = {}
      for j, piece in ipairs(set.pieces) do
        ids[j] = piece.held and "held" or tostring(piece.id)
        T.eq(piece.set, set.id)
        T.eq(piece.source, set.source, set.id)
        T.eq(piece.display, false, set.id)
        T.eq(piece.rung, set.rung, set.id)
      end
      sets[i] = ("%s, %s, rung %d: %s"):format(set.id, set.source, set.rung, table.concat(ids, " "))
    end
    T.deepEq(sets, {
      "westfall, postcard, rung 7: 190677 199713 200891",
      "bootyBay, stall, rung 2: 189093 189092 189091",
      "azshara, postcard, rung 7: 201331",
      "darkshore, postcard, rung 7: 201568 191096",
      "stranglethorn, plaque, rung 7: 190304",
      "blackfathom, relic, rung 7: 201452 held",
    })
  end)

  -- gdd.md:474-475: what fished junk, treasure and coins turn into. feats.md:292 and :299: two stages of the Heritage Reef. The
  -- stall's: owner-forks.md, V12.
  T.it("has the pieces outside of a set, by source", function()
    local bySource = {}
    for _, piece in ipairs(ns.DecorData.rows) do
      if not piece.set and piece.source ~= "page" then -- those have a test of their own
        local ids = bySource[piece.source] or {}
        bySource[piece.source], ids[#ids + 1] = ids, piece.id
        T.eq(piece.rung, 2, piece.id)
        T.eq(piece.display, piece.source == "Feats", piece.id)
      end
    end
    T.deepEq(bySource, {
      finds = { 190400, 196976, 196982, 200829, 196998, 196999, "icon:6455", "icon:6352", "icon:6307" },
      coins = { 200137, 200136, 200135 },
      Feats = { 201354, 201355 },
      stall = { 201490, 200952, 219372, 195179, 201292, 200819, 200822, 194204, 189085, 189086 },
    })
  end)

  T.it("has each piece once, under the ID that its source names", function()
    local seen, count = {}, 0
    for _, piece in ipairs(ns.DecorData.rows) do
      if piece.held then
        T.eq(piece.id, nil, "an ID that nobody knows")
      else
        T.eq(seen[piece.id], nil, piece.id)
        T.eq(ns.DecorData.byID[piece.id], piece)
        seen[piece.id], count = true, count + 1
        local item = tostring(piece.id):match("^icon:(%d+)$")
        if piece.source ~= "page" then
          T.eq(piece.kind, item and "icon" or "model", piece.id)
          T.truthy(names(piece.src, item or piece.id), piece.src .. " does not name " .. piece.id)
        end
      end
    end
    T.eq(count, 11 + 9 + 3 + 2 + 10 + 47)
    for id in pairs(ns.DecorData.byID) do T.truthy(seen[id], id) end
  end)

  -- docs/design/consolidation.md, D3: "one source per decor piece". So a loose piece of the stall is one that no plan keeps for
  -- another place. The two files here are pitches, which the decided plans replaced.
  T.it("sells at the stall what no design document names, but for five pieces of two old pitches", function()
    local new, found = {}, {}
    for _, piece in ipairs(ns.DecorData.rows) do
      if piece.source == "stall" and not piece.set then new[piece.id] = true end
    end
    local list, files = assert(io.popen("find docs/design -name '*.md'")), 0
    for path in list:lines() do
      local file, seen = path:match("^docs/design/(.+)$"), {}
      local handle = assert(io.open(path))
      local text = handle:read("*a"):gsub("\226\128\147", "-") -- an en dash
      handle:close()
      files = files + 1
      for number in text:gmatch("%d+") do
        if new[tonumber(number)] then seen[tonumber(number)] = true end
      end
      for first, last in text:gmatch("(%d%d%d%d%d%d+)%-(%d%d%d%d%d%d+)") do -- such as the lanterns 199855-199858
        for id in pairs(new) do
          if id >= tonumber(first) and id <= tonumber(last) then seen[id] = true end
        end
      end
      if file ~= "living-barrel.md" and next(seen) then found[file] = seen end -- that is the contract, which may name them
    end
    list:close()
    T.truthy(files > 30, "only " .. files .. " documents")
    T.deepEq(found, {
      ["feats/collector.md"] = { [201490] = true, [200822] = true, [189085] = true },
      ["pitches/collectors-atlas.md"] = { [200952] = true, [200819] = true },
    })
  end)

  -- gdd.md:514: "with decor icons as the fallback".
  T.it("has an icon for each piece to fall back to, the held one's too", function()
    for _, piece in ipairs(ns.DecorData.rows) do
      local item = piece.iconSrc:match("^AzerothAquarium/Data/Catalog%.lua, item (%d+)$")
      if item then
        T.eq(piece.icon, ns.Catalog.byID[tonumber(item)].icon, piece.iconSrc)
        T.truthy(type(piece.icon) == "number" and piece.icon > 0 and piece.icon % 1 == 0, piece.iconSrc .. " has no icon")
      else
        T.truthy(names(piece.iconSrc, piece.icon), piece.iconSrc .. " does not name " .. piece.icon)
      end
      if piece.source == "finds" and piece.kind == "icon" then T.eq("icon:" .. item, piece.id, "its own item's icon") end
    end
  end)

  -- K36 has the sizes, K54 the prices: "50-5,000 Glimmer a piece" (gdd.md:233). Which piece has which is [T].
  T.it("has a size for each piece, and a price for each but the display decor", function()
    local prices = {}
    for _, piece in ipairs(ns.DecorData.rows) do
      if not piece.held then
        T.truthy(ns.K.K36.pieceCost[piece.size], piece.id)
        if piece.display then
          T.eq(piece.price, nil, piece.id)
        else
          T.truthy(piece.price >= 50 and piece.price <= 5000 and piece.price % 1 == 0, piece.id)
          T.eq(piece.price, prices[piece.size] or piece.price, "one price a size")
          prices[piece.size] = piece.price
        end
      end
    end
    T.truthy(prices.small < prices.medium and prices.medium < prices.large and prices.large < prices.centrepiece, "dearer by size")
  end)
end)

-- gdd.md:191 (K12): a page's second star pays "the page's own decor piece, never a piece of a set".
T.describe("The piece of a page", function()
  T.it("is there for each of the 47 pages, a small flat one that the page alone gives", function()
    local pieces, n = {}, 0
    for _, piece in ipairs(ns.DecorData.rows) do
      if piece.source == "page" then
        pieces[piece.id], n = piece, n + 1
        T.deepEq({ piece.kind, piece.size, piece.set, piece.rung, piece.display }, { "icon", "small", nil, 2, false }, piece.id)
        T.truthy(line(piece.src):find("the page's own decor piece", 1, true), piece.src)
      end
    end
    T.eq(n, 47)
    for _, page in ipairs(ns.Pages.all) do
      local id = ns.DecorData.pagePiece(page.id)
      T.eq(id, "page:" .. page.id)
      T.truthy(pieces[id], id)
      pieces[id] = nil
    end
    T.eq(next(pieces), nil)
  end)

  T.it("is none for a page that there is not", function()
    T.eq(ns.DecorData.pagePiece("badlands"), nil)
    T.eq(ns.DecorData.pagePiece(nil), nil)
  end)

  -- The icons of Data/Catalog.lua: a Brilliant Smallfish, a Longjaw Mud Snapper, a Bristle Whisker Catfish and a Glossy Mightfish.
  -- No list has a fish of the last two pages, so theirs is INV_Misc_Fish_02 (wow-assets.md:140).
  T.it("shows the first fish that its page lists, and a common one where the page lists none", function()
    for id, icon in pairs({ elwynn = 133894, thunderbluff = 133918, redridge = 133916, azshara = 134301, darkspear = 133888,
      blastedlands = 133888 }) do
      T.eq(ns.DecorData.byID["page:" .. id].icon, icon, id)
    end
  end)
end)

T.describe("The Comfort budget", function()
  local function budgets(build, valet)
    local list = {}
    for tier = 0, 5 do list[#list + 1] = Decor.budget(tier, build, valet) end
    return table.concat(list, " ")
  end

  -- gdd.md:215: "10 / 16 / 22 / 28 / 34 points per chamber level". [T] The deed alone, tier 0, has the first value.
  T.it("is what the chamber's tier gives, and the first tier's with the deed alone", function()
    T.eq(budgets(), "10 10 16 22 28 34")
    T.eq(budgets({}), "10 10 16 22 28 34")
  end)

  -- keepers-path.md:205: "+1 Comfort per chamber level a rank (3)". The deed alone is no level.
  T.it("gains a point for each tier with each rank of Comfort Craft", function()
    T.eq(budgets(talents({ comfortCraft = 1 })), "10 11 18 25 32 39")
    T.eq(budgets(talents({ comfortCraft = 3 })), "10 13 22 31 40 49")
  end)

  -- gdd.md:238: "+5 Comfort per chamber".
  T.it("gains 5 points in every chamber from the makrura valet", function()
    T.eq(budgets(nil, true), "15 15 21 27 33 39")
    T.eq(budgets(talents({ comfortCraft = 3 }), true), "15 18 27 36 45 54")
  end)
end)

-- Pieces as they stand in a chamber, one for each id given.
local function placed(...)
  local list = {}
  for i, id in ipairs({ ... }) do list[i] = { id = id, x = 100 * i, y = 200, layer = 1 } end
  return list
end

-- One piece of each size, for K36's 1, 2, 4 and 8 points (gdd.md:215), and one of display decor, which is medium.
local BARREL, RACK, ROWBOAT, CARCASS, CORAL_TREE = 199713, 189091, 190677, 201568, 201355

T.describe("What stands in a chamber", function()
  local function uses(list, points, count)
    local gotPoints, gotCount = Decor.used(list)
    T.eq(gotPoints, points)
    T.eq(gotCount, count)
  end

  -- No repair sees to a later rung's chamber, so its list may have a gap or something that is no piece.
  T.it("counts in a list with gaps as well, and takes only pieces for pieces", function()
    local gap = { [3] = { id = 201331, x = 1, y = 2, layer = 0 }, [4] = "damaged", [5] = { x = 1 }, note = { id = 190304 } } -- a whole set
    uses(gap, ns.K.K36.pieceCost[ns.DecorData.byID[201331].size], 1)
    T.deepEq(Decor.sets(gap), { "azshara" })
  end)

  T.it("uses 1, 2, 4 or 8 points a piece, by its size", function()
    uses(placed(BARREL), 1, 1)
    uses(placed(RACK), 2, 1)
    uses(placed(ROWBOAT), 4, 1)
    uses(placed(CARCASS), 8, 1)
    uses(placed(BARREL, CARCASS, BARREL, "icon:6455"), 11, 4)
    uses(placed("page:elwynn", "page:hyjal"), 2, 2) -- no decor of the Feats
  end)

  T.it("uses nothing while it is empty, as Living Barrel saves a chamber", function()
    uses({}, 0, 0)
    uses(Aquarium.new().chambers.brook.decor, 0, 0)
  end)

  -- gdd.md:215: "Display decor costs no Comfort [...] though each piece is still one actor in K34".
  T.it("counts display decor among the pieces and not in the points", function()
    uses(placed(CORAL_TREE), 0, 1)
    uses(placed(CORAL_TREE, BARREL, CORAL_TREE), 1, 3)
  end)

  T.it("counts a later rung's piece in the same way, whose size nobody knows here", function() uses(placed(990001, RACK), 2, 2) end)
end)

local STARFISH, SERPENT, LANTERN, STATUE = 201331, 190304, 191096, 201452
local WESTFALL = { 190677, 199713, 200891 }

T.describe("A set", function()
  local function complete(list, ids) T.eq(table.concat(Decor.sets(list), " "), ids) end

  -- gdd.md:215: "A set is complete when all of its pieces are placed, whatever its size".
  T.it("is complete with all of its pieces, be it one, two or three", function()
    complete(placed(STARFISH), "azshara")
    complete(placed(LANTERN, CARCASS), "darkshore")
    complete(placed(unpack(WESTFALL)), "westfall")
    complete(placed(200891, 990001, 190677, CORAL_TREE, 199713), "westfall") -- in any order, among others
  end)

  T.it("is not complete while one is missing, however often the others stand there", function()
    complete(placed(), "")
    complete(nil, "")
    complete(placed(189093, 189092), "")
    complete(placed(189093, 189092, 189093), "")
    complete(placed(LANTERN), "")
  end)

  T.it("counts once, however many of each piece stand there", function()
    complete(placed(STARFISH, STARFISH), "azshara")
    complete(placed(SERPENT, STARFISH, 189091, 189092, 189093), "bootyBay azshara stranglethorn")
  end)

  -- Its second piece has no known ID, so what a save may hold in that place makes no difference.
  T.it("of Blackfathom is never complete", function()
    complete(placed(STATUE), "")
    complete(placed(STATUE, STATUE, 990001, "held"), "")
  end)
end)

-- tests/testlib.lua: the check that the shares below go by.
T.describe("T.near", function()
  -- A tolerance below zero has room for nothing: a slip of the test's own, which passed wherever the numbers were equal.
  T.it("takes no tolerance but a number from 0", function()
    for _, eps in ipairs({ -1e-9, -1, 0 / 0, "0.1" }) do
      T.raises(function() T.near(1, 1, eps) end, "tolerance", tostring(eps))
    end
    T.near(1, 1, 0)
    T.near(1, 1.5, 0.5)
    T.raises(function() T.near(1, 1.5, 0) end, "expected 1.5")
  end)
end)

-- What a chamber gets from its decor. mood: the least mood, production: what is added to it.
local function gives(list, ctx, mood, production)
  local got = Decor.effects(list, ctx)
  T.eq(got.moodFloor, mood, "mood")
  T.near(got.production, production)
end

T.describe("The mood floor", function()
  -- gdd.md:215: ">= 80 % used raises the mood floor by 10 %".
  T.it("rises at 80 % of the budget and not before", function()
    gives(placed(CARCASS), { tier = 1 }, 0.1, 0) -- 8 of 10
    gives(placed(ROWBOAT, RACK, BARREL), { tier = 1 }, 0, 0) -- 7
    gives(placed(CARCASS, ROWBOAT), { tier = 2 }, 0, 0) -- 12 of 16 are 75 %
    gives(placed(CARCASS, ROWBOAT, BARREL), { tier = 2 }, 0.1, 0) -- 13
    gives(placed(CARCASS), { tier = 0 }, 0.1, 0)
    gives(nil, { tier = 0 }, 0, 0)
  end)

  T.it("is at 80 % of what talents and the valet make of the budget", function()
    local craft = talents({ comfortCraft = 3 })
    gives(placed(CARCASS, RACK), { tier = 1, talents = craft }, 0, 0) -- 10 of 13 are 77 %
    gives(placed(CARCASS, RACK, BARREL), { tier = 1, talents = craft }, 0.1, 0)
    gives(placed(CARCASS, RACK, BARREL), { tier = 1, valet = true }, 0, 0) -- 11 of 15 are 73 %
    gives(placed(CARCASS, RACK, RACK), { tier = 1, valet = true }, 0.1, 0) -- 12 of 15
  end)

  -- Every budget there can be, against whole numbers: no rounding moves the line.
  T.it("needs just that many points in every budget", function()
    for tier = 1, 5 do
      for rank = 0, 3 do
        for _, valet in ipairs({ false, true }) do
          local ctx = { tier = tier, talents = talents({ comfortCraft = rank }), valet = valet }
          local list, budget = {}, 4 + 6 * tier + rank * tier + (valet and 5 or 0) -- 10, 16 ... 34, from the document
          while 5 * #list < 4 * budget do
            gives(list, ctx, 0, 0)
            list[#list + 1] = { id = BARREL, x = 0, y = 0, layer = 0 }
          end
          gives(list, ctx, 0.1, 0)
        end
      end
    end
  end)
end)

T.describe("A complete set", function()
  local ONE, TWO = placed(STARFISH), placed(STARFISH, SERPENT)

  -- gdd.md:215: "+5 % production in that chamber", for each set (our reading of it).
  T.it("adds 5 % to what its chamber makes, each", function()
    gives(ONE, { tier = 3 }, 0, 0.05)
    gives(TWO, { tier = 3 }, 0, 0.10)
    gives(placed(LANTERN, STATUE), { tier = 3 }, 0, 0)
  end)

  -- keepers-path.md:207: "Grand Design: set bonus +1 % a rank (2)". gdd.md:238, the valet: "set bonuses +5 %".
  T.it("adds a point more with each rank of Grand Design, and five with the valet", function()
    gives(ONE, { tier = 3, talents = talents({ grandDesign = 1 }) }, 0, 0.06)
    gives(TWO, { tier = 3, talents = talents({ grandDesign = 2 }) }, 0, 0.14)
    gives(ONE, { tier = 3, valet = true }, 0, 0.10)
    gives(TWO, { tier = 3, valet = true, talents = talents({ grandDesign = 2 }) }, 0, 0.24)
    gives({}, { tier = 3, valet = true, talents = talents({ grandDesign = 2, masterAquascaper = 1 }) }, 0, 0)
  end)

  -- keepers-path.md:208: "+3 % per complete set, to 15 %".
  T.it("adds 3 % more with Master Aquascaper, up to 15 % for all of them", function()
    local master = { tier = 5, talents = talents({ masterAquascaper = 1 }) }
    gives(ONE, master, 0, 0.08)
    gives(TWO, { tier = 3, valet = true, talents = talents({ grandDesign = 2, masterAquascaper = 1, comfortCraft = 3 }) }, 0, 0.30)
    local other = load() -- with a sixth and a seventh set, since only five can be complete today
    for i = 1, 2 do table.insert(other.DecorData.sets, { id = "test" .. i, pieces = { { id = 990000 + i } } }) end
    local list = placed(STARFISH, SERPENT, LANTERN, CARCASS, 189091, 189092, 189093)
    local function adds(id, production)
      if id then list[#list + 1] = { id = id, x = 0, y = 0, layer = 0 } end
      T.near(other.Decor.effects(list, master).production, production)
    end
    adds(nil, 0.32) -- four sets: 20 % and 12 %
    adds(990001, 0.40)
    adds(990002, 0.45)
    for i, id in ipairs(WESTFALL) do adds(id, i < 3 and 0.45 or 0.50) end
  end)
end)

-- gdd.md:215: display decor "counts toward neither the 80 % nor a set".
T.describe("Display decor", function()
  T.it("changes nothing but the count", function()
    local list = placed(CARCASS, LANTERN) -- 9 of 10
    gives(list, { tier = 1 }, 0.1, 0.05)
    for _ = 1, 5 do list[#list + 1] = { id = CORAL_TREE, x = 0, y = 0, layer = 0 } end
    gives(list, { tier = 1 }, 0.1, 0.05)
    gives(placed(CORAL_TREE, CORAL_TREE, CORAL_TREE, CORAL_TREE, CORAL_TREE), { tier = 1 }, 0, 0)
    T.eq(select(2, Decor.used(list)), 7)
  end)
end)

-- An aquarium with Brookwater's first frame, 10 points, and Saltreach with its deed alone, 10 too, whose Keeper owns these pieces.
local function aquarium(owned)
  local aq = Aquarium.new()
  aq.chambers.saltreach = Chamber.newState()
  aq.decor = Decor.newState()
  for id, count in pairs(owned) do aq.decor[id] = count end
  return aq
end

local function at(id, x) return { id = id, x = x or 0, y = 0, layer = 0 } end

-- A place that is refused for this reason, by mayPlace as well unless only the position is wrong, and then nothing has changed.
local function refused(aq, chamber, piece, ctx, reason)
  local before, passed = ns.Util.deepCopy(aq), ns.Util.deepCopy(piece)
  local ok, why = Decor.mayPlace(aq, chamber, piece.id, ctx)
  T.eq(ok, reason == "position" or nil, chamber)
  T.eq(why, reason ~= "position" and reason or nil, chamber)
  ok, why = Decor.place(aq, chamber, piece, ctx)
  T.eq(ok, nil, chamber)
  T.eq(why, reason, chamber)
  T.deepEq(aq, before)
  T.deepEq(piece, passed)
end

-- A piece that may be placed, and is.
local function places(aq, chamber, piece, ctx, index)
  local before = ns.Util.deepCopy(aq)
  T.eq(Decor.mayPlace(aq, chamber, piece.id, ctx), true, piece.id)
  T.deepEq(aq, before, "asking changes nothing")
  T.eq(Decor.place(aq, chamber, piece, ctx), index, piece.id)
end

local function ids(list)
  local all = {}
  for i, each in ipairs(list) do all[i] = tostring(each.id) end
  return table.concat(all, " ")
end

T.describe("Placing a piece", function()
  -- gdd.md:747: decor = { { id, x, y, layer } }, and living-barrel.md section 1: every number in the save is whole, from 0.
  T.it("saves it behind the others, with its position", function()
    local aq, piece = aquarium({ [BARREL] = 2, ["icon:6455"] = 1 }), { id = BARREL, x = 120, y = 40, layer = 2, dragged = true }
    places(aq, "brook", piece, {}, 1)
    piece.x = 999 -- the caller's own table
    places(aq, "brook", at("icon:6455", 7), {}, 2)
    places(aq, "saltreach", at(BARREL), {}, 1)
    T.deepEq(aq.chambers, {
      brook = { level = 1, floor = 0, part = 0,
        decor = { { id = BARREL, x = 120, y = 40, layer = 2 }, { id = "icon:6455", x = 7, y = 0, layer = 0 } } },
      saltreach = { level = 0, floor = 0, half = 0, decor = { { id = BARREL, x = 0, y = 0, layer = 0 } } },
    })
    T.deepEq(aq.decor, { [BARREL] = 2, ["icon:6455"] = 1 }, "what he owns counts the placed ones too")
  end)

  T.it("meets the budget and never passes it", function()
    local aq = aquarium({ [CARCASS] = 2, [ROWBOAT] = 1, [RACK] = 1, [BARREL] = 1 })
    places(aq, "brook", at(CARCASS), {}, 1)
    refused(aq, "brook", at(ROWBOAT), {}, "budget")
    places(aq, "brook", at(BARREL), {}, 2) -- 9
    refused(aq, "brook", at(RACK), {}, "budget") -- 11
    T.eq(Decor.take(aq, "brook", 2), BARREL)
    places(aq, "brook", at(RACK), {}, 2) -- 10
    refused(aq, "brook", at(BARREL), {}, "budget")
    places(aq, "saltreach", at(BARREL), {}, 1) -- a budget of its own
  end)

  T.it("has the budget of the chamber's tier, with talents and the valet", function()
    local aq = aquarium({ [CARCASS] = 9 })
    aq.chambers.saltreach.level = 2 -- 16
    places(aq, "saltreach", at(CARCASS), {}, 1)
    places(aq, "saltreach", at(CARCASS), {}, 2)
    refused(aq, "saltreach", at(CARCASS), {}, "budget")
    refused(aq, "saltreach", at(CARCASS), { valet = true }, "budget") -- 21
    refused(aq, "saltreach", at(CARCASS), { talents = talents({ comfortCraft = 3 }) }, "budget") -- 22
    places(aq, "saltreach", at(CARCASS), { valet = true, talents = talents({ comfortCraft = 3 }) }, 3) -- 27
  end)

  T.it("takes display decor even where the budget is used up", function()
    local aq = aquarium({ [CARCASS] = 1, [RACK] = 1, [CORAL_TREE] = 1 })
    places(aq, "brook", at(CARCASS), {}, 1)
    places(aq, "brook", at(RACK), {}, 2)
    places(aq, "brook", at(CORAL_TREE), {}, 3)
    refused(aq, "brook", at(CORAL_TREE), {}, "none")
  end)

  -- gdd.md:215: the bonus is for "that chamber", so the pieces have to be in it.
  T.it("completes a set only where all of its pieces stand", function()
    local aq = aquarium({ [WESTFALL[1]] = 1, [WESTFALL[2]] = 1, [WESTFALL[3]] = 1 })
    local brook, saltreach = aq.chambers.brook, aq.chambers.saltreach
    places(aq, "brook", at(WESTFALL[1]), {}, 1)
    places(aq, "brook", at(WESTFALL[2]), {}, 2)
    places(aq, "saltreach", at(WESTFALL[3]), {}, 1)
    gives(brook.decor, { tier = 1 }, 0, 0)
    gives(saltreach.decor, { tier = 0 }, 0, 0)
    Decor.take(aq, "saltreach", 1)
    places(aq, "brook", at(WESTFALL[3]), {}, 3)
    gives(brook.decor, { tier = 1 }, 0, 0.05)
    gives(saltreach.decor, { tier = 0 }, 0, 0)
  end)

  T.it("needs a copy that does not stand anywhere yet", function()
    local aq = aquarium({ [BARREL] = 2, [RACK] = 0 })
    refused(aq, "brook", at(STARFISH), {}, "none")
    refused(aq, "brook", at(RACK), {}, "none")
    places(aq, "brook", at(BARREL), {}, 1)
    places(aq, "saltreach", at(BARREL), {}, 1)
    refused(aq, "brook", at(BARREL), {}, "none")
    refused(aq, "saltreach", at(BARREL), {}, "none")
  end)

  T.it("counts the copies that stand in a later rung's chamber, and trips over nothing there", function()
    local aq = aquarium({ [BARREL] = 1 })
    aq.chambers.shore, aq.chambers.cove, aq.chambers.reef = { decor = { at(BARREL) } }, false, { decor = 7 }
    refused(aq, "brook", at(BARREL), {}, "none")
    aq.chambers.shore.decor = { [3] = at(BARREL) } -- no repair closes its gaps
    refused(aq, "brook", at(BARREL), {}, "none")
    aq.chambers.shore.decor = { 7, { id = {} }, { x = 1 } }
    places(aq, "brook", at(BARREL), {}, 1)
  end)

  T.it("leaves a later rung's chamber alone, whatever it holds", function()
    local aq = aquarium({ [BARREL] = 1 })
    for _, shore in ipairs({ { level = 1, decor = { at(RACK) } }, { decor = 7 }, {}, 7 }) do
      aq.chambers.shore = ns.Util.deepCopy(shore)
      refused(aq, "shore", at(BARREL), {}, "closed")
      T.eq(select(2, Decor.take(aq, "shore", 1)), "gone")
      T.deepEq(aq.chambers.shore, shore)
    end
  end)

  T.it("needs a chamber that is open, and a piece that there is", function()
    local aq = aquarium({ [BARREL] = 1, [990001] = 1 })
    refused(aq, "grotto", at(BARREL), {}, "closed")
    refused(aq, "brook", at(990001), {}, "unknown") -- a later rung's, whose size nobody knows here
    refused(aq, "brook", { x = 0, y = 0, layer = 0 }, {}, "unknown") -- the held one has no ID
  end)

  T.it("needs a position that a save can hold", function()
    local aq = aquarium({ [BARREL] = 1 })
    local function with(field, value)
      local piece = at(BARREL)
      piece[field] = value
      return piece
    end
    for _, field in ipairs({ "x", "y", "layer" }) do
      for _, value in ipairs({ -1, 0.5, "1", 2 ^ 53 }) do refused(aq, "brook", with(field, value), {}, "position") end
      refused(aq, "brook", with(field, nil), {}, "position")
      T.eq(select(2, Decor.place(aq, "brook", with(field, 0 / 0), {})), "position", field)
    end
    T.eq(aq.chambers.brook.decor, nil)
  end)
end)

T.describe("Taking a piece back", function()
  T.it("leaves the others in their order, and the piece with its owner", function()
    local aq = aquarium({ [BARREL] = 1, [RACK] = 1, [STARFISH] = 1 })
    for i, id in ipairs({ BARREL, RACK, STARFISH }) do places(aq, "brook", at(id, i), {}, i) end
    T.eq(Decor.take(aq, "brook", 1), BARREL)
    T.deepEq(aq.chambers.brook.decor, { at(RACK, 2), at(STARFISH, 3) })
    T.deepEq(aq.decor, { [BARREL] = 1, [RACK] = 1, [STARFISH] = 1 })
    places(aq, "saltreach", at(BARREL), {}, 1)
    T.eq(Decor.take(aq, "saltreach", 1), BARREL)
    places(aq, "brook", at(BARREL), {}, 3)
    T.eq(ids(aq.chambers.brook.decor), RACK .. " " .. STARFISH .. " " .. BARREL)
  end)

  T.it("is refused where nothing stands", function()
    local aq = aquarium({ [BARREL] = 1 })
    places(aq, "brook", at(BARREL), {}, 1)
    local before = ns.Util.deepCopy(aq)
    for _, case in ipairs({ { "brook", 2 }, { "brook", 0 }, { "brook" }, { "saltreach", 1 }, { "grotto", 1 } }) do
      local id, why = Decor.take(aq, case[1], case[2])
      T.eq(id, nil, case[1])
      T.eq(why, "gone", case[1])
    end
    T.deepEq(aq, before)
  end)

  -- The valet's slot is a choice and talents can be taken back (keepers-path.md:193), so a budget can fall.
  T.it("is the player's own act: a budget that falls takes no piece away", function()
    local aq, valet = aquarium({ [CARCASS] = 1, [ROWBOAT] = 2, [CORAL_TREE] = 1 }), { valet = true }
    places(aq, "brook", at(CARCASS), valet, 1)
    places(aq, "brook", at(ROWBOAT), valet, 2) -- 12 of 15
    refused(aq, "brook", at(ROWBOAT), {}, "budget")
    places(aq, "brook", at(CORAL_TREE), {}, 3) -- it costs nothing
    T.eq(ids(aq.chambers.brook.decor), CARCASS .. " " .. ROWBOAT .. " " .. CORAL_TREE)
    gives(aq.chambers.brook.decor, { tier = 1 }, 0.1, 0) -- 12 of 10
    T.eq(Decor.take(aq, "brook", 2), ROWBOAT)
  end)

  -- gdd.md:514: "Each chamber level adds placement points". So a larger chamber asks for more decor before its mood floor rises again.
  T.it("is larger after a tier is bought, so a chamber at 80 % loses its mood floor until more stands there", function()
    local aq = aquarium({ [CARCASS] = 1, [ROWBOAT] = 1, [BARREL] = 1 })
    places(aq, "brook", at(CARCASS), {}, 1)
    local function has(mood) gives(aq.chambers.brook.decor, { tier = aq.chambers.brook.level }, mood, 0) end
    has(0.1) -- 8 of 10
    T.eq(Chamber.buy(aq, "brook", { level = 50, glimmer = 1e6 }), 300)
    has(0) -- 8 of 16
    T.eq(ids(aq.chambers.brook.decor), tostring(CARCASS), "nothing was moved")
    places(aq, "brook", at(ROWBOAT), {}, 2)
    has(0) -- 12
    places(aq, "brook", at(BARREL), {}, 3)
    has(0.1) -- 13 of 16
  end)
end)

-- feats.md:166: "25 / 50 / 75 unique decor pieces".
T.describe("The unique pieces", function()
  T.it("are the kinds the player owns, however many of each", function()
    T.eq(Decor.unique({}), 0)
    T.eq(Decor.unique({ [BARREL] = 3, [CORAL_TREE] = 1, ["icon:6455"] = 1, [RACK] = 0 }), 3)
  end)

  T.it("count from every source that the list has", function()
    local sources = {}
    for _, piece in ipairs(ns.DecorData.rows) do
      if not piece.held then
        sources[piece.source] = true
        T.eq(Decor.unique({ [piece.id] = 1 }), 1, piece.source .. " " .. piece.id)
      end
    end
    for _, source in ipairs({ "postcard", "stall", "plaque", "relic", "finds", "coins", "Feats", "page" }) do T.truthy(sources[source], source) end
  end)

  -- feats.md:166, AQ12: 25 pieces. It opens with rung 2 (feats.md:102), so what that rung ships has to be enough.
  T.it("can be 25 in rung 2, even without a second star on any page", function()
    local owned = {}
    for _, piece in ipairs(ns.DecorData.rows) do
      if piece.rung <= 2 and not piece.held and piece.source ~= "page" then owned[piece.id] = 1 end
    end
    T.eq(Decor.unique(owned), 9 + 3 + 2 + 13)
    for _, page in ipairs(ns.Pages.all) do owned[ns.DecorData.pagePiece(page.id)] = 1 end
    T.eq(Decor.unique(owned), 27 + 47)
  end)

  -- feats.md:100: seasonal decor and Night Watch finds "never advance a scoring feat". There are no such pieces yet.
  T.it("leave out those of a holiday and of the Night Watch, and one that nobody knows here", function()
    local other = load()
    for source, counts in pairs({ holiday = 0, ["Night Watch"] = 0, ["social chapter"] = 1 }) do
      other.DecorData.byID[990001] = { id = 990001, kind = "model", size = "small", source = source, display = true }
      T.eq(other.Decor.unique({ [990001] = 1 }), counts, source)
    end
    T.eq(Decor.unique({ [990001] = 1, [BARREL] = 1 }), 1)
  end)
end)

-- In the manner of ns.Chamber.repair and living-barrel.md section 7: "No repair grants anything by itself".
T.describe("The repair", function()
  local function lived()
    local aq = aquarium({ [BARREL] = 3, [RACK] = 1, ["icon:6455"] = 1 })
    aq.chambers.brook.decor = { at(BARREL, 1), at(RACK, 2), at("icon:6455", 3) }
    aq.chambers.saltreach.decor = { at(BARREL, 4) }
    return aq
  end
  -- Mends it, and holds what is left against `expected`, which is changed like the save.
  local function mends(damage, notes, change)
    local aq, expected = lived(), lived()
    damage(aq)
    change(expected)
    T.deepEq(Decor.repair(aq), notes)
    T.deepEq(aq, expected)
    T.deepEq(Decor.repair(aq), {}, "once is enough")
  end

  T.it("finds nothing wrong in a sound save, whoever saved it", function()
    local function same(aq)
      local before = ns.Util.deepCopy(aq)
      T.deepEq(Decor.repair(aq), {})
      T.deepEq(aq, before)
    end
    same(aquarium({}))
    local aq = lived()
    aq.chambers.brook.decor[4] = { id = 990001, x = 1, y = 2, layer = 3, turn = 90 } -- a later rung's piece, and field
    aq.decor[990001], aq.decor[990002] = 1, 5
    aq.chambers.shore = { decor = "a later rung's own" }
    aq.chambers.brook.decor[5] = at(CARCASS) -- past the budget
    aq.decor[CARCASS] = 1
    same(aq)
  end)

  T.it("puts a damaged position back to 0 and leaves the piece where it is", function()
    for field, value in pairs({ x = -1, y = 0.5, layer = "x" }) do
      mends(function(aq) aq.chambers.brook.decor[2][field] = value end,
        { "aquarium.chambers.brook.decor.2." .. field .. " was damaged: now 0" },
        function(aq) aq.chambers.brook.decor[2][field] = 0 end)
    end
    mends(function(aq) aq.chambers.saltreach.decor[1].x = nil end,
      { "aquarium.chambers.saltreach.decor.1.x was damaged: now 0" }, function(aq) aq.chambers.saltreach.decor[1].x = 0 end)
  end)

  T.it("drops what is no piece, and closes the gap in the order of the others", function()
    for _, damaged in ipairs({ 7, { x = 1, y = 1, layer = 1 }, { id = -1, x = 1, y = 1, layer = 1 }, { id = {} } }) do
      mends(function(aq) table.insert(aq.chambers.brook.decor, 2, damaged) end,
        { "aquarium.chambers.brook.decor: damaged pieces dropped: 1" }, function() end)
    end
    mends(function(aq)
      local decor = aq.chambers.brook.decor
      decor[1], decor[7], decor.x = 7, decor[1], at(STARFISH)
    end, { "aquarium.chambers.brook.decor: damaged pieces dropped: 2" },
      function(aq) table.insert(aq.chambers.brook.decor, table.remove(aq.chambers.brook.decor, 1)) end)
    mends(function(aq) aq.chambers.brook.decor[2] = nil end, { "aquarium.chambers.brook.decor had gaps: now closed" },
      function(aq) table.remove(aq.chambers.brook.decor, 2) end)
    mends(function(aq)
      aq.chambers.brook.decor = { [40] = at("icon:6455", 3), [30] = at(RACK, 2), [7] = at(BARREL, 1) }
    end, { "aquarium.chambers.brook.decor had gaps: now closed" }, function() end)
    mends(function(aq) aq.chambers.brook.decor = 7 end, { "aquarium.chambers.brook.decor was damaged: dropped" },
      function(aq) aq.chambers.brook.decor = nil end)
  end)

  -- living-barrel.md section 1: whole numbers from 0, and texts.
  T.it("drops what the player is said to own under an ID that no save can hold, and keeps one that a later rung knows", function()
    local aq = aquarium({ [BARREL] = 1, [990001] = 2, ["icon:990002"] = 1 })
    aq.decor[1.5], aq.decor[-1], aq.decor[true] = 1, 1, 1
    T.deepEq(Decor.repair(aq), { "aquarium.decor.-1 was damaged: dropped", "aquarium.decor.1.5 was damaged: dropped",
      "aquarium.decor.true was damaged: dropped" })
    T.deepEq(aq.decor, { [BARREL] = 1, [990001] = 2, ["icon:990002"] = 1 })
    T.deepEq(Decor.repair(aq), {})
  end)

  -- The least that is certain: what stands somewhere is his. That grants nothing, since the piece is there already.
  T.it("counts at least the copies that stand, where the number he owns is damaged or lower", function()
    for _, value in ipairs({ -1, 0.5, "3", 1, 2 ^ 53 }) do
      mends(function(aq) aq.decor[BARREL] = value end, { "aquarium.decor.199713 was damaged: now 2" },
        function(aq) aq.decor[BARREL] = 2 end)
    end
    mends(function(aq) aq.decor[RACK], aq.decor[STARFISH] = nil, "x" end,
      { "aquarium.decor.189091 was damaged: now 1", "aquarium.decor.201331 was damaged: now 0" },
      function(aq) aq.decor[STARFISH] = 0 end)
    for _, value in ipairs({ false, 7 }) do
      mends(function(aq) aq.decor = value or nil end, { "aquarium.decor was damaged: now what stands" },
        function(aq) aq.decor = { [BARREL] = 2, [RACK] = 1, ["icon:6455"] = 1 } end)
    end
  end)

  -- A save damaged by hand may have an ID as a number and as a text. Ten of them, since the order in a table is chance.
  T.it("tells of two IDs that print alike in one order, the number first", function()
    local aq, notes = aquarium({}), {}
    aq.chambers.brook.decor = {}
    for i, id in ipairs({ 189085, 189091, 189092, 189093, 190304, 190400, 190677, 191096, 196976, 199713 }) do
      aq.chambers.brook.decor[i] = at(id)
      aq.decor[id], aq.decor[tostring(id)] = 0.5, 0.5
      notes[2 * i - 1] = "aquarium.decor." .. id .. " was damaged: now 1"
      notes[2 * i] = "aquarium.decor." .. id .. " was damaged: now 0"
    end
    T.deepEq(Decor.repair(aq), notes)
  end)

  T.it("gives no second copy of a piece for an entry that it drops", function()
    local aq = aquarium({ [STARFISH] = 1 })
    aq.chambers.brook.decor = { at(STARFISH), [0] = at(STARFISH), [1.5] = at(STARFISH), preview = at(STARFISH) }
    aq.chambers.shore = { decor = { preview = at(STARFISH) } } -- a later rung's, which stays
    T.deepEq(Decor.repair(aq), { "aquarium.chambers.brook.decor: damaged pieces dropped: 3" })
    T.deepEq(aq.decor, { [STARFISH] = 1 })
    refused(aq, "saltreach", at(STARFISH), {}, "none")
  end)

  T.it("leaves a piece it saves placeable again, once it is taken back", function()
    local aq = lived()
    aq.decor = nil
    Decor.repair(aq)
    T.eq(Decor.take(aq, "brook", 2), RACK)
    places(aq, "saltreach", at(RACK), {}, 2)
    refused(aq, "brook", at(RACK), {}, "none")
  end)

  T.it("comes after the two that see to the chambers, which leave the decor alone, and passes over a closed one", function()
    local aq = lived()
    T.deepEq(Aquarium.repair(aq, function() return true end), {})
    T.deepEq(Chamber.repair(aq), {})
    T.deepEq(aq, lived())
    aq.chambers.saltreach = nil
    local before = ns.Util.deepCopy(aq)
    T.deepEq(Decor.repair(aq), {})
    T.deepEq(aq, before)
  end)
end)
