-- Account schemas 5 and 6 (Core/SavedData.lua): the saved tank, and then the setting and the place of the fishing row, each with
-- its migration. A save of schema 5 keeps its tank, and what was damaged in it is mended as before, on its way to schema 6.
-- Implements docs/design/owner-forks.md#decided-tank-scope-2026-12-01 and #decided-line-home-2026-12-25. The shapes are
-- docs/design/living-barrel.md section 1, the rules its section 7, docs/design/milestone-readiness.md:25-27 and
-- docs/design/gdd.md:773.
-- Evidence tier: stub-verified. Every save here is made up. The items are real rows of Data/Catalog.lua or 99xxxx.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local ns = W.loadAddon((W.new()))
local SD, Game = ns.SavedData, ns.Game
local copy = ns.Util.deepCopy

local LIVING = { "seed", "clock", "wallet", "keeper", "counts", "pity", "rested", "kinship", "aquarium", "codex", "logs",
  "orders", "food", "stall", "feats" }

local function load(raw) return SD.Load(raw, SD.AccountDefaults, SD.ACCOUNT_SCHEMA, SD.accountMigrations) end

-- The parts of a save that hold the living tank.
local function living(db)
  local out = {}
  for _, name in ipairs(LIVING) do out[name] = db[name] end
  return out
end

-- What becomes of a sound save of schema 5: another number, and the fishing row is shown.
local function today(save)
  local db = copy(save)
  db.schema, db.settings.line = 7, true
  return db
end

-- What the deployed build (account schema 4) saves on a first login, before anything was fished.
local function emptySave()
  return { schema = 4, settings = { afk = "pause", sound = true }, export = { seq = 0 }, capture = { enabled = true, meta = {},
    apiPresence = {}, events = {}, catches = {}, windows = {}, errors = {}, afk = {}, sessions = 1 } }
end

T.describe("A new install and a migrated save", function()
  -- milestone-readiness.md:25: "Every account has the same initial table shapes."
  T.it("hold the same living tables and the same settings", function()
    local new, report = load(nil)
    T.eq(report.created, true)
    T.eq(new.schema, 7)
    T.deepEq(living(new), Game.newState())
    T.deepEq(new.settings, { afk = "pause", sound = true, verbosity = 1, popups = true, keep = { mode = "rule" },
      places = {}, line = true, feats = "all", goals = false })
    local migrated, how = load(emptySave())
    T.deepEq(how.applied, { 5, 6, 7 })
    T.deepEq({ report.notes, how.notes }, { {}, {} }, "nothing was mended")
    new.capture.sessions = 1
    T.deepEq(migrated, new)
  end)
end)

local ELWYNN = 1429
local SMALLFISH, SNAPPER, MACKEREL, WAGONWHEEL = 6291, 6289, 6303, 6455

-- A row of capture.catches as the probe writes it.
local function caught(itemID, i)
  return { itemID = itemID, qty = 1, quality = 1, name = "A catch", slotType = 1, map = ELWYNN, ts = 1766600000 + i, gt = 100.5 + i,
    via = "LOOT_READY" }
end

-- A schema 4 save with every list of the capture at its cap, and the fishing trace of a later schema 4 build. The oldest five
-- catches are junk and four fish; after them come 1,995 of another fish.
local function fullSave()
  local save = emptySave()
  save.settings = { afk = "watch", sound = false }
  save.export.seq = 35
  local cap = save.capture
  cap.enabled, cap.sessions = false, 96
  cap.meta = { build = { toc = 16001 }, fishingTrace = { v = 1, rows = { { t = 1.5, e = "UNIT_SPELLCAST_SENT" }, { t = 2.25 } } } }
  cap.apiPresence = { IsFishingLoot = "function" }
  for i = 1, 50 do cap.errors[i] = { where = "boot:tank", msg = "boom " .. i, n = 2, first = 1766600000, last = 1766600000 + i, t = i + 0.5 } end
  for i = 1, 600 do cap.events[i] = { t = i + 0.125, e = "LOOT_READY", n = 1, slots = { { slotType = 1, itemID = 990001 } } } end
  for i = 1, 400 do
    cap.windows[i] = { id = "96." .. i, t0 = i + 0.5, ev = { { t = i + 0.5, e = "LOOT_CLOSED" } }, receipts = {}, verdicts = {} }
  end
  for i = 1, 200 do cap.afk[i] = { e = "flag", t = i + 0.75, v = i % 2 == 0 } end
  for i, item in ipairs({ WAGONWHEEL, SNAPPER, SMALLFISH, SNAPPER, SMALLFISH }) do cap.catches[i] = caught(item, i) end
  for i = 6, 2000 do cap.catches[i] = caught(MACKEREL, i) end
  return save
