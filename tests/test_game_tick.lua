-- Sim/Game.lua, second half: a second of played time, and what the player does.
-- Implements docs/design/owner-forks.md#decided-afk-choice-2026-12-07: time passes through game:Tick alone, so a tank that is
-- paused stands still. Shapes: docs/design/living-barrel.md sections 1 to 6. Expected values are written out from
-- docs/design/gdd.md: K1 to K10, K28, K31, K32, K37, K46, K51, K57 and K60.
-- Evidence tier: stub-verified. Pure Lua, no client.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Game = ns.Game
local copy = ns.Util.deepCopy

local SOUND, LUNKER = 3, 7
local SMALLFISH, NO_PAGE = 6291, 1427 -- Raw Brilliant Smallfish, tier I; a map without a page
assert(not ns.Pages.of(NO_PAGE), "it has a page now: take another map")
local GLIMMER = 3600000 -- units of acc in one Glimmer

-- A Common, Delicate fish of yield 1.0, as ns.CatchRoll gives it, with these fields changed.
local function rolled(over)
  local roll = { item = SMALLFISH, caught = SMALLFISH, bloated = false, unknown = false, home = false, grade = SOUND, w = 50,
    traits = "Bn9GBCABABACAABBDEAAAABBABAA7q", hardy = false, temperament = "Flighty", lunker = false, q = 1, score = 2,
    parts = { { "Sound", 2 } } }
  for k, v in pairs(over or {}) do roll[k] = v end
  return roll
end

-- One catch whose roll is written out. It joins the tank while there is room, and is restocked after that.
local function catch(game, over)
  local real = ns.CatchRoll.roll
  ns.CatchRoll.roll = function() return copy(rolled(over)) end
  local ok, results = pcall(game.Catch, game, { itemID = SMALLFISH, qty = 1, kind = "fish", map = NO_PAGE, ts = 1766600002 })
  ns.CatchRoll.roll = real
  if not ok then error(results, 0) end
  return results[1]
end

-- A game with `n` of that fish in the tank, all new arrivals, and nobody fishing.
local function tank(n)
  local db = Game.newState()
  local game = Game.new(db)
  for _ = 1, n do catch(game) end
  db.clock.fishedAt, db.kinship = nil, {}
  return game, db
end

local function mood(game) return game:View().display[1].mood end

-- `sec` played seconds in one step, under fast: hunger alone needs no more.
local function wait(game, sec) return game:Tick(1, { fast = sec }) end

T.describe("A new arrival that nobody feeds", function()
  -- K4: fed for 20 minutes. K2: peckish for the 60 after that, at half. K3: then it sulks and makes nothing.
  T.it("is Content for 1,200 seconds, peckish for 3,600 and then sulks", function()
    local game, db = tank(1)
    local r = db.aquarium.residents[1]
    local function made() return db.aquarium.chambers.brook.floor * GLIMMER + r.acc end
    game:Tick(1199)
    T.eq(mood(game), "content")
    game:Tick(1)
    T.eq(mood(game), "peckish")
    T.eq(made(), 10 * GLIMMER) -- a third of an hour at 30
    game:Tick(3599)
    T.eq(mood(game), "peckish")
    game:Tick(1)
    T.eq(mood(game), "sulking")
    T.eq(made(), 25 * GLIMMER) -- and an hour at 15
    game:Tick(1)
    T.eq(made(), 25 * GLIMMER)
    T.eq(db.clock.played, 4801)
    T.eq(r.careSec, 4800)
  end)
end)

T.describe("Meals after a reload", function()
  T.it("keeps 232 minutes on the clock and clears 240 as damage", function()
    local _, db = tank(2)
    db.clock.played = 40000
    db.aquarium.residents[1].fedUntil = 40000 + 232 * 60
    db.aquarium.residents[2].fedUntil = 40000 + 240 * 60
    local expected = copy(db)
    expected.aquarium.residents[2].fedUntil = 0
    T.deepEq(Game.repair(db), { "aquarium.residents.2.fedUntil was damaged: now 0" })
    T.deepEq(Game.repair(db), {})
    T.deepEq(db, expected)
    T.eq(Game.new(db):View().display[1].moodLeft, 13920)
  end)
end)

