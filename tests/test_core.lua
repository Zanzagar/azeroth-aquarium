local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function core()
  local env = W.new()
  local ns = W.loadAddon(env)
  return ns, env
end

T.describe("Util", function()
  local ns = core()
  local U = ns.Util
  T.it("mergeDefaults fills missing keys and keeps existing values", function()
    local db = { a = 1, nested = { x = 5 } }
    U.mergeDefaults(db, { a = 9, b = 2, nested = { x = 0, y = 7 }, list = { 1, 2 } })
    T.deepEq(db, { a = 1, b = 2, nested = { x = 5, y = 7 }, list = { 1, 2 } })
  end)
  T.it("mergeDefaults deep-copies defaults so later edits do not leak", function()
    local defaults = { t = { v = 1 } }
    local db = U.mergeDefaults({}, defaults)
    db.t.v = 99
    T.eq(defaults.t.v, 1)
  end)
  T.it("pushCapped keeps the newest max entries in order", function()
    local arr = {}
    for i = 1, 7 do U.pushCapped(arr, i, 3) end
    T.deepEq(arr, { 5, 6, 7 })
  end)
  T.it("weightedPick follows the weights with an injected rng", function()
    local entries = { { id = "a", weight = 1 }, { id = "b", weight = 3 } }
    T.eq(U.weightedPick(entries, function() return 0.0 end).id, "a")
    T.eq(U.weightedPick(entries, function() return 0.24 end).id, "a")
    T.eq(U.weightedPick(entries, function() return 0.26 end).id, "b")
    T.eq(U.weightedPick(entries, function() return 0.999 end).id, "b")
    T.eq(U.weightedPick({ { weight = 0 } }, function() return 0.5 end), nil)
  end)
end)

