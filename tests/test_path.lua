-- Keeper's Path through the game and Living. Stub-verified. keepers-path.md sections 4.1, 4.4 and 4.5.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local Path, Game = ns.Path, ns.Game

local function account()
  local db = Game.newState()
  db.seed = 77
  return db
end

T.describe("Levels and the Wayfarer bank", function()
  T.it("pays all five purses, grants two points and opens one choice in a single award", function()
    local db = account()
    db.wallet.glimmer = 11
    local levels = Path.gain(db, 700)
    local purses = {}
    for i, row in ipairs(levels) do purses[i] = row.purse end
    T.deepEq(purses, { 20, 30, 40, 50, 60 })
    T.eq(db.wallet.glimmer, 211)
    local view = Game.new(db):View().keeper
    T.eq(view.points, 2)
    T.deepEq(view.waiting, { 5 })
    T.eq(db.keeper.offers[5].p, 500)
  end)
end)

T.describe("One saved catch", function()
  T.it("draws per unit and opens the seeded choice with the purse, all or nothing", function()
    local db = account()
    ns.Keeper.add(db.keeper, 454) -- one short of Keeper 5
    db.keeper.bank = 4
    local game, before = Game.new(db), ns.Util.deepCopy(db)
    local ev = { itemID = 6455, kind = "junk", qty = 2 } -- Old Wagonwheel, Data/Catalog.lua
    local log, calls = ns.Log.add, 0
    ns.Log.add = function(...)
      calls = calls + 1
      if calls == 2 then error("last row") end
      return log(...)
    end
    local ok, err = pcall(game.Catch, game, ev)
    ns.Log.add = log
    T.falsy(ok)
    T.truthy(err:find("last row"))
    T.deepEq(db, before)

    local first, last = unpack(game:Catch(ev))
    T.deepEq({ first.banked, first.xp, last.banked, last.xp, db.keeper.bank }, { 3, 6, 1, 4, 0 })
    T.deepEq({ first.glimmer, last.glimmer, db.wallet.glimmer, db.keeper.total }, { 56, 6, 62, 464 })
    local same = account()
    Path.gain(same, 455)
    T.deepEq(db.keeper.offers, same.keeper.offers)
  end)
end)

T.describe("XP away from the bobber", function()
  T.it("opens the same offer and pays once for feeding or a Fishing gain, leaving the bank alone", function()
    for _, source in ipairs({ "meal", "skill" }) do
      local db = account()
      local game = Game.new(db)
      if source == "meal" then
        game:Catch({ itemID = 6291, kind = "fish" }) -- Raw Brilliant Smallfish
        db.aquarium.residents[1].fedUntil = 0
      else
        game:Skills({ fishing = 21 }, true)
      end
      ns.Keeper.add(db.keeper, 454 - db.keeper.total)
      db.keeper.bank = 10
      local before = db.wallet.glimmer
      if source == "meal" then game:FeedAll() else game:Skills({ fishing = 22 }, false) end
      T.deepEq({ db.wallet.glimmer - before, db.keeper.bank, game:View().keeper.waiting }, { 50, 10, { 5 } }, source)
    end
  end)
end)

-- Seed 1 has stall, stall, respec and food at the first four milestones when Cooking is known.
local function playing(xp)
  local client = W.boot((W.new()))
  local db = client.game.db
  db.seed, db.keeper.skills.cooking = 1, 1
  client.Path.gain(db, xp)
  return client, db, client.Living
end

T.describe("The choice is final", function()
  T.it("delivers each option exactly once, including a second copy of a piece bought while waiting", function()
    local client, db, living = playing(200000)
    local piece = db.keeper.offers[5].k
    client.Path.give(db, piece)
    local changes = 0
    client.bus:On("LIVING_CHANGED", function() changes = changes + 1 end)
    local function take(level, kind)
      T.truthy(living.ClaimOffer(level, kind))
      T.deepEq({ living.ClaimOffer(level, "purse") }, { nil, "taken" })
    end
    take(5, "keepsake")
    take(10, "provision")
    take(15, "provision")
    take(20, "provision")
    take(25, "purse")
    T.eq(db.aquarium.decor[piece], 2)
    T.deepEq(db.keeper.free, { respec = 1, stall = { 1000 } })
    T.eq(db.food.stock, 3)
    T.eq(db.wallet.glimmer, 12740 + 2500)
    T.eq(changes, 5)
    T.deepEq(living.View().keeper.waiting, { 30, 35, 40, 45, 50 })
  end)
end)

T.describe("A price in Glimmer", function()
  T.it("refuses an invalid or unaffordable price without touching the wallet and takes exact change", function()
    local db = account()
    db.wallet.glimmer = 10
    for _, cost in ipairs({ 11, -1, 0.5 }) do
      T.deepEq({ Path.pay(db, cost) }, { nil, "glimmer" })
    end
    T.eq(db.wallet.glimmer, 10)
    T.truthy(Path.pay(db, 10))
    T.truthy(Path.pay(db, 0))
    T.eq(db.wallet.glimmer, 0)
  end)
end)

