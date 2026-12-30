-- Sim/Game.lua, first half: one confirmed catch becomes one complete, saved result, and the view the windows read.
-- Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01. Shapes: docs/design/living-barrel.md sections 1 to 3
-- and 7. Expected values are written out from docs/design/gdd.md (K10 to K12, K28, K43, K44), docs/design/keepers-path.md
-- (K102, K106) and the worked example of docs/design/milestone-readiness.md:39-48.
-- Evidence tier: stub-verified. Pure Lua, no client.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Game = ns.Game
local copy = ns.Util.deepCopy

local function keeper(level, xp, total)
  return { level = level, xp = xp, total = total, talents = {}, respecFeeAt = 0, offers = {}, bank = 0,
    bankWeek = { week = 0, quests = 0, kills = 0, encounters = {} }, once = { zones = {}, standings = {} },
    skills = {}, free = { respec = 0, stall = {} } }
end

local RUNT, SOUND, HEFTY, PRIZE, LUNKER = 1, 3, 4, 5, 7
-- Maps: Elwynn Forest 1429 asks for 6291 alone (Data/Pages.lua). 1427 has no page.
local ELWYNN, NO_PAGE = 1429, 1427
assert(not ns.Pages.of(NO_PAGE), "it has a page now: take another map")
local SMALLFISH, MACKEREL = 6291, 6303

-- A catch as ns.Living hands it over: Raw Brilliant Smallfish in Elwynn Forest, unless `over` says otherwise.
local function event(over)
  local ev = { itemID = SMALLFISH, qty = 1, kind = "fish", name = "Raw Brilliant Smallfish", icon = 133894, quality = 1,
    map = ELWYNN, ts = 1766600002, character = "First-Last", who = 1004 }
  for k, v in pairs(over or {}) do ev[k] = v end
  return ev
end

local function newGame()
  local db = Game.newState()
  return Game.new(db), db
end

-- A Common fish as ns.CatchRoll gives it, with these fields changed. The traits are a real roll's.
local function rolled(over)
  local roll = { item = SMALLFISH, caught = SMALLFISH, bloated = false, unknown = false, home = true, grade = SOUND, w = 50,
    traits = "Bn9GBCABABACAABBDEAAAABBABAA7q", hardy = false, temperament = "Flighty", lunker = false, q = 1, score = 2,
    parts = { { "Sound", 2 } } }
  for k, v in pairs(over or {}) do roll[k] = v end
  return roll
end

-- The same traits with these two copies of the sheen and of the mark.
local function traitsWith(sheen, mark)
  local genome = ns.Genetics.deserialize(ns.Genes.defs, rolled().traits)
  genome.sheen, genome.mark = sheen, mark
  return ns.Genetics.serialize(ns.Genes.defs, genome)
end

-- One catch whose roll is written out.
local function catch(game, roll, over)
  local real = ns.CatchRoll.roll
  ns.CatchRoll.roll = function() return copy(rolled(roll)) end
  local ok, results = pcall(game.Catch, game, event(over))
  ns.CatchRoll.roll = real
  if not ok then error(results, 0) end
  return results[1]
end

-- A game whose Rain Barrel holds four of the same Sound fish, away from any page. The next catch is number `n`.
local function fullBarrel(n)
  local game, db = newGame()
  for _ = 1, 4 do catch(game, nil, { map = NO_PAGE }) end
  db.counts.live = (n or 5) - 1
  return game, db
end

T.describe("The Wayfarer bank (K104)", function()
  T.it("matches only catch, grade and restock on a first Lunker with two stars", function()
    for bank, draw in pairs({ [0] = 0, [2] = 2, [500] = 7 }) do
      local game, db = fullBarrel(20)
      db.aquarium.reserve.slots, db.keeper.bank = 0, bank
      local before = db.keeper.total
      local out = catch(game, { item = MACKEREL, grade = LUNKER, lunker = true }, { map = 1411 })
      -- 7 eligible, plus 100 for a Lunker, 40 for a new species, 120 for stars and 10 for the first evening.
      T.deepEq({ out.banked, out.xp, db.keeper.total - before, game:View().keeper.bank },
        { draw, 277 + draw, 277 + draw, bank - draw })
    end
  end)
end)