-- K9, K37 and K51. ns.Motes holds the rules: here the wallet takes what they pay.
T.describe("Motes", function()
  -- 30 Glimmer an hour is one mote of 1 every 120 seconds.
  T.it("are told as they are shed, and lie on the floor from then on", function()
    local game, db = tank(2)
    T.deepEq(game:Tick(119).motes, {})
    T.deepEq(game:Tick(1).motes, { { id = 1, from = 1, value = 1 }, { id = 2, from = 2, value = 1 } })
    T.deepEq(game:Tick(1).motes, {})
    T.eq(db.aquarium.chambers.brook.floor, 2)
    T.deepEq(game:Tick(239).motes, { { id = 3, from = 1, value = 1 }, { id = 4, from = 2, value = 1 },
      { id = 5, from = 1, value = 1 }, { id = 6, from = 2, value = 1 } }, "all of a longer step")
  end)

  T.it("pay half as much again for a click within 8 seconds, and nothing after that or twice", function()
    local game, db = tank(4)
    local before = db.wallet.glimmer
    game:Tick(127)
    T.eq(game:Click(1), 1) -- 1.5, and the half waits
    T.eq(game:Click(2), 2)
    T.eq(game:Click(1), nil)
    T.eq(db.wallet.glimmer, before + 3)
    game:Tick(1)
    local saved = copy(db)
    T.eq(game:Click(3), nil)
    T.eq(select("#", game:Click(3)), 1, "a nil of its own, so that it can be passed on")
    T.deepEq(db, saved)
  end)

  T.it("go to the wallet at their plain worth with a sweep, but those still in the water", function()
    local game, db = tank(4)
    local before = db.wallet.glimmer
    game:Tick(240)
    T.eq(game:Sweep(), 4)
    T.eq(db.wallet.glimmer, before + 4)
    T.eq(db.aquarium.chambers.brook.floor, 4)
    T.eq(game:Sweep(), 0)
    T.eq(db.wallet.glimmer, before + 4)
    game:Tick(8)
    T.eq(game:Sweep(), 4)
  end)

  -- living-barrel.md section 3, floor.landed: "what a sweep takes now".
  T.it("have landed, in the view, as far as a sweep takes them", function()
    local game, db = tank(4)
    local function floor() return game:View().floor.glimmer .. " " .. game:View().floor.landed end
    T.eq(floor(), "0 0")
    game:Tick(120)
    T.eq(floor(), "4 0", "all four are falling")
    game:Click(1)
    T.eq(floor(), "3 0")
    T.eq(game:Tick(7).changed, false)
    T.eq(floor(), "3 0")
    T.eq(game:Tick(1).changed, true, "they settle, and the wallet and the floor are as they were")
    T.eq(floor(), "3 3")
    game:Tick(112)
    T.eq(floor(), "7 3")
    T.eq(game:Sweep(), 3)
    T.eq(floor(), "4 0")
    T.eq(Game.new(copy(db)):View().floor.landed, 4, "nothing is in flight after a reload")
  end)
end)

T.describe("A trip", function()
  -- K10: five catches of one species in 30 minutes give 15 % and 25 %. K32: rested hours give half as much again.
  -- 4 fish x 30 an hour x 1.40 x 1.5 = 252.
  T.it("of an hour, with a catch every five minutes, makes 252 Glimmer and uses one rested hour", function()
    local game, db = tank(4)
    for _ = 1, 4 do catch(game) end
    local floor, purse = db.aquarium.chambers.brook, 0
    for _ = 1, 12 do
      catch(game)
      game:FeedAll()
      game:Tick(300)
      purse = purse + game:Sweep()
    end
    local held = floor.floor
    for id = 1, 4 do held = held + db.aquarium.residents[id].acc / GLIMMER end
    T.eq(purse + held, 252)
    T.truthy(purse >= 248, "swept " .. purse)
    T.deepEq(db.rested, { centiHours = 300, sec = 0 })
  end)

  -- K46: a cast or a catch in the last 5 played minutes.
  T.it("lapses 300 seconds after the last cast, and Kinship and rested stop with it", function()
    local game, db = tank(1)
    local r = db.aquarium.residents[1]
    catch(game)
    db.aquarium.residents[2].at = "reserve"
    T.eq(game:Tick(1).fishing, true)
    T.eq(game:Tick(200).fishing, nil)
    game:Cast()
    T.eq(game:Tick(299).fishing, nil, "it went on")
    T.eq(game:View().fishing, true)
    T.eq(game:Tick(1).fishing, false)
    T.eq(game:View().fishing, false)
    T.deepEq(db.rested, { centiHours = 400 - 13, sec = 501 - 13 * 36 })
    local made = r.acc + db.aquarium.chambers.brook.floor * GLIMMER
    T.eq(made, 501 * 48600) -- 30 x 1.08 x 1.5 an hour
    T.eq(game:Tick(100).fishing, nil, "told once")
    T.eq(r.acc + db.aquarium.chambers.brook.floor * GLIMMER, made + 100 * 30000)
    T.deepEq(db.rested, { centiHours = 400 - 13, sec = 501 - 13 * 36 })
    game:Cast()
    T.eq(game:Tick(1).fishing, true)
  end)
end)

