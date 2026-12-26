-- W1 slice 4, "keepwatch" (docs/design/owner-forks.md#decided-afk-choice-2026-12-07; docs/design/asap-plan.md sections
-- 2.4 and 2.6; docs/design/ui-style.md row 36; docs/design/idle-progression.md section 2.1, Keep watch): going AFK opens
-- the Watch view, what closes it and what opens it again, and the P35 evidence, driven through the stub client.
-- Stub-verified only: P35 is client-verified only by the owner's session.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FRAME = "AzerothAquariumTankFrame"
local OPEN, CLOSE = 839, 840 -- the view's sounds (ui-style.md rows 1 and 36)

-- What the client's layout answers for the tank window, which the stub does not compute (its SetPoint only records the
-- anchors). GetPoint(anchorIndex) gives back point, relativeTo, relativePoint, offsetX, offsetY (ForeverAPI
-- docs/widgets/Frame.md:83). GetSize gives the size the anchors give the frame, for its ignoreRect argument defaults to
-- false (:96): [I] a frame on all of another's points has that frame's size, the one case modelled here.
local function modelLayout(frame)
  rawset(frame, "GetPoint", function(self, i)
    local p = self.__points[i]
    if p then return unpack(p, 1, 5) end
  end)
  rawset(frame, "GetSize", function(self)
    local p = self.__points
    if #p == 1 and p[1][1] == "ALL" then return p[1][2]:GetSize() end
    return self.__w, self.__h
  end)
  -- A plain frame takes the keyboard only once EnableKeyboard says so (docs/widgets/Frame.md:42,130).
  local keyboard = false
  rawset(frame, "EnableKeyboard", function(_, enable) keyboard = enable end)
  rawset(frame, "IsKeyboardEnabled", function() return keyboard end)
end

-- A secret answer (the client's chat lockdown): the test's issecretvalue recognises it.
local SECRET = setmetatable({}, { __tostring = function() return "SECRET" end })

-- A logged-in client at 1000 s (the stub's clock), with Keep watch chosen unless opts.choice says otherwise. st holds what
-- the client reports: the AFK flag (opts.afk at login; opts.noFlag leaves UnitIsAFK out), combat (opts.combat), instances and the
-- name of the Blizzard popup on screen. opts.db overrides fields of the account save; opts.loaded(ns) runs between the
-- addon's load and its login. Every PlaySound call lands in ctl.sounds.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local st = { afk = opts.afk or false, combat = opts.combat or false, instance = opts.instance or false, popup = nil }
  ctl.sounds = {}
  ctl.api("PlaySound", function(kit) ctl.sounds[#ctl.sounds + 1] = kit; return true end)
  -- UnitIsAFK(unit) -> bool (ForeverAPI docs/systems/Unit.md:1345-1354); InCombatLockdown is undocumented
  -- (docs/globals-undocumented.md:962); IsInInstance() -> bool, string (docs/systems/Instance.md:135-142).
  if not opts.noFlag then ctl.api("UnitIsAFK", function(unit) return unit == "player" and st.afk end) end
  if not opts.noCombat then ctl.api("InCombatLockdown", function() return st.combat end) end
  ctl.api("IsInInstance", function() return st.instance, st.instance and "party" or "none" end)
  -- StaticPopup_IsAnyDialogShown() -> bool; StaticPopup_Visible(which) -> the dialog's name and the dialog, or nil
  -- (UI/Blizzard_StaticPopup/StaticPopup.lua:1051-1053, 170-181).
  ctl.api("StaticPopup_IsAnyDialogShown", function() return st.popup ~= nil end)
  ctl.api("StaticPopup_Visible", function(which) if st.popup == which then return "StaticPopup1", {} end end)
  env.issecretvalue = function(v) return v == SECRET end
  local db = { schema = 4, settings = { afk = opts.choice or "watch", sound = true } }
  for k, v in pairs(opts.db or {}) do db[k] = v end
  local ns = W.loadAddon(env, "AzerothAquarium", { AzerothAquariumDB = db })
  if opts.loaded then opts.loaded(ns) end
  ctl.fire("ADDON_LOADED", "AzerothAquarium")
  ctl.fire("PLAYER_LOGIN")
  local frame = env[FRAME]
  modelLayout(frame)
  env.UIParent:SetSize(1365, 768)
  return { env = env, ctl = ctl, ns = ns, st = st, win = ns.TankWindow, frame = frame }
end

-- The AFK flag changes: /afk, the client's own idle mark, or coming back.
local function setFlag(c, on)
  c.st.afk = on
  c.ctl.fire("PLAYER_FLAGS_CHANGED", "player")
end

-- /afk right after the login at 1000, and 300 s with no presence: the view is open at 1300.
local function goAfk(c)
  setFlag(c, true)
  c.ctl.advance(300)
  assert(c.ns.Away.IsAway(), "away")
end

-- What leaving the view gives back (asap-plan.md section 2.4): the window's exact points, size, strata and shown state.
local function placement(frame)
  local points = {}
  for i, p in ipairs(frame.__points) do points[i] = { unpack(p, 1, 5) } end
  local w, h = frame:GetSize()
  return { points = points, w = w, h = h, strata = frame:GetFrameStrata(), shown = frame:IsShown() }
end

-- The player opens the tank window and leaves it at a place, size and strata of its own. Returns its placement.
local function openWindow(c)
  c.ctl.slash("")
  c.frame:ClearAllPoints()
  c.frame:SetPoint("TOPLEFT", c.env.UIParent, "TOPLEFT", 120, -80)
  c.frame:SetSize(700, 450)
  c.frame:SetFrameStrata("LOW")
  return placement(c.frame)
end

T.describe("Keep watch: going AFK opens the Watch view (asap-plan.md section 2.4)", function()
  T.it("opens it once, with no click, when the flag is on and 300 s have passed with no presence", function()
    local c = client()
    setFlag(c, true) -- /afk, right after the login at 1000
    c.ctl.advance(299)
    T.eq(c.win:IsWatching(), false, "present until 1300")
    c.ctl.advance(1)
    T.eq(c.win:IsWatching(), true, "away from 1300")
    T.eq(c.frame:IsShown(), true)
    T.eq(c.frame:GetFrameStrata(), "HIGH")
    c.ctl.advance(3600)
    T.eq(c.win:IsWatching(), true, "still open an hour later")
    T.deepEq(c.ctl.sounds, { OPEN }, "opened once")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("opens it as the flag turns on, when 300 s have passed by then (the client's own idle mark)", function()
    local c = client()
    c.ctl.advance(299)
    setFlag(c, true)
    T.eq(c.win:IsWatching(), false, "299 s after the login")
    setFlag(c, false)
    c.ctl.advance(1)
    setFlag(c, true)
    T.eq(c.win:IsWatching(), true, "300 s after it")
  end)
end)

-- The player's return: each ends the AFK spell and closes the view (ui-style.md row 36).
local RETURNS = {
  { "movement", function(c) c.ctl.fire("PLAYER_STARTED_MOVING") end },
  { "a cast", function(c) c.ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620) end },
  { "a catch", function(c) c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, qty = 1 }) end },
  { "the flag clearing", function(c) setFlag(c, false) end },
}

T.describe("Keep watch: coming back closes the view, and the window returns where it was", function()
  for _, way in ipairs(RETURNS) do
    T.it(way[1] .. " closes it, over a hidden window and over an open one", function()
      for _, wasOpen in ipairs({ false, true }) do
        local case = wasOpen and "over an open window" or "over a hidden window"
        local c = client()
        local before = wasOpen and openWindow(c) or placement(c.frame)
        goAfk(c)
        T.eq(c.win:IsWatching(), true, case)
        c.ctl.sounds = {}
        way[2](c)
        T.eq(c.win:IsWatching(), false, case)
        T.deepEq(placement(c.frame), before, case)
        T.deepEq(c.ctl.sounds, { CLOSE }, case)
        T.eq(c.ns.Away.IsIdle(), false, case)
        T.eq(#c.ctl.errors, 0)
      end
    end)
  end
end)

-- Combat as the client reports it: InCombatLockdown still answers false at PLAYER_REGEN_DISABLED, and already false at
-- PLAYER_REGEN_ENABLED (0 of 426 each: ForeverAPI docs/systems/Unit.md:2740-2752, whose "in combat" is InCombatLockdown()
-- at the event: addon/ForeverAPIProbe/probe.lua:45-48,691).
local function enterCombat(c) c.ctl.fire("PLAYER_REGEN_DISABLED"); c.st.combat = true end
local function leaveCombat(c) c.st.combat = false; c.ctl.fire("PLAYER_REGEN_ENABLED") end

T.describe("Keep watch: combat", function()
  -- Treating a login sample like a combat event loses the opening if
  -- PLAYER_REGEN_ENABLED never arrives. A real start still needs its end.
  for _, started in ipairs({ false, true }) do
    T.it("a player flag sample clears only sampled combat, start event " .. tostring(started), function()
      local c = client({ combat = true })
      if started then enterCombat(c) end
      setFlag(c, true)
      c.st.combat = SECRET
      c.ctl.advance(300)
      T.eq(c.win:IsWatching(), false)
      c.st.combat = false
      setFlag(c, true)
      T.eq(c.win:IsWatching(), not started)
      if started then
        leaveCombat(c)
        T.eq(c.win:IsWatching(), true)
      end
    end)
  end

  -- Ignoring lockdown at the overdue flag refresh leaves a manual Watch
  -- covering the fight. Only an ongoing AFK spell may bring it back.
  for _, afk in ipairs({ false, true }) do
    T.it("a manual open honors lockdown at the overdue sample, AFK " .. tostring(afk), function()
      local c = client()
      local before = openWindow(c)
      setFlag(c, true)
      c.ctl.clock, c.st.afk = 1301, afk
      local reads = 0
      c.ctl.api("InCombatLockdown", function() reads = reads + 1; return reads > 1 end)
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), false)
      T.deepEq(placement(c.frame), before)
      c.ctl.api("InCombatLockdown", function() return false end)
      leaveCombat(c)
      T.eq(c.win:IsWatching(), afk)
    end)
  end

  -- The flag sampler can see lockdown before PLAYER_REGEN_DISABLED arrives.
  -- Logging combat alone leaves the full-screen frame over the fight.
  T.it("a deadline sample closes a manual Watch on lockdown before the combat event", function()
    local c = client()
    local before = openWindow(c)
    setFlag(c, true)
    c.ctl.slash("watch")
    c.st.combat = true
    c.ctl.advance(300)
    T.eq(c.win:IsWatching(), false)
    T.deepEq(placement(c.frame), before)
    local reason
    for _, r in ipairs(c.ns.db.capture.afk) do
      if r.e == "watch" and not r.open then reason = r.how end
    end
    T.eq(reason, "combat")
    leaveCombat(c)
    T.eq(c.win:IsWatching(), true, "still AFK")
  end)

  -- Closing only at the deadline misses an AFK flag event while already away.
  T.it("a flag event during lockdown closes an automatic Watch without a combat event", function()
    local c = client()
    goAfk(c)
    c.st.combat = true
    setFlag(c, SECRET)
    T.eq(c.win:IsWatching(), false)
    c.st.afk = false
    leaveCombat(c)
    T.eq(c.win:IsWatching(), false, "the player came back")
  end)

  -- A sample can close the view. Only an actual combat-start event must wait
  -- for the matching end event before a plain negative can allow another open.
  for _, how in ipairs({ "slash", "automatic" }) do
    T.it("a plain clear after sampled lockdown allows a later " .. how .. " open", function()
      local c = client()
      c.ctl.slash("watch")
      c.st.combat = true
      setFlag(c, true)
      T.eq(c.win:IsWatching(), false)
      c.st.combat = false
      if how == "slash" then c.ctl.slash("watch") else c.ctl.advance(300) end
      T.eq(c.win:IsWatching(), true)
    end)
  end

  T.it("closes the view, and the end of combat opens it again while the player is still AFK", function()
    local c = client()
    local before = placement(c.frame)
    goAfk(c)
    enterCombat(c)
    T.eq(c.win:IsWatching(), false, "never in combat")
    T.deepEq(placement(c.frame), before)
    c.ctl.advance(30)
    T.eq(c.win:IsWatching(), false)
    leaveCombat(c)
    T.eq(c.win:IsWatching(), true, "still AFK: open again")
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE, OPEN })
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("opens nothing as it ends if the player came back during it", function()
    local c = client()
    goAfk(c)
    enterCombat(c)
    c.ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620) -- he fights back
    leaveCombat(c)
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)
end)

