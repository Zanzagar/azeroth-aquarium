-- Bootstrap: load saved data, start the capture probe, wire catches to the tank, slash commands.
local ADDON_NAME, ns = ...
local Env = ns.Env
local SavedData = ns.SavedData

local boot = CreateFrame("Frame")
ns.bootFrame = boot

-- Lua errors inside our own handlers and hooks go into the capture (capture.errors, Capture/Probe.lua),
-- so a broken handler shows there instead of looking like "no fishing".
local function recordError(where, err)
  local probe = ns.Probe
  if probe and probe.RecordError then probe.RecordError(where, err) end
end

-- Recorded, then handed to the client's error handler as before.
local function reportError(where, err, shown)
  recordError(where, err)
  local h = geterrorhandler()
  h(shown or err)
end

local function onAddonLoaded()
  -- Load applies defaults and migrations in place. If either schema is newer, load the
  -- other save on a private copy and never assign either result back to SavedVariables.
  local account, character = AzerothAquariumDB, AzerothAquariumCharDB
  if SavedData.IsFuture(account, SavedData.ACCOUNT_SCHEMA) then
    character = ns.Util.deepCopy(character)
  elseif SavedData.IsFuture(character, SavedData.CHAR_SCHEMA) then
    account = ns.Util.deepCopy(account)
  end
  -- Both defaults are legitimate on first use. After an export, synthesizing them
  -- can replace the last good line or reuse its sequence, even on the next login.
  local capture = type(account) == "table" and account.capture
  local export = type(account) == "table" and account.export
  local seq
  if type(export) == "table" then seq = export.seq end
  local hasLine = AzerothAquariumExport ~= nil
  local hasHistory = hasLine or (tonumber(seq) or 0) > 0
  local missingCatches = hasHistory and (type(capture) ~= "table" or capture.catches == nil)
  local db, report = SavedData.Load(account, SavedData.AccountDefaults,
    SavedData.ACCOUNT_SCHEMA, SavedData.accountMigrations)
  local cdb, creport = SavedData.Load(character, SavedData.CharDefaults,
    SavedData.CHAR_SCHEMA, SavedData.charMigrations)
  ns.db, ns.charDB = db, cdb
  ns.dbReport, ns.charDBReport = report, creport
  -- Saved data from a NEWER addon version: run read-only so a downgrade never destroys it.
  ns.readOnly = report.future or creport.future
  if not ns.readOnly then
    -- Retain evidence of an earlier export even if migration would reset a damaged counter.
    if hasHistory and type(db.export) == "table" then db.export.seq = seq end
    AzerothAquariumDB, AzerothAquariumCharDB = db, cdb
  end
  ns.bus = ns.EventBus.new(function(err, event) reportError("bus:" .. tostring(event), err) end)
  -- Never replace a damaged capture with the live session's temporary store.
  local damaged = type(db.capture) ~= "table"
  local store = ns.readOnly and { enabled = false } or db.capture
  if damaged and not ns.readOnly then store = {} end
  -- A newer character save uses a temporary capture. Check the real account
  -- history for the warning, without diagnosing an unknown account schema.
  local invalid = damaged or missingCatches or (ns.readOnly and not report.future
    and not ns.Capture.ValidCatches(db.capture.catches))
  ns.capture = ns.Capture.new(store, { isSecret = Env.isSecret, now = Env.now,
    missingCatches = not report.future and invalid })
  if not ns.readOnly then store.sessions = (tonumber(store.sessions) or 0) + 1 end
  -- What Load mended in the saved tank, and why the old catches could not start one. The notes never repeat what was found.
  for _, note in ipairs(report.notes) do recordError("boot:repair", note) end
  if report.seed and report.seed.failed then
    recordError("boot:repair", "the old catches could not start the tank: " .. report.seed.failed)
  end
end

local DAMAGED_CATCHES = "Saved catches are damaged. Your aquarium is safe. Export is paused."

