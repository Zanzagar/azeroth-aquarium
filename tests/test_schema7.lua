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
    for _, week in ipairs({ false, 0 }) do
      local db = saved()
      db.clock.serverWeek = 7
      db.keeper.bankWeek.week, db.keeper.bankWeek.quests = week or nil, 25
      Game.repair(db)
      T.eq(ns.Bank.quest(db.keeper, 8, 1000), 12)
    end
  end)
end)

local SD = ns.SavedData
local function loadAccount(db) return SD.Load(db, SD.AccountDefaults, SD.ACCOUNT_SCHEMA, SD.accountMigrations) end

-- A lost schema number must never multiply a miss, award a second plaque or pay a level again.
local function stable(db)
  local expected = copy(db)
  for i = 1, 4 do
    if i == 4 then db.schema = nil end
    local again, report = loadAccount(db)
    T.deepEq(again, expected)
    T.deepEq(report.notes, {})
    T.eq(report.failed, nil)
    T.eq(report.settled, nil)
  end
end

T.describe("Before the living tank", function()
  T.it("seeds history once with no Path rewards", function()
    for _, schema in ipairs({ 1, 2, 3, 4 }) do
      local raw = { schema = schema, capture = { catches = { { itemID = 6291 }, { itemID = 6455 } } } }
      local db, report = loadAccount(raw)
      T.eq(db.schema, 7)
      T.eq(report.seed.residents, 1)
      T.deepEq(db.keeper, Game.newState().keeper)
      T.deepEq(db.aquarium.decor, {})
      T.deepEq(db.codex.finds, {})
      T.deepEq(db.pity, {})
      T.eq(db.wallet.glimmer, 0)
      T.eq(report.settled, nil)
      T.deepEq(report.notes, {})
      stable(db)
    end
  end)
end)

T.describe("A Keeper's Path login", function()
  T.it("saves all three window positions, the Feat announcements and the pinned list", function()
    for _, level in ipairs({ "all", "milestones", "off", "no", 1 }) do
      local raw = SD.AccountDefaults()
      raw.settings.feats, raw.settings.goals = level, true
      for _, window in ipairs({ "Path", "Supply", "Goals" }) do
        raw.settings.places["AzerothAquarium" .. window] = { point = "LEFT", relativePoint = "RIGHT", x = -40, y = 0 }
      end
      local expected = copy(raw.settings.places)
      local settings = loadAccount(raw).settings
      T.deepEq(settings.places, expected)
      T.eq(settings.feats, (level == "no" or level == 1) and "all" or level)
      T.eq(settings.goals, true)
      settings.goals = "yes"
      T.eq(loadAccount(raw).settings.goals, false)
    end
  end)

  T.it("retains the character's baselines and valid prior credit", function()
    local function char(c) return SD.Load(c, SD.CharDefaults, SD.CHAR_SCHEMA, SD.charMigrations) end
    T.deepEq(char({ schema = 2 }), { schema = 3, credit = { feats = {} } })
    local c = { schema = 3, credit = { fishing = 30, fishingBest = 35, cooking = 82,
      feats = { fishing = 7, cooking = 1, title = 4 } } }
    T.deepEq(char(copy(c)), c)
    local bad = copy(c)
    bad.credit.cooking, bad.credit.feats.title, bad.credit.feats.fishing = "x", 0, 1.5
    c.credit.cooking, c.credit.feats.title, c.credit.feats.fishing = nil, nil, nil
    T.deepEq(char(bad), c)
  end)
end)

-- The two old builds caught 300 units in Westfall before it had a page. Elwynn and Durotar each paid two stars.
-- 6301 was history only. IDs and pieces are from Data/Catalog.lua, Data/Finds.lua and Data/Decor.lua.
local function archive(schema) return dofile("fixtures/saves/schema" .. schema .. ".lua") end

