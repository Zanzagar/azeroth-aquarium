-- WoW glue for K301's idle state (docs/design/idle-progression.md section 2.1; docs/design/asap-plan.md section 2.3).
-- It feeds Sim/Away (ns.AwaySim) the AFK flag, presence, combat and instances, keeps one timer for the machine's next
-- deadline, and records the P33 and P34 evidence, with P35's logout countdown, in AzerothAquariumDB.capture.afk (account
-- schema 4).
-- Evidence: stub-verified only (tests/test_away.lua, tests/test_keepwatch.lua). P33-P35 are client-verified only from
-- the owner's capture.
--
-- ns.Away, for the rest of the addon (call with a dot):
--   ns.Away.IsAway(), ns.Away.IsIdle()   the state now: away, or idle (away or the Watch view up)
--   ns.Away.WatchBlocker()               "combat" or "instance" when the view cannot open, else nil
--   ns.Away.Choice()                     the "When AFK" choice: "pause" (the default) or "watch" (Keep watch)
--   ns.Away.SetChoice(c)                 sets it and saves it in AzerothAquariumDB.settings.afk; false if c is neither
--   ns.Away.Subscribe(fn)                fn(action) for each "away", "open" and "close" action, in order; returns a bus
--                                        token (ns.bus:Off(token) unsubscribes). UI/TankWindow.lua opens and closes the
--                                        Watch view on them
--   ns.Away.Presence(kind)               presence from outside this file: "click" for a tank click
--   ns.Away.WatchOpened(how), ns.Away.WatchClosed(how)   the Watch view reports every open and close
--   ns.Away.Record(rec)                  one evidence record into capture.afk, with this file's cap and guards (P35)
local _, ns = ...
local Env, Util = ns.Env, ns.Util

local Away = {}
ns.Away = Away
ns.RegisterModule("Away", Away)

Away.MAX_RECORDS = 200 -- capture.afk keeps the newest 200 records (asap-plan.md section 2.6)
Away.ACTION_EVENT = "AWAY_ACTION" -- the bus event Subscribe listens to

-- Events and their payloads, from the client's docs (ForeverAPI d7ba56e): PLAYER_FLAGS_CHANGED(unitTarget), which
-- fires for other units too (docs/systems/Unit.md:2667-2672); PLAYER_STARTED_MOVING (Unit.md:2796-2801);
-- PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi), PLAYER_CAMPING and PLAYER_LOGOUT
-- (docs/systems/SystemInfo.md:105-138).
Away.EVENTS = { "PLAYER_FLAGS_CHANGED", "PLAYER_STARTED_MOVING", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "PLAYER_ENTERING_WORLD", "PLAYER_CAMPING", "PLAYER_LOGOUT" }
Away.UNIT_EVENTS = { "UNIT_SPELLCAST_SENT" }

local machine -- the Sim/Away machine, from PLAYER_LOGIN
Away.loading = false -- the window holds requests until the first frame after world entry
local viewUp = false -- whether the Watch view is up, as the window last reported it (WatchOpened, WatchClosed)
local handlers = {}

-- A plain boolean, or nil for a secret, a missing API or anything else.
local function plainBool(v)
  if Env.isSecret(v) or type(v) ~= "boolean" then return nil end
  return v
end

local function ms(t) return Util.round(t, 3) end

-- The saved "When AFK" choice: "watch" only when it says so.
local function savedChoice()
  local settings = type(ns.db) == "table" and ns.db.settings
  return type(settings) == "table" and settings.afk == "watch" and "watch" or "pause"
end

