-- Sim/Seed.lua: what account migration 4 to 5 takes from the old evidence, capture.catches.
-- Implements docs/design/brief.md#decided-gdd-plan-2026-12-01. The rules are docs/design/gdd.md:249 (K70) and :773,
-- docs/design/milestone-readiness.md:26-27 and docs/design/living-barrel.md section 7.
-- Evidence tier: stub-verified. Pure Lua, no client. The rows have the shape of Capture/Probe.lua's RecordCatch.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Seed, Game = ns.Seed, ns.Game
local copy = ns.Util.deepCopy

-- Maps: Elwynn Forest 1429 asks for 6291 alone (Data/Pages.lua). 1427 has no page.
local ELWYNN, NO_PAGE = 1429, 1427
assert(not ns.Pages.of(NO_PAGE), "it has a page now: take another map")
local SMALLFISH, SNAPPER, MACKEREL, ALBACORE = 6291, 6289, 6303, 6361
-- What is no fish: Old Wagonwheel (junk), Aegwynn's Silver Coin, 10 Pound Mud Snapper (a trophy), Gaffer Jack (a quest item).
local WAGONWHEEL, COIN, TROPHY, QUEST = 6455, 286264, 6292, 6717
local TIME = 1766600000

-- The class of a raw fish, as the client's GetItemInfoInstant gives it: 7/8 (Sim/Classify.lua).
local RAW_FISH = { classID = 7, subClassID = 8 }

-- One row as the probe writes it: a loot slot with an item in it.
local function row(itemID, over)
  local rec = { itemID = itemID, qty = 1, quality = 1, name = "A catch", slotType = 1, map = ELWYNN, ts = TIME, gt = 100.5,
    via = "LOOT_READY" }
  for k, v in pairs(over or {}) do rec[k] = v end
  return rec
end