-- A loading screen, into an instance or out of one: from PLAYER_LEAVING_WORLD to PLAYER_ENTERING_WORLD, where the client
-- closes every window (GameEvent.HandlePlayerEnteringWorld: UI/Blizzard_Game/Shared/EventImplementation.lua:306-307), so it
-- hides every shown frame in UISpecialFrames (UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1106-1116).
-- Whether its own frame hears that event before the addon's frames or after them is not known here, so first says.
local FIRSTS = { "the client hears it end first", "the addon hears it end first" }
local function closeSpecialWindows(env)
  for _, name in pairs(env.UISpecialFrames) do
    local frame = env[name]
    if frame and frame:IsShown() then frame:Hide() end
  end
end
local function loadingScreen(c, instance, first)
  c.ctl.fire("PLAYER_LEAVING_WORLD")
  c.st.instance = instance
  if first == FIRSTS[1] then closeSpecialWindows(c.env) end
  c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
  if first == FIRSTS[2] then closeSpecialWindows(c.env) end
  c.ctl.advance(0) -- the next frame
end

T.describe("Keep watch: a flag change hidden by chat lockdown", function()
  -- A secret transition after a plain false needs one deadline even though pause stays off.
  T.it("checks a hidden AFK transition once at the moved deadline", function()
    local c = client()
    setFlag(c, SECRET)
    c.ctl.advance(10)
    c.ctl.fire("PLAYER_STARTED_MOVING")
    c.st.afk = false -- sampling at the obsolete deadline would eat the real one
    local before = #c.ns.db.capture.afk
    c.ctl.advance(299)
    T.eq(#c.ns.db.capture.afk, before, "no early read")
    T.eq(c.win:IsWatching(), false)
    c.st.afk = true
    c.ctl.advance(1)
    T.eq(c.win:IsWatching(), true)
  end)

  -- Rescheduling a spent deadline would poll or spin.
  T.it("a still hidden transition after a plain false waits for the next event", function()
    local c = client()
    -- Env.call catches API errors. Bound scheduling itself so sampledAt <= due fails promptly.
    local after, scheduled, reads = c.env.C_Timer.After, 0, 0
    c.ctl.api("C_Timer.After", function(delay, fn)
      scheduled = scheduled + 1
      if scheduled == 1 then after(delay, fn) end
    end)
    c.ctl.api("UnitIsAFK", function()
      reads = reads + 1
      return c.st.afk
    end)
    setFlag(c, SECRET)
    c.ctl.advance(300)
    T.eq(reads, 2)
    T.eq(c.ns.Away.IsAway(), false)
    c.st.afk = true
    c.ctl.advance(600)
    T.eq(scheduled, 1, "no retry after a secret deadline")
    T.eq(reads, 2)
    T.eq(c.win:IsWatching(), false)
    setFlag(c, true)
    T.eq(c.win:IsWatching(), true)
  end)

  -- Replacing the timer read with Tick keeps the stale true and opens over an active player.
  T.it("checks the flag again at the deadline even without another flag event", function()
    local c = client()
    setFlag(c, true)
    c.ctl.fire("PLAYER_STARTED_MOVING")
    setFlag(c, SECRET)
    c.st.afk = false
    c.ctl.advance(300)
    T.eq(c.win:IsWatching(), false, "the flag cleared")
    T.eq(c.ns.Away.IsAway(), false, "the tank runs")
  end)

  -- Letting open use a stale true covers the screen early. Dropping the pending open loses the confirmation.
  for _, event in ipairs({
    { "a player flag change", function(c) c.ctl.fire("PLAYER_FLAGS_CHANGED", "player") end },
    { "combat ending", function(c) enterCombat(c); leaveCombat(c) end },
    { "entering the world", function(c) loadingScreen(c, false, FIRSTS[2]) end },
  }) do
    T.it("waits for plain AFK confirmation on " .. event[1], function()
      local c = client()
      setFlag(c, true)
      setFlag(c, SECRET)
      c.ctl.advance(300)
      T.eq(c.win:IsWatching(), false, "secret at the deadline")
      c.st.afk = true
      c.ctl.advance(600)
      T.eq(c.win:IsWatching(), false, "no polling")
      event[2](c)
      T.eq(c.win:IsWatching(), true, "confirmed")
    end)
  end

  -- Letting a queued open survive a secret flag change opens on stale evidence on the next frame.
  for _, confirmed in ipairs({ true, false }) do
    T.it("rechecks an open queued behind a loading screen, then reads " .. tostring(confirmed), function()
      local c = client()
      setFlag(c, true)
      c.ctl.advance(299)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      c.ctl.advance(2)
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      setFlag(c, SECRET)
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), false, "the open was still pending")
      setFlag(c, confirmed)
      T.eq(c.win:IsWatching(), confirmed, "only plain true may resume the open")
    end)
  end

  -- Checking only an earlier secret read skips the refresh if the timer is late. Each
  -- event can be first to evaluate the deadline and must not open on the cached true.
  for _, way in ipairs({
    { "combat end", enterCombat, leaveCombat },
    { "world entry", function(c) loadingScreen(c, true, FIRSTS[1]) end,
      function(c)
        c.st.instance = false
        c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      end },
    { "camp", nil, function(c) c.ctl.fire("PLAYER_CAMPING") end },
    { "logout", nil, function(c) c.ctl.fire("PLAYER_LOGOUT") end },
  }) do
    T.it("rechecks a plain flag when " .. way[1] .. " beats the timer", function()
      local c = client()
      if way[2] then way[2](c) end
      setFlag(c, true)
      c.ctl.clock = c.ctl.clock + 301
      c.st.afk = SECRET
      way[3](c)
      T.eq(c.win:IsWatching(), false, "no confirmed AFK")
      T.deepEq(c.ctl.sounds, {}, "no transient open")
      -- Leaving a spent timer live retries without a flag, combat-end or world-entry event.
      c.st.afk = true
      c.ctl.advance(1)
      T.eq(c.win:IsWatching(), false, "wait for an event")
    end)
  end

  -- A leftover fallback wake at 600 seconds is not an event confirming the AFK flag.
  T.it("ignores the old fallback timer after a secret combat end", function()
    local c = client({ afk = SECRET })
    c.ctl.advance(310)
    setFlag(c, false)
    enterCombat(c)
    setFlag(c, true)
    c.st.afk = SECRET
    leaveCombat(c)
    c.st.afk = true
    c.ctl.advance(300)
    T.eq(c.win:IsWatching(), false)
    setFlag(c, true)
    T.eq(c.win:IsWatching(), true)
  end)

  -- Dropping the change indicator labels a newly observed transition as an idle timeout.
  for _, action in ipairs({ "open", "close" }) do
    T.it("an overdue " .. action .. " records the newly confirmed flag as the cause", function()
      local c = client()
      if action == "close" then c.ctl.slash("watch") end
      setFlag(c, SECRET)
      c.st.afk = true
      c.ctl.clock = 1301
      c.ctl.slash("watch")
      local rows = c.ns.db.capture.afk
      T.eq(rows[#rows].why, "flag")
    end)
  end

  -- The manual open also evaluates elapsed time. A stale true would log a false spell here.
  T.it("checks an overdue flag before recording a manual open", function()
    local c = client()
    setFlag(c, true)
    c.ctl.clock = c.ctl.clock + 301
    c.st.afk = false
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
    for _, rec in ipairs(c.ns.db.capture.afk) do T.falsy(rec.e == "away") end
  end)

  -- Evaluating WatchClosed against the cached true before world entry invents an AFK spell.
  T.it("refreshes the overdue flag when the client closes Watch before instance entry", function()
    local c = client()
    setFlag(c, true)
    c.ctl.slash("watch")
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.ctl.clock = c.ctl.clock + 301
    c.st.afk, c.st.instance = false, true
    closeSpecialWindows(c.env)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    for _, rec in ipairs(c.ns.db.capture.afk) do
      T.falsy(rec.e == "away", "the flag cleared before the window closed")
    end
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)

  -- Reading the flag after applying the blocker records a phantom spell. Reading true
  -- before applying it can open Watch for a frame on the way into combat or an instance.
  for _, way in ipairs({
    { "combat", enterCombat },
    { "instance", function(c)
        c.st.instance = true
        c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      end },
  }) do
    T.it("applies the blocker and current flag together on late " .. way[1] .. " entry", function()
      for _, current in ipairs({ false, true, SECRET }) do
        local c = client()
        setFlag(c, true)
        c.ctl.clock = c.ctl.clock + 301
        c.st.afk = current
        local records = c.ns.db.capture.afk
        local start = #records
        way[2](c)
        -- A logout could mask a missed refresh. Check before any further event.
        T.eq(records[start + 1] and records[start + 1].e, "flag")
        T.eq(records[start + 1].v, current == SECRET and "<secret>" or current)
        T.eq(#records - start, current == false and 1 or 2, "one transition only when away")
        if current ~= false then T.eq(records[#records].on, true) end
        c.st.afk = false
        local count = #records
        c.ctl.advance(1)
        T.eq(#records, count, "a spent timer cannot re-read the flag")
        T.deepEq(c.ctl.sounds, {}, "blocked even before the timer runs")
      end
    end)
  end

  -- Releasing combat before reading the flag records a spurious away transition on an overdue frame.
  T.it("a combat end beating the timer to a cleared flag records no AFK spell", function()
    local c = client()
    enterCombat(c)
    setFlag(c, true)
    setFlag(c, SECRET)
    c.ctl.clock = c.ctl.clock + 301
    c.st.afk = false
    leaveCombat(c)
    for _, rec in ipairs(c.ns.db.capture.afk) do
      T.falsy(rec.e == "away", "the flag had cleared before this frame")
    end
  end)

  -- Remove the corresponding read before unblocking to reopen on the old true after the timer is gone.
  for _, blocker in ipairs({
    { "combat", enterCombat, leaveCombat },
    { "an instance", function(c) loadingScreen(c, true, FIRSTS[1]) end,
      function(c) loadingScreen(c, false, FIRSTS[1]) end },
  }) do
    T.it("checks again when leaving " .. blocker[1] .. " if the deadline passed in lockdown", function()
      local c = client()
      blocker[2](c)
      setFlag(c, true)
      setFlag(c, SECRET)
      c.ctl.advance(301)
      T.eq(c.ns.Away.IsAway(), true, "a secret keeps the last plain answer for pausing")
      c.st.afk = false
      blocker[3](c)
      T.eq(c.ns.Away.IsAway(), false, "no further timer or flag event")
      T.deepEq(c.ctl.sounds, {}, "never opened, even briefly")
    end)
  end
end)

T.describe("Keep watch: instances", function()
  for _, first in ipairs(FIRSTS) do
    T.it("the view closes as the player goes into one, and opens again as he leaves it still AFK (" .. first .. ")", function()
      for _, wasOpen in ipairs({ false, true }) do
        local case = wasOpen and "over an open window" or "over a hidden window"
        local c = client()
        local before = wasOpen and openWindow(c) or placement(c.frame)
        goAfk(c)
        c.ctl.sounds = {}
        loadingScreen(c, true, first)
        T.eq(c.win:IsWatching(), false, case .. ", in the instance")
        T.deepEq(placement(c.frame), before, case .. ", in the instance")
        T.deepEq(c.ctl.sounds, { CLOSE }, case .. ", in the instance")
        c.ctl.sounds = {}
        loadingScreen(c, false, first)
        T.eq(c.win:IsWatching(), true, case .. ", out of it")
        T.eq(c.ns.Away.IsAway(), true)
        T.eq(#c.ctl.errors, 0)
      end
    end)
  end
end)

-- The client runs a button's OnClick script when it is clicked.
local function click(button) button:GetScript("OnClick")(button, "LeftButton", false) end

-- Dropping the corresponding Presence("click") lets the original deadline open the view.
T.describe("Keep watch: tank clicks renew the presence window", function()
  local function down(frame)
    local handler = frame:GetScript("OnMouseDown")
    if handler then handler(frame, "LeftButton") end
  end
  for _, way in ipairs({
    { "the tank", function(c) down(c.frame) end },
    { "the title band", function(c) down(c.win.titleBand) end },
    { "the ordinary close button", function(c) click(c.frame.CloseButton) end },
    { "the resize grip", function(c) down(c.win.grip) end },
  }) do
    T.it(way[1] .. " counts as presence", function()
      local c = client()
      openWindow(c)
      setFlag(c, true)
      c.ctl.advance(299)
      way[2](c)
      c.ctl.advance(299)
      T.eq(c.win:IsWatching(), false, "still present 299 seconds after the click")
      c.ctl.advance(1)
      T.eq(c.win:IsWatching(), true, "the click postponed the opening by 299 seconds")
    end)
  end
end)

-- The player's own closes that leave him AFK. Escape hides every shown window in UISpecialFrames (UIParentPanelManager.lua:
-- 1106-1116, 1190). Unconditional click presence in the lantern would end the spell here.
local SHUTS = {
  { "Escape", function(c) closeSpecialWindows(c.env) end },
  { "the close button", function(c) click(c.frame.CloseButton) end },
  { "/aquarium watch", function(c) c.ctl.slash("watch") end },
  { "the lantern", function(c) click(c.win.lantern) end },
}

T.describe("Keep watch: a view the player closes stays shut until the AFK spell ends", function()
  -- Deciding presence before WatchClosed refreshes an overdue flag can reopen the view
  -- five minutes after a player close, or lose a real click if the flag has cleared.
  for _, way in ipairs({ SHUTS[2], SHUTS[4] }) do
    for _, current in ipairs({ true, false }) do
      T.it(way[1] .. " counts an overdue click using the fresh flag " .. tostring(current), function()
        local c = client()
        c.ctl.slash("watch")
        if not current then setFlag(c, true) end
        setFlag(c, SECRET)
        c.st.afk = current
        c.ctl.clock = 1301
        way[2](c)
        T.eq(c.win:IsWatching(), false)
        T.eq(c.ns.Away.IsAway(), current)
        if not current then setFlag(c, true) end
        c.ctl.advance(299)
        T.eq(c.win:IsWatching(), false)
        c.ctl.advance(1)
        T.eq(c.win:IsWatching(), not current)
      end)
    end
  end

  for _, way in ipairs(SHUTS) do
    T.it(way[1] .. ": neither combat's end nor an instance left opens it again, and a new AFK spell does", function()
      local c = client()
      goAfk(c)
      way[2](c)
      T.eq(c.win:IsWatching(), false, "closed")
      T.eq(c.ns.Away.IsAway(), true, "still AFK")
      enterCombat(c)
      leaveCombat(c)
      T.eq(c.win:IsWatching(), false, "after combat")
      loadingScreen(c, true, FIRSTS[1])
      loadingScreen(c, false, FIRSTS[1])
      c.ctl.advance(3600)
      T.eq(c.win:IsWatching(), false, "after an instance, and an hour later")
      setFlag(c, false) -- he comes back, and goes AFK again
      setFlag(c, true)
      T.eq(c.win:IsWatching(), true, "a new spell")
      T.eq(#c.ctl.errors, 0)
    end)
  end
end)

T.describe("Keep watch: nothing opens at login or after /reload", function()
  for _, reload in ipairs({ false, true }) do
    T.it("a flag already on " .. (reload and "after a /reload" or "at login") .. " opens nothing until a new AFK spell", function()
      local c = client({ afk = true })
      -- PLAYER_ENTERING_WORLD(isInitialLogin, isReloadingUi): ForeverAPI docs/systems/SystemInfo.md:112-117.
      c.ctl.fire("PLAYER_ENTERING_WORLD", not reload, reload)
      c.ctl.advance(300)
      T.eq(c.ns.Away.IsAway(), true, "away, so the tank pauses")
      T.eq(c.win:IsWatching(), false)
      enterCombat(c)
      leaveCombat(c)
      loadingScreen(c, true, FIRSTS[1])
      loadingScreen(c, false, FIRSTS[1])
      c.ctl.advance(3600)
      T.eq(c.win:IsWatching(), false, "nor after combat or an instance")
      T.eq(c.frame:IsShown(), false)
      T.deepEq(c.ctl.sounds, {})
      setFlag(c, false)
      setFlag(c, true)
      T.eq(c.win:IsWatching(), true, "a live spell opens it")
      T.eq(#c.ctl.errors, 0)
    end)
  end
end)

-- One frame of the window's own OnUpdate (the client runs it every frame while the window is shown).
local function frameUpdate(c) c.frame:GetScript("OnUpdate")(c.frame, 1 / 30) end

T.describe("Keep watch: what never opens the view", function()
  T.it("under Pause the tank going AFK opens nothing, and an open window says it is paused", function()
    local c = client({ choice = "pause" })
    local open = openWindow(c)
    c.ctl.sounds = {}
    goAfk(c)
    enterCombat(c)
    leaveCombat(c)
    loadingScreen(c, true, FIRSTS[1])
    loadingScreen(c, false, FIRSTS[1])
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.ctl.sounds, { CLOSE }, "only the client's own close of the window, at the loading screen")
    c.ctl.slash("")
    T.deepEq(placement(c.frame), open)
    frameUpdate(c)
    T.eq(c.win.pausedText:IsShown(), true, "Paused while away")
    T.eq(#c.ctl.errors, 0)
  end)

  local guesses = {
    { "a client without UnitIsAFK", function() return client({ noFlag = true }) end },
    { "a client whose every flag read is secret", function()
      local c = client({ afk = SECRET })
      c.ctl.advance(10)
      setFlag(c, SECRET)
      return c
    end },
    -- The P33 gate (docs/design/owner-forks.md#decided-round3-defaults-2026-12-07: no Keep watch at all if P33 fails).
    { "a build whose P33 gate is shut (Sim/Away's FLAG_TRUSTED false), though the flag reads on", function()
      local c = client({ loaded = function(ns) ns.AwaySim.FLAG_TRUSTED = false end })
      setFlag(c, true)
      return c
    end },
  }
  for _, guess in ipairs(guesses) do
    T.it(guess[1] .. ": 900 s with no presence only pauses the tank; a hand still opens the view", function()
      local c = guess[2]()
      c.ctl.slash("")
      c.ctl.advance(900)
      T.eq(c.ns.Away.IsAway(), true, "away by the 900 s guess")
      T.eq(c.win:IsWatching(), false, "a guess must not cover the screen")
      enterCombat(c)
      leaveCombat(c)
      loadingScreen(c, true, FIRSTS[1])
      loadingScreen(c, false, FIRSTS[1])
      c.ctl.advance(3600)
      T.eq(c.win:IsWatching(), false, "nor after combat or an instance")
      c.ctl.slash("")
      frameUpdate(c)
      T.eq(c.win.pausedText:IsShown(), true, "Paused while away")
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), true, "by hand it opens")
      T.eq(#c.ctl.errors, 0)
    end)
  end
end)

T.describe("The Watch view opened by hand closes on row 36's closers too (ui-style.md row 36)", function()
  local closers = {
    RETURNS[1], RETURNS[2], RETURNS[3],
    { "the flag clearing", function(c) setFlag(c, true); setFlag(c, false) end },
    { "combat", enterCombat },
    { "an instance", function(c) loadingScreen(c, true, FIRSTS[2]) end },
  }
  for _, choice in ipairs({ "pause", "watch" }) do
    for _, way in ipairs(closers) do
      T.it(("under %s, %s closes it, and the window returns where it was"):format(choice, way[1]), function()
        for _, hand in ipairs({ "/aquarium watch", "the lantern" }) do
          local c = client({ choice = choice })
          local before = openWindow(c)
          if hand == "the lantern" then click(c.win.lantern) else c.ctl.slash("watch") end
          T.eq(c.win:IsWatching(), true, hand)
          c.ctl.sounds = {}
          way[2](c)
          T.eq(c.win:IsWatching(), false, hand)
          T.deepEq(placement(c.frame), before, hand)
          T.deepEq(c.ctl.sounds, { CLOSE }, hand)
          T.eq(c.ns.Away.IsIdle(), false, hand)
          T.eq(#c.ctl.errors, 0)
        end
      end)
    end
  end

  T.it("the end of combat does not open it again: the player is not AFK", function()
    local c = client()
    c.ctl.slash("watch")
    enterCombat(c)
    leaveCombat(c)
    T.eq(c.win:IsWatching(), false)
  end)
end)

T.describe("Keep watch: when the view cannot open at once", function()
  -- The window asks the client itself before it opens (InCombatLockdown, IsInInstance). Should the client's answer differ
  -- from the events Sim/Away follows, the open is refused, and Sim/Away must not go on as if the view were up.
  T.it("a refused open prints nothing and leaves nothing behind: the next AFK spell opens it", function()
    local c = client()
    c.st.combat = true -- InCombatLockdown's answer, with no PLAYER_REGEN_DISABLED heard
    local printed = #c.ctl.printed
    goAfk(c)
    T.eq(c.win:IsWatching(), false, "refused")
    T.eq(#c.ctl.printed, printed, "the player did not ask, so no line says why")
    c.st.combat = false
    c.ns.Away.Presence("click") -- a tank click ends the spell and would leave an open view open
    T.eq(c.ns.Away.IsIdle(), false, "no view is up")
    c.ctl.advance(300)
    T.eq(c.win:IsWatching(), true)
  end)

  -- Without retaining the observed combat blocker, no transition is left for REGEN_ENABLED.
  for _, current in ipairs({ true, false }) do
    T.it("a combat refusal without the start event rechecks at combat end, flag " .. tostring(current), function()
      local c = client()
      c.st.combat = true
      goAfk(c)
      T.eq(c.win:IsWatching(), false)
      c.st.afk = current
      leaveCombat(c)
      T.eq(c.win:IsWatching(), current)
      T.deepEq(c.ctl.sounds, current and { OPEN } or {})
    end)
  end

  -- A refusal belongs to this AFK spell only.
  T.it("an old combat refusal cannot revive the view in a later spell", function()
    local c = client()
    c.st.combat = true
    goAfk(c)
    c.st.combat = false
    setFlag(c, false)
    T.eq(c.ns.Away.machine.retryCombat, false, "a spell change alone clears the refusal")
    c.ns.Away.SetChoice("pause")
    setFlag(c, true)
    c.ns.Away.SetChoice("watch")
    leaveCombat(c)
    T.eq(c.win:IsWatching(), false)
  end)

  T.it("a refused open is not the player's close: the end of combat opens it in the same AFK spell", function()
    local c = client()
    c.st.combat = true
    goAfk(c)
    T.eq(c.win:IsWatching(), false, "refused")
    enterCombat(c)
    leaveCombat(c)
    T.eq(c.win:IsWatching(), true)
  end)

  T.it("an open refused as a loading screen ends is not tried again at the next one", function()
    local c = client()
    goAfk(c)
    loadingScreen(c, true, FIRSTS[1])
    c.st.combat = true
    loadingScreen(c, false, FIRSTS[1]) -- out of the instance, still AFK
    T.eq(c.win:IsWatching(), false, "refused")
    c.st.combat = false
    loadingScreen(c, false, FIRSTS[1])
    T.eq(c.win:IsWatching(), false, "a loading screen alone opens nothing")
  end)

  -- A sampled close can itself wait for world entry. Remember the retry before
  -- waiting, even if the client hides the window before the deferred close runs.
  for _, swept in ipairs({ false, true }) do
    T.it("combat can end before the sampled close completes, client sweep " .. tostring(swept), function()
      local c = client()
      goAfk(c)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      c.st.combat = true
      setFlag(c, true)
      if swept then closeSpecialWindows(c.env) end
      leaveCombat(c)
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), true)
    end)
  end

  -- A lockdown sample must leave a pending open to the window's blocker check.
  -- Otherwise there is no refusal to retry when combat ends.
  T.it("retries a queued open after lockdown sampled at world entry", function()
    local c = client()
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    goAfk(c)
    c.st.combat = true
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
    leaveCombat(c)
    T.eq(c.win:IsWatching(), true)
  end)

  -- During loading the window, not the stale deadline sample, decides when
  -- a queued open is safe. There may be no combat event between those reads.
  for _, locked in ipairs({ false, true }) do
    T.it("rechecks a positive lockdown at a loading-screen deadline, still locked " .. tostring(locked), function()
      local c = client()
      setFlag(c, true)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      c.st.combat = true
      c.ctl.advance(300)
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      c.st.combat = locked
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), not locked)
      if locked then
        leaveCombat(c)
        T.eq(c.win:IsWatching(), true)
      end
    end)
  end

  -- Until the first plain destination, login gives no permission to open.
  T.it("refuses an unreadable login destination before the first world entry", function()
    local c = client({ instance = SECRET })
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
    c.st.instance = false
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
  end)

  -- A later retry can hide an early cancellation. If the plain check at
  -- the next frame is already clear, no combat-end event is needed.
  T.it("uses the fresh lockdown check when a queued open reaches the next frame", function()
    local c = client()
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    goAfk(c)
    c.st.combat = true
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    c.st.combat = false
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), true)
  end)

  T.it("away beginning during a loading screen opens it once the loading screen has ended", function()
    for _, first in ipairs(FIRSTS) do
      local c = client()
      setFlag(c, true)
      c.ctl.advance(299)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      c.ctl.advance(2)
      T.eq(c.ns.Away.IsAway(), true, first)
      T.eq(c.win:IsWatching(), false, "not under the loading screen: " .. first)
      if first == FIRSTS[1] then closeSpecialWindows(c.env) end
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      if first == FIRSTS[2] then closeSpecialWindows(c.env) end
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), true, first)
      T.deepEq(c.ctl.sounds, { OPEN }, first)
    end
  end)

  -- Recording a plain lockdown without remembering it loses the blocker before the combat event.
  T.it("a combat observation during a flag read survives a secret manual check", function()
    local c = client()
    c.st.combat = true
    setFlag(c, true)
    c.st.combat = SECRET
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
    c.ctl.fire("PLAYER_REGEN_ENABLED")
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
  end)

  -- A reload in combat can miss the start event. An absent or secret login
  -- reading gives no clearance, even when the instance check says outdoors.
  for _, missing in ipairs({ false, true }) do
    for _, release in ipairs({ "plain", "event" }) do
      local label = (missing and "missing" or "secret") .. " until " .. release
      local function uncertain()
        return client({ combat = SECRET, noCombat = missing })
      end
      local function cleared(c)
        if release == "event" then
          c.ctl.fire("PLAYER_REGEN_ENABLED")
        else
          c.ctl.api("InCombatLockdown", function() return false end)
          setFlag(c, c.st.afk)
        end
      end

      T.it("requires combat clearance before a manual open, " .. label, function()
        local c = uncertain()
        c.ctl.slash("watch")
        T.eq(c.win:IsWatching(), false)
        T.truthy(c.ctl.printed[#c.ctl.printed]:find("combat"))
        cleared(c)
        c.ctl.slash("watch")
        T.eq(c.win:IsWatching(), true)
      end)

      T.it("waits for combat clearance before automatic Watch, " .. label, function()
        local c = uncertain()
        goAfk(c)
        T.eq(c.win:IsWatching(), false)
        T.deepEq(c.ctl.sounds, {})
        cleared(c)
        T.eq(c.win:IsWatching(), true)
      end)
    end
  end

  -- A clearance is not a new AFK spell and cannot undo a player's return.
  for _, notified in ipairs({ false, true }) do
    T.it("combat clearance respects a fresh AFK clear, flag event " .. tostring(notified), function()
      local c = client({ noCombat = true })
      goAfk(c)
      if notified then setFlag(c, false) else c.st.afk = false end
      c.ctl.fire("PLAYER_REGEN_ENABLED")
      T.deepEq(c.ctl.sounds, {})
    end)
  end

  -- Relying on fresh API answers alone forgets a known blocker on a missing or secret read.
  T.it("a manual open respects combat even without InCombatLockdown", function()
    local c = client()
    c.env.InCombatLockdown = nil
    enterCombat(c)
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
    T.truthy(c.ctl.printed[#c.ctl.printed]:find("combat"))
    leaveCombat(c)
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
  end)

  -- PLAYER_REGEN_DISABLED can precede the API change. Dropping the event check opens in that gap.
  T.it("combat entry blocks a manual request before lockdown starts", function()
    local c = client()
    c.ctl.fire("PLAYER_REGEN_DISABLED")
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
  end)

  -- An unreadable flag still needs a plain confirmation, even if the
  -- deadline's combat sample was positive and no combat events followed.
  T.it("a clear lockdown sample lets a later plain AFK confirmation open Watch", function()
    local c = client()
    setFlag(c, true)
    c.st.afk, c.st.combat = SECRET, true
    c.ctl.advance(300)
    T.eq(c.win:IsWatching(), false)
    c.st.combat = false
    setFlag(c, true)
    T.eq(c.win:IsWatching(), true)
  end)

  -- If a manual view occupied the screen at the deadline, the sampled
  -- close must preserve the same confirmation as a blocked initial open.
  for _, source in ipairs({ "flag", "world" }) do
    T.it("a secret deadline under a manual view waits for a plain " .. source .. " confirmation", function()
      local c = client()
      c.ctl.slash("watch")
      setFlag(c, true)
      setFlag(c, SECRET)
      c.st.combat = true
      c.ctl.advance(300)
      T.eq(c.win:IsWatching(), false)
      c.st.combat, c.st.afk = false, true
      if source == "flag" then setFlag(c, true) else loadingScreen(c, false, FIRSTS[1]) end
      T.eq(c.win:IsWatching(), true)
    end)
  end

  for _, first in ipairs(FIRSTS) do
    -- Checking only known instances misses an entry that first becomes
    -- readable at a flag event, so there is no recorded instance to leave.
    T.it("remembers an instance first confirmed by a player flag, " .. first, function()
      local c = client()
      goAfk(c)
      loadingScreen(c, SECRET, first)
      c.st.instance = true
      setFlag(c, true)
      T.eq(c.win:IsWatching(), false)
      loadingScreen(c, false, first)
      T.eq(c.win:IsWatching(), true)
    end)

    -- Tying the combat retry to the visible window loses it when Blizzard
    -- closes the view just before the addon's world-entry sample.
    T.it("remembers combat sampled at an outdoor crossing, " .. first, function()
      local c = client()
      goAfk(c)
      c.st.combat = true
      loadingScreen(c, false, first)
      T.eq(c.win:IsWatching(), false)
      leaveCombat(c)
      T.eq(c.win:IsWatching(), true)
    end)
  end

  -- An unknown destination can close the view, but cannot invent an instance
  -- exit later, even if a manual attempt was refused while still unknown.
  for _, first in ipairs(FIRSTS) do
    for _, manual in ipairs({ false, true }) do
      T.it("an unreadable outdoor crossing stays closed, " .. first .. ", manual " .. tostring(manual), function()
        local c = client()
        goAfk(c)
        loadingScreen(c, SECRET, first)
        if manual then c.ctl.slash("watch") end
        T.eq(c.win:IsWatching(), false)
        c.st.instance = false
        setFlag(c, true)
        T.eq(c.win:IsWatching(), false)
      end)
    end
  end

  -- The loading screen may leave the window up. Require a close before
  -- confirming whether the destination is an instance.
  T.it("an unreadable crossing also dismisses a Watch the client left up", function()
    local c = client()
    goAfk(c)
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.st.instance = SECRET
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
    c.st.instance = false
    setFlag(c, true)
    T.eq(c.win:IsWatching(), false)
  end)

  -- The previous world's outdoor answer must not cross an unreadable loading screen.
  -- A fresh plain result at the deferred open or a later flag event can resolve it.
  for _, destination in ipairs({ "inside", "outside", "outside on next frame" }) do
    T.it("requires a plain destination after leaving outdoors, " .. destination, function()
      local c = client()
      setFlag(c, true)
      c.ctl.advance(299)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      c.st.instance = SECRET
      c.ctl.advance(2)
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      if destination == "outside on next frame" then c.st.instance = false end
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), destination == "outside on next frame")
      c.st.instance = destination == "inside"
      setFlag(c, true)
      T.eq(c.win:IsWatching(), destination ~= "inside")
    end)
  end

  -- Login provides a sample, not a combat-start event. No matching event is guaranteed.
  for _, manual in ipairs({ true, false }) do
    T.it("a plain clear after login lockdown restores Watch, manual = " .. tostring(manual), function()
      local c = client({ combat = true })
      c.st.combat = false
      if manual then c.ctl.slash("watch") else goAfk(c) end
      T.eq(c.win:IsWatching(), true)
    end)
  end

  T.it("a secret instance read cannot release a known instance blocker", function()
    local c = client()
    loadingScreen(c, true, FIRSTS[1])
    c.st.instance = SECRET
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
    T.truthy(c.ctl.printed[#c.ctl.printed]:find("instance"))
    loadingScreen(c, SECRET, FIRSTS[1])
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
    loadingScreen(c, false, FIRSTS[1])
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
  end)

  -- A missed exit must release the blocker after the flag refresh, or the old spell can flash open.
  for _, stillAfk in ipairs({ true, false }) do
    T.it("a player flag event confirms a pending instance exit, AFK = " .. tostring(stillAfk), function()
      local c = client()
      loadingScreen(c, true, FIRSTS[1])
      goAfk(c)
      loadingScreen(c, SECRET, FIRSTS[1])
      c.st.instance = false
      setFlag(c, stillAfk)
      T.eq(c.win:IsWatching(), stillAfk)
      T.deepEq(c.ctl.sounds, stillAfk and { OPEN } or {})
    end)
  end

  -- Refreshing only before a new spell leaves the old blocker set on combat end.
  T.it("combat end rechecks an unreadable instance exit in the same AFK spell", function()
    local c = client()
    loadingScreen(c, true, FIRSTS[1])
    goAfk(c)
    enterCombat(c)
    loadingScreen(c, SECRET, FIRSTS[1])
    c.st.instance = false
    leaveCombat(c)
    T.eq(c.win:IsWatching(), true)
  end)

  -- A stale simulated blocker after an unreadable exit could suppress every later AFK opening.
  for _, manual in ipairs({ true, false }) do
    T.it("a plain instance exit releases the next AFK opening, manual check = " .. tostring(manual), function()
      local c = client()
      loadingScreen(c, true, FIRSTS[1])
      loadingScreen(c, SECRET, FIRSTS[1])
      c.st.instance = false
      if manual then
        c.ctl.slash("watch")
        T.eq(c.win:IsWatching(), true)
        c.ctl.slash("watch")
        c.st.instance = SECRET -- the confirmed exit must survive a second unreadable answer
      end
      goAfk(c)
      T.eq(c.win:IsWatching(), true)
    end)
  end

  -- Discarding the last plain answer lets a second manual request through during lockdown.
  for _, key in ipairs({ "instance", "combat" }) do
    T.it("a missing read preserves a manual refusal for " .. key .. " until a plain clear", function()
      local c = client()
      loadingScreen(c, false, FIRSTS[1])
      c.st[key] = true
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), false)
      c.st[key] = SECRET
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), false)
      c.st[key] = false
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), true)
    end)
  end

  -- Skipping confirmation of a visible view leaves the machine thinking it is still opening.
  for _, before in ipairs({ true, false }) do
    T.it("Pause leaves a visible Watch alone across a deferred reopen, before next frame = " .. tostring(before), function()
      local c = client()
      goAfk(c)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      enterCombat(c)
      leaveCombat(c)
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      if not before then c.ctl.advance(0) end
      c.ns.Away.SetChoice("pause")
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), true)
      T.deepEq(c.ctl.sounds, { OPEN })
    end)
  end

  T.it("a manual open after a client sweep survives a flag reset then Pause", function()
    local c = client()
    goAfk(c)
    loadingScreen(c, true, FIRSTS[1])
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.st.instance = false
    closeSpecialWindows(c.env)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    c.ctl.slash("watch")
    setFlag(c, false)
    setFlag(c, true)
    c.ns.Away.SetChoice("pause")
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), true)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE, OPEN })
  end)

  -- A fresh automatic request may supersede a deferred close only if the
  -- still-visible view could open now. Keep the actual close and the retry.
  for _, blocker in ipairs({ "combat", "instance", "combat at confirmation" }) do
    T.it("rechecks " .. blocker .. " before canceling a deferred close", function()
      local c = client()
      goAfk(c)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      closeSpecialWindows(c.env)
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      c.ctl.slash("watch")
      setFlag(c, false)
      if blocker == "combat at confirmation" then
        local calls = 0
        c.ctl.api("InCombatLockdown", function()
          calls = calls + 1
          return calls > 1
        end)
      else
        c.st[blocker] = true
      end
      setFlag(c, true)
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), false)
      if blocker == "instance" then
        loadingScreen(c, false, FIRSTS[1])
      else
        c.ctl.api("InCombatLockdown", function() return false end)
        leaveCombat(c)
      end
      T.eq(c.win:IsWatching(), true, "still AFK after the blocker clears")
    end)
  end

  -- A close request clears the machine's view state before the loading screen
  -- allows the window to close. Idle follows what the window actually reports.
  T.it("stays idle until a deferred close takes the manual view down", function()
    local c = client()
    c.ctl.slash("watch")
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.ctl.fire("PLAYER_STARTED_MOVING")
    T.eq(c.win:IsWatching(), true)
    T.eq(c.ns.Away.IsIdle(), true)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    c.ctl.advance(0)
    T.eq(c.ns.Away.IsIdle(), false)
  end)

  -- A loading screen's last frame: what Sim/Away said during it still waits for the next one.
  local function endsWith(c, instance)
    c.st.instance = instance
    closeSpecialWindows(c.env)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
  end

  -- The world-entry sample goes stale before the deferred open. Reusing
  -- that sample can cover an active player or open on a secret flag.
  for _, current in ipairs({ false, SECRET, true }) do
    local label = current == SECRET and "secret" or tostring(current)
    T.it("rechecks AFK on the first frame outside the instance, flag " .. label, function()
      local c = client({ instance = true })
      goAfk(c)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      endsWith(c, false)
      c.st.afk = current -- no intervening PLAYER_FLAGS_CHANGED
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), current == true)
      T.eq(c.ns.Away.IsAway(), current ~= false)
      T.deepEq(c.ctl.sounds, current == true and { OPEN } or {})
      if current == SECRET then
        c.st.afk = true
        c.ctl.advance(600)
        T.eq(c.win:IsWatching(), false, "no polling")
        setFlag(c, true)
        T.eq(c.win:IsWatching(), true, "plain confirmation")
      end
    end)
  end

  -- Discarding the close action lets an old request through even after a round trip to Pause.
  T.it("switching back to Keep watch cannot revive a canceled opening", function()
    local c = client()
    setFlag(c, true)
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.ctl.advance(300)
    endsWith(c, false)
    c.ns.Away.SetChoice("pause")
    c.ns.Away.SetChoice("watch")
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
  end)

  -- A stale awaitingFlag could revive a canceled request on the next flag event.
  T.it("Pause cancels an automatic open waiting for a plain read", function()
    local c = client()
    setFlag(c, true)
    setFlag(c, SECRET)
    c.ctl.advance(300)
    c.ns.Away.SetChoice("pause")
    c.ns.Away.SetChoice("watch")
    setFlag(c, true)
    T.eq(c.win:IsWatching(), false)
  end)

  -- Closing viewOpen instead of only opening would dismiss a visible Watch.
  T.it("switching to Pause leaves a visible Watch alone", function()
    local c = client()
    goAfk(c)
    c.ns.Away.SetChoice("pause")
    T.eq(c.win:IsWatching(), true)
    T.deepEq(c.ctl.sounds, { OPEN })
  end)

  -- Without canceling a pending open, Pause lets the request through.
  T.it("does not display a pending automatic open after the player switches to Pause", function()
    local c = client()
    setFlag(c, true)
    c.ctl.advance(299)
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.ctl.advance(2)
    endsWith(c, false)
    c.ns.Away.SetChoice("pause")
    -- Merely emitting close leaves these set until a click cleans up the pending request.
    T.eq(c.ns.Away.machine.opening, false)
    T.eq(c.ns.Away.machine.viewOpen, false)
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.ctl.sounds, {})
    -- A canceled open must release the machine's view state too.
    c.ns.Away.Presence("click")
    T.eq(c.ns.Away.IsIdle(), false)
  end)

  -- Omitting self.opening from Presence leaves the machine idle and opens over
  -- the player. Treating the cancellation as suppression loses the next spell.
  T.it("a click between world entry and the deferred open cancels the request", function()
    local c = client()
    goAfk(c)
    loadingScreen(c, true, FIRSTS[1])
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    endsWith(c, false)
    openWindow(c)
    c.frame:GetScript("OnMouseDown")(c.frame, "LeftButton")
    T.eq(c.ns.Away.IsIdle(), false, "a pending open is not a visible view")
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
    T.eq(c.ns.Away.IsIdle(), false)
    c.ctl.advance(300)
    T.eq(c.win:IsWatching(), true)
  end)

  -- The client closes every window as a loading screen ends. Should it ever leave the view up, the view is simply still open.
  T.it("a view still up when Sim/Away says open stays up, and movement still closes it", function()
    local c = client()
    goAfk(c)
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    enterCombat(c)
    leaveCombat(c)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), true)
    c.ctl.fire("PLAYER_STARTED_MOVING")
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)

  T.it("a view the player opens as a loading screen ends is not closed by what came before it", function()
    local c = client()
    goAfk(c)
    loadingScreen(c, true, FIRSTS[1])
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    endsWith(c, false) -- out of the instance, still AFK: the view is to open on the next frame
    c.ctl.fire("PLAYER_STARTED_MOVING") -- he is back, so it is to stay shut
    c.ctl.slash("watch") -- but he opens it himself
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), true)
    T.eq(c.ns.Away.IsIdle(), true, "and ns.Away knows it is up")
  end)

  T.it("a view the player closes as a loading screen ends is not opened by what came before it", function()
    local c = client()
    goAfk(c)
    loadingScreen(c, true, FIRSTS[1])
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    endsWith(c, false) -- out of the instance, still AFK: the view is to open on the next frame
    c.ctl.slash("watch") -- he opens it himself, and closes it again
    c.ctl.slash("watch")
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
    T.eq(c.ns.Away.IsAway(), true)
  end)

  T.it("nor is a view he closes while the loading screen is still up", function()
    local c = client()
    goAfk(c)
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    enterCombat(c)
    leaveCombat(c) -- still AFK: the view is to be open, as it still is
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
    endsWith(c, false)
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
  end)

  -- Codex pass 1 of this slice (major, reproduced red first). An event can find the AFK spell begun before the timer that
  -- begins it has run, above all at a loading screen: [I] no frame runs while the client loads. When that event was the view's
  -- own close, the close itself asked for an open, which nothing after it could take back.
  local behind = {
    { "the client closes it, and the player moves", function(c)
      endsWith(c, false)
      c.ctl.fire("PLAYER_STARTED_MOVING")
    end },
    { "the player closes it himself", function(c)
      c.ctl.slash("watch")
      endsWith(c, false)
    end },
  }
  for _, way in ipairs(behind) do
    T.it("a view that closes as the AFK spell begins is not opened behind the player's back: " .. way[1], function()
      local c = client()
      setFlag(c, true)
      c.ctl.advance(299)
      c.ctl.slash("watch") -- he opens it by hand, a second before the spell
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      enterCombat(c)
      leaveCombat(c)
      c.ctl.clock = 1301 -- the loading screen ends late: the timer due at 1300 has not run
      way[2](c)
      c.ctl.advance(0)
      T.eq(c.win:IsWatching(), false)
      T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
      T.eq(#c.ctl.errors, 0)
    end)
  end
end)

