-- Probe tools added for the first client session: bench, comm test, reload test, and inferred
-- fishing windows. SYNTHETIC values only (99xxxx IDs, fake names).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function boot(saved)
  local env, ctl = W.new()
  local ns = W.boot(env, saved)
  return env, ctl, ns
end

T.describe("Bench", function()
  T.it("runs every stage, records frame rates, and cleans up", function()
    local env, ctl, ns = boot()
    ctl.displayToFile[ns.BENCH_DISPLAY_ID] = 991245 -- synthetic: the bench body "loads"
    local done
    T.truthy(ns.Bench:Run(ns.capture, function(r) done = r end))
    T.falsy(ns.Bench:Run(ns.capture), "a second run is refused while one runs")
    local frame = env.AzerothAquariumBenchFrame
    local onUpdate = frame:GetScript("OnUpdate")
    for _ = 1, (#ns.Bench.STAGES * ns.Bench.STAGE_SECONDS + 1) * 10 do
      if not frame:GetScript("OnUpdate") then break end
      ctl.framerate = 50
      onUpdate(frame, 0.1)
    end
    T.truthy(done, "finished")
    T.eq(#done.stages, #ns.Bench.STAGES)
    T.eq(done.stages[1].kind, "baseline")
    T.near(done.stages[2].fpsAvg, 50, 1e-9)
    T.eq(done.stages[4].n, 30)
    for _, st in ipairs(done.stages) do
      if st.kind ~= "baseline" then T.eq(st.loaded, st.n, st.kind .. st.n .. " loaded every model") end
    end
    T.eq(frame:IsShown(), false)
    T.eq(env.AzerothAquariumDB.capture.meta.bench.display, ns.BENCH_DISPLAY_ID)
    T.eq(#ctl.errors, 0)
  end)
end)

-- The owner allowed exactly 2 screenshots per bench run (docs/design/brief.md#decided-bench-screenshots-2026-12-01).
-- Screenshot() is in the client dump; this stub counts the calls and notes the stage on show at each.
local function benchWithCamera(loads)
  local env, ctl, ns = boot()
  if loads then ctl.displayToFile[ns.BENCH_DISPLAY_ID] = 991245 end -- synthetic: the bench body loads
  local shots = {}
  ctl.api("Screenshot", function() shots[#shots + 1] = { stage = ns.Bench.status:GetText(), at = ctl.clock } end)
  return env, ctl, ns, shots
end

local function runBench(ns, ctl, onTick)
  local done
  ns.Bench:Run(ns.capture, function(r) done = r end)
  local frame = ns.Bench.frame
  for _ = 1, (#ns.Bench.STAGES * ns.Bench.STAGE_SECONDS + 2) * 10 do
    local onUpdate = frame:GetScript("OnUpdate")
    if not onUpdate then break end
    ctl.advance(0.1)
    onUpdate(frame, 0.1)
    if onTick then onTick() end
  end
  return done
end

T.describe("Bench screenshots", function()
  T.it("takes exactly 2: at the 30-actor ModelScene and at the tint panel, once their models load", function()
    local env, ctl, ns, shots = benchWithCamera(true)
    local savedAtFirstShot
    T.truthy(runBench(ns, ctl, function()
      local bench = env.AzerothAquariumDB.capture.meta.bench
      if #shots == 1 and savedAtFirstShot == nil then savedAtFirstShot = bench and #bench.screens or 0 end
    end), "finished")
    T.eq(savedAtFirstShot, 1, "saved when taken, so a reload mid-bench still names the file")
    T.eq(#shots, 2)
    T.truthy(shots[1].stage:find("30 actors in one ModelScene", 1, true), shots[1].stage)
    T.truthy(shots[2].stage:find("TINT CHECK", 1, true), shots[2].stage)
    local screens = env.AzerothAquariumDB.capture.meta.bench.screens
    T.eq(#screens, 2)
    T.eq(screens[1].stage, "scene30")
    T.eq(screens[1].loaded, 30)
    T.eq(screens[2].stage, "tint")
    T.eq(screens[2].loaded, 6)
    T.truthy(screens[1].waited < 0.5, "taken as soon as the models loaded: " .. screens[1].waited)
    T.eq(screens[1].at, ctl.serverTime, "GetServerTime")
    T.truthy(tostring(screens[1].date):find("^%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d$"), tostring(screens[1].date))
    T.eq(#ctl.errors, 0)
  end)

  T.it("waits 3 s at most for models that never report loaded", function()
    local env, ctl, ns, shots = benchWithCamera(false)
    runBench(ns, ctl)
    T.eq(#shots, 2)
    local screens = env.AzerothAquariumDB.capture.meta.bench.screens
    T.eq(screens[1].loaded, 0)
    T.near(screens[1].waited, 3, 0.11)
    T.near(screens[2].waited, 3, 0.11)
  end)

  T.it("records SCREENSHOT_SUCCEEDED and SCREENSHOT_FAILED for its shots, even after the run ended", function()
    local env, ctl, ns, shots = benchWithCamera(true)
    local fired = 0
    runBench(ns, ctl, function()
      if #shots == 1 and fired == 0 then
        fired = 1
        ctl.fire("SCREENSHOT_SUCCEEDED")
      end
    end)
    ctl.fire("SCREENSHOT_FAILED") -- the tint shot's answer comes after the bench closed
    local screens = env.AzerothAquariumDB.capture.meta.bench.screens
    T.eq(screens[1].result, "SCREENSHOT_SUCCEEDED")
    T.eq(screens[2].result, "SCREENSHOT_FAILED")
    ctl.fire("SCREENSHOT_SUCCEEDED") -- the player's own screenshot later: not ours
    T.eq(env.AzerothAquariumDB.capture.meta.bench.screens[2].result, "SCREENSHOT_FAILED")
  end)

  T.it("never takes a third, even if another stage asks for one; the next run takes its own 2", function()
    local _, ctl, ns, shots = benchWithCamera(true)
    ns.Bench.STAGES[#ns.Bench.STAGES + 1] = { kind = "tint", n = 6, label = "another tint panel", shot = "again" }
    runBench(ns, ctl)
    T.eq(#shots, 2)
    runBench(ns, ctl)
    T.eq(#shots, 4)
  end)

  T.it("records an error in its frame update, stops, and still raises it", function()
    local env, _, ns = benchWithCamera(true)
    ns.Bench.Animate = function() error("bench boom") end
    ns.Bench:Run(ns.capture)
    local frame = ns.Bench.frame
    T.falsy(pcall(frame:GetScript("OnUpdate"), frame, 0.1), "raised")
    T.eq(frame:GetScript("OnUpdate"), nil, "stopped")
    T.eq(ns.Bench.running, false)
    local e = env.AzerothAquariumDB.capture.errors[1]
    T.eq(e.where, "Bench:OnUpdate")
    T.truthy(e.msg:find("bench boom", 1, true))
  end)
end)

T.describe("Client checklist", function()
  local function printedSince(ctl, from)
    local out = {}
    for i = from + 1, #ctl.printed do out[#out + 1] = ctl.printed[i] end
    return table.concat(out, "\n")
  end

  -- # and ipairs miss records beyond a gap. Counting every key includes stray metadata.
  T.it("capture status counts sparse catches and AFK rows by positive integer keys", function()
    local db = { schema = 4, capture = { enabled = false,
      catches = { [2] = { itemID = 990001 }, [0] = {}, note = "damaged" },
      afk = { [3] = { e = "earlier" }, [300] = { e = "later" }, [1.5] = {}, [2 ^ 53] = {} },
    } }
    local _, ctl = boot({ AzerothAquariumDB = db })
    local from = #ctl.printed
    ctl.slash("capture")
    local status = printedSince(ctl, from)
    T.truthy(status:find(", 1 catches,", 1, true), status)
    T.truthy(status:find(", 2 AFK records,", 1, true), status)
  end)

  -- A temporary store cannot write the evidence the checklist promises.
  T.it("capture status warns when a damaged or read-only save cannot persist the trials", function()
    for _, db in ipairs({ { schema = 4, capture = "broken" }, { schema = 999 } }) do
      local _, ctl = boot({ AzerothAquariumDB = db })
      for _, cmd in ipairs({ "capture", "capture on" }) do
        local from = #ctl.printed
        ctl.slash(cmd)
        local line = printedSince(ctl, from) -- a silent command cannot reuse the previous warning
        T.truthy(line:find("cannot save", 1, true), line)
        T.falsy(line:find("capture ON", 1, true))
      end
    end
  end)

  -- Without a clear flag, /afk after fishing can toggle it off. Without moving
  -- first, time in Settings counts toward five minutes. Omitting the second
  -- /afk leaves no automatic Watch closed by movement (asap-plan 2.10).
  -- Clearing the flag before checking Escape can hide a failed close.
  T.it("/aquarium checklist prints the next session in order and points to docs/client-checklist.md", function()
    local _, ctl = boot()
    local from = #ctl.printed
    ctl.slash("checklist")
    local text = printedSince(ctl, from)
    T.truthy(text:find("docs/client-checklist.md", 1, true), text)
    local order = { "/aquarium capture", "OFF", "/aquarium capture on", "/reload", "auto%-loot ON", "auto%-loot OFF", "pool", "mob", "/aquarium models", "/aquarium bench",
      "/aquarium commtest", "/aquarium reloadtest", "3 seconds", "/reload", "make captures", "/aquarium selftest", "/aquarium render scene",
      "/aquarium render models", "P33", "AFK is off", "report any manual reset", "/afk, wait 6 min", "AFK is off",
      "marks you AFK", "AFK is off", "/afk", "confirm AFK is on", "chat message without moving",
      "AFK is off", "/afk while fishing", "P35", "Keep watch", "clear the AFK flag",
      "Move", "/afk", "5 min", "fills the screen", "Escape", "Report whether Escape closed Watch",
      "AFK is off", "Move", "/afk", "5 min", "move to close",
      "/aquarium watch", "/camp", "countdown", "P34", "inn", "P36", "log out once",
      "export line" }
    local at = 0
    for _, step in ipairs(order) do
      local pos = text:find(step, at + 1)
      T.truthy(pos, "missing or out of order: " .. step .. "\n" .. text)
      at = pos
    end
  end)

  T.it("names only commands the doc explains", function()
    local _, ctl = boot()
    local from = #ctl.printed
    ctl.slash("checklist")
    local text = printedSince(ctl, from)
    local f = assert(io.open("docs/client-checklist.md", "r"))
    local doc = f:read("*a")
    f:close()
    local n = 0
    for cmd in text:gmatch("/aquarium %a+") do
      n = n + 1
      T.truthy(doc:find(cmd, 1, true), "the doc lacks " .. cmd)
    end
    local intro = doc:match("^(.-)## The session")
    T.truthy(intro:find("/aquarium capture.-OFF.-/aquarium capture on.-/reload"), "record login before trials")
    T.truthy(n >= 8, "commands found: " .. n)
  end)

  -- asap-plan.md section 2.6: P33 and P34 joined the checklist with the slice that records them (Adapters/Away.lua), P35
  -- with Keep watch (UI/TankWindow.lua).
  T.it("the doc has the AFK steps, P33 to P35, each saying what it proves and that it lands in capture.afk", function()
    local f = assert(io.open("docs/client-checklist.md", "r"))
    local doc = f:read("*a")
    f:close()
    for _, probe in ipairs({ "P33", "P34", "P35" }) do
      local row
      for line in doc:gmatch("[^\n]+") do
        if line:find("^| %d+ |") and line:find(probe, 1, true) then row = line end
      end
      T.truthy(row, "a step row names " .. probe)
      -- Dropping any reset makes the next trial depend on autoClearAFK.
      if probe == "P33" then
        T.truthy(row:find("AFK is off.-report any manual reset.-/afk.-AFK is off.-marks you AFK.-AFK is off"
          .. ".-/afk.-confirm AFK is on.-chat message without moving.-AFK is off.-/afk. while fishing"), row)
      end
      local cells = {}
      for cell in row:gmatch("|([^|]*)") do cells[#cells + 1] = cell end
      T.truthy(#cells >= 4, probe .. ": do, proves, lands")
      T.truthy(cells[3]:find(probe, 1, true), probe .. ": what it proves names the probe")
      T.truthy(cells[4]:find("capture.afk", 1, true), probe .. ": it lands in capture.afk")
    end
    T.truthy(doc:find("/afk", 1, true))
  end)

  -- P35's step opens the view on the AFK flag, closes it, and has the owner look at the countdown over it. The countdown
  -- shows only where logging out takes time, and P34's step ends the session, so it comes after.
  T.it("the doc's P35 step has the owner choose Keep watch, go AFK, press Escape and type /camp, before P34's", function()
    local f = assert(io.open("docs/client-checklist.md", "r"))
    local rows = {}
    for line in f:lines() do
      local n, rest = line:match("^| (%d+) | (.*)$")
      if n then
        rows[#rows + 1] = rest
        T.eq(tonumber(n), #rows, "the steps are numbered in order")
      end
    end
    f:close()
    local at = {}
    for i, row in ipairs(rows) do
      for _, probe in ipairs({ "P33", "P34", "P35", "P36" }) do
        if row:find("| " .. probe .. ":", 1, true) then at[probe] = i end
      end
    end
    T.truthy(at.P33 and at.P35 and at.P34, "each probe has its own row")
    T.truthy(at.P33 < at.P35 and at.P35 < at.P34, "P33, then P35, then P34")
    T.eq(at.P36, #rows, "P36 comes last: its logout ends the session")
    local step, pos = rows[at.P35], 0
    for _, part in ipairs({ "Keep watch", "clear the AFK flag", "Move", "/afk", "5 min", "Escape",
      "Report whether Escape closed Watch", "AFK is off", "Move", "/afk", "5 min", "move to close", "/aquarium watch", "/camp", "countdown" }) do
      local found = step:find(part, pos + 1, true)
      T.truthy(found, "missing or out of order: " .. part)
      pos = found
    end
    T.truthy(step:find("inn", 1, true), "it says where not to do it")
    T.truthy(step:find("`watch`", 1, true) and step:find("`camping`", 1, true), "and names the records")
  end)

  -- asap-plan.md section 2.6: P36 joined the checklist with the slice that writes the export line (Adapters/Export.lua).
  T.it("the doc's P36 step is one logout, names the self-test's checks and the line, and says what decodes it", function()
    local f = assert(io.open("docs/client-checklist.md", "r"))
    local doc = f:read("*a")
    f:close()
    local does, proves, lands = doc:match("\n| %d+ | ([^|]*) | (P36: [^|]*) | ([^|]*) |\n")
    -- Omitting the intermediate pull in either checklist loses the login check to the manual self-test.
    -- Removing the wait races the two-second probe. Omitting the sequence check accepts an old line.
    T.truthy(doc:match("/aquarium reloadtest.-3 seconds.-/reload.-make captures.-/aquarium selftest"),
      "wait for the marker, then save the login result")
    T.truthy(doc:find("export.seq` must advance", 1, true), "P36 requires a fresh export")
    T.truthy(does, "a step row whose proof names P36")
    T.truthy(does:find("Log out once", 1, true), does)
    for _, part in ipairs({ "`codec.aaq1`", "`codec.aaq1.g3`", "decoding that on the PC" }) do
      T.truthy(proves:find(part, 1, true), part .. ": " .. proves)
    end
    for _, part in ipairs({ "`AzerothAquariumExport`", "last line of `WTF/Account/*/SavedVariables/AzerothAquarium.lua`",
      "`capture.meta.selftest`" }) do
      T.truthy(lands:find(part, 1, true), part .. ": " .. lands)
    end
    local after = doc:sub((assert(doc:find("## After the session", 1, true))))
    -- Dropping the wrapper would invite an uncapped Node run.
    T.truthy(after:find("tools/capped.sh node companion/src/cli/read-export.js fixtures/captures/<file>.lua", 1, true), after)
  end)
end)

T.describe("CommTest", function()
  T.it("pings each distribution the player can use and records results and echoes", function()
    local env, ctl, ns = boot()
    ctl.guild = true
    local done
    ns.CommTest:Run(ns.capture, function(r) done = r end)
    T.truthy(ctl.prefixes.AzAqProbe)
    local types = {}
    for _, s in ipairs(ctl.addonSends) do types[s.chatType] = s.target or true end
    T.truthy(types.GUILD); T.eq(types.WHISPER, "Tester"); T.eq(types.PARTY, nil)
    ctl.fire("CHAT_MSG_ADDON", "AzAqProbe", "ping:GUILD", "GUILD", "Tester-Realm")
    ctl.fire("CHAT_MSG_ADDON", "OtherAddon", "secret stuff", "GUILD", "Someone")
    ctl.fire("CHAT_MSG_ADDON", "AzAqProbe", "ping:WHISPER", "WHISPER", "Tester")
    ctl.advance(6)
    T.truthy(done)
    T.eq(done.sends.GUILD, 0)
    T.eq(#done.received, 2)
    T.eq(done.received[1].fromSelf, true)
    T.eq(done.received[1].channel, "GUILD")
    local meta = env.AzerothAquariumDB.capture.meta.commTest
    T.eq(#meta.received, 2)
  end)
  T.it("records the documented registration result, refuses overlap, ignores late echoes", function()
    local env, ctl, ns = boot()
    local first = ns.CommTest:Run(ns.capture)
    T.eq(first.registered, 0)
    T.eq(ns.CommTest:Run(ns.capture), nil, "overlapping run refused")
    ctl.advance(6)
    ctl.fire("CHAT_MSG_ADDON", "AzAqProbe", "ping:WHISPER", "WHISPER", "Tester")
    T.eq(#env.AzerothAquariumDB.capture.meta.commTest.received, 0, "late echo ignored")
    local second = ns.CommTest:Run(ns.capture)
    T.eq(second.registered, 1, "re-registering reports DuplicatePrefix")
  end)
  T.it("uses PARTY or RAID depending on the group", function()
    local _, ctl, ns = boot()
    ctl.group, ctl.raid = true, true
    ns.CommTest:Run(ns.capture)
    local types = {}
    for _, s in ipairs(ctl.addonSends) do types[s.chatType] = true end
    T.truthy(types.RAID); T.eq(types.PARTY, nil)
  end)
end)

T.describe("Reload test", function()
  T.it("records a blocked ReloadUI", function()
    local env, ctl, ns = boot()
    ns.Probe:RequestReload()
    T.eq(ctl.reloadCalls, 1)
    ctl.fire("ADDON_ACTION_FORBIDDEN", "AzerothAquarium", "ReloadUI()")
    T.eq(env.AzerothAquariumDB.capture.meta.reloadTest.result, "blocked")
    T.eq(env.AzerothAquariumDB.capture.meta.reloadTest.blockedFn, "ReloadUI()")
  end)
  T.it("records no-reload when nothing happens within 2 s", function()
    local env, ctl, ns = boot()
    ns.Probe:RequestReload()
    ctl.advance(3)
    T.eq(env.AzerothAquariumDB.capture.meta.reloadTest.result, "no-reload")
  end)
  T.it("detects a successful reload on the next login", function()
    local env1 = boot()
    local saved = env1.AzerothAquariumDB
    saved.capture.meta.reloadTest = { requestedAt = env1.__ctl.serverTime - 5, result = "requested" }
    local env2 = boot({ AzerothAquariumDB = saved })
    T.eq(env2.AzerothAquariumDB.capture.meta.reloadTest.result, "reloaded")
  end)
end)

T.describe("Inferred fishing windows", function()
  local function loot(ctl, srcGuid)
    ctl.loot = { isFishing = false, slots = { { link = "|Hitem:990001::|h[x]|h", name = "x", qty = 1, quality = 1,
      texture = 1, sources = { srcGuid, 1 } } } }
  end
  T.it("accepts a game-object window right after a Fishing cast, flagged inferred", function()
    local env, ctl = boot()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-9", 7620)
    ctl.advance(10)
    loot(ctl, "GameObject-0-1-2-3-990900-00AB")
    ctl.fire("LOOT_READY", true)
    local c = env.AzerothAquariumDB.capture.catches[1]
    T.truthy(c, "recorded")
    T.eq(c.inferred, true)
  end)
  T.it("rejects windows from items, or long after the cast", function()
    local env, ctl = boot()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-9", 7620)
    loot(ctl, "Item-1-2-3-4-0000AB")
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(40)
    loot(ctl, "GameObject-0-1-2-3-990900-00AB")
    ctl.fire("LOOT_READY", true)
    T.eq(#env.AzerothAquariumDB.capture.catches, 0)
  end)
end)

T.describe("Capture report: sparse lists", function()
  local Report = assert(loadfile("tools/capture-report.lua"))()

  -- # and ipairs lose rows after a hole. A non-record must not hide the rows that follow.
  T.it("counts and prints the remaining events and errors in order without filling gaps", function()
    local function capture()
      return {
        events = { [9] = { e = "LOOT_CLOSED" }, [5] = false, [2] = { e = "LOOT_READY" }, [0] = {} },
        errors = { [8] = { msg = "Later" }, [4] = true, [2] = { msg = "Earlier" }, note = "damage" },
      }
    end
    local cap = capture()
    local lines = Report.lines({ capture = cap })
    T.truthy(lines[1]:find("events 3, catches 0, windows 0, errors 3", 1, true), lines[1])
    local text = table.concat(lines, "\n")
    T.truthy(text:find("last events: LOOT_READY > (damaged event) > LOOT_CLOSED", 1, true))
    T.truthy(text:match("errors: 3.-Earlier.-%(damaged error%).-Later"))
    T.deepEq(cap, capture())
  end)

  -- Two complete, consecutive synthetic windows. Each test changes only the named evidence.
  local function windows()
    local rows = Report.load("fixtures/replay/auto-loot-on.lua").capture.windows
    -- These windows are tested without the synthetic metadata. Use a real clock difference.
    rows[1].ev[1].channelAge = 1007.253 - 1000
    return { rows[1], rows[2] }
  end

  -- Rejecting all windows would also suppress every score in the damaged cases below.
  T.it("scores the same windows before any damage", function()
    local text = table.concat(Report.lines({ capture = { windows = windows() } }), "\n")
    T.truthy(text:find("pipeline: 2 ok, 0 missed, 0 other problems", 1, true), text)
  end)

  -- Compacting windows across a gap would let one window use another's cast or receipt.
  T.it("shows sparse windows without scoring incomplete evidence", function()
    local pair = windows()
    local rows = { [7] = pair[2], [2] = pair[1] }
    local lines = Report.lines({ capture = { windows = rows } })
    local text = table.concat(lines, "\n")
    T.truthy(lines[1]:find("windows 2,", 1, true), lines[1])
    T.truthy(text:match("windows: 2.-damaged window list.-window 1%.1 .-window 1%.2 .-LOOT_CLOSED"))
    T.falsy(text:find("score:", 1, true))
    T.falsy(text:find("open questions:", 1, true))
  end)

  -- Printing a previously hidden window must not let a broken event abort the report.
  T.it("keeps later windows visible when a window beyond a gap cannot be printed", function()
    local pair = windows()
    -- A non-table row is filtered earlier. Force a real formatting failure
    -- after recovery so removing the per-window pcall aborts this test.
    pair[1].ev[1].slots[1].qty = setmetatable({}, { __tostring = function() error("bad display value") end })
    local rows = { [3] = pair[1], [5] = pair[2] }
    local text = table.concat(Report.lines({ capture = { windows = rows } }), "\n")
    T.truthy(text:match("3 %(damaged window%).-window 1%.2 "))
  end)

  -- Keep n and the actual number of slots equal so only the missing index reveals the gap.
  local function gap(list)
    list[2], list[1] = list[1], nil
  end

  -- Dropping the damage flag from readableRows would score the prefix or hide later evidence.
  for _, row in ipairs({
    { "invalid event", function(w) w.ev[2] = false end, "LOOT_CLOSED" },
    { "missing event", function(w) w.ev[2] = nil end, "LOOT_CLOSED" },
    { "missing receipt", function(w) gap(w.receipts) end, "receipt " },
    { "missing verdict", function(w) gap(w.verdicts) end, "CONFIRMED" },
    { "missing slot", function(w) gap(w.ev[1].slots) end, "GameObject" },
  }) do
    T.it("reports surviving details without scoring after this damage: " .. row[1], function()
      local rows = windows()
      row[2](rows[1])
      local text = table.concat(Report.lines({ capture = { windows = rows } }), "\n")
      T.truthy(text:match("damaged window list.-" .. row[3] .. ".-window 1%.2 "), text)
      T.falsy(text:find("score:", 1, true))
    end)
  end

  -- A non-table row also breaks continuity, even without gaps between keys.
  T.it("marks invalid windows and keeps later records visible", function()
    for _, index in ipairs({ 1, 5 }) do
      local rows = { [index] = false, [index + 1] = windows()[2] }
      local text = table.concat(Report.lines({ capture = { windows = rows } }), "\n")
      T.truthy(text:match("windows: 2.-%(damaged window%).-window 1%.2 "))
    end
  end)
end)

-- tools/capture-report.lua's AFK section: every record of capture.afk (account schema 4: Adapters/Away.lua), each kind
-- printed alike, so the kinds W1's later slices add (the Watch view's "watch" records, P35) need no change there.
T.describe("Capture report: the AFK records (P33-P35)", function()
  local Report = assert(loadfile("tools/capture-report.lua"))()
  local function section(lines)
    for i, l in ipairs(lines) do
      if l:find("^AFK %(P33%-P35%)") then return i end
    end
  end

  -- ipairs stops at the first hole. Unsorted traversal can reorder the remaining evidence.
  T.it("reports catches beyond a gap in numeric order", function()
    local lines = Report.lines({ schema = 4, capture = { catches = {
      [4] = { name = "Later" }, [2] = false, [3] = { name = "Earlier" },
    } } })
    -- #catches reports an arbitrary boundary for a sparse array.
    T.truthy(lines[1]:find("catches 3,", 1, true), lines[1])
    -- The list warning alone cannot stand in for the damaged row at index 2.
    T.truthy(table.concat(lines, "\n"):match("2 %(damaged catch%).-Earlier.-Later"))
  end)

  -- Both # and ipairs can hide evidence behind a gap.
  T.it("flags sparse AFK evidence and reports every remaining row in order", function()
    local lines = Report.lines({ schema = 4, capture = { afk = {
      [4] = { e = "watch", t = 1300 }, [2] = { e = "flag", t = 1000 },
    } } })
    local report = table.concat(lines, "\n")
    T.truthy(report:find("damaged AFK list", 1, true))
    T.truthy(report:find("2 records: flag x1, watch x1", 1, true))
    T.truthy(report:match("1000%.000 flag.-1300%.000 watch"))
  end)

  -- Indexing a damaged catch aborts the report. Silently skipping it hides the damage.
  T.it("marks a non-record catch and still reports errors and AFK evidence", function()
    local lines = Report.lines({ schema = 4, capture = { catches = { false },
      errors = { { where = "boot:tank", msg = "invalid history", n = 1 } },
      afk = { { e = "flag", v = true, t = 1000 } } } })
    local report = table.concat(lines, "\n")
    T.truthy(report:find("damaged catch", 1, true))
    T.truthy(report:find("invalid history", 1, true))
    T.truthy(section(lines))
  end)

  T.it("lists every record, oldest first, with a count per kind; a kind it has never seen prints the same way", function()
    local db = { schema = 4, capture = { afk = {
      { e = "cvar", t = 1000, ts = 1795000000, autoClearAFK = "1" },
      { e = "flag", t = 1000, ts = 1795000000, v = false, chat = false, combat = false, since = 0, pk = "login", login = true },
      { e = "flag", t = 1010.25, ts = 1795000010, v = "<secret>", chat = true, combat = false, since = 10.25, pk = "login" },
      { e = "away", t = 1300, ts = 1795000300, on = true, why = "idle", spell = 1, mode = "trusted" },
      { e = "watch", t = 1300.5, ts = 1795000300, open = true, how = "afk", size = { w = 1920, h = 1080 } },
      { e = "logout", t = 1420, ts = 1795000420, away = true, spellAge = 120, resting = true, zone = "Inn", map = 990701 },
    } } }
    local lines = Report.lines(db)
    local at = section(lines)
    T.truthy(at, "the section is there")
    T.eq(lines[at], "AFK (P33-P35): 6 records: away x1, cvar x1, flag x2, logout x1, watch x1")
    T.eq(lines[at + 1], "  1000.000 cvar autoClearAFK=1 ts=1795000000")
    T.eq(lines[at + 2], "  1000.000 flag chat=false combat=false login=true pk=login since=0 ts=1795000000 v=false")
    T.eq(lines[at + 3], "  1010.250 flag chat=true combat=false pk=login since=10.25 ts=1795000010 v=<secret>")
    T.eq(lines[at + 4], "  1300.000 away mode=trusted on=true spell=1 ts=1795000300 why=idle")
    T.eq(lines[at + 5], "  1300.500 watch how=afk open=true size={h=1080,w=1920} ts=1795000300")
    T.eq(lines[at + 6], "  1420.000 logout away=true map=990701 resting=true spellAge=120 ts=1795000420 zone=Inn")
    T.eq(lines[at + 7], nil, "the section ends the report")
  end)

  T.it("says so when a capture holds none (a save from before account schema 4, or one with no AFK yet)", function()
    T.eq(Report.lines({ schema = 3, capture = {} })[section(Report.lines({ schema = 3, capture = {} }))],
      "AFK (P33-P35): none recorded")
    local lines = Report.lines({ schema = 4, capture = { afk = {} } })
    T.eq(lines[section(lines)], "AFK (P33-P35): none recorded")
    local odd = Report.lines({ schema = 4, capture = { afk = { "not a record" } } })
    T.eq(odd[section(odd) + 1], "  ? not a record")
  end)
end)
