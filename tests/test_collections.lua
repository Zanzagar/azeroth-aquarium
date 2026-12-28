-- Sim/Collections.lua and Data/Finds.lua: where a catch goes that is no tank fish, and what it brings.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01: "Fished junk ... becomes placeable decor", "Fished
-- coins ... and treasure become collections and treasure decor", "Tournament or trophy fish and record weights get mounted on
-- a trophy wall". Rules: docs/design/gdd.md:240 (K61), :274-275 and :474-480, docs/design/feats.md:176-181.
-- Evidence tier: stub-verified. Pure logic held against the documents; nothing here is client-verified.
local T = ...

-- The modules in the TOC's order, Data after Sim, so that a Sim file that reads a table at file level fails here.
local ns = {}
for _, file in ipairs({ "Core/Util.lua", "Sim/Rolls.lua", "Sim/Classify.lua", "Sim/Codex.lua", "Sim/Collections.lua", "Sim/Talents.lua",
  "Data/Constants.lua", "Data/Catalog.lua", "Data/Species.lua", "Data/Pages.lua", "Data/Finds.lua", "Data/Decor.lua", "Data/Talents.lua" }) do
  assert(loadfile("AzerothAquarium/" .. file))("AzerothAquarium", ns)
end
local Collections = ns.Collections

local SKULL = 6301

-- One unit out of the water, as ns.Game's catch result has it.
local function caught(item) return { kind = ns.Catalog.byID[item].kind, item = item } end

T.describe("A find (gdd.md:474)", function()
  T.it("adds an entry and its piece of decor the first time, and only counts after that", function()
    local state = Collections.newState()
    T.deepEq(Collections.add(state, caught(SKULL)), { kind = "finds", first = true, piece = 190400 })
    T.deepEq(Collections.add(state, caught(SKULL)), { kind = "finds", first = false })
    T.deepEq(state, { finds = { [SKULL] = 2 }, coins = {}, trophies = {} })
  end)

  -- gdd.md:474, "Mapping". The two clam beds are given to the three clams in our own order. A piece without a model is the icon of
  -- its item (own ids: Data/Decor.lua has the same).
  T.it("has the piece that the design gives it, and no other find has one", function()
    local want = { [6301] = 190400, [6356] = 196976, [20708] = 196982, [3820] = 200829, [5523] = 196998, [5524] = 196999,
      [7973] = 196998, [6455] = "icon:6455", [6352] = "icon:6352", [6307] = "icon:6307" }
    local state, entries = Collections.newState(), 0
    for _, row in ipairs(ns.Catalog.items) do
      if row.kind == "junk" or row.kind == "treasure" or row.kind == "reagent" then
        entries = entries + 1
        T.deepEq(Collections.add(state, caught(row.id)), { kind = "finds", first = true, piece = want[row.id] }, tostring(row.id))
      end
    end
    T.eq(entries, 26, "3 junk, 19 treasure, 4 reagents (gdd.md:266)")
    local mapped = 0
    for item in pairs(ns.Finds) do
      T.truthy(want[item], tostring(item))
      mapped = mapped + 1
    end
    T.eq(mapped, 10)
  end)
end)

-- AGENTS.md, "No invented IDs": each ID is on the line that its row cites.
T.it("The data cites for each piece, pile and quest fish a line of the research that has its ID", function()
  local lines = {}
  local function check(id, src)
    local path, number = src:match("^(docs/research/[%w-]+%.md):(%d+)$")
    if not lines[path] then
      lines[path] = {}
      for line in io.lines(path) do table.insert(lines[path], line) end
    end
    T.truthy(lines[path][tonumber(number)]:find("%f[%d]" .. tostring(id):match("%d+") .. "%f[%D]"), id .. " at " .. src)
  end
  for _, row in pairs(ns.Finds) do check(row.piece, row.src) end
  for _, row in ipairs(ns.CoinPiles) do check(row.piece, row.src) end
  for item, row in pairs(ns.QuestFish) do check(item, row.src) end
end)

