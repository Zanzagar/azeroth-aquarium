-- tools/replay.lua: a capture's loot windows replayed through Adapters/Catch in the stub client, verdict by verdict
-- against the ones the client recorded. Stub-verified: the fixtures under fixtures/replay/ are SYNTHETIC (99xxxx IDs),
-- recorded from the stub client by fixtures/replay/generator/make-fixtures.lua; only fixtures/captures/ holds client
-- evidence.
local T = ...
local Replay = assert(loadfile("tools/replay.lua"))()

-- Replay.main with its printed lines collected: returns the exit status and the lines.
local function run(path, opts)
  local lines = {}
  opts = opts or {}
  opts.print = function(line) lines[#lines + 1] = line end
  local status = Replay.main({ path }, opts)
  return status, lines
end

local function hasLine(lines, text)
  for _, l in ipairs(lines) do
    if l:find(text, 1, true) then return l end
  end
  return nil
end

local function shown(lines) return "\n" .. table.concat(lines, "\n") end

local function only(list, msg)
  T.eq(#list, 1, msg)
  return list[1]
end

T.describe("Replaying a capture", function()
  T.it("reports nothing to replay for the crafting capture, which has no capture.windows, and exits 0", function()
    local status, lines = run("fixtures/captures/capture-20261201-043743-1.lua")
    T.eq(status, 0, shown(lines))
    T.truthy(hasLine(lines, "nothing to replay"), shown(lines))
  end)
end)

-- Each synthetic fixture (fixtures/replay/make-fixtures.lua says what it plays), and what each of its windows should
-- be judged, written out from the scenario: { window id, status, the recorded verdicts }.
local FIXTURES = {
  { "auto-loot-on", {
    { "1.1", "MATCH", "CONFIRMED 990001x1" },
    { "1.2", "MATCH", "CONFIRMED 990002x1 inferred" }, -- IsFishingLoot read false at the only READY
    { "1.3", "MATCH", "CONFIRMED 990001x2" }, -- a stack of 2 in one slot, one "x2" receipt
    { "1.4", "NO-VERDICT", "" } } }, -- a chest after the catch, no new cast: 1.3 used the cast
  { "auto-loot-off", {
    { "1.1", "MATCH", "CONFIRMED 990001x1" },
    { "1.2", "MATCH", "UNCONFIRMED 990001x1 leftInWindow" },
    { "1.3", "MATCH", "CONFIRMED 990001x1, UNCONFIRMED 990002x1 noReceipt" } } },
  { "double-ready", {
    { "1.1", "MATCH", "CONFIRMED 990001x1" },
    { "1.2", "MATCH", "CONFIRMED 990001x1" },
    { "1.3", "MATCH", "CONFIRMED 990003x1" } } },
  { "late-receipt", {
    { "1.1", "MATCH", "CONFIRMED 990001x1" }, -- its receipt came after window 1.2's READY
    { "1.2", "MATCH", "CONFIRMED 990002x1" },
    { "1.3", "MATCH", "CONFIRMED 990003x1" }, -- the same: its receipt came during 1.4, which holds the same fish
    { "1.4", "MATCH", "UNCONFIRMED 990003x1 leftInWindow" } } },
  { "mob-after-cast", {
    { "1.1", "NO-VERDICT", "" }, -- the mob: no catch, on either side
    { "1.2", "MATCH", "CONFIRMED 990001x1 inferred" } } },
  { "pool", {
    { "1.1", "MATCH", "CONFIRMED 990001x1" },
    { "1.2", "MATCH", "UNCONFIRMED 990003x1 leftInWindow" },
    { "1.3", "MATCH", "CONFIRMED 990003x1" }, -- taken while 1.2's fish of the same kind still awaited a receipt
    { "1.4", "MATCH", "CONFIRMED 990001x1" } } },
  { "full-bags", {
    { "1.1", "MATCH", "UNCONFIRMED 990001x1 bagsFull" },
    { "1.2", "MATCH", "CONFIRMED 990003x1" } } },
  -- Catch joined the bobber's read to the mob's window (it reads only item slots, so money or currency names no source
  -- for it); the fish is the bobber's record's, whose read listed it, though Catch's window opened at the mob's read.
  { "mob-money-only", {
    { "1.1", "NO-VERDICT", "" }, -- the mob: money is no catch
    { "1.2", "MATCH", "CONFIRMED 990001x1" } } },
  { "mob-currency-only", {
    { "1.1", "NO-VERDICT", "" }, -- the mob: currency is no catch
    -- Left in the window. noReceipt, not leftInWindow: Catch counts the mob's cleared slot for the window it joined.
    { "1.2", "MATCH", "UNCONFIRMED 990001x1 noReceipt" } } },
}

local function fixturePath(name) return "fixtures/replay/" .. name .. ".lua" end

local function readFile(path)
  local f = assert(io.open(path, "rb"))
  local text = f:read("*a")
  f:close()
  return text
end

local function listing(dir)
  local p = assert(io.popen("ls -1 " .. dir))
  local names = {}
  for line in p:lines() do names[#names + 1] = line end
  p:close()
  table.sort(names) -- ls sorts by the locale's collation; compare in byte order whatever it is
  return names
end

T.describe("The fixture files", function()
  T.it("are exactly the captures listed here: every capture in fixtures/replay/ is replayed below", function()
    local want = { "README.md", "generator", "mismatch" }
    for _, fx in ipairs(FIXTURES) do want[#want + 1] = fx[1] .. ".lua" end
    table.sort(want)
    T.eq(table.concat(listing("fixtures/replay"), " "), table.concat(want, " "))
    T.eq(table.concat(listing("fixtures/replay/mismatch"), " "), "stack-counted-as-one.lua")
  end)

  T.it("are what fixtures/replay/generator/make-fixtures.lua records today (regenerate them when it differs)", function()
    local F = dofile("fixtures/replay/generator/make-fixtures.lua")
    local files = F.files()
    T.eq(#files, #FIXTURES + 1)
    for _, file in ipairs(files) do
      T.truthy(readFile(file.path) == file.text, file.path .. " differs from what the generator records now")
    end
  end)
end)

local function statusOf(result)
  local out = {}
  for _, w in ipairs(result.windows) do out[#out + 1] = ("%s %s: %s"):format(w.id, w.status, table.concat(w.recorded, ", ")) end
  return table.concat(out, "\n")
end

T.describe("The synthetic fixtures", function()
  for _, fx in ipairs(FIXTURES) do
    local name, want = fx[1], fx[2]
    T.it(name .. ": every window replays to the verdicts the client recorded, and the replay exits 0", function()
      local result = Replay.run(Replay.load(fixturePath(name)))
      T.eq(#result.windows, #want, statusOf(result))
      for i, w in ipairs(want) do
        local got = result.windows[i]
        T.eq(got.id, w[1])
        T.eq(table.concat(got.recorded, ", "), w[3], "what the client recorded for " .. w[1])
        T.eq(got.status, w[2], w[1] .. "\n" .. statusOf(result) .. "\nreplayed " .. table.concat(got.replayed, ", "))
      end
      T.eq(result.counts.MISMATCH, 0)
      local status, lines = run(fixturePath(name))
      T.eq(status, 0, shown(lines))
      T.truthy(hasLine(lines, "SYNTHETIC"), "the report says the capture is synthetic" .. shown(lines))
    end)
  end

  -- The build deployed before window ids (Capture/Probe.lua filing verdicts by inference) records verdicts without
  -- catchWindow or catchUnitAt: a verdict it misfiled shows as a MISMATCH in two neighbouring windows, so the report says
  -- so. Each scenario is played again with Catch's window ids and unit reads kept from the probe, which then files every
  -- verdict by inference as that build does; its capture must replay as the scenario's fixture does.
  T.it("replays every scenario as the build before window ids records it, noting its verdicts carry no Catch window", function()
    local F = dofile("fixtures/replay/generator/make-fixtures.lua")
    for _, sc in ipairs(F.scenarios) do
      local s, env, ctl, ns = F.session()
      local emit = ns.bus.Emit
      ns.bus.Emit = function(bus, event, c, ...)
        if (event == "CATCH_CONFIRMED" or event == "CATCH_UNCONFIRMED") and type(c) == "table" then
          c.windowID, c.windowAt, c.unitAt = nil, nil, nil
        end
        return emit(bus, event, c, ...)
      end
      sc.play(s)
      T.eq(#ctl.errors, 0, sc.name .. ": a Lua error while playing")
      local db = env.AzerothAquariumDB
      db.capture.meta.fishingSpells = { F.ids.FISHING }
      for _, w in ipairs(db.capture.windows) do
        for _, v in ipairs(w.verdicts) do T.truthy(v.catchWindow == nil and v.catchUnitAt == nil, sc.name) end
      end
      local result = Replay.run(db)
      T.eq(result.counts.MISMATCH, 0, sc.name .. "\n" .. statusOf(result))
      T.eq(statusOf(result), statusOf(Replay.run(Replay.load(fixturePath(sc.name)))), sc.name .. ": as its fixture replays")
      local lines = Replay.lines(result, sc.name)
      T.truthy(hasLine(lines, "carry no Catch window"), sc.name .. shown(lines))
    end
    local current = Replay.lines(Replay.run(Replay.load(fixturePath("pool"))), "pool")
    T.falsy(hasLine(current, "carry no Catch window"), "verdicts that name their window need no note")
  end)

  -- Neither tool reads the account schema (Core/SavedData.lua): the same capture replays and reports alike whether it
  -- says schema 1 (as the owner's crafting capture does), 2, 3 (as his mob-loot capture does), 4, 5, 6 or 7. The fixtures all
  -- say 7 since account schema 7, so this keeps the older numbers covered.
  T.it("replays and reports a capture the same whether it says account schema 1, 2, 3, 4, 5, 6 or 7", function()
    local Report = assert(loadfile("tools/capture-report.lua"))()
    local function replayed(result)
      local out = { statusOf(result) }
      for _, w in ipairs(result.windows) do out[#out + 1] = w.id .. " replayed " .. table.concat(w.replayed, ", ") end
      return table.concat(out, "\n")
    end
    local base = Replay.load(fixturePath("mob-money-only"))
    T.eq(base.schema, 7, "the fixture as this build records it")
    local want, wantReport = replayed(Replay.run(base)), Report.lines(base)
    for _, schema in ipairs({ 1, 2, 3, 4, 5, 6 }) do
      local db = Replay.load(fixturePath("mob-money-only"))
      db.schema = schema
      T.eq(replayed(Replay.run(db)), want, "replayed at schema " .. schema)
      local report = Report.lines(db)
      T.eq(report[1], (wantReport[1]:gsub("^schema 7,", "schema " .. schema .. ",")), "the report's first line")
      T.eq(table.concat(report, "\n", 2), table.concat(wantReport, "\n", 2), "the rest of the report at schema " .. schema)
    end
  end)
end)

-- Three deliberate Catch mutations, each injected into every fresh Catch the replay boots (opts.prepare), and the
-- windows each must turn into a MISMATCH ("<fixture> <window>").
local MUTATIONS = {
  { "confirm from any window", function(ns)
    -- Catch lets a receipt confirm a unit of an earlier window only if that window has more clears than confirmed
    -- slots (w.clears > w.taken); a taken count that never catches up lets every window's units count.
    local windowFor = ns.Catch.WindowFor
    ns.Catch.WindowFor = function(self, ...)
      local w = windowFor(self, ...)
      w.taken = -math.huge
      return w
    end
  end, { "pool 1.2", "pool 1.3" } }, -- 1.3's receipt confirms the fish left in 1.2
  { "a stack counted as 1", function(ns)
    local read = ns.Catch.ReadSlots
    ns.Catch.ReadSlots = function(self)
      local slots = read(self)
      for _, s in ipairs(slots) do s.qty = 1 end
      return slots
    end
  end, { "auto-loot-on 1.3" } },
  { "inference disabled", function(ns) ns.Catch.Inferable = function() return false end end,
    { "auto-loot-on 1.2", "mob-after-cast 1.2" } }, -- the two windows IsFishingLoot never vouched for
  -- Not in the brief's three: the replay must also catch verdicts the client never made.
  { "anything inferred (a mob or a chest is a catch)", function(ns) ns.Catch.Inferable = function() return true end end,
    { "auto-loot-on 1.4", "mob-after-cast 1.1" } },
}

T.describe("Catch mutations the replay catches", function()
  for _, m in ipairs(MUTATIONS) do
    local label, mutate, want = m[1], m[2], m[3]
    T.it(label .. ": exactly the windows it changes are MISMATCHes, and the replay exits 1", function()
      local mismatched = {}
      for _, fx in ipairs(FIXTURES) do
        local result = Replay.run(Replay.load(fixturePath(fx[1])), { prepare = mutate })
        for _, w in ipairs(result.windows) do
          if w.status == "MISMATCH" then mismatched[#mismatched + 1] = fx[1] .. " " .. w.id end
        end
      end
      T.eq(table.concat(mismatched, ", "), table.concat(want, ", "))
      local status, lines = run(fixturePath(want[1]:match("^(%S+)")), { prepare = mutate })
      T.eq(status, 1, shown(lines))
      T.truthy(hasLine(lines, "window " .. want[1]:match("(%S+)$") .. " MISMATCH"), shown(lines))
    end)
  end
end)

-- Regression tests from the slice's first adversarial (Codex) review: each reproduced a claim before its fix. The
-- scenarios are played live in the stub client the way the fixtures were (fixtures/replay/generator/make-fixtures.lua),
-- then replayed from what the probe recorded.
local F = dofile("fixtures/replay/generator/make-fixtures.lua")
local ids = F.ids

local function played(play)
  local s, env, ctl = F.session()
  play(s, ctl)
  T.eq(#ctl.errors, 0, "a Lua error while playing")
  local db = env.AzerothAquariumDB
  db.capture.meta.fishingSpells = { ids.FISHING }
  return db
end

T.describe("What a window's replay feeds Catch (Codex review, pass 1)", function()
  -- Finding 4: warm-up reached back 35 s from a window's opening, missing a window opened 41 s before whose fish was
  -- still due, so its receipt confirmed the next window's fish in the replay.
  T.it("every earlier window of the session: a window open for 39 s still owns the receipt after it", function()
    local db = played(function(s)
      s.cast(1000)
      s.read(1001, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, F.bobber(1)) })
      s.read(1001.016, "LOOT_OPENED", false, true, { F.slot(ids.FISH, 1, F.bobber(1)) })
      s.clear(1040, 1) -- the player takes the fish after reading the window for 39 s
      s.close(1040.1, 1)
      s.cast(1040.3)
      s.read(1042.5, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, F.bobber(2)) })
      s.read(1042.516, "LOOT_OPENED", false, true, { F.slot(ids.FISH, 1, F.bobber(2)) })
      s.receipt(1042.8, ids.FISH) -- the first window's fish, after the second window opened
      s.close(1043.5, 1, { F.slot(ids.FISH, 1, F.bobber(2)) }) -- the second fish is left in its window
      s.finish(1060)
    end)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 MATCH: CONFIRMED 990001x1\n1.2 MATCH: UNCONFIRMED 990001x1 leftInWindow")
  end)

  -- Finding 5: only the next window's opening read was fed, so an "Inventory is full." in it, while the previous
  -- window's fish was still due, never reached the replay: Catch marks every pending unit bagsFull.
  T.it("what happens after the window until its fish are due: an Inventory is full. in the next window", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.close(1000.1, 1, { F.slot(ids.FISH, 1, ids.POOL) })
      s.read(1002.5, "LOOT_READY", true, true, { F.slot(ids.FISH2, 1, F.bobber(1)) })
      s.bagsFull(1002.6)
      s.close(1002.7, 1, { F.slot(ids.FISH2, 1, F.bobber(1)) })
      s.finish(1010)
    end)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 MATCH: UNCONFIRMED 990001x1 bagsFull\n1.2 MATCH: UNCONFIRMED 990003x1 bagsFull")
  end)

  -- Finding 6: a cast and the window's first read with one time stamp were fed read first, so nothing vouched for
  -- the inferred catch.
  T.it("the cast before a window ahead of that window's first read when both carry the same time", function()
    local db = Replay.load(fixturePath("auto-loot-on"))
    local w = db.capture.windows[2] -- the inferred junk: only the cast before it vouches for it
    w.cast.t = w.ev[1].t
    T.eq(statusOf(Replay.run(db)):match("1%.2 [^\n]*"), "1.2 MATCH: CONFIRMED 990002x1 inferred")
  end)

  -- Finding 3: the second source of a merged slot was rebuilt with a made-up identity, so a re-read naming only that
  -- source split the window in the replay. The probe now keeps every source's ID and spawn tag.
  local function mergedThenOne()
    local A, B = ids.POOL, F.bobber(9)
    return played(function(s)
      local both = F.slot(ids.FISH, 1, A)
      both.sources = { A, 1, B, 1 }
      s.read(1000, "LOOT_READY", false, true, { both })
      s.read(1000.25, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, B) }) -- the same slot, naming only B
      s.clear(1001, 1)
      s.receipt(1001.05, ids.FISH)
      s.close(1001.1, 1)
      s.finish(1010)
    end)
  end
  T.it("every source of a merged slot as the probe kept it: a re-read naming one of them is the same window", function()
    local result = Replay.run(mergedThenOne())
    T.eq(statusOf(result), "1.1 MATCH: CONFIRMED 990001x1")
    T.eq(#result.windows[1].notes, 0)
  end)

  T.it("notes a merged slot whose sources a probe before srcIds kept only the kinds of", function()
    local db = mergedThenOne()
    for _, e in ipairs(db.capture.windows[1].ev) do
      for _, sl in ipairs(e.slots or {}) do sl.srcIds, sl.srcTags = nil, nil end
    end
    local lines = Replay.lines(Replay.run(db), "legacy")
    T.truthy(hasLine(lines, "merges several loot sources"), shown(lines))
  end)

  -- Codex pass 2, finding 2: the probe starts a new record at a re-read after a new cast, but Catch keeps its window
  -- (the same source within 2 s), and that window's fish was confirmed 9 s later. The replay fed record 1 only up
  -- to 5 s after its activity; it now feeds on while a window opened at one of the record's reads has fish pending.
  T.it("everything until the record's own windows have nothing pending, even past the next record", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.cast(1000.5)
      s.read(1001, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) }) -- a new record; the same Catch window
      s.clear(1010, 1)
      s.receipt(1010.1, ids.FISH)
      s.close(1010.2, 1)
      s.finish(1030)
    end)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 MATCH: CONFIRMED 990001x1\n1.2 NO-VERDICT: ")
  end)

  -- A record's replay feeds on until the units listed at its reads are judged, wherever their Catch window opened. Here
  -- a fish read that Catch joined to a money-only mob window (opened in the record before) is taken 9 s later, while
  -- the record after is open: past the fish's record's last event plus DUE_SECONDS.
  T.it("everything until the units listed at the record's reads are judged, even in a window opened before it", function()
    local db = played(function(s)
      s.cast(1000)
      s.read(1002, "LOOT_READY", false, false, { F.money(ids.MOB, 12) }) -- a mob; its LOOT_CLOSED never comes
      s.read(1003, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) }) -- Catch joins it to the mob's window
      s.cast(1003.2)
      s.read(1003.5, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) }) -- a new record after the cast
      s.clear(1012, 1)
      s.receipt(1012.05, ids.FISH)
      s.close(1012.1, 1)
      s.finish(1030)
    end)
    T.eq(#db.capture.windows, 3)
    T.eq(only(db.capture.windows[2].verdicts, "the fish is the second record's").catchAt, 1002, "Catch's window: the mob's")
    T.eq(statusOf(Replay.run(db)), "1.1 NO-VERDICT: \n1.2 MATCH: CONFIRMED 990001x1\n1.3 NO-VERDICT: ")
  end)

  -- The window's own fish is judged at once, then a re-read the probe files in the next record (a cast came between)
  -- joins the window 1.5 s after it opened and lists a second slot. That slot's verdict is the next record's, whose
  -- read listed it (the first record's read never did), though Catch's window opened in the first record.
  T.it("a later read that joins one of the record's windows after its fish were all judged", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.clear(1000, 1)
      s.receipt(1000.05, ids.FISH) -- the window's only fish, confirmed
      s.cast(1000.3)
      s.read(1000.5, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) }) -- a new record after the cast
      s.read(1001.5, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL), F.slot(ids.JUNK, 1, ids.POOL) })
      s.close(1002, 1, { F.slot(ids.JUNK, 1, ids.POOL) }) -- the junk is left
      s.finish(1020)
    end)
    local junk = only(db.capture.windows[2].verdicts, "the probe files the junk under the record whose read listed it")
    T.eq(junk.catchAt, 1000, "Catch's window opened at the first record's read")
    T.eq(junk.catchUnitAt, 1001.5, "the read that listed the junk")
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 MATCH: CONFIRMED 990001x1\n1.2 MATCH: UNCONFIRMED 990002x1 noReceipt")
  end)

  -- Codex pass 2, finding 3: a receipt the 200-event cap kept only in rec.receipts came in the same millisecond as the
  -- next record's first read, before it (the next record's list lacks it); it was fed after that read.
  T.it("a receipt kept only in a capped record's list ahead of a later record's read with the same time", function()
    local db = played(function(s, ctl)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      for _ = 1, 205 do ctl.fire("BAG_UPDATE_DELAYED") end -- the record's events are full from here on
      s.clear(1001, 1)
      s.receipt(1001.05, ids.FISH) -- window 1's fish ...
      s.read(1001.05, "LOOT_READY", true, true, { F.slot(ids.FISH2, 1, F.bobber(1)) }) -- ... then, at that time, window 2
      s.clear(1001.05, 1)
      s.receipt(1001.2, ids.FISH2)
      s.close(1001.3, 1)
      s.finish(1020)
    end)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 MATCH: CONFIRMED 990001x1\n1.2 MATCH: CONFIRMED 990003x1")
  end)

  -- Codex pass 3, finding 2: two receipts for one fish in one millisecond, the first before the next record's read
  -- (only the capped record lists it) and the second after it (both list it, and the next record's events hold it).
  T.it("each of two same-time receipts for one fish in its own place around a later record's read", function()
    local db = played(function(s, ctl)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      for _ = 1, 205 do ctl.fire("BAG_UPDATE_DELAYED") end -- the record's events are full from here on
      s.clear(1001, 1)
      s.receipt(1001.05, ids.FISH) -- window 1's fish ...
      s.read(1001.05, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, F.bobber(1)) }) -- ... then window 2, the same fish
      s.clear(1001.05, 1)
      s.receipt(1001.05, ids.FISH) -- window 2's, in the same millisecond
      s.close(1001.2, 1)
      s.finish(1020)
    end)
    local w = db.capture.windows
    T.eq(#w[1].receipts, 2, "the capped record lists both")
    T.eq(#w[2].receipts, 1, "the next record lists the second")
    T.eq(statusOf(Replay.run(db)), "1.1 MATCH: CONFIRMED 990001x1\n1.2 MATCH: CONFIRMED 990001x1")
  end)

  -- A record keeps at most 200 events (Capture/Probe.lua MAX_WINDOW_EVENTS); its receipts list is kept apart, so a
  -- receipt the cap dropped from the events is still fed.
  T.it("the receipts a record kept past its 200-event cap", function()
    local db = played(function(s, ctl)
      s.cast(1000)
      s.read(1007, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, F.bobber(1)) })
      for _ = 1, 205 do ctl.fire("BAG_UPDATE_DELAYED") end -- bag noise fills the record
      s.clear(1009, 1)
      s.receipt(1009.05, ids.FISH)
      s.close(1009.1, 1)
      s.finish(1020)
    end)
    local w = db.capture.windows[1]
    T.truthy((w.dropped or 0) > 0, "the record dropped events")
    T.eq(#w.receipts, 1)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 MATCH: CONFIRMED 990001x1")
    T.truthy(hasLine(Replay.lines(result, "capped"), "dropped"), "the report says events were dropped")
  end)

  -- Finding 1: two windows whose reads share a millisecond in the capture cannot be told apart, and the replay said
  -- NO-VERDICT and MATCH where the probe had misfiled one window's verdict.
  T.it("calls two windows whose reads share a millisecond MISMATCH: their verdicts cannot be told apart", function()
    local db = played(function(s)
      s.read(1000.0001, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.close(1000.0001, 1, { F.slot(ids.FISH, 1, ids.POOL) })
      s.read(1000.0004, "LOOT_READY", true, true, { F.slot(ids.FISH2, 1, F.bobber(1)) })
      s.close(1000.0004, 1, { F.slot(ids.FISH2, 1, F.bobber(1)) })
      s.finish(1010)
    end)
    local result = Replay.run(db)
    T.eq(#result.windows, 2)
    for _, w in ipairs(result.windows) do
      T.eq(w.status, "MISMATCH", w.id)
      T.truthy(table.concat(w.problems, " "):find("same millisecond", 1, true), w.id .. ": " .. table.concat(w.problems, " "))
    end
  end)
end)

-- Codex review of the whole branch, pass 1, findings 2 and 3: what a capture does not show makes a window INCONCLUSIVE
-- (exit 0), not a MISMATCH.
T.describe("What the capture cannot show", function()
  -- Finding 2: the capture was saved 0.1 s after the window closed, before Catch's deadline for the fish left in it, so
  -- the client recorded no verdict; the replay ran on 10 s and reported its own UNCONFIRMED as a MISMATCH.
  local function savedEarly()
    return played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.close(1000.1, 1, { F.slot(ids.FISH, 1, ids.POOL) }) -- the fish is left in the window
    end)
  end

  T.it("a verdict Catch would make only after the capture ends: INCONCLUSIVE, and the replay exits 0", function()
    local db = savedEarly()
    T.eq(#db.capture.windows[1].verdicts, 0, "the client had not judged the fish yet")
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 INCONCLUSIVE: ")
    T.eq(result.counts.MISMATCH, 0)
    local lines = Replay.lines(result, "saved-early")
    T.truthy(hasLine(lines, "the capture ends at GetTime 1000.1, before the replay's UNCONFIRMED 990001x1 leftInWindow"),
      shown(lines))
    T.truthy(hasLine(lines, "summary: 1 windows: 0 MATCH, 0 MISMATCH, 0 NO-VERDICT, 1 INCONCLUSIVE"), shown(lines))
  end)

  -- The record's tail ran out (the probe ended it at an event 5 s after its LOOT_CLOSED), so the session went past
  -- Catch's deadline: a verdict the client did not record there is a MISMATCH.
  T.it("a verdict the client lacks though its session went past the deadline: still a MISMATCH", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.close(1000.1, 1, { F.slot(ids.FISH, 1, ids.POOL) })
      s.finish(1006) -- the event that ends the record by its tail
    end)
    local w = db.capture.windows[1]
    T.eq(w.ended, "tail")
    T.eq(#w.verdicts, 1, "the client judged the fish")
    w.verdicts = {} -- the trace a client that never judged it leaves (TAMPERED)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 MISMATCH: ")
  end)

  -- Two of Catch's windows in one record each leave the same fish: the first is due at 1005.55, the second at 1005.65,
  -- and the capture ends at 1005.6. The client's verdict is the first one, so the replay's second is the one the
  -- capture ends before.
  T.it("matches the client's verdicts with the replay's made before the capture ends, not the ones after", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.read(1002.5, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) }) -- 2.5 s on: a new Catch window
      s.close(1002.6, 1, { F.slot(ids.FISH, 1, ids.POOL) }) -- both fish left
      s.finish(1005.6) -- the last moment the capture shows
    end)
    T.eq(#db.capture.windows, 1)
    T.eq(#db.capture.windows[1].verdicts, 1, "the client judged the first window's fish, not yet the second's")
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 INCONCLUSIVE: UNCONFIRMED 990001x1 leftInWindow")
    T.eq(table.concat(result.windows[1].beyond, ", "), "UNCONFIRMED 990001x1 leftInWindow")
  end)

  T.it("knows how long the probe's tail and timeout ran when it ended a record so", function()
    local _, _, _, ns = F.session()
    T.eq(Replay.WINDOW_TAIL, ns.Probe.WINDOW_TAIL)
    T.eq(Replay.WINDOW_TIMEOUT, ns.Probe.WINDOW_TIMEOUT)
  end)

  -- Finding 3: the loot went away with no LOOT_CLOSED. Catch's watcher saw it go at 1001 and ended the window, so the
  -- receipt at 1005 came after the fish's deadline (1004). The capture does not show when the loot went, so the
  -- replay's Catch kept the window open and confirmed the fish.
  local function lootGone()
    return played(function(s, ctl)
      s.read(1000, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.clear(1000.1, 1)
      ctl.loot = nil -- the loot is gone, and no LOOT_CLOSED comes
      s.receipt(1005, ids.FISH)
      s.finish(1010)
    end)
  end

  T.it("a window whose loot went away without a LOOT_CLOSED, where the replay differs: INCONCLUSIVE", function()
    local db = lootGone()
    T.eq(only(db.capture.windows[1].verdicts, "the client's verdict").confirmed, false)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 INCONCLUSIVE: UNCONFIRMED 990001x1 noReceipt")
    T.eq(result.counts.MISMATCH, 0)
    local lines = Replay.lines(result, "loot-gone")
    T.truthy(hasLine(lines, "only the replay: CONFIRMED 990001x1"), shown(lines))
    T.truthy(hasLine(lines, "no LOOT_CLOSED ended a Catch window holding 990001"), shown(lines))
  end)

  -- Codex review of the whole branch, pass 3, finding 1: the loot went with no LOOT_CLOSED, so the client's watcher ended
  -- the window and the fish went noReceipt at 1004.05; an "Inventory is full." at 1004.2 marked nothing. The replay kept
  -- the window open, so the error marked the fish, judged bagsFull after the capture ends. That late verdict still
  -- shows how many fish the replay judged: the client judged no more.
  T.it("counts the replay's late verdicts in how many of each item it judged", function()
    local db = played(function(s, ctl)
      s.read(1000, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.clear(1000.1, 1)
      ctl.loot = nil -- the loot is gone, and no LOOT_CLOSED comes
      s.bagsFull(1004.2)
      s.finish(1004.3)
    end)
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.1 INCONCLUSIVE: UNCONFIRMED 990001x1 noReceipt")
    T.eq(table.concat(result.windows[1].beyond, ", "), "UNCONFIRMED 990001x1 bagsFull")
  end)

  -- Codex review of the whole branch, pass 3, finding 4: an INCONCLUSIVE window exits 0, as the command promises.
  T.it("exits 0 on a capture whose windows are INCONCLUSIVE", function()
    local load = Replay.load
    Replay.load = function() return savedEarly() end
    local ok, status, lines = pcall(run, "saved-early")
    Replay.load = load
    T.truthy(ok, tostring(status))
    T.eq(status, 0, shown(lines))
    T.truthy(hasLine(lines, "window 1.1 INCONCLUSIVE"), shown(lines))
  end)

  -- Codex review of the whole branch, pass 2, finding 1: one record holds a Catch window no LOOT_CLOSED ended (the fish,
  -- confirmed) and, 3 s on, a Catch window that one did (the junk, left). The first window's unknown end explains a
  -- difference only in its own items, so the junk's missing verdict is a MISMATCH.
  T.it("a difference in an item only windows a LOOT_CLOSED ended hold: a MISMATCH, whatever another window's end", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.clear(1000.1, 1)
      s.receipt(1000.2, ids.FISH)
      s.read(1003, "LOOT_READY", false, true, { F.slot(ids.JUNK, 1, ids.POOL) }) -- 3 s on: a new Catch window
      s.close(1003.1)
      s.finish(1010)
    end)
    local w = db.capture.windows[1]
    T.eq(#w.verdicts, 2, "the fish confirmed, the junk unconfirmed")
    for i = #w.verdicts, 1, -1 do
      if w.verdicts[i].itemID == ids.JUNK then table.remove(w.verdicts, i) end -- the junk's verdict, gone (TAMPERED)
    end
    T.eq(statusOf(Replay.run(db)), "1.1 MISMATCH: CONFIRMED 990001x1")
  end)

  -- The first window's loot went away with no LOOT_CLOSED (Catch's watcher ended it at 1001, its fish due at 1004); a
  -- second window from another source lists the same fish. The receipt at 1004.5 confirmed the second window's fish in
  -- the client, but the first window's in the replay, which ended that window only at the second read. The second
  -- record's difference is in an item of a window with an unknown end that was still pending when the record began.
  T.it("a later record whose receipt an earlier window of unknown end may have taken: INCONCLUSIVE", function()
    local db = played(function(s, ctl)
      s.read(1000, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.clear(1000.1, 1)
      ctl.loot = nil -- the first window's loot is gone, and no LOOT_CLOSED comes
      s.read(1002.5, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, F.bobber(1)) }) -- another source: a new record
      s.clear(1002.5, 1)
      s.close(1002.6, 1)
      s.receipt(1004.5, ids.FISH)
      s.finish(1020)
    end)
    T.eq(statusOf(Replay.run(db)), "1.1 INCONCLUSIVE: UNCONFIRMED 990001x1 noReceipt\n1.2 INCONCLUSIVE: CONFIRMED 990001x1")
  end)

  -- A window of unknown end that opened later, with none of the record's units, explains none of its differences, though
  -- it holds the same fish.
  T.it("a later window of unknown end that bears on none of the record's units explains none of its differences", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.close(1000.1, 1, { F.slot(ids.FISH, 1, ids.POOL) }) -- the fish is left: unconfirmed at 1003.15
      s.read(1001, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, F.bobber(1)) }) -- another window, never closed
      s.finish(1122)
    end)
    local ws = db.capture.windows
    T.eq(#ws[1].verdicts, 1, "the client judged the first window's fish")
    ws[1].verdicts = {} -- TAMPERED
    T.eq(statusOf(Replay.run(db)), "1.1 MISMATCH: \n1.2 INCONCLUSIVE: ")
  end)

  -- Codex review of the whole branch, pass 2, finding 2: the probe keeps the last 400 records (and /aquarium capture
  -- clear drops them all), so a session's run can begin past its first record. Here only auto-loot-on's chest window
  -- (1.4) is left: the record before it, whose window used the Fishing cast, is gone, so the replay let the cast vouch
  -- for the chest. Catch's state from the lost records is unknown.
  T.it("a record whose session's earlier records are gone, where the replay differs: INCONCLUSIVE", function()
    local db = Replay.load(fixturePath("auto-loot-on"))
    db.capture.windows = { db.capture.windows[4] }
    local result = Replay.run(db)
    T.eq(statusOf(result), "1.4 INCONCLUSIVE: ")
    local lines = Replay.lines(result, "evicted")
    T.truthy(hasLine(lines, "the capture holds no record of its session before 1.4"), shown(lines))
  end)

  -- Catch forgets: a cast vouches for loot within CAST_SECONDS, a read joins a window within SAME_WINDOW_SECONDS of its
  -- first read, and a unit is due CONFIRM_SECONDS after its window ends. A record STATE_SECONDS after the run's first
  -- read no longer depends on what the lost records left, so a difference there is a MISMATCH.
  T.it("a record of such a run far enough past its first read: compared as usual", function()
    local db = played(function(s)
      for k, t in ipairs({ 1010, 1020, 1060 }) do
        s.cast(t - 5)
        s.read(t, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, F.bobber(k)) })
        s.clear(t, 1)
        s.close(t + 0.14, 1)
        s.receipt(t + 0.2, ids.FISH)
      end
      s.finish(1080)
    end)
    local ws = db.capture.windows
    T.eq(#ws, 3)
    table.remove(ws, 1) -- the session's first record, gone
    ws[1].verdicts, ws[2].verdicts = {}, {} -- TAMPERED: the client judged neither fish
    T.eq(statusOf(Replay.run(db)), "1.2 INCONCLUSIVE: \n1.3 MISMATCH: ")
  end)

  -- What the lost records left can make Catch judge fewer units, or judge them otherwise, but never more than the replay.
  T.it("a record of such a run where the client judged more of an item: still a MISMATCH", function()
    local db = played(function(s)
      for k, t in ipairs({ 1010, 1020 }) do
        s.cast(t - 5)
        s.read(t, "LOOT_READY", true, true, { F.slot(ids.FISH, 1, F.bobber(k)) })
        s.clear(t, 1)
        s.close(t + 0.14, 1)
        s.receipt(t + 0.2, ids.FISH)
      end
      s.finish(1040)
    end)
    local ws = db.capture.windows
    table.remove(ws, 1) -- the session's first record, gone
    ws[1].verdicts[1].qty = 2 -- TAMPERED
    T.eq(statusOf(Replay.run(db)), "1.2 MISMATCH: CONFIRMED 990001x2")
  end)

  T.it("forgets the lost records' state as late as Catch can", function()
    local _, _, _, ns = F.session()
    T.eq(Replay.STATE_SECONDS, ns.Catch.CAST_SECONDS + ns.Catch.SAME_WINDOW_SECONDS + ns.Catch.CONFIRM_SECONDS)
  end)

  -- The watcher's timing moves units between confirmed and unconfirmed, and a window still open at the capture's end has
  -- judged fewer; neither makes the client judge more of an item than the replay. That is a MISMATCH even where the
  -- capture does not show the window's end.
  T.it("a window without a LOOT_CLOSED where the client judged more of an item: still a MISMATCH", function()
    local db = lootGone()
    db.capture.windows[1].verdicts[1].qty = 2 -- TAMPERED
    T.eq(statusOf(Replay.run(db)), "1.1 MISMATCH: UNCONFIRMED 990001x2 noReceipt")
  end)

  -- The fish still shows 121 s on, when the probe times the record out: the client's Catch window is still open, so it
  -- judged nothing, while the replay assumed the loot gone once the capture showed no more of it.
  T.it("a window whose loot the client may still show when the capture ends: INCONCLUSIVE", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.finish(1121) -- the probe's next event times the record out
    end)
    local w = db.capture.windows[1]
    T.eq(w.ended, "timeout")
    T.eq(#w.verdicts, 0, "the client's window is still open")
    T.eq(statusOf(Replay.run(db)), "1.1 INCONCLUSIVE: ")
  end)

  -- A record the probe timed out shows that its session went on WINDOW_TIMEOUT past its last read, so a verdict an
  -- earlier window owed by then is one the client should have recorded.
  T.it("takes a later record's timeout as proof that its session went past an earlier window's deadline", function()
    local db = played(function(s)
      s.read(1000, "LOOT_READY", false, true, { F.slot(ids.FISH, 1, ids.POOL) })
      s.close(1000.1, 1, { F.slot(ids.FISH, 1, ids.POOL) }) -- the fish is left: unconfirmed at 1003.15
      s.read(1001, "LOOT_READY", false, true, { F.slot(ids.FISH2, 1, F.bobber(1)) }) -- another window, never closed
      s.finish(1122) -- the probe's next event times it out
    end)
    local ws = db.capture.windows
    T.eq(ws[2].ended, "timeout")
    T.eq(#ws[1].verdicts, 1, "the client judged the first window's fish")
    ws[1].verdicts = {} -- the trace a client that never judged it leaves (TAMPERED)
    T.eq(statusOf(Replay.run(db)), "1.1 MISMATCH: \n1.2 INCONCLUSIVE: ")
  end)
end)