T.describe("The two-catch example (milestone-readiness.md:39-48)", function()
  -- These facts give a Sound and then a Hefty fish, neither of them Hardy or with a sheen.
  T.it("pays 93 XP and 103 Glimmer for the first fish, and 94 and 88 more for the second", function()
    local game, db = newGame()
    local first = game:Catch(event())
    T.eq(#first, 1)
    T.deepEq(first[1], { kind = "fish", n = 1, item = SMALLFISH, caught = SMALLFISH, name = "Raw Brilliant Smallfish",
      bloated = false, unknown = false, home = true, map = ELWYNN, ts = 1766600002, grade = SOUND, w = 43, q = 1, score = 2,
      parts = { { "Sound", 2 } }, lunker = false, action = "display", reason = "species", id = 1,
      firsts = { species = true, grade = true, sheen = false }, firstLive = true, paidSpecies = true, page = { id = "elwynn", from = 0, to = 1 },
      glimmer = 103, xp = 93, banked = 0,
      levels = { { level = 2, purse = 20, reward = "naming your residents" } } })
    T.deepEq(db.keeper, keeper(2, 28, 93))
    T.eq(db.wallet.glimmer, 103)

    local second = game:Catch(event({ ts = 1766600022 }))[1]
    T.deepEq(second, { kind = "fish", n = 2, item = SMALLFISH, caught = SMALLFISH, name = "Raw Brilliant Smallfish",
      bloated = false, unknown = false, home = true, map = ELWYNN, ts = 1766600022, grade = HEFTY, w = 158, q = 1, score = 3,
      parts = { { "Hefty", 3 } }, lunker = false, action = "display", reason = "grade", id = 2,
      firsts = { species = false, grade = true, sheen = false }, firstLive = false, paidSpecies = false, page = { id = "elwynn", from = 1, to = 2 },
      glimmer = 88, xp = 94, banked = 0,
      levels = { { level = 3, purse = 30, reward = "companion slot 1 and the turtle steward" } } })
    T.deepEq(db.keeper, keeper(3, 30, 187))
    T.eq(db.wallet.glimmer, 191)
    T.eq(db.counts.live, 2)
  end)
end)

T.describe("What a fish pays", function()
  -- K11, docs/design/gdd.md:190: 3 a fish; 1, 2 and 3 more from catch 400, 1,600 and 4,800; 5 more on each of the first ten.
  T.it("is 3 Glimmer, more for the first ten and from catch 400, 1,600 and 4,800", function()
    for n, glimmer in pairs({ [10] = 8, [11] = 3, [399] = 3, [400] = 4, [1599] = 4, [1600] = 5, [4799] = 5, [4800] = 6 }) do
      local game, db = newGame()
      catch(game, nil, { map = NO_PAGE })
      db.counts.live = n - 1
      local result = catch(game, nil, { map = NO_PAGE })
      T.eq(result.n, n)
      T.eq(result.action, "display")
      local purses = 0
      for _, level in ipairs(result.levels) do purses = purses + level.purse end
      T.eq(result.glimmer - purses, glimmer, "catch " .. n)
    end
  end)

  -- K28, docs/design/gdd.md:207: 3, and 1 for each grade above Sound. K102: 100 more for a Lunker, which counts as Colossal.
  T.it("is 3 XP plus the first 20 bonus, and more above Sound", function()
    for grade, xp in ipairs({ 3, 3, 3, 4, 5, 6, 106 }) do
      local game = newGame()
      catch(game, nil, { map = NO_PAGE })
      T.eq(catch(game, { grade = grade, lunker = grade == LUNKER }, { map = NO_PAGE }).xp, xp + 10, "grade " .. grade)
    end
  end)

  -- K11 and K28: "restocking pays +1 Glimmer and +1 XP". milestone-readiness.md:29: never evict a resident.
  T.it("is 1 Glimmer and 1 XP more for an ordinary repeat that finds the barrel full, and no fish makes way", function()
    local game, db = fullBarrel(11)
    local before = copy(db.aquarium)
    local result = catch(game, nil, { map = NO_PAGE })
    T.eq(result.action, "restock")
    T.eq(result.reason, "repeat")
    T.eq(result.id, nil)
    T.eq(result.glimmer, 4)
    T.eq(result.xp, 14)
    T.deepEq(db.aquarium, before)
  end)
end)

-- docs/design/owner-forks.md#decided-catch-types-2026-12-01. gdd.md:926: until R2 gives them a home they are logged.
T.describe("A catch that is no fish", function()
  T.it("pays 1 Glimmer and 3 XP, whatever its kind, and lives nowhere", function()
    for _, kind in ipairs(ns.Classify.KINDS) do
      if kind ~= "fish" then
        local game, db = newGame()
        db.counts.live = 10
        local result = game:Catch(event({ itemID = 990001, kind = kind, name = "A thing" }))[1]
        T.deepEq(result, { kind = kind, n = 11, item = 990001, caught = 990001, name = "A thing", bloated = false,
          unknown = true, home = false, map = ELWYNN, ts = 1766600002, lunker = false, action = "log",
          firsts = { species = false, grade = false, sheen = false }, firstLive = false, paidSpecies = false,
          glimmer = 1, xp = 3, banked = 0, levels = {} }, kind)
        T.eq(db.wallet.glimmer, 1)
        T.deepEq(db.keeper, keeper(1, 3, 3))
        T.eq(db.counts.live, 11)
        T.deepEq(db.aquarium, Game.newState().aquarium)
        T.deepEq(db.pity, {})
        T.deepEq(db.codex.species, {})
        T.deepEq(db.codex.pages, {})
      end
    end
  end)

  -- living-barrel.md section 7: R2's collections start from these numbers.
  T.it("is counted by its item and on its map, unless it has no item ID", function()
    local game, db = newGame()
    game:Catch(event({ itemID = 6455, kind = "junk", qty = 2 }))
    T.deepEq(db.codex.counts, { [6455] = 2 })
    T.deepEq(db.codex.live, { [6455] = 2 })
    T.eq(db.codex.maps[ELWYNN].live, 2)
    local money = event({ kind = "other" })
    money.itemID = nil
    T.eq(game:Catch(money)[1].action, "log")
    T.deepEq(db.codex.counts, { [6455] = 2 })
    T.eq(db.counts.live, 3)
  end)

  T.it("uses up one of the first ten catches", function()
    local game, db = newGame()
    db.counts.live = 9
    T.eq(game:Catch(event({ itemID = 6455, kind = "junk" }))[1].glimmer, 6)
    T.eq(game:Catch(event({ itemID = 6455, kind = "junk" }))[1].glimmer, 1)
    db.counts.live = 4999
    T.eq(game:Catch(event({ itemID = 6455, kind = "junk" }))[1].glimmer, 1, "the steps are for fish")
  end)
end)

T.describe("A stack", function()
  -- gdd.md:261: "rolls once per fish".
  T.it("of two is two rolls and two live catches, as if each fish had come alone", function()
    local stacked, a = newGame()
    local single, b = newGame()
    local results = stacked:Catch(event({ qty = 2 }))
    T.eq(#results, 2)
    T.eq(results[1].n .. " " .. results[2].n, "1 2")
    T.truthy(results[1].w ~= results[2].w, "two different fish")
    T.deepEq(results, { single:Catch(event())[1], single:Catch(event())[1] })
    T.deepEq(a, b)
  end)

  T.it("of anything but 1 to 100 whole units is one fish", function()
    for qty, units in pairs({ [1] = 1, [100] = 100, [101] = 1, [0] = 1, [-3] = 1, [2.5] = 1, ["2"] = 1, [math.huge] = 1 }) do
      local game, db = newGame()
      T.eq(#game:Catch(event({ itemID = 6455, kind = "junk", qty = qty })), units, tostring(qty))
      T.eq(db.counts.live, units)
    end
    local ev = event()
    ev.qty = nil
    T.eq(#newGame():Catch(ev), 1)
  end)
end)

T.describe("Where a fish goes", function()
  T.it("is the tank, fed for its first 20 played minutes, with everything it was rolled with", function()
    local game, db = newGame()
    db.clock.played = 5000
    game:Catch(event({ slot = 2 }))
    -- The roll of the same facts, straight from ns.CatchRoll.
    local roll = ns.CatchRoll.roll({ character = "First-Last", item = SMALLFISH, time = 1766600002, n = 1, slot = 2, map = ELWYNN })
    T.deepEq(db.aquarium.residents, { { item = SMALLFISH, at = "brook", grade = roll.grade, w = roll.w, q = roll.q,
      traits = roll.traits, stage = 3, careSec = 0, fedUntil = 6200, makeUntil = 0, acc = 0, flags = 0,
      origin = { map = ELWYNN, ts = 1766600002, n = 1, who = 1004, slot = 2 } } })
  end)

  T.it("is the Reserve for one worth keeping when the tank is full", function()
    local game, db = fullBarrel()
    local reasons = {}
    for i, roll in ipairs({ { grade = PRIZE }, { sheen = "Opaline" }, { q = 3 }, { grade = LUNKER, q = 1 },
      { grade = LUNKER, q = 1, lunker = true } }) do
      local result = catch(game, roll, { map = NO_PAGE })
      T.eq(result.id, 4 + i)
      T.eq(result.action, "reserve")
      T.eq(db.aquarium.residents[4 + i].at, "reserve")
      reasons[i] = result.reason
    end
    T.eq(table.concat(reasons, " "), "grade sheen rare grade lunker")
    T.eq(db.aquarium.residents[5].fedUntil, 0, "it eats when it comes into the tank")
  end)

  -- docs/design/owner-forks.md#decided-small-answers-2026-12-25. KeepRule.whenFull decides.
  T.it("is the water again when both are full, and every reward is still paid", function()
    local game, db = fullBarrel(20)
    db.aquarium.reserve.slots = 0
    local before = copy(db.aquarium)
    local result = catch(game, { item = MACKEREL, grade = LUNKER, q = 5, lunker = true, sheen = "Ghost", forced = { sheen = true } },
      { map = 1411 }) -- Durotar's own fish
    T.eq(result.action, "restock")
    T.eq(result.reason, "full")
    T.eq(result.wanted, "species")
    T.eq(result.id, nil)
    T.eq(result.lunker, true)
    T.eq(result.sheen, "Ghost")
    T.deepEq(result.forced, { sheen = true })
    T.deepEq(result.page, { id = "durotar", from = 0, to = 2 })
    T.eq(result.xp, 3 + 3 + 100 + 1 + 40 + 40 + 80 + 10)
    local purses = 0
    for _, level in ipairs(result.levels) do purses = purses + level.purse end
    T.eq(result.glimmer, 3 + 1 + 50 + 25 + 50 + purses)
    T.deepEq(db.aquarium, before)
  end)

  -- living-barrel.md section 6: the player's first live fish of a species is kept, though its seeds were there before.
  T.it("is a place of its own for the first live catch of a species that was only seeded", function()
    for item, pays in pairs({ [MACKEREL] = true, [13755] = false }) do -- 13755: seasonal, so its species never pays
      local game, db = fullBarrel(20)
      ns.Codex.record(db.codex, { item = item, grade = SOUND, w = 50, q = 1 }, { map = NO_PAGE, ts = 0 }, false)
      local first = catch(game, { item = item }, { map = NO_PAGE })
      T.eq(first.action .. " " .. first.reason, "reserve species")
      T.deepEq(first.firsts, { species = false, grade = false, sheen = false }, "the Codex knew it")
      T.eq(first.paidSpecies, pays)
      T.eq(catch(game, { item = item }, { map = NO_PAGE }).action, "restock", "the second is a repeat")
    end
  end)

  T.it("follows the player's choice to keep every fish", function()
    local game, db = fullBarrel()
    db.settings = { keep = { mode = "all" } }
    local result = catch(game, nil, { map = NO_PAGE })
    T.eq(result.action .. " " .. result.reason, "reserve all")
    db.settings.keep = nil
    T.eq(catch(game, nil, { map = NO_PAGE }).action, "restock", "no choice yet: the rule")
  end)

  -- gdd.md:271, and living-barrel.md section 7: the caught ID follows from the species and the flag.
  T.it("is with its parent species for a Bloated fish", function()
    local game, db = newGame()
    game:Catch(event())
    local result = game:Catch(event({ itemID = 6643, name = "Bloated Brilliant Smallfish" }))[1]
    T.eq(result.item, SMALLFISH)
    T.eq(result.caught, 6643, "the item in the bags, for its icon")
    T.eq(result.name, "Bloated Brilliant Smallfish")
    T.eq(result.bloated, true)
    T.eq(db.codex.species[SMALLFISH].live, 2)
    T.eq(db.aquarium.residents[2].item, SMALLFISH)
    T.eq(ns.Resident.has(db.aquarium.residents[2], "bloated"), true)
    T.eq(ns.Production.kinship(db.kinship, SMALLFISH, 0), 0.06, "both raise Kinship")
    T.eq(select(2, ns.Production.kinship(db.kinship, SMALLFISH, 0)), 0.10, "and that of its species")
  end)

  T.it("keeps the client's item quality for a fish the catalogue lacks", function()
    for quality, kept in pairs({ [3] = 3, [0] = 0, [7] = 7, [8] = false, [1.5] = false, ["<secret>"] = false }) do
      local game, db = newGame()
      game:Catch(event({ itemID = 990001, quality = quality }))
      T.eq(db.aquarium.residents[1].iq or false, kept, tostring(quality))
    end
    local game, db = newGame()
    game:Catch(event())
    T.eq(db.aquarium.residents[1].iq, nil, "the catalogue has this one")
  end)
end)

T.describe("A catch also", function()
  -- K10 and K46: Kinship and "while fishing" both begin with a catch.
  T.it("counts as fishing, now, and for Kinship", function()
    local game, db = newGame()
    db.clock.played = 700
    game:Catch(event())
    game:Catch(event({ itemID = 6455, kind = "junk" }))
    T.eq(db.clock.fishedAt, 700)
    T.deepEq(db.kinship, { { at = 700, item = SMALLFISH }, { at = 700, item = 0 } })
    db.clock.played = 700 + 1800
    game:Catch(event())
    T.deepEq(db.kinship, { { at = 2500, item = SMALLFISH } }, "the old ones no longer count")
  end)

  -- K44, docs/design/gdd.md:223, :283.
  T.it("leaves its row in the logs", function()
    local game, db = fullBarrel(11)
    local logs = db.logs
    T.eq(logs.catchLog[1], "1;1766600002;fish;6291;3;50;1;display;1427")
    T.deepEq(logs.restock, {})
    catch(game, { caught = 6643, bloated = true, q = 2 }, { itemID = 6643, map = NO_PAGE })
    game:Catch(event({ itemID = 6455, kind = "junk" }))
    T.eq(logs.catchLog[5], "11;1766600002;fish;6643;3;50;2;restock;1427", "the item as it was caught")
    T.eq(logs.catchLog[6], "12;1766600002;junk;6455;;;;log;1429")
    T.eq(#logs.catchLog, 6)
    T.deepEq(logs.restock, { "11;1766600002;6643;3;50;2;1427" })
    T.deepEq(logs.unknownIDs, {})
  end)

  T.it("notes an item that the addon does not know, with its place and time", function()
    local game, db = newGame()
    local fish = game:Catch(event({ itemID = 990001, name = "Odd; Fish" }))[1]
    T.eq(fish.unknown, true)
    T.eq(game:Catch(event({ itemID = 990002, kind = "other", name = "Odd Thing" }))[1].unknown, true)
    T.eq(game:Catch(event())[1].unknown, false)
    T.eq(game:Catch(event({ itemID = 6455 }))[1].unknown, true, "in the catalogue, but Data/Species.lua has no such fish")
    T.deepEq(db.logs.unknownIDs, { "990001;Odd  Fish;1429;1766600002", "990002;Odd Thing;1429;1766600002",
      "6455;Raw Brilliant Smallfish;1429;1766600002" })
  end)

  -- Data/Pages.lua: Mackerel live in Durotar, not in Elwynn Forest.
  T.it("says whether the fish was at home", function()
    T.eq(newGame():Catch(event({ itemID = MACKEREL, map = 1411 }))[1].home, true)
    T.eq(newGame():Catch(event({ itemID = MACKEREL }))[1].home, false)
  end)

  -- living-barrel.md section 7: 0 is an unknown map, time or character.
  T.it("does without what the client did not give", function()
    local game, db = newGame()
    local result = game:Catch({ itemID = SMALLFISH, kind = "fish" })[1]
    T.eq(result.map, 0)
    T.eq(result.ts, 0)
    T.deepEq(db.aquarium.residents[1].origin, { map = 0, ts = 0, n = 1, who = 0 })
    T.eq(db.logs.catchLog[1]:match("^1;0;fish;6291;.*;display;0$"), db.logs.catchLog[1])
    T.eq(game:Catch(event({ itemID = 0 }))[1].kind, "other", "a fish without an item ID cannot be rolled")
    T.eq(#db.aquarium.residents, 1)
  end)
end)

-- Catches of every sort in one evening: real rolls of four species and two finds, on three maps, in stacks of one to three.
local function evening(game, catches)
  local rng = ns.Motion.newRng(7)
  local items = { SMALLFISH, SMALLFISH, SMALLFISH, MACKEREL, 6643, 13755, 6455, 990001 }
  local maps = { ELWYNN, 1411, NO_PAGE }
  for i = 1, catches do
    local item = items[math.floor(rng() * #items) + 1]
    game:Catch(event({ itemID = item, kind = item == 6455 and "junk" or "fish", qty = math.floor(rng() * 3) + 1,
      map = maps[math.floor(rng() * 3) + 1], ts = 1766600000 + 20 * i }))
  end
end

T.describe("The save", function()
  T.it("is the same after the same catches", function()
    local one, a = newGame()
    local two, b = newGame()
    evening(one, 25)
    evening(two, 25)
    T.eq(a.counts.live > 25, true)
    T.deepEq(a, b)
  end)

  -- gdd.md:732: whole numbers, texts, booleans and tables. living-barrel.md section 7: a name stays out of the save.
  T.it("holds whole numbers, no character's name, and nothing that a repair would touch", function()
    local game, db = newGame()
    evening(game, 40)
    T.eq(#ns.Aquarium.ids(db.aquarium, "brook"), 4)
    local function look(value, path)
      if type(value) == "table" then
        for k, v in pairs(value) do
          look(k, path)
          look(v, path .. "." .. tostring(k))
        end
      elseif type(value) == "number" then
        T.eq(value, math.floor(value), path)
      elseif type(value) == "string" then
        T.falsy(value:find("First") or value:find("Last"), path)
      else
        T.eq(type(value), "boolean", path)
      end
    end
    look(db, "db")
    local before = copy(db)
    T.deepEq(Game.repair(db), {})
    T.deepEq(db, before)
  end)

  -- What the game changes is the save itself: whoever holds a part of it sees the catch.
  T.it("is changed where it stands", function()
    local game, db = newGame()
    game:Catch(event())
    local wallet, first, record = db.wallet, db.aquarium.residents[1], db.codex.species[SMALLFISH]
    game:Catch(event())
    T.eq(db.wallet, wallet)
    T.eq(db.aquarium.residents[1], first)
    T.eq(db.codex.species[SMALLFISH], record)
    T.eq(record.live, 2)
    db.clock.played = 1000
    game:Catch(event())
    local recent = db.kinship[3]
    db.clock.played = 1800
    game:Catch(event({ itemID = 6455, kind = "junk" }))
    T.eq(db.kinship[1], recent, "the two before it are gone")
    T.deepEq(db.kinship, { { at = 1000, item = SMALLFISH }, { at = 1800, item = 0 } })
  end)

  -- "Commit first, animate second" (docs/design/ui-style.md:427) needs a catch that is saved whole or not at all.
  T.it("stays as it was when any step of a catch fails, and the next catch goes on from there", function()
    local steps = { { "CatchRoll", "roll" }, { "Pity", "trial" }, { "Codex", "record" }, { "KeepRule", "decide" },
      { "Aquarium", "add" }, { "Care", "arrive" }, { "Codex", "reward" }, { "Keeper", "add" }, { "Production", "note" },
      { "Clock", "fished" }, { "Log", "add" } }
    -- Each fails for the second fish of a stack: three or four trials a fish, and a row in catchLog and in unknownIDs.
    local failing = { Pity = 5, Log = 4 }
    local ev = event({ itemID = 990001, qty = 2, ts = 1766600100 })
    local other = newGame()
    other:Catch(event())
    local wanted = other:Catch(ev)
    for _, step in ipairs(steps) do
      local module, name = ns[step[1]], step[2]
      local real, calls = module[name], 0
      local game, db = newGame()
      game:Catch(event())
      local before = copy(db)
      module[name] = function(...) -- raises after its work, and after that of all the steps before it
        calls = calls + 1
        local a, b, c = real(...)
        if calls == (failing[step[1]] or 2) then error("broken " .. name, 0) end
        return a, b, c
      end
      local ok, err = pcall(game.Catch, game, ev)
      module[name] = real
      T.eq(ok, false, name)
      T.eq(err, "broken " .. name)
      T.deepEq(db, before, name)
      T.deepEq(game:Catch(ev), wanted, name)
    end
  end)
end)

-- living-barrel.md section 1, a new account.
local NEW = {
  seed = 0,
  clock = { played = 0, serverDay = 0, serverWeek = 0, dayOffset = 0, lastLogout = 0, fastSec = 0 },
  wallet = { glimmer = 0 },
  keeper = keeper(1, 0, 0),
  counts = { live = 0, feedHour = 0, feedXP = 0 },
  pity = {},
  rested = { centiHours = 400, sec = 0 },
  kinship = {},
  aquarium = { nextId = 1, chambers = { brook = { level = 1, floor = 0, part = 0 } }, residents = {}, reserve = { slots = 10 },
    released = {}, damaged = {}, decor = {}, companions = { owned = {}, slotted = {}, clock = { croaker = 0, seer = 0 } } },
  codex = { species = {}, pages = {}, counts = {}, live = {}, maps = {}, finds = {}, coins = {}, trophies = {} },
  orders = { weekly = { week = 0, list = {} }, daily = { day = 0, list = {} } },
  food = { active = {}, stock = 0, week = 0, cooked = 0, dishes = 0 },
  stall = { day = 0, rows = {}, bought = {} },
  feats = { v = 1, earned = {}, crit = {}, milestones = {}, seen = { feats = {}, milestone = 0 }, track = {}, featured = {} },
  logs = { restock = {}, catchLog = {}, unknownIDs = {}, clock = {}, pedigree = {}, dropped = {} },
}

-- A save after an evening: 40 catches and more, 40,000 played seconds.
local played
do
  local game, db = newGame()
  db.seed, db.clock.played = 77, 40000
  evening(game, 40)
  played = function() return copy(db) end
end

T.describe("A new save", function()
  T.it("has the contract's shape, and tables of its own each time", function()
    T.deepEq(Game.newState(), NEW)
    Game.newState().codex.species[1] = true
    T.deepEq(Game.newState(), NEW)
    T.deepEq(Game.repair(Game.newState()), {})
  end)
end)

T.describe("A damaged save", function()
  -- living-barrel.md section 7: "A lost table comes back empty, but `rested` with 0 hours, since the four starting hours are
  -- given once, and `counts.live` at the newest catch in the log." The rest of the save stays as it is.
  T.it("gets an empty table for each one it lost, and keeps the rest", function()
    local whole = played()
    local wanted = { rested = { centiHours = 0, sec = 0 }, counts = { live = whole.counts.live, feedHour = 0, feedXP = 0 } }
    for name, empty in pairs(NEW) do
      if type(empty) == "table" then
        for _, found in ipairs({ false, 5, "text" }) do
          local db = copy(whole)
          db[name] = found or nil
          local notes = Game.repair(db)
          T.eq(notes[1], name .. " was damaged: now a new one")
          T.deepEq(db[name], wanted[name] or empty, name)
          if name ~= "counts" and name ~= "clock" then T.eq(#notes, 1, table.concat(notes, "|")) end
          for other in pairs(NEW) do
            if other ~= name and not (name == "clock" and (other == "kinship" or other == "aquarium")) then
              T.deepEq(db[other], whole[other], other .. " without " .. name)
            end
          end
          T.deepEq(Game.repair(db), {}, "once is enough")
        end
      end
    end
  end)

  -- The same section: "none rebuilds what is gone from a schema 5 save, be it a table, a record or a mark".
  T.it("stays without a record that is gone, whatever its log and its fish still tell", function()
    local game, db = newGame()
    for _ = 1, 2 do catch(game) end
    db.codex.species[SMALLFISH], db.codex.pages.elwynn = nil, nil
    db.pity["prize:6291"], db.aquarium.residents[2] = nil, nil
    local before = copy(db)
    T.deepEq(Game.repair(db), {})
    T.deepEq(db, before)
    local again = catch(game)
    T.eq(again.firsts.species, true)
    T.eq(again.paidSpecies, true)
    T.deepEq(again.page, { id = "elwynn", from = 0, to = 1 })
  end)

  -- Each value of a small save, one at a time, is lost or replaced by what no save may hold.
  T.it("takes the next catch, shows its view and needs no second repair, whichever one value was damaged", function()
    local game, whole = newGame()
    for _, roll in ipairs({ { sheen = "Ghost" }, { bloated = true }, {} }) do catch(game, roll, { itemID = 990001 }) end
    game:Catch(event({ itemID = 6455, kind = "junk" }))
    ns.Aquarium.release(whole.aquarium, 1, 1766600002)
    whole.aquarium.residents[2].at = "reserve"
    local paths = {}
    local function walk(t, path)
      for key, value in pairs(t) do
        local own = copy(path)
        own[#own + 1] = key
        paths[#paths + 1] = own
        if type(value) == "table" then walk(value, own) end
      end
    end
    walk(whole, {})
    T.truthy(#paths > 150, #paths .. " values")
    local before = copy(whole)
    T.deepEq(Game.repair(whole), {})
    T.deepEq(whole, before)
    for i, path in ipairs(paths) do
      local odd = ({ -1, 0.5, "x", {}, false })[i % 5 + 1] -- false: gone
      local db, name = copy(whole), table.concat(path, ".") .. " = " .. tostring(odd)
      local t = db
      for j = 1, #path - 1 do t = t[path[j]] end
      t[path[#path]] = odd or nil
      Game.repair(db)
      T.deepEq(Game.repair(db), {}, name)
      T.truthy(db.wallet.glimmer <= whole.wallet.glimmer and db.keeper.level <= whole.keeper.level
        and db.rested.centiHours <= whole.rested.centiHours, name .. " grants nothing")
      local one = Game.new(db)
      T.eq(one:Catch(event())[1].action, "display", name)
      one:View(1766600500)
      T.deepEq(Game.repair(db), {}, name .. ", after a catch")
    end
  end)

  T.it("keeps the largest number that a save may hold", function()
    local db = played()
    db.wallet.glimmer = 2 ^ 53 - 1
    T.deepEq(Game.repair(db), {})
  end)

  T.it("gets 0 for a wallet that cannot be, and no rested hours for unreadable ones", function()
    for _, bad in ipairs({ -1, 0.5, 2 ^ 53, 0 / 0, "12", false }) do
      local db = played()
      db.wallet.glimmer, db.rested.centiHours = bad, bad
      T.deepEq(Game.repair(db), { "rested.centiHours was damaged: now 0", "wallet.glimmer was damaged: now 0" })
      T.eq(db.wallet.glimmer, 0)
      T.eq(db.rested.centiHours, 0)
    end
  end)

  -- K28, docs/design/gdd.md:207: feeding pays at most 10 XP a played hour. Nobody knows what this one has paid already.
  T.it("pays no more for feeding in this hour when either feeding number is damaged, and pays again in the next", function()
    local function feed(save, now)
      local db = copy(save)
      local r = db.aquarium.residents[1]
      r.fedUntil = 0
      return ns.Care.feedAll({ { r = r } }, now, db.counts)
    end
    local hour, xp = "counts.feedHour was damaged: now 12", "counts.feedXP was damaged: now 10"
    local cases = { -- the hour of the last meal that paid, what that hour had paid, the numbers that are damaged, and the notes
      { 12, 10, { "feedHour" }, { hour } }, { 12, 2, { "feedHour" }, { hour, xp } }, { 12, 2, { "feedXP" }, { xp } },
      { 11, 2, { "feedXP" }, { hour, xp } }, { 12, 2, { "feedHour", "feedXP" }, { hour, xp } },
      { 13, 2, {}, { hour, xp } }, { 12, 11, {}, { xp } }, { 11, 11, {}, { hour, xp } }, -- an hour to come, and more than any pays
    }
    for _, now in ipairs({ 43200, 46799 }) do -- the first and the last second of hour 12
      for i, case in ipairs(cases) do
        for _, bad in ipairs({ -1, 0.5, 2 ^ 53, 0 / 0, "12", false }) do -- false: gone
          local db, name = played(), "case " .. i .. " with " .. tostring(bad)
          db.clock.played, db.counts.feedHour, db.counts.feedXP = now, case[1], case[2]
          for _, field in ipairs(case[3]) do db.counts[field] = bad or nil end
          T.deepEq(Game.repair(db), case[4], name)
          T.deepEq(feed(db, now), { fed = 1, xp = 0 }, name)
          T.deepEq(feed(db, 46800), { fed = 1, xp = 1 }, name)
        end
      end
    end
    local whole = played()
    whole.clock.played, whole.counts.feedHour, whole.counts.feedXP = 43200, 11, 10
    T.deepEq(Game.repair(whole), {}, "the hour before is full, and this one has paid nothing yet")
  end)

  -- living-barrel.md section 7: from 1 to 4294967295, or 0, which Living.Start replaces.
  T.it("loses a seed that cannot be one, and keeps any other", function()
    for _, seed in ipairs({ 1, 4294967295 }) do
      local db = played()
      db.seed = seed
      T.deepEq(Game.repair(db), {})
      T.eq(db.seed, seed)
    end
    for _, bad in ipairs({ 4294967296, -1, 1.5, "7", {} }) do
      local db = played()
      db.seed = bad
      T.deepEq(Game.repair(db), { "seed was damaged: now 0" })
      T.eq(db.seed, 0)
    end
  end)

  -- Or the first ten catches would pay their five Glimmer a second time.
  T.it("never counts fewer catches than its log knows", function()
    local db = played()
    local live = db.counts.live
    T.truthy(live > 40)
    db.counts.live = -1
    T.deepEq(Game.repair(db), { "counts.live was damaged: now " .. live })
    T.eq(db.counts.live, live)
    db.counts = nil
    Game.repair(db)
    T.deepEq(db.counts, { live = live, feedHour = 0, feedXP = 0 })
    db.counts.live = 0
    T.deepEq(Game.repair(db), { "counts.live was damaged: now " .. live }, "0 is a number, but not this account's")
    db.counts.live = live + 1
    T.deepEq(Game.repair(db), {}, "the log can have lost its newest row")
    db.counts.live, db.logs.catchLog = nil, { "x;1", "-4;1", "4800.5;1", "99999999999999999999;1", "3;1", "2;1", ";", "9" }
    Game.repair(db)
    T.eq(db.counts.live, 3, "the highest number that can be one")
  end)

  -- ns.Clock.repair puts a lost `played` lower than it was. What was timed by the old clock must not count for longer.
  T.it("gives neither Kinship nor meals for a clock that was lost", function()
    local db = played()
    db.clock.played = nil -- the last catch still tells a second, but not how long ago that was
    Game.repair(db)
    T.deepEq(db.kinship, {})
    T.eq(db.aquarium.residents[1].fedUntil, 0)
    db = played()
    local aq = db.aquarium
    aq.residents[2].makeUntil = 41000
    aq.released = { { id = 900, at = 1, r = copy(aq.residents[1]) }, { id = 901, at = 1, r = copy(aq.residents[5]) } }
    aq.nextId = 902
    aq.released[2].r.fedUntil = 1200
    aq.residents[3].fedUntil, aq.residents[5].fedUntil = 0, 1200 -- 5 is in the Reserve, where nobody eats
    db.clock.played, db.clock.fishedAt = "lost", nil
    local notes = Game.repair(db)
    T.deepEq(db.kinship, {})
    T.eq(aq.residents[1].fedUntil, 0)
    T.eq(aq.residents[2].fedUntil + aq.residents[2].makeUntil, 0)
    T.eq(aq.released[1].r.fedUntil, 0)
    T.eq(aq.residents[5].fedUntil + aq.released[2].r.fedUntil, 2400)
    T.eq(notes[#notes - 3], "aquarium.residents.1.fedUntil was damaged: now 0", "and no note for the third, which had none")
    T.eq(notes[#notes], "aquarium.released.900.fedUntil was damaged: now 0")
    T.deepEq(Game.repair(db), {})
  end)

  -- K1, K52 and talents: the longest meal lasts 232 minutes and 30 seconds.
  T.it("keeps a meal as long as the longest one, and no longer", function()
    local db = played()
    local r = db.aquarium.residents[1]
    r.fedUntil = 40000 + 13950
    T.deepEq(Game.repair(db), {})
    r.fedUntil = 40000 + 13951
    T.deepEq(Game.repair(db), { "aquarium.residents.1.fedUntil was damaged: now 0" })
    T.eq(r.fedUntil, 0)
  end)

  -- ns.Rolls.pity.trial raises for such a counter, and the catch would be lost.
  T.it("takes catches again with any counter in its pity table", function()
    for _, bad in ipairs({ -1, 0.5, "text", {} }) do
      local game, db = newGame()
      for _, id in ipairs({ "prize:6291", "sheen", "lunker", "legendary", "firstSheen" }) do db.pity[id] = bad end
      Game.repair(db)
      T.eq(game:Catch(event())[1].n, 1)
      T.eq(db.pity.lunker, 8)
    end
  end)

  T.it("sets a broken fish aside, and mends the clock, the Keeper, the Codex and the logs", function()
    local db = played()
    db.aquarium.residents[1].grade = 9
    db.clock.lastLogout, db.keeper.xp, db.codex.pages.elwynn.stars, db.logs.dropped = -1, "x", 9, 3
    local whole, notes = played(), Game.repair(db)
    T.eq(#notes, 5, table.concat(notes, "|"))
    T.eq(db.aquarium.damaged[1].why, "bad grade")
    for _, name in ipairs({ "clock", "keeper", "codex", "logs" }) do T.deepEq(db[name], whole[name], name) end
  end)
end)

T.describe("The view", function()
  T.it("of a new account is an empty Rain Barrel", function()
    T.deepEq(newGame():View(1766600000), {
      chamber = { id = "brook", name = "Brookwater", frame = "Rain Barrel", level = 1, capacity = 4 },
      display = {}, reserve = { slots = 10, rows = {},
        offer = { slots = 20, step = 10, cost = 1400, keeper = 5, can = false, why = "keeper" } }, released = {}, glimmer = 0,
      floor = { glimmer = 0, landed = 0, cap = 0, full = false },
      keeper = { level = 1, xp = 0, need = 65, total = 0, capped = false, rank = "Apprentice",
        bank = 0, points = 0, waiting = {},
        next = { level = 2, reward = "naming your residents" } },
      rested = { centiHours = 400, max = 800, active = false }, fishing = false, hungry = 0,
      nextFrame = { level = 2, name = "Banded Cask", cost = 300, keeper = 1, capacity = 6, can = false, why = "glimmer" },
      live = 0, fast = false })
  end)

  T.it("tells all of a fish in the tank and in the Reserve", function()
    local game, db = fullBarrel()
    db.clock.played = 700
    db.clock.fishedAt = nil
    db.aquarium.residents[1].name = "Ondra"
    -- A Colossal Lunker of a real roll's traits: Ornery, Hardy, no sheen, no mark (tests/test_catchroll.lua).
    catch(game, { grade = LUNKER, w = 249, q = 4, lunker = true, bloated = true, traits = "Bn9GBBBBAAACABABEEABAACCAAAAci" },
      { map = NO_PAGE, slot = 3 })
    db.clock.fishedAt = nil
    local view = game:View()
    T.eq(#view.display, 4)
    T.deepEq(view.display[1], { id = 1, item = SMALLFISH, name = "Ondra", grade = SOUND, w = 50, q = 1, score = 2,
      parts = { { "Sound", 2 } }, mood = "content", moodLeft = 500, perHour = view.display[1].perHour, hardy = false,
      temperament = "Flighty", carrier = false, style = "darter", lunker = false, bloated = false, seeded = false,
      unreadable = false, seasonal = false, at = "brook", origin = { map = NO_PAGE, ts = 1766600002, n = 1, who = 1004 } })
    T.near(view.display[1].perHour, 30 * ns.Resident.facts(db.aquarium.residents[1]).yield)
    T.deepEq(view.reserve, { slots = 10,
      offer = { slots = 20, step = 10, cost = 1400, keeper = 5, can = false, why = "keeper" }, rows = { { id = 5, item = SMALLFISH, grade = LUNKER, w = 249, q = 4, score = 11,
      parts = { { "Lunker", 10 }, { "Hardy", 1 }, { "Bloated", 0 } }, perHour = 0, hardy = true, temperament = "Ornery",
      carrier = false, style = "lurker", lunker = true, bloated = true, seeded = false, unreadable = false,
      seasonal = false, at = "reserve", origin = { map = NO_PAGE, ts = 1766600002, n = 5, who = 1004, slot = 3 } } } })
    T.eq(view.live, 5)
    T.eq(view.glimmer, db.wallet.glimmer)
    T.eq(view.keeper.xp, db.keeper.xp)
    T.eq(view.nextFrame.can, false)
  end)

  -- gdd.md:418: a carrier only glints. A matched pair shows its mark.
  T.it("tells a sheen, a mark and a carrier", function()
    local game = newGame()
    catch(game, { traits = traitsWith({ "Ghost", "Ghost" }, { "Starlit", "Starlit" }) }, { map = NO_PAGE })
    catch(game, { traits = traitsWith({ "Ghost", "Gleam" }, { "Starlit", "none" }) }, { map = NO_PAGE })
    local rows = game:View().display
    T.eq(rows[1].sheen .. " " .. rows[1].mark .. " " .. tostring(rows[1].carrier), "Ghost Starlit false")
    T.eq(rows[2].sheen .. " " .. tostring(rows[2].mark) .. " " .. tostring(rows[2].carrier), "Opaline nil true")
  end)

  -- living-barrel.md section 3. Flag 2 marks a fish from the old captures; a string that is no genome is a damaged save's.
  T.it("tells a fish from the old captures, and one whose traits nobody can read, wherever they live", function()
    local game, db = fullBarrel()
    local residents = db.aquarium.residents
    residents[2].flags, residents[3].traits, residents[4].flags, residents[4].traits = 2, "not a bloodline", 3, ""
    residents[4].at = "reserve"
    local view, says = game:View(), {}
    for _, rows in ipairs({ view.display, view.reserve.rows }) do
      for _, row in ipairs(rows) do says[row.id] = tostring(row.seeded) .. " " .. tostring(row.unreadable) end
    end
    T.deepEq(says, { "false false", "true false", "false true", "true true" })
  end)

  -- K1 to K4: 20 minutes of the first meal, then an hour peckish at half, then a sulk that makes nothing.
  T.it("counts the hungry, and shows what each fish makes as it is", function()
    local game, db = newGame()
    catch(game, nil, { map = NO_PAGE })
    db.clock.played = 600
    catch(game, nil, { map = NO_PAGE })
    local own = 30 * ns.Resident.facts(db.aquarium.residents[1]).yield
    for _, row in ipairs({ { 1199, 0, "content", 1, 1 }, { 1200, 1, "peckish", 3600, 0.5 }, { 1800, 2, "peckish", 3000, 0.5 },
      { 4799, 2, "peckish", 1, 0.5 }, { 4800, 2, "sulking", nil, 0 } }) do
      db.clock.played = row[1]
      local view = game:View()
      local fish = view.display[1]
      T.eq(view.hungry, row[2], "second " .. row[1])
      T.eq(fish.mood, row[3])
      T.eq(fish.moodLeft, row[4])
      T.near(fish.perHour, own * row[5])
    end
    db.aquarium.residents[1].fedUntil, db.aquarium.residents[1].makeUntil = 9000, 5700 -- fed out of a sulk
    db.aquarium.residents[2].at = "reserve"
    local view = game:View()
    T.near(view.display[1].perHour, own * 0.5, nil, "making up for the sulk")
    T.eq(view.hungry, 0, "a fish in the Reserve is never hungry")
  end)

  -- gdd.md:428: "two Content adults of one species in one chamber".
  T.it("names the first two Content fish of one species as courting", function()
    local game, db = newGame()
    for _, item in ipairs({ MACKEREL, SMALLFISH, SMALLFISH, MACKEREL }) do catch(game, { item = item }, { map = NO_PAGE }) end
    T.deepEq(game:View().courting, { 1, 4 })
    local residents = db.aquarium.residents
    residents[4].fedUntil = 0
    T.deepEq(game:View().courting, { 2, 3 }, "one of the first two is peckish")
    residents[3].at = "reserve"
    T.eq(game:View().courting, nil)
    residents[4].fedUntil, residents[4].makeUntil = 1200, 900
    T.eq(game:View().courting, nil, "making up is not Content")
    for young, old in pairs({ [1] = 4, [4] = 1 }) do
      residents[4].makeUntil, residents[young].stage, residents[old].stage = 0, 2, 3
      T.eq(game:View().courting, nil, "a juvenile")
    end
  end)

  -- K9 (gdd.md:188): four hours of what the fish on display make by themselves. K10, K32: only while fishing.
  T.it("shows the bonuses of a trip, and the floor's limit without them", function()
    local game, db = fullBarrel()
    local own = 30 * ns.Resident.facts(db.aquarium.residents[1]).yield
    db.clock.played = 299
    local view = game:View()
    T.eq(view.fishing, true)
    T.deepEq(view.rested, { centiHours = 400, max = 800, active = true })
    T.near(view.display[1].perHour, own * 1.32 * 1.5) -- four catches: 12 % for all, 20 % for their species
    T.eq(view.floor.cap, math.floor(16 * own + 1e-6))
    T.deepEq(db.rested, { centiHours = 400, sec = 0 }, "looking spends nothing")
    db.rested.centiHours = 1
    T.eq(game:View().rested.active, true)
    db.rested.centiHours = 0
    view = game:View()
    T.deepEq(view.rested, { centiHours = 0, max = 800, active = false })
    T.near(view.display[1].perHour, own * 1.32)
    db.rested.centiHours, db.clock.played = 400, 300
    view = game:View()
    T.eq(view.fishing, false)
    T.eq(view.rested.active, false)
    T.near(view.display[1].perHour, own)
  end)

  -- K7: an Epic gives its chamber-mates 5 %, and none from the Reserve.
  T.it("counts the aura of an Epic fish in the tank", function()
    local game, db = newGame()
    catch(game, { grade = LUNKER, lunker = true, q = 4 }, { map = NO_PAGE })
    catch(game, nil, { map = NO_PAGE })
    db.clock.fishedAt = nil
    local own = 30 * ns.Resident.facts(db.aquarium.residents[2]).yield
    T.near(game:View().display[2].perHour, own * 1.05)
    db.aquarium.residents[1].at = "reserve"
    T.near(game:View().display[1].perHour, own)
  end)

  T.it("calls the floor full when a finished mote finds no room, or nothing more fits", function()
    local game, db = fullBarrel()
    local floor, cap = db.aquarium.chambers.brook, game:View().floor.cap
    floor.floor = cap - 1
    T.deepEq(game:View().floor, { glimmer = cap - 1, landed = cap - 1, cap = cap, full = false })
    floor.floor = cap
    T.eq(game:View().floor.full, true)
    -- A fish that makes 130 an hour sheds motes of 4: at 2 below the limit they no longer fit.
    local r = copy(db.aquarium.residents[1])
    r.item, db.aquarium.residents[1] = 13757, r
    cap = game:View().floor.cap
    floor.floor, r.acc = cap - 2, 4 * 3600000 - 1
    T.eq(game:View().floor.full, false, "still making it")
    r.acc = 4 * 3600000
    T.eq(game:View().floor.full, true)
    floor.floor = cap - 4
    T.eq(game:View().floor.full, false, "room for it")
    floor.floor, r.fedUntil, db.clock.played = cap - 2, 0, 4000
    T.eq(game:View().floor.full, false, "a sulking fish sheds nothing, so it is no reason to sweep")
  end)

  -- K60: 24 hours. The game's own clock is played time, so the caller brings the server's.
  T.it("lists the released fish that can still come back, and how long", function()
    local game, db = fullBarrel()
    local aq = db.aquarium
    aq.residents[2].at = "reserve"
    ns.Aquarium.release(aq, 2, 1000)
    ns.Aquarium.release(aq, 1, 2000)
    local function left(now)
      local out = {}
      for i, row in ipairs(game:View(now).released) do out[i] = row.id .. ":" .. row.left end
      return table.concat(out, " ")
    end
    T.deepEq(game:View(1500).released[2], { id = 2, item = SMALLFISH, q = 1, grade = SOUND, w = 50, left = 85900 })
    aq.released[2].r.name = "Ondra"
    T.eq(game:View(1500).released[2].name, "Ondra")
    T.eq(game:View(1500).released[1].name, nil)
    T.eq(left(2000), "1:86400 2:85400")
    T.eq(left(1000 + 86399), "1:1001 2:1")
    T.eq(left(1000 + 86400), "1:1000")
    T.eq(left(2000 + 86400), "")
    T.eq(left(nil), "")
    T.eq(#game:View(5000).display, 2)
    -- The clock went back, or is unknown (0): never more than the 24 hours, and none of them lost.
    T.eq(left(500), "1:86400 2:86400")
    T.eq(left(0), "1:86400 2:86400")
    aq.released[1].at = 0
    T.eq(left(2 ^ 40), "1:86400", "released at an unknown time")
    aq.released[1].r.at = "salt"
    T.eq(left(2000), "2:85400", "ns.Aquarium.undo does not bring back one from a later rung's chamber")
  end)

  T.it("is a copy: nothing done to it reaches the save or the next view", function()
    local game, db = fullBarrel()
    catch(game, { grade = PRIZE }, { map = NO_PAGE })
    ns.Aquarium.release(db.aquarium, 4, 1000)
    local before, first = copy(db), game:View(1000)
    local again = copy(first)
    local function spoil(t)
      for k, v in pairs(t) do
        if type(v) == "table" then spoil(v) end
        t[k] = "spoilt"
      end
    end
    spoil(first)
    T.deepEq(db, before)
    T.deepEq(game:View(1000), again)
  end)

  T.it("reads each fish's traits once, and never shows one fish as another", function()
    local game, db = fullBarrel()
    local real, calls = ns.Resident.facts, 0
    ns.Resident.facts = function(r)
      calls = calls + 1
      return real(r)
    end
    game:View()
    catch(game, { grade = PRIZE }, { map = NO_PAGE })
    game:View()
    local seen = calls
    db.aquarium.residents[1] = ns.Resident.new(rolled({ grade = RUNT, w = 9 }), "brook", {})
    local other = game:View().display[1]
    ns.Resident.facts = real
    T.eq(seen, 5)
    T.eq(other.w, 9)
    T.deepEq(other.parts, { { "Runt", 0 } })
  end)
end)

T.describe("Tide's Favor", function()
  T.it("counts the catches of this account towards each guarantee", function()
    local game, db = newGame()
    db.pity = { ["prize:6291"] = 4 * 8, sheen = 7 * 8, lunker = 9 * 8, legendary = 10 * 8 }
    db.counts.live = 10
    local function rows(id)
      local out = {}
      for i, row in ipairs(game:Favor(id)) do out[i] = row.id .. " " .. row.count .. "/" .. row.within end
      return table.concat(out, ", ")
    end
    T.eq(rows(SMALLFISH), "prize 4/30, sheen 10/12, lunker 9/250, legendary 10/5000")
    T.eq(rows(nil), "sheen 10/12, lunker 9/250, legendary 10/5000")
  end)
end)
T.describe("The first evening (owner-forks.md, December 29)", function()
  T.it("pays the account's first 20 live fish across stacks, species and reloads, skipping old fish and junk", function()
    local db = ns.Seed.living({ { itemID = SMALLFISH, qty = 5 } })
    T.eq(db.codex.species[SMALLFISH].n, 5)
    local game = Game.new(db)
    local junk = game:Catch(event({ itemID = 6455, kind = "junk", qty = 20 }))
    T.eq(junk[1].xp, 3)
    T.eq(junk[20].xp, 3)
    -- A single known roll, no page. After the barrel fills each ordinary repeat pays 3 + 1 + the head start.
    for _ = 1, 18 do catch(game, nil, { map = NO_PAGE }) end
    local game2 = Game.new(copy(db))
    T.eq(catch(game2, { item = MACKEREL }, { map = NO_PAGE, itemID = MACKEREL }).xp, 53)
    local real = ns.CatchRoll.roll
    ns.CatchRoll.roll = function() return rolled() end
    local results = game2:Catch(event({ qty = 2, map = NO_PAGE }))
    ns.CatchRoll.roll = real
    T.eq(results[1].xp, 14, "fish 20")
    T.eq(results[2].xp, 4, "fish 21")
  end)
end)

T.describe("Small firsts on a full tank", function()
  T.it("records a first Runt, restocks it and tells the truth about it in the trip", function()
    local game, db = fullBarrel()
    local result = catch(game, { grade = RUNT }, { map = NO_PAGE })
    T.eq(result.firsts.grade, true)
    T.eq(result.action, "restock")
    T.eq(#game:View().reserve.rows, 0)
    T.eq(db.codex.species[SMALLFISH].grades, 5) -- Sound and Runt
    local trip = ns.Trip.new()
    trip:Add(result)
    T.eq(trip:Rows()[1].note, "First Runt: restocked")
    T.eq(catch(game, { grade = RUNT }, { map = NO_PAGE }).firsts.grade, false)
    T.eq(catch(game, { grade = HEFTY }, { map = NO_PAGE }).action, "reserve")
  end)
end)

T.describe("Reserve places from Keeper 5 (first evening 2E)", function()
  T.it("quotes the next ten and charges the displayed price once", function()
    local game, db = newGame()
    db.wallet.glimmer = 1400
    ns.Keeper.add(db.keeper, 454)
    T.deepEq(game:View().reserve.offer, { slots = 20, step = 10, cost = 1400, keeper = 5, can = false, why = "keeper" })
    T.deepEq({ game:BuyReserve(20) }, { nil, "keeper" })
    T.eq(db.wallet.glimmer, 1400)
    ns.Keeper.add(db.keeper, 1)
    db.wallet.glimmer = 1399
    T.deepEq({ game:BuyReserve(20) }, { nil, "glimmer" })
    T.eq(db.aquarium.reserve.slots, 10)
    for i, cost in ipairs({ 1400, 4200, 11200, 22400, 42000 }) do
      db.wallet.glimmer = cost + 50000
      local target = (i + 1) * 10
      T.deepEq(game:View().reserve.offer, { slots = target, step = 10, cost = cost, keeper = 5, can = true })
      T.eq(game:BuyReserve(target), true)
      T.eq(game:BuyReserve(target), nil, "a stale double click must not buy a second tier")
      T.eq(db.wallet.glimmer, 50000)
      T.eq(game:View().reserve.slots, target)
      game = Game.new(db)
    end
    T.eq(game:View().reserve.offer, nil)
    T.deepEq({ game:BuyReserve(70) }, { nil, "max" })
    T.eq(db.wallet.glimmer, 50000)
  end)
end)

T.describe("Keeper 5", function()
  T.it("advertises the Reserve in Residents as soon as extra places are sold", function()
    T.eq(ns.KeeperPath.head(5), "more Reserve space in Residents")
    T.truthy(ns.KeeperPath.line(5):find("talents, orders and your first choice", 1, true))
  end)
  T.it("preserves unusual capacities without selling a partial tier", function()
    for _, slots in ipairs({ 15, 59, 60, 70 }) do
      local game, db = newGame()
      db.aquarium.reserve.slots, db.keeper.level, db.wallet.glimmer = slots, 5, 50000
      T.eq(game:View().reserve.offer, nil)
      T.eq(game:BuyReserve(slots + 10), nil)
      T.eq(db.aquarium.reserve.slots, slots)
      T.eq(db.wallet.glimmer, 50000)
    end
  end)
end)

T.describe("Live fish on an extended save", function()
  T.it("does not drop a fish when a later build has written a number in the species table", function()
    local game, db = newGame()
    db.codex.species.later = 5
    Game.repair(db)
    T.eq(catch(game).action, "display")
    T.eq(db.codex.species.later, 5)
  end)
  T.it("preserves unknown Codex keys without letting them spoil or count toward a catch", function()
    local db = Game.newState()
    db.codex.species.later = 5
    db.codex.species.extra = { live = 20 }
    Game.repair(db)
    local game = Game.new(db)
    local result = catch(game, nil, { map = NO_PAGE })
    T.eq(result.xp, 53)
    T.eq(result.action, "display")
    T.eq(db.codex.species.later, 5)
    T.deepEq(db.codex.species.extra, { live = 20 })
  end)
end)
