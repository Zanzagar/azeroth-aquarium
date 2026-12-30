-- One step of the sim a second, whether the tank's window is open or not, and every reason not to (docs/design/gdd.md:173, :323).
-- Implements docs/design/owner-forks.md#decided-round3-defaults-2026-12-07: K301's presence rule, which ns.Away keeps. Fishing under
-- /afk is presence, so the tank runs. Nothing here catches up on time that was not paid, and a Fishing rank never counts as a catch.
-- What holds is asked once a second, at the step. What begins and ends between two steps, a short fight say, is not seen.
-- Rest uses the same pause sample. The server cannot distinguish a forward clock jump from a long loading screen.
-- No interval counts until a reading reaches the last known time. PLAYER_ENTERING_WORLD identifies a UI reload.
-- It also tells ns.Living of a Fishing cast (K46), of the server's day and of the logout.
--   ns.Ticker.Reason()   why the tank stood still at the last step: "restricted", "instance" or "away", or nil when it ran
-- logs.clock gets a row when an absence or an instance begins, and one when the tank runs again after it:
--   "serverTime;played;Glimmer of the wallet and the floor together;away, instance or run"
--   A fight alone writes none. A dungeon keeps a restriction of its own on until the player leaves (docs/research/
--   instance-signals.md section 1.1), so the reason in it is "restricted". Its row says "instance" all the same.
-- Evidence: stub-verified only (tests/test_ticker.lua). The rows of a real capture are to show the rest (docs/design/gdd.md:925).
local _, ns = ...
local Env = ns.Env

local Ticker = {}
ns.Ticker = Ticker
ns.RegisterModule("Ticker", Ticker)

-- TUNABLE: numbers that no document gives. Provisional defaults.
Ticker.TUNABLE = {
  provisional = true,
  longestStep = 5, -- seconds that one step can bring: a loading screen or a hitch is not played time
  dayEvery = 60, -- seconds between two looks at the server's day and week
}

local last -- GetTime of the last step
-- The most seconds that the next step can bring. One after a login and after a pause: both can end in a loading screen, and
-- nobody knows how much of a longer step was play.
local longest = 1
local rest = 0 -- the part of a second that is not paid yet
local reason -- why no time passed at the last step, or nil
local logged -- what the newest row of logs.clock says
local dayDue = 0 -- GetTime from which the server's day is looked at again
local login -- inputs kept only until the first complete login
local previous, latest = 0, 0 -- the last sample (possibly unknown) and the furthest the server clock has reached

local function note(what, time)
  if what == logged or ns.readOnly then return end
  logged = what
  local db = ns.game.db
  ns.Log.add(db.logs, "clock", time, db.clock.played, db.wallet.glimmer + db.aquarium.chambers.brook.floor, what)
end

-- What stops the tank beside a restriction, or nil. Env.inInstance() is nil when the client does not say. Then the
-- restrictions alone decide (docs/design/gdd.md:323).
local function place()
  if Env.inInstance() then return "instance" end
  if ns.Away.IsIdle() then return "away" end
end

local function begin()
  if not login or login.waiting then return end
  if ns.Living.Login(login.time, login.day, login.week, login.reload) then login = nil end
end

-- The first trustworthy sample ends the absence. Never also pay that interval as online rest.
-- Skip both sides of an unknown reading and keep the highest time through a clock rollback.
local function elapsed(time)
  local seconds = previous > 0 and time > latest and time - latest or 0
  previous, latest = time, math.max(time, latest)
  if login and login.time == 0 and time > 0 and time >= login.left then
    login.time = time
    return 0, true
  end
  return seconds, false
end

-- Both resets belong to the same reading of the clock, even in a pause.
local function followDay(now, time, first)
  if now < dayDue then
    if first then begin() end -- the player could log out before the next look
    return
  end
  dayDue = now + Ticker.TUNABLE.dayEvery
  ns.World.Refresh()
  local daily, weekly = Env.untilDailyReset(), Env.untilWeeklyReset()
  local day, week
  if time > 0 and (not login or time >= login.left) and daily and weekly then
    day, week = ns.Clock.dayOf(time, daily), ns.Clock.weekOf(time, weekly)
    ns.Living.Look(day, week)
  end
  if login then
    login.day, login.week = day, week
    -- Zero seconds left is valid for this reading, never for a later second.
    login.reset = day and time + math.max(1, math.min(daily, weekly))
    begin()
  end
end

-- A missed change in resting state takes effect at the look that discovers it.
local function sample(now)
  local time, resting = Env.serverTime(), ns.World.Resting()
  local seconds, first = elapsed(time)
  followDay(now, time, first)
  return time, resting and seconds or 0
end