for _, schema in ipairs({ 5, 6 }) do
  T.describe("The played schema " .. schema .. " save", function()
    T.it("keeps every old field and pays only for live records and the levels covered by stored XP", function()
      local raw = archive(schema)
      local expected = copy(raw)
      ns.Util.mergeDefaults(expected, SD.AccountDefaults())
      expected.schema = 7
      -- Level 10 cost 2,115. Levels 11 to 16 cost 4,305 more. Their purses sum to 810.
      expected.keeper.level, expected.keeper.xp, expected.wallet.glimmer = 16, 695, 2850
      expected.pity = { ["prize:6291"] = 0, ["prize:6289"] = 32, ["prize:6303"] = 8,
        firstSheen = 1, sheen = 1408, lunker = 1480, legendary = 2296 }
      local brook = expected.aquarium.chambers.brook
      brook.half, brook.part = nil, 10
      expected.codex.finds = { [6455] = 2, [5523] = 1, [7973] = 1 }
      for _, id in ipairs({ 286263, 286264, 286265, 286266, 286267, 286268, 286270, 286271, 286272, 286273 }) do
        expected.codex.coins[id] = 1
      end
      expected.codex.trophies = { [6292] = 1, ["lunker:6291"] = 1, ["lunker:6289"] = 1 }
      expected.aquarium.decor = { ["icon:6455"] = 1, [196998] = 2, [200137] = 1, ["page:elwynn"] = 1, ["page:durotar"] = 1 }
      local db, report = loadAccount(raw)
      T.deepEq(db, expected)
      T.deepEq(report.notes, {})
      T.eq(report.failed, nil)
      T.eq(report.settled.glimmer, 810)
      local got = {}
      for i, row in ipairs(report.settled.levels) do got[i] = { row.level, row.purse } end
      T.deepEq(got, { { 11, 110 }, { 12, 120 }, { 13, 130 }, { 14, 140 }, { 15, 150 }, { 16, 160 } })
      stable(db)
    end)

    T.it("isolates damage to each old number before converting the others", function()
      local before = archive(schema)
      before.logs = ns.Log.new() -- leave the long logs to the full comparison above
      local whole = loadAccount(copy(before))
      local function check(path, field, change, adjust)
        for _, value in ipairs({ "x", -1, 1.5 }) do
          local raw, expected = copy(before), copy(whole)
          change(raw)[field] = value
          if adjust then adjust(expected) end
          local db, report = loadAccount(raw)
          T.truthy(table.concat(report.notes, " "):find(path, 1, true), path)
          T.eq(report.failed, nil)
          T.deepEq(db, expected, path)
          T.deepEq(Game.repair(db), {})
        end
      end
      for id in pairs(before.pity) do
        check("pity." .. id, id, function(t) return t.pity end, function(t) t.pity[id] = id == "firstSheen" and 1 or 0 end)
      end
      check("brook.half", "half", function(t) return t.aquarium.chambers.brook end,
        function(t) t.aquarium.chambers.brook.part = 0 end)
      for _, name in ipairs({ "level", "xp", "total" }) do
        check("keeper." .. name, name, function(t) return t.keeper end)
      end
      check("codex.live.6455", 6455, function(t) return t.codex.live end, function(t)
        t.codex.live[6455], t.codex.finds[6455], t.aquarium.decor["icon:6455"] = 0, nil, nil
      end)
      check("codex.pages.elwynn.stars", "stars", function(t) return t.codex.pages.elwynn end)
    end)
  end)
end

