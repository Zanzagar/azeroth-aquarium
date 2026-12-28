-- Sim/Legends.lua: rumours from innkeepers, and the trail to a page's Legend
-- (docs/design/owner-forks.md#decided-beyond-fishing-2026-12-01; the rules are docs/design/gdd.md:191, :219, :243, :465-468 and :555).
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local function load()
  local ns = {}
  for _, file in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Pity.lua", "Sim/Codex.lua", "Sim/Talents.lua", "Sim/Legends.lua",
    "Data/Constants.lua", "Data/Talents.lua", "Data/Species.lua", "Data/Pages.lua" }) do
    assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
  end
  return ns
end
local ns = load()
local Legends = ns.Legends

local SEED = 2718281828 -- a made-up account seed

-- A page as the caller describes it: visited, with nothing missing, unless `with` says otherwise. id: one of ns.Pages.
local function page(id, with)
  local row = { id = id, skill = ns.Pages.byID[id].skill, stars = 0, visited = true, missing = {} }
  for field, value in pairs(with or {}) do row[field] = value end
  return row
end

local function ctx(pages, with)
  local c = { level = 15, seed = SEED, pages = pages }
  for field, value in pairs(with or {}) do c[field] = value end
  return c
end

-- What ns.Talents.effects gives for these ranks, once every rung has shipped.
local function talents(ranks) return ns.Talents.effects(ranks, 7) end

-- The one Legend that has a name yet (docs/design/gdd.md:465).
local BRIGHTSCALE = { item = 6291, name = "Old Brightscale" }

-- A page whose trail only waits for its sign.
local function ready(id, with)
  local row = page(id, { stars = 2, legend = BRIGHTSCALE })
  for field, value in pairs(with or {}) do row[field] = value end
  return row
end

-- A rumour as "990001 in elwynn", and a Legend's as "the Legend of elwynn".
local function told(rumour)
  if not rumour then return "nothing" end
  return rumour.legend and "the Legend of " .. rumour.page or rumour.item .. " in " .. rumour.page
end

-- So many visits to an inn, one after the other: what each brought.
local function visits(state, times, c)
  local out = {}
  for i = 1, times do out[i] = told(Legends.visit(state, c)) end
  return out
end

-- Two answers whose own order is left to chance.
local function inOrder(a, b) return a < b and { a, b } or { b, a } end

-- A state with these rumours, each as { item, page }, or { item, page, true } for a Legend's.
local function holding(...)
  local state = Legends.newState()
  for i, row in ipairs({ ... }) do state.codex.rumours[i] = { item = row[1], page = row[2], legend = row[3] == true } end
  return state
end

-- The rumours that hold, the oldest first.
local function names(state)
  local out = {}
  for i, rumour in ipairs(state.codex.rumours) do out[i] = told(rumour) end
  return table.concat(out, ", ")
end