T.describe("Wearing a rank", function()
  T.it("lists earned titles, permits taking one off and preserves an unknown saved key", function()
    local client, db, living = playing(2115)
    local titles = living.Titles()
    T.deepEq(titles, { { key = "rank:1", level = 1, text = "Apprentice Keeper %s" },
      { key = "rank:10", level = 10, text = "Journeyman Keeper %s" } })
    T.truthy(living.Wear(titles[2].key))
    titles[2].key = "rank:50"
    T.deepEq({ living.Wear(titles[2].key) }, { nil, "title" })
    T.eq(living.View().keeper.title, "rank:10")
    T.truthy(living.Wear(nil))
    T.eq(db.keeper.title, nil)
    db.keeper.title = "unknown"
    T.eq(living.View().keeper.title, nil)
    T.eq(db.keeper.title, "unknown")
    client.Path.gain(db, 200000)
    titles = living.Titles()
    T.eq(#titles, 6)
    T.eq(titles[5].text, "Master Keeper %s")
    T.eq(titles[6].text, "Grand Keeper %s")
    T.truthy(living.Wear("rank:50"))
    T.eq(living.View().keeper.title, "rank:50")
  end)
end)

T.describe("Reading the Path", function()
  T.it("previews all levels and returns fresh choices with their names, icons and values", function()
    local _, db, living = playing(455)
    local cards = living.Path()
    T.eq(#cards, 49)
    T.deepEq({ cards[1].level, cards[1].purse, cards[1].reward }, { 2, 20, "naming your residents" })
    T.deepEq({ cards[4].reached, cards[5].reached, cards[49].level, cards[49].milestone }, { true, false, 50, true })
    T.truthy(cards[9].reward:find("arrives with R6", 1, true))
    T.eq(cards[9].offer, nil)
    local offer = cards[4].offer
    local piece, purse, credit = unpack(offer.options)
    T.deepEq({ piece.kind, piece.id, piece.icon }, { "keepsake", offer.k, ns.DecorData.byID[offer.k].icon })
    T.truthy(piece.name and piece.name ~= "")
    T.deepEq({ purse.kind, purse.amount, credit.kind, credit.id, credit.amount },
      { "purse", 500, "provision", "stall", 500 })
    T.truthy(purse.name and purse.icon and credit.name and credit.icon)
    offer.taken, offer.p, piece.id = "k", 1, 0
    T.eq(db.keeper.offers[5].p, 500)
    T.truthy(living.ClaimOffer(5, "purse"))
    T.eq(living.Path()[4].offer.taken, "p")
    T.eq(living.Path()[4].offer.options[1].id, offer.k)
  end)
end)

T.describe("An action with a level", function()
  T.it("announces the saved level and its choice before the redraw", function()
    local client, _, living = playing(454)
    -- A stand-in for the first action with a level reward, before orders and Feats ship.
    function client.game:Buy()
      local levels = client.Path.gain(self.db, 1)
      return true, levels
    end
    local seen = {}
    client.bus:On("LIVING_LEVELS", function(levels)
      seen[#seen + 1] = { levels[1].level, living.View().glimmer, living.View().keeper.waiting }
    end)
    client.bus:On("LIVING_CHANGED", function() seen[#seen + 1] = "changed" end)
    T.truthy(living.Buy())
    T.deepEq(seen, { { 5, 140, { 5 } }, "changed" })
  end)
end)

T.describe("What can be offered", function()
  T.it("keeps three choices even when the player owns every piece and has no Cooking", function()
    local db = account()
    db.seed = 1
    local pool = ns.Stall.pool(ns.DecorData, ns.KeeperPath.shipped)
    for _, piece in ipairs(pool) do Path.give(db, piece.id) end
    local free = pool[1].id
    db.aquarium.decor[free] = 0
    Path.gain(db, 455)
    T.eq(db.keeper.offers[5].k, free)
    Path.give(db, free)
    Path.gain(db, 200000)
    local held = {}
    for _, level in ipairs(ns.Offers.MILESTONES) do
      local offer = db.keeper.offers[level]
      T.truthy(offer.k and not held[offer.k] and db.aquarium.decor[offer.k] == 1)
      T.truthy(offer.p and (offer.v == "stall" or offer.v == "respec"))
      held[offer.k] = true
    end
    local before = ns.Util.deepCopy(db.keeper.offers)
    db.keeper.skills.cooking = 300
    Path.openEarned(db)
    T.deepEq(db.keeper.offers, before)
  end)

  T.it("shows only surviving options without consuming a damaged choice", function()
    local _, db, living = playing(455)
    db.keeper.offers[5].k = nil
    local options = living.Path()[4].offer.options
    T.deepEq({ #options, options[1].kind, options[2].kind }, { 2, "purse", "provision" })
    T.deepEq({ living.ClaimOffer(5, "keepsake") }, { nil, "absent" })
    db.keeper.offers[5].v = nil
    T.deepEq({ living.ClaimOffer(5, "provision") }, { nil, "absent" })
    T.truthy(living.ClaimOffer(5, "purse"))
  end)

  T.it("leaves the bank and choices alone in Living Barrel", function()
    local old = W.loadAddon((W.new()))
    old.KeeperPath.shipped = 1
    local db = old.Game.newState()
    db.seed, db.keeper.bank = 1, 20
    old.Keeper.add(db.keeper, 454)
    local out = old.Game.new(db):Catch({ kind = "other" })[1]
    T.deepEq({ out.xp, db.keeper.level, db.keeper.bank, db.keeper.offers }, { 3, 5, 20, {} })
  end)

  T.it("claims and wears on the temporary game when the character save is newer", function()
    local _, db = playing(455)
    local before = ns.Util.deepCopy(db)
    local client = W.boot((W.new()), { AzerothAquariumDB = db, AzerothAquariumCharDB = { schema = 4 } })
    T.truthy(client.readOnly)
    T.truthy(client.Living.ClaimOffer(5, "purse"))
    T.truthy(client.Living.Wear("rank:1"))
    T.eq(client.Living.View().glimmer, before.wallet.glimmer + 500)
    T.deepEq(db, before)
  end)
end)

T.describe("A full wallet", function()
  local limit = 2 ^ 53 - 1
  T.it("reports only the part of the purse and catch that fits, even across a stack", function()
    local db = account()
    db.wallet.glimmer = limit - 22
    ns.Keeper.add(db.keeper, 64)
    local first, last = unpack(Game.new(db):Catch({ kind = "junk", itemID = 6455, qty = 2 }))
    T.deepEq({ first.levels[1].purse, first.glimmer, last.glimmer }, { 20, 22, 0 })
    Game.repair(db)
    T.eq(db.wallet.glimmer, limit)
  end)

  T.it("reports a partial level purse and keeps the balance after claiming a choice", function()
    local client, db, living = playing(454)
    db.wallet.glimmer = limit - 7
    local levels, paid = client.Path.gain(db, 1)
    T.deepEq({ levels[1].purse, paid }, { 7, 7 })
    db.wallet.glimmer = limit - 500
    T.truthy(living.ClaimOffer(5, "purse"))
    client.Game.repair(db)
    T.eq(db.wallet.glimmer, limit)
  end)
end)

T.describe("A reward that cannot fit", function()
  T.it("leaves the choice open until it can be delivered in full", function()
    local _, db, living = playing(200000)
    local limit = 2 ^ 53 - 1
    db.wallet.glimmer, db.keeper.free.respec, db.food.stock = limit - 499, limit, limit - 2
    db.aquarium.decor[db.keeper.offers[10].k] = limit
    local before = ns.Util.deepCopy(db)
    for i, kind in ipairs({ "purse", "keepsake", "provision", "provision" }) do
      T.deepEq({ living.ClaimOffer(i * 5, kind) }, { nil, "full" })
    end
    T.deepEq(db, before)
  end)
end)

T.describe("A temporary tank without a seed", function()
  T.it("opens old and new choices without writing a seed or an award into either save", function()
    local _, db = playing(2114)
    db.seed, db.keeper.offers = 0, {}
    local saved = { AzerothAquariumDB = db, AzerothAquariumCharDB = { schema = 4 } }
    local before = ns.Util.deepCopy(saved)
    local env, ctl = W.new()
    ctl.serverTime, ctl.untilReset, ctl.untilWeek = 1795000000, 3200, 3200
    local client = W.boot(env, saved)
    ctl.fire("PLAYER_ENTERING_WORLD", true, false)
    T.deepEq(client.Living.View().keeper.waiting, { 5 })
    T.truthy(client.Living.ClaimOffer(5, "purse"))
    client.bus:Emit("CATCH_CONFIRMED", { itemID = 6455, qty = 1 })
    T.deepEq(client.Living.View().keeper.waiting, { 10 })
    T.eq(client.game.db.seed, 0)
    T.deepEq(saved, before)
  end)
end)

T.describe("At the limit of the saved counters", function()
  T.it("keeps a capped Keeper readable after another award", function()
    local db = account()
    Path.gain(db, 2 ^ 53 - 1)
    Game.new(db):Catch({ kind = "other" })
    T.deepEq(Game.repair(db), {})
    T.eq(db.keeper.total, 2 ^ 53 - 1)
  end)

  T.it("leaves uncollected Glimmer on the floor when the wallet fills", function()
    local db = account()
    local floor = db.aquarium.chambers.brook
    db.wallet.glimmer, floor.floor = 2 ^ 53 - 3, 7
    local game = Game.new(db)
    T.eq(game:Sweep(), 2)
    T.eq(game:Sweep(), 0)
    T.eq(floor.floor, 5)
  end)
end)

T.describe("The last room for XP", function()
  T.it("credits direct XP first and keeps any unmatched balance for another catch", function()
    local limit = 2 ^ 53 - 1
    for _, room in ipairs({ 0, 2, 3, 4, 6 }) do
      local db = account()
      Path.gain(db, limit - room)
      db.keeper.bank = 3
      local out = Game.new(db):Catch({ kind = "junk", itemID = 6455 })[1]
      local match = math.max(0, room - 3)
      T.deepEq({ out.xp, out.banked, db.keeper.bank, db.keeper.total }, { room, match, 3 - match, limit })
    end
  end)
end)