end

-- The items of the fish in the tank, by their ids.
local function swimming(db)
  local items = {}
  for i, id in ipairs(ns.Aquarium.ids(db.aquarium, "brook")) do items[i] = db.aquarium.residents[id].item end
  return table.concat(items, " ")
end

T.describe("A full save of schema 4", function()
  local before = fullSave()
  local raw = copy(before)
  local db, report = load(raw)

  -- milestone-readiness.md:26: "Migration 5 preserves W1 settings, export sequence and capture evidence."
  T.it("keeps its capture, its export and its settings as they were", function()
    T.eq(report.from, 4)
    T.deepEq(report.applied, { 5, 6, 7 })
    T.eq(db, raw, "migrated where it stands")
    T.eq(db.schema, 7)
    T.deepEq(db.capture, before.capture)
    T.deepEq(db.export, { seq = 35 })
    T.deepEq(db.settings, { afk = "watch", sound = false, verbosity = 1, popups = true, keep = { mode = "rule" }, places = {}, line = true, feats = "all", goals = false })
  end)

  -- The same row: "Seed counts and firsts, then the first four eligible fish in recorded order." K70 (gdd.md:249): "history only".
  T.it("gives the tank its oldest four fish, the Codex every catch, and the player nothing to spend", function()
    T.eq(swimming(db), "6289 6291 6289 6291")
    T.eq(db.codex.species[MACKEREL].n, 1995)
    T.eq(db.codex.counts[WAGONWHEEL], 1)
    T.deepEq(report.seed, { damaged = false, rows = 2000, fish = 1999, residents = 4 })
    local new = Game.newState()
    for _, name in ipairs({ "seed", "clock", "wallet", "keeper", "counts", "pity", "rested", "kinship", "logs" }) do
      T.deepEq(db[name], new[name], name)
    end
  end)

  T.it("is only loaded from then on: no migration, no change", function()
    local saved = copy(db)
    local again, how = load(db)
    T.deepEq(how.applied, {})
    T.eq(how.seed, nil)
    T.deepEq(how.notes, {})
    T.deepEq(again, saved)
  end)
end)

T.describe("A schema 4 save whose history is damaged", function()
  local function migrated(capture)
    local save = emptySave()
    save.capture = capture
    local before = copy(save)
    local db, report = load(save)
    T.deepEq(report.applied, { 5, 6, 7 })
    T.deepEq(living(db), Game.newState(), "an empty tank")
    T.eq(report.seed.damaged, true)
    T.deepEq(db.export, before.export)
    return db, before
  end

  -- Core/Capture.lua keeps such a list for its recovery, and Export stays off (Main.lua). The migration has no part in it.
  T.it("keeps the list exactly as it was found", function()
    for name, catches in pairs({ ["a hole"] = { [1] = caught(SMALLFISH, 1), [3] = caught(SMALLFISH, 3) },
      ["a row that is none"] = { caught(SMALLFISH, 1), "row" }, ["a text"] = "gone", ["a number"] = 7 }) do
      local db, before = migrated({ catches = catches })
      T.deepEq(db.capture.catches, before.capture.catches, name)
    end
  end)

  T.it("keeps a capture that is no table as it was found", function()
    for _, found in ipairs({ "gone", 7, true }) do T.eq(migrated(found).capture, found) end
  end)
end)