-- docs/design/gdd.md:326: "One reminder, at the first peckish fish".
T.describe("The reminder", function()
  T.it("comes with the first fish that turns hungry, and not again until all were fed", function()
    local game = tank(1)
    wait(game, 600)
    catch(game) -- its own meal ends 600 seconds later
    T.eq(wait(game, 599).reminder, false)
    T.eq(game:Tick(1).reminder, true)
    T.eq(game:View().hungry, 1)
    T.eq(game:Tick(210, { fast = 20 }).reminder, false, "neither the second fish nor a sulk is news")
    T.eq(game:View().hungry, 2)
    T.eq(game:FeedAll(), 2)
    T.eq(wait(game, 5399).reminder, false)
    T.eq(game:Tick(1).reminder, true, "a Delicate meal is over")
  end)

  T.it("does not come for a fish that was hungry when the game began, or in the Reserve", function()
    local game, db = tank(2)
    game:Move(2, "reserve")
    wait(game, 1200)
    local again = Game.new(copy(db))
    T.eq(again:Tick(10).reminder, false)
    T.eq(again:View().hungry, 1)
    local other, save = tank(2)
    other:Move(2, "reserve")
    save.aquarium.residents[1].fedUntil = 9000
    T.eq(other:Tick(70, { fast = 20 }).reminder, false)
  end)
end)

