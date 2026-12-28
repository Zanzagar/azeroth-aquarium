-- Sim/Goals.lua: the lines of the goal list, and the login ledger.
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01: "so there is always something exciting to be progressing
-- toward". Rules: docs/design/keepers-path.md section 5.1 and K110 (:323), docs/design/feats.md section 8 (the pins) and K211, and
-- docs/design/owner-forks.md#decided-line-home-2026-12-25: the list "opens only when pinned".
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
-- The contexts come from the engines themselves, so a change of what one of them reports is noticed here.
local T = ...

-- The modules in the TOC's order, Sim before Data, so that a Sim file that reads a Data table at file level fails here.
local ns = {}
for _, file in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Keeper.lua", "Sim/Aquarium.lua", "Sim/Codex.lua", "Sim/Orders.lua",
  "Sim/Companions.lua", "Sim/Decor.lua", "Sim/Feats.lua", "Sim/Goals.lua", "Data/Constants.lua", "Data/Catalog.lua",
  "Data/Species.lua", "Data/Pages.lua", "Data/KeeperPath.lua", "Data/Orders.lua", "Data/Companions.lua", "Data/Decor.lua",
  "Data/Feats.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Goals = ns.Goals

local SMALLFISH, FRENZY, SQUID = 6291, 6317, 13755 -- Data/Species.lua. The Squid is a seasonal one
local ELWYNN, LOCH_MODAN, WINTERSPRING, BLASTED_LANDS = 1429, 1432, 1452, 1419 -- Data/Pages.lua
local STORMWIND, ORGRIMMAR, SEARING_GORGE = 1453, 1454, 1427 -- the last has no page
local SOUND, HEFTY = 3, 4 -- docs/design/living-barrel.md section 1
local RUNG = 2

-- An account as the save has it.
local function account()
  return { keeper = ns.Keeper.new(), wallet = { glimmer = 0 }, frame = 1, companions = ns.Companions.newState(),
    codex = ns.Codex.new(), feats = ns.Feats.newState(), facts = {}, orders = {} }
end