T.describe("An old save that lost its schema number", function()
  -- Counting on from a fraction passes every migration by, and the fish never come.
  T.it("goes through every migration, and its catches still start the tank", function()
    for _, number in ipairs({ false, "x", -1, 3.5, 4.5 }) do
      local save = emptySave()
      save.schema, save.capture.catches = number or nil, { caught(SNAPPER, 1) }
      local db, report = load(save)
      T.deepEq(report.applied, { 2, 3, 4, 5, 6, 7 }, "at schema " .. tostring(number))
      T.eq(db.schema, 7)
      T.eq(swimming(db), "6289")
    end
  end)
end)

T.describe("A migration whose seeding fails", function()
  T.it("starts an empty tank that plays on, keeps the reason and leaves the evidence alone", function()
    -- The third fish cannot be rolled, so two were in the tank already.
    local roll, rolls = ns.CatchRoll.roll, 0
    ns.CatchRoll.roll = function(...)
      rolls = rolls + 1
      if rolls == 3 then error("no roll") end
      return roll(...)
    end
    local before = emptySave()
    for i = 1, 5 do before.capture.catches[i] = caught(SMALLFISH, i) end
    before.settings.afk = "watch"
    local ok, db, report = pcall(load, copy(before))
    ns.CatchRoll.roll = roll
    T.truthy(ok, db)
    T.eq(rolls, 3)
    T.eq(db.schema, 7)
    T.deepEq(living(db), Game.newState())
    T.truthy(report.seed.failed:find("no roll", 1, true), report.seed.failed)
    T.deepEq(db.capture, before.capture)
    T.eq(db.settings.afk, "watch")
    local result = Game.new(db):Catch({ itemID = SMALLFISH, qty = 1, kind = "fish", map = ELWYNN, ts = 1766600002 })[1]
    T.eq(result.action, "display")
    T.eq(swimming(db), "6291")
    -- The next login takes it as it is.
    local again, how = load(copy(db))
    T.deepEq(how.applied, {})
    T.deepEq(again, db)
  end)
end)