-- The tank (docs/design/owner-forks.md#decided-catch-types-2026-12-01): what swims are the saved residents. ns.Living brings
-- them, and every fish that Catch's CATCH_CONFIRMED says reached the bags. The Probe's CATCH only records evidence.
-- A damaged history of catches pauses the export and nothing else: the aquarium is saved apart from it, new fish included
-- (docs/design/owner-forks.md#decided-small-answers-2026-12-25).
local function startTank()
  if ns.capture.damagedCatches then
    recordError("boot:tank", "invalid capture.catches list")
    Env.print(DAMAGED_CATCHES)
  end
  ns.tank = ns.Tank.new(ns.Motion.newRng(math.floor(Env.call("time") or 1)), 4) -- 4: until Living says what the frame holds
  local drawn = ns.Living.Start()
  ns.tankFilled = drawn and not ns.capture.damagedCatches -- else the export keeps its last good line
  ns.TankWindow:Create(ns.tank)
end

-- What loaded and how each boot step and module hook went (capture meta.modules): "ok", "error", or
-- "none" for a module without that hook. `loaded` lists the namespace's modules, so a file that failed
-- to load shows by its absence.
local status = { boot = {}, OnAddonLoaded = {}, OnLogin = {} }

local function saveStatus()
  if not ns.capture then return end
  local loaded = {}
  for k, v in pairs(ns) do
    if type(k) == "string" and type(v) == "table" and k:find("^[A-Z]") then loaded[#loaded + 1] = k end
  end
  table.sort(loaded)
  local order = {}
  for i, name in ipairs(ns.moduleOrder) do order[i] = name end
  status.order, status.loaded = order, loaded
  ns.capture:SetMeta("modules", status)
  -- The sanitizer keeps 64 entries of a table (Core/Capture.lua), and we have more files. These are our own names, so the
  -- whole list goes in as it is.
  local modules = ns.capture.store.meta.modules
  if type(modules) == "table" then modules.loaded = loaded end
end

local function step(name, fn)
  local ok, err = pcall(fn)
  status.boot[name] = ok and "ok" or "error"
  if not ok then reportError("boot:" .. name, err) end
end

-- Modules registered with ns.RegisterModule(name, mod) get mod:OnAddonLoaded() after saved data
-- loads and mod:OnLogin() at PLAYER_LOGIN, in registration (TOC) order. A failing module is reported
-- and does not stop the others.
local function runModules(hook)
  for _, name in ipairs(ns.moduleOrder) do
    local mod = ns.modules[name]
    local fn = mod and mod[hook]
    if type(fn) == "function" then
      local ok, err = pcall(fn, mod)
      status[hook][name] = ok and "ok" or "error"
      if not ok then reportError(name .. ":" .. hook, err, ("%s:%s: %s"):format(name, hook, tostring(err))) end
    else
      status[hook][name] = "none"
    end
  end
  saveStatus()
end

-- A module's own event frame (mod.frame) gets the same recording: its OnEvent errors are recorded,
-- then raised again unchanged, so the client and the tests see them exactly as before.
local guarded = setmetatable({}, { __mode = "k" })
local function guardFrame(name, frame)
  if type(frame) ~= "table" or guarded[frame] or type(frame.GetScript) ~= "function" then return end
  local inner = frame:GetScript("OnEvent")
  if type(inner) ~= "function" then return end
  guarded[frame] = true
  frame:SetScript("OnEvent", function(f, event, ...)
    local ok, err = pcall(inner, f, event, ...)
    if not ok then
      recordError(name .. ":" .. tostring(event), err)
      error(err, 0)
    end
  end)
end

boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
    step("savedData", onAddonLoaded)
    runModules("OnAddonLoaded")
    self:UnregisterEvent("ADDON_LOADED")
  elseif event == "PLAYER_LOGIN" then
    step("probe", function() ns.Probe:Init(ns.capture) end)
    step("tank", startTank)
    runModules("OnLogin")
    for _, name in ipairs(ns.moduleOrder) do
      local mod = ns.modules[name]
      if type(mod) == "table" then guardFrame(name, rawget(mod, "frame")) end
    end
    if ns.readOnly then
      Env.print("saved data is from a newer version; running read-only.")
    end
  end
end)

-- Slash commands ----------------------------------------------------------------------------
local commands = {}

function commands.version()
  Env.print(("version %s (interface %d)"):format(ns.VERSION, ns.INTERFACE))
end

function commands.capture(arg)
  local store = ns.capture and ns.capture.store
  if not store then return end
  if arg == "on" then store.enabled = true
  elseif arg == "off" then store.enabled = false
  elseif arg == "clear" then
    ns.capture:Clear(store ~= ns.db.capture)
    ns.Probe:ClearEvidence()
  end
  if ns.capture.damagedCatches then
    Env.print(DAMAGED_CATCHES)
  elseif ns.tankFilled == false then
    -- Clearing a damaged list restores recording, but the live tank is still incomplete.
    Env.print("Export is paused for this session.")
  end
  if store ~= ns.db.capture then
    Env.print("This session cannot save captures. Saved data is damaged or read-only.")
    return
  end
  -- A damaged list can have holes. Count the same numeric rows as tools/capture-report.lua.
  local function count(t)
    if type(t) ~= "table" then return 0 end
    local n = 0
    for i in pairs(t) do
      if type(i) == "number" and i >= 1 and i < 2 ^ 53 and i == math.floor(i) then n = n + 1 end
    end
    return n
  end
  Env.print(("capture %s: %d events, %d catches, %d windows, %d errors, %d AFK records, %d sessions. /reload writes them to disk.")
    :format(store.enabled == false and "OFF" or "ON", count(store.events), count(store.catches),
      count(store.windows), count(store.errors), count(store.afk), store.sessions or 0))
end

function commands.models(arg)
  local ids = {}
  for id in tostring(arg or ""):gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
  if #ids == 0 then
    for _, c in ipairs(ns.ModelCandidates or {}) do ids[#ids + 1] = c.id end
    Env.print(("testing %d built-in creature display IDs (about %d s)..."):format(#ids, math.ceil(#ids * 0.4)))
  end
  local started = ns.Probe:TestModels(ids, function(results)
    local loaded = 0
    for _, fileID in pairs(results) do if fileID and fileID ~= 0 then loaded = loaded + 1 end end
    Env.print(("model test: %d of %d display IDs loaded. /reload to save."):format(loaded, #ids))
  end)
  if not started then Env.print("model test unavailable (no PlayerModel).") end
end

function commands.bench()
  local started = ns.Bench:Run(ns.capture, function(results)
    local parts = {}
    for _, st in ipairs(results.stages) do
      parts[#parts + 1] = ("%s%d=%s"):format(st.kind:sub(1, 1), st.n, st.fpsAvg and ("%.0f"):format(st.fpsAvg) or "?")
    end
    Env.print("benchmark done (avg fps): " .. table.concat(parts, " ") .. ". /reload to save.")
  end)
  if not started then Env.print("benchmark already running.") end
end

function commands.commtest()
  local started = ns.CommTest:Run(ns.capture, function(results)
    local parts = {}
    for chatType, res in pairs(results.sends) do parts[#parts + 1] = chatType .. "=" .. tostring(res) end
    Env.print(("comm test: sends {%s}, %d pings came back. /reload to save."):format(table.concat(parts, ", "),
      #results.received))
  end)
  if started then Env.print("sent one test ping on each addon channel you can use; results in 5 s...")
  else Env.print("comm test already running.") end
end

-- The in-client self-test (Capture/SelfTest.lua): a failed check means the client's Lua computes
-- differently from the headless Lua the sim is tested on.
function commands.selftest()
  local ok, r = pcall(ns.SelfTest.Run, ns.SelfTest, "command", true)
  if not ok or type(r) ~= "table" then
    Env.print("self-test could not run: " .. tostring(r))
    return
  end
  local failed = {}
  for _, c in ipairs(r.checks) do
    if not c.ok then failed[#failed + 1] = c.name end
  end
  local line = ("self-test: %d/%d passed"):format(r.passed, r.passed + r.failed)
  if r.ms then line = line .. (" in %.1f ms"):format(r.ms) end
  if #failed > 0 then line = line .. ". FAILED: " .. table.concat(failed, ", ") end
  Env.print(line .. ". /reload to save.")
end

function commands.reloadtest()
  Env.print("testing whether addons may call ReloadUI (the UI should reload now)...")
  ns.Probe:RequestReload()
end

-- The owner's next play session, compact. docs/client-checklist.md has each step and what it proves.
local CHECKLIST = {
  "Next client session (each step and what it proves: docs/client-checklist.md):",
  "Check /aquarium capture. If OFF, run /aquarium capture on then /reload. Confirm ON before starting.",
  "1) Fish open water about 15 min with auto-loot ON, then about 5 min with auto-loot OFF.",
  "2) Fish one pool until it is gone. 3) Cast, then loot a mob before the bobber bites.",
  "4) /aquarium models, then /aquarium bench (it takes its 2 screenshots; keep the window in view).",
  "5) /aquarium commtest in a guild or party. 6) /aquarium reloadtest (wait 3 seconds before a manual /reload if needed).",
  "   Save the login result on the PC with make captures before /aquarium selftest.",
  "7) /aquarium render scene, then /aquarium render models (look at the tank), then /aquarium render 2d.",
  "8) AFK flag (P33). Check AFK is off before each trial. If still on, use /afk to clear it and report any manual reset.",
  "   Type /afk, wait 6 min, then move. Check AFK is off. Stand still until the client marks you AFK, then move.",
  "   Check AFK is off. Type /afk, confirm AFK is on, then send a chat message without moving. Say if it clears AFK.",
  "   Check AFK is off. Type /afk while fishing, and keep fishing a few minutes.",
  "9) Watch view (P35), outside inns and cities: in Options > AddOns > Azeroth Aquarium set When AFK to Keep watch.",
  "   First clear the AFK flag if set. Move a step, type /afk and stand still for 5 min.",
  "   When the tank fills the screen, press Escape. Report whether Escape closed Watch.",
  "   Check AFK is off and clear it if needed.",
  "   Move a step, type /afk and wait another 5 min. When Watch opens, move to close it.",
  "   Type /aquarium watch, then /camp. Does the logout countdown show over the tank?",
  "   Press Escape to stay logged in, then move to close Watch.",
  "10) Optional, AFK logout (P34): stay AFK in an inn until the client logs you out (that writes the capture too).",
  "11) Export line (P36): log out once, unless step 10 did. That writes the capture and the tank's export line to disk.",
}

function commands.checklist()
  for _, line in ipairs(CHECKLIST) do Env.print(line) end
end

-- The tank's look (docs/design/owner-forks.md#decided-fish-look-2026-12-01): UI/TankWindow.lua saves it
-- per character. 2d is the default until /aquarium bench shows the 3D looks are affordable.
function commands.render(arg)
  local mode = tostring(arg or ""):lower()
  local win = ns.TankWindow
  if mode == "" then
    Env.print(("render mode: %s. /aquarium render 2d|scene|models"):format(win:GetRenderMode()))
  elseif win:SetRenderMode(mode) then
    Env.print("render mode: " .. mode)
  else
    Env.print("render modes: 2d, scene or models")
  end
end

-- The tank's own actions (ns.Living), as its buttons will do them.
function commands.feed()
  local ok, fed = ns.Living.FeedAll()
  Env.print(ok and fed .. " fish fed." or "No fish is hungry.")
end

function commands.sweep()
  local ok, glimmer = ns.Living.Sweep()
  Env.print(ok and glimmer .. " Glimmer taken from the floor." or "There is no Glimmer on the floor.")
end

function commands.buy()
  local offer = ns.Living.View().nextFrame
  local ok, why = ns.Living.Buy()
  if ok then Env.print(("The %s is yours. It holds %d fish."):format(offer.name, offer.capacity))
  elseif why == "keeper" then Env.print(("The %s needs Keeper level %d."):format(offer.name, offer.keeper))
  elseif why == "glimmer" then
    Env.print(("The %s costs %d Glimmer. You have %d."):format(offer.name, offer.cost, ns.Living.View().glimmer))
  else Env.print("Brookwater has its last frame.") end
end

-- Debug time controls (docs/design/gdd.md:790, :902). A release answers them like any word it does not know.
local function isDev() return ns.VERSION == "dev" end

function commands.fast()
  if not isDev() then return commands.help() end
  local on = not ns.Living.View().fast
  ns.Living.SetFast(on)
  Env.print(on and "The care clock runs 20 times as fast. /aquarium fast again for its own speed."
    or "The care clock runs at its own speed.")
end

function commands.day()
  if not isDev() then return commands.help() end
  local _, day, week = ns.Living.NextDay()
  Env.print(("It is day %d, week %d in the tank."):format(day, week))
end

function commands.help()
  Env.print("/aquarium (toggle the tank) | watch (the Watch view) | feed | sweep | buy | version | capture [on|off|clear] |"
    .. " render [2d|scene|models] | models [displayID ...] | bench | commtest | reloadtest | selftest | checklist"
    .. (isDev() and " | fast | day" or ""))
end

function commands.tank() ns.TankWindow:Toggle() end
-- The Watch view (docs/design/ui-style.md row 36), as the lantern opens and closes it.
function commands.watch() ns.TankWindow:ToggleWatch("slash") end
commands[""] = commands.tank

SLASH_AZEROTHAQUARIUM1 = "/aquarium"
SLASH_AZEROTHAQUARIUM2 = "/azaq"
local function slash(msg)
  local cmd, rest = tostring(msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  local fn = commands[(cmd or ""):lower()] or commands.help
  fn(rest)
end
SlashCmdList.AZEROTHAQUARIUM = ns.Probe and ns.Probe.Guard("slash", slash) or slash
