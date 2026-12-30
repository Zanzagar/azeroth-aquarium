-- One step of the sim a second, whether the tank's window is open or not, and every reason not to (docs/design/gdd.md:173, :323).
-- Implements docs/design/owner-forks.md#decided-round3-defaults-2026-12-07: K301's presence rule, which ns.Away keeps. Fishing under
-- /afk is presence, so the tank runs. Nothing here catches up on time that was not paid, and a Fishing rank never counts as a catch.
-- What holds is asked once a second, at the step. What begins and ends between two steps, a short fight say, is not seen.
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
  dayEvery = 60, -- seconds between two looks at the server's day: next to no work, and nothing of R1 waits for a new one
}

local last -- GetTime of the last step
-- The most seconds that the next step can bring. One after a login and after a pause: both can end in a loading screen, and
-- nobody knows how much of a longer step was play.
local longest = 1
local rest = 0 -- the part of a second that is not paid yet
local reason -- why no time passed at the last step, or nil
local logged -- what the newest row of logs.clock says
local dayDue = 0 -- GetTime from which the server's day is looked at again

local function note(what)
  if what == logged or ns.readOnly then return end
  logged = what
  local db = ns.game.db
  ns.Log.add(db.logs, "clock", Env.serverTime(), db.clock.played, db.wallet.glimmer + db.aquarium.chambers.brook.floor, what)
end

-- What stops the tank beside a restriction, or nil. Env.inInstance() is nil when the client does not say. Then the
-- restrictions alone decide (docs/design/gdd.md:323).
local function place()
  if Env.inInstance() then return "instance" end
  if ns.Away.IsIdle() then return "away" end
end

-- The day the tank counts by goes with the server's, over a daily reset too, in a pause as well. While the client does not give
-- both numbers, the last one stays.
local function followDay(now)
  if now < dayDue then return end
  dayDue = now + Ticker.TUNABLE.dayEvery
  local time, left = Env.serverTime(), Env.untilDailyReset()
  if time == 0 or not left then return end
  local day = ns.Clock.dayOf(time, left)
  if day ~= ns.game.db.clock.serverDay then ns.Living.SetDay(day) end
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
  followDay(now)
  skills(now)
  local other = place()
  reason = ns.Comm:IsPaused() and "restricted" or other
  longest = reason and 1 or Ticker.TUNABLE.longestStep
  if other or not reason then note(other or "run") end
  ns.Living.Pause(reason)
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

function handlers.PLAYER_LOGOUT()
  ns.Living.Logout()
  skills(Env.now(), true)
end

-- Main.lua has started the tank by now. Without one this raises before anything here runs.
function Ticker:OnLogin()
  local rows = ns.game.db.logs.clock
  logged = (rows[#rows] or "run"):match("[^;]*$") -- the last session's, so that a /reload in a pause is no change
  last = Env.now()
  followDay(last)
  local frame = CreateFrame("Frame")
  self.frame = frame
  frame:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player")
  frame:RegisterEvent("PLAYER_LOGOUT")
  frame:RegisterEvent("SKILL_LINES_CHANGED")
  frame:SetScript("OnEvent", function(_, event, ...) handlers[event](...) end)
  handlers.SKILL_LINES_CHANGED()
  if not Env.call("C_Timer.NewTicker", 1, tick) then chain() end -- K47: 1 Hz
end