T.describe("The settings of schemas 5 and 6", function()
  local GOOD = { afk = "watch", sound = false, verbosity = 0, popups = false, line = false, feats = "all", goals = false, keep = { mode = "all" },
    places = { AzerothAquariumCodex = { point = "TOPLEFT", relativePoint = "TOPLEFT", x = 40, y = -60 } } }

  -- An update and a fresh load repair the same settings.
  local function settingsOf(found)
    local out
    for _, schema in ipairs({ 7, 6, 5, 4 }) do
      local save = copy((load(nil)))
      save.schema, save.settings = schema, copy(found)
      if schema == 4 then
        for _, name in ipairs(LIVING) do save[name] = nil end
      end
      local settings = load(save).settings
      if out then T.deepEq(settings, out, "from schema " .. schema .. " as at schema 7") end
      out = settings
    end
    return out
  end

  local function with(name, value)
    local settings = copy(GOOD)
    settings[name] = value
    return settings
  end

  T.it("are kept while they are sound, with what nobody here knows", function()
    T.deepEq(settingsOf(GOOD), GOOD)
    T.deepEq(settingsOf(with("later", 1)), with("later", 1))
    T.deepEq(settingsOf(with("verbosity", 1)), with("verbosity", 1))
    T.deepEq(settingsOf(with("keep", { mode = "rule", later = 1 })), with("keep", { mode = "rule", later = 1 }))
  end)

  -- living-barrel.md section 1: "(0: no reminder line)", and popups and line are switches.
  T.it("are mended one by one, and the sound ones beside them stay", function()
    for _, bad in ipairs({ 2, -1, 0.5, "1", true, {} }) do
      T.deepEq(settingsOf(with("verbosity", bad)), with("verbosity", 1), "verbosity " .. tostring(bad))
    end
    for _, bad in ipairs({ 0, "yes", {} }) do
      T.deepEq(settingsOf(with("popups", bad)), with("popups", true), "popups " .. tostring(bad))
    end
    for _, bad in ipairs({ 0, "yes", {} }) do
      T.deepEq(settingsOf(with("line", bad)), with("line", true), "line " .. tostring(bad))
    end
    T.deepEq(settingsOf(with("line", nil)), with("line", true), "a save that has none yet")
    for _, bad in ipairs({ "all", 5, true, {}, { mode = 1 }, { mode = {} } }) do
      T.deepEq(settingsOf(with("keep", bad)), with("keep", { mode = "rule" }), "keep " .. tostring(bad))
    end
    T.deepEq(settingsOf(with("keep", { mode = false, later = 1 })), with("keep", { mode = "rule", later = 1 }))
    T.deepEq(settingsOf(with("afk", "loud")), with("afk", "pause"))
    T.deepEq(settingsOf(with("sound", 1)), with("sound", true))
    T.deepEq(settingsOf("loud"), { afk = "pause", sound = true, verbosity = 1, popups = true, line = true, feats = "all", goals = false, keep = { mode = "rule" }, places = {} })
  end)

  -- living-barrel.md section 8: "A saved mode it does not know reads as "rule" and is left as it is."
  T.it("keep a Keep mode that a later build may have written", function()
    T.deepEq(settingsOf(with("keep", { mode = "ask" })), with("keep", { mode = "ask" }))
  end)

  -- docs/design/ui-style.md Rule 6: "save the position on drop". One entry for each window that UI/Kit.lua makes in R1, one for the
  -- fishing row, and the names of the client's nine anchor points.
  local WINDOWS = { "AzerothAquariumCodex", "AzerothAquariumResidentCard", "AzerothAquariumRoster", "AzerothAquariumTripFrame",
    "AzerothAquariumLine" }
  local ANCHORS = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
  local function place(changed, value)
    local out = { point = "TOPLEFT", relativePoint = "BOTTOM", x = -12, y = 0 }
    if changed then out[changed] = value end
    return out
  end

  T.it("keep where the player left each window, by any anchor and on either side of it", function()
    for i, anchor in ipairs(ANCHORS) do
      local places = {}
      for n, name in ipairs(WINDOWS) do
        places[name] = { point = anchor, relativePoint = ANCHORS[10 - i], x = 100 * n, y = -100 * i }
      end
      T.deepEq(settingsOf(with("places", places)), with("places", places), anchor)
    end
  end)

  T.it("drop a place that is anything else, and keep the one beside it", function()
    local sound = place()
    local function dropped(what, name, entry)
      local found = with("places", { AzerothAquariumRoster = sound })
      found.places[name] = entry
      T.deepEq(settingsOf(found), with("places", { AzerothAquariumRoster = sound }), what)
    end
    for _, bad in ipairs({ 5, "TOPLEFT", true, false, {}, { "TOPLEFT", "BOTTOM", -12, 0 } }) do
      dropped("an entry " .. tostring(bad), "AzerothAquariumCodex", bad)
    end
    for _, key in ipairs({ "point", "relativePoint" }) do
      for _, bad in ipairs({ "MIDDLE", "topleft", "", 1, true, {} }) do
        dropped(key .. " " .. tostring(bad), "AzerothAquariumCodex", place(key, bad))
      end
    end
    for _, key in ipairs({ "x", "y" }) do
      for _, bad in ipairs({ 0.5, -1.25, "12", 0 / 0, math.huge, -math.huge, 2 ^ 53, -2 ^ 53, true, {} }) do
        dropped(key .. " " .. tostring(bad), "AzerothAquariumCodex", place(key, bad))
      end
    end
    for key in pairs(sound) do
      local less = place()
      less[key] = nil
      dropped("without " .. key, "AzerothAquariumCodex", less)
    end
    dropped("with more", "AzerothAquariumCodex", place("scale", 0.8))
    for _, name in ipairs({ "SomeOtherFrame", "AzerothAquariumTankFrame", 1, true }) do
      dropped("a window that is not the kit's: " .. tostring(name), name, place())
    end
  end)

  T.it("have no places when what is there is no table", function()
    for _, bad in ipairs({ 5, "here", true, false }) do
      T.deepEq(settingsOf(with("places", bad)), with("places", {}), tostring(bad))
    end
    T.deepEq(settingsOf(with("places", nil)), with("places", {}), "a save that has none yet")
  end)
end)