-- A piece goes into the save by the ID that Data/Finds.lua gives it, and is placed by the one that Data/Decor.lua has.
T.describe("The pieces of the finds and the coins", function()
  T.it("are the decor of those two sources, each piece of them and no other", function()
    local given, listed = { finds = {}, coins = {} }, { finds = {}, coins = {} }
    for _, row in pairs(ns.Finds) do given.finds[row.piece] = row.src end
    for _, row in ipairs(ns.CoinPiles) do given.coins[row.piece] = row.src end
    for _, piece in ipairs(ns.DecorData.rows) do
      if listed[piece.source] then listed[piece.source][piece.id] = piece.src end
    end
    T.deepEq(listed, given)
  end)

  -- gdd.md:514: a model that does not load shows its icon instead. Clams have different icons, and each brings its own bed.
  T.it("fall back to the icon of an item that brings them, wherever it is a find's icon", function()
    local n = 0
    for _, piece in ipairs(ns.DecorData.rows) do
      local item = piece.source == "finds" and tonumber(piece.iconSrc:match("item (%d+)$"))
      if item then
        T.eq(ns.Finds[item].piece, piece.id, "the icon of item " .. item)
        n = n + 1
      end
    end
    T.eq(n, 8, "all but the second chest, whose icon is another one")
  end)
end)

T.describe("The home of a catch (gdd.md:269-275)", function()
  -- gdd.md:275 sends quest fish to the wall and the rest to the Finds log; :469 names the quest fish: Nat Pagle's four.
  local PAGLES = { [16967] = true, [16968] = true, [16969] = true, [16970] = true }
  local HOME = { junk = "finds", treasure = "finds", reagent = "finds", other = "finds", coin = "coins", trophy = "trophies" }

  T.it("is one of the three collections for every item of the catalogue that is no fish, and none for a fish", function()
    local state, entries = Collections.newState(), { finds = 0, coins = 0, trophies = 0, none = 0 }
    for _, row in ipairs(ns.Catalog.items) do
      local home = HOME[row.kind] or row.kind == "quest" and (PAGLES[row.id] and "trophies" or "finds") or nil
      local got = Collections.add(state, caught(row.id))
      T.eq(got and got.kind, home, tostring(row.id))
      T.eq(home and state[home][row.id], home and 1, tostring(row.id))
      entries[home or "none"] = entries[home or "none"] + 1
    end
    -- gdd.md:266: 41 fish, 3 junk, 44 coins, 19 treasure, 42 trophies, 9 quest, 4 reagent and 4 other items.
    T.deepEq(entries, { finds = 3 + 19 + 4 + 4 + 5, coins = 44, trophies = 42 + 4, none = 41 })
  end)

  -- gdd.md:283: an item that nobody knows yet is logged. ns.Classify calls it "other", or goes by its class.
  T.it("is the Finds for an item that the catalogue does not have, and it brings no piece", function()
    for _, kind in ipairs({ "other", "junk", "treasure", "reagent", "quest" }) do
      local state = Collections.newState()
      T.deepEq(Collections.add(state, { kind = kind, item = 990001 }), { kind = "finds", first = true }, kind)
      T.deepEq(state.finds, { [990001] = 1 }, kind)
    end
  end)

  -- living-barrel.md:248: "A unit without an item ID, such as money, is not counted".
  T.it("is nowhere for a unit without an item ID, such as money", function()
    local state = Collections.newState()
    T.eq(Collections.add(state, { kind = "other" }), nil)
    T.deepEq(state, Collections.newState())
  end)
end)

