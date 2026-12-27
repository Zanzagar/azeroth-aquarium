-- Sim/Chamber.lua and Data/Chambers.lua: the five chambers, their deeds by Keeper level, keys and paid tiers
-- (docs/design/brief.md#decided-level-progression-2026-12-01; K26 is docs/design/gdd.md:205, K108 is
-- docs/design/keepers-path.md:321, and kp below is that file).
-- Evidence tier: stub-verified. Pure arithmetic held against the document; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Core/Util.lua", "Sim/Aquarium.lua", "Sim/Chamber.lua", "Data/Constants.lua", "Data/Chambers.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Aquarium, Chamber = ns.Aquarium, ns.Chamber

T.describe("The list of chambers", function()
  -- gdd.md:488-494 is the table: the tabs' order and each one's water.
  T.it("has the five of them in the order of the tabs, each with its water", function()
    local list = {}
    for i, row in ipairs(ns.Chambers.rows) do
      list[i] = row.id .. ": " .. row.name .. ", " .. row.water
      T.eq(ns.Chambers.byID[row.id], row)
    end
    T.deepEq(list, { "brook: Brookwater, fresh", "saltreach: Saltreach, salt", "grotto: Twilight Grotto, twilight",
      "wildwater: Wildwater Basin, wild", "court: Tidal Court, court" })
  end)

  T.it("has the frames of Brookwater with the levels they go on sale at", function()
    T.deepEq(ns.Chambers.byID.brook.tiers, { { slots = 4, cost = 0, level = 1 }, { slots = 6, cost = 300, level = 1 },
      { slots = 8, cost = 900, level = 4 }, { slots = 10, cost = 4200, level = 7 }, { slots = 12, cost = 11200, level = 12 } })
    T.eq(ns.Chambers.byID.brook.deed, nil)
  end)
end)

-- What a caller passes in: a Keeper of this level without Glimmer, a key or a talent, with any field changed.
local function ctx(level, changes)
  local c = { level = level, glimmer = 0, wildSpecies = 0, wcClear = false, tournamentFish = 0, trophies = 0, builder = nil }
  for field, value in pairs(changes or {}) do c[field] = value end
  return c
end

-- The keys as gdd.md:205 words them, each way with what it asks.
local WILD_KEY = { { what = "wcClear", count = 1 }, { what = "wildSpecies", count = 3 } }
local COURT_KEY = { { what = "tournamentFish", count = 1 }, { what = "trophies", count = 5 } }

local function is(id, c, status, need)
  local got, gotNeed = Chamber.status(id, c)
  T.eq(got, status, id .. " at level " .. c.level)
  T.deepEq(gotNeed, need, id .. " at level " .. c.level)
end

T.describe("A chamber's deed", function()
  T.it("is not needed for Brookwater, which is there from the start", function() is("brook", ctx(1), "open") end)

  T.it("comes at level 10 for Saltreach and at 20 for the Twilight Grotto", function()
    is("saltreach", ctx(9), "locked", { level = 10 })
    is("saltreach", ctx(10), "open")
    is("grotto", ctx(19), "locked", { level = 20 })
    is("grotto", ctx(20), "open")
  end)

  T.it("comes at level 25 for the Wildwater Basin, and waits there for its key", function()
    is("wildwater", ctx(24), "locked", { level = 25, key = WILD_KEY })
    is("wildwater", ctx(24, { wcClear = true }), "locked", { level = 25 })
    is("wildwater", ctx(25), "key", { key = WILD_KEY })
    is("wildwater", ctx(50), "key", { key = WILD_KEY })
  end)

  T.it("opens the Wildwater Basin after a Wailing Caverns clear or three wild-water species", function()
    is("wildwater", ctx(25, { wcClear = true }), "open")
    is("wildwater", ctx(25, { wildSpecies = 2 }), "key", { key = WILD_KEY })
    is("wildwater", ctx(25, { wildSpecies = 3 }), "open")
  end)

  T.it("comes at level 30 for the Tidal Court without a key", function()
    is("court", ctx(29), "key", { key = COURT_KEY, orLevel = 30 })
    is("court", ctx(30), "open")
  end)

  T.it("comes at level 20 for the Tidal Court with a tournament fish or five trophies", function()
    is("court", ctx(19), "locked", { level = 20, key = COURT_KEY, orLevel = 30 })
    is("court", ctx(19, { trophies = 5 }), "locked", { level = 20 })
    is("court", ctx(20), "key", { key = COURT_KEY, orLevel = 30 })
    is("court", ctx(20, { tournamentFish = 1 }), "open")
    is("court", ctx(20, { trophies = 4 }), "key", { key = COURT_KEY, orLevel = 30 })
    is("court", ctx(20, { trophies = 5 }), "open")
  end)
end)

