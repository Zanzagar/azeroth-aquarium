-- Bootstrap: load saved data, start the capture probe, slash commands.
local ADDON_NAME, ns = ...
local Env = ns.Env
local SavedData = ns.SavedData

local boot = CreateFrame("Frame")
ns.bootFrame = boot

local function onAddonLoaded()
  local db, report = SavedData.Load(AzerothAquariumDB, SavedData.AccountDefaults,
    SavedData.ACCOUNT_SCHEMA, SavedData.accountMigrations)
  local cdb, creport = SavedData.Load(AzerothAquariumCharDB, SavedData.CharDefaults,
    SavedData.CHAR_SCHEMA, SavedData.charMigrations)
  AzerothAquariumDB, AzerothAquariumCharDB = db, cdb
  ns.db, ns.charDB = db, cdb
  ns.dbReport, ns.charDBReport = report, creport
  -- Saved data from a NEWER addon version: run read-only so a downgrade never destroys it.
  ns.readOnly = report.future or creport.future
  ns.bus = ns.EventBus.new(function(err) local h = geterrorhandler(); h(err) end)
  local store = ns.readOnly and { enabled = false } or db.capture
  ns.capture = ns.Capture.new(store, { isSecret = Env.isSecret, now = Env.now })
  if not ns.readOnly then db.capture.sessions = (db.capture.sessions or 0) + 1 end
  ns.tank = ns.Tank.new(ns.Motion.newRng(math.floor(Env.call("time") or 1)))
end

-- First slice: the tank shows the most recent fishing catches, and new catches swim in live.
local function startTank()
  local catches = (ns.db and ns.db.capture and ns.db.capture.catches) or {}
  local first = math.max(1, #catches - ns.tank.capacity + 1)
  for i = first, #catches do ns.tank:AddFromCatch(catches[i]) end
  ns.bus:On("CATCH", function(catch) ns.tank:AddFromCatch(catch) end)
  ns.TankWindow:Create(ns.tank)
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
      if not ok then local h = geterrorhandler(); h(("%s:%s: %s"):format(name, hook, tostring(err))) end
    end
  end
end

boot:RegisterEvent("ADDON_LOADED")
boot:RegisterEvent("PLAYER_LOGIN")
boot:SetScript("OnEvent", function(self, event, arg1)
  if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
    onAddonLoaded()
    runModules("OnAddonLoaded")
    self:UnregisterEvent("ADDON_LOADED")
  elseif event == "PLAYER_LOGIN" then
    ns.Probe:Init(ns.capture)
    startTank()
    runModules("OnLogin")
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
  elseif arg == "clear" then ns.capture:Clear()
  end
  Env.print(("capture %s: %d events, %d catches, %d sessions. /reload writes them to disk.")
    :format(store.enabled == false and "OFF" or "ON", #(store.events or {}), #(store.catches or {}),
      store.sessions or 0))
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

function commands.reloadtest()
  Env.print("testing whether addons may call ReloadUI (the UI should reload now)...")
  ns.Probe:RequestReload()
end

function commands.checklist()
  Env.print("Client checklist (docs/client-checklist.md): 1) fish 10+ min with auto-loot ON, then 5 min OFF;"
    .. " 2) fish a pool and open water; 3) /aquarium models; 4) /aquarium bench; 5) /aquarium commtest;"
    .. " 6) /aquarium reloadtest; 7) /reload or log out to save.")
end

function commands.help()
  Env.print("/aquarium (toggle the tank) | version | capture [on|off|clear] | models [displayID ...] |"
    .. " bench | commtest | reloadtest | checklist")
end

function commands.tank() ns.TankWindow:Toggle() end
commands[""] = commands.tank

SLASH_AZEROTHAQUARIUM1 = "/aquarium"
SLASH_AZEROTHAQUARIUM2 = "/azaq"
SlashCmdList.AZEROTHAQUARIUM = function(msg)
  local cmd, rest = tostring(msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
  local fn = commands[(cmd or ""):lower()] or commands.help
  fn(rest)
end