T.describe("An inn visit", function()
  T.it("brings a rumour of a missing fish and its waters while fewer than three hold", function()
    local state, c = Legends.newState(), ctx({ page("elwynn", { missing = { 990001 } }), page("westfall", { missing = { 990002 } }),
      page("duskwood", { missing = { 990003, 990004 } }) })
    local got = visits(state, 4, c)
    T.eq(got[4], "nothing", "the fourth")
    local waters = { ["990001 in elwynn"] = 1, ["990002 in westfall"] = 1, ["990003 in duskwood"] = 1, ["990004 in duskwood"] = 1 }
    for i = 1, 3 do
      T.eq(waters[got[i]], 1, got[i])
      waters[got[i]] = nil -- never the same one twice
    end
  end)

  T.it("brings one more for each rank of Tall Tales", function()
    local many = ctx({ page("elwynn", { missing = { 990001, 990002, 990003, 990004, 990005, 990006, 990007 } }) })
    for rank, holds in pairs({ [0] = 3, 4, 5, 6 }) do
      many.talents = talents({ tallTales = rank })
      local got = visits(Legends.newState(), 7, many)
      T.truthy(got[holds] ~= "nothing", rank .. " ranks hold " .. holds)
      for i = holds + 1, 7 do T.eq(got[i], "nothing", rank .. " ranks, visit " .. i) end
    end
  end)

  T.it("takes nothing back when the ranks of Tall Tales go", function()
    local state, c = Legends.newState(), ctx({ page("elwynn", { missing = { 990001, 990002, 990003, 990004, 990005 } }) })
    c.talents = talents({ tallTales = 1 })
    visits(state, 4, c)
    c.talents = nil
    T.eq(visits(state, 1, c)[1], "nothing")
    T.eq(#state.codex.rumours, 4)
  end)

  T.it("names a fish once, even one that several waters lack", function()
    local state = Legends.newState()
    local got = visits(state, 3, ctx({ page("elwynn", { missing = { 990001 } }), page("westfall", { missing = { 990001 } }) }))
    T.truthy(got[1] ~= "nothing")
    T.deepEq({ got[2], got[3] }, { "nothing", "nothing" })
  end)

  T.it("brings nothing when no fish is missing, and the visit still counts", function()
    local state = Legends.newState()
    T.deepEq(visits(state, 2, ctx({ page("elwynn") })), { "nothing", "nothing" })
    T.eq(state.codex.visits, 2)
    T.deepEq(state.codex.rumours, {})
  end)

  -- docs/design/consolidation.md:410: a veteran whose old captures fill the Codex gets no rumour of a fish.
  T.it("names no fish that the Codex has from elsewhere, or from the old captures", function()
    local state = Legends.newState()
    state.codex.species = { [990001] = { n = 1, live = 0 }, [990002] = { n = 3, live = 3 }, [990003] = { n = 0, live = 0 } }
    T.deepEq(visits(state, 2, ctx({ page("elwynn", { missing = { 990001, 990002, 990003 } }) })), { "990003 in elwynn", "nothing" })
  end)

  T.it("speaks of the waters that the account has visited first", function()
    for seed = 1, 20 do
      local got = visits(Legends.newState(), 3, ctx({ page("elwynn", { missing = { 990001, 990002, 990003 }, visited = false }),
        page("westfall", { missing = { 990004 } }), page("duskwood", { missing = { 990005 } }) }, { seed = seed }))
      T.truthy(got[3]:find(" in elwynn$"), "the others come last, seed " .. seed)
      T.deepEq(inOrder(got[1], got[2]), { "990004 in westfall", "990005 in duskwood" }, "seed " .. seed)
    end
    local unsaid = { id = "elwynn", skill = 1, stars = 0, missing = { 990001 } }
    T.deepEq(visits(Legends.newState(), 2, ctx({ unsaid, page("westfall", { missing = { 990004 } }) })),
      { "990004 in westfall", "990001 in elwynn" })
  end)

  T.it("depends on the account's seed and on the number of the visit alone", function()
    local missing = {}
    for i = 1, 25 do missing[i] = 990000 + i end
    local function first(seed, before)
      local state = Legends.newState()
      state.codex.visits = before
      return told(Legends.visit(state, ctx({ page("elwynn", { missing = missing }) }, { seed = seed })))
    end
    T.eq(first(SEED, 0), first(SEED, 0))
    local bySeed, byVisit = {}, {}
    for i = 0, 199 do
      bySeed[first(1000 + i, 0)], byVisit[first(SEED, i)] = true, true
    end
    for i = 1, 25 do -- each has a chance: 200 draws miss one of 25 with a probability of 0.0003
      T.truthy(bySeed[990000 + i .. " in elwynn"], "by the seed: " .. i)
      T.truthy(byVisit[990000 + i .. " in elwynn"], "by the visit: " .. i)
    end
  end)

  -- Most of the fish lists are leads (docs/research/forever-fishing.md:16), so a page stops asking for a fish that nobody finds there
  -- (docs/design/gdd.md:240). Three rumours of such fish must not end all rumours, a Legend's sign among them.
  T.it("gives no place to a rumour whose waters have given its fish up, and the rumour holds all the same", function()
    local state, elwynn = Legends.newState(), page("elwynn", { missing = { 990001, 990002, 990003 } })
    local c = ctx({ elwynn, ready("westfall", { stars = 1 }), page("duskwood", { missing = { 990004 }, visited = false }) })
    visits(state, 3, c)
    c.pages[2].stars = 2
    T.eq(visits(state, 1, c)[1], "nothing", "all three stand")
    elwynn.missing = { state.codex.rumours[2].item, state.codex.rumours[3].item }
    T.eq(visits(state, 1, c)[1], "the Legend of westfall")
    T.eq(#state.codex.rumours, 4)
    T.eq(visits(state, 1, c)[1], "nothing", "three stand again")
    T.eq(#state.codex.rumours, 4)
  end)

  T.it("names such a fish again when other waters lack it too, in place of the old rumour", function()
    local state = Legends.newState()
    visits(state, 1, ctx({ page("elwynn", { missing = { 990001 } }) }))
    local c = ctx({ page("elwynn"), page("westfall", { missing = { 990001 } }) })
    T.deepEq(visits(state, 2, c), { "990001 in westfall", "nothing" })
    T.deepEq(state.codex.rumours, { { item = 990001, page = "westfall", legend = false } })
  end)

  T.it("counts a rumour of waters that the caller does not describe", function()
    local state = Legends.newState()
    visits(state, 3, ctx({ page("elwynn", { missing = { 990001, 990002, 990003 } }) }))
    T.eq(visits(state, 1, ctx({ page("westfall", { missing = { 990001, 990004 } }) }))[1], "nothing")
  end)

  -- docs/design/gdd.md:302: "A species you lack gets an innkeeper rumour instead". Raw Whimsyfin stands only among the other fish of
  -- Redridge, for which no star asks (Data/Pages.lua).
  T.it("speaks of a page's other fish when no page asks for one that the Codex lacks", function()
    local function rows()
      return { page("duskwood", { also = { 990005 }, visited = false }), page("redridge", { also = ns.Pages.byID.redridge.also }),
        page("elwynn", { missing = { 990001 } }), page("westfall", { missing = { 990002 }, visited = false }) }
    end
    local state, c = Legends.newState(), ctx(rows(), { talents = talents({ tallTales = 3 }) })
    T.deepEq(visits(state, 5, c), { "990001 in elwynn", "990002 in westfall", "251524 in redridge", "990005 in duskwood", "nothing" })
    state = Legends.newState()
    local got = visits(state, 4, ctx({ page("redridge", { also = { 251524, 990005, 990006, 990007 } }) }))
    T.truthy(got[3] ~= "nothing")
    T.eq(got[4], "nothing", "they take places like any other")
  end)

  -- docs/design/gdd.md:463: 150 catches there found none, so an innkeeper would send the player to waters that do not have it.
  T.it("names no fish that its page has given up", function()
    local codex = ns.Codex.new()
    for i = 1, 150 do ns.Codex.record(codex, { item = 21071, grade = 1, q = 1, w = 9 }, { map = 1432, ts = i, who = 1 }, true) end
    local loch = page("lochmodan", { missing = ns.Codex.missing(codex, "lochmodan"), also = ns.Pages.byID.lochmodan.also })
    T.deepEq(visits(Legends.newState(), 1, ctx({ loch })), { "nothing" })
  end)

  T.it("names no seasonal fish, which has no reward to double", function()
    T.deepEq(visits(Legends.newState(), 1, ctx({ page("azshara", { also = { 13755, 13756 } }) })), { "nothing" })
  end)

  -- ns.Codex.missing gives nil for a page of a later version, whose rumour the save still holds.
  T.it("goes on beside a page of a later version", function()
    local state, later = holding({ 990009, "i48" }), { id = "i48", stars = 0, visited = true }
    local c = ctx({ later, page("elwynn", { missing = { 990001, 990002, 990003 } }) })
    local got = visits(state, 3, c)
    T.truthy(got[1]:find(" in elwynn$"))
    T.eq(got[3], "nothing", "the rumour there still holds")
    T.eq(#state.codex.rumours, 3)
  end)

  T.it("can be the last that a save counts, and the next brings a rumour all the same", function()
    local state = Legends.newState()
    state.codex.visits = 2 ^ 53 - 1
    T.eq(visits(state, 1, ctx({ page("elwynn", { missing = { 990001 } }) }))[1], "990001 in elwynn")
    T.eq(state.codex.visits, 2 ^ 53 - 1)
  end)

  T.it("hands out a copy: nobody changes the save through it", function()
    local state = Legends.newState()
    Legends.visit(state, ctx({ page("elwynn", { missing = { 990001 } }) })).item = 1
    T.deepEq(state.codex.rumours, { { item = 990001, page = "elwynn", legend = false } })
  end)
end)

T.describe("The trail to a Legend", function()
  -- What the trail of Elwynn says, with one thing changed.
  local function trail(row, with)
    return Legends.trail(Legends.newState(), "elwynn", ctx({ page("westfall"), row }, with))
  end

  T.it("waits for its sign once the Keeper is 15 and the page has two stars, and is locked without either", function()
    T.eq(trail(ready("elwynn")), "needsSign")
    T.eq(trail(ready("elwynn"), { level = 50 }), "needsSign")
    T.eq(trail(ready("elwynn"), { level = 14 }), "locked")
    T.eq(trail(ready("elwynn", { stars = 1 })), "locked")
  end)

  T.it("is open after the sign, and only on that page", function()
    local state, c = Legends.newState(), ctx({ ready("elwynn"), ready("westfall") })
    Legends.sign(state, "elwynn")
    T.eq(Legends.trail(state, "elwynn", c), "open")
    T.eq(Legends.trail(state, "westfall", c), "needsSign")
    c.level = 14
    T.eq(Legends.trail(state, "elwynn", c), "locked", "the sign opens nothing by itself")
  end)

  T.it("does not exist on a page without a Legend, whatever else the page has", function()
    T.eq(trail(page("elwynn", { stars = 2 })), "none")
    T.eq(trail(page("elwynn")), "none", "not locked")
    T.eq(Legends.trail(Legends.newState(), "duskwood", ctx({ ready("elwynn") })), "none", "a page that nobody describes")
    T.eq(Legends.trail(Legends.newState(), nil, ctx({ ready("elwynn") })), "none", "water without a page")
  end)

  -- docs/design/gdd.md:219: Raw Winter Squid and Raw Summer Bass are never one.
  T.it("does not exist for a seasonal fish", function()
    for _, item in ipairs({ 13755, 13756 }) do
      T.eq(trail(ready("elwynn", { legend = { item = item, name = "a test" } })), "none")
    end
  end)

  -- K61: 150 catches there without the Legend's fish, and the page has its two stars without it. It is no trail that anybody can end.
  T.it("does not exist while the page has given the Legend's fish up, and does once somebody finds one there", function()
    local state, c = Legends.newState(), ctx({ ready("lochmodan", { legend = { item = 6317, name = "a test" } }) })
    state.codex = ns.Codex.new()
    state.codex.rumours, state.codex.visits = {}, 0
    local function catch(item)
      ns.Codex.record(state.codex, { item = item, grade = 4, q = 1, w = 9 }, { map = 1432, ts = 1, who = 1 }, true)
    end
    catch(21071)
    T.eq(Legends.trail(state, "lochmodan", c), "needsSign", "not yet")
    for _ = 2, 150 do catch(21071) end
    T.eq(state.codex.pages.lochmodan.stars, 2)
    T.eq(Legends.trail(state, "lochmodan", c), "none")
    T.eq(visits(state, 1, c)[1], "nothing")
    local other = ctx({ ready("lochmodan", { legend = { item = 6361, name = "a test" } }) })
    T.eq(Legends.trail(state, "lochmodan", other), "needsSign", "a fish that the page never asked for")
    catch(6317)
    T.eq(visits(state, 1, c)[1], "the Legend of lochmodan")
  end)

  T.it("keeps the page's stars and fish when its sign comes", function()
    local state = Legends.newState()
    state.codex.pages.elwynn = { stars = 2, seen = { [6291] = 4 }, best = { [6291] = 150 } }
    Legends.sign(state, "elwynn")
    T.deepEq(state.codex.pages.elwynn, { stars = 2, seen = { [6291] = 4 }, best = { [6291] = 150 }, sign = true })
  end)

  T.it("leaves a page that the Codex can go on with, even where it had none", function()
    local state = Legends.newState()
    state.codex = ns.Codex.new()
    Legends.sign(state, "elwynn")
    local _, _, reached = ns.Codex.record(state.codex, { item = 6291, grade = 4, q = 1, w = 150 }, { map = 1429, ts = 1, who = 1 }, true)
    T.deepEq(reached, { id = "elwynn", from = 0, to = 2 })
  end)
end)

T.describe("The rumour of a Legend", function()
  T.it("comes before any missing fish, once for each page, and is the page's sign", function()
    for seed = 1, 20 do
      local state = Legends.newState()
      local c = ctx({ page("duskwood", { missing = { 990001, 990002, 990003 } }), ready("elwynn"), ready("westfall") }, { seed = seed })
      local got = visits(state, 3, c)
      T.truthy(got[3]:find(" in duskwood$"), "the fish comes last, seed " .. seed)
      T.deepEq(inOrder(got[1], got[2]), { "the Legend of elwynn", "the Legend of westfall" }, "seed " .. seed)
      T.eq(Legends.trail(state, "elwynn", c), "open")
      T.eq(Legends.trail(state, "westfall", c), "open")
    end
  end)

  T.it("names the Legend's fish", function()
    local state = Legends.newState()
    T.deepEq(Legends.visit(state, ctx({ ready("elwynn") })), { item = 6291, page = "elwynn", legend = true })
    T.deepEq(state.codex.rumours, { { item = 6291, page = "elwynn", legend = true } })
  end)

  T.it("does not come while the trail is locked, or where there is none", function()
    T.eq(told(Legends.visit(Legends.newState(), ctx({ ready("elwynn") }, { level = 14 }))), "nothing")
    T.eq(told(Legends.visit(Legends.newState(), ctx({ ready("elwynn", { stars = 1 }) }))), "nothing")
    T.eq(told(Legends.visit(Legends.newState(), ctx({ page("elwynn", { stars = 2 }) }))), "nothing")
  end)

  T.it("comes for a trail that a Lunker opened, if innkeepers can be recognised after all", function()
    local state = Legends.newState()
    Legends.sign(state, "elwynn")
    T.deepEq(visits(state, 2, ctx({ ready("elwynn") })), { "the Legend of elwynn", "nothing" })
  end)

  T.it("counts among the three that hold", function()
    local state = Legends.newState()
    local got = visits(state, 4, ctx({ ready("elwynn"), page("westfall", { missing = { 990001, 990002, 990003 } }) }))
    T.truthy(got[3] ~= "nothing")
    T.eq(got[4], "nothing")
  end)

  T.it("waits like any other while three rumours of fish hold, and is the next to come", function()
    local state = holding({ 6361, "westfall" }, { 6317, "lochmodan" }, { 6303, "durotar" })
    local c = ctx({ ready("elwynn"), page("duskwood", { missing = { 990001 } }) })
    T.eq(visits(state, 1, c)[1], "nothing")
    T.eq(Legends.trail(state, "elwynn", c), "needsSign")
    Legends.caught(state, { item = 6317, paid = true }, c)
    T.eq(visits(state, 1, c)[1], "the Legend of elwynn")
  end)

  T.it("does not keep the same fish from being named where another page lacks it", function()
    local state = Legends.newState()
    local got = visits(state, 2, ctx({ ready("elwynn"), page("dunmorogh", { missing = { 6291 } }) }))
    T.deepEq(got, { "the Legend of elwynn", "6291 in dunmorogh" })
    T.eq(names(state), "the Legend of elwynn, 6291 in dunmorogh", "the oldest first")
  end)
end)

-- A roll of the dice that nobody may make.
local function noRoll() error("nobody may roll here") end

-- A catch as ns.Game knows it: a first one of its species, unless `with` says otherwise.
local function fish(item, id, with)
  local catch = { item = item, page = id, paid = true, lunker = false }
  for field, value in pairs(with or {}) do catch[field] = value end
  return catch
end

T.describe("Catching a rumour's fish", function()
  local PLAIN = ctx({ page("elwynn"), page("westfall") }, { rng = noRoll })

  T.it("makes that fish a keeper until it is caught, wherever it bites", function()
    local state = holding({ 6361, "westfall" }, { 6317, "lochmodan" })
    T.eq(Legends.wants(state, 6361, "westfall"), true)
    T.eq(Legends.wants(state, 6361, "elwynn"), true)
    T.eq(Legends.wants(state, 6361), true)
    T.eq(Legends.wants(state, 6291, "westfall"), false)
    Legends.caught(state, fish(6361, "westfall"), PLAIN)
    T.eq(Legends.wants(state, 6361, "westfall"), false)
    T.eq(Legends.wants(state, 6317, "lochmodan"), true)
  end)

  -- A page's trail takes up to 200 catches of one species. Kept as a rumour's, they would fill the Reserve before the Legend comes.
  T.it("makes no keeper of a plain fish of the Legend's species", function()
    T.eq(Legends.wants(holding({ 6291, "elwynn", true }), 6291, "elwynn"), false)
  end)

  -- docs/design/gdd.md:191 and :243: a new species pays 50 Glimmer and 40 XP, and with a rumour twice that.
  T.it("pays 100 Glimmer and 80 XP in all, once", function()
    local state = Legends.newState()
    state.codex = ns.Codex.new()
    state.codex.rumours, state.codex.visits = {}, 0
    Legends.visit(state, ctx({ page("westfall", { missing = { 6361 } }) }))
    local function catch()
      local _, paid = ns.Codex.record(state.codex, { item = 6361, grade = 1, q = 1, w = 200 }, { map = 1429, ts = 1, who = 1 }, true)
      local glimmer, xp = ns.Codex.reward(paid, nil, 6361)
      local got = Legends.caught(state, fish(6361, "elwynn", { paid = paid }), PLAIN)
      return { told(got.rumour), got.double, glimmer + got.glimmer, xp + got.xp }
    end
    T.deepEq(catch(), { "6361 in westfall", true, 100, 80 })
    T.deepEq(catch(), { "nothing", false, 0, 0 })
    T.eq(names(state), "")
  end)

  T.it("doubles nothing for a species that is known already, and the rumour ends all the same", function()
    local state = holding({ 6361, "westfall" })
    local got = Legends.caught(state, fish(6361, "westfall", { paid = false }), PLAIN)
    T.deepEq({ told(got.rumour), got.double, got.glimmer, got.xp }, { "6361 in westfall", false, 0, 0 })
    T.eq(names(state), "")
  end)

  T.it("leaves the other rumours alone, and brings nothing for a fish that none names", function()
    local state = holding({ 6361, "westfall" }, { 6317, "lochmodan" }, { 6291, "elwynn", true })
    T.deepEq(Legends.caught(state, fish(6303, "westfall"), PLAIN), { double = false, forced = false, signed = false, glimmer = 0, xp = 0 })
    T.deepEq(Legends.caught(state, fish(6291, nil), PLAIN), { double = false, forced = false, signed = false, glimmer = 0, xp = 0 })
    T.eq(names(state), "6361 in westfall, 6317 in lochmodan, the Legend of elwynn")
    Legends.caught(state, fish(6317, "lochmodan"), PLAIN)
    T.eq(names(state), "6361 in westfall, the Legend of elwynn")
  end)

  T.it("makes room for the next rumour", function()
    local state = holding({ 6361, "westfall" }, { 6317, "lochmodan" }, { 6303, "durotar" })
    local c = ctx({ page("elwynn", { missing = { 6291 } }) }, { rng = noRoll })
    T.deepEq(visits(state, 1, c), { "nothing" })
    Legends.caught(state, fish(6317, "lochmodan"), c)
    T.deepEq(visits(state, 1, c), { "6291 in elwynn" })
  end)
end)

T.describe("The roll for a Legend", function()
  local function always() return 0 end
  local function never() return 0.999999 end

  -- Elwynn with its trail open, and what a catch there brings. rng: the dice.
  local function open(id, with)
    local a = { state = Legends.newState(), ctx = ctx({ ready(id or "elwynn") }, with) }
    a.id = id or "elwynn"
    Legends.sign(a.state, a.id)
    function a.catch(rng, with2)
      a.ctx.rng = rng
      return Legends.caught(a.state, fish(6291, a.id, with2 or { paid = false }), a.ctx)
    end
    function a.left() return Legends.hover(a.state, a.id, a.ctx) end
    return a
  end

  T.it("comes with each catch of its species on its page after the sign, and with nothing else", function()
    local a = open()
    a.ctx.pages[2], a.ctx.rng = ready("westfall"), noRoll
    T.eq(Legends.caught(a.state, fish(6361, "elwynn"), a.ctx).legend, nil, "another species")
    T.eq(Legends.caught(a.state, fish(6291, "westfall"), a.ctx).legend, nil, "a page without its sign")
    T.eq(Legends.caught(a.state, fish(6291, "durotar"), a.ctx).legend, nil, "a page that nobody describes")
    T.eq(Legends.caught(a.state, fish(6291, nil), a.ctx).legend, nil, "water without a page")
    a.ctx.level = 14
    T.eq(Legends.caught(a.state, fish(6291, "elwynn"), a.ctx).legend, nil, "a trail that is locked")
    a.ctx.level = 15
    T.eq(a.left(), 60)
    T.truthy(a.catch(always).legend)
  end)

  -- docs/design/gdd.md:219 (K40): a Legendary at 1.5 times the scale. gdd.md:191: five times the first star's 25 Glimmer and 40 XP.
  T.it("brings a Legendary fish with its name, the third star and its pay, and a plaque, and restarts K15's count", function()
    local a = open()
    Legends.visit(a.state, a.ctx)
    a.state.pity.legendary = 4999
    a.catch(never)
    T.eq(a.state.pity.legendary, 4999, "a miss is not this guarantee's")
    local got = a.catch(always)
    T.deepEq(got, { rumour = { item = 6291, page = "elwynn", legend = true }, double = false, forced = false, signed = false,
      glimmer = 125, xp = 200,
      legend = { item = 6291, page = "elwynn", name = "Old Brightscale", q = 5, scale = 1.5, plaque = "legend:elwynn" } })
    T.eq(a.state.pity.legendary, 0)
    T.eq(names(a.state), "", "its rumour has held until now")
    T.eq(a.state.codex.pages.elwynn.stars, 3)
    T.eq(Legends.trail(a.state, "elwynn", a.ctx), "done")
  end)

  T.it("is the Legendary that the Codex remembers as the best of its species", function()
    local a = open()
    a.state.codex = ns.Codex.new()
    a.state.codex.rumours, a.state.codex.visits = {}, 0
    Legends.sign(a.state, "elwynn")
    local function bestQ() return ns.Codex.pageView(a.state.codex, "elwynn").rows[1].best.q end
    ns.Codex.record(a.state.codex, { item = 6291, grade = 4, q = 2, w = 150 }, { map = 1429, ts = 1, who = 1 }, true)
    a.catch(never)
    T.eq(bestQ(), 2)
    a.catch(always)
    T.eq(bestQ(), 5)
  end)

  T.it("ends no other rumour, of a fish there or of another page's Legend", function()
    local a = open()
    a.state.codex.rumours = { { item = 6291, page = "westfall", legend = true }, { item = 6303, page = "elwynn", legend = false },
      { item = 6291, page = "elwynn", legend = true } }
    T.eq(told(a.catch(always).rumour), "the Legend of elwynn")
    T.eq(names(a.state), "the Legend of westfall, 6303 in elwynn")
  end)

  T.it("pays by the page's band: 750 and 1,250 in the middle waters, 1,500 and 2,500 in the hardest", function()
    for id, pay in pairs({ dunmorogh = { 125, 200 }, westfall = { 750, 1250 }, stranglethorn = { 750, 1250 }, azshara = { 1500, 2500 },
      winterspring = { 1500, 2500 }, shendralas = { 750, 1250 } }) do
      local got = open(id).catch(always)
      T.deepEq({ got.glimmer, got.xp }, pay, id)
    end
  end)

  T.it("pays nothing on a page that this version does not know", function()
    local a = open()
    a.id, a.ctx.pages[1].id = "a page of a later version", "a page of a later version"
    Legends.sign(a.state, a.id)
    local got = a.catch(always)
    T.deepEq({ got.legend.name, got.glimmer, got.xp }, { "Old Brightscale", 0, 0 })
  end)

  T.it("adds what Field Notes gives to a star's Glimmer", function()
    local a = open("westfall", { talents = talents({ fieldNotes = 3 }) })
    local got = a.catch(always)
    T.deepEq({ got.glimmer, got.xp }, { 975, 1250 })
    got = open("elwynn", { talents = talents({ fieldNotes = 1 }) }).catch(always)
    T.deepEq({ got.glimmer, got.xp }, { 138, 200 }, "137.5, rounded")
  end)

  T.it("never comes for a second Legend on one page", function()
    local a = open()
    a.catch(always)
    T.eq(a.left(), nil)
    for _ = 1, 3 do
      local got = a.catch(noRoll)
      T.deepEq({ got.legend, got.glimmer, got.xp }, { nil, 0, 0 })
    end
    T.eq(told(Legends.visit(a.state, a.ctx)), "nothing")
    a.ctx.level, a.ctx.pages[1].stars = 1, 0
    T.eq(Legends.trail(a.state, "elwynn", a.ctx), "done", "whatever else changes")
    a.ctx.pages[1].legend = nil
    T.eq(Legends.trail(a.state, "elwynn", a.ctx), "done")
  end)

  T.it("is certain on the 60th catch in the easiest waters, and says how many are left", function()
    local a = open()
    for i = 1, 59 do
      T.eq(a.left(), 61 - i)
      T.eq(a.catch(never).legend, nil, "catch " .. i)
    end
    T.eq(a.left(), 1)
    local got = a.catch(never)
    T.eq(got.legend.name, "Old Brightscale")
    T.eq(got.forced, true)
  end)

  T.it("counts for each page by itself", function()
    local a = open()
    a.ctx.pages[2] = ready("westfall")
    Legends.sign(a.state, "westfall")
    for _ = 1, 5 do a.catch(never) end
    T.eq(a.left(), 55)
    T.eq(Legends.hover(a.state, "westfall", a.ctx), 80)
    T.deepEq(a.state.pity, { ["legend:elwynn"] = 5 })
  end)

  T.it("tells nothing of the guarantee before the trail is open", function()
    local state, c = Legends.newState(), ctx({ ready("elwynn") })
    T.eq(Legends.hover(state, "elwynn", c), nil)
    T.eq(Legends.hover(state, "westfall", c), nil)
    Legends.sign(state, "elwynn")
    T.eq(Legends.hover(state, "elwynn", c), 60)
    c.level = 14
    T.eq(Legends.hover(state, "elwynn", c), nil)
  end)

  -- docs/design/gdd.md:219. One page of each skill band. The third has no band in the research, and gets the middle one of its class.
  T.it("has the chance and the guarantee of the page's band", function()
    for id, want in pairs({ elwynn = { 0.020, 60 }, westfall = { 0.016, 80 }, duskwood = { 0.013, 100 }, stranglethorn = { 0.011, 130 },
      azshara = { 0.009, 160 }, winterspring = { 0.008, 200 }, darkspear = { 0.013, 100 } }) do
      T.eq(open(id).left(), want[2], id)
      T.truthy(open(id).catch(function() return want[1] - 1e-6 end).legend, id .. " bites")
      T.eq(open(id).catch(function() return want[1] end).legend, nil, id .. " does not")
      T.eq(open(id).catch(function() return want[1] - 1e-6 end).forced, false, id .. ": luck, not the guarantee")
    end
  end)

  -- The document's planning figure is "about 35 catches" (docs/design/gdd.md:385).
  T.it("takes 35.1 catches on average in the easiest waters and 99.9 in the hardest", function()
    T.near(ns.Rolls.pity.expectedTries(Legends.config(1)), 35.1, 0.05)
    T.near(ns.Rolls.pity.expectedTries(Legends.config(6)), 99.9, 0.05)
  end)

  -- docs/design/keepers-path.md:206-207
  T.it("bites oftener with Legend's Pull, and is certain five catches earlier for each rank of Patient Angler", function()
    local a = open("elwynn", { talents = talents({ legendsPull = 2, patientAngler = 2 }) })
    T.eq(a.left(), 50)
    T.near(Legends.config(1, talents({ legendsPull = 1 })).base, 0.021, 1e-12)
    T.eq(a.catch(function() return 0.0221 end).legend, nil)
    T.truthy(a.catch(function() return 0.0219 end).legend)
    T.eq(select(2, ns.Talents.canSpend({ patientAngler = 2 }, "patientAngler", 50)), "max", "there is no third rank")
  end)

  T.it("still has a catch to go when Patient Angler comes after its guarantee has passed", function()
    local a = open()
    for _ = 1, 55 do a.catch(never) end
    a.ctx.talents = talents({ patientAngler = 2 })
    T.eq(a.left(), 1)
    T.truthy(a.catch(never).legend)
  end)

  T.it("can end the rumour of the fish itself in the same catch", function()
    local a = open()
    a.state.codex.rumours[1] = { item = 6291, page = "dunmorogh", legend = false }
    a.state.codex.rumours[2] = { item = 6291, page = "elwynn", legend = true }
    local got = a.catch(always, { paid = true })
    T.deepEq({ told(got.rumour), got.double, got.legend.name, got.glimmer, got.xp },
      { "6291 in dunmorogh", true, "Old Brightscale", 175, 240 })
    T.eq(names(a.state), "")
  end)

  T.it("remembers the Legend's resident when it is told", function()
    local a = open()
    T.eq(Legends.settled(a.state, "elwynn", 7), false, "nobody caught it yet")
    a.catch(always)
    T.eq(a.state.codex.pages.elwynn.legend, 0)
    T.eq(Legends.settled(a.state, "elwynn", 7), true)
    T.eq(a.state.codex.pages.elwynn.legend, 7)
    T.eq(Legends.settled(a.state, "westfall", 7), false)
  end)

  -- The Keep rule lets a fish go that finds no room (docs/design/owner-forks.md#decided-small-answers-2026-12-25), so it has no resident.
  T.it("stays caught when its fish found no room", function()
    local a = open()
    a.catch(always)
    T.eq(Legends.settled(a.state, "elwynn", nil), false)
    T.eq(Legends.trail(a.state, "elwynn", a.ctx), "done")
    T.eq(a.state.codex.pages.elwynn.legend, 0)
  end)
end)

-- docs/design/gdd.md:467 and :555: only if innkeepers cannot be recognised.
T.describe("Without innkeepers", function()
  T.it("a Lunker caught on the page is the sign, and the roll begins with the next catch", function()
    local state, c = Legends.newState(), ctx({ ready("elwynn") }, { p11 = false, rng = noRoll })
    T.eq(Legends.caught(state, fish(6291, "elwynn"), c).signed, false, "no Lunker")
    local got = Legends.caught(state, fish(6291, "elwynn", { lunker = true }), c)
    T.deepEq({ got.signed, got.legend }, { true, nil })
    T.eq(Legends.trail(state, "elwynn", c), "open")
    T.eq(Legends.hover(state, "elwynn", c), 60)
    c.rng = function() return 0 end
    T.eq(Legends.caught(state, fish(6361, "elwynn", { lunker = true }), c).signed, false, "it has its sign")
    T.truthy(Legends.caught(state, fish(6291, "elwynn"), c).legend)
  end)

  T.it("any species' Lunker will do, but not on another page or while the trail is locked", function()
    local function signed(id, with, item)
      local state = Legends.newState()
      return Legends.caught(state, fish(item or 6303, id, { lunker = true }), ctx({ ready("elwynn") }, with)).signed
    end
    T.eq(signed("elwynn", { p11 = false }), true)
    T.eq(signed("westfall", { p11 = false }), false)
    T.eq(signed(nil, { p11 = false }), false)
    T.eq(signed("elwynn", { p11 = false, level = 14 }), false)
    T.eq(signed("elwynn", { p11 = true }), false, "an innkeeper tells of it")
    T.eq(signed("elwynn"), false, "nobody knows yet")
  end)

  T.it("there are no rumours", function()
    local state = Legends.newState()
    T.deepEq(visits(state, 1, ctx({ ready("elwynn"), page("westfall", { missing = { 990001 } }) }, { p11 = false })), { "nothing" })
    T.eq(names(state), "")
    T.eq(Legends.trail(state, "elwynn", ctx({ ready("elwynn") })), "needsSign")
  end)
end)

T.describe("A damaged save", function()
  T.it("is left as it is when nothing is wrong", function()
    local state = holding({ 6361, "westfall" }, { 6291, "elwynn", true }, { 990001, "a page of a later version" })
    state.codex.visits = 12
    state.codex.pages = { elwynn = { stars = 2, seen = {}, best = {}, sign = true },
      westfall = { stars = 3, seen = {}, best = {}, legend = 7 },
      i48 = { stars = 3, seen = {}, best = {} }, durotar = { stars = 1, seen = {}, best = {} }, [5] = 7 }
    local before = ns.Util.deepCopy(state)
    T.deepEq(Legends.repair(state), {})
    T.deepEq(state, before)
    T.deepEq(Legends.repair(Legends.newState()), {})
  end)

  T.it("loses the rumours that nobody can read, and keeps the others in their order", function()
    local state = Legends.newState()
    local list = state.codex.rumours
    list[1], list[2] = { item = 0, page = "elwynn" }, { item = 6361, page = "westfall", legend = false }
    list[3], list[4] = "x", { item = 6317, page = 4 }
    list[6], list[8] = { item = 6303, page = "durotar", later = 1 }, { item = 6291, page = "elwynn", legend = 5 }
    list[9] = { item = 6291, page = "", legend = true }
    list.x = { item = 6317, page = "lochmodan" }
    T.deepEq(Legends.repair(state), { "codex.rumours.1 was damaged: now gone", "codex.rumours.3 was damaged: now gone",
      "codex.rumours.4 was damaged: now gone", "codex.rumours.8 was damaged: now gone", "codex.rumours.9 was damaged: now gone",
      "codex.rumours.x was damaged: now gone" })
    T.deepEq(state.codex.pages, {})
    T.eq(state.codex.rumours, list)
    T.deepEq(list, { { item = 6361, page = "westfall", legend = false }, { item = 6303, page = "durotar", later = 1 } })
    T.deepEq(Legends.repair(state), {})
  end)

  T.it("keeps the first of two rumours that name the same thing, and none of a Legend that was caught", function()
    local state = holding({ 6291, "elwynn", true }, { 6361, "westfall" }, { 6291, "elwynn", true }, { 6361, "darkshore" },
      { 6291, "elwynn" }, { 6303, "durotar", true }, { 6317, "lochmodan", true })
    state.codex.pages.elwynn = { stars = 2, seen = {}, best = {}, sign = true }
    state.codex.pages.durotar = { stars = 3, seen = {}, best = {}, legend = 7 }
    state.codex.pages.lochmodan = { stars = 3, seen = {}, best = {} }
    T.deepEq(Legends.repair(state), { "codex.rumours.3 was damaged: now gone", "codex.rumours.4 was damaged: now gone",
      "codex.rumours.6 was damaged: now gone", "codex.rumours.7 was damaged: now gone",
      "codex.pages.lochmodan.legend was damaged: now 0" })
    T.eq(names(state), "the Legend of elwynn, 6361 in westfall, 6291 in elwynn")
    T.deepEq(Legends.repair(state), {})
  end)

  -- Nobody tells one of a seasonal fish, which would wait for half a year, or of a Bloated one, 6643, which counts as its parent.
  T.it("loses a rumour that no catch, or none for months, could end", function()
    local state = holding({ 13755, "azshara" }, { 6361, "westfall" }, { 13756, "tanaris", true }, { 6643, "elwynn" })
    T.deepEq(Legends.repair(state), { "codex.rumours.1 was damaged: now gone", "codex.rumours.3 was damaged: now gone",
      "codex.rumours.4 was damaged: now gone" })
    T.eq(names(state), "6361 in westfall")
  end)

  T.it("starts again with no rumours and no visits when those are lost", function()
    for _, bad in ipairs({ "x", -1, 0.5, 2 ^ 53, false }) do
      local state = Legends.newState()
      state.codex.rumours, state.codex.visits = bad, bad
      T.deepEq(Legends.repair(state), { "codex.rumours was damaged: now a new one", "codex.visits was damaged: now 0" })
      T.deepEq(state, Legends.newState())
    end
    local state = Legends.newState()
    state.codex.rumours, state.codex.visits = nil, nil
    T.eq(#Legends.repair(state), 2)
    T.deepEq(state, Legends.newState())
  end)

  -- Otherwise the trail waits for ever: a Legend is never named twice.
  T.it("gives a page its sign back while its Legend's rumour holds", function()
    local state, c = holding({ 6291, "elwynn", true }, { 6361, "westfall" }), ctx({ ready("elwynn"), ready("westfall") })
    T.deepEq(Legends.repair(state), { "codex.pages.elwynn.sign was damaged: now true" })
    T.eq(Legends.trail(state, "elwynn", c), "open")
    T.eq(Legends.trail(state, "westfall", c), "needsSign")
    state.codex.pages.elwynn.sign = 5
    T.deepEq(Legends.repair(state), { "codex.pages.elwynn.sign was damaged: now true" })
    T.eq(state.codex.pages.elwynn.sign, true)
  end)

  T.it("takes a sign that nobody can read for none, and the next innkeeper tells of the Legend again", function()
    local state, c = Legends.newState(), ctx({ ready("elwynn") })
    Legends.sign(state, "elwynn")
    state.codex.pages.elwynn.sign = "x"
    T.deepEq(Legends.repair(state), { "codex.pages.elwynn.sign was damaged: now gone" })
    T.eq(Legends.trail(state, "elwynn", c), "needsSign")
    T.deepEq(visits(state, 1, c), { "the Legend of elwynn" })
  end)

  T.it("never lets a Legend be caught and paid twice", function()
    local c = ctx({ ready("elwynn") })
    for _, bad in ipairs({ "x", -1, 0.5, false, {} }) do
      local state = Legends.newState()
      state.codex.pages.elwynn = { stars = 3, seen = {}, best = {}, legend = bad }
      T.deepEq(Legends.repair(state), { "codex.pages.elwynn.legend was damaged: now 0" })
      T.eq(state.codex.pages.elwynn.legend, 0)
    end
    local state = Legends.newState()
    state.codex.pages.elwynn = { stars = 3, seen = {}, best = {}, sign = true }
    T.deepEq(Legends.repair(state), { "codex.pages.elwynn.legend was damaged: now 0" }, "only a Legend gives a third star")
    T.eq(Legends.trail(state, "elwynn", c), "done")
  end)

  -- ns.Codex.repair knows two stars at most.
  T.it("gives the third star back to a page whose Legend was caught", function()
    local state = Legends.newState()
    state.codex = ns.Codex.new()
    state.codex.rumours, state.codex.visits = {}, 0
    state.codex.pages.elwynn = { stars = "x", seen = { [6291] = 4 }, best = { [6291] = 150 }, legend = 7 }
    ns.Codex.repair(state.codex)
    T.eq(state.codex.pages.elwynn.stars, 2)
    T.deepEq(Legends.repair(state), { "codex.pages.elwynn.stars was damaged: now 3" })
    T.eq(state.codex.pages.elwynn.stars, 3)
  end)
end)