local function granted(old, new, c) return table.concat(Chamber.grants(old, new, c), " ") end
local function opened(aq, c) return table.concat(Chamber.open(aq, c), " ") end

T.describe("A level-up's deeds", function()
  T.it("are those whose level it reaches, and no other level has one", function()
    local deeds = {}
    for level = 2, 50 do
      for _, id in ipairs(Chamber.grants(level - 1, level, ctx(level, { wcClear = true }))) do deeds[#deeds + 1] = level .. " " .. id end
    end
    T.deepEq(deeds, { "10 saltreach", "20 grotto", "25 wildwater", "30 court" })
  end)

  T.it("are all of them for a Keeper who passes several levels at once", function()
    T.eq(granted(9, 20, ctx(20)), "saltreach grotto")
    T.eq(granted(1, 50, ctx(50, { wildSpecies = 3 })), "saltreach grotto wildwater court")
  end)

  T.it("leave out one whose key is missing", function()
    T.eq(granted(24, 25, ctx(25)), "")
    T.eq(granted(19, 20, ctx(20, { trophies = 5 })), "grotto court")
    T.eq(granted(29, 30, ctx(30, { trophies = 5 })), "", "it came at 20")
  end)
end)

T.describe("Opening the chambers whose deed is here", function()
  -- living-barrel.md:27 has the shape: the floor and the half mote are what Sim/Motes.lua sheds into.
  T.it("saves each with its two free slots, and an empty floor of its own", function()
    local aq = Aquarium.new()
    T.eq(opened(aq, ctx(9)), "")
    T.deepEq(aq, Aquarium.new())
    T.eq(opened(aq, ctx(20)), "saltreach grotto")
    T.deepEq(aq.chambers, { brook = { level = 1, floor = 0, half = 0 }, saltreach = { level = 0, floor = 0, half = 0 },
      grotto = { level = 0, floor = 0, half = 0 } })
    aq.chambers.grotto.floor = 5
    T.eq(aq.chambers.saltreach.floor, 0, "a table of its own")
  end)

  -- kp:213: "Nothing expires".
  T.it("gives an account past level 30 every deed whose key it has, and the last one when its key comes", function()
    local aq = Aquarium.new()
    T.eq(opened(aq, ctx(34)), "saltreach grotto court")
    T.eq(opened(aq, ctx(34)), "", "asked twice")
    T.eq(opened(aq, ctx(34, { wildSpecies = 3 })), "wildwater", "with its key")
    T.eq(opened(aq, ctx(34, { wildSpecies = 3 })), "", "asked twice")
  end)

  T.it("changes nothing in a chamber that is open already, not even without its key", function()
    local aq = Aquarium.new()
    T.eq(opened(aq, ctx(20, { tournamentFish = 1 })), "saltreach grotto court")
    aq.chambers.court = { level = 2, floor = 7, half = 1 }
    T.eq(opened(aq, ctx(20)), "")
    T.eq(opened(aq, ctx(30)), "")
    T.deepEq(aq.chambers.court, { level = 2, floor = 7, half = 1 })
  end)
end)

-- K26's tiers (gdd.md:205), typed from the document: slots and Glimmer. Brookwater's first frame is there from the start.
local TIERS = {
  brook = { { 4, 0 }, { 6, 300 }, { 8, 900 }, { 10, 4200 }, { 12, 11200 } },
  saltreach = { { 6, 8400 }, { 8, 16800 }, { 10, 28000 }, { 12, 42000 } },
  grotto = { { 4, 33600 }, { 6, 50400 }, { 8, 70000 } },
  wildwater = { { 4, 33600 }, { 6, 50400 }, { 8, 70000 } },
  court = { { 4, 42000 }, { 6, 56000 }, { 8, 78400 } },
}
local LATER = { "saltreach", "grotto", "wildwater", "court" }

T.describe("What a chamber holds", function()
  T.it("is two fish with its deed alone, then what its tier says", function()
    for id, tiers in pairs(TIERS) do
      if id ~= "brook" then T.eq(Chamber.capacity(id, 0), 2, id) end
      for tier, row in ipairs(tiers) do T.eq(Chamber.capacity(id, tier), row[1], id .. " " .. tier) end
    end
  end)

  -- gdd.md:496.
  T.it("is 48 fish in all when every tier is full", function()
    local sum = 0
    for id, tiers in pairs(TIERS) do sum = sum + Chamber.capacity(id, #tiers) end
    T.eq(sum, 48)
  end)

  T.it("is nothing while it is closed", function() T.eq(Chamber.capacity("saltreach", nil), 0) end)
end)

local RICH = 1000000
-- A Keeper with both keys, and all the Glimmer it takes.
local function rich(level, changes)
  local c = ctx(level, { glimmer = RICH, wcClear = true, tournamentFish = 1 })
  for field, value in pairs(changes or {}) do c[field] = value end
  return c
end

T.describe("The next tier of a chamber", function()
  T.it("is the one after the present, up to the last", function()
    for _, id in ipairs(LATER) do
      local aq = Aquarium.new()
      Chamber.open(aq, rich(50))
      for tier, row in ipairs(TIERS[id]) do
        local offer = Chamber.next(aq, id, rich(50))
        T.eq(offer.tier, tier, id)
        T.eq(offer.slots, row[1], id .. " " .. tier)
        T.eq(offer.cost, row[2], id .. " " .. tier)
        aq.chambers[id].level = tier
      end
      local none, why = Chamber.next(aq, id, rich(50))
      T.eq(none, nil, id)
      T.eq(why, "max", id)
    end
  end)

  T.it("asks for no more than the level its deed can come at", function()
    local levels = { saltreach = 10, grotto = 20, wildwater = 25, court = 20 }
    for _, id in ipairs(LATER) do T.eq(Chamber.next(Aquarium.new(), id, rich(50)).level, levels[id], id) end
  end)

  T.it("is not on offer before the deed is here, and the reason is the deed's own", function()
    local none, why = Chamber.next(Aquarium.new(), "saltreach", rich(9))
    T.eq(none, nil)
    T.eq(why, "locked")
    none, why = Chamber.next(Aquarium.new(), "wildwater", ctx(25))
    T.eq(none, nil)
    T.eq(why, "key")
  end)

  T.it("stays on offer in a chamber that is open, without its key", function()
    local aq = Aquarium.new()
    Chamber.open(aq, ctx(20, { tournamentFish = 1 }))
    T.deepEq(Chamber.next(aq, "court", ctx(20)), { tier = 1, slots = 4, cost = 42000, level = 20 })
  end)

  T.it("is Brookwater's next frame, as Living Barrel sells it", function()
    local aq = Aquarium.new()
    local levels = { 1, 1, 4, 7, 12 }
    for tier = 2, 5 do
      T.deepEq(Chamber.next(aq, "brook", ctx(1)),
        { tier = tier, slots = TIERS.brook[tier][1], cost = TIERS.brook[tier][2], level = levels[tier] })
      aq.chambers.brook.level = tier
    end
    local none, why = Chamber.next(aq, "brook", rich(50))
    T.eq(none, nil)
    T.eq(why, "max")
  end)
end)

-- A resident as living-barrel.md:43 shapes it. w tells one from another.
local function fish(w, at)
  return { item = 990001, at = at, grade = 3, w = w, q = 1, traits = "synthetic", stage = 3, careSec = 0, fedUntil = 1200,
    makeUntil = 0, acc = 0, flags = 0, origin = { map = 37, ts = 1766000000, n = 7, who = 0 } }
end

-- An aquarium with every chamber open and fish in two of them.
local function lived()
  local aq = Aquarium.new()
  Chamber.open(aq, rich(50))
  aq.chambers.saltreach.floor, aq.chambers.saltreach.half = 12, 1
  aq.nextId = 5
  aq.residents = { [1] = fish(101, "saltreach"), [2] = fish(102, "brook"), [4] = fish(104, "saltreach") }
  return aq
end

-- A purchase that is refused for this reason and changes nothing, neither in the aquarium nor in what the caller passed.
local function refused(aq, id, c, reason)
  local before, passed = ns.Util.deepCopy(aq), ns.Util.deepCopy(c)
  local cost, why = Chamber.buy(aq, id, c)
  T.eq(cost, nil, id)
  T.eq(why, reason, id)
  T.deepEq(aq, before, id)
  T.deepEq(c, passed, id)
end

T.describe("Buying a tier", function()
  -- milestone-readiness.md:33: "Preserve resident identity and order".
  T.it("costs what was on offer and changes nothing but the chamber's tier", function()
    for _, id in ipairs({ "brook", "saltreach", "grotto", "wildwater", "court" }) do
      local aq, expected, c = lived(), lived(), rich(50)
      local first = id == "brook" and 2 or 1
      T.eq(Chamber.buy(aq, id, c), TIERS[id][first][2], id)
      expected.chambers[id].level = first
      T.deepEq(aq, expected, id)
      T.deepEq(c, rich(50), id .. ": the caller pays")
    end
  end)

  T.it("goes one tier at a time, in order, and ends at the last", function()
    for id, tiers in pairs(TIERS) do
      local aq = lived()
      for tier = id == "brook" and 2 or 1, #tiers do
        T.eq(Chamber.buy(aq, id, rich(50)), tiers[tier][2], id .. " " .. tier)
        T.eq(aq.chambers[id].level, tier, id)
      end
      refused(aq, id, rich(50), "max")
    end
  end)

  T.it("is refused for want of Glimmer or of a level, and then nothing has changed", function()
    local cases = {
      { "saltreach", rich(10, { glimmer = 8399 }), "glimmer" },
      { "saltreach", rich(9), "locked", Aquarium.new() },
      { "wildwater", rich(25, { wcClear = false }), "key", Aquarium.new() },
      { "court", rich(19), "keeper" }, -- open already, in a save whose Keeper fell back
      { "brook", rich(1, { glimmer = 299 }), "glimmer" },
    }
    for _, case in ipairs(cases) do
      refused(case[4] or lived(), case[1], case[2], case[3])
    end
  end)

  T.it("takes the last Glimmer there is, and the first level there is", function()
    T.eq(Chamber.buy(lived(), "saltreach", rich(10, { glimmer = 8400 })), 8400)
    T.eq(Chamber.buy(lived(), "brook", rich(1, { glimmer = 300 })), 300)
  end)

  -- gdd.md:205: "its Glass Tank, Reef Tank and Grand Basin frames go on sale at Keeper 4 / 7 / 12".
  T.it("waits for Brookwater's levels 4, 7 and 12", function()
    for level, keeper in pairs({ [3] = 4, [4] = 7, [5] = 12 }) do
      local aq = Aquarium.new()
      aq.chambers.brook.level = level - 1
      refused(aq, "brook", rich(keeper - 1), "keeper")
      T.eq(Chamber.buy(aq, "brook", rich(keeper)), TIERS.brook[level][2])
      T.eq(aq.chambers.brook.level, level)
    end
  end)

  T.it("opens a chamber on the way whose deed is here and was not opened yet", function()
    local aq = Aquarium.new()
    T.eq(Chamber.buy(aq, "saltreach", rich(10)), 8400)
    T.deepEq(aq.chambers.saltreach, { level = 1, floor = 0, half = 0 })
  end)
end)

-- kp:204: "Shrewd Builder: chamber upgrades −2.5 % a rank (2)". ns.Talents.effects gives the amount.
T.describe("Shrewd Builder", function()
  local function price(id, tier, builder, glimmer)
    local aq = lived()
    aq.chambers[id].level = tier - 1
    return Chamber.buy(aq, id, rich(50, { builder = builder, glimmer = glimmer or RICH }))
  end

  T.it("takes 2.5 % off a tier for each rank", function()
    T.eq(price("saltreach", 1, -0.025), 8190)
    T.eq(price("saltreach", 1, -0.05), 7980)
    T.eq(price("court", 3, -0.05), 74480)
    T.eq(price("brook", 5, -0.05), 10640, "Brookwater's frames too")
  end)

  T.it("rounds a price down, and never one that is whole already", function()
    T.eq(price("brook", 2, -0.025), 292)
    T.eq(price("brook", 3, -0.025), 877)
    for id, tiers in pairs(TIERS) do
      for tier, row in ipairs(tiers) do
        for rank = 1, 2 do
          local exact = row[2] * (40 - rank) -- in fortieths
          if exact > 0 then T.eq(price(id, tier, -0.025 * rank), (exact - exact % 40) / 40, id .. " " .. tier) end
        end
      end
    end
  end)

  T.it("is the price that the offer shows and the Glimmer that it takes", function()
    T.eq(Chamber.next(lived(), "saltreach", rich(50, { builder = -0.05 })).cost, 7980)
    T.eq(Chamber.next(lived(), "brook", rich(50, { builder = -0.05 })).cost, 285)
    T.eq(price("saltreach", 1, -0.05, 7980), 7980)
    refused(Aquarium.new(), "saltreach", rich(10, { builder = -0.05, glimmer = 7979 }), "glimmer")
    refused(lived(), "saltreach", rich(50, { builder = -0.05, glimmer = 7979 }), "glimmer")
    local aq = Aquarium.new()
    refused(aq, "brook", rich(1, { builder = -0.05, glimmer = 284 }), "glimmer")
    T.eq(Chamber.buy(aq, "brook", rich(1, { builder = -0.05, glimmer = 285 })), 285)
    T.eq(aq.chambers.brook.level, 2, "the frame itself")
  end)
end)

-- In the manner of ns.Aquarium.repair, which comes first and sees to Brookwater: living-barrel.md section 7, "No repair
-- grants anything by itself".
T.describe("The repair of the later chambers", function()
  local function checked() return true end

  T.it("finds nothing wrong in a sound save, whoever saved it", function()
    local aq = lived()
    aq.chambers.saltreach.level, aq.chambers.grotto.level = 4, 3
    aq.chambers.grotto.decor = { { id = 990001, x = 1, y = 2, layer = 1 } }
    aq.chambers.shore = { level = "a later rung's own" }
    local before = ns.Util.deepCopy(aq)
    T.deepEq(Chamber.repair(aq), {})
    T.deepEq(aq, before)
    T.deepEq(Aquarium.repair(aq, checked), {})
    T.deepEq(aq, before)
  end)

  T.it("opens none that is not open", function()
    local aq = Aquarium.new()
    T.deepEq(Chamber.repair(aq), {})
    T.deepEq(aq, Aquarium.new())
  end)

  T.it("leaves Brookwater to the other repair, whose first frame is 1", function()
    local aq = Aquarium.new()
    aq.chambers.brook.level = -1
    T.deepEq(Chamber.repair(aq), {})
    T.eq(aq.chambers.brook.level, -1)
    T.eq(#Aquarium.repair(aq, checked), 1)
    T.eq(aq.chambers.brook.level, 1)
  end)

  T.it("puts a damaged number back to the least, and leaves the rest of the chamber", function()
    for field, values in pairs({ level = { "x", -1, 0.5, 5, 0 / 0 }, floor = { false, -1, 0.5, 2 ^ 53 }, half = { {}, -1, 0.5, 2 } }) do
      for _, value in ipairs(values) do
        local aq = lived()
        aq.chambers.saltreach = { level = 2, floor = 9, half = 1, theme = "kept" }
        aq.chambers.saltreach[field] = value
        local expected = { level = 2, floor = 9, half = 1, theme = "kept" }
        expected[field] = 0
        T.deepEq(Chamber.repair(aq), { "aquarium.chambers.saltreach." .. field .. " was damaged: now 0" })
        T.deepEq(aq.chambers.saltreach, expected)
      end
    end
    local aq = lived()
    aq.chambers.court.level = 4 -- one more than it has
    T.deepEq(Chamber.repair(aq), { "aquarium.chambers.court.level was damaged: now 0" })
    aq.chambers.court.half = nil
    T.deepEq(Chamber.repair(aq), { "aquarium.chambers.court.half was damaged: now 0" })
    T.deepEq(aq.chambers.court, Chamber.newState())
  end)

  T.it("drops a chamber that is no table, and only a deed that is here opens it again", function()
    local aq = lived()
    aq.chambers.grotto, aq.chambers.wildwater = 7, false
    T.deepEq(Chamber.repair(aq), { "aquarium.chambers.grotto was damaged: dropped",
      "aquarium.chambers.wildwater was damaged: dropped" })
    T.eq(aq.chambers.grotto, nil)
    T.eq(aq.chambers.wildwater, nil)
    T.eq(opened(aq, ctx(25)), "grotto", "the Basin's key is missing")
    T.deepEq(aq.chambers.grotto, { level = 0, floor = 0, half = 0 })
  end)
end)