-- SKILL_LINES_CHANGED (ForeverAPI events) can arrive in a fight, before the rank, or not at all on login.
-- A readable rank can still be the old one. Check once a minute and once more before leaving.
local skillsDue = 0
local function skills(now, leaving)
  if ns.readOnly or not leaving and now < skillsDue then return end
  if ns.Comm:IsPaused() or Env.inInstance() then return end
  local combat = Env.call("InCombatLockdown") -- ForeverAPI docs/globals-undocumented.md:962
  if Env.isSecret(combat) or combat then return end
  local read = Env.skills()
  skillsDue = now + Ticker.TUNABLE.dayEvery
  ns.Living.Skills(read, leaving)
end

local function step()
  local now = Env.now()
  local passed = math.min(now - last, longest)
  last = now
  local time, seconds = sample(now)
  skills(now)
  local other = place()
  reason = ns.Comm:IsPaused() and "restricted" or other
  longest = reason and 1 or Ticker.TUNABLE.longestStep
  if other or not reason then note(other or "run", time) end
  ns.Living.Pause(reason)
  if seconds > 0 then ns.Living.Rest(seconds) end
  if reason then
    rest = 0
    return
  end
  rest = rest + passed
  local whole = math.floor(rest)
  rest = rest - whole
  if whole > 0 then ns.Living.Step(whole) end
end

-- A fault must not end the seconds: the capture keeps it, the client's error handler hears of it, and the next step comes.
local function tick()
  local ok, err = pcall(step)
  if ok then return end
  ns.Probe.RecordError("Ticker:step", err)
  geterrorhandler()(err)
end

-- The same without a ticker. The next second is asked for before this one runs.
local function chain()
  Env.call("C_Timer.After", 1, function()
    chain()
    tick()
  end)
end

function Ticker.Reason() return reason end

local handlers = {}

-- (unitTarget, target, castGUID, spellID), read as Adapters/Catch.lua reads it: a secret is never compared or looked up.
function handlers.UNIT_SPELLCAST_SENT(unit, _, _, spellID)
  if Env.isSecret(unit) or unit ~= "player" or Env.isSecret(spellID) then return end
  if ns.FISHING_SPELLS[spellID] then ns.Living.Cast() end
end

function handlers.SKILL_LINES_CHANGED()
  skillsDue = 0
  skills(Env.now())
end

-- Only the first world entry distinguishes an absence from /reload (ForeverAPI SystemInfo.md:112–115).
function handlers.PLAYER_ENTERING_WORLD(_, reload)
  if not login or not login.waiting then return end
  login.waiting = false
  login.reload = not Env.isSecret(reload) and reload == true
  -- If a reset passed during loading, settle rest now but wait for the next paired reading for the ledger.
  if login.reset and Env.serverTime() >= login.reset then login.day, login.week = nil, nil end
  begin()
end

-- A transition between ticks closes the interval at the old rate. A final time can also be
-- the first valid login time, so settle the previous absence before replacing the logout.
local function closeInterval()
  local time = Env.serverTime()
  local seconds, first = elapsed(time)
  if first then begin() end
  if seconds > 0 and ns.World.Resting() then ns.Living.Rest(seconds) end
  return time
end

function handlers.PLAYER_UPDATE_RESTING()
  closeInterval()
  ns.World.Refresh(true)
end

function handlers.PLAYER_LOGOUT()
  local time = closeInterval()
  ns.Living.Logout(time, latest)
  skills(Env.now(), true)
end

-- Main.lua has started the tank by now. Without one this raises before anything here runs.
function Ticker:OnLogin()
  local rows = ns.game.db.logs.clock
  logged = (rows[#rows] or "run"):match("[^;]*$") -- the last session's, so that a /reload in a pause is no change
  last = Env.now()
  local clock = ns.game.db.clock
  latest = math.max(clock.lastLogout, clock.restThrough or 0)
  login = { time = 0, left = latest, waiting = true }
  sample(last)
  local frame = CreateFrame("Frame")
  self.frame = frame
  frame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
  frame:RegisterEvent("PLAYER_LOGOUT")
  frame:RegisterEvent("PLAYER_ENTERING_WORLD")
  frame:RegisterEvent("PLAYER_UPDATE_RESTING") -- ForeverAPI d7ba56e docs/events.md:1402
  frame:RegisterEvent("SKILL_LINES_CHANGED")
  frame:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)
  handlers.SKILL_LINES_CHANGED()
  -- Include a rank learned at login in the points shown in the ledger. Only a saved absence needs the reload flag.
  if clock.lastLogout == 0 then
    login.waiting = false
    begin()
  end
  if not Env.call("C_Timer.NewTicker", 1, tick) then chain() end -- K47: 1 Hz
end