-- The command line, as `make replay FILE=<capture>` runs it, with the interpreter running this suite.
local function cli(path)
  local lua = type(arg) == "table" and arg[-1]
  assert(type(lua) == "string", "the suite's interpreter is unknown")
  local p = assert(io.popen(("%q tools/replay.lua %q 2>&1; echo \"exit=$?\""):format(lua, path)))
  local lines = {}
  for line in p:lines() do lines[#lines + 1] = line end
  p:close()
  local status = tonumber((lines[#lines] or ""):match("^exit=(%d+)$"))
  return status, lines
end

T.describe("The replay command", function()
  T.it("exits 0 on a capture that matches, 1 on one the client recorded differently, 0 with nothing to replay", function()
    local status, lines = cli(fixturePath("pool"))
    T.eq(status, 0, shown(lines))
    T.truthy(hasLine(lines, "summary: 4 windows: 4 MATCH, 0 MISMATCH, 0 NO-VERDICT"), shown(lines))
    status, lines = cli("fixtures/replay/mismatch/stack-counted-as-one.lua")
    T.eq(status, 1, shown(lines))
    T.truthy(hasLine(lines, "window 1.3 MISMATCH: the client recorded CONFIRMED 990001x1; the replay gave CONFIRMED 990001x2"),
      shown(lines))
    status, lines = cli("fixtures/captures/capture-20261201-043743-1.lua")
    T.eq(status, 0, shown(lines))
    T.truthy(hasLine(lines, "nothing to replay"), shown(lines))
  end)
end)