T.describe("One-time migration safeguards", function()
  T.it("settles only the levels bought, even when the original schema number was lost", function()
    local db = archive(5)
    db.schema = nil
    db.keeper.xp, db.keeper.total = 3485, 5600
    local _, report = loadAccount(db)
    T.eq(report.settled.glimmer, 650)
    T.eq(db.keeper.level, 15)
    T.eq(db.keeper.xp, 101)
    T.deepEq(report.notes, {})
    stable(db)
  end)

  T.it("recognises any one of the four new tables as proof that the numbers were converted", function()
    for _, key in ipairs({ "orders", "food", "stall", "feats" }) do
      local db = loadAccount(archive(6))
      local expected = copy(db)
      db.schema = nil
      for _, name in ipairs({ "orders", "food", "stall", "feats" }) do
        if key ~= name then db[name] = nil end
      end
      local _, report = loadAccount(db)
      T.eq(report.settled, nil)
      T.deepEq(db, expected, key)
    end
  end)

  T.it("keeps old catches from becoming plaques unless a live page proves the same grade", function()
    local raw = archive(6)
    for _, id in ipairs({ 6291, 6289 }) do raw.codex.species[id].old = { grades = 64, sheens = 0 } end
    raw.codex.species.future, raw.codex.pages.future = true, 1
    raw.aquarium.residents, raw.logs = {}, ns.Log.new() -- only the page can distinguish the live grade here
    local db, report = loadAccount(raw)
    T.deepEq(db.codex.trophies, { [6292] = 1, ["lunker:6291"] = 1 })
    T.eq(report.failed, nil)
    T.eq(db.aquarium.decor["page:elwynn"], 1)
  end)

  T.it("leaves even the largest converted counters safe before ordinary repair", function()
    local raw = archive(6)
    raw.pity.sheen, raw.pity.lunker = 2 ^ 50, 2 ^ 50 - 1
    SD.accountMigrations[7](raw, { notes = {} })
    T.eq(raw.pity.sheen, 0)
    T.eq(raw.pity.lunker, 2 ^ 53 - 8)
  end)

  T.it("keeps both migration and later repair notes and never writes a counter outside the save range", function()
    local raw = archive(5)
    raw.pity.sheen, raw.pity.legendary, raw.rested.sec = 2 ^ 50, "x", -1
    local db, report = loadAccount(raw)
    T.eq(db.pity.sheen, 0)
    T.eq(db.pity.legendary, 0)
    T.eq(db.pity.lunker, 1480)
    local notes = table.concat(report.notes, " ")
    for _, path in ipairs({ "pity.sheen", "pity.legendary", "rested.sec" }) do T.truthy(notes:find(path, 1, true), path) end
    stable(db)
  end)

  T.it("upgrades surviving records independently when a whole table is gone", function()
    local before = archive(5)
    local expected = loadAccount(copy(before))
    for _, name in ipairs({ "clock", "wallet", "keeper", "counts", "rested", "pity", "kinship", "aquarium", "codex", "logs" }) do
      for _, bad in ipairs({ false, 3 }) do
        local raw = copy(before)
        raw[name] = bad or nil
        local db, report = loadAccount(raw)
        T.truthy(table.concat(report.notes, " "):find(name, 1, true), name)
        T.eq(report.failed, nil)
        T.deepEq(db.capture, expected.capture)
        T.eq(db.wallet.glimmer, name == "wallet" and 810 or name == "keeper" and 2040 or 2850, name)
        if name ~= "keeper" then T.deepEq(db.keeper, expected.keeper) end
        if name ~= "pity" then T.deepEq(db.pity, expected.pity) end
        if name ~= "codex" then T.deepEq(db.codex, expected.codex) end
        if name ~= "aquarium" and name ~= "clock" then T.deepEq(db.aquarium.residents, expected.aquarium.residents) end
        T.eq(db.rested.centiHours, name == "rested" and 0 or 399)
        T.deepEq(Game.repair(db), {}, name)
      end
    end
  end)

  T.it("contains a failed step and still completes the other conversions", function()
    for _, case in ipairs({ { ns.Pity, "repair" }, { ns.Collections, "fill" }, { ns.Collections, "plaque" },
      { ns.DecorData, "pagePiece" }, { ns.Keeper, "add" } }) do
      local t, name = case[1], case[2]
      local original = t[name]
      t[name] = function()
        t[name] = original
        error("deliberate " .. name)
      end
      local ok, db, report = pcall(loadAccount, archive(6))
      t[name] = original
      T.truthy(ok, name)
      T.truthy(report.failed and report.failed[1]:find("deliberate " .. name, 1, true), name)
      T.eq(db.schema, 7)
      T.eq(db.aquarium.chambers.brook.part, 10)
      if name == "repair" then T.eq(db.pity.lunker or 0, 0) else T.eq(db.pity.lunker, 1480) end
      T.eq(db.wallet.glimmer, name == "add" and 2040 or 2850)
      T.eq(db.aquarium.decor["page:durotar"], name ~= "pagePiece" and 1 or nil)
      T.eq(db.codex.trophies["lunker:6289"], name ~= "plaque" and 1 or nil)
      T.eq(db.aquarium.decor[196998], name ~= "fill" and 2 or nil)
      stable(db)
    end
  end)
end)

