-- Data/Bodies.lua and Sim/Look.lua: which body a fish has, and what each thing about it looks like (gdd.md section 7).
-- Implements docs/design/owner-forks.md#decided-look-fallback-2026-12-01. Evidence tier: stub-verified.
-- Items 99xxxx are invented; the others are Data/Catalog's.
local T = ...

-- Look comes first, as in the TOC, where Sim loads before Data: it can take nothing from the others while it loads.
local function fresh()
  local ns = {}
  for _, f in ipairs({ "Sim/Look.lua", "Data/Constants.lua", "Data/Catalog.lua", "Data/Bodies.lua" }) do
    assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
  end
  return ns.Look, ns
end

local function readLines(path)
  local lines = {}
  local f = assert(io.open(path, "r"))
  for line in f:lines() do lines[#lines + 1] = line end
  f:close()
  return lines
end

-- The body map as gdd.md section 7 prints it: item -> { display = nil for "Item icon only", scale = nil where the table
-- has no number, small = true for "scaled small" }.
local function designTable()
  local rows, inside = {}, false
  for _, line in ipairs(readLines("docs/design/gdd.md")) do
    if line:find("| Body (display) | Species (itemID, base scale) |", 1, true) then
      inside = true
    elseif inside and line:sub(1, 1) ~= "|" then
      break
    elseif inside then
      local body, species = line:match("^| (.-) | (.-) |")
      local ofBody = body and tonumber(body:match("%) at (%.%d+)"))
      for item, rest in (species or ""):gmatch("(%d%d%d%d+)([^,]*)") do
        rows[tonumber(item)] = { display = tonumber(body:match("%((%d+)%)")),
          scale = tonumber(rest:match("^ %(([%d%.]+)%)")) or ofBody, small = body:find("scaled small", 1, true) ~= nil }
      end
    end
  end
  return rows
end

T.describe("the body map", function()
  T.it("gives every species of the design its body and its base scale, and holds no other", function()
    local _, ns = fresh()
    local design, species = designTable(), 0
    for item, want in pairs(design) do
      local row = ns.Bodies[item]
      T.truthy(row, "no row for " .. item)
      T.eq(row.display, want.display, item .. " display")
      T.eq(row.icon, not want.display or nil, item .. " icon")
      if want.display then species = species + 1 end
      if want.display and not want.small then T.eq(row.scale, want.scale or 1, item .. " scale") end
    end
    T.eq(species, 31)
    for item in pairs(ns.Bodies) do T.truthy(design[item], item .. " is not in the design's table") end
  end)

  T.it("draws them with ten displays, each named on the line of the research that its row gives", function()
    local _, ns = fresh()
    local displays, count, files = {}, 0, {}
    for item, row in pairs(ns.Bodies) do
      if row.display then
        if not displays[row.display] then displays[row.display], count = true, count + 1 end
        local path, line = row.src:match("^(docs/research/[%w%-]+%.md):(%d+)$")
        T.truthy(path, item .. " src")
        files[path] = files[path] or readLines(path)
        local text = files[path][tonumber(line)] or ""
        T.truthy(text:find("| " .. row.display .. " |", 1, true), row.src .. " does not name " .. row.display)
      end
    end
    T.eq(count, 10)
  end)

  T.it("has only items of the catalogue", function()
    local _, ns = fresh()
    for item in pairs(ns.Bodies) do T.truthy(ns.Catalog.byID[item], item .. " is not in the catalogue") end
  end)

  T.it("draws the shark small, as the design asks without a number", function()
    local _, ns = fresh()
    T.eq(designTable()[13893].small, true)
    T.truthy(ns.Bodies[13893].scale > 0 and ns.Bodies[13893].scale < 1, "the shark's scale")
  end)
end)

local SMALLFISH, FRENZY, MIGHTFISH, BLOATED_MIGHTFISH, SQUID = 6291, 6317, 13754, 21243, 13755
local GRADES = { "Runt", "Slight", "Sound", "Hefty", "Prize", "Colossal", "Lunker" } -- R1's 1 to 7
local NIGHT, DAY = { mood = "content", isNight = true }, { mood = "content", isNight = false }
local MOMENTS = {} -- each mood by day and at night
for _, mood in ipairs({ "content", "making", "peckish", "sulking" }) do
  MOMENTS[#MOMENTS + 1] = { mood = mood, isNight = false }
  MOMENTS[#MOMENTS + 1] = { mood = mood, isNight = true }
end

-- Every fish there can be, as far as the look is concerned: each sheen, temperament, mark, grade and quality together.
-- each(fish) gets a table that is changed for the next call.
local function everyFish(each)
  local n = 0
  for _, item in ipairs({ FRENZY, SQUID }) do
    for sheen = 0, 3 do
      for temper = 1, 5 do
        for mark = 0, 2 do
          for grade = 1, 7 do
            for q = 1, 5 do
              n = n + 1
              each({ id = n, item = item, sheen = ({ "Opaline", "Gleam", "Ghost" })[sheen], grade = grade, q = q,
                temperament = ({ "Placid", "Shoaling", "Curious", "Flighty", "Ornery" })[temper],
                mark = mark == 1 and "Starlit" or nil, carrier = mark == 2, hardy = n % 2 == 0, bloated = n % 3 == 0,
                legend = n % 7 == 0, lunker = grade == 7 })
            end
          end
        end
      end
    end
  end
  T.eq(n, 2 * 4 * 5 * 3 * 7 * 5)
end

T.describe("size", function()
  T.it("is the species' base times the grade", function()
    local Look = fresh()
    for grade, scale in ipairs({ 0.85, 0.95, 1.0, 1.1, 1.2, 1.35, 1.5 }) do
      T.near(Look.of({ item = FRENZY, grade = grade }, DAY).scale, scale, 1e-9, GRADES[grade])
    end
    T.near(Look.of({ item = MIGHTFISH, grade = 6 }, DAY).scale, 1.4 * 1.35, 1e-9, "a Colossal Glossy Mightfish")
    T.near(Look.of({ item = MIGHTFISH, grade = 7 }, DAY).scale, 1.4 * 1.5, 1e-9, "a Lunker of it")
  end)

  T.it("a Legend's is its own, whatever its grade", function()
    local Look = fresh()
    for grade = 1, 7 do
      T.near(Look.of({ item = MIGHTFISH, grade = grade, legend = true }, DAY).scale, 1.4 * 1.5, 1e-9, GRADES[grade])
    end
  end)

  T.it("means nothing else: no trait, quality, mood or time of day changes it", function()
    local Look = fresh()
    local want = {} -- the size of a plain fish by item, grade and legend
    everyFish(function(fish)
      local key = fish.item .. ":" .. fish.grade .. ":" .. tostring(fish.legend)
      want[key] = want[key] or Look.of({ item = fish.item, grade = fish.grade, legend = fish.legend }, DAY).scale
      for _, ctx in ipairs(MOMENTS) do T.eq(Look.of(fish, ctx).scale, want[key], key) end
    end)
  end)

  T.it("a fish that was never graded has its species' own", function()
    local Look = fresh()
    T.near(Look.of({ item = MIGHTFISH }, DAY).scale, 1.4, 1e-9, "no grade")
    T.near(Look.of({ item = MIGHTFISH, grade = 0 }, DAY).scale, 1.4, 1e-9, "a trophy item's grade 0")
  end)
end)

T.describe("body", function()
  T.it("is the species' display", function()
    local look = fresh().of({ item = SMALLFISH, grade = 3, q = 1 }, DAY)
    T.eq(look.display, 4878)
    T.eq(look.icon, false)
  end)

  T.it("a Bloated fish has its parent's, at the parent's size", function()
    local Look = fresh()
    for _, fish in ipairs({
      { item = MIGHTFISH, bloated = true, grade = 3 }, -- as R1 keeps it: the item is the species
      { item = BLOATED_MIGHTFISH, parent = MIGHTFISH, grade = 3 }, -- as a caller gives it who has the caught item
    }) do
      local look = Look.of(fish, DAY)
      T.eq(look.display, 245, fish.item .. " display")
      T.near(look.scale, 1.4, 1e-9, fish.item .. " scale")
    end
  end)

  T.it("a squid and any unknown fish are icons, and every other channel still speaks", function()
    local Look = fresh()
    for _, item in ipairs({ SQUID, 990001, BLOATED_MIGHTFISH }) do
      local look = Look.of({ item = item, grade = 6, q = 4 }, DAY)
      T.eq(look.icon, true, item .. " icon")
      T.eq(look.display, nil, item .. " display")
      T.near(look.scale, 1.35, 1e-9, item .. " scale")
    end
    T.eq(Look.of({}, DAY).icon, true, "no item at all")
  end)
end)

T.describe("colour", function()
  -- gdd.md:229 and section 6.3's table: "making" is the first quarter of an hour after a sulk, when "colour returns".
  local GREY = { content = 0, making = 0, peckish = 0.4, sulking = 0.85 }

  T.it("a grey fish always means its mood, and nothing else changes it", function()
    local Look = fresh()
    everyFish(function(fish)
      for _, ctx in ipairs(MOMENTS) do T.eq(Look.of(fish, ctx).desaturation, GREY[ctx.mood], ctx.mood) end
    end)
  end)

  T.it("the mood may stand in the fish's own row, as R1's view has it", function()
    local Look = fresh()
    for mood, grey in pairs(GREY) do
      T.eq(Look.of({ item = FRENZY, grade = 3, mood = mood }, { isNight = false }).desaturation, grey, mood)
    end
    T.eq(Look.of({ item = FRENZY, mood = "sulking" }, { mood = "content" }).desaturation, 0, "the one given beside it wins")
  end)

  T.it("a fish whose mood nobody knows, such as a guildmate's, has its colours", function()
    local Look = fresh()
    T.eq(Look.of({ item = FRENZY, grade = 3 }, {}).desaturation, 0)
  end)
end)

T.describe("translucency", function()
  T.it("means Ghost or Opaline, and nothing else changes it", function()
    local Look = fresh()
    local want = { Ghost = 0.55, Opaline = 0.8 }
    everyFish(function(fish)
      local alpha = want[fish.sheen] or 1
      for _, ctx in ipairs(MOMENTS) do T.eq(Look.of(fish, ctx).alpha, alpha, fish.sheen) end
    end)
  end)
end)

T.describe("speed", function()
  T.it("means the temperament, and nothing else changes it", function()
    local Look = fresh()
    local want = { Flighty = 1.3, Placid = 0.8 }
    everyFish(function(fish)
      local speed = want[fish.temperament] or 1
      for _, ctx in ipairs(MOMENTS) do T.eq(Look.of(fish, ctx).speed, speed, fish.temperament) end
    end)
  end)
end)

T.describe("shine", function()
  T.it("means a Gleam, an Opaline or a matched mark, and nothing else shines", function()
    local Look = fresh()
    everyFish(function(fish)
      local shine = fish.mark and "Mark" or (fish.sheen == "Gleam" or fish.sheen == "Opaline") and fish.sheen or nil
      for _, ctx in ipairs(MOMENTS) do T.eq(Look.of(fish, ctx).shine, shine, fish.sheen) end
    end)
  end)

  T.it("one copy of a mark never shines, not even once its name is known", function()
    T.eq(fresh().of({ item = FRENZY, grade = 3, mark = "Starlit", carrier = true }, NIGHT).shine, nil)
  end)

  T.it("a mark's carrier glints, at night only; a matched pair shines instead", function()
    local Look = fresh()
    everyFish(function(fish)
      T.eq(Look.of(fish, DAY).glint, false, "by day")
      T.eq(Look.of(fish, NIGHT).glint, fish.carrier, "at night")
    end)
    T.eq(Look.of({ item = FRENZY }, {}).glint, false, "when nobody says")
  end)
end)

T.describe("the badge", function()
  T.it("carries the quality it is given, whatever else the fish has", function()
    local Look = fresh()
    everyFish(function(fish)
      T.eq(Look.of(fish, NIGHT).quality, fish.q)
    end)
  end)

  T.it("a look has nothing else in it, and the fish stays as it was", function()
    local Look = fresh()
    local fish = { item = FRENZY, grade = 3, q = 2, sheen = "Opaline", temperament = "Flighty", carrier = true }
    T.deepEq(Look.of(fish, { mood = "peckish", isNight = true }), { display = 245, icon = false, scale = 1, alpha = 0.8,
      desaturation = 0.4, speed = 1.3, shine = "Opaline", glint = true, quality = 2 })
    T.deepEq(fish, { item = FRENZY, grade = 3, q = 2, sheen = "Opaline", temperament = "Flighty", carrier = true })
  end)
end)
