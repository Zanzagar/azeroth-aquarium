-- Sim/Echo.lua: a wild catch now and then carries the traits of a line that was restocked in the same water.
-- Implements docs/design/owner-forks.md#decided-breeding-2026-12-01. Rules: docs/design/gdd.md:224 (K45), :441 and :605.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...
local ns = {}
for _, f in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Genetics.lua", "Sim/Resident.lua", "Sim/Pity.lua", "Sim/CatchRoll.lua",
  "Sim/Echo.lua", "Data/Constants.lua", "Data/Genes.lua", "Data/Species.lua", "Data/Pages.lua" }) do
  assert(loadfile("AzerothAquarium/" .. f))("AzerothAquarium", ns)
end
local Echo, Genetics, defs = ns.Echo, ns.Genetics, ns.Genes.defs

local SMALLFISH, SQUID = 6291, 13755 -- Data/Species.lua; the squid is a seasonal fish
local TODAY = 20450 -- a server day

-- What a wild fish has here, and what the line has. They differ in every trait, so that each one that was taken shows.
local WILD = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "0", "0" }, bounty2 = { "0", "0" },
  hardiness = { "Delicate", "Delicate" }, temperament = { "Ornery", "Ornery" }, sheen = { "Plain", "Plain" }, mark = { "none", "none" },
  fertility = { "0", "0" }, tempo = { "0", "0" }, water = { "fresh", "fresh" } }
local LINE = { growth1 = { "2", "3" }, growth2 = { "3", "3" }, growth3 = { "1", "3" }, bounty1 = { "1", "2" }, bounty2 = { "2", "2" },
  hardiness = { "Hardy", "Delicate" }, temperament = { "Placid", "Curious" }, sheen = { "Gleam", "Ghost" }, mark = { "Starlit", "Starlit" },
  fertility = { "2", "2" }, tempo = { "1", "2" }, water = { "fresh", "twilight" } }
local WILD_TRAITS, LINE_TRAITS = Genetics.serialize(defs, WILD), Genetics.serialize(defs, LINE)

-- The line's traits as an addon would write them that knows one more kind of the first trait.
local OTHER_TRAITS
do
  local other = ns.Util.deepCopy(defs)
  table.insert(other.loci[1].alleles, "4")
  other.loci[1].effects["4"] = 4
  OTHER_TRAITS = Genetics.serialize(other, LINE)
end

-- A roe that was restocked in Elwynn. with: what is different about it.
local function roe(with)
  local each = { item = SMALLFISH, page = "elwynn", traits = LINE_TRAITS }
  for field, value in pairs(with or {}) do each[field] = value end
  return each
end

-- What ns.CatchRoll knows of a catch in Elwynn.
local function catch(seed, with)
  local each = { item = SMALLFISH, page = "elwynn", genome = WILD, day = TODAY, seed = seed }
  for field, value in pairs(with or {}) do each[field] = value end
  return each
end

local function isSame(pair, other) return pair[1] == other[1] and pair[2] == other[2] end