-- The evidence records of one kind in AzerothAquariumDB.capture.afk, oldest first.
local function records(c, e)
  local out = {}
  for _, r in ipairs(c.env.AzerothAquariumDB.capture.afk) do if r.e == e then out[#out + 1] = r end end
  return out
end

T.describe("P35's evidence: a record of each open and close of the view (asap-plan.md section 2.6)", function()
  T.it("says how, the view's strata, its size and UIParent's, the keyboard flag, and whether a popup is up", function()
    local c = client()
    openWindow(c) -- 700 x 450 at LOW: the records describe the view, not the window under it
    goAfk(c)
    T.deepEq(records(c, "watch"), { { e = "watch", t = 1300, ts = 1795000000, open = true, how = "afk", strata = "HIGH",
      w = 1365, h = 768, uiw = 1365, uih = 768, kb = false, popup = false } })
    -- A popup comes up, another addon gives the window the keyboard, and the UI scale changes: the close says so.
    c.st.popup = "PARTY_INVITE"
    c.frame:EnableKeyboard(true)
    c.env.UIParent:SetSize(1707, 960)
    -- Model a size mismatch. Recording UIParent's size twice must not hide a P35 failure.
    c.frame:ClearAllPoints()
    c.frame:SetSize(1200, 800)
    c.ctl.advance(12.3456)
    c.ctl.fire("PLAYER_STARTED_MOVING")
    T.deepEq(records(c, "watch")[2], { e = "watch", t = 1312.346, ts = 1795000000, open = false, how = "move",
      strata = "HIGH", w = 1200, h = 800, uiw = 1707, uih = 960, kb = true, popup = true })
    T.eq(#records(c, "watch"), 2)
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("names what opened it and what closed it", function()
    local slash, lantern = function(c) c.ctl.slash("watch") end, function(c) click(c.win.lantern) end
    local cases = { -- opened by, its name in the record, closed by, its name
      { goAfk, "afk", RETURNS[1][2], "move" },
      { goAfk, "afk", RETURNS[2][2], "cast" },
      { goAfk, "afk", RETURNS[3][2], "catch" },
      { goAfk, "afk", RETURNS[4][2], "flag" },
      { goAfk, "afk", enterCombat, "combat" },
      { goAfk, "afk", SHUTS[1][2], "escape" },
      { goAfk, "afk", SHUTS[2][2], "close" },
      { goAfk, "afk", SHUTS[3][2], "slash" },
      { slash, "slash", lantern, "lantern" },
      { lantern, "lantern", function(c) c.ctl.slash("") end, "slash" },
      -- At a loading screen the client closes the view itself, so an instance's close is the client's, in either order.
      { goAfk, "afk", function(c) loadingScreen(c, true, FIRSTS[1]) end, "client" },
      { goAfk, "afk", function(c) loadingScreen(c, true, FIRSTS[2]) end, "client" },
    }
    for i, case in ipairs(cases) do
      local c = client()
      case[1](c)
      case[3](c)
      local got = {}
      for j, r in ipairs(records(c, "watch")) do got[j] = { r.open, r.how } end
      T.deepEq(got, { { true, case[2] }, { false, case[4] } }, ("case %d, %s to %s"):format(i, case[2], case[4]))
    end
  end)

  T.it("writes nothing into a newer version's save, nor while the capture is off, though the view works", function()
    local function newer()
      return { schema = 99, settings = { afk = "watch", sound = true }, capture = { enabled = true, afk = {} } }
    end
    local c = client({ db = newer() })
    T.truthy(c.ns.readOnly)
    goAfk(c)
    T.eq(c.win:IsWatching(), true)
    c.ctl.fire("PLAYER_CAMPING")
    c.ctl.advance(0)
    c.ctl.fire("PLAYER_STARTED_MOVING")
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.env.AzerothAquariumDB, newer())
    T.eq(#c.ctl.errors, 0)
    local off = client({ db = { capture = { enabled = false, afk = {} } } })
    goAfk(off)
    T.eq(off.win:IsWatching(), true)
    off.ctl.fire("PLAYER_CAMPING")
    off.ctl.advance(0)
    T.deepEq(off.env.AzerothAquariumDB.capture.afk, {})
    T.eq(#off.ctl.errors, 0)
  end)
end)

T.describe("P35's evidence: the logout countdown while the view is open (asap-plan.md section 2.6)", function()
  -- The client raises the countdown, StaticPopupDialogs["CAMP"], in its own PLAYER_CAMPING handler (UI/Blizzard_Game/Shared/
  -- EventImplementation.lua:160-162). Whether that runs before the addon's is not known here, so first says.
  for _, first in ipairs({ "the client hears PLAYER_CAMPING first", "the addon hears PLAYER_CAMPING first" }) do
    T.it("the camping record says the view is open and the countdown is up (" .. first .. ")", function()
      local c = client()
      goAfk(c)
      c.ctl.advance(60)
      if first:find("^the client") then c.st.popup = "CAMP" end
      c.ctl.fire("PLAYER_CAMPING")
      c.st.popup = "CAMP"
      c.ctl.advance(0)
      local camping = records(c, "camping")
      T.eq(#camping, 1, "P34's one record")
      T.eq(camping[1].watch, true)
      T.eq(camping[1].camp, true)
      T.eq(camping[1].away, true, "with P34's fields")
      T.eq(camping[1].spellAge, 60)
      T.eq(#c.ctl.errors, 0)
    end)
  end

  T.it("says so when no countdown comes up, whatever other popup is there", function()
    local c = client()
    c.ctl.slash("watch")
    c.st.popup = "PARTY_INVITE"
    c.ctl.fire("PLAYER_CAMPING")
    c.ctl.advance(0)
    local camping = records(c, "camping")
    T.eq(camping[1].watch, true, "opened by hand")
    T.eq(camping[1].camp, false)
  end)

  -- Codex pass 1 of this slice (minor, reproduced red first).
  T.it("writes nothing more once the capture is switched off, not even on the next frame", function()
    local c = client()
    goAfk(c)
    c.ctl.fire("PLAYER_CAMPING") -- the countdown is not up yet, so the next frame is to ask again
    c.ctl.slash("capture off")
    c.st.popup = "CAMP"
    c.ctl.advance(0)
    T.eq(records(c, "camping")[1].camp, false, "as it was recorded")
  end)

  T.it("says nothing of the view while it is not open", function()
    local c = client()
    goAfk(c)
    closeSpecialWindows(c.env) -- Escape
    c.st.popup = "CAMP"
    c.ctl.fire("PLAYER_CAMPING")
    c.ctl.advance(0)
    local camping = records(c, "camping")
    T.eq(#camping, 1)
    T.eq(camping[1].watch, nil)
    T.eq(camping[1].camp, nil)
  end)

  -- Codex pass 1 of this slice (minor, reproduced red first): Sim/Away has said open by then, but the window has not.
  T.it("nor while the view is still to open, on the frame after a loading screen", function()
    local c = client()
    goAfk(c)
    loadingScreen(c, true, FIRSTS[1])
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.st.instance = false
    closeSpecialWindows(c.env)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false) -- out of the instance, still AFK
    c.st.popup = "CAMP"
    c.ctl.fire("PLAYER_CAMPING")
    T.eq(c.win:IsWatching(), false, "not up yet")
    local camping = records(c, "camping")
    T.eq(camping[1].watch, nil)
    T.eq(camping[1].camp, nil)
  end)
end)

-- Remove the guard at any named entry to lose its capture. Drop error(err, 0) to swallow or rewrite the failure.
T.describe("Watch view: errors outside the event bus reach capture.errors and the client", function()
  -- Discarding the stash loses the original strata. Skipping WatchClosed leaves the machine idle.
  for _, shown in ipairs({ true, false }) do
    for _, method in ipairs({ "SetFrameStrata", "SetSize", "GetFrameStrata", "GetSize", "IsKeyboardEnabled" }) do
      T.it("restores the original layout after a failed " .. method .. " on close, shown " .. tostring(shown), function()
        local c = client()
        if shown then openWindow(c) end
        local before = placement(c.frame)
        c.ctl.slash("watch")
        local original = c.frame[method]
        c.frame[method] = function() error("restore failed", 0) end
        T.eq(T.raises(function() c.ctl.slash("watch") end), "restore failed")
        T.eq(c.win:IsWatching(), false)
        T.eq(c.ns.Away.IsIdle(), false)
        T.eq(#c.ns.db.capture.errors, 1)
        T.eq(c.win.grip:IsShown(), true, "restore normal controls even on failure")
        T.eq(c.frame:IsShown(), shown and method ~= "SetSize", "hide if the tank cannot be sized safely")
        c.frame[method] = original
        c.ctl.slash("watch")
        T.eq(c.win:IsWatching(), true)
        c.ctl.slash("watch")
        T.deepEq(placement(c.frame), before)
        T.eq(c.win.grip:IsShown(), true)
        T.eq(c.ns.Away.IsIdle(), false)
      end)
    end
  end

  -- Broken anchors can strand a full-screen mouse target even if cosmetic restoration succeeds.
  T.it("hides the full-screen frame if restoring the anchors fails", function()
    local c = client()
    local before = openWindow(c)
    c.ctl.slash("watch")
    local original = c.frame.ClearAllPoints
    c.frame.ClearAllPoints = function() error("anchors failed", 0) end
    enterCombat(c)
    T.eq(c.frame:IsShown(), false)
    T.eq(c.ns.Away.IsIdle(), false)
    c.frame.ClearAllPoints = original
    leaveCombat(c)
    c.ctl.slash("watch")
    c.ctl.slash("watch")
    T.deepEq(placement(c.frame), before)
  end)

  -- A cosmetic failure must not prevent restoring the geometry in combat.
  for component, method in pairs({ grip = "Show", water = "SetGradient", well = "SetPoint", subheader = "Show",
    buttonBar = "Show" }) do
    T.it("combat restores the tank despite a failed " .. component .. " update", function()
      local c = client()
      local function deep() -- how green the deep water is: darker under the Watch view
        for i = #c.win.water.__calls, 1, -1 do
          local call = c.win.water.__calls[i]
          if call[1] == "SetGradient" then return call[3].g end
        end
      end
      -- What the ordinary window has: the grip, the water by day, both bands, and the well's top below the subheader.
      local function parts()
        local top
        for _, p in ipairs(c.win.well.__points) do if p[1] == "TOPLEFT" then top = p[5] end end
        return { grip = c.win.grip:IsShown(), water = deep(), well = top, subheader = c.win.subheader:IsShown(),
          buttonBar = c.win.buttonBar:IsShown() }
      end
      local before, whole, day = openWindow(c), parts(), deep()
      c.ctl.slash("watch")
      T.truthy(deep() < day)
      local part = c.win[component]
      local original = part[method]
      part[method] = function() error("cosmetic failure", 0) end
      enterCombat(c)
      T.eq(#c.ns.db.capture.errors, 1)
      T.eq(c.win:IsWatching(), false)
      T.deepEq(placement(c.frame), before)
      for name, state in pairs(parts()) do
        T.eq(state == whole[name], name ~= component, "one failure costs the others nothing: " .. name)
      end
      T.truthy(#c.win.well.__points >= 2, "and the well always has its place")
      part[method] = original
      leaveCombat(c)
      c.ctl.slash("")
      c.ctl.slash("")
      T.deepEq(parts(), whole, "the next open mends it")
      c.ctl.slash("watch")
      c.ctl.slash("watch")
      T.deepEq(placement(c.frame), before)
    end)
  end

  -- A pending strata change must not roll back a later move or resize of the ordinary tank.
  T.it("preserves a new ordinary layout while a strata retry is pending", function()
    local c = client()
    openWindow(c)
    c.ctl.slash("watch")
    local original = c.frame.SetFrameStrata
    c.frame.SetFrameStrata = function() error("strata failed", 0) end
    T.eq(T.raises(function() c.ctl.slash("watch") end), "strata failed")
    c.frame.SetFrameStrata = original
    c.win.titleBand:GetScript("OnDragStart")(c.win.titleBand)
    c.frame:ClearAllPoints()
    c.frame:SetPoint("TOPLEFT", c.env.UIParent, "TOPLEFT", 250, -90)
    c.frame:SetSize(620, 410)
    c.win.titleBand:GetScript("OnDragStop")(c.win.titleBand)
    T.eq(c.ns.charDB.ui.tank.w, 620)
    local expected = placement(c.frame)
    expected.strata = "LOW"
    c.ctl.slash("watch")
    c.ctl.slash("watch")
    T.deepEq(placement(c.frame), expected)
  end)

  -- A cosmetic failure must not keep a geometry retry pending or block a normal open.
  T.it("the ordinary tank opens despite a persistent grip failure and recovers on the next show", function()
    local c = client()
    c.ctl.slash("watch")
    local original, bar = c.win.grip.Show, c.win.buttonBar.Show
    c.win.grip.Show = function() error("grip failed", 0) end
    c.win.buttonBar.Show = function() error("bar failed", 0) end
    T.eq(T.raises(function() c.ctl.slash("watch") end), "grip failed", "the first of two")
    c.ctl.slash("")
    T.eq(c.frame:IsShown(), true)
    c.ctl.slash("")
    c.win.grip.Show, c.win.buttonBar.Show = original, bar
    c.ctl.slash("")
    T.eq(c.win.grip:IsShown(), true)
  end)

  -- Reusing the original shown bit after an ordinary close resurrects the tank.
  T.it("honors a later ordinary close while layout recovery is pending", function()
    local c = client()
    openWindow(c)
    c.ctl.slash("watch")
    local original = c.frame.SetFrameStrata
    c.frame.SetFrameStrata = function() error("strata failed", 0) end
    T.eq(T.raises(function() c.ctl.slash("watch") end), "strata failed")
    c.frame.SetFrameStrata = original
    click(c.frame.CloseButton)
    T.eq(c.frame:IsShown(), false)
    c.ctl.slash("watch")
    c.ctl.slash("watch")
    T.eq(c.frame:IsShown(), false)
  end)

  -- A failed P35 read must not leave the hidden frame in Watch mode after Escape.
  T.it("a failed close measurement on Escape still releases the idle state", function()
    local c = client()
    local before = openWindow(c)
    c.ctl.slash("watch")
    c.ctl.sounds = {}
    local original = c.frame.GetFrameStrata
    c.frame.GetFrameStrata = function() error("measure failed", 0) end
    T.eq(T.raises(function() closeSpecialWindows(c.env) end), "measure failed")
    c.frame.GetFrameStrata = original
    T.eq(c.win:IsWatching(), false)
    T.eq(c.ns.Away.IsIdle(), false)
    T.deepEq(placement(c.frame), before)
    T.deepEq(c.ctl.sounds, { CLOSE })
    T.eq(#c.ns.db.capture.errors, 1)
  end)

  -- Hiding first could leave a full-screen target when Hide itself fails.
  T.it("a failed hide at combat start cannot prevent restoring the normal bounds", function()
    local c = client()
    local before = placement(c.frame)
    c.ctl.slash("watch")
    local original = c.frame.Hide
    c.frame.Hide = function() error("hide failed", 0) end
    enterCombat(c)
    T.eq(#c.ns.db.capture.errors, 1)
    T.eq(c.ns.Away.IsIdle(), false)
    T.eq(c.win:IsWatching(), false)
    local w, h = c.frame:GetSize()
    T.eq(w, before.w)
    T.eq(h, before.h)
    T.eq(c.frame:GetFrameStrata(), before.strata)
    c.frame.Hide = original
    leaveCombat(c)
    c.ctl.slash("watch")
    c.ctl.slash("watch")
    T.deepEq(placement(c.frame), before)
  end)

  -- A manual failure before taking the stash must cancel a previous deferred open.
  T.it("an early layout read failure cannot let a deferred open survive Pause", function()
    local c = client()
    setFlag(c, true)
    c.ctl.fire("PLAYER_LEAVING_WORLD")
    c.ctl.advance(300)
    c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    local original = c.frame.GetSize
    c.frame.GetSize = function() error("measure failed", 0) end
    T.eq(T.raises(function() c.ctl.slash("watch") end), "measure failed")
    c.frame.GetSize = original
    c.ns.Away.SetChoice("pause")
    c.ctl.advance(0)
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.ctl.sounds, {})
  end)

  -- A second failure while retrying must release an automatic open as well.
  T.it("a failed restore during automatic entry leaves no pending view", function()
    local c = client()
    c.ctl.slash("watch")
    local original = c.frame.SetFrameStrata
    c.frame.SetFrameStrata = function() error("strata failed", 0) end
    T.eq(T.raises(function() c.ctl.slash("watch") end), "strata failed")
    goAfk(c)
    T.eq(c.win:IsWatching(), false)
    T.eq(c.ns.Away.machine.viewOpen, false)
    T.eq(c.ns.Away.machine.opening, false)
    c.frame.SetFrameStrata = original
    setFlag(c, false)
    goAfk(c)
    T.eq(c.win:IsWatching(), true)
  end)

  -- An open that fails after taking over the anchors must not leave a phantom view either.
  T.it("a failed manual open keeps the original layout for the next successful toggle", function()
    local c = client()
    local before = openWindow(c)
    local original = c.frame.SetFrameStrata
    c.frame.SetFrameStrata = function() error("open failed", 0) end
    T.eq(T.raises(function() c.ctl.slash("watch") end), "open failed")
    T.eq(c.win:IsWatching(), false)
    T.eq(c.ns.Away.IsIdle(), false)
    c.frame.SetFrameStrata = original
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
    c.ctl.slash("watch")
    T.deepEq(placement(c.frame), before)
  end)

  -- A second guard around the automatic hide reports one failure twice, here and on the bus.
  T.it("leaves an automatic hide failure to the bus once", function()
    local c = client()
    goAfk(c)
    c.win.OnClosed = function() error("automatic hide", 0) end
    setFlag(c, false)
    local errors = c.ns.db.capture.errors
    T.eq(#errors, 1)
    T.eq(errors[1].where, "bus:AWAY_ACTION")
    T.eq(#c.ctl.errors, 1)
  end)

  -- Removing the nested-callback check counts one error under both the hide hook and the slash command.
  T.it("records a failure in the hide hook once when a slash close restores a hidden window", function()
    local c = client()
    c.ctl.slash("watch")
    c.win.OnClosed = function() error("late hide", 0) end
    T.eq(T.raises(function() c.ctl.slash("") end), "late hide")
    T.eq(#c.ns.db.capture.errors, 1, "one failing callback")
  end)

  for _, way in ipairs({
    { "/aquarium watch", "slash", false, function(c) c.ctl.slash("watch") end },
    { "/aquarium", "slash", true, function(c) c.ctl.slash("") end },
    { "the lantern", "Tank:lantern", false, function(c) click(c.win.lantern) end },
    { "the close button", "Tank:close", true, function(c) click(c.frame.CloseButton) end },
    { "Escape", "Tank:hide", true, function(c) closeSpecialWindows(c.env) end },
    { "a deferred open", "Tank:loading", false, function(c)
      c.ctl.fire("PLAYER_LEAVING_WORLD")
      goAfk(c)
      c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
      c.ctl.advance(0)
    end },
  }) do
    T.it(way[1] .. " reports a failed " .. (way[3] and "close" or "open") .. " once", function()
      local c = client()
      openWindow(c)
      if way[3] then c.ctl.slash("watch") end
      c.frame.SetFrameStrata = function() error("strata failed", 0) end
      local err = T.raises(function() way[4](c) end)
      T.eq(err, "strata failed")
      local errors = c.ns.db.capture.errors or {}
      T.eq(#errors, 1, "recorded once")
      local e = errors[1]
      T.deepEq({ e.where, e.msg, e.n }, { way[2], "strata failed", 1 })
    end)
  end
end)