-- A save after some play: fish in both places, one let go, money, levels, meals, counters and logs.
local playedSave
do
  local db = load(nil)
  local game = Game.new(db)
  db.seed = 77
  for i = 1, 12 do
    game:Catch({ itemID = ({ SMALLFISH, SNAPPER, MACKEREL })[i % 3 + 1], qty = 1, kind = "fish", name = "A fish", quality = 1,
      map = ELWYNN, ts = 1766600000 + i, character = "First-Last", who = 1004 })
    game:Tick(10)
  end
  game:Catch({ itemID = WAGONWHEEL, qty = 1, kind = "junk", name = "Old Wagonwheel", map = ELWYNN, ts = 1766600100 })
  game:Tick(200, { fast = 20 }) -- the second played hour, so the first meals are over
  game:Tick(1)
  game:FeedAll()
  game:Release(2, 1766600200)
  -- The current shape under older schema numbers exercises the guard against a second conversion.
  playedSave = function(schema)
    local save = copy(db)
    save.schema = schema
    if schema < 6 then save.settings.line = nil end
    return save
  end
end

-- The actual old shapes and the one-time conversions are in test_schema7.lua.
for _, SCHEMA in ipairs({ 5, 6, 7 }) do
T.describe("A damaged save of schema " .. SCHEMA, function()
  local whole = playedSave(SCHEMA)
  local APPLIED = SCHEMA == 5 and { 6, 7 } or SCHEMA == 6 and { 7 } or {}

  T.it("is one that was played", function()
    T.truthy(whole.wallet.glimmer > 0 and whole.keeper.level > 1 and whole.counts.live == 13)
    T.truthy(whole.counts.feedHour == 1 and whole.counts.feedXP > 0)
    T.truthy(whole.rested.centiHours < 400 and next(whole.pity) and #whole.kinship == 13 and #whole.aquarium.released == 1)
    T.truthy(#ns.Aquarium.ids(whole.aquarium, "brook") > 0 and #ns.Aquarium.ids(whole.aquarium, "reserve") > 0)
    local db, report = load(copy(whole))
    T.deepEq(report.applied, APPLIED)
    T.deepEq(db, today(whole))
    T.deepEq(report.notes, {})
  end)

  -- living-barrel.md section 7: "A lost table comes back empty, but `rested` with 0 hours, since the four starting hours are
  -- given once, and `counts.live` at the newest catch in the log." No repair grants anything.
  T.it("gets an empty table for each one it lost, grants nothing for it and keeps the rest", function()
    local new = Game.newState()
    local wanted = { rested = { centiHours = 0, sec = 0 }, counts = { live = 13, feedHour = 0, feedXP = 0 } }
    for _, name in ipairs(LIVING) do
      for _, found in ipairs({ false, -5 }) do
        local raw = copy(whole)
        raw[name] = found or nil
        local db, report = load(raw)
        T.deepEq(report.applied, APPLIED, name)
        T.truthy(#report.notes > 0, "a note about " .. name)
        for _, other in ipairs(LIVING) do
          -- Without the clock nobody knows how long ago a meal or a catch was, so those two are over.
          if name == "clock" and other == "kinship" then
            T.deepEq(db.kinship, {})
          elseif name == "clock" and other == "aquarium" then
            T.eq(swimming(db), swimming(whole))
          elseif name == "clock" and other == "counts" then
            T.eq(db.counts.live, 13)
          elseif other ~= name then
            T.deepEq(db[other], whole[other], other .. " without " .. name)
          end
        end
        T.deepEq(db[name], wanted[name] or new[name], name)
        for _, other in ipairs({ "capture", "export", "settings" }) do T.deepEq(db[other], today(whole)[other], other) end
        T.deepEq((load(copy(db))), db, "the next login finds nothing to do without " .. name)
      end
    end
  end)

  -- The same section: "Aquarium.repair sets a refused record aside in `damaged`."
  T.it("sets a fish that cannot be one aside, whole, and says so", function()
    local raw = copy(whole)
    raw.aquarium.residents[1].grade = 9
    local found = copy(raw.aquarium.residents[1])
    local db, report = load(raw)
    T.eq(db.aquarium.residents[1], nil)
    T.eq(#db.aquarium.damaged, 1)
    T.eq(db.aquarium.damaged[1].id, 1)
    T.deepEq(db.aquarium.damaged[1].r, found)
    T.eq(#report.notes, 1)
    T.truthy(report.notes[1]:find("aquarium.residents.1", 1, true), report.notes[1])
    raw = today(whole)
    raw.aquarium.residents[1] = nil
    db.aquarium.damaged = {}
    T.deepEq(db, raw, "nothing else has changed")
  end)

  -- owner-forks.md#decided-fish-care-2026-12-01: "nothing the player owns is ever lost". No save of schema 4 or older holds
  -- a tank, so one that does has only lost its number.
  T.it("keeps its tank when only its schema number was lost", function()
    for _, number in ipairs({ false, "x", 0, 4, 4.5, -1 }) do
      local raw = copy(whole)
      raw.schema, raw.rested = number or nil, nil
      raw.capture.catches = { caught(SNAPPER, 1) }
      local db, report = load(raw)
      T.eq(db.schema, 7)
      for _, name in ipairs(LIVING) do
        if name ~= "rested" then T.deepEq(db[name], whole[name], name .. " at schema " .. tostring(number)) end
      end
      T.deepEq(db.rested, { centiHours = 0, sec = 0 })
      T.eq(report.seed, nil, "nothing was seeded")
      T.eq(#report.notes, 1)
    end
  end)

  -- Any table of the tank proves that there was one, not only the aquarium.
  T.it("keeps the Glimmer of an account that lost all but its wallet, gives it no rested hours and starts no new tank", function()
    for _, number in ipairs({ false, 4, SCHEMA }) do
      local save = emptySave()
      save.schema, save.wallet, save.capture.catches = number or nil, { glimmer = 55 }, { caught(SNAPPER, 1) }
      local db, report = load(save)
      T.deepEq(report.applied, number == SCHEMA and APPLIED or { 6, 7 }, "at schema " .. tostring(number))
      T.eq(report.seed, nil)
      T.deepEq(db.wallet, { glimmer = 55 })
      T.deepEq(db.rested, { centiHours = 0, sec = 0 })
      T.eq(swimming(db), "")
      T.deepEq(db.codex, Game.newState().codex)
    end
  end)

  -- Migrations 2 and 4 would replace both, and Main could no longer see that the history is damaged.
  T.it("keeps a damaged capture and export beside such a tank as they were found", function()
    for _, number in ipairs({ false, "x", 0, 4, 4.5, -1 }) do
      local raw = copy(whole)
      raw.schema, raw.capture, raw.export = number or nil, "damaged", 7
      local db, report = load(raw)
      T.eq(db.schema, 7)
      T.eq(db.capture, "damaged", "at schema " .. tostring(number))
      T.eq(db.export, 7, "at schema " .. tostring(number))
      T.deepEq(report.applied, { 6, 7 })
    end
  end)
end)
end

T.describe("The addon at login", function()
  -- What a login writes: the save as the next one finds it.
  local function login(saved)
    local env, ctl = W.new()
    local own = W.boot(env, { AzerothAquariumDB = copy(saved) })
    T.eq(#ctl.errors, 0)
    return copy(env.AzerothAquariumDB), own
  end

  T.it("migrates once, and three logins in a row grant nothing", function()
    local save = emptySave()
    for i, item in ipairs({ WAGONWHEEL, SNAPPER, SMALLFISH, SNAPPER, SMALLFISH, MACKEREL }) do save.capture.catches[i] = caught(item, i) end
    local first, own = login(save)
    T.eq(first.schema, 7)
    T.eq(swimming(first), "6289 6291 6289 6291")
    T.deepEq(own.dbReport.seed, { damaged = false, rows = 6, fish = 5, residents = 4 })
    T.deepEq(first.capture.catches, save.capture.catches)
    local saved = first
    for _ = 2, 3 do saved = login(saved) end
    T.eq(saved.capture.sessions, save.capture.sessions + 3)
    for _, name in ipairs({ "wallet", "keeper", "counts", "pity", "rested", "kinship", "aquarium", "codex" }) do
      T.deepEq(saved[name], first[name], name)
    end
    T.deepEq(first.wallet, { glimmer = 0 })
    T.eq(first.rested.centiHours, 400)
  end)

  -- owner-forks.md#decided-keep-rule-2026-12-01: a release is the player's own act. No login may bring the fish back from the
  -- old catches.
  T.it("leaves the tank empty for a player who let his only old fish go, and the fish can still come back", function()
    local save = emptySave()
    save.capture.catches[1] = caught(SNAPPER, 1)
    local first, own = login(save)
    T.eq(swimming(first), "6289")
    T.eq(own.Living.Release(1), true)
    local saved = copy(own.db)
    for _ = 1, 2 do saved, own = login(saved) end
    T.eq(swimming(saved), "")
    T.eq(own.tank:Count(), 0)
    T.eq(#saved.aquarium.released, 1)
    T.eq(saved.aquarium.released[1].id, 1)
    T.eq(own.Living.Undo(1), true)
    T.eq(own.tank.swimmers[1].itemID, SNAPPER)
  end)

  -- Seed.living calls a list that is not there damaged too. Only Main's check of the history tells the player of damage.
  T.it("says nothing of damage for an old save that never had a list of catches", function()
    local env, ctl = W.new()
    local own = W.boot(env, { AzerothAquariumDB = { schema = 1, capture = { enabled = true, sessions = 2 } } })
    T.eq(own.dbReport.seed.damaged, true)
    local new = Game.newState()
    new.seed = env.AzerothAquariumDB.seed -- a first login writes this
    T.truthy(new.seed > 0)
    new.clock.serverDay, new.clock.serverWeek = 20775, 2967 -- both server resets (tests/test_world.lua)
    T.deepEq(living(env.AzerothAquariumDB), new)
    T.deepEq(env.AzerothAquariumDB.capture.catches, {})
    T.falsy(table.concat(ctl.printed, "\n"):find("damaged", 1, true))
    T.deepEq(env.AzerothAquariumDB.capture.errors, {})
  end)

  -- Nobody can tell whether such a number was ours or a newer addon's, and a newer save may never be rewritten.
  T.it("opens a save read-only when its number is a fraction above ours", function()
    local before = playedSave(6)
    before.schema = 7.5
    local env, ctl = W.new()
    local saved = copy(before)
    T.eq(W.boot(env, { AzerothAquariumDB = saved }).readOnly, true)
    ctl.fire("PLAYER_LOGOUT")
    T.eq(env.AzerothAquariumDB, saved)
    T.deepEq(saved, before)
  end)

  -- asap-plan.md section 2.9: "Read-only saves write neither the DB nor the export line."
  T.it("opens a save read-only in the build of the schema before it, and writes nothing", function()
    for _, schema in ipairs({ 5, 6, 7 }) do
      local before = playedSave(schema)
      local env, ctl = W.new()
      local saved = copy(before)
      local own = W.loadAddon(env, "AzerothAquarium", { AzerothAquariumDB = saved })
      own.SavedData.ACCOUNT_SCHEMA = schema - 1
      ctl.fire("ADDON_LOADED", "AzerothAquarium")
      ctl.fire("PLAYER_LOGIN")
      ctl.advance(5)
      ctl.fire("PLAYER_LOGOUT")
      T.eq(own.readOnly, true)
      T.eq(env.AzerothAquariumDB, saved)
      T.deepEq(saved, before)
      T.eq(env.AzerothAquariumExport, nil)
    end
  end)
end)