-- living-barrel.md section 5, LIVING_CHANGED: "anything the view shows has changed". The seconds left of a mood run down
-- with every second, and a window that shows them counts for itself: they alone are no change.
T.describe("What a second changes in the view", function()
  local function shown(game)
    local view = game:View()
    for _, row in ipairs(view.display) do row.moodLeft = nil end
    return view
  end
  local function same(a, b) return (pcall(T.deepEq, a, b)) end

  T.it("is told, whatever it is", function()
    local game, db = tank(3)
    db.aquarium.residents[2].item, db.aquarium.residents[3].item = 13757, 13757 -- tier V: motes of 4
    db.aquarium.residents[1].fedUntil = 400
    db.rested = { centiHours = 2, sec = 20 }
    catch(game)
    game:Tick(1) -- ends the cast's own news
    local quiet, loud, before = 0, 0, shown(game)
    for i = 2, 440 do
      if i == 310 then -- no room for a mote of 4
        db.aquarium.chambers.brook.floor = before.floor.cap - 1
        before = shown(game)
      end
      local told, after = game:Tick(1).changed, shown(game)
      local differs = not same(before, after)
      if differs then loud = loud + 1 else quiet = quiet + 1 end
      T.eq(told, differs, "second " .. i)
      before = after
    end
    T.truthy(loud >= 10 and quiet > 400, loud .. " and " .. quiet)
  end)

  T.it("is told when Kinship runs down in the middle of a trip", function()
    local game, db = tank(1)
    catch(game)
    db.aquarium.residents[2], db.rested.centiHours = nil, 0 -- no rested hundredth ends in the same second
    for _ = 1, 6 do
      game:Tick(299)
      game:Cast()
      game:FeedAll()
    end
    T.near(game:View().display[1].perHour, 32.4)
    local told = {}
    for second = 1795, 1805 do
      if game:Tick(1).changed then told[#told + 1] = second end
    end
    T.deepEq(told, { 1800 }, "30 minutes after the catch")
    T.eq(game:View().display[1].perHour, 30)
  end)
end)

-- docs/design/pitches/living-tank.md:242: "/aquarium fast runs the care clock x20, so peckish and sulking show up inside 15
-- minutes". docs/design/living-barrel.md section 6: production, rested hours and motes in flight stay at real speed.
T.describe("A second at 20 times", function()
  local FAST = { fast = 20 }

  T.it("runs hunger, making up and care, and makes what a real second makes", function()
    local game, db = tank(1)
    local r, floor = db.aquarium.residents[1], db.aquarium.chambers.brook
    local function made() return floor.floor * GLIMMER + r.acc end
    T.eq(game:View().fast, false)
    game:Tick(59, FAST)
    T.eq(mood(game), "content")
    T.eq(game:Tick(1, FAST).reminder, true)
    T.eq(mood(game), "peckish")
    T.eq(game:View().fast, true)
    T.eq(made(), 60 * 30000)
    game:Tick(179, FAST)
    T.eq(mood(game), "peckish")
    T.eq(r.careSec, 239 * 20)
    game:Tick(1, FAST)
    T.eq(mood(game), "sulking")
    T.eq(made(), 60 * 30000 + 180 * 15000)
    T.eq(db.clock.played, 4800)
    T.eq(db.clock.fastSec, 4560)
    T.eq(r.careSec, 4800)
    game:Tick(10, FAST)
    T.eq(r.careSec, 4800, "a sulk is no care")
    T.eq(made(), 60 * 30000 + 180 * 15000)
    T.eq(game:FeedAll(), 1)
    T.eq(mood(game), "making")
    game:Tick(45, FAST)
    T.eq(mood(game), "content")
    T.eq(made(), 60 * 30000 + 180 * 15000 + 45 * 15000)
    T.eq(game:Tick(1, FAST).changed, false)
    T.eq(game:Tick(1).changed, true, "the view says that it is not fast any more")
    T.eq(game:View().fast, false)
    game:Tick(1, { fast = 2 })
    T.eq(game:View().fast, true)
  end)

  -- K28 pays 10 XP for feeding in a played hour, and fast brings that hour round in three minutes. K106: the XP would become
  -- Glimmer, as the purse of a level.
  T.it("feeds for nothing, and a meal pays again once a second has passed at real speed", function()
    local game, db = tank(1)
    db.keeper.level, db.keeper.xp, db.keeper.total = 1, 64, 64 -- a point short of level 2
    local keeper = copy(db.keeper)
    local purse = db.wallet.glimmer
    game:Tick(60, FAST)
    local fed, xp, levels = game:FeedAll()
    T.eq(fed .. " " .. xp .. " " .. #levels, "1 0 0")
    T.eq(mood(game), "content")
    T.deepEq(db.keeper, keeper)
    T.eq(db.wallet.glimmer, purse)
    game:Tick(270, FAST) -- the 90 minutes of a Delicate meal
    game:Tick(1)
    fed, xp, levels = game:FeedAll()
    T.eq(fed .. " " .. xp .. " " .. #levels, "1 1 1")
    T.eq(db.wallet.glimmer, purse + 20)
  end)

  T.it("runs the five minutes of a cast and Kinship's thirty, but neither rested hours nor a mote's eight seconds", function()
    local game, db = tank(4)
    catch(game)
    T.eq(game:Tick(14, FAST).fishing, true)
    T.eq(game:Tick(1, FAST).fishing, false) -- 300 played seconds
    T.deepEq(db.rested, { centiHours = 400, sec = 15 })
    game:Cast()
    T.eq(game:Tick(16, FAST).fishing, false, "begun and lapsed in one step: the last of it is told")
    game:Tick(58, FAST) -- 1,780 played seconds
    game:Cast()
    local r = db.aquarium.residents[1]
    local before = r.acc
    game:Tick(1, FAST)
    T.eq(r.acc - before, 24300, "peckish, at 1.08 for the catch and 1.5 for rested")
    before = r.acc
    game:Tick(1, FAST)
    T.eq(r.acc - before, 22500, "30 minutes after the catch")

    local other, save = tank(1)
    save.aquarium.residents[1].acc = GLIMMER - 30000
    T.eq(#other:Tick(1, FAST).motes, 1)
    other:Tick(7, FAST)
    T.eq(other:Click(1), 1)
  end)
end)

-- A trip that is under way: four fish that arrived at different times, one in the Reserve, motes on the floor and in the
-- water, half a rested hundredth, and Kinship that is running out.
local function underWay()
  local game, db = tank(2)
  wait(game, 700)
  catch(game, { item = 6303, grade = LUNKER, q = 4, lunker = true })
  catch(game)
  game:Move(2, "reserve")
  wait(game, 610)
  game:FeedAll()
  game:Cast()
  game:Tick(119)
  local mote
  for _ = 1, 120 do mote = mote or game:Tick(1).motes[1] end
  T.truthy(game:Click(mote.id), "one that is still in the water")
  return game, db
end

-- Runs it on, with a cast at once and one after 350 seconds, and returns all that the steps told.
local function run(game, sec, size, opts)
  local told = { motes = {}, fishing = {}, reminders = 0 }
  for at = 0, sec - size, size do
    if at == 0 or at == 350 then game:Cast() end
    local out = game:Tick(size, opts)
    for _, mote in ipairs(out.motes) do told.motes[#told.motes + 1] = mote.from .. ":" .. mote.value end
    if out.fishing ~= nil then told.fishing[#told.fishing + 1] = out.fishing end
    if out.reminder then told.reminders = told.reminders + 1 end
  end
  return told
end

T.describe("Time", function()
  T.it("comes to the same in steps of one second and of five", function()
    for _, opts in ipairs({ {}, { fast = 20 } }) do
      -- After 20 seconds there are motes in the water that were shed before the last five, and after 400 there are none.
      for sec, inWater in pairs({ [20] = true, [400] = false }) do
        local one, a = underWay()
        local five, b = underWay()
        T.deepEq(run(five, sec, 5, opts), run(one, sec, 1, opts))
        T.deepEq(b, a)
        T.eq(five:Sweep(), one:Sweep(), "as many are still in the water after " .. sec)
        T.eq(a.aquarium.chambers.brook.floor > 0, inWater, sec .. " seconds")
        for id = 1, 30 do T.eq(five:Click(id), one:Click(id), "mote " .. id .. " after " .. sec) end
      end
    end
  end)

  T.it("goes on alike after a reload in the middle of a trip", function()
    local game, db = underWay()
    local saved = copy(db)
    local again = Game.new(saved)
    T.deepEq(again:View(), game:View())
    local told = run(game, 600, 1)
    T.deepEq(told.fishing, { false, true })
    T.deepEq(run(again, 600, 1), told)
    T.deepEq(saved, db)
  end)

  -- docs/design/owner-forks.md#decided-afk-choice-2026-12-07: "pause the tank, as a logout does".
  T.it("does not pass by itself: a pause is only told, and nothing is made up for afterwards", function()
    local game, db = underWay()
    local before = copy(db)
    T.eq(game:View().paused, nil)
    T.eq(game:SetPaused("away"), true)
    T.eq(game:View().paused, "away")
    T.eq(game:View(1766700000).paused, "away")
    T.deepEq(db, before)
    game:SetPaused(nil)
    T.eq(game:View().paused, nil)
    game:Tick(1)
    T.eq(db.clock.played, before.clock.played + 1)
    T.deepEq(game:Tick(0), { motes = {}, reminder = false, changed = false })
    T.eq(db.clock.played, before.clock.played + 1)
  end)

  T.it("leaves a fish in the Reserve as it is", function()
    local game, db = tank(2)
    db.aquarium.residents[2].acc = 5
    game:Move(2, "reserve")
    local before = copy(db.aquarium.residents[2])
    local motes = game:Tick(1300).motes
    game:FeedAll()
    wait(game, 5000)
    T.deepEq(db.aquarium.residents[2], before)
    for _, mote in ipairs(motes) do T.eq(mote.from, 1) end
    T.eq(#motes, 10)
  end)

  T.it("counts the server's days, and those that a test adds", function()
    local game, db = tank(0)
    T.eq(game:SetDay(20447), true)
    T.eq(ns.Clock.day(db.clock), 20447)
    T.eq(game:NextDay(), true)
    game:NextDay()
    game:SetDay(20448)
    T.eq(ns.Clock.day(db.clock), 20450)
    T.eq(db.clock.serverDay, 20448)
  end)
end)

-- docs/design/living-barrel.md section 4: "An action returns true, or nil and a short reason key." The rules are their
-- modules'. What is new here is what they pay, and that a refused one leaves the save as it was.
T.describe("An action", function()
  local function refused(game, db, why, name, ...)
    local before = copy(db)
    local ok, reason = game[name](game, ...)
    T.eq(ok, nil, name)
    T.eq(reason, why, name)
    T.deepEq(db, before, name)
  end

  -- K28: 1 XP a click, 10 in a played hour. K101, K106: level 2 costs 65 XP and brings 20 Glimmer.
  T.it("Feed all: feeds the hungry, and pays 1 XP and the purse of a level that comes", function()
    local game, db = tank(3)
    db.aquarium.residents[2].traits = "Bn9GBBBBAAACABABEEABAACCAAAAci" -- a Hardy fish (tests/test_catchroll.lua)
    game:Move(3, "reserve")
    local fed, xp, levels = game:FeedAll()
    T.eq(fed .. " " .. xp .. " " .. #levels, "0 0 0")
    wait(game, 1199)
    game:Tick(1) -- at real speed: a meal under fast pays nothing
    db.keeper = { level = 1, xp = 64, total = 64 }
    local before = db.wallet.glimmer
    fed, xp, levels = game:FeedAll()
    T.eq(fed .. " " .. xp, "2 1")
    T.deepEq(levels, { { level = 2, purse = 20, reward = "naming your residents" } })
    T.deepEq(db.keeper, { level = 2, xp = 0, total = 65 })
    T.eq(db.wallet.glimmer, before + 20)
    T.deepEq(db.counts, { live = 3, feedHour = 0, feedXP = 1 })
    T.eq(db.aquarium.residents[1].fedUntil, 1200 + 90 * 60)
    T.eq(db.aquarium.residents[2].fedUntil, 1200 + 150 * 60)
    T.eq(db.aquarium.residents[3].fedUntil, 1200, "in the Reserve")
    db.aquarium.residents[1].fedUntil, db.counts.feedXP = 0, 10
    fed, xp, levels = game:FeedAll()
    T.eq(fed .. " " .. xp .. " " .. #levels, "1 0 0")
  end)

  -- K26: the Banded Cask costs 300, and the Glass Tank opens at Keeper 4.
  T.it("Buy: pays for the next frame", function()
    local game, db = tank(0)
    db.wallet.glimmer = 299
    refused(game, db, "glimmer", "Buy")
    db.wallet.glimmer = 1300
    T.eq(game:Buy(), true)
    T.eq(db.wallet.glimmer, 1000)
    T.eq(game:View().chamber.capacity, 6)
    refused(game, db, "keeper", "Buy")
    db.keeper.level = 4
    T.eq(game:Buy(), true)
    db.aquarium.chambers.brook.level = 5
    refused(game, db, "max", "Buy")
  end)

  -- living-barrel.md section 6: "A fish that enters the tank from the Reserve is a new arrival (fed for 20 played minutes)."
  T.it("Move: a fish keeps what it has made, and comes back as a new arrival", function()
    local game, db = tank(4)
    wait(game, 5000)
    local r = db.aquarium.residents[2]
    r.acc = 77
    T.eq(game:Move(2, "reserve"), true)
    T.eq(r.at .. " " .. r.acc .. " " .. r.fedUntil, "reserve 77 1200")
    refused(game, db, "there", "Move", 2, "reserve")
    refused(game, db, "gone", "Move", 9, "reserve")
    refused(game, db, "full", "Move", 1, "nursery")
    T.eq(game:Move(2, "brook"), true)
    T.eq(r.at .. " " .. r.acc .. " " .. r.fedUntil, "brook 77 6200")
    game:Move(2, "reserve")
    catch(game)
    refused(game, db, "full", "Move", 2, "brook")
  end)

  T.it("Swap: the one that comes in is a new arrival, and the one that goes keeps what it has made", function()
    local game, db = tank(4)
    game:Move(1, "reserve")
    catch(game) -- a full tank
    wait(game, 5000)
    local into, out = db.aquarium.residents[1], db.aquarium.residents[2]
    into.acc, out.acc = 11, 22
    refused(game, db, "gone", "Swap", 9, 2)
    refused(game, db, "there", "Swap", 2, 1)
    T.eq(game:Swap(1, 2), true)
    T.eq(into.at .. " " .. into.acc .. " " .. into.fedUntil, "brook 11 6200")
    T.eq(out.at .. " " .. out.acc .. " " .. out.fedUntil, "reserve 22 1200")
  end)

  -- K57: names from level 2.
  T.it("Rename: from level 2 on", function()
    local game, db = tank(1)
    refused(game, db, "keeper", "Rename", 1, "Ondra")
    db.keeper.level = 2
    refused(game, db, "gone", "Rename", 7, "Ondra")
    refused(game, db, "bad", "Rename", 1, "a name that is far too long")
    T.eq(game:Rename(1, "Ondra"), true)
    T.eq(game:View().display[1].name, "Ondra")
    T.eq(game:Rename(1, ""), true)
    T.eq(game:View().display[1].name, nil)
  end)

  -- K60: "a 24 h undo, then a pedigree stub". K44 keeps the stubs. Times are the server's.
  T.it("Release: a day to bring the fish back, and then one row of its pedigree", function()
    local game, db = tank(3)
    local aq, pedigree = db.aquarium, db.logs.pedigree
    refused(game, db, "gone", "Release", 9, 1000)
    local first = copy(aq.residents[1])
    T.eq(game:Release(1, 1000), true)
    T.deepEq(aq.released, { { id = 1, r = first, at = 1000 } })
    T.eq(aq.residents[1], nil)
    game:Release(2, 1000 + 86399)
    T.eq(#pedigree, 0, "a second is left")
    refused(game, db, "gone", "Release", 9, 1000 + 86400)
    game:Release(3, 1000 + 86400)
    T.deepEq(pedigree, { "6291;3;50;1;1;1000" })
    T.eq(#aq.released, 2)
    T.eq(game:Expire(1000 + 86400 + 86398), true)
    T.eq(#pedigree, 1)
    T.eq(game:Expire(1000 + 86400 + 86399), true)
    T.deepEq(pedigree, { "6291;3;50;1;1;1000", "6291;3;50;1;2;87399" })
    T.eq(#aq.released, 1)
  end)

  T.it("Release and Expire: let no fish go while nobody knows the time", function()
    for _, unknown in ipairs({ 0, false }) do -- false: nil
      local game, db = tank(2)
      game:Release(1, unknown or nil)
      game:Expire(unknown or nil)
      T.eq(db.aquarium.released[1].at, 0)
      game:Release(2, 5000)
      T.eq(db.aquarium.released[1].at, 5000, "its day begins with the first known time")
      game:Expire(unknown or nil)
      T.eq(#db.aquarium.released, 2)
      game:Expire(5000 + 86400)
      T.eq(#db.logs.pedigree, 2)
    end
  end)

  T.it("Undo: brings the fish back as it was, or as a new arrival when it lived in the Reserve", function()
    local game, db = tank(4)
    local aq = db.aquarium
    game:Move(2, "reserve")
    local first, second = aq.residents[1], aq.residents[2]
    first.acc, second.acc = 11, 22
    game:Release(1, 1000)
    game:Release(2, 1000)
    wait(game, 700)
    refused(game, db, "gone", "Undo", 3, 1000)
    refused(game, db, "late", "Undo", 1, 1000 + 86400)
    T.eq(game:Undo(1, 1000 + 86399), true)
    T.eq(first.at .. " " .. first.acc .. " " .. first.fedUntil, "brook 11 1200")
    T.eq(aq.residents[1], first)
    aq.reserve.slots = 0
    T.eq(game:Undo(2), true)
    T.eq(second.at .. " " .. second.acc .. " " .. second.fedUntil, "brook 22 1900")
    game:Release(2, 1000)
    catch(game)
    refused(game, db, "full", "Undo", 2, 1000)
    aq.reserve.slots = 1
    T.eq(game:Undo(2, 1000), true)
    T.eq(second.at .. " " .. second.fedUntil, "reserve 1900")
  end)
end)

T.describe("Clicking into a nearly full wallet", function()
  T.it("leaves the unpaid part of a click on the floor for a later sweep", function()
    local game, db = tank(2)
    game:Tick(120)
    db.wallet.glimmer = 2 ^ 53 - 3
    T.eq(game:Click(1), 1)
    T.eq(game:Click(2), 1)
    T.eq(game:View().floor.landed, 1)
    T.truthy(ns.Path.pay(db, 1))
    T.eq(game:Sweep(), 1)
  end)
end)