-- The hero coins of the catalogue, in its order.
local COINS = {}
for _, row in ipairs(ns.Catalog.items) do
  if row.kind == "coin" then COINS[#COINS + 1] = row.id end
end

T.describe("The Coin Hoard (gdd.md:475, K61)", function()
  -- "Thresholds by count, never all 44: 10 / 20 / 30, shown as gold piles 200137 -> 200136 -> 200135".
  T.it("puts up a gold pile at 10, 20 and 30 different coins, and no more at all 44", function()
    T.eq(#COINS, 44)
    local PILES = { [10] = { 1, 200137 }, [20] = { 2, 200136 }, [30] = { 3, 200135 } }
    local state, shows = Collections.newState(), 0
    T.eq(Collections.coinDisplay(state), 0)
    for n, coin in ipairs(COINS) do
      local display, piece = unpack(PILES[n] or {})
      T.deepEq(Collections.add(state, caught(coin)), { kind = "coins", first = true, display = display, piece = piece }, "coin " .. n)
      shows = display or shows
      T.eq(Collections.coinDisplay(state), shows, "with " .. n)
    end
    T.eq(shows, 3)
  end)

  T.it("counts different coins: thirty of one coin bring nothing, nor does another of the tenth", function()
    local state = Collections.newState()
    for n = 1, 30 do T.deepEq(Collections.add(state, caught(COINS[1])), { kind = "coins", first = n == 1 }) end
    T.eq(Collections.coinDisplay(state), 0)
    for i = 2, 10 do Collections.add(state, caught(COINS[i])) end
    T.eq(Collections.coinDisplay(state), 1)
    T.deepEq(Collections.add(state, caught(COINS[10])), { kind = "coins", first = false })
  end)
end)

-- What Trophy Hall gives at a rank, as the game will pass it on.
local function trophyHall(rank) return ns.Talents.effects({ trophyHall = rank }, 2).trophyMax end

T.describe("The Trophy Wall (gdd.md:476, K61)", function()
  -- "+1 % production per mounted plaque, to +10 %"; keepers-path.md:207: "Trophy Wall cap +2 % a rank (2)".
  T.it("adds one per cent for each different plaque, up to ten, or twelve and fourteen with the talent", function()
    local state = Collections.newState()
    T.eq(Collections.bonus(state), 0)
    local n = 0
    for _, row in ipairs(ns.Catalog.items) do
      if row.kind == "trophy" and n < 16 then
        n = n + 1
        T.deepEq(Collections.add(state, caught(row.id)), { kind = "trophies", first = true })
        T.deepEq(Collections.add(state, caught(row.id)), { kind = "trophies", first = false }, "another of it adds nothing")
        T.near(Collections.bonus(state), math.min(n, 10) / 100, 1e-12, n .. " plaques")
        T.near(Collections.bonus(state, trophyHall(1)), math.min(n, 12) / 100, 1e-12, n .. " with one rank")
        T.near(Collections.bonus(state, trophyHall(2)), math.min(n, 14) / 100, 1e-12, n .. " with two")
      end
    end
    T.eq(n, 16)
  end)

  -- "Lunker, Legend and derby plaques", which their own systems hang up.
  T.it("takes a plaque under a key of its caller's, once", function()
    local state = Collections.newState()
    T.eq(Collections.plaque(state, "lunker:6291"), true)
    T.eq(Collections.plaque(state, "lunker:6291"), false)
    T.eq(Collections.plaque(state, "lunker:6303"), true)
    T.eq(Collections.plaque(state, "lunker:6291", {}), false)
    T.deepEq(state, { finds = {}, coins = {}, trophies = { ["lunker:6291"] = 3, ["lunker:6303"] = 1 } })
    T.near(Collections.bonus(state), 0.02)
  end)

  -- K61: "a plaque for a seasonal species is for show and adds nothing". owner-forks.md, V40: the for-show plaques return.
  T.it("takes no plaque without a key, nor one whose key would make it one for show", function()
    local state = Collections.newState()
    T.eq(Collections.plaque(state), false)
    for _, key in ipairs({ "", "show:", "show:lunker:6291", 6292, true }) do -- 6292 is an item's: a catch brings that one
      T.eq(Collections.plaque(state, key), false, tostring(key))
      T.eq(Collections.plaque(state, key, { bonus = false }), false, tostring(key))
    end
    T.deepEq(state, Collections.newState())
  end)

  T.it("counts no plaque past the highest number that a save holds", function()
    local state = Collections.newState()
    state.trophies.derby = 2 ^ 53 - 2
    for _ = 1, 2 do T.eq(Collections.plaque(state, "derby"), false) end
    T.eq(state.trophies.derby, 2 ^ 53 - 1)
    T.deepEq(Collections.repair(state), {})
  end)

  T.it("has plaques for show, which hang there and add nothing", function()
    local shows = { squid = { species = 13755 }, bass = { species = 13756 }, relic = { bonus = false } }
    local state = Collections.newState()
    for key, opts in pairs(shows) do
      T.eq(Collections.plaque(state, key, opts), true, key)
      T.eq(Collections.plaque(state, key, opts), false, key .. " again")
    end
    T.deepEq(state.trophies, { ["show:squid"] = 2, ["show:bass"] = 2, ["show:relic"] = 2 }, "as the save has them")
    T.eq(Collections.bonus(state), 0)
    T.deepEq(Collections.counts(state), { finds = 0, coins = 0, trophies = 0, plaques = 0, onWall = 3 })
    for n = 1, 9 do Collections.plaque(state, "lunker:" .. n, { species = 6291, bonus = true }) end
    T.near(Collections.bonus(state), 0.09)
    T.deepEq(Collections.counts(state), { finds = 0, coins = 0, trophies = 0, plaques = 9, onWall = 12 })
  end)

  T.it("keeps a plaque as it was first hung, for show or not", function()
    local state = Collections.newState()
    Collections.plaque(state, "relic", { bonus = false })
    Collections.plaque(state, "derby")
    T.eq(Collections.plaque(state, "relic"), false)
    T.eq(Collections.plaque(state, "derby", { bonus = false }), false)
    T.near(Collections.bonus(state), 0.01)
    T.eq(Collections.counts(state).onWall, 2)
  end)
end)

T.describe("The counts for the feats (feats.md:176-181)", function()
  -- CO1-3 different coins, CO4-5 Finds, CO6-7 real "N Pound" trophies, CO8 the plaques that fill the wall's bonus.
  T.it("tell the finds, the coins, the N Pound trophies and the plaques of a full collection", function()
    local state = Collections.newState()
    for _, row in ipairs(ns.Catalog.items) do Collections.add(state, caught(row.id)) end
    -- forever-fishing.md:270-276: 3 snappers, 5 catfish, 6 salmon, 6 redgills, 5 yellowtails, 7 lobsters and 4 mightfish.
    local pounds = 3 + 5 + 6 + 6 + 5 + 7 + 4
    T.deepEq(Collections.counts(state), { finds = 35, coins = 44, trophies = pounds, plaques = 46, onWall = 46 })
  end)

  T.it("tell different things only, however many of each there were", function()
    local state = Collections.newState()
    for _, item in ipairs({ SKULL, SKULL, 6352, COINS[1], COINS[1], 6292, 6292, 19807, 19807, 16967 }) do
      Collections.add(state, caught(item))
    end
    T.deepEq(Collections.counts(state), { finds = 2, coins = 1, trophies = 1, plaques = 3, onWall = 3 })
  end)
end)

T.describe("The pieces that the player owns", function()
  T.it("are one for each mapped find, in the order of the items, and then the gold piles", function()
    local state = Collections.newState()
    T.deepEq(Collections.pieces(state), {})
    for _, item in ipairs({ 7973, SKULL, SKULL, 6351, 5523, 6455, 16967, 6292 }) do Collections.add(state, caught(item)) end
    T.deepEq(Collections.pieces(state), { 196998, 190400, "icon:6455", 196998 }, "two open clam beds, from two clams")
    for i = 1, 20 do Collections.add(state, caught(COINS[i])) end
    T.deepEq(Collections.pieces(state), { 196998, 190400, "icon:6455", 196998, 200137, 200136 })
  end)

  -- What a caller gave the player at each catch is what the list says he has.
  T.it("are the very ones that the catches gave", function()
    local state, given = Collections.newState(), {}
    for _, row in ipairs(ns.Catalog.items) do
      for _ = 1, 2 do
        local piece = (Collections.add(state, caught(row.id)) or {}).piece
        if piece then given[piece] = (given[piece] or 0) + 1 end
      end
    end
    local owned = {}
    for _, piece in ipairs(Collections.pieces(state)) do owned[piece] = (owned[piece] or 0) + 1 end
    T.deepEq(owned, given)
    T.eq(#Collections.pieces(state), 10 + 3)
  end)
end)

T.describe("What was caught before there were collections", function()
  -- What the catalogue has, one to three of each, and an item that it does not have.
  local function amounts()
    local counts = { [990001] = 2 }
    for i, row in ipairs(ns.Catalog.items) do
      if row.kind ~= "fish" then counts[row.id] = i % 3 + 1 end
    end
    return counts
  end

  T.it("fills them as the same catches one by one would, and only once", function()
    local filled, caughtOnes = Collections.newState(), Collections.newState()
    for item, n in pairs(amounts()) do
      for _ = 1, n do Collections.add(caughtOnes, ns.Catalog.byID[item] and caught(item) or { kind = "other", item = item }) end
    end
    T.eq(Collections.fill(filled, amounts()), 166 - 41 + 1)
    T.deepEq(filled, caughtOnes)
    T.eq(Collections.fill(filled, amounts()), 0)
    T.deepEq(filled, caughtOnes)
  end)

  T.it("tells how many entries are new, and never lowers a count", function()
    local state = Collections.newState()
    for _ = 1, 3 do Collections.add(state, caught(SKULL)) end
    T.eq(Collections.fill(state, { [SKULL] = 2, [6352] = 1, [COINS[1]] = 4 }), 2)
    T.deepEq(state, { finds = { [SKULL] = 3, [6352] = 1 }, coins = { [COINS[1]] = 4 }, trophies = {} })
    T.eq(Collections.fill(state, { [SKULL] = 5 }), 0)
    T.eq(state.finds[SKULL], 5)
  end)

  -- ns.Codex.repair leaves 0 for a damaged count of live units, and anything under a key that is no item.
  T.it("takes nothing from a count of 0, a fish or what is no item", function()
    local state = Collections.newState()
    T.eq(Collections.fill(state, { [SKULL] = 0, [6291] = 4, later = 3, [6352.5] = 2, [6356] = "2" }), 0)
    T.deepEq(state, Collections.newState())
  end)
end)

T.describe("A save of Living Barrel", function()
  -- living-barrel.md section 7: codex.live counts the live units of each item that is no fish, "and only it may ever pay".
  T.it("brings in what was caught live, and not what the old captures tell of", function()
    local codex, where = ns.Codex.new(), { map = 1429, ts = 1766600000, who = 1001 }
    for _ = 1, 3 do ns.Codex.count(codex, SKULL, where, true) end
    ns.Codex.count(codex, 6292, where, true)
    ns.Codex.count(codex, 6294, where, false)
    for name, empty in pairs(Collections.newState()) do codex[name] = empty end
    T.eq(Collections.fill(codex, codex.live), 2)
    T.deepEq({ codex.finds, codex.coins, codex.trophies }, { { [SKULL] = 3 }, {}, { [6292] = 1 } })
    T.deepEq(Collections.pieces(codex), { 190400 })
    T.deepEq(ns.Codex.repair(codex), {})
    T.deepEq(codex.finds, { [SKULL] = 3 }, "the Codex's own repair leaves them alone")
    T.deepEq(Collections.repair(codex), {})
  end)
end)

T.describe("The mending of the collections", function()
  local function sound()
    return { finds = { [SKULL] = 2, [990001] = 1 }, coins = { [COINS[1]] = 7 },
      trophies = { [6292] = 1, ["lunker:6291"] = 1, ["show:relic"] = 2 }, species = { later = true } }
  end

  T.it("finds nothing wrong in sound ones, nor in those of a new account, and leaves the rest of the codex alone", function()
    local state = sound()
    T.deepEq(Collections.repair(state), {})
    T.deepEq(state, sound())
    T.deepEq(Collections.repair(Collections.newState()), {})
  end)

  T.it("gives a lost collection back empty", function()
    local state = { coins = 5, trophies = sound().trophies }
    T.deepEq(Collections.repair(state), { "codex.finds was damaged: now empty", "codex.coins was damaged: now empty" })
    T.deepEq(state, { finds = {}, coins = {}, trophies = sound().trophies })
    T.deepEq(Collections.repair(state), {}, "a second time")
  end)

  -- An entry with a damaged count was still found, so it stays and counts as found once. What is no item or plaque goes, or it
  -- would count towards a pile or the bonus.
  T.it("keeps an entry whose count is damaged, and drops what is no entry", function()
    local state = sound()
    state.finds[SKULL], state.finds.skull, state.finds[3820] = 0 / 0, 1, 0
    state.coins[COINS[1]], state.coins[1.5], state.coins[true] = 2 ^ 53, 1, 1
    state.trophies[6292], state.trophies["show:relic"], state.trophies[0], state.trophies[""] = "x", -1, 1, 1
    T.deepEq(Collections.repair(state), {
      "codex.finds.3820 was damaged: now 1", "codex.finds." .. SKULL .. " was damaged: now 1", "codex.finds.skull was damaged: dropped",
      "codex.coins.1.5 was damaged: dropped", "codex.coins." .. COINS[1] .. " was damaged: now 1", "codex.coins.true was damaged: dropped",
      "codex.trophies. was damaged: dropped", "codex.trophies.0 was damaged: dropped", "codex.trophies.6292 was damaged: now 1",
      "codex.trophies.show:relic was damaged: now 1" })
    local want = sound()
    want.finds[SKULL], want.finds[3820], want.coins[COINS[1]], want.trophies["show:relic"] = 1, 1, 1, 1
    T.deepEq(state, want)
    T.deepEq(Collections.repair(state), {}, "a second time")
  end)
end)

T.describe("The record weights (gdd.md:476)", function()
  local function fish(item, w, stage) return { item = item, w = w, stage = stage or 3, at = "brook" } end

  -- "Each species' heaviest resident as a "rolled" record".
  T.it("are the heaviest grown resident of each species, wherever it lives, marked as rolled", function()
    local reserved = fish(6291, 151)
    reserved.at = "reserve"
    local residents = { [1] = fish(6291, 90), [2] = reserved, [4] = fish(6291, 120), [7] = fish(6303, 300), [9] = fish(13755, 800),
      [12] = fish(6303, 390, 2) }
    T.deepEq(Collections.records(residents), { [6291] = { id = 2, w = 151, rolled = true }, [6303] = { id = 7, w = 300, rolled = true },
      [13755] = { id = 9, w = 800, rolled = true } })
    T.deepEq(Collections.records({}), {})
  end)

  T.it("go to the older of two fish of one weight, in any order of the save", function()
    for _, ids in ipairs({ { 3, 5, 40 }, { 40, 5, 3 }, { 5, 3, 40 } }) do
      local residents = {}
      for _, id in ipairs(ids) do residents[id] = fish(6291, 100) end
      T.eq(Collections.records(residents)[6291].id, 3)
    end
  end)
end)