-- The capture while it takes evidence, else nil: never while the save is read-only (a newer addon's) or the capture is off.
local function recording()
  local capture = ns.capture
  if ns.readOnly or not capture or not capture:Enabled() then return nil end
  return capture
end

-- Compact saved evidence once before the first writable append. Lua 5.1 gives no
-- reliable length for a list with gaps, so pushCapped could evict newer records first.
local prepared
local function prepareEvidence(rows)
  local keys, dense = {}, {}
  if type(rows) == "table" then
    for k in pairs(rows) do
      if type(k) == "number" and k >= 1 and k < 2 ^ 53 and k == math.floor(k) then keys[#keys + 1] = k end
    end
    table.sort(keys)
    for _, k in ipairs(keys) do dense[#dense + 1] = rows[k] end
  end
  return dense
end

-- One evidence record into capture.afk, while the capture is recording. Values go through its sanitizer, so a secret is
-- stored as "<secret>". Returns the stored record, or nil.
local function record(rec)
  local capture = recording()
  if not capture then return end
  local store = capture.store
  if not prepared or store.afk ~= prepared then
    prepared = prepareEvidence(store.afk)
    store.afk = prepared
  end
  local out = {}
  for k, v in pairs(rec) do out[k] = capture:Sanitize(v) end
  Util.pushCapped(store.afk, out, Away.MAX_RECORDS)
  return out
end

-- In an instance now (IsInInstance's first value: docs/systems/Instance.md:135-142).
-- After a crossing the old world's outside answer no longer grants permission.
-- A deferred open can still get a plain answer on its own frame.
local destinationUnknown = true
local function inInstance()
  local inside = plainBool((Env.call("IsInInstance")))
  if inside ~= nil then destinationUnknown = false end
  return inside
end

-- InCombatLockdown is undocumented (ForeverAPI docs/globals-undocumented.md:962).
-- Keep the last plain observation for a later unreadable open check, and the raw answer for P33.
local lastCombat -- nil until the first plain answer or combat event, including after /reload
local function lockdown()
  local raw = Env.call("InCombatLockdown")
  local locked = plainBool(raw)
  if locked ~= nil then lastCombat = locked end
  return raw
end

local feed

-- Read the AFK flag and IsChatAFK together and record the evidence.
local function sampleFlag(t, source)
  -- An event can evaluate the deadline before its timer runs. Retire that timer
  -- so a secret read waits for the next event, even on this same frame.
  if Away.timerDue and Away.timerDue <= t then Away.timerDue = nil end
  local raw = Env.call("UnitIsAFK", "player")
  local last, kind = machine:LastPresence()
  local combat = lockdown()
  record({ e = "flag", t = ms(t), ts = Env.call("time"), v = raw, chat = Env.call("IsChatAFK"),
    combat = combat, since = ms(t - last), pk = kind, source = source,
    login = source == "PLAYER_LOGIN" or nil })
  return plainBool(raw), plainBool(combat)
end

local function readFlag(t, source, entering)
  -- A later sample can establish the first known instance after a crossing.
  -- Apply entry before the flag, but release an old blocker only after it.
  local exited = false
  if source ~= "PLAYER_ENTERING_WORLD" and source ~= "PLAYER_LOGIN" and (destinationUnknown or machine.instance) then
    local inside = inInstance()
    if inside then machine:RefreshInstance(true) end
    exited = inside == false and machine.instance
  end
  local flag, combatNow = sampleFlag(t, source)
  -- A lockdown sample can close an existing view before the combat event.
  -- Keep it separate from the event, which requires a matching combat end.
  -- The window defers new opens through loading and rechecks lockdown
  -- on the next frame. Never discard that request on an earlier sample.
  local blockNow = lastCombat and (viewUp or not Away.loading)
  -- A new player flag can supply plain clearance. An outdoor crossing
  -- alone must never retry a refused open (W1 travel limit).
  local combatCleared = source == "PLAYER_FLAGS_CHANGED" and combatNow == false
  feed(machine:Flag(flag, t, entering, blockNow, combatCleared), t)
  if combatNow then machine:ObserveLockdown() end
  if exited then feed(machine:Instance(false, t), t) end
end

-- One C_Timer.After at a time for the machine's next deadline (Adapters/Comm.lua's Schedule works the same way). A
-- deadline can only move later, except when a plain flag read ends the fallback: then away can begin at the last
-- presence + PRESENCE_WINDOW instead of + FALLBACK_IDLE. So in the fallback the timer wakes no later than that moment
-- (while it is still ahead) and no later than PRESENCE_WINDOW from now: every deadline a later read or presence can
-- bring is then at or after the pending timer. A timer that wakes early ticks, and the deadline it then gets schedules
-- the next one.
local function schedule(at)
  if type(Env.resolve("C_Timer.After")) ~= "function" then return end
  local now = Env.now()
  if machine:Mode() == "fallback" then
    local window = ns.AwaySim.PRESENCE_WINDOW
    local early = machine:LastPresence() + window
    if early > now and early < at then at = early end
    if now + window < at then at = now + window end
  end
  if Away.timerDue and Away.timerDue <= at then return end
  Away.timerDue = at
  Env.call("C_Timer.After", math.max(at - now, 0), function()
    if Away.timerDue ~= at then return end
    Away.timerDue = nil
    -- A fallback wake can outlive its deadline. It cannot confirm an open
    -- that is waiting for a player flag change, combat end or world entry.
    local t = Env.now()
    local due = machine:NextDeadline(t)
    if not due then return end
    -- Presence moved the trusted deadline. An early sample could cancel the actual check.
    if machine:Mode() == "trusted" and due > t then return schedule(due) end
    -- The flag may have cleared in chat lockdown without another event once readable.
    -- Flag evaluates the deadline too, including the fallback when there is no plain answer.
    local ok, err = pcall(readFlag, t, "timer")
    if not ok then
      if ns.Probe then ns.Probe.RecordError("Away:tick", err) end
      geterrorhandler()(err)
    end
  end)
end

-- Carries out the machine's actions: the deadline goes to the timer; every away, open and close goes to the
-- subscribers, and each away change into the evidence.
feed = function(actions, t)
  for _, a in ipairs(actions) do
    if a.kind == "deadline" then
      schedule(a.at)
    else
      if a.kind == "away" then
        record({ e = "away", t = ms(t), ts = Env.call("time"), on = a.on, why = a.why, spell = a.spell, mode = a.mode })
      end
      if ns.bus then ns.bus:Emit(Away.ACTION_EVENT, a) end
    end
  end
end

function handlers.PLAYER_FLAGS_CHANGED(unit)
  if Env.isSecret(unit) or unit ~= "player" then return end
  readFlag(Env.now(), "PLAYER_FLAGS_CHANGED")
end

local function presence(kind)
  local now = Env.now()
  feed(machine:Presence(kind, now), now)
end

function handlers.PLAYER_STARTED_MOVING() presence("move") end

-- (unitTarget, target, castGUID, spellID): registered for player, but checked in case the unit filter is missing.
function handlers.UNIT_SPELLCAST_SENT(unit)
  if Env.isSecret(unit) or unit ~= "player" then return end
  presence("cast")
end

local function deadlineDue(now)
  local at = machine:NextDeadline(now)
  return at and at <= now
end

local function combat(on)
  lastCombat = on
  local now = Env.now()
  if on and deadlineDue(now) then return readFlag(now, "PLAYER_REGEN_DISABLED", "combat") end
  -- A deadline can pass while the flag is still secret. Refresh before releasing either
  -- blocker, while the machine cannot reopen the view on the stale answer.
  if not on and (machine:NeedsFlag() or machine:IsAway(now)) then readFlag(now, "PLAYER_REGEN_ENABLED") end
  feed(machine:Combat(on, now), now)
end

function handlers.PLAYER_REGEN_DISABLED() combat(true) end
function handlers.PLAYER_REGEN_ENABLED() combat(false) end

-- (isInitialLogin, isReloadingUi). Sim/Away needs neither: PLAYER_LOGIN fires at a login and at a /reload alike, and
-- its read there is the baseline. Every loading screen fires this event, so the instance state is read again here.
function handlers.PLAYER_ENTERING_WORLD()
  local now = Env.now()
  local inside = inInstance()
  destinationUnknown = inside == nil
  if inside and (deadlineDue(now) or machine:NeedsFlag()) then return readFlag(now, "PLAYER_ENTERING_WORLD", "instance") end
  if not inside and (machine:NeedsFlag() or machine:IsAway(now)) then readFlag(now, "PLAYER_ENTERING_WORLD") end
  feed(machine:Instance(inside, now), now)
end

-- P34: whether Forever logs out an AFK character, where, and after how long (idle-progression.md section 4.4). The
-- machine catches up first, so a spell whose timer has not yet run is in the snapshot (begun at it, a frame late at
-- most when the timer runs on time).
local function logoutRecord(e)
  local now = Env.now()
  if deadlineDue(now) then readFlag(now, e) end
  local _, start = machine:Spell()
  return record({ e = e, t = ms(now), ts = Env.call("time"), away = machine:IsAway(now),
    spellAge = start and ms(now - start) or nil, resting = Env.call("IsResting"),
    zone = Env.call("GetRealZoneText"), map = Env.call("C_Map.GetBestMapForUnit", "player") })
end

function handlers.PLAYER_LOGOUT() logoutRecord("logout") end

-- The logout countdown is up: StaticPopupDialogs["CAMP"] (UI/Blizzard_StaticPopup_Game/GameDialogDefs.lua:245-258).
local function countdownUp()
  return Env.call("StaticPopup_Visible", "CAMP") and true or false
end

-- P35: with the Watch view open, the camping record also says so (watch) and whether the countdown is up (camp). The
-- client raises it in its own handler of this event (UI/Blizzard_Game/Shared/EventImplementation.lua:160-162), which may
-- run after this one, so the next frame asks again, if the capture still records.
function handlers.PLAYER_CAMPING()
  local rec = logoutRecord("camping")
  if not rec or not viewUp then return end
  rec.watch, rec.camp = true, countdownUp()
  if not rec.camp then
    Env.call("C_Timer.After", 0, function() if recording() then rec.camp = countdownUp() end end)
  end
end

function Away:OnLogin()
  if machine then return end
  local now = Env.now()
  machine = ns.AwaySim.new({ choice = savedChoice(), now = now })
  self.machine = machine
  local frame = CreateFrame("Frame")
  self.frame = frame
  for _, ev in ipairs(Away.EVENTS) do frame:RegisterEvent(ev) end
  for _, ev in ipairs(Away.UNIT_EVENTS) do
    if type(frame.RegisterUnitEvent) == "function" then frame:RegisterUnitEvent(ev, "player") else frame:RegisterEvent(ev) end
  end
  frame:SetScript("OnEvent", function(_, event, ...)
    local h = handlers[event]
    if h then h(...) end
  end)
  -- Adapters/Catch.lua's CATCH_CONFIRMED: the item reached the bags.
  if ns.bus then ns.bus:On("CATCH_CONFIRMED", function() presence("catch") end) end
  record({ e = "cvar", t = ms(now), ts = Env.call("time"), autoClearAFK = Env.call("C_CVar.GetCVar", "autoClearAFK") })
  -- The flag first, so a plain read ends the fallback before any deadline is scheduled.
  readFlag(now, "PLAYER_LOGIN") -- the baseline: Sim/Away never opens the view for a flag already on now
  -- Login sampled lockdown in readFlag. Only a combat event sets the lasting blocker.
  feed(machine:Instance(inInstance(), now), now)
end

-- Public -----------------------------------------------------------------------------------------------------------

-- World entry and the first visible frame can disagree. A false read
-- ends the spell. A secret one cancels the request until confirmation.
function Away.ConfirmPendingWatch()
  if not machine or not machine.opening then return false end
  readFlag(Env.now(), "deferred")
  return machine.opening
end

-- The event can precede lockdown. A fresh read can also catch a blocker before its event.
function Away.WatchBlocker()
  if machine and machine.combat then return "combat" end
  lockdown()
  if lastCombat ~= false then return "combat" end
  local inside = inInstance()
  if destinationUnknown then return "instance" end
  if machine then inside = machine:RefreshInstance(inside) end
  if inside then return "instance" end
end

function Away.IsAway() return machine ~= nil and machine:IsAway(Env.now()) end
-- A loading screen can delay the actual close past the machine's request.
function Away.IsIdle() return viewUp or Away.IsAway() end
function Away.Choice() return machine and machine:Choice() or savedChoice() end

-- Called with a colon by mistake, the first argument is ns.Away itself: skip it.
local function arg(a, b) if a == Away then return b end return a end

function Away.SetChoice(a, b)
  local c = arg(a, b)
  if c ~= "pause" and c ~= "watch" then return false end
  if machine then feed(machine:SetChoice(c), Env.now()) end
  if not ns.readOnly and type(ns.db) == "table" then
    if type(ns.db.settings) ~= "table" then ns.db.settings = {} end
    ns.db.settings.afk = c
  end
  return true
end

function Away.Subscribe(a, b)
  local fn = arg(a, b)
  return ns.bus:On(Away.ACTION_EVENT, fn)
end

function Away.Presence(a, b)
  if machine then presence(arg(a, b)) end
end

local function watchCause(now, source)
  if not deadlineDue(now) then return nil end
  local _, changed = machine:RefreshFlag(sampleFlag(now, source), now)
  return changed and "flag" or nil
end

function Away.WatchOpened(a, b)
  if not machine then return end
  viewUp = true
  local now = Env.now()
  -- An overdue flag refresh can see combat after the window's own check.
  local cause = watchCause(now, "open")
  feed(machine:WatchOpened(arg(a, b), now, cause, lastCombat), now)
end

function Away.WatchClosed(a, b)
  if not machine then return end
  local now = Env.now()
  -- Blizzard can close the window before PLAYER_ENTERING_WORLD. Let WatchClosed
  -- evaluate the fresh answer with the automatic open inhibited.
  local how = arg(a, b)
  -- Refusing a reopen during loading leaves the original close outstanding.
  if how ~= "refused" then viewUp = false end
  local combatRefusal = how == "refused" and lastCombat
  if how == "refused" and not combatRefusal and (lastCombat == nil or destinationUnknown) then
    how = "unconfirmed"
  end
  feed(machine:WatchClosed(how, now, watchCause(now, "close"), combatRefusal), now)
end

function Away.Record(a, b)
  local rec = arg(a, b)
  if type(rec) == "table" then record(rec) end
end
