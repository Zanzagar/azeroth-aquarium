-- Classify.catch and the generated catalog (Data/Catalog.lua). Catalog tests use real client IDs,
-- because the catalog is what is under test; every other test uses SYNTHETIC IDs (99xxxx), which
-- are not client data. Expected kinds come from the research tables the catalog cites
-- (docs/research/forever-fishing.md) and from the owner's decision
-- (docs/design/owner-forks.md#decided-catch-types-2026-12-01), never from the code under test.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local env, ctl = W.new()
local ns = W.loadAddon(env)
local Classify = ns.Classify

local function rec(id, kind, extra)
  local r = { id = id, kind = kind, src = "docs/research/test.md:1", classID = 15, subclassID = 0, icon = 990900 }
  for k, v in pairs(extra or {}) do r[k] = v end
  return r
end

local function catalogOf(items)
  local byID = {}
  for _, r in ipairs(items) do byID[r.id] = r end
  return { items = items, byID = byID }
end

T.describe("Classify.validateCatalog", function()
  T.it("accepts a well-formed catalog", function()
    local ok, problems = Classify.validateCatalog(catalogOf({ rec(990001, "fish"), rec(990002, "junk") }))
    T.eq(ok, true, table.concat(problems, "; "))
  end)

  T.it("rejects a duplicate item ID", function()
    local ok, problems = Classify.validateCatalog(catalogOf({ rec(990001, "fish"), rec(990001, "junk") }))
    T.eq(ok, false)
    T.truthy(table.concat(problems, "; "):find("duplicate id 990001", 1, true), table.concat(problems, "; "))
  end)

  T.it("rejects a kind outside the decided set", function()
    local ok, problems = Classify.validateCatalog(catalogOf({ rec(990001, "gear") }))
    T.eq(ok, false)
    T.truthy(table.concat(problems, "; "):find("bad kind", 1, true), table.concat(problems, "; "))
  end)

  T.it("rejects a record with no source citation", function()
    local ok, problems = Classify.validateCatalog(catalogOf({ rec(990001, "fish", { src = "" }) }))
    T.eq(ok, false)
    T.truthy(table.concat(problems, "; "):find("src", 1, true), table.concat(problems, "; "))
  end)

  T.it("rejects an index that disagrees with the item list", function()
    local items = { rec(990001, "fish"), rec(990002, "junk") }
    local ok, problems = Classify.validateCatalog({ items = items, byID = { [990001] = items[1] } })
    T.eq(ok, false)
    T.truthy(table.concat(problems, "; "):find("byID", 1, true), table.concat(problems, "; "))
  end)

  T.it("rejects an index that points an ID at a different record", function()
    local listed = rec(990001, "fish")
    local ok, problems = Classify.validateCatalog({ items = { listed }, byID = { [990001] = rec(990001, "junk") } })
    T.eq(ok, false)
    T.truthy(table.concat(problems, "; "):find("byID", 1, true), table.concat(problems, "; "))
  end)

  T.it("rejects something that is not a catalog without erroring", function()
    T.eq((Classify.validateCatalog(nil)), false)
    T.eq((Classify.validateCatalog({})), false)
    T.eq((Classify.validateCatalog({ items = { "x" }, byID = {} })), false)
  end)
end)

T.describe("generated catalog (Data/Catalog.lua)", function()
  local Catalog = ns.Catalog

  T.it("loads, is stamped with the client build, and passes the validator", function()
    T.eq(type(Catalog), "table")
    T.eq(Catalog.build, "1.60.1.71139")
    local ok, problems = Classify.validateCatalog(Catalog)
    T.eq(ok, true, table.concat(problems, "; "))
  end)

  T.it("has no duplicate IDs in its item list", function()
    local seen, dupes = {}, {}
    for _, r in ipairs(Catalog.items) do
      if seen[r.id] then dupes[#dupes + 1] = r.id end
      seen[r.id] = true
    end
    T.eq(#dupes, 0, "duplicates: " .. table.concat(dupes, ","))
  end)

  T.it("uses only decided kinds, and every decided kind occurs", function()
    local count = {}
    for _, r in ipairs(Catalog.items) do
      T.truthy(Classify.isKind[r.kind], ("id %d has kind %s"):format(r.id, tostring(r.kind)))
      count[r.kind] = (count[r.kind] or 0) + 1
    end
    for _, k in ipairs({ "fish", "junk", "coin", "treasure", "trophy", "quest", "reagent", "other" }) do
      T.truthy((count[k] or 0) > 0, "no catalog item of kind " .. k)
    end
  end)

  T.it("cites a research file and line for every item", function()
    for _, r in ipairs(Catalog.items) do
      T.truthy(type(r.src) == "string" and r.src:match("^docs/research/[%w%-]+%.md:%d+$"), ("id %d src %s"):format(r.id, tostring(r.src)))
    end
  end)

  T.it("holds the 44 Dalaran hero coins: 14 copper, 13 silver, 17 gold (forever-fishing.md:12)", function()
    local metal = { Copper = 0, Silver = 0, Gold = 0 }
    local coins = 0
    for _, r in ipairs(Catalog.items) do
      if r.kind == "coin" then
        coins = coins + 1
        local m = r.name and r.name:match("(%a+) Coin$")
        if metal[m] then metal[m] = metal[m] + 1 end
        T.eq(r.quality, 0, "coins are Poor")
        T.eq(r.classID, 15); T.eq(r.subclassID, 0)
      end
    end
    T.eq(coins, 44)
    T.eq(metal.Copper, 14); T.eq(metal.Silver, 13); T.eq(metal.Gold, 17)
  end)

  T.it("holds all 36 'N Pound' trophy fish (forever-fishing.md:270-276) and the 12 Bloated fish (:235-244)", function()
    local pound, bloated = 0, 0
    for _, r in ipairs(Catalog.items) do
      if r.name and r.name:match("^%d+ Pound ") then pound = pound + 1; T.eq(r.kind, "trophy", r.name) end
      if r.name and r.name:match("^Bloated ") then bloated = bloated + 1; T.eq(r.kind, "fish", r.name) end
    end
    T.eq(pound, 36)
    T.eq(bloated, 12)
  end)

  T.it("takes client fields from the DB2 rows (Raw Brilliant Smallfish 6291, Item and ItemSparse 71139)", function()
    local r = Catalog.byID[6291]
    T.eq(r.name, "Raw Brilliant Smallfish"); T.eq(r.quality, 1)
    T.eq(r.classID, 7); T.eq(r.subclassID, 8); T.eq(r.icon, 133894); T.eq(r.kind, "fish")
    T.eq(r.src, "docs/research/forever-fishing.md:180")
  end)

  T.it("keeps hotfix-served items that have no ItemSparse row, without a name or quality", function()
    local r = Catalog.byID[19808] -- Rockhide Strongfish: Item row only (forever-fishing.md:34)
    T.eq(r.kind, "trophy"); T.eq(r.classID, 2); T.eq(r.subclassID, 4)
    T.eq(r.name, nil); T.eq(r.quality, nil)
  end)
end)

T.describe("Classify.catch: the catalog decides first", function()
  local Catalog = ns.Catalog
  -- Each row: a catalog item, the runtime client fields a catch of it carries, the kind the research
  -- row gives it, and (in the comment) what the class fallback alone would have said.
  local cases = {
    { 286299, { quality = 0, classID = 15, subclassID = 0 }, "coin" },     -- Thrall's Gold Coin; fallback: junk
    { 13890, { quality = 1, classID = 12, subclassID = 0 }, "fish" },      -- Raw Plated Armorfish; fallback: quest
    { 6292, { quality = 1, classID = 15, subclassID = 0 }, "trophy" },     -- 10 Pound Mud Snapper; fallback: treasure
    { 6643, { quality = 2, classID = 15, subclassID = 4 }, "fish" },       -- Bloated Brilliant Smallfish; fallback: treasure
    { 6301, { quality = 0, classID = 15, subclassID = 0 }, "junk" },       -- Old Teamster's Skull
    { 21150, { quality = 1, classID = 15, subclassID = 0 }, "treasure" },  -- Iron Bound Trunk
    { 16967, { quality = 1, classID = 15, subclassID = 0 }, "quest" },     -- Feralas Ahi; fallback: treasure
    { 3820, { quality = 1, classID = 7, subclassID = 9 }, "reagent" },     -- Stranglekelp
    { 20709, { quality = 1, classID = 0, subclassID = 5 }, "other" },      -- Rumsey Rum Light; fallback: fish
    { 6291, { quality = 1, classID = 7, subclassID = 8 }, "fish" },        -- Raw Brilliant Smallfish
  }
  for _, c in ipairs(cases) do
    T.it(("item %d is %s"):format(c[1], c[3]), function()
      local record = { itemID = c[1] }
      for k, v in pairs(c[2]) do record[k] = v end
      local kind, details = Classify.catch(record, Catalog)
      T.eq(kind, c[3])
      T.eq(details.kind, c[3])
      T.eq(details.source, "catalog")
      T.eq(details.entry, Catalog.byID[c[1]])
    end)
  end
end)

T.describe("Classify.catch: fallback for items the catalog lacks (SYNTHETIC IDs)", function()
  -- The recipe in docs/research/forever-fishing.md:379-390 and section 5 (:311-326): raw fish are
  -- 7/8 Cooking; 0/5 and 7/11 hold the other fish; Poor items are junk; containers are 15/0 or 15/4;
  -- class 12 is quest; other Trade Goods (7/x) are reagents; gear and recipes are other.
  local cases = {
    { 7, 8, 1, "fish" }, { 0, 5, 1, "fish" }, { 7, 11, 1, "fish" },
    { 7, 10, 1, "reagent" }, { 7, 9, 1, "reagent" }, { 7, 7, 1, "reagent" }, { 5, 0, 1, "reagent" },
    { 15, 0, 0, "junk" }, { 2, 4, 0, "junk" }, { nil, nil, 0, "junk" },
    { 15, 0, 1, "treasure" }, { 15, 4, 1, "treasure" }, { 15, 4, 2, "treasure" },
    { 12, 0, 1, "quest" },
    { 15, 5, 4, "other" }, { 2, 4, 2, "other" }, { 4, 0, 2, "other" }, { 9, 6, 2, "other" }, { 0, 8, 1, "other" },
    { nil, nil, nil, "other" },
  }
  for i, c in ipairs(cases) do
    local id = 990100 + i
    T.it(("class %s/%s quality %s is %s"):format(tostring(c[1]), tostring(c[2]), tostring(c[3]), c[4]), function()
      local kind, details = Classify.catch({ itemID = id, classID = c[1], subclassID = c[2], quality = c[3] }, ns.Catalog)
      T.eq(kind, c[4])
      T.eq(details.source, "fallback")
      T.eq(type(details.rule), "string")
      T.eq(details.entry, nil)
    end)
  end
end)

T.describe("Classify.catch: where each kind goes (the owner's decision)", function()
  -- docs/design/owner-forks.md#decided-catch-types-2026-12-01: "Fished junk ... becomes placeable
  -- decor"; "Fished coins ... and treasure become collections and treasure decor"; "Tournament or
  -- trophy fish ... get mounted on a trophy wall"; fish live in the tank (docs/design/brief.md).
  -- Quest, reagent and other catches have no decided destination.
  local cases = {
    { 6291, "fish", { "tank" } }, { 6301, "junk", { "decor" } },
    { 286299, "coin", { "collection", "decor" } }, { 21150, "treasure", { "collection", "decor" } },
    { 6292, "trophy", { "trophyWall" } },
    { 16967, "quest", {} }, { 3820, "reagent", {} }, { 20709, "other", {} },
  }
  for _, c in ipairs(cases) do
    T.it(c[2] .. " goes to " .. (#c[3] > 0 and table.concat(c[3], " + ") or "no decided place"), function()
      local kind, details = Classify.catch({ itemID = c[1] }, ns.Catalog)
      T.eq(kind, c[2])
      T.deepEq(details.destinations, c[3])
    end)
  end
end)

T.describe("Classify.catch never crashes on missing or malformed fields", function()
  local cases = {
    { "no record, no catalog", nil, nil, "other" },
    { "no record", nil, "catalog", "other" },
    { "empty record", {}, "catalog", "other" },
    { "non-numeric itemID", { itemID = "not a number" }, "catalog", "other" },
    { "a catalog coin with no catalog and no class data", { itemID = 286299 }, nil, "other" },
    { "a catalog with no index", { itemID = 286299, quality = 0 }, {}, "junk" },
    { "a catalog entry with an undecided kind", { itemID = 286299, quality = 0 }, { byID = { [286299] = { kind = "bogus" } } }, "junk" },
    { "numeric strings", { itemID = 990201, classID = "15", subclassID = "0", quality = "0" }, "catalog", "junk" },
    { "fields of the wrong type", { itemID = {}, classID = {}, subclassID = true, quality = function() end }, "catalog", "other" },
  }
  for _, c in ipairs(cases) do
    T.it(c[1], function()
      local catalog = c[3] == "catalog" and ns.Catalog or c[3]
      local kind, details = Classify.catch(c[2], catalog)
      T.eq(kind, c[4])
      T.truthy(Classify.isKind[kind])
      T.eq(details.kind, kind)
      T.eq(type(details.destinations), "table")
    end)
  end
end)

T.it("loads with no errors", function() T.eq(#ctl.errors, 0) end)