-- The items of the residents by their ids.
local function residents(state)
  local items = {}
  for _, id in ipairs(ns.Aquarium.ids(state.aquarium, "brook")) do items[#items + 1] = state.aquarium.residents[id].item end
  return table.concat(items, " ")
end

T.describe("Old catches", function()
  -- milestone-readiness.md:26: the deployed tank shows the newest, so oldest and newest are different fish here.
  T.it("give the barrel their oldest four fish", function()
    local state, info = Seed.living({ row(SNAPPER), row(SMALLFISH), row(ALBACORE), row(SMALLFISH), row(MACKEREL), row(MACKEREL) })
    T.eq(residents(state), "6289 6291 6361 6291")
    T.deepEq(info, { damaged = false, rows = 6, fish = 6, residents = 4 })
  end)
end)

T.describe("A seeded fish", function()
  -- living-barrel.md section 7: its facts are character "", the row's ts, the row's place in the list and the unit's place in
  -- its stack. Flag 2, n = 0 and who = 0 say that nobody can check them.
  T.it("is what the facts of its row give, fed for its first 20 played minutes, and is marked as seeded", function()
    local state = Seed.living({ row(WAGONWHEEL), row(SMALLFISH), row(MACKEREL, { qty = 2, map = NO_PAGE, ts = TIME + 60 }) })
    local expected = {}
    for id, facts in ipairs({ { item = SMALLFISH, time = TIME, n = 2, slot = 1, map = ELWYNN },
      { item = MACKEREL, time = TIME + 60, n = 3, slot = 1, map = NO_PAGE },
      { item = MACKEREL, time = TIME + 60, n = 3, slot = 2, map = NO_PAGE } }) do
      facts.character = ""
      local roll = ns.CatchRoll.roll(facts)
      expected[id] = { item = facts.item, at = "brook", grade = roll.grade, w = roll.w, q = roll.q, traits = roll.traits,
        stage = 3, careSec = 0, fedUntil = 1200, makeUntil = 0, acc = 0, flags = 2,
        origin = { map = facts.map, ts = facts.time, n = 0, who = 0, slot = facts.slot } }
    end
    T.truthy(expected[2].traits ~= expected[3].traits, "two different fish")
    T.deepEq(state.aquarium.residents, expected)
    T.eq(state.aquarium.nextId, 4)
  end)
end)

-- living-barrel.md section 1: flag 1 is a Bloated fish. 6643 is a Bloated Brilliant Smallfish.
T.describe("A seeded Bloated fish", function()
  T.it("is one of its parent species, and says that it was Bloated", function()
    local state = Seed.living({ row(6643, { qty = 5 }) }) -- the fifth only counts
    T.eq(residents(state), "6291 6291 6291 6291")
    T.eq(state.aquarium.residents[1].flags, 1 + 2)
    T.eq(state.codex.species[SMALLFISH].n, 5)
  end)
end)

-- What a species' record in the Codex says, but for the best and the marks of the four fish that were rolled.
local function record(state, itemID)
  local r = state.codex.species[itemID]
  return ("n %d live %d paid %s map %d ts %d who %d"):format(r.n, r.live, tostring(r.paid), r.first.map, r.first.ts,
    r.first.who)
end

T.describe("The Codex", function()
  T.it("counts every old fish, with the first of its species, and none of them as live", function()
    local state, info = Seed.living({ row(SMALLFISH, { qty = 3, ts = TIME + 5 }), row(MACKEREL, { qty = 2, map = NO_PAGE }),
      row(SMALLFISH, { ts = TIME + 90, map = NO_PAGE }) })
    T.eq(record(state, SMALLFISH), ("n 4 live 0 paid false map 1429 ts %d who 0"):format(TIME + 5))
    T.eq(record(state, MACKEREL), ("n 2 live 0 paid false map 1427 ts %d who 0"):format(TIME))
    T.eq(residents(state), "6291 6291 6291 6303")
    T.deepEq(info, { damaged = false, rows = 3, fish = 6, residents = 4 })
    T.deepEq(ns.Codex.summary(state.codex), { caught = 2, total = 27 })
  end)
end)

-- A stack whose first four are a Hefty, a Sound, a Lunker with an Opaline sheen and a Slight fish (ns.CatchRoll).
local function luckyStack() return row(SMALLFISH, { qty = 9, ts = TIME + 29 }) end

T.describe("The four that were rolled", function()
  -- living-barrel.md section 1: grade g is 2^(g-1); Opaline 1, Gleam 2, Ghost 4. old: the bits seeded fish set. Section 7: one
  -- of the four can be a Lunker, and the others only count.
  T.it("leave their marks in the Codex, as history's", function()
    local state = Seed.living({ luckyStack() })
    local grades = {}
    for id, r in ipairs(state.aquarium.residents) do grades[id] = r.grade end
    T.eq(table.concat(grades, " "), "4 3 7 2")
    local species = state.codex.species[SMALLFISH]
    T.deepEq(species, { n = 9, live = 0, best = { w = 244, grade = 7, q = 5 }, grades = 8 + 4 + 64 + 2, sheens = 1,
      first = { map = ELWYNN, ts = TIME + 29, who = 0 }, paid = false, old = { grades = 78, sheens = 1 } })
    T.deepEq(state.codex.maps, { [ELWYNN] = { n = 9, live = 0, lunkers = 1, plain = { n = 9, live = 0, lunkers = 1 } } })
  end)

  -- living-barrel.md section 6: "The first sheen is certain on the first fish at or after live catch 12." No old catch is live.
  T.it("get no certain sheen, however far down the list they stand", function()
    local rows = {}
    for i = 1, 11 do rows[i] = row(WAGONWHEEL) end
    rows[12] = row(SMALLFISH)
    local r = Seed.living(rows).aquarium.residents[1]
    T.eq(r.flags, 2, "seeded, and nothing that Tide's Favor forced")
    T.eq(ns.Resident.facts(r).sheen, nil)
    -- A live catch of the same facts has one.
    local db = Game.newState()
    db.counts.live = 11
    Game.new(db):Catch({ itemID = SMALLFISH, qty = 1, kind = "fish", map = ELWYNN, ts = TIME, slot = 1 })
    T.truthy(ns.Resident.facts(db.aquarium.residents[1]).sheen)
  end)

  -- gdd.md:295: "home pages only". Elwynn Forest's page does not list the Mackerel.
  T.it("are Lunkers in home water only", function()
    for map, grade in pairs({ [NO_PAGE] = 7, [ELWYNN] = 3 }) do
      local state = Seed.living({ row(MACKEREL, { map = map, ts = TIME + 330 }) })
      T.eq(state.aquarium.residents[1].grade, grade, "map " .. map)
    end
  end)

  -- K15 and K70: Tide's Favor counts live catches only.
  T.it("move no counter of Tide's Favor", function()
    local state = Seed.living({ luckyStack() })
    T.deepEq(state.pity, {})
    -- And the first live catch after them leaves the counters as it does on a new account.
    local function firstCatch(db)
      Game.new(db):Catch({ itemID = SMALLFISH, qty = 1, kind = "fish", map = ELWYNN, ts = TIME + 2, character = "First-Last" })
      return db.pity
    end
    local fresh = firstCatch(Game.newState())
    T.eq(fresh["prize:6291"], 1)
    T.deepEq(firstCatch(state), fresh)
  end)
end)

T.describe("What is no fish", function()
  -- living-barrel.md section 7: codex.counts of the old captures' units too. gdd.md:249.
  T.it("lives nowhere, and is counted by its item and on its map", function()
    local state, info = Seed.living({ row(WAGONWHEEL, { qty = 2 }), row(SMALLFISH), row(COIN), row(TROPHY, { map = NO_PAGE }),
      row(QUEST), row(MACKEREL), row(WAGONWHEEL) })
    T.eq(residents(state), "6291 6303")
    T.deepEq(info, { damaged = false, rows = 7, fish = 2, residents = 2 })
    T.deepEq(state.codex.counts, { [WAGONWHEEL] = 3, [COIN] = 1, [TROPHY] = 1, [QUEST] = 1 })
    T.deepEq(state.codex.live, {})
    T.eq(state.codex.maps[ELWYNN].n, 7)
    T.eq(state.codex.maps[NO_PAGE].n, 1)
    T.eq(state.codex.maps[ELWYNN].live, 0)
    T.eq(state.codex.species[TROPHY], nil)
  end)
end)

-- Class 15/0 is no fish. The probe spells the subclass in two ways (Capture/Probe.lua, RecordCatch and FillItemInfo).
T.describe("An item that the catalogue lacks", function()
  T.it("is a fish by the class the client gave, in either of its answers", function()
    local state, info = Seed.living({ row(990001, { item = RAW_FISH }), row(990002, { item = { classID = 15, subClassID = 0 } }),
      row(990003, { itemInfo = { classID = 7, subclassID = 8 } }), row(990004), row(990005, { classID = 7, subclassID = 8 }),
      row(990006, { quality = 0, item = RAW_FISH }), -- Poor quality: junk
      row(990007, { item = RAW_FISH, itemInfo = { classID = 15, subclassID = 0 } }) }) -- the first answer counts, as in Main.lua
    T.eq(residents(state), "990001 990003 990005 990007")
    T.eq(info.fish, 4)
    T.deepEq(state.codex.counts, { [990002] = 1, [990004] = 1, [990006] = 1 })
  end)

  -- living-barrel.md section 1, `iq`: 0 to 7.
  T.it("keeps the client's quality, and a known fish keeps none", function()
    local kept = {}
    for i, over in ipairs({ { quality = 3 }, { quality = "<secret>", itemInfo = { quality = 2 } }, { quality = "<secret>" },
      { quality = 7 }, { quality = 8 }, { quality = 1.5 }, { quality = -1 } }) do
      over.item = RAW_FISH
      kept[i] = tostring(Seed.living({ row(990001, over) }).aquarium.residents[1].iq)
    end
    T.eq(table.concat(kept, " "), "3 2 nil 7 nil nil nil")
    T.eq(Seed.living({ row(SMALLFISH) }).aquarium.residents[1].iq, nil)
  end)
end)

T.describe("An odd row", function()
  -- Slots as the client can give them: money, no item, one it hides, and the placeholder 0 (Core/Capture.lua, ValidCatches).
  T.it("without an item ID is no catch, and nothing of it is counted", function()
    local state, info = Seed.living({ row(nil, { slotType = 2, qty = 0, name = "12 Copper" }),
      row("<secret>", { item = RAW_FISH }), row(0, { item = RAW_FISH }),
      row(nil, { slotType = 3, currencyID = 1, item = RAW_FISH }), row(SNAPPER) })
    T.eq(residents(state), "6289")
    T.deepEq(info, { damaged = false, rows = 5, fish = 1, residents = 1 })
    T.deepEq(state.codex.counts, {})
    T.eq(state.codex.maps[ELWYNN].n, 1)
  end)

  -- The marker stands for a value the client hid (Core/Capture.lua, Sanitize). Every row here is one Smallfish.
  T.it("is one fish with an unknown place and time, whatever else it holds", function()
    local plain = Seed.living({ row(SMALLFISH, { map = 0, ts = 0 }) })
    T.deepEq(plain.aquarium.residents[1].origin, { map = 0, ts = 0, n = 0, who = 0, slot = 1 })
    T.deepEq(plain.codex.maps, {}, "a catch without a map is not counted on one")
    for _, odd in ipairs({ "<secret>", "<nan>", "1429", -1, 0.5, 2 ^ 53, math.huge, 0 / 0, true, false, {} }) do
      local rec = row(SMALLFISH)
      for _, field in ipairs({ "map", "ts", "qty", "quality", "name", "item", "itemInfo", "classID", "subclassID", "gt" }) do
        rec[field] = odd
      end
      local state, info = Seed.living({ rec })
      T.deepEq(state, plain, tostring(odd))
      T.deepEq(info, { damaged = false, rows = 1, fish = 1, residents = 1 })
    end
    T.deepEq(Seed.living({ { itemID = SMALLFISH } }), plain, "nothing but its item")
  end)

  T.it("can hold the smallest item ID and the largest number of a save", function()
    local state = Seed.living({ row(1, { item = RAW_FISH, ts = 2 ^ 53 - 1 }) })
    T.eq(residents(state), "1")
    T.eq(state.aquarium.residents[1].origin.ts, 2 ^ 53 - 1)
  end)

  -- Core/Capture.lua, Sanitize, writes an infinite number as the text "inf" or "-inf", and Lua reads that text as a number.
  T.it("is a fish by whichever class the client did not hide, or give as no real number", function()
    for _, marker in ipairs({ "<secret>", "<nan>", "inf", "-inf", "nan", 1 / 0, 0 / 0, true, false, {} }) do
      local state = Seed.living({ row(990001, { quality = marker, classID = marker, subclassID = marker,
        item = { classID = marker, subClassID = marker }, itemInfo = { quality = 2, classID = 7, subclassID = 8 } }) })
      T.eq(residents(state), "990001", tostring(marker))
      T.eq(state.aquarium.residents[1].iq, 2)
    end
  end)

  T.it("with a stack of anything but 1 to 100 whole units is one catch", function()
    for qty, units in pairs({ [1] = 1, [100] = 100, [101] = 1, [0] = 1, [-3] = 1, [2.5] = 1, ["2"] = 1, [math.huge] = 1 }) do
      local state, info = Seed.living({ row(SMALLFISH, { qty = qty }), row(WAGONWHEEL, { qty = qty }) })
      T.eq(info.fish, units, tostring(qty))
      T.eq(state.codex.species[SMALLFISH].n, units)
      T.eq(state.codex.counts[WAGONWHEEL], units)
      T.eq(info.residents, math.min(units, 4))
    end
  end)
end)

T.describe("A list that is missing or damaged", function()
  -- gdd.md:210: a new install starts with four rested hours. asap-plan.md:215-224: the list stays as it is for recovery.
  T.it("seeds nothing, says so and stays as found", function()
    local hole = { row(SMALLFISH), nil, row(SMALLFISH) }
    local lists = { hole, { row(SMALLFISH), "a row" }, { row(-1) }, { first = row(SMALLFISH) },
      { row(SMALLFISH), [1.5] = row(SMALLFISH) }, "a list", 5, true, function() end }
    for i = 1, #lists + 1 do -- the last is nil
      local before = copy(lists[i])
      local state, info = Seed.living(lists[i])
      T.deepEq(state, Game.newState(), "list " .. i)
      T.eq(state.rested.centiHours, 400)
      T.deepEq(info, { damaged = true, rows = 0, fish = 0, residents = 0 })
      T.deepEq(lists[i], before)
    end
  end)

  T.it("is not the same as an empty one", function()
    local state, info = Seed.living({})
    T.deepEq(state, Game.newState())
    T.deepEq(info, { damaged = false, rows = 0, fish = 0, residents = 0 })
  end)
end)

T.describe("Seeding", function()
  -- K70: history pays nothing. What it changes is the barrel and the Codex, and there no star and no live catch.
  T.it("pays nothing, counts nowhere and leaves the list as it was", function()
    local catches = { luckyStack(), row(MACKEREL, { map = 1411 }), row(WAGONWHEEL), row(990001, { item = RAW_FISH }) }
    local before = copy(catches)
    local state = Seed.living(catches)
    T.deepEq(catches, before)
    local fresh = Game.newState()
    T.deepEq(state.codex.pages, {})
    T.deepEq(state.codex.live, {})
    state.codex, state.aquarium = fresh.codex, fresh.aquarium
    T.deepEq(state, fresh)
  end)

  T.it("gives the same for the same list, in tables of its own", function()
    local catches = { luckyStack(), row(WAGONWHEEL) }
    local a, b = Seed.living(catches), Seed.living(catches)
    T.deepEq(a, b)
    local before = copy(b)
    a.aquarium.residents[1].origin.ts, a.codex.counts[WAGONWHEEL] = 1, 9
    T.deepEq(b, before)
  end)

  T.it("leaves a save that needs no repair", function()
    local state = Seed.living({ luckyStack(), row(13755, { map = "<secret>" }), row(WAGONWHEEL, { ts = -1 }) })
    T.deepEq(Game.repair(state), {})
  end)
end)

T.describe("A full list", function()
  -- Core/Capture.lua keeps 2,000 rows. The migration runs at login, once.
  T.it("is counted whole in well under 50 ms", function()
    local catches, items, best = {}, { SMALLFISH, MACKEREL, SNAPPER, WAGONWHEEL }, math.huge
    for i = 1, 2000 do catches[i] = row(items[i % 4 + 1], { ts = TIME + i, map = 1400 + i % 60 }) end
    for _ = 1, 3 do
      local began = os.clock()
      local _, info = Seed.living(catches)
      best = math.min(best, os.clock() - began)
      T.deepEq(info, { damaged = false, rows = 2000, fish = 1500, residents = 4 })
    end
    T.truthy(best < 0.05, "it took " .. best .. " s")
  end)
end)

T.describe("The first live catch after them", function()
  -- gdd.md:628 and :190-191, milestone-readiness.md:27: 5 for a first-ten catch, 3 for a fish, 50 for the species, 25 for the
  -- page's star and 20 for reaching level 2. 3 + 40 + 40 XP.
  local function live(game, over)
    local ev = { itemID = SMALLFISH, qty = 1, kind = "fish", name = "Raw Brilliant Smallfish", quality = 1, map = ELWYNN,
      ts = TIME + 2, character = "First-Last", who = 1004 }
    for k, v in pairs(over or {}) do ev[k] = v end
    return game:Catch(ev)[1]
  end

  T.it("is live catch 1 and earns everything, in a barrel that is full", function()
    local state = Seed.living({ row(SMALLFISH, { qty = 5 }) })
    local game = Game.new(state)
    local view = game:View(0)
    T.eq(#view.display .. " fish, " .. view.hungry .. " hungry", "4 fish, 0 hungry")
    local first = live(game)
    T.eq(first.n, 1)
    T.deepEq({ first.paidSpecies, first.firstLive, first.firsts.species }, { true, true, false })
    T.deepEq(first.page, { id = "elwynn", from = 0, to = 1 })
    T.eq(first.glimmer, 5 + 3 + 50 + 25 + 20)
    T.eq(first.xp, 83)
    T.eq(first.action .. " " .. first.reason, "reserve species")
    T.eq(state.wallet.glimmer, 103)
    T.eq(state.counts.live, 1)
    T.eq(state.codex.species[SMALLFISH].n .. " " .. state.codex.species[SMALLFISH].live, "6 1")
    T.eq(residents(state), "6291 6291 6291 6291")
    local second = live(game, { ts = TIME + 3 })
    T.deepEq({ second.paidSpecies, second.firstLive }, { false, false })
  end)

  T.it("is the same for each species that was only seeded", function()
    local game = Game.new((Seed.living({ row(SMALLFISH), row(MACKEREL), row(MACKEREL), row(SNAPPER) })))
    for n, itemID in ipairs({ MACKEREL, SMALLFISH, SNAPPER }) do
      T.eq(live(game, { itemID = itemID, map = NO_PAGE }).paidSpecies, true)
      T.eq(live(game, { itemID = itemID, map = NO_PAGE }).paidSpecies, false)
      T.eq(game.db.counts.live, 2 * n)
    end
  end)

  -- docs/design/gdd.md:191 (K12): a seasonal species pays nothing, and is a first all the same.
  T.it("is a first of a seasonal one too, without its reward", function()
    local game = Game.new((Seed.living({ row(13755) })))
    local first = live(game, { itemID = 13755, map = NO_PAGE })
    T.deepEq({ first.firsts.species, first.firstLive, first.paidSpecies, first.reason }, { false, true, false, "species" })
    T.eq(live(game, { itemID = 13755, map = NO_PAGE }).firstLive, false)
  end)
end)

T.describe("The client's own captures", function()
  -- fixtures/captures/README.md: none of them holds a catch.
  T.it("give an empty tank and four rested hours", function()
    for _, name in ipairs({ "20261201-043743-1", "20261207-161832-1", "20261210-190730-1" }) do
      local chunk, env = assert(loadfile("fixtures/captures/capture-" .. name .. ".lua")), {}
      setfenv(chunk, env)()
      local state, info = Seed.living(env.AzerothAquariumDB.capture.catches)
      T.deepEq(info, { damaged = false, rows = 0, fish = 0, residents = 0 }, name)
      T.deepEq(state, Game.newState())
      T.eq(state.rested.centiHours, 400)
    end
  end)
end)