T.describe("EventBus", function()
  local ns = core()
  T.it("calls handlers in registration order and supports Off", function()
    local bus, log = ns.EventBus.new(), {}
    local t1 = bus:On("x", function(v) log[#log + 1] = "1" .. v end)
    bus:On("x", function(v) log[#log + 1] = "2" .. v end)
    T.eq(bus:Emit("x", "a"), 2)
    bus:Off(t1)
    bus:Emit("x", "b")
    T.deepEq(log, { "1a", "2a", "2b" })
  end)
  T.it("isolates a failing handler and reports it", function()
    local errors = {}
    local bus = ns.EventBus.new(function(err, ev) errors[#errors + 1] = ev end)
    local ran = false
    bus:On("x", function() error("boom") end)
    bus:On("x", function() ran = true end)
    bus:Emit("x")
    T.truthy(ran, "second handler ran")
    T.deepEq(errors, { "x" })
  end)
end)

T.describe("SavedData", function()
  local ns = core()
  local SD = ns.SavedData
  T.it("creates defaults for a first run", function()
    local db, rep = SD.Load(nil, SD.AccountDefaults, SD.ACCOUNT_SCHEMA, SD.accountMigrations)
    T.truthy(rep.created)
    T.eq(db.schema, SD.ACCOUNT_SCHEMA)
    T.eq(db.capture.enabled, true)
  end)
  T.it("runs migrations in order from the stored schema and fills new defaults", function()
    local calls = {}
    local migrations = {
      [2] = function(db) calls[#calls + 1] = 2; db.renamed = db.old; db.old = nil end,
      [3] = function(db) calls[#calls + 1] = 3; db.renamed = db.renamed .. "!" end,
    }
    local defaults = function() return { schema = 3, renamed = "", fresh = true } end
    local db, rep = SD.Load({ schema = 1, old = "v" }, defaults, 3, migrations)
    T.deepEq(calls, { 2, 3 })
    T.deepEq(rep.applied, { 2, 3 })
    T.eq(db.renamed, "v!")
    T.eq(db.fresh, true)
    T.eq(db.schema, 3)
  end)
  -- Codex integration pass 1: the tank's render settings (ui.renderMode, ui.modelCap) are saved keys,
  -- and AGENTS.md says every schema change ships a migration and a test.
  T.it("character schema 2 holds the tank's render settings: schema-1 data migrates and keeps its layout", function()
    T.eq(SD.CHAR_SCHEMA, 3)
    T.eq(type(SD.charMigrations[2]), "function", "a migration to 2")
    local layout = { w = 600, h = 400, x = 10, y = -5 }
    local db, rep = SD.Load({ schema = 1, ui = { tank = layout } }, SD.CharDefaults, SD.CHAR_SCHEMA, SD.charMigrations)
    T.deepEq(rep.applied, { 2, 3 })
    T.eq(db.schema, 3)
    T.deepEq(db.ui.tank, { w = 600, h = 400, x = 10, y = -5 })
    T.eq(db.ui.renderMode, nil, "the look stays the 2d default until chosen")
    -- A schema-1 build opens schema-2 data read-only, so it never rewrites the new keys.
    local raw = { schema = 2, ui = { renderMode = "scene", modelCap = 6 } }
    local old, orep = SD.Load(raw, SD.CharDefaults, 1, {})
    T.truthy(orep.future)
    T.eq(old, raw)
  end)
  T.it("returns data from a newer schema untouched and flags it", function()
    local raw = { schema = 99, keep = { 1 } }
    local db, rep = SD.Load(raw, SD.AccountDefaults, SD.ACCOUNT_SCHEMA, SD.accountMigrations)
    T.truthy(rep.future)
    T.eq(db, raw)
    T.eq(db.capture, nil, "no defaults merged into future data")
  end)
end)

T.describe("SavedData account schema 2 (capture.windows and capture.errors)", function()
  local W2 = dofile("tests/stubs/wow_env.lua")
  local env2 = W2.new()
  local ns2 = W2.loadAddon(env2)
  local SD2 = ns2.SavedData
  -- The owner's only client capture is schema 1, so its path to the current schema runs every migration since.
  T.it("migrates a schema-1 account through schemas 2 to 7: keeps its capture and adds the evidence buffers", function()
    local raw = { schema = 1, capture = { enabled = true, meta = { x = 1 }, apiPresence = {}, events = { { e = "E" } }, catches = { { itemID = 1 } }, sessions = 3 } }
    local db, rep = SD2.Load(raw, SD2.AccountDefaults, SD2.ACCOUNT_SCHEMA, SD2.accountMigrations)
    T.eq(db.schema, 7)
    T.deepEq(rep.applied, { 2, 3, 4, 5, 6, 7 })
    T.eq(type(db.capture.windows), "table")
    T.eq(type(db.capture.errors), "table")
    T.deepEq(db.capture.afk, {}, "account schema 4's AFK list")
    T.eq(db.capture.sessions, 3, "existing capture data kept")
    T.eq(#db.capture.catches, 1)
  end)
  T.it("a schema-1 build opens schema-2 data read-only rather than rewriting it", function()
    local raw = { schema = 2, capture = {} }
    local _, rep = SD2.Load(raw, SD2.AccountDefaults, 1, SD2.accountMigrations)
    T.truthy(rep.future)
  end)
end)

-- Account schema 3: the fields Capture/Probe.lua added when it began filing each Catch verdict under the record whose
-- read listed its unit. Verdicts gain catchWindow, catchAt and catchUnitAt, and how = "window" for one filed in its
-- record (capture.windows); one no record holds goes into the general ring with how = "none". Merged slots gain srcIds
-- and srcTags, in both. AGENTS.md: every schema change ships a migration and a test.
T.describe("SavedData account schema 3 (the probe's verdict and slot fields)", function()
  local W3 = dofile("tests/stubs/wow_env.lua")
  local env3 = W3.new()
  local ns3 = W3.loadAddon(env3)
  local SD3 = ns3.SavedData
  local copy = ns3.Util.deepCopy

  -- A save from the build before window ids (account schema 2), SYNTHETIC: every ID is 99xxxx. Its verdicts were filed
  -- by inference (how = "fifo" and "item" in the records, "none" in the general ring) and carry no catchWindow, catchAt
  -- or catchUnitAt; its slot that merges two loot sources has srcKinds but no srcIds or srcTags. Every default capture
  -- key is present, so the defaults merge adds nothing and the capture must come out exactly as it went in.
  local function schema2Save()
    local slot = { slotType = 1, link = "|cnIQ1:|Hitem:990001::::::::39:1490:::::::::|h[Test Smallfish]|h|r",
      itemID = 990001, texture = 991001, name = "Test Smallfish", qty = 2, quality = 1, locked = false, isQuest = false,
      srcKind = "GameObject", srcId = 990901, srcTag = "4E2A3B", nSources = 2, srcKinds = { "GameObject", "GameObject" } }
    local function read(t) return { t = t, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 1, slots = { copy(slot) },
      channelSpell = 990100, channelAge = 7.3 } end
    return { schema = 2, capture = {
      enabled = true, sessions = 4, meta = { build = { toc = 16001 } }, apiPresence = { IsFishingLoot = "function" },
      catches = { { itemID = 990001, qty = 2, t = 1000.5 } },
      events = { read(1000.5), { t = 1030.2, e = "CATCH_CONFIRMED", confirmed = true, itemID = 990003, qty = 1, kind = "fish",
        how = "none" } },
      errors = { { where = "bus:CATCH_CONFIRMED", msg = "boom", n = 2, first = 1795000010, last = 1795000020, t = 1010.5 } },
      windows = {
        { id = "4.1", t0 = 1000.5, at = 1795000000, map = 990701, closes = 1, ended = "tail",
          cast = { spell = 990100, name = "Fishing", t = 993.2, start = { spell = 990100, name = "Fishing", t = 993.2 } },
          ev = { read(1000.5), { t = 1000.64, e = "LOOT_CLOSED" } },
          receipts = { { t = 1000.68, itemID = 990001, count = 2 } },
          verdicts = { { t = 1000.7, confirmed = true, itemID = 990001, qty = 2, kind = "fish", how = "fifo", window = "4.1" } } },
        { id = "4.2", t0 = 1012, at = 1795000012, map = 990701, closes = 1, ended = "next",
          ev = { { t = 1012, e = "LOOT_READY", autoLoot = false, isFishing = true, n = 1, slots = {
            { slotType = 1, itemID = 990002, qty = 1, srcKind = "GameObject", srcId = 990950, srcTag = "000B01", nSources = 1 } } } },
          receipts = {},
          verdicts = { { t = 1015.1, confirmed = false, itemID = 990002, qty = 1, kind = "junk", reason = "leftInWindow",
            how = "item", window = "4.2" } } },
      },
    } }
  end

  -- Account schema 3 was the current schema until account schema 4 (below), and that one until account schema 5
  -- then 6 and 7 (tests/test_schema5.lua and tests/test_schema7.lua).
  T.it("has a migration to it, and a first run creates schema 7", function()
    T.eq(type(SD3.accountMigrations[3]), "function", "a migration to 3")
    local db, rep = SD3.Load(nil, SD3.AccountDefaults, SD3.ACCOUNT_SCHEMA, SD3.accountMigrations)
    T.truthy(rep.created)
    T.eq(db.schema, 7)
    local env = W3.new()
    W3.boot(env)
    T.eq(env.AzerothAquariumDB.schema, 7, "what a first login saves")
  end)

  T.it("migrates a schema-2 save whose verdicts carry no Catch window: every capture record stays as it was", function()
    local raw = schema2Save()
    local before = copy(raw.capture)
    local db, rep = SD3.Load(raw, SD3.AccountDefaults, SD3.ACCOUNT_SCHEMA, SD3.accountMigrations)
    T.eq(rep.from, 2)
    T.deepEq(rep.applied, { 3, 4, 5, 6, 7 })
    T.falsy(rep.future)
    T.eq(db, raw, "migrated in place")
    T.eq(db.schema, 7)
    local want = copy(before)
    want.afk = {} -- account schema 4's AFK list is the only key added to the capture
    T.deepEq(db.capture, want, "the capture after the migrations")
    T.eq(db.capture.windows[1].verdicts[1].catchWindow, nil, "no Catch window is made up for an inferred verdict")
  end)

  T.it("the addon boots a schema-2 save: it saves schema 7, keeps the window records and goes on recording", function()
    local raw = schema2Save()
    local before = copy(raw.capture)
    local env, ctl = W3.new()
    local ns = W3.boot(env, { AzerothAquariumDB = raw })
    T.falsy(ns.readOnly)
    T.deepEq(ns.dbReport.applied, { 3, 4, 5, 6, 7 })
    T.eq(env.AzerothAquariumDB.schema, 7)
    local cap = env.AzerothAquariumDB.capture
    T.deepEq(cap.windows, before.windows, "the window records")
    T.deepEq(cap.catches, before.catches, "the catch records")
    T.deepEq(cap.errors, before.errors, "the errors")
    T.eq(cap.sessions, 5, "this login counts as session 5")
    T.eq(#ctl.errors, 0)
  end)

  T.it("loads a schema-3 save, new fields and all: only the later migrations run, not read-only, every record as it was", function()
    local raw = schema2Save()
    raw.schema = 3
    local v = raw.capture.windows[1].verdicts[1]
    v.how, v.catchWindow, v.catchAt, v.catchUnitAt = "window", 1, 1000.5, 1000.5
    local s = raw.capture.windows[1].ev[1].slots[1]
    s.srcIds, s.srcTags = { 990901, 990902 }, { "4E2A3B", "FEED01" }
    local before = copy(raw.capture)
    local db, rep = SD3.Load(raw, SD3.AccountDefaults, SD3.ACCOUNT_SCHEMA, SD3.accountMigrations)
    T.falsy(rep.future)
    T.deepEq(rep.applied, { 4, 5, 6, 7 })
    T.eq(db.schema, 7)
    local want = copy(before)
    want.afk = {}
    T.deepEq(db.capture, want)
  end)

  -- The deployed build before schema 3 (account schema 2) must open a save this build wrote read-only, as a schema-1 build
  -- opens schema-2 data (above): a downgrade never rewrites it.
  T.it("a schema-2 build opens schema-3 data read-only rather than rewriting it", function()
    local raw = { schema = 3, capture = {} }
    local db, rep = SD3.Load(raw, SD3.AccountDefaults, 2, SD3.accountMigrations)
    T.truthy(rep.future)
    T.eq(db, raw)
    T.deepEq(raw, { schema = 3, capture = {} }, "nothing written into it")
  end)
end)

-- Account schema 4 (W1 "Lantern": docs/design/asap-plan.md section 2.8): the account-wide settings ("When AFK" and
-- "Sounds"), the export line's sequence number and capture.afk, W1's AFK evidence (P33-P35). Later W1 slices update
-- these values under the same schema. AGENTS.md requires a migration and test for every schema change.
T.describe("SavedData account schema 4 (settings, export.seq and capture.afk)", function()
  local W4 = dofile("tests/stubs/wow_env.lua")
  local env4 = W4.new()
  local ns4 = W4.loadAddon(env4)
  local SD4 = ns4.SavedData

  -- The settings of a new save: this schema's two, account schema 5's four, the Line and the two Path settings.
  local SETTINGS = { afk = "pause", sound = true, verbosity = 1, popups = true, keep = { mode = "rule" }, places = {}, line = true, feats = "all", goals = false }

  T.it("has a migration to it, below the current account schema 7, a first run creates the settings, export and AFK list", function()
    T.eq(SD4.ACCOUNT_SCHEMA, 7)
    T.eq(type(SD4.accountMigrations[4]), "function", "a migration to 4")
    local db, rep = SD4.Load(nil, SD4.AccountDefaults, SD4.ACCOUNT_SCHEMA, SD4.accountMigrations)
    T.truthy(rep.created)
    T.eq(db.schema, 7)
    T.deepEq(db.settings, SETTINGS, "Pause is the default (owner-forks.md#decided-round3-defaults-2026-12-07)")
    T.deepEq(db.export, { seq = 0 })
    T.deepEq(db.capture.afk, {})
    local env = W4.new()
    W4.boot(env)
    T.eq(env.AzerothAquariumDB.schema, 7, "what a first login saves")
    T.deepEq(env.AzerothAquariumDB.settings, SETTINGS)
  end)

  -- The owner's real capture (CLIENT-VERIFIED, account schema 3: tests/test_client_fixtures.lua) is the save his next
  -- login migrates. Loaded as data, as tools/capture-report.lua loads it.
  local function loadCapture(name)
    local chunk = assert(loadfile("fixtures/captures/" .. name))
    local data = {}
    setfenv(chunk, data)
    chunk()
    return data.AzerothAquariumDB
  end

  T.it("migrates the owner's schema-3 capture: every capture field unchanged, an empty AFK list, the new defaults", function()
    local raw = loadCapture("capture-20261207-161832-1.lua")
    T.eq(raw.schema, 3, "the capture as the client wrote it")
    local before = ns4.Util.deepCopy(raw)
    local db, rep = SD4.Load(raw, SD4.AccountDefaults, SD4.ACCOUNT_SCHEMA, SD4.accountMigrations)
    T.eq(rep.from, 3)
    T.deepEq(rep.applied, { 4, 5, 6, 7 })
    T.falsy(rep.future)
    T.eq(db.schema, 7)
    local want = ns4.Util.deepCopy(before.capture)
    want.afk = {}
    T.deepEq(db.capture, want, "the capture after the migration")
    T.deepEq(db.settings, SETTINGS)
    T.deepEq(db.export, { seq = 0 })
    local keys = {}
    for k in pairs(db) do keys[#keys + 1] = k end
    table.sort(keys)
    T.eq(table.concat(keys, " "),
      "aquarium capture clock codex counts export feats food keeper kinship logs orders pity rested schema seed settings stall wallet",
      "no other top-level key")
  end)

  local function migrated(raw)
    local db, rep = SD4.Load(raw, SD4.AccountDefaults, SD4.ACCOUNT_SCHEMA, SD4.accountMigrations)
    T.deepEq(rep.applied, { 4, 5, 6, 7 })
    return db
  end

  T.it("repairs a damaged settings, export or AFK list that is not a table, and touches nothing else in the capture", function()
    local db = migrated({ schema = 3, settings = "loud", export = 7,
      capture = { enabled = false, sessions = 2, afk = "x", windows = "damaged", errors = 5 } })
    T.deepEq(db.settings, SETTINGS)
    T.deepEq(db.export, { seq = 0 })
    T.deepEq(db.capture.afk, {})
    T.eq(db.capture.windows, "damaged", "migration 4 repairs only its own keys")
    T.eq(db.capture.errors, 5)
    T.eq(db.capture.enabled, false, "the capture stays off")
    T.eq(db.capture.sessions, 2)
    local gone = migrated({ schema = 3, capture = "gone" })
    T.deepEq(gone.capture.afk, {}, "a capture that is not a table becomes one, as account schema 2's migration does")
    T.eq(gone.capture.enabled, true)
  end)

  T.it("repairs an AFK choice other than pause or watch, a sound that is not a boolean, and a seq that is not a whole number >= 0", function()
    for _, bad in ipairs({ "loud", "Watch", "PAUSE", 1, true }) do
      local db = migrated({ schema = 3, settings = { afk = bad, sound = false } })
      T.eq(db.settings.afk, "pause", "afk " .. tostring(bad))
      T.eq(db.settings.sound, false, "a valid sound is kept beside a bad afk")
    end
    for _, bad in ipairs({ "yes", 1, 0, "false" }) do
      local db = migrated({ schema = 3, settings = { afk = "watch", sound = bad } })
      T.eq(db.settings.sound, true, "sound " .. tostring(bad))
      T.eq(db.settings.afk, "watch", "a valid afk is kept beside a bad sound")
    end
    for _, bad in ipairs({ -1, 2.5, -0.5, "3", 0 / 0, math.huge, true }) do
      local db = migrated({ schema = 3, export = { seq = bad } })
      T.eq(db.export.seq, 0, "seq " .. tostring(bad))
    end
  end)

  T.it("keeps every valid value: the AFK choice, the sound, the seq and the AFK records already there", function()
    local db = migrated({ schema = 3, settings = { afk = "watch", sound = false, later = 1 }, export = { seq = 41 },
      capture = { afk = { { e = "flag", t = 1000, v = true } } } })
    T.deepEq(db.settings, { afk = "watch", sound = false, later = 1, verbosity = 1, popups = true, keep = { mode = "rule" }, places = {}, line = true, feats = "all", goals = false })
    T.deepEq(db.export, { seq = 41 })
    T.deepEq(db.capture.afk, { { e = "flag", t = 1000, v = true } })
    T.eq(migrated({ schema = 3, settings = { afk = "pause", sound = true }, export = { seq = 0 } }).settings.afk, "pause")
  end)

  -- The build before W1 (account schema 3) must open a save this build wrote read-only: a downgrade never rewrites it.
  T.it("a schema-3 build opens schema-4 data read-only rather than rewriting it", function()
    local function save() return { schema = 4, settings = { afk = "watch", sound = true }, export = { seq = 2 }, capture = { afk = {} } } end
    local raw = save()
    local db, rep = SD4.Load(raw, SD4.AccountDefaults, 3, SD4.accountMigrations)
    T.truthy(rep.future)
    T.eq(db, raw)
    T.deepEq(raw, save(), "nothing written into it")
  end)

  -- The Keeper’s Path is account schema 7, so a schema-8 save is the first one this build cannot read. The next rung keeps
  -- W1's keys, so the save holds them too: a read-only login must write none of them.
  T.it("returns a schema-8 save untouched and flags it, and the addon then runs read-only", function()
    local function schema8Save()
      return { schema = 8, settings = { afk = "watch", sound = false }, export = { seq = 3 },
        capture = { enabled = true, sessions = 9, afk = { { e = "flag", t = 1000, v = false } },
          windows = { { id = "9.1", verdicts = {
            { confirmed = true, itemID = 990001, qty = 1, how = "window", window = "9.1", catchWindow = 1, catchAt = 1000.5,
              catchUnitAt = 1000.5 } } } } }, tank = { residents = { { itemID = 990001 } } } }
    end
    local raw = schema8Save()
    local db, rep = SD4.Load(raw, SD4.AccountDefaults, SD4.ACCOUNT_SCHEMA, SD4.accountMigrations)
    T.truthy(rep.future)
    T.eq(db, raw)
    T.deepEq(raw, schema8Save(), "nothing written into future data")
    T.eq(raw.capture.errors, nil, "no defaults merged into future data")
    local env, ctl = W4.new()
    local saved = schema8Save()
    local ns = W4.boot(env, { AzerothAquariumDB = saved })
    T.truthy(ns.readOnly)
    T.eq(env.AzerothAquariumDB, saved)
    T.deepEq(saved, schema8Save(), "a login records nothing into it")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("Character credit for Fishing", function()
  local sd = core().SavedData
  T.it("moves a character with an old tank layout to schema 3 with no claims", function()
    local old = { schema = 2, ui = { modelCap = 4 } }
    local db, report = sd.Load(old, sd.CharDefaults, sd.CHAR_SCHEMA, sd.charMigrations)
    T.eq(db, old)
    T.eq(db.schema, 3)
    T.deepEq(report.applied, { 3 })
    T.eq(db.ui.modelCap, 4)
    T.deepEq(db.credit, { feats = {} })
    db.credit.fishing = 7
    T.eq(sd.Load(db, sd.CharDefaults, sd.CHAR_SCHEMA, sd.charMigrations).credit.fishing, 7)
    db.credit = "damaged"
    T.deepEq(sd.Load(db, sd.CharDefaults, sd.CHAR_SCHEMA, sd.charMigrations).credit, { feats = {} })
  end)
end)