-- What the engines report of it to the goal list, for a player who stands on this map. Its owner pinned the list.
local function context(a, map, change)
  local ctx = { pinned = true, rung = RUNG, keeper = ns.Keeper.view(a.keeper), glimmer = a.wallet.glimmer,
    frame = ns.Aquarium.nextFrame({ chambers = { brook = { level = a.frame } } }, a.wallet, a.keeper.level),
    companions = {}, feats = {}, pins = a.feats.track, orders = a.orders, stars = {}, fishing = 1 }
  local facts = { level = a.keeper.level, rung = RUNG, glimmer = a.wallet.glimmer, pagesAtOne = 0, relicSets = 0, fish = {} }
  for i, row in ipairs(ns.CompanionsData.list) do
    ctx.companions[i] = { id = row.id, status = (ns.Companions.status(a.companions, row.id, facts)), price = row.price }
  end
  for _, row in ipairs(ns.FeatsData.rows) do
    if not row.hidden then
      local have, need = ns.Feats.progress(a.feats, row, a.facts)
      ctx.feats[#ctx.feats + 1] = { id = row.id, rung = row.rung, have = have, need = need, earned = a.feats.earned[row.id] ~= nil }
    end
  end
  for id, page in pairs(a.codex.pages) do ctx.stars[id] = page.stars end
  local page = ns.Pages.of(map)
  if page then
    ctx.page = ns.Codex.pageView(a.codex, page.id)
    ctx.seen = a.codex.pages[page.id] and a.codex.pages[page.id].seen
  end
  for key, value in pairs(change or {}) do ctx[key] = value end
  return ctx
end

-- So many live catches of one species.
local function catch(a, map, item, grade, times)
  for _ = 1, times or 1 do
    ns.Codex.record(a.codex, { item = item, grade = grade, w = 100, q = 1 }, { map = map, ts = 1766600000, who = 1 }, true)
  end
  return a
end

-- The line of this kind, or nil.
local function lineOf(kind, ctx)
  for _, line in ipairs(Goals.lines(ctx)) do
    if line.kind == kind then return line end
  end
end

T.describe("The goal list", function()
  -- keepers-path.md:246-255. Level 2 costs 65 XP (K101) and brings a name for each fish; the Banded Cask costs 300 (K26).
  T.it("gives a new account in Elwynn its next level, its first frame, the fish of this water and the page's star", function()
    T.deepEq(Goals.lines(context(account(), ELWYNN)), {
      { kind = "level", done = false, have = 0, need = 65, args = { level = 2, reward = "naming your residents" } },
      { kind = "frame", done = false, have = 0, need = 300, args = { level = 2, name = "Banded Cask" } },
      { kind = "species", done = false, args = { page = "elwynn", species = SMALLFISH, met = false } },
      { kind = "star", done = false, have = 0, need = 1, args = { page = "elwynn", star = 1 } },
    })
  end)
end)

T.describe("The goals of a page", function()
  T.it("go from its missing fish to its second star, and at two stars to another page", function()
    local a = catch(account(), ELWYNN, SMALLFISH, SOUND)
    local ctx = context(a, ELWYNN)
    T.eq(lineOf("species", ctx), nil, "nothing is left to find there")
    T.deepEq(lineOf("star", ctx), { kind = "star", done = false, have = 0, need = 1,
      args = { page = "elwynn", star = 2, grade = HEFTY } })
    T.eq(lineOf("page", ctx), nil, "this page still has a goal")

    ctx = context(catch(a, ELWYNN, SMALLFISH, HEFTY), ELWYNN)
    T.eq(lineOf("species", ctx), nil)
    T.eq(lineOf("star", ctx), nil, "the third star is its Legend, which comes with rung 7")
    T.deepEq(lineOf("page", ctx), { kind = "page", done = false, args = { page = "dunmorogh", star = 1 } })
  end)

  -- keepers-path.md:251: "2 of 5 at Hefty". Winterspring asks for five fish (docs/research/forever-fishing.md:195-202).
  T.it("count the fish found for the first star, and those at Hefty for the second", function()
    local a = account()
    for _, item in ipairs({ 13759, 13760, 13889 }) do catch(a, WINTERSPRING, item, 1) end
    catch(a, ELWYNN, 13890, HEFTY)
    local ctx = context(a, WINTERSPRING)
    T.deepEq(lineOf("species", ctx).args, { page = "winterspring", species = 13890, met = true }, "met, but not in this water")
    T.deepEq(lineOf("star", ctx), { kind = "star", done = false, have = 3, need = 5, args = { page = "winterspring", star = 1 } })

    for _, item in ipairs({ 13890, 13757 }) do catch(a, WINTERSPRING, item, HEFTY) end
    catch(a, WINTERSPRING, 13758, 7) -- it lives there too, but no star asks for it
    ctx = context(a, WINTERSPRING)
    T.eq(lineOf("species", ctx), nil)
    T.deepEq(lineOf("star", ctx), { kind = "star", done = false, have = 2, need = 5,
      args = { page = "winterspring", star = 2, grade = HEFTY } })
  end)

  -- Codex.TUNABLE.anyFish: such a page gives its stars for a fish of any kind, the second at Hefty. A seasonal one never counts.
  T.it("ask for a fish of any kind where the page names none", function()
    local a = catch(account(), BLASTED_LANDS, SQUID, HEFTY)
    local ctx = context(a, BLASTED_LANDS)
    T.eq(lineOf("species", ctx), nil)
    T.deepEq(lineOf("star", ctx), { kind = "star", done = false, have = 0, need = 1,
      args = { page = "blastedlands", star = 1, any = true } })

    ctx = context(catch(a, BLASTED_LANDS, SMALLFISH, SOUND), BLASTED_LANDS)
    T.deepEq(lineOf("star", ctx), { kind = "star", done = false, have = 0, need = 1,
      args = { page = "blastedlands", star = 2, grade = HEFTY, any = true } })

    ctx = context(catch(a, BLASTED_LANDS, SMALLFISH, HEFTY), BLASTED_LANDS)
    T.eq(lineOf("star", ctx), nil)
    T.eq(lineOf("page", ctx).args.page, "elwynn")
  end)

  -- K61: after 150 catches on a page what was not found there is optional. Loch Modan asks for 6317 and 21071.
  T.it("leave out a fish that turned optional", function()
    local a = catch(account(), LOCH_MODAN, FRENZY, SOUND, 149)
    T.eq(lineOf("species", context(a, LOCH_MODAN)).args.species, 21071)
    T.eq(lineOf("star", context(a, LOCH_MODAN)).need, 2)
    local ctx = context(catch(a, LOCH_MODAN, FRENZY, SOUND), LOCH_MODAN)
    T.eq(lineOf("species", ctx), nil)
    T.deepEq(lineOf("star", ctx), { kind = "star", done = false, have = 0, need = 1,
      args = { page = "lochmodan", star = 2, grade = HEFTY } }, "only the Loch Frenzy is left to ask for")

    ctx = context(catch(account(), LOCH_MODAN, SMALLFISH, SOUND, 150), LOCH_MODAN)
    T.eq(lineOf("species", ctx), nil, "both turned optional")
    T.deepEq(lineOf("star", ctx).args, { page = "lochmodan", star = 2, grade = HEFTY, any = true })
  end)

  -- Data/Pages.lua can ask for fewer fish in a later version. The star is paid at the next catch there (Codex.record), not before.
  T.it("show a full count for a star that the next catch there will bring", function()
    local ctx = context(catch(account(), ELWYNN, SMALLFISH, SOUND), ELWYNN)
    ctx.page.stars = 0
    T.deepEq(lineOf("star", ctx), { kind = "star", done = false, have = 1, need = 1, args = { page = "elwynn", star = 1 } })
    ctx = context(catch(account(), BLASTED_LANDS, SMALLFISH, HEFTY), BLASTED_LANDS)
    ctx.page.stars = 1
    T.eq(lineOf("star", ctx).have, 1)
    ctx = context(catch(account(), BLASTED_LANDS, SMALLFISH, 1), BLASTED_LANDS)
    ctx.page.stars = 0
    T.eq(lineOf("star", ctx).have, 1, "a Runt is a fish too")
    for _, stray in ipairs({ "text", 0, 1.5, -1, math.huge }) do ctx.seen[stray] = "x" end -- Codex.repair leaves such keys where they are
    T.eq(lineOf("star", ctx).have, 1)
  end)
end)

-- The page that the list sends a player to, who stands on this map and has two stars there and on these pages.
local function sentTo(map, fishing, done)
  local a, here = account(), ns.Pages.of(map)
  if here then
    for _, item in ipairs(here.required) do catch(a, map, item, HEFTY) end
  end
  local ctx = context(a, map)
  ctx.fishing = fishing
  for _, id in ipairs(done or {}) do ctx.stars[id] = 2 end
  local line = lineOf("page", ctx)
  return line and line.args.page
end

local BAND_1 = { "elwynn", "dunmorogh", "tirisfal", "mulgore", "durotar", "teldrassil", "zephras" }
local BAND_2 = { "barrens", "darkshore", "lochmodan", "silverpine", "westfall", "stormwind", "orgrimmar", "thunderbluff", "darnassus" }

T.describe("The nearest page with something to do", function()
  -- docs/research/forever-fishing.md:158-163: from which skill a band can be fished, and from which nothing gets away there.
  T.it("lies in the band of the player's skill", function()
    local want = { { nil, "elwynn" }, { 1, "elwynn" }, { 24, "elwynn" }, { 25, "barrens" }, { 74, "barrens" }, { 75, "ashenvale" },
      { 149, "ashenvale" }, { 150, "alterac" }, { 224, "alterac" }, { 225, "azshara" }, { 300, "azshara" }, { 329, "azshara" },
      { 330, "burningsteppes" }, { 425, "burningsteppes" }, { 500, "burningsteppes" } }
    for _, each in pairs(want) do T.eq(sentTo(SEARING_GORGE, each[1], {}), each[2], "Fishing " .. tostring(each[1])) end
  end)

  T.it("lies on the player's own continent while there is one, and else in the order of the Codex", function()
    T.eq(sentTo(STORMWIND, 50), "lochmodan")
    T.eq(sentTo(ORGRIMMAR, 50), "barrens")
    T.eq(sentTo(STORMWIND, 50, { "lochmodan" }), "silverpine")
    T.eq(sentTo(STORMWIND, 50, { "lochmodan", "silverpine", "westfall" }), "barrens", "his band before his continent")
    T.eq(sentTo(SEARING_GORGE, 50), "barrens", "no page, so nobody knows the continent")
  end)

  -- The stars are the account's and the skill is the character's, so an alt can stand before two finished bands.
  T.it("comes from an easier band when his own is done, and never from one that he cannot fish yet", function()
    T.eq(sentTo(ORGRIMMAR, 50, BAND_2), "mulgore")
    local both = {}
    for _, list in ipairs({ BAND_1, BAND_2 }) do
      for _, id in ipairs(list) do both[#both + 1] = id end
    end
    T.eq(sentTo(ORGRIMMAR, 50, both), nil)
    T.eq(sentTo(SEARING_GORGE, 300, { "azshara", "felwood", "feralas", "hinterlands", "moonglade", "tanaris", "ungoro",
      "westernplaguelands" }), "alterac")
  end)

  T.it("says which star is next there", function()
    local ctx = context(catch(account(), ELWYNN, SMALLFISH, SOUND), SEARING_GORGE)
    T.deepEq(lineOf("page", ctx).args, { page = "elwynn", star = 2 })
  end)

  -- The Blasted Lands, the Darkspear Islands and Shen'dralas: no source gives their skill, so they are in nobody's band.
  T.it("is none when every page of a known skill has its two stars", function()
    local all = {}
    for _, page in ipairs(ns.Pages.all) do
      if page.skill then all[#all + 1] = page.id end
    end
    T.eq(#all, 44)
    T.eq(sentTo(SEARING_GORGE, 425, all), nil)
  end)
end)

-- Orders as the engine keeps them, with what a reader adds: which list it is in, and its place there.
local function order(t, index, change)
  local row = ns.OrdersData.byID[t] or { cadence = "weekly", target = 1 }
  local out = { cadence = row.cadence, index = index, t = t, n = 0, target = row.target, done = false, paid = false }
  for key, value in pairs(change or {}) do out[key] = value end
  return out
end

-- The same out of a state of ns.Orders, for ctx.orders.
local function ordersOf(state)
  local out = {}
  for _, cadence in ipairs({ "weekly", "daily" }) do
    for i, saved in ipairs(state[cadence].list) do
      local copy = ns.Util.shallowCopy(saved)
      copy.cadence, copy.index = cadence, i
      out[#out + 1] = copy
    end
  end
  return out
end

-- The template of the order that the list names on this map, or nil.
local function orderAt(map, ...)
  local line = lineOf("order", context(account(), map, { orders = { ... } }))
  return line and line.args.t
end

T.describe("An order in the goal list", function()
  T.it("comes with its count, after the page's fish and star", function()
    local ctx = context(account(), ELWYNN, { orders = { order("pageFish", 2, { page = "elwynn", n = 12 }) } })
    local lines = Goals.lines(ctx)
    T.eq(#lines, 5)
    T.deepEq(lines[5], { kind = "order", done = false, have = 12, need = 20,
      args = { cadence = "weekly", index = 2, t = "pageFish", page = "elwynn" } })
    ctx.orders = { order("speciesFish", 1, { page = "elwynn", item = SMALLFISH, n = 3 }) }
    T.deepEq(Goals.lines(ctx)[5].args, { cadence = "weekly", index = 1, t = "speciesFish", page = "elwynn", item = SMALLFISH })
  end)

  T.it("is one that a catch in this water brings forward", function()
    T.eq(orderAt(ELWYNN, order("pageFish", 1, { page = "westfall" })), nil, "another page's")
    T.eq(orderAt(ELWYNN, order("hatch", 1), order("meals", 1)), nil, "no catch hatches a fry or feeds a fish")
    T.eq(orderAt(ELWYNN, order("heftyFish", 1)), "heftyFish")
    T.eq(orderAt(ELWYNN, order("anyFish", 1, { n = 10, done = true })), nil, "a finished one")
    T.eq(orderAt(ELWYNN, order("fromALaterVersion", 1)), nil)
  end)

  T.it("asks for a second star only where that can still be had", function()
    T.eq(orderAt(ELWYNN, order("secondStar", 1)), "secondStar")
    local a = catch(account(), ELWYNN, SMALLFISH, HEFTY)
    T.eq(lineOf("order", context(a, ELWYNN, { orders = { order("secondStar", 1) } })), nil, "this page has it")
    T.eq(orderAt(SEARING_GORGE, order("secondStar", 1)), nil, "no page, no star")
  end)

  T.it("is this page's own before one for any water, else the first of the list", function()
    T.eq(orderAt(ELWYNN, order("heftyFish", 1), order("anyFish", 1)), "heftyFish")
    T.eq(orderAt(ELWYNN, order("heftyFish", 1), order("anyFish", 1), order("dailyPageFish", 2, { page = "elwynn" })), "dailyPageFish")
  end)

  T.it("counts in a water without a page too, and is enough of a goal there", function()
    local ctx = context(account(), SEARING_GORGE, { orders = { order("pageFish", 1, { page = "elwynn" }), order("anyFish", 1) } })
    T.eq(lineOf("order", ctx).args.t, "anyFish")
    T.eq(lineOf("page", ctx), nil)
  end)
end)

-- An account with so much Glimmer at this Keeper level, in a water without a page.
local function rich(glimmer, level, change)
  local a = account()
  a.wallet.glimmer, a.keeper.level = glimmer, level or 1
  for key, value in pairs(change or {}) do a[key] = value end
  return a
end

-- The kind of the unlock line and what it is about.
local function unlock(ctx)
  local line = Goals.lines(ctx)[2]
  if line and (line.kind == "frame" or line.kind == "companion" or line.kind == "feat") then
    return line.kind, line.args.level or line.args.companion or line.args.feat, line.have, line.need
  end
end

local function sees(ctx, ...)
  T.deepEq({ unlock(ctx) }, { ... })
end

-- Prices: K26 (docs/design/gdd.md:205) and K59 (:238). Frames: Banded Cask 300, Glass Tank 900 at Keeper 4, Reef Tank 4,200 at
-- Keeper 7, Grand Basin 11,200 at Keeper 12. The steward costs 300 at Keeper 3, the gleaner 1,500 at Keeper 6.
T.describe("The next unlock", function()
  local noFeats = { feats = {} }

  T.it("is the frame or the companion of which more is paid", function()
    sees(context(rich(100, 4, { frame = 2 }), SEARING_GORGE, noFeats), "companion", "steward", 100, 300)
    local a = rich(100, 6, { frame = 2 })
    a.companions.owned.steward = true
    sees(context(a, SEARING_GORGE, noFeats), "frame", 3, 100, 900)
  end)

  T.it("is the frame when a companion costs the same", function()
    sees(context(rich(100, 3), SEARING_GORGE, noFeats), "frame", 2, 100, 300)
    sees(context(rich(5000, 3), SEARING_GORGE, noFeats), "frame", 2, 300, 300)
    sees(context(rich(1000, 4, { frame = 2 }), SEARING_GORGE, noFeats), "frame", 3, 900, 900) -- both can be paid
  end)

  T.it("is a companion only once it can join", function()
    sees(context(rich(100, 2, { frame = 2 }), SEARING_GORGE, noFeats), "frame", 3, 100, 900)
  end)

  -- A frame takes both, so it is as near as the one that is further away.
  T.it("weighs a frame by its Keeper level too, and names the level while it is missing", function()
    local ctx = context(rich(5000, 3, { frame = 3 }), SEARING_GORGE, noFeats)
    ctx.companions = { { id = "steward", status = "open", price = 10000 } }
    sees(ctx, "companion", "steward", 5000, 10000) -- half paid, and Keeper 3 of 7 is less
    ctx.companions = {}
    T.deepEq(Goals.lines(ctx)[2], { kind = "frame", done = false, have = 4200, need = 4200,
      args = { level = 4, name = "Reef Tank", keeper = 7 } })
    T.eq(Goals.lines(context(rich(5000, 7, { frame = 3 }), SEARING_GORGE, noFeats))[2].args.keeper, nil)
  end)

  -- docs/design/feats.md:475. Feat 106 asks for 100 catches, 107 for 1,000, 103 for Fishing 150.
  T.it("is the nearest Feat when that is nearer", function()
    local a = rich(100, 1, { facts = { catches = 90 } })
    sees(context(a, SEARING_GORGE), "feat", 106, 90, 100)
    a.wallet.glimmer = 280
    sees(context(a, SEARING_GORGE), "frame", 2, 280, 300)
    a.wallet.glimmer = 270
    sees(context(a, SEARING_GORGE), "frame", 2, 270, 300)
  end)

  T.it("is no Feat that is earned, or whose rung has not shipped", function()
    local ctx = context(account(), SEARING_GORGE)
    ctx.frame = nil
    ctx.feats = { { id = 901, rung = 2, have = 3, need = 3, earned = true }, { id = 902, rung = 3, have = 8, need = 9, earned = false },
      { id = 903, rung = 2, have = 1, need = 9, earned = false }, { id = 904, rung = 2, have = 1, need = 9, earned = false } }
    sees(ctx, "feat", 903, 1, 9)
    ctx.rung = 3
    sees(ctx, "feat", 902, 8, 9)
    ctx.pins = { 902 }
    sees(ctx, "feat", 903, 1, 9)
  end)

  -- Data/Feats.lua: Thirty Species (204) asks for more fish than Data/Species.lua has, and the decor Feats for more pieces than there
  -- are at this rung. The lists are made up here, so that a new fish or piece changes nothing.
  T.it("is no Feat that asks for more than there is, nor one that needs such a Feat", function()
    local species, decor = ns.Species, ns.DecorData
    local fish, pieces = { { seasonal = true } }, { { id = 990026, rung = RUNG, held = true } }
    for i = 1, 29 do fish[#fish + 1] = { id = 990000 + i } end
    for i = 1, 25 do pieces[i + 1] = { id = 990100 + i, rung = i == 25 and 6 or RUNG, source = "stall" } end
    ns.Species = setmetatable({ list = fish }, { __index = species })
    local sets = { { rung = 7, pieces = {} } }
    for i = 2, 5 do sets[i] = { rung = RUNG, pieces = { pieces[i], i == 2 and pieces[1] or nil } } end
    ns.DecorData = { rows = pieces, sets = sets, byID = {}, unscored = {} }
    for _, piece in ipairs(pieces) do ns.DecorData.byID[piece.id] = piece end
    local function nearest(rung, id, need)
      local ctx = context(rich(0, 1, { frame = 5 }), SEARING_GORGE, { rung = rung })
      ctx.feats = { { id = 101, rung = 2, have = 0, need = 1 }, { id = id, rung = rung, have = need - 1, need = need } }
      return ({ unlock(ctx) })[2]
    end
    local ok, err = pcall(function()
      T.eq(nearest(RUNG, 204, 30), 101, "29 fish and a seasonal one")
      T.eq(nearest(7, 219, 5), 101, "Every Water Charted needs it")
      T.eq(nearest(RUNG, 512, 25), 101, "24 pieces, one that nobody can have and one of a later rung")
      T.eq(nearest(6, 512, 25), 512)
      T.eq(nearest(6, 516, 4), 101, "Four Sets: three, one that nobody can finish and one of a later rung")
      T.eq(nearest(7, 516, 4), 516)
      fish[#fish + 1] = { id = 990030 }
      T.eq(nearest(RUNG, 204, 30), 204)
      T.eq(nearest(7, 219, 5), 219)
    end)
    ns.Species, ns.DecorData = species, decor
    if not ok then error(err, 0) end
  end)

  T.it("is a companion that joins for nothing, without a count", function()
    for _, glimmer in ipairs({ 0, 200 }) do
      local ctx = context(rich(glimmer), SEARING_GORGE, noFeats)
      ctx.companions = { { id = "croaker", status = "open", price = 0 } }
      T.deepEq(Goals.lines(ctx)[2], { kind = "companion", done = false, args = { companion = "croaker" } })
      ctx.glimmer = 300
      T.eq(Goals.lines(ctx)[2].kind, "frame", "both are there for the taking")
    end
  end)

  T.it("is not there when nothing is left", function()
    local ctx = context(rich(0, 1, { frame = 5 }), SEARING_GORGE, noFeats)
    T.eq(ctx.frame, nil, "the Grand Basin is the last")
    sees(ctx)
    T.eq(#Goals.lines(ctx), 2, "the level and a page")
  end)
end)

-- The lines after the first two, each as a short text.
local function suggested(ctx)
  local out = {}
  for i, line in ipairs(Goals.lines(ctx)) do
    local args = line.args
    local about = args.feat or args.species or args.star or args.t
    if i > 2 then out[#out + 1] = line.kind .. " " .. about .. (line.done and " done" or "") end
  end
  return out
end

T.describe("A pinned Feat", function()
  local anyFish = { orders = { order("anyFish", 1) } }

  -- docs/design/feats.md:473: it "takes one of the three suggestion lines, so the tracker never exceeds 5 lines".
  T.it("takes a place of this water's goals, before them", function()
    local a = account()
    a.facts.lunkerPages = 3
    T.deepEq(suggested(context(a, ELWYNN, anyFish)), { "species 6291", "star 1", "order anyFish" })
    ns.Feats.pin(a.feats, 117)
    T.deepEq(Goals.lines(context(a, ELWYNN, anyFish))[3], { kind = "feat", done = false, have = 3, need = 5,
      args = { feat = 117, pinned = true } })
    T.deepEq(suggested(context(a, ELWYNN, anyFish)), { "feat 117", "species 6291", "star 1" })
    ns.Feats.pin(a.feats, 101)
    ns.Feats.pin(a.feats, 103)
    T.deepEq(suggested(context(a, ELWYNN, anyFish)), { "feat 117", "feat 101", "feat 103" })
    T.deepEq(suggested(context(a, SEARING_GORGE)), { "feat 117", "feat 101", "feat 103" }, "no place for another page")
  end)

  -- Four Companions (510) comes with rung 6, and rung 2 has two companions. The player chose it, so it is not hidden from him.
  T.it("names its rung while that has not shipped, and leaves its place free when nobody knows it", function()
    local a = account()
    a.facts.companions = 2
    local ctx = context(a, ELWYNN)
    ctx.pins = { 510, 9999, 101 }
    T.deepEq(Goals.lines(ctx)[3], { kind = "feat", done = false, have = 2, need = 4, args = { feat = 510, pinned = true, rung = 6 } })
    T.deepEq(suggested(ctx), { "feat 510", "feat 101", "species 6291" })
    ctx.rung = 6
    T.eq(Goals.lines(ctx)[3].args.rung, nil)
    ctx.pins = { 204 } -- nobody can have Thirty Species yet, but there is a way to go, and the player chose it
    T.eq(suggested(ctx)[1], "feat 204")
  end)

  T.it("goes with the page to go to, too", function()
    local ctx = context(account(), SEARING_GORGE)
    ctx.pins = { 101, 103 }
    T.deepEq(suggested(ctx), { "feat 101", "feat 103", "page 1" })
  end)
end)

T.describe("The goal list is empty", function()
  -- docs/design/owner-forks.md#decided-line-home-2026-12-25; keepers-path.md:258.
  T.it("until the player pins it", function()
    T.deepEq(Goals.lines(context(account(), ELWYNN, { pinned = false })), {})
    T.deepEq(Goals.lines({}), {})
  end)

  T.it("in a fight, in an instance and in a restriction", function()
    for _, reason in ipairs({ "fight", "instance", "restricted" }) do
      T.deepEq(Goals.lines({ pinned = true, [reason] = true }), {}, reason)
      T.eq(#Goals.lines(context(account(), ELWYNN, { [reason] = false })), 4, "no " .. reason)
    end
  end)
end)

T.describe("The next level", function()
  -- What a later rung brings is still said, with its rung: keepers-path.md:160.
  T.it("comes with its XP and what it brings", function()
    local a = account()
    a.keeper = { level = 7, xp = 40, total = 1000 }
    T.deepEq(Goals.lines(context(a, ELWYNN))[1], { kind = "level", done = false, have = 40, need = 328,
      args = { level = 8, reward = "visitors (arrives with R6)", rung = 6 } })
  end)

  T.it("is not there after the last one", function()
    local ctx = context(account(), ELWYNN)
    ctx.keeper = { level = 50, xp = 70, need = 5353, total = 120000, capped = true, rank = "Master Keeper" }
    local lines = Goals.lines(ctx)
    T.eq(#lines, 3)
    T.eq(lines[1].kind, "frame")
  end)
end)

-- keepers-path.md:259: "A finished line shows its checkmark for 5 s, then the next goal takes its place." The caller gives back the
-- lines of last time, `before`, and leaves a finished one out when its 5 seconds are over.
T.describe("A finished goal", function()
  T.it("stays in its place with done = true while the caller holds it, and then the next one follows", function()
    local a = account()
    local before = Goals.lines(context(a, ELWYNN))
    catch(a, ELWYNN, SMALLFISH, SOUND)
    a.keeper.level, a.keeper.xp, a.wallet.glimmer = 2, 15, 75
    local after = Goals.lines(context(a, ELWYNN, { before = before }))
    T.deepEq(after, {
      { kind = "level", done = true, have = 65, need = 65, args = { level = 2, reward = "naming your residents" } },
      { kind = "frame", done = false, have = 75, need = 300, args = { level = 2, name = "Banded Cask" } },
      { kind = "species", done = true, args = { page = "elwynn", species = SMALLFISH, met = true } }, -- so it can be named now
      { kind = "star", done = true, have = 1, need = 1, args = { page = "elwynn", star = 1 } },
    })
    T.deepEq(Goals.lines(context(a, ELWYNN, { before = after })), after, "as long as they are given back")
    T.deepEq(Goals.lines(context(a, STORMWIND, { before = after }))[4], after[4], "on another page too")

    local last = Goals.lines(context(a, ELWYNN, { before = { after[2] } }))
    T.eq(#last, 3)
    T.eq(last[1].args.level, 3)
    T.deepEq(last[3].args, { page = "elwynn", star = 2, grade = HEFTY })
  end)

  -- How many fish that page asks for now is not known here, so the line has no count then.
  T.it("is a star of the page that he has just left", function()
    local a = account()
    local before = Goals.lines(context(a, ELWYNN))
    catch(a, ELWYNN, SMALLFISH, SOUND)
    T.deepEq(Goals.lines(context(a, STORMWIND, { before = before }))[4],
      { kind = "star", done = true, args = { page = "elwynn", star = 1 } })
  end)

  T.it("is not one that only went away", function()
    local a = account()
    local before = Goals.lines(context(a, ELWYNN, { orders = { order("pageFish", 1, { page = "elwynn" }) } }))
    T.eq(#before, 5)
    for i, line in ipairs(Goals.lines(context(a, STORMWIND, { before = before }))) do
      T.eq(line.done, false, "line " .. i)
      T.eq(line.args.page or "stormwind", "stormwind")
    end
    before = Goals.lines(context(a, SEARING_GORGE))
    T.eq(before[3].kind, "page")
    T.eq(lineOf("page", context(a, SEARING_GORGE, { before = before })).done, false)

    local optional = catch(account(), LOCH_MODAN, FRENZY, SOUND, 149)
    before = Goals.lines(context(optional, LOCH_MODAN))
    T.eq(before[3].args.species, 21071)
    catch(optional, LOCH_MODAN, FRENZY, SOUND)
    T.deepEq(before[4].need, 2)
    local ctx = context(optional, LOCH_MODAN, { before = before })
    T.deepEq(suggested(ctx), { "star 1 done" }, "nobody found the other fish")
    T.deepEq(Goals.lines(ctx)[3], { kind = "star", done = true, have = 1, need = 1, args = { page = "lochmodan", star = 1 } })
  end)

  T.it("is a frame that was bought, the last one too, and a companion that joined", function()
    local a = rich(300, 3)
    local before = Goals.lines(context(a, SEARING_GORGE))
    a.frame, a.wallet.glimmer = 2, 0
    T.deepEq(Goals.lines(context(a, SEARING_GORGE, { before = before }))[2],
      { kind = "frame", done = true, have = 300, need = 300, args = { level = 2, name = "Banded Cask" } })

    a = rich(11200, 12, { frame = 4 })
    before = Goals.lines(context(a, SEARING_GORGE))
    a.frame = 5
    T.eq(lineOf("frame", context(a, SEARING_GORGE, { before = before })).done, true)

    a = rich(900, 3, { frame = 2 })
    a.companions.owned.steward = true
    before = Goals.lines(context(a, SEARING_GORGE))
    T.eq(before[2].args.keeper, 4)
    a.keeper.level, a.wallet.glimmer, a.frame = 4, 40, 3
    T.deepEq(Goals.lines(context(a, SEARING_GORGE, { before = before }))[2],
      { kind = "frame", done = true, have = 900, need = 900, args = { level = 3, name = "Glass Tank" } }, "no level is missing now")

    a = rich(200, 4, { frame = 2 })
    before = Goals.lines(context(a, SEARING_GORGE))
    T.eq(before[2].args.companion, "steward")
    a.wallet.glimmer = 500
    T.eq(Goals.lines(context(a, SEARING_GORGE, { before = before }))[2].done, false, "it can be paid now")
    a.companions.owned.steward = true
    local line = Goals.lines(context(a, SEARING_GORGE, { before = before }))[2]
    T.deepEq(line, { kind = "companion", done = true, have = 300, need = 300, args = { companion = "steward" } })
  end)

  T.it("is an order that was filled, claimed or not", function()
    local open = order("anyFish", 2, { n = 9 })
    local before = Goals.lines(context(account(), SEARING_GORGE, { orders = { order("meals", 1), open } }))
    T.eq(before[3].have, 9)
    for _, paid in ipairs({ false, true }) do
      local filled = order("anyFish", 2, { n = 10, done = true, paid = paid })
      local ctx = context(account(), SEARING_GORGE, { before = before, orders = { order("meals", 1, { done = true }), filled } })
      T.deepEq(Goals.lines(ctx)[3], { kind = "order", done = true, have = 10, need = 10,
        args = { cadence = "daily", index = 2, t = "anyFish" } })
    end
    -- A new day has taken the first of the list away, so another order stands in its place.
    local ctx = context(account(), SEARING_GORGE, { before = before })
    ctx.orders = { order("dailyPageFish", 2, { page = "elwynn", done = true }) }
    T.eq(lineOf("order", ctx), nil)
    ctx.orders = { order("anyFish", 1), order("heftyFish", 2, { done = true }) }
    T.deepEq({ lineOf("order", ctx).done, lineOf("order", ctx).args.index }, { false, 1 })
  end)

  -- At a new day the done dailies go, so the others move up (Orders.roll).
  T.it("is an order that moved up in its list, and not the one that came into its place", function()
    local function daily(page, n) return { t = "dailyPageFish", page = page, target = 8, n = n, done = n == 8, paid = false } end
    local state = ns.Orders.newState()
    state.weekly.week = 1
    state.daily = { day = 1, list = { daily("durotar", 8), daily("elwynn", 7), daily("westfall", 7) } }
    local before = Goals.lines(context(account(), ELWYNN, { orders = ordersOf(state), day = 1 }))
    T.eq(before[5].args.index, 2)

    ns.Orders.roll(state, { week = 1, day = 2 }, { seed = 1, level = 5, rung = RUNG, pages = {} })
    ns.Orders.event(state, { act = "catch", item = 6361, page = "westfall", grade = SOUND })
    T.eq(state.daily.list[2].done, true, "Westfall's, where Elwynn's was")
    local lines = Goals.lines(context(account(), ELWYNN, { orders = ordersOf(state), day = 2, before = before }))
    T.deepEq(lines[5], { kind = "order", done = false, have = 7, need = 8,
      args = { cadence = "daily", index = 1, t = "dailyPageFish", page = "elwynn", day = 2 } })

    ns.Orders.event(state, { act = "catch", item = SMALLFISH, page = "elwynn", grade = SOUND })
    lines = Goals.lines(context(account(), ELWYNN, { orders = ordersOf(state), day = 2, before = before }))
    T.deepEq(lines[5], { kind = "order", done = true, have = 8, need = 8,
      args = { cadence = "daily", index = 1, t = "dailyPageFish", page = "elwynn", day = 2 } }, "with the place where it is now")
  end)

  -- Without a visited page three dailies can only be of two kinds, so two of them can be alike.
  T.it("is that one of two alike which stands in its place", function()
    local function twins(first, second) return { orders = { order("anyFish", 1, first), order("anyFish", 2, second) } } end
    local ctx = context(account(), SEARING_GORGE, twins({ n = 10, done = true }, { n = 4 }))
    ctx.before = Goals.lines(ctx)
    T.deepEq({ ctx.before[3].args.index, ctx.before[3].have }, { 2, 4 })
    T.deepEq(Goals.lines(ctx), ctx.before)

    ctx = context(account(), SEARING_GORGE, twins({ n = 9 }, { n = 8 }))
    ctx.before = Goals.lines(ctx)
    ctx.orders = twins({ n = 10, done = true }, { n = 9 }).orders
    T.deepEq({ lineOf("order", ctx).done, lineOf("order", ctx).args.index }, { true, 1 })
  end)

  T.it("is the older one of two alike when a new day moved both up", function()
    local function daily(t, n) return { t = t, target = ns.OrdersData.byID[t].target, n = n, done = false, paid = false } end
    for _, younger in ipairs({ 4, 8 }) do
      local state = ns.Orders.newState()
      state.daily = { day = 1, list = { daily("meals", 4), daily("anyFish", 9), daily("anyFish", younger) } }
      local function look(before)
        return Goals.lines(context(account(), SEARING_GORGE, { orders = ordersOf(state), day = state.daily.day, before = before }))
      end
      local before = look()
      T.deepEq({ before[3].args.index, before[3].have }, { 2, 9 })
      ns.Orders.event(state, { act = "feed" })
      ns.Orders.roll(state, { week = 1, day = 2 }, { seed = 3, level = 5, rung = RUNG, pages = {} })
      ns.Orders.event(state, { act = "catch", item = SMALLFISH, grade = SOUND })
      local lines = look(before)
      T.deepEq(lines[3], { kind = "order", done = true, have = 10, need = 10,
        args = { cadence = "daily", index = 1, t = "anyFish", day = 2 } })

      -- The next day takes it out of the list, and the caller still holds its line.
      ns.Orders.roll(state, { week = 1, day = 3 }, { seed = 3, level = 5, rung = RUNG, pages = {} })
      T.deepEq(look(lines)[3], lines[3])
      table.remove(lines, 3)
      T.deepEq({ look(lines)[3].done, look(lines)[3].have }, { false, younger + 1 }, "and then the other one")
    end
  end)

  -- Feats.evaluate takes the pin of an earned Feat away.
  T.it("is a Feat that was earned, a pinned one in the place where it stood", function()
    local a = account()
    for _, id in ipairs({ 101, 106, 117 }) do ns.Feats.pin(a.feats, id) end
    a.facts.catches = 99
    local before = Goals.lines(context(a, ELWYNN))
    a.facts.catches = 100
    ns.Feats.evaluate(a.feats, ns.FeatsData.rows, a.facts, { rung = RUNG, day = 1 })
    T.deepEq(a.feats.track, { 101, 117 })
    local ctx = context(a, ELWYNN, { before = before })
    T.deepEq(Goals.lines(ctx)[4], { kind = "feat", done = true, have = 100, need = 100, args = { feat = 106, pinned = true } })
    T.deepEq(suggested(ctx), { "feat 101", "feat 106 done", "feat 117" })
    ns.Feats.pin(a.feats, 103)
    T.deepEq(suggested(context(a, ELWYNN, { before = before })), { "feat 101", "feat 106 done", "feat 117" }, "the new pin waits")
    T.deepEq(suggested(context(a, ELWYNN)), { "feat 101", "feat 117", "feat 103" })

    a = rich(0, 1, { facts = { catches = 99 } })
    before = Goals.lines(context(a, SEARING_GORGE))
    T.eq(before[2].args.feat, 106)
    ns.Feats.evaluate(a.feats, ns.FeatsData.rows, { catches = 100 }, { rung = RUNG, day = 1 })
    T.deepEq(Goals.lines(context(a, SEARING_GORGE, { before = before }))[2],
      { kind = "feat", done = true, have = 100, need = 100, args = { feat = 106 } })
  end)

  T.it("never pushes the list past its five lines", function()
    local a = account()
    local before = Goals.lines(context(a, ELWYNN, { orders = { order("anyFish", 1, { n = 9 }) } }))
    catch(a, ELWYNN, SMALLFISH, HEFTY)
    for _, id in ipairs({ 101, 103 }) do ns.Feats.pin(a.feats, id) end
    local ctx = context(a, ELWYNN, { before = before, orders = { order("anyFish", 1, { n = 10, done = true }) } })
    T.deepEq(suggested(ctx), { "species 6291 done", "star 1 done", "order anyFish done" }, "the pins wait")
    table.remove(before, 3)
    T.deepEq(suggested(ctx), { "feat 101", "star 1 done", "order anyFish done" })
  end)

  T.it("keeps its place when the player goes to a water with goals of its own", function()
    local a = catch(account(), ELWYNN, SMALLFISH, HEFTY)
    ns.Feats.pin(a.feats, 101)
    local before = Goals.lines(context(a, ELWYNN, { orders = { order("anyFish", 1, { n = 9 }) } }))
    T.eq(#before, 4)
    local after = context(a, STORMWIND, { before = before, orders = { order("anyFish", 1, { n = 10, done = true }) } })
    T.deepEq(suggested(after), { "feat 101", "species 6289", "order anyFish done" })
  end)
end)

-- The ledger of a login: docs/design/gdd.md:623-625, keepers-path.md:292 and feats.md K204 and K211.
T.describe("The login ledger", function()
  T.it("says nothing when nothing came", function()
    T.deepEq(Goals.ledger({}), {})
    T.deepEq(Goals.ledger({ rested = 0, settled = { levels = {}, glimmer = 0 }, credit = {}, feats = {}, offers = {}, points = 0,
      late = {}, newOrders = { weekly = 0, daily = 0 }, bank = 0, food = { stock = 4 } }), {}, "a free serving in stock is no news")
  end)

  -- Ten Living Barrel levels and 5,000 XP over them make level 16, and purses of 110 to 160 Glimmer. Its 12 talent points are all to
  -- spend. The four Cooking Feats are worth 5, 5, 5 and 10 points; 101, 106 and 117 are worth 5, 5 and 25 (feats.md section 3).
  local function everything()
    local settled = { levels = {}, glimmer = 810 }
    for level = 11, 16 do settled.levels[#settled.levels + 1] = { level = level, purse = 10 * level, reward = "a talent point" } end
    local cook = ns.Feats.evaluate(ns.Feats.newState(), ns.FeatsData.rows, { cooking = 300 }, { rung = RUNG, day = 1, retro = true })
    return { rested = 200, settled = settled, credit = cook.earned, feats = { 101, 106, 117 }, offers = { 5, 10, 15 }, points = 12,
      late = { { glimmer = 150, xp = 100 }, { glimmer = 40, xp = 30 } }, newOrders = { weekly = 3, daily = 2 }, bank = 75,
      food = { id = "kinship", left = 1800, stock = 0 } }
  end
  local ALL = {
    { kind = "rested", args = { centiHours = 200 } },
    { kind = "levels", args = { level = 16, count = 6, glimmer = 810 } },
    { kind = "credit", args = { count = 4, points = 25 } },
    { kind = "feats", args = { count = 3, points = 35 } },
    { kind = "offers", args = { levels = { 5, 10, 15 } } },
    { kind = "points", args = { count = 12 } },
    { kind = "late", args = { count = 2, glimmer = 190, xp = 130 } },
    { kind = "orders", args = { weekly = 3, daily = 2 } },
    { kind = "banked", args = { xp = 75 } },
    { kind = "food", args = { id = "kinship", left = 1800 } },
  }

  T.it("has one entry a kind when everything comes at once", function()
    local ctx = everything()
    local entries = Goals.ledger(ctx)
    T.deepEq(entries, ALL)
    T.truthy(entries[5].args.levels ~= ctx.offers, "a copy")
  end)

  T.it("has each entry by itself too", function()
    local fields = { "rested", "settled", "credit", "feats", "offers", "points", "late", "newOrders", "bank", "food" }
    for i, field in ipairs(fields) do
      T.deepEq(Goals.ledger({ [field] = everything()[field] }), { ALL[i] }, field)
    end
  end)

  T.it("tells of a new day's order without a new week, and the other way round", function()
    T.deepEq(Goals.ledger({ newOrders = { weekly = 0, daily = 1 } }), { { kind = "orders", args = { weekly = 0, daily = 1 } } })
    T.deepEq(Goals.ledger({ newOrders = { weekly = 3, daily = 0 } }), { { kind = "orders", args = { weekly = 3, daily = 0 } } })
  end)
end)

-- A made-up moment of an account, drawn from a seed: a map or none, catches there and elsewhere, companions, Feats, pins and orders.
local MAPS = { ELWYNN, LOCH_MODAN, WINTERSPRING, BLASTED_LANDS, STORMWIND, ORGRIMMAR, SEARING_GORGE }
local FISH = { SMALLFISH, FRENZY, 6289, 6361, 13757, 13759, 13889, SQUID }
local function moment(seed)
  local rng = ns.Rolls.newStream(ns.Rolls.seedFrom("goals", seed))
  local function upTo(n) return math.floor(rng() * n) + 1 end
  local a = rich(upTo(12000) - 1, upTo(10), { frame = upTo(5) })
  a.keeper.xp = upTo(ns.KP.need(a.keeper.level)) - 1
  for _ = 1, upTo(6) do catch(a, MAPS[upTo(#MAPS)], FISH[upTo(#FISH)], upTo(7)) end
  for _, id in ipairs({ "steward", "gleaner" }) do a.companions.owned[id] = upTo(2) == 1 or nil end
  a.facts = { residents = upTo(2) - 1, catches = upTo(1200), species = upTo(12), pagesFished = upTo(12), fishing = upTo(300) }
  ns.Feats.evaluate(a.feats, ns.FeatsData.rows, a.facts, { rung = RUNG, day = 1 })
  for _ = 1, upTo(4) - 1 do ns.Feats.pin(a.feats, ns.FeatsData.rows[upTo(#ns.FeatsData.rows)].id) end
  local book, pages = ns.Orders.newState(), {}
  for id, page in pairs(a.codex.pages) do
    local caught = {}
    for item in pairs(page.seen) do caught[#caught + 1] = item end
    pages[#pages + 1] = { id = id, stars = page.stars, caught = caught }
  end
  ns.Orders.roll(book, { week = 1, day = 1 }, { seed = seed, level = a.keeper.level, rung = RUNG, pages = pages })
  a.orders = ordersOf(book)
  for _, each in ipairs(a.orders) do
    each.done = upTo(4) == 1
    each.n = each.done and each.target or each.n
  end
  return context(a, MAPS[upTo(#MAPS)], { fishing = upTo(300) })
end

T.describe("Whatever an account has", function()
  local PLACES = { level = 1, frame = 2, companion = 2, feat = 2, species = 4, star = 5, order = 6, page = 7 }

  T.it("there are five lines at most, in their order, and three of them for this water", function()
    local before, seen, most = nil, {}, 0
    for seed = 1, 500 do
      local ctx = moment(seed)
      if seed % 2 == 0 then ctx.before = before end
      local was = seed <= 50 and ns.Util.deepCopy(ctx)
      local lines = Goals.lines(ctx)
      if was then
        T.deepEq(ctx, was, "what came in stays as it was")
        T.deepEq(Goals.lines(ctx), lines, "the same again")
      end
      local place, here, feats = 0, 0, {}
      for _, line in ipairs(lines) do
        local own = line.args.pinned and 3 or PLACES[line.kind]
        T.truthy(own > place or own == 3 and place == 3, "seed " .. seed .. ": " .. line.kind .. " in its place")
        place, seen[line.kind] = own, true
        if own > 2 then here = here + 1 end
        if line.kind == "feat" then
          T.falsy(feats[line.args.feat], "a Feat that is there twice")
          feats[line.args.feat] = true
        end
        T.truthy(line.done == false or ctx.before ~= nil, "nothing is finished without a line of last time")
        T.eq(line.have == nil, line.need == nil)
        T.truthy(line.have == nil or line.have >= 0 and line.have <= line.need, "seed " .. seed .. ": a count within its bar")
      end
      T.truthy(#lines <= 5 and here <= 3 and here >= 1, "seed " .. seed .. ": " .. #lines .. " lines, " .. here .. " of them here")
      before, most = lines, math.max(most, #lines)
    end
    T.eq(most, 5)
    for kind in pairs(PLACES) do T.truthy(seen[kind], "no " .. kind .. " in 500 of them") end
  end)

  -- brief.md#decided-lean-ups-2026-12-01: a guarantee stands in a tooltip alone.
  T.it("no kind and no key tells of bad luck", function()
    local function look(t)
      for key, value in pairs(t) do
        for _, word in ipairs({ key, key == "kind" and value or "" }) do
          for _, bad in ipairs({ "pity", "guarant", "miss", "luck", "owed", "favor", "chance" }) do
            T.falsy(tostring(word):lower():find(bad, 1, true), tostring(word))
          end
        end
        if type(value) == "table" then look(value) end
      end
    end
    for seed = 1, 40 do look(Goals.lines(moment(seed))) end
    local least = Goals.ledger({ rested = 1, settled = { levels = { { level = 2 } }, glimmer = 20 }, credit = { 101 },
      feats = { 101 }, offers = { 5 }, points = 1, late = { { glimmer = 1, xp = 1 } }, newOrders = { weekly = 3, daily = 1 }, bank = 1,
      food = { id = "fed", left = 1 } })
    T.eq(#least, 10, "one of anything is worth a word")
    look(least)
  end)
end)
