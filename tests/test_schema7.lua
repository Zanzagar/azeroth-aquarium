-- Keeper's Path save contract (living-barrel.md section 11). Stub-verified through the full addon.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Game, copy = ns.Game, ns.Util.deepCopy

T.describe("The Keeper's Path save", function()
  T.it("replaces one lost field without granting anything or disturbing the others", function()
    local fresh = Game.newState()
    for _, path in ipairs({ "keeper.talents", "keeper.offers", "keeper.skills", "keeper.free", "keeper.free.stall",
      "aquarium.decor", "aquarium.companions", "codex.finds", "codex.coins", "codex.trophies",
      "orders.daily", "orders.weekly", "food.active", "stall.rows", "feats.earned" }) do
      for _, bad in ipairs({ false, 5 }) do
        local db = copy(fresh)
        local t = db
        for key in path:gmatch("(%w+)%.") do t = t[key] end
        t[path:match("%w+$")] = bad or nil
        local notes = Game.repair(db)
        T.eq(#notes, 1, path)
        T.truthy(notes[1]:find(path, 1, true), notes[1])
        T.deepEq(db, fresh, path)
        T.deepEq(Game.repair(db), {}, path)
      end
    end
  end)

  T.it("keeps earned credits and both skill records and clears an invalid build without spending them", function()
    local db = Game.newState()
    local k = db.keeper
    k.skills, k.free = { fishing = 400, cooking = 300 }, { respec = 2, stall = { 120, 80 } }
    k.title, k.respecFeeAt, db.clock.lastResting = ns.FeatsData.titles()[1].key, 20, true
    local original = copy(db)
    k.talents = { unknown = 1 }
    T.eq(#Game.repair(db), 1)
    T.deepEq(db, original)
    T.deepEq(Game.repair(db), {})
    k.free.respec, k.free.stall, k.respecFeeAt = -1, { 120, -9, [4] = 80 }, 1.5
    k.skills.cooking, k.title, db.clock.lastResting = 0, 1, false
    local notes = table.concat(Game.repair(db), " ")
    for _, name in ipairs({ "free.respec", "free.stall", "keeper.respecFeeAt", "skills.cooking", "keeper.title",
      "clock.lastResting" }) do T.truthy(notes:find(name, 1, true), name) end
    original.keeper.free.respec, original.keeper.respecFeeAt = 0, 0
    original.keeper.skills.cooking, original.keeper.title, original.clock.lastResting = nil, nil, nil
    T.deepEq(db, original)
    T.deepEq(Game.repair(db), {})
  end)

  T.it("reads Brookwater even when a later chamber holds no record", function()
    local db = Game.newState()
    db.aquarium.chambers.saltreach = 5
    local expected = copy(db)
    T.deepEq(Game.repair(db), {})
    T.deepEq(db, expected)
  end)

  T.it("ends food with a lost played clock and keeps the lifetime count", function()
    local db = Game.newState()
    db.food.active.brook, db.food.dishes = { id = "fed", till = 1000 }, 23
    db.clock.played = nil
    T.eq(#Game.repair(db), 2)
    T.deepEq(db.food.active, {})
    T.eq(db.food.dishes, 23)
  end)
end)

T.describe("Rewards after repairing the clock and Keeper level", function()
  local function saved()
    local db = Game.newState()
    ns.Keeper.add(db.keeper, 455) -- Keeper 5
    return db
  end

  T.it("keeps the purse but drops a postcard from an unclaimed offer", function()
    local db = saved()
    local offers = db.keeper.offers
    offers[5] = { k = 190677, p = 500, v = "food" } -- Data/Decor.lua, Westfall, from postcards in rung 7
    Game.repair(db)
    T.deepEq(offers[5], { p = 500, v = "food" })
    T.eq(ns.Offers.claim(offers, 5, "keepsake"), nil)
    offers[5].k = 189093 -- Data/Decor.lua, the stall's fishing pole
    T.deepEq(Game.repair(db), {})
    T.eq(offers[5].k, 189093)
  end)

  T.it("offers nothing above the restored level and remembers prior claims", function()
    local db = saved()
    local offers = db.keeper.offers
    db.keeper.level = 999
    offers[5], offers[50], offers[10] = { p = 500, v = "food" }, {}, { p = 1000, taken = "p" }
    Game.repair(db)
    T.deepEq(ns.Offers.waiting(offers), { 5 })
    T.eq(ns.Offers.claim(offers, 50, "purse"), nil)
    T.eq(offers[10].taken, "p")
    T.deepEq(Game.repair(db), {})
  end)

  T.it("repairs a malformed false key even when it is the only key", function()
    local db = saved()
    db.keeper.offers[false] = {}
    Game.repair(db)
    T.deepEq(db.keeper.offers, {})
  end)

  T.it("dates prior usage when a clock became available before the next deposit", function()
    local db = saved()
    ns.Bank.kill(db.keeper, 0, 1000, 990001, true)
    db.clock.serverWeek = 7
    Game.repair(db)
    T.eq(ns.Bank.kill(db.keeper, 8, 1000, 990001, true), 60)
    T.deepEq(Game.repair(db), {})
  end)

  T.it("renews a damaged week when the saved clock proves it has ended", function()
    local db = saved()
    db.clock.serverWeek = 7
    db.keeper.bankWeek.week, db.keeper.bankWeek.quests = nil, 25
    Game.repair(db)
    T.eq(ns.Bank.quest(db.keeper, 8, 1000), 12)
  end)
end)