T.describe("Keeper purses at the old and new caps", function()
  T.it("hands the settlement to login once", function()
    local env, ctl = W.new()
    local own = W.boot(env, { AzerothAquariumDB = archive(6) })
    T.eq(#ctl.errors, 0)
    T.eq(own.dbReport.settled.glimmer, 810)
    T.eq(#own.dbReport.settled.levels, 6)
    local again = W.boot((W.new()), { AzerothAquariumDB = copy(env.AzerothAquariumDB) })
    T.eq(again.dbReport.settled, nil)
    T.eq(again.db.wallet.glimmer, 2850)
  end)

  T.it("stops at 50, leaves the rest as XP and pays each purse once", function()
    local raw = archive(5)
    raw.keeper.xp, raw.keeper.total = 105879 - 2115 + 9, 105879 + 9
    local db, report = loadAccount(raw)
    T.eq(db.keeper.level, 50)
    T.eq(db.keeper.xp, 9)
    T.eq(report.settled.glimmer, 12200)
    T.eq(db.wallet.glimmer, 14240)
    T.deepEq(report.notes, {})
    stable(db)
  end)
end)

T.describe("Conflicting records during the upgrade", function()
  T.it("recognises converted fields even after the loss of all four new top-level tables", function()
    local raw = loadAccount(archive(6))
    local expected = copy(raw)
    raw.schema, raw.orders, raw.food, raw.stall, raw.feats = nil, nil, nil, nil, nil
    local db, report = loadAccount(raw)
    T.deepEq(db, expected)
    T.eq(report.settled, nil)
  end)

  T.it("converts an old barrel even when one unrelated new table has appeared", function()
    local expected = loadAccount(archive(6))
    for _, key in ipairs({ "orders", "food", "stall", "feats" }) do
      local raw = archive(6)
      raw[key] = {}
      local db, report = loadAccount(raw)
      T.deepEq(db, expected, key)
      T.eq(report.settled.glimmer, 810)
    end
  end)

  T.it("pays the levels a later repair would otherwise give away without their purses", function()
    local raw = archive(5)
    raw.keeper.xp, raw.keeper.total = 0, 105879
    local db, report = loadAccount(raw)
    T.eq(db.wallet.glimmer, 14240)
    T.eq(report.settled.glimmer, 12200)
    T.eq(db.keeper.level, 50)
    stable(db)
  end)

  T.it("recognises a second Lunker of a seeded species from the live log or a resident alone", function()
    for _, proof in ipairs({ "log", "resident" }) do
      local raw = archive(6)
      raw.codex.species[6289].old = { grades = 64, sheens = 0 }
      if proof == "log" then raw.aquarium.residents = {} else raw.logs = ns.Log.new() end
      local db = loadAccount(raw)
      T.eq(db.codex.trophies["lunker:6289"], 1, proof)
      stable(db)
    end
  end)

  -- Resident 11 is the Longjaw Mud Snapper caught in Westfall at catch 117, outside R1's pages.
  local function afterCatchLog()
    local raw = archive(6)
    raw.codex.species[6289].old = { grades = 64, sheens = 0 }
    raw.logs = ns.Log.new()
    return raw
  end

  T.it("recognises a live Lunker in the pedigree after the released fish and catch log are gone", function()
    local raw = afterCatchLog()
    local game = Game.new(raw)
    game:Release(11, 1766610000)
    game:Expire(1766610000 + 86400)
    T.deepEq(raw.logs.pedigree, { "6289;7;1345;4;117;1766610000" })
    T.eq(loadAccount(raw).codex.trophies["lunker:6289"], 1)
  end)

  T.it("recognises a restocked Bloated Mud Snapper under its parent species", function()
    local raw = afterCatchLog()
    raw.aquarium.residents = {}
    raw.logs.restock = { "117;1766603274;6645;7;1345;4;1436" } -- Data/Species.lua, 6645 belongs to 6289
    T.deepEq(loadAccount(raw).codex.trophies, { [6292] = 1, ["lunker:6291"] = 1, ["lunker:6289"] = 1 })
  end)

  T.it("keeps a live Lunker's plaque when its species record is lost or damaged", function()
    for _, proof in ipairs({ "log", "resident", "released", "pedigree", "restock" }) do
      for _, bad in ipairs({ false, 3 }) do
        local raw = archive(5)
        raw.codex.species[6289] = bad or nil
        if proof == "log" then raw.aquarium.residents = {} else raw.logs = ns.Log.new() end
        if proof == "released" or proof == "pedigree" then
          local game = Game.new(raw)
          game:Release(11, 1766610000)
          if proof == "pedigree" then game:Expire(1766610000 + 86400) end
        elseif proof == "restock" then
          raw.aquarium.residents = {}
          raw.logs.restock = { "117;1766603274;6289;7;1345;4;1436" }
        end
        T.eq(loadAccount(raw).codex.trophies["lunker:6289"], 1, proof)
      end
    end
  end)

  T.it("ignores seeded fish, broken rows and IDs known only from an unrecognised log item", function()
    local raw = afterCatchLog()
    local r = raw.aquarium.residents[11]
    r.origin.n = 2 ^ 53
    raw.aquarium.residents[12] = copy(r)
    raw.aquarium.residents[12].origin.n, raw.aquarium.residents[12].flags = 117, 2
    raw.logs.catchLog = { 3, "117;1;fish;6289;7;", "117;1;fish;6289;7;1345;4;log;1436",
      "117;1;fish;6289;7;1345;4;reserve;1436;extra", "9007199254740992;1;fish;6289;7;1345;4;display;0",
      "117;1;fish;990001;7;1345;4;display;0", "117;1;fish;6292;7;1345;4;display;0" }
    raw.logs.pedigree = { "6289;7;1345;4;0;1766610000", "6289;7;1345;4;117;9007199254740992",
      "6289;7;1345;4;1.5;1766610000", "6289;7;1345;4;117" }
    raw.logs.restock = { "0;1;6289;7;1345;4;1436", "117;1;6289;7;0;4;1436", "117;1;6289;7;1345;9;1436",
      "117;1;6289;7;1345;4;9007199254740992", "117;1;6289;7;1345;4;1436;extra" }
    -- The Codex itself can still prove a live catch that the catalogue does not know.
    raw.codex.species[990002] = copy(raw.codex.species[6291])
    raw.codex.pages.elwynn.seen[990003] = 7
    T.deepEq(loadAccount(raw).codex.trophies, { [6292] = 1, ["lunker:6291"] = 1,
      ["lunker:990002"] = 1, ["lunker:990003"] = 1 })
  end)

  T.it("keeps a seeded Lunker separate when the old mask is missing and a smaller live fish shares its species", function()
    for _, proof in ipairs({ "resident", "released", "pedigree", "lost origin" }) do
      local raw = archive(6)
      local r = raw.aquarium.residents[11]
      ns.Resident.set(r, "seeded")
      r.origin.n = 0
      raw.logs, raw.codex = ns.Log.new(), ns.Codex.new()
      ns.Codex.record(raw.codex, r, r.origin, false)
      ns.Codex.record(raw.codex, { item = 6289, grade = 1, q = 1, w = 90 }, { map = 1429 }, true)
      raw.logs.catchLog[1] = "1;1766603274;fish;6289;1;90;1;restock;1429"
      if proof == "lost origin" then
        r.origin = nil
      elseif proof ~= "resident" then
        local game = Game.new(raw)
        game:Release(11, 1766610000)
        if proof == "pedigree" then game:Expire(1766610000 + 86400) end
      end
      raw.codex.species[6289].old = nil
      local later = copy(raw)
      T.eq(loadAccount(raw).codex.trophies["lunker:6289"], nil, proof)
      ns.Codex.record(later.codex, r, { map = 0 }, true)
      later.logs.catchLog[2] = "2;1766610001;fish;6289;7;1345;4;restock;0"
      T.eq(loadAccount(later).codex.trophies["lunker:6289"], 1, proof)
    end
  end)

  T.it("accepts a live fish that was set aside for a missing release time", function()
    local raw = afterCatchLog()
    Game.new(raw):Release(11, 1766610000)
    raw.aquarium.released[1].at = nil
    local chambers = copy(raw.aquarium.chambers)
    ns.Aquarium.repair(raw.aquarium, ns.Resident.check)
    raw.aquarium.chambers = chambers -- schema 6 still saves half
    T.eq(raw.aquarium.damaged[1].why, "released, bad time")
    T.eq(loadAccount(raw).codex.trophies["lunker:6289"], 1)
  end)

  T.it("accepts a second Lunker of an uncatalogued species corroborated by the Codex", function()
    for _, proof in ipairs({ "resident", "log" }) do
      local raw = afterCatchLog()
      local r = raw.aquarium.residents[11]
      -- Data/Species.lua gives an uncatalogued fish an upper weight of 500 before K41.
      r.item, r.w, r.origin.map = 990004, 750, 0
      ns.Codex.record(raw.codex, r, { map = 0 }, false)
      ns.Codex.record(raw.codex, r, r.origin, true)
      if proof == "log" then
        raw.aquarium.residents = {}
        raw.logs.catchLog[1] = "117;1766603274;fish;990004;7;750;4;reserve;0"
      end
      T.eq(loadAccount(raw).codex.trophies["lunker:990004"], 1, proof)
    end
  end)

  T.it("uses a live page as proof of an uncatalogued species missing from the species list", function()
    local raw = archive(5)
    raw.codex.pages.elwynn.seen[990005] = 2
    raw.codex.pages.elwynn.best[990005] = 60
    raw.logs = ns.Log.new()
    raw.logs.catchLog[1] = "117;1766603274;fish;990005;7;750;4;reserve;0"
    T.eq(loadAccount(raw).codex.trophies["lunker:990005"], 1)
  end)

  T.it("rejects a known junk item even if a damaged page supplies a Lunker weight or grade", function()
    for _, grade in ipairs({ false, 7 }) do
      local raw = archive(6)
      local page = raw.codex.pages.durotar
      page.best[6301], page.seen[6301] = 600, grade or nil -- Data/Catalog.lua lists 6301 as junk
      T.eq(loadAccount(raw).codex.trophies["lunker:6301"], nil)
    end
  end)

  T.it("recovers a lost page grade only inside the species' Lunker weight range", function()
    -- Data/Species.lua gives 6291 a high weight of 200, so K41 gives 240 to 320 inclusive.
    for _, weight in ipairs({ 319, 240, 320, 239, 321, 0, 245.5 }) do
      local raw = archive(5)
      raw.aquarium.residents, raw.logs = {}, ns.Log.new()
      raw.codex.species[6291].old = { grades = 64, sheens = 0 }
      raw.codex.pages.elwynn.seen[6291] = nil
      raw.codex.pages.elwynn.best[6291] = weight
      local smaller = copy(raw)
      smaller.codex.pages.elwynn.seen[6291] = 1
      T.eq(loadAccount(smaller).codex.trophies["lunker:6291"], nil)
      local earned = weight == 319 or weight == 240 or weight == 320
      T.eq(loadAccount(raw).codex.trophies["lunker:6291"], earned and 1 or nil, tostring(weight))
    end
  end)

  T.it("never treats a history-only species as live on a damaged old mask", function()
    local raw = archive(5)
    local record = raw.codex.species[6289]
    raw.aquarium.residents, raw.logs = {}, ns.Log.new()
    record.live, record.paid, record.old = 0, false, { grades = 0, sheens = 0 }
    T.eq(loadAccount(raw).codex.trophies["lunker:6289"], nil)
  end)
end)
