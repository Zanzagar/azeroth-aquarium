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
    T.eq(SD.CHAR_SCHEMA, 2)
    T.eq(type(SD.charMigrations[2]), "function", "a migration to 2")
    local layout = { w = 600, h = 400, x = 10, y = -5 }
    local db, rep = SD.Load({ schema = 1, ui = { tank = layout } }, SD.CharDefaults, SD.CHAR_SCHEMA, SD.charMigrations)
    T.deepEq(rep.applied, { 2 })
    T.eq(db.schema, 2)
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
  T.it("migrates a schema-1 account: keeps its capture and adds the two evidence buffers", function()
    local raw = { schema = 1, capture = { enabled = true, meta = { x = 1 }, apiPresence = {}, events = { { e = "E" } }, catches = { { itemID = 1 } }, sessions = 3 } }
    local db, rep = SD2.Load(raw, SD2.AccountDefaults, SD2.ACCOUNT_SCHEMA, SD2.accountMigrations)
    T.eq(db.schema, 2)
    T.deepEq(rep.applied, { 2 })
    T.eq(type(db.capture.windows), "table")
    T.eq(type(db.capture.errors), "table")
    T.eq(db.capture.sessions, 3, "existing capture data kept")
    T.eq(#db.capture.catches, 1)
  end)
  T.it("a schema-1 build opens schema-2 data read-only rather than rewriting it", function()
    local raw = { schema = 2, capture = {} }
    local _, rep = SD2.Load(raw, SD2.AccountDefaults, 1, SD2.accountMigrations)
    T.truthy(rep.future)
  end)
end)