-- 20,000 catches while there is a line, rolled once for all tests: list = those that took from it, { seed, genome, line }.
local rolled
local function echoes()
  if rolled then return rolled end
  local state = Echo.newState()
  Echo.add(state, roe(), TODAY)
  rolled = { state = state, list = {} }
  for seed = 1, 20000 do
    local genome, line = Echo.apply(state, catch(seed))
    if line then rolled.list[#rolled.list + 1] = { seed = seed, genome = genome, line = line } end
  end
  return rolled
end

T.describe("A restocked roe", function()
  T.it("begins a line of its species on its page, for 30 days", function()
    local state = Echo.newState()
    T.eq(Echo.add(state, roe(), TODAY), true)
    T.deepEq(Echo.lines(state, TODAY), { { item = SMALLFISH, page = "elwynn", left = 30 } })
  end)

  T.it("renews the line of its species and page, which goes to the end of the list and has the newer traits", function()
    local state = Echo.newState()
    Echo.add(state, roe({ page = "mulgore" }), TODAY)
    Echo.add(state, roe(), TODAY)
    Echo.add(state, roe({ item = 6303 }), TODAY)
    Echo.add(state, roe({ traits = WILD_TRAITS }), TODAY + 10)
    T.deepEq(Echo.lines(state, TODAY + 10), { { item = SMALLFISH, page = "mulgore", left = 20 }, { item = 6303, page = "elwynn", left = 20 },
      { item = SMALLFISH, page = "elwynn", left = 30 } })
    local genome = Echo.apply(state, catch(echoes().list[1].seed, { genome = LINE }))
    local newer = 0
    for trait, pair in pairs(genome) do
      if not isSame(pair, LINE[trait]) then
        T.deepEq(pair, WILD[trait], trait)
        newer = newer + 1
      end
    end
    T.eq(newer, 6)
  end)

  T.it("begins at most 20 lines: the 21st takes the place of the oldest", function()
    local state = Echo.newState()
    for item = 990001, 990020 do Echo.add(state, roe({ item = item }), TODAY) end
    Echo.add(state, roe({ item = 990001 }), TODAY) -- renewed, so it is the youngest of the twenty
    T.eq(#Echo.lines(state, TODAY), 20)
    Echo.add(state, roe({ item = 990021 }), TODAY)
    local lines = Echo.lines(state, TODAY)
    T.eq(#lines, 20)
    T.eq(lines[1].item, 990003)
    T.eq(lines[19].item, 990001)
    T.eq(lines[20].item, 990021)
  end)

  -- Each row spoils one thing alone.
  for name, case in pairs({
    ["of a seasonal fish changes nothing"] = { "seasonal", { item = SQUID } },
    ["in water without a page changes nothing"] = { "page" },
    ["with damaged traits changes nothing"] = { "unreadable", { traits = LINE_TRAITS:sub(1, -2) } },
    ["with traits of other definitions changes nothing"] = { "unreadable", { traits = OTHER_TRAITS } },
  }) do
    T.it(name .. ", and says why", function()
      local state, each = Echo.newState(), roe(case[2])
      Echo.add(state, roe(), TODAY)
      local before = ns.Util.deepCopy(state)
      if case[1] == "page" then each.page = nil end
      local ok, why = Echo.add(state, each, TODAY + 1)
      T.eq(ok, nil)
      T.eq(why, case[1])
      T.deepEq(state, before)
    end)
  end
end)

T.describe("A wild catch", function()
  T.it("without a line of its species on its page keeps its genome as it is", function()
    local state = Echo.newState()
    Echo.add(state, roe({ item = 6303 }), TODAY)
    Echo.add(state, roe({ page = "mulgore" }), TODAY)
    for seed = 1, 200 do
      local genome, line = Echo.apply(state, catch(seed))
      T.eq(genome, WILD)
      T.eq(line, nil)
    end
  end)

  T.it("takes traits from its line in 3 % of the rolls", function()
    T.near(#echoes().list / 20000, 0.03, 0.004)
  end)

  T.it("that took from its line has six whole traits of it and the rest of its own, and never its sheen or its mark", function()
    local taken = {}
    for _, echo in ipairs(echoes().list) do
      local count = 0
      for trait, pair in pairs(WILD) do
        if not isSame(echo.genome[trait], pair) then
          T.deepEq(echo.genome[trait], LINE[trait], trait)
          count, taken[trait] = count + 1, (taken[trait] or 0) + 1
        end
      end
      T.eq(count, 6, "traits of the catch with the seed " .. echo.seed)
    end
    T.eq(taken.sheen, nil)
    T.eq(taken.mark, nil)
    -- Each of the ten others is taken as often as any: 6 times in 10.
    local each = 0
    for trait, n in pairs(taken) do
      each = each + 1
      T.near(n / #echoes().list, 0.6, 0.1, trait)
    end
    T.eq(each, 10)
  end)

  T.it("takes from its line on the 30th day after, and no more on the 31st", function()
    local state, seed = echoes().state, echoes().list[1].seed
    T.truthy(select(2, Echo.apply(state, catch(seed, { day = TODAY + 30 }))))
    local genome, line = Echo.apply(state, catch(seed, { day = TODAY + 31 }))
    T.eq(genome, WILD)
    T.eq(line, nil)
  end)

  T.it("says which line it descends from, and changes neither the save nor the genome it was given", function()
    local before = Echo.newState()
    Echo.add(before, roe(), TODAY)
    T.deepEq(echoes().state, before)
    T.deepEq(echoes().list[1].line, { item = SMALLFISH, page = "elwynn", left = 30 })
    T.eq(Genetics.serialize(defs, WILD), WILD_TRAITS)
  end)

  T.it("of a Bloated fish is one of its species", function()
    local state, seed = Echo.newState(), echoes().list[1].seed
    Echo.add(state, roe({ item = 6303 }), TODAY)
    local _, line = Echo.apply(state, catch(seed, { item = 6644 }))
    T.eq(line and line.item, 6303)
  end)

  T.it("in water without a page keeps its genome", function()
    local each = catch(echoes().list[1].seed)
    each.page = nil
    T.eq(Echo.apply(echoes().state, each), WILD)
  end)

  T.it("keeps its genome when nobody can read the line's traits, and the line stays in the save", function()
    local state = Echo.newState()
    Echo.add(state, roe(), TODAY)
    state[1].traits = LINE_TRAITS:sub(1, -2)
    local before = ns.Util.deepCopy(state)
    local genome, line = Echo.apply(state, catch(echoes().list[1].seed))
    T.eq(genome, WILD)
    T.eq(line, nil)
    T.deepEq(state, before)
  end)

  T.it("that took from its line has a genome like any other, and the same one each time", function()
    for i = 1, 20 do
      local echo = echoes().list[i]
      T.eq(Genetics.express(defs, echo.genome).sheen, "Plain")
      T.deepEq(Genetics.deserialize(defs, Genetics.serialize(defs, echo.genome)), echo.genome)
      T.deepEq(Echo.apply(echoes().state, catch(echo.seed)), echo.genome)
    end
  end)

  T.it("takes from its line, and any trait of it, whatever its other rolls give", function()
    for _, purpose in ipairs({ "grade", "genome", "sheen", "lunker", "legendary" }) do -- the streams of ns.CatchRoll
      local sum, low, growth = 0, 0, 0
      for i = 1, 300 do
        local echo = echoes().list[i]
        local first = ns.Rolls.newStream(ns.Rolls.seedFrom(echo.seed, purpose))()
        sum = sum + first
        if first < 0.1 then
          low = low + 1
          if not isSame(echo.genome.growth1, WILD.growth1) then growth = growth + 1 end
        end
      end
      T.near(sum / 300, 0.5, 0.07, "the first draw for the " .. purpose)
      T.near(growth / low, 0.6, 0.25, "the first trait where the draw for the " .. purpose .. " is low")
    end
  end)
end)

T.describe("The list of lines", function()
  T.it("counts the days that are left: 0 on the last one, and then the line is no longer in it", function()
    local state = Echo.newState()
    Echo.add(state, roe(), TODAY)
    Echo.add(state, roe({ page = "mulgore" }), TODAY + 1)
    T.deepEq(Echo.lines(state, TODAY + 30), { { item = SMALLFISH, page = "elwynn", left = 0 }, { item = SMALLFISH, page = "mulgore", left = 1 } })
    T.deepEq(Echo.lines(state, TODAY + 31), { { item = SMALLFISH, page = "mulgore", left = 0 } })
    T.deepEq(Echo.lines(state, TODAY + 32), {})
  end)

  T.it("loses the lines whose days are over when it is pruned, and no other", function()
    local state = Echo.newState()
    Echo.add(state, roe(), TODAY)
    Echo.add(state, roe({ page = "mulgore" }), TODAY)
    Echo.add(state, roe({ page = "durotar" }), TODAY + 1)
    local before = ns.Util.deepCopy(state)
    Echo.prune(state, TODAY + 30)
    T.deepEq(state, before)
    Echo.prune(state, TODAY + 31)
    T.deepEq(state, { before[3] })
  end)
end)

T.describe("The roll of a catch with a line in its water", function()
  local state = Echo.newState()
  Echo.add(state, roe(), TODAY)

  local function factsOf(n) return { character = "First-Last", item = SMALLFISH, time = 1766600000 + n, n = n, map = 1429 } end

  -- The roll of catch number n, and the line it took from.
  local function rollOf(n, pity)
    local facts, line = factsOf(n), nil
    local roll = ns.CatchRoll.roll(facts, pity, function(genome, seed)
      genome, line = Echo.apply(state, { item = facts.item, page = ns.Pages.of(facts.map).id, genome = genome, day = TODAY, seed = seed })
      return genome
    end)
    return roll, line
  end

  -- The numbers of the first twelve catches that take from it. The seed is ns.CatchRoll's, by its header.
  local numbers = {}
  for n = 1, 1000 do
    local facts = factsOf(n)
    local seed = ns.Rolls.seedFrom(facts.character, facts.item, facts.time, n, 0)
    if select(2, Echo.apply(state, catch(seed))) then numbers[#numbers + 1] = n end
    if #numbers == 12 then break end
  end

  T.it("is what it was before but for the traits it took, and a Hardy among them counts for its quality", function()
    local plainPity, pity, moreHardy = ns.Pity.new(), ns.Pity.new(), 0
    T.eq(#numbers, 12)
    for _, n in ipairs(numbers) do
      local plain = ns.CatchRoll.roll(factsOf(n), plainPity)
      local roll, line = rollOf(n, pity)
      T.truthy(line)
      T.deepEq(pity, plainPity)
      for _, field in ipairs({ "item", "grade", "w", "sheen", "lunker", "home" }) do T.eq(roll[field], plain[field], field) end
      local was, is = Genetics.deserialize(defs, plain.traits), Genetics.deserialize(defs, roll.traits)
      T.deepEq({ is.mark, is.sheen }, { was.mark, was.sheen })
      T.eq(roll.score - plain.score, (roll.hardy and 1 or 0) - (plain.hardy and 1 or 0))
      if roll.hardy and not plain.hardy then moreHardy = moreHardy + 1 end
    end
    T.truthy(moreHardy > 0, "none became Hardy")
  end)

  T.it("is what it was before when it takes nothing", function()
    for n = 1, 12 do
      local pity, plainPity = ns.Pity.new(), ns.Pity.new()
      local roll, line = rollOf(n, pity)
      T.eq(line, nil)
      T.deepEq(roll, ns.CatchRoll.roll(factsOf(n), plainPity))
      T.deepEq(pity, plainPity)
    end
  end)

  T.it("is a Legendary when that is due, whatever it took", function()
    for _, n in ipairs(numbers) do
      local pity = { legendary = 4999 * 8 } -- K15: within 5,000 catches
      local roll, line = rollOf(n, pity)
      T.truthy(line)
      T.eq(roll.q, 5)
      T.eq(pity.legendary, 0)
    end
  end)
end)

T.describe("The repair of the lines", function()
  local function saved(with)
    local line = { item = SMALLFISH, page = "elwynn", traits = LINE_TRAITS, untilDay = TODAY + 30 }
    for field, value in pairs(with or {}) do line[field] = value end
    return line
  end

  T.it("leaves sound ones alone, also those that this version of the addon does not know", function()
    local state = { saved(), saved({ page = "a later page" }), saved({ item = 990001, later = "a field of a later rung" }) }
    local before = ns.Util.deepCopy(state)
    T.deepEq(Echo.repair(state), {})
    T.deepEq(state, before)
    T.deepEq(Echo.repair(Echo.newState()), {})
  end)

  T.it("drops one that nobody can use, says why, and keeps the others in their order", function()
    for _, case in ipairs({
      { 7, "damaged" }, { "a word", "damaged" }, { saved({ item = "6291" }), "damaged" }, { saved({ item = 0 }), "damaged" }, { saved({ item = 1.5 }), "damaged" },
      { saved({ page = 7 }), "damaged" }, { saved({ untilDay = "soon" }), "damaged" }, { saved({ untilDay = -1 }), "damaged" },
      { saved({ untilDay = math.huge }), "damaged" }, { saved({ untilDay = 0.5 }), "damaged" }, { saved({ traits = 7 }), "not a string" },
      { saved({ item = SQUID }), "its fish makes no line" }, { saved({ item = 6644 }), "its fish makes no line" }, -- 6644: Bloated, never a species
      { saved({ traits = OTHER_TRAITS }), "written for different gene definitions" },
    }) do
      local first, last = saved({ page = "mulgore" }), saved({ page = "durotar" })
      local state = { first, case[1], last }
      T.deepEq(Echo.repair(state), { "echo.2 was dropped: " .. case[2] })
      T.deepEq(state, { saved({ page = "mulgore" }), saved({ page = "durotar" }) })
    end
  end)

  T.it("closes gaps, and drops what stands beside the list", function()
    local state = { [2] = saved({ untilDay = TODAY + 1 }), [3] = 7, [5] = saved({ page = "mulgore" }),
      [0] = saved({ page = "westfall" }), [1.5] = saved(), note = saved({ page = "durotar" }), [true] = 1 }
    T.deepEq(Echo.repair(state), { "echo.true was dropped: damaged", "echo.note was dropped: damaged", "echo.3 was dropped: damaged",
      "echo.1.5 was dropped: damaged", "echo.0 was dropped: damaged" })
    T.deepEq(state, { saved({ untilDay = TODAY + 1 }), saved({ page = "mulgore" }) })
  end)

  T.it("keeps the newest where a species and page are there twice, and the newest 20", function()
    local state = { saved({ untilDay = TODAY }), saved({ page = "mulgore" }), saved() }
    T.deepEq(Echo.repair(state), { "echo.1 was dropped: a newer one is there" })
    T.deepEq(state, { saved({ page = "mulgore" }), saved() })

    state = {}
    for i = 1, 22 do state[i] = saved({ item = 990000 + i }) end
    T.deepEq(Echo.repair(state), { "echo.2 was dropped: too many", "echo.1 was dropped: too many" })
    T.eq(#state, 20)
    T.eq(state[1].item, 990003)
    T.eq(state[20].item, 990022)
  end)
end)
