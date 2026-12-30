-- ns.Ticker (Adapters/Ticker.lua): one step of the tank a second, window open or not, and every reason not to.
-- Implements docs/design/owner-forks.md#decided-round3-defaults-2026-12-07 (K301's presence rule: fishing under /afk is no absence)
-- and docs/design/milestone-readiness.md:30: "Freeze played time and production while blocked. Resume without paying for the gap."
-- Evidence tier: stub-verified. A login takes 25 ms here, so the tests of one group share a client and run in their order.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local SMALLFISH, ELWYNN = 6291, 1429
local START, NOW = 1000, 1795000000 -- GetTime and the server's time at each login. Both go on together

-- Logs in on what the last session saved. st: what the client says from now on. before(st, env, ctl): what is otherwise than
-- usual at the login. The stubs are shaped as ForeverAPI d7ba56e gives them: GetServerTime() -> number (docs/systems/
-- SystemTime.md:33-35), UnitIsAFK(unit) -> bool (docs/systems/Unit.md:1345-1354), IsInInstance() -> bool, string
-- (docs/systems/Instance.md:135-142). InCombatLockdown is undocumented there (docs/globals-undocumented.md:962), and Blizzard's
-- own code reads one boolean from it. What the client may keep secret: docs/research/instance-signals.md section 1.2.
local function login(saved, before)
  local env, ctl = W.new()
  local st = { afk = false, inside = false }
  ctl.zone.map, ctl.clock = ELWYNN, START
  ctl.api("GetServerTime", function() return NOW + math.floor(ctl.clock - START) end)
  ctl.api("UnitIsAFK", function(unit) return unit == "player" and st.afk end)
  ctl.api("IsInInstance", function() return st.inside, st.inside and "party" or "none" end)
  ctl.api("InCombatLockdown", function() return false end)
  env.issecretvalue = function(v) return v ~= nil and v == st.secret end
  if before then before(st, env, ctl) end
  local ns = W.boot(env, saved)
  return { env = env, ctl = ctl, ns = ns, st = st, db = env.AzerothAquariumDB }
end

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = copy(v) end
  return out
end

-- The next login, on what this session saved.
local function again(c, before)
  return login({ AzerothAquariumDB = copy(c.db), AzerothAquariumCharDB = copy(c.env.AzerothAquariumCharDB) }, before)
end

-- A fish in the tank, by the event that Adapters/Catch.lua sends.
local function catch(c) c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 1, mapID = ELWYNN }) end

local function cast(c, unit, spell) c.ctl.fire("UNIT_SPELLCAST_SENT", unit, "", "Cast-1", spell) end

local function afk(c, on)
  c.st.afk = on
  c.ctl.fire("PLAYER_FLAGS_CHANGED", "player")
end

-- All that the tank has made, in the units of a fish's acc.
local function made(c)
  local sum = c.db.aquarium.chambers.brook.floor * 3600000
  for _, r in pairs(c.db.aquarium.residents) do sum = sum + r.acc end
  return sum
end

-- Why the tank stands still, as both places say it that a window may ask.
local function why(c)
  local reason = c.ns.Ticker.Reason()
  T.eq(c.ns.Living.View().paused, reason)
  return reason
end

-- The rows of logs.clock.
local function rows(c) return table.concat(c.db.logs.clock, " ") end

-- A row that is written `after` seconds from now: that time, the played second, the account's Glimmer with what lies on the
-- floor, and what holds from then on.
local function row(c, after, what)
  local glimmer = c.db.wallet.glimmer + c.db.aquarium.chambers.brook.floor
  return ("%d;%d;%d;%s"):format(NOW + c.ctl.clock - START + after, c.db.clock.played, glimmer, what)
end

T.describe("The tank's time", function()
  local c = login()

  -- Adapters/Away.lua keeps one timer there, and its tests count them.
  T.it("takes no place in C_Timer.After's list", function()
    T.eq(#c.ctl.timers, 0)
  end)

  -- docs/design/gdd.md:226 (K47): "the sim steps at 1 Hz, window open or closed".
  T.it("passes a second a second with the window hidden, and the fish work in it", function()
    catch(c)
    T.eq(c.env.AzerothAquariumTankFrame:IsShown(), false)
    c.ctl.advance(600)
    T.eq(c.db.clock.played, 600)
    T.truthy(made(c) > 0)
    T.eq(why(c), nil)
    T.deepEq(c.ctl.errors, {})
  end)

  -- TUNABLE (Ticker.TUNABLE.longestStep, 5 s): a loading screen or a hitch is not played time.
  T.it("pays 5 seconds for a gap of 40, and a short one in full, by whole seconds", function()
    local function late(seconds) -- the client stands still for that long, then runs what is due
      c.ctl.clock = c.ctl.clock + seconds
      c.ctl.advance(0)
      return c.db.clock.played
    end
    T.eq(late(40), 605)
    T.eq(late(3.75), 608)
    T.eq(late(0.25), 609, "the parts of a second add up")
  end)

  -- Whether the client goes on with a ticker whose callback raised, no document says.
  local function faults(broken, sound)
    local played, idle = broken.db.clock.played, broken.ns.Away.IsIdle
    broken.ns.Away.IsIdle = function() error("no answer") end
    broken.ctl.advance(3)
    broken.ns.Away.IsIdle = idle
    T.eq(#broken.ctl.errors, 3)
    T.truthy(tostring(broken.ctl.errors[1]):find("no answer", 1, true))
    local kept = broken.db.capture.errors[1]
    T.deepEq({ kept.where, kept.n }, { "Ticker:step", 3 })
    broken.ctl.advance(sound)
    T.eq(broken.db.clock.played, played + sound, "the seconds of the fault are not paid later")
  end

  T.it("goes on after a fault, which is reported", function() faults(c, 5) end)

  T.it("comes from C_Timer.After when the client has no ticker, one timer at a time, and goes on after a fault too", function()
    local old = login(nil, function(_, env) env.C_Timer.NewTicker = nil end)
    old.ctl.advance(30)
    T.eq(old.db.clock.played, 30)
    T.eq(#old.ctl.timers, 1)
    faults(old, 5)
  end)
end)

-- docs/design/owner-forks.md#decided-round3-defaults-2026-12-07 confirms K301: "a cast, catch, movement or tank click in the last
-- 5 real minutes keeps you present". docs/design/gdd.md:925 asks the capture to show the pause and the return.
T.describe("While the player is away", function()
  local c = login()

  T.it("the tank stands still, and goes on without a jump when he moves", function()
    catch(c)
    afk(c, true)
    c.ctl.advance(299)
    T.eq(c.db.clock.played, 299)
    T.eq(why(c), nil)
    c.ctl.advance(1)
    local work, first = made(c), row(c, 0, "away")
    T.eq(why(c), "away")
    c.ctl.advance(3600)
    T.eq(c.db.clock.played, 299)
    T.eq(made(c), work)
    T.eq(rows(c), first)

    afk(c, false)
    c.ctl.fire("PLAYER_STARTED_MOVING")
    local second = row(c, 1, "run")
    c.ctl.advance(1)
    T.eq(c.db.clock.played, 300)
    T.eq(why(c), nil)
    c.ctl.advance(9)
    T.eq(c.db.clock.played, 309)
    T.truthy(made(c) > work)
    T.eq(rows(c), first .. " " .. second)
  end)

  T.it("but not while he fishes under /afk", function()
    local before = rows(c)
    afk(c, true)
    for _ = 1, 10 do
      cast(c, "player", 7620)
      T.eq(c.db.clock.fishedAt, c.db.clock.played)
      c.ctl.advance(60)
    end
    T.eq(c.db.clock.played, 909)
    T.eq(rows(c), before)
    afk(c, false)
  end)

  -- docs/design/milestone-readiness.md:30: "Manually opening Watch must pause both even while the player is present."
  T.it("or has the Watch view up, also when he opened it himself", function()
    local before = rows(c)
    c.ctl.slash("watch")
    T.eq(c.ns.TankWindow:IsWatching(), true)
    T.eq(c.ns.Away.IsAway(), false)
    local first = row(c, 1, "away")
    c.ctl.advance(30)
    T.eq(c.db.clock.played, 909)
    T.eq(why(c), "away")
    c.ctl.slash("watch")
    local second = row(c, 1, "run")
    c.ctl.advance(5)
    T.eq(c.db.clock.played, 914)
    T.eq(rows(c), table.concat({ before, first, second }, " "))
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- docs/design/gdd.md:173 and :323. The types of a restriction, its states (0 is Inactive) and what a dungeon turns on:
-- docs/research/instance-signals.md section 1.1.
local world = login() -- for this group and the next

T.describe("Under a restriction of the client's", function()
  local COMBAT, MAP = 0, 4
  local c = world
  local function restrict(kind, state) c.ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", kind, state) end

  T.it("no time passes, and no fight writes a row", function()
    catch(c)
    c.ctl.advance(10)
    local work = made(c)
    restrict(COMBAT, 2)
    c.ctl.advance(60)
    T.eq(c.db.clock.played, 10)
    T.eq(made(c), work)
    T.eq(why(c), "restricted")
    restrict(COMBAT, 0)
    c.ctl.advance(5)
    T.eq(c.db.clock.played, 15)
    T.eq(why(c), nil)
    T.eq(rows(c), "")
  end)

  -- The restriction of a dungeon's map is on until the player leaves, so it is the reason there. The row still says instance:
  -- it is what the capture must show (docs/design/gdd.md:925).
  T.it("a dungeon writes one row at its door and one outside, and its fights none", function()
    c.st.inside = true
    restrict(MAP, 2)
    local first = row(c, 1, "instance")
    c.ctl.advance(60)
    T.eq(why(c), "restricted")
    T.eq(rows(c), first)
    for _ = 1, 3 do
      restrict(COMBAT, 2)
      c.ctl.advance(20)
      restrict(COMBAT, 0)
      c.ctl.advance(20)
    end
    T.eq(c.db.clock.played, 15)
    T.eq(rows(c), first)

    c.st.inside = false
    restrict(COMBAT, 2) -- somebody waits at the door
    restrict(MAP, 0)
    c.ctl.advance(10)
    T.eq(rows(c), first, "the tank does not run yet")
    restrict(COMBAT, 0)
    local second = row(c, 1, "run")
    c.ctl.advance(5)
    T.eq(c.db.clock.played, 20)
    T.eq(rows(c), first .. " " .. second)
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- docs/design/gdd.md:323: "If P18 finds no reliable signal, only the addon restrictions pause the tank".
T.describe("In an instance without a restriction", function()
  local c = world

  T.it("no time passes, and both changes are logged", function()
    local before = rows(c)
    c.st.inside = true
    local first = row(c, 1, "instance")
    c.ctl.advance(60)
    T.eq(c.db.clock.played, 20)
    T.eq(why(c), "instance")
    c.st.inside = false
    local second = row(c, 1, "run")
    c.ctl.advance(5)
    T.eq(c.db.clock.played, 25)
    T.eq(rows(c), table.concat({ before, first, second }, " "))
  end)

  -- The client stands still for that long, then runs what is due.
  local function late(seconds)
    c.ctl.clock = c.ctl.clock + seconds
    c.ctl.advance(0)
  end

  -- docs/design/milestone-readiness.md:30: "Resume without paying for the gap". The way out is a loading screen, and the step
  -- before it was still inside.
  T.it("the loading screen on the way out is not paid", function()
    local played = c.db.clock.played
    c.st.inside = true
    c.ctl.advance(10)
    c.st.inside = false
    late(40)
    T.eq(c.db.clock.played, played + 1, "one step's second")
    c.ctl.advance(5)
    T.eq(c.db.clock.played, played + 6)
  end)

  T.it("a part of a second from before does not count after it", function()
    late(1.5) -- half a second is over
    c.st.inside = true
    c.ctl.advance(1)
    c.st.inside = false
    local played = c.db.clock.played
    late(1)
    c.ctl.advance(0.5) -- a second, and then half a second more
    T.eq(c.db.clock.played, played + 1)
  end)

  T.it("the instance is the reason, and not that the player is away", function()
    afk(c, true)
    c.st.inside = true
    c.ctl.advance(400)
    T.eq(c.ns.Away.IsAway(), true)
    T.eq(why(c), "instance")
    afk(c, false)
    c.st.inside = false
    c.ctl.advance(1)
  end)

  T.it("the tank runs on when the client does not say, or says it in secret", function()
    local played, log = c.db.clock.played, rows(c)
    c.ctl.api("IsInInstance", function() end)
    c.ctl.advance(10)
    c.ctl.api("IsInInstance", function() return true, "party" end)
    c.st.secret = true
    c.ctl.advance(10)
    T.eq(c.db.clock.played, played + 20)
    T.eq(rows(c), log)
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- docs/design/gdd.md:225 (K46): "a Fishing cast ... or a catch within the last 5 played min". 7620 and 1240983 are Fishing
-- (Data/FishingSpells.lua). 133 is not.
local own = login() -- for this group and the next

T.describe("A cast", function()
  local c = own
  local function fishing() return c.ns.Living.View().fishing end

  T.it("that is no plain Fishing cast of the player's own begins nothing", function()
    cast(c, "player", 133)
    cast(c, "player", nil)
    c.st.secret = 7620
    cast(c, "player", 7620)
    c.st.secret = "player"
    cast(c, "player", 7620)
    c.st.secret = nil
    local frame = c.ns.Ticker.frame -- as when the client had no filter by unit
    frame:GetScript("OnEvent")(frame, "UNIT_SPELLCAST_SENT", "party1", "", "Cast-2", 7620)
    T.eq(fishing(), false)
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("of Fishing is fishing for 300 played seconds, and a pause does not count", function()
    cast(c, "player", 1240983)
    T.eq(fishing(), true)
    c.ctl.advance(200)
    c.st.inside = true
    c.ctl.advance(1000)
    c.st.inside = false
    c.ctl.advance(99)
    T.eq(fishing(), true)
    c.ctl.advance(1)
    T.eq(c.db.clock.played, 300)
    T.eq(fishing(), false)
  end)
end)

T.describe("Nothing is written", function()
  T.it("beside a save that this version may only read, and the tank lives on in memory", function()
    local db = copy(own.db)
    db.schema = 7
    local before, c = copy(db), login({ AzerothAquariumDB = db })
    T.eq(c.ns.readOnly, true)
    c.ctl.advance(10)
    c.st.inside = true
    c.ctl.advance(10)
    cast(c, "player", 7620)
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(c.ns.game.db.clock.played, 10)
    T.eq(c.env.AzerothAquariumDB, db)
    T.deepEq(db, before)
    T.deepEq(c.ctl.errors, {})
  end)

  -- Main.lua settles it before anything is written. ns.Living asks before every write all the same (tests/test_living.lua).
  T.it("once a session turns read-only", function()
    own.ctl.advance(10)
    own.ns.readOnly = true
    local before = copy(own.db)
    own.st.inside = true
    own.ctl.advance(10)
    T.deepEq(own.db, before)
    T.eq(why(own), "instance")
  end)
end)

-- Three logins, each on what the one before it saved. The player logs out in an instance and comes back in it, then outside.
T.describe("A login and a logout", function()
  -- 1795000000 is 11:06:40 UTC on day 20775 since 1970. With a reset at 03:00 UTC the server's day ends on the next one.
  local RESET, DAY = 57200, 20776
  local first = login(nil, function(_, _, ctl) ctl.untilReset = RESET end)
  local logged

  T.it("set the server's day, and the time of the logout", function()
    T.eq(first.db.clock.serverDay, DAY)
    first.ctl.slash("watch") -- a pause of another kind, for the first row
    first.ctl.advance(10)
    first.ctl.slash("watch")
    first.ctl.advance(10)
    first.st.inside = true
    first.ctl.advance(10)
    first.ctl.fire("PLAYER_LOGOUT")
    T.eq(first.db.clock.lastLogout, NOW + 30)
    logged = rows(first)
  end)

  -- Whoever reads the log must see where the tank ran and where it stood, over a /reload too.
  -- docs/design/living-barrel.md section 7: an unknown time "sets no day (Living.SetDay is not called, so the last one stays)".
  T.it("write no second row for a pause that goes on, and keep the day while the client does not say when it ends", function()
    first = again(first, function(st, _, ctl)
      st.inside = true
      ctl.api("C_DateAndTime.GetSecondsUntilDailyReset", function() end)
    end)
    first.ctl.advance(10)
    T.eq(rows(first), logged)
    T.eq(why(first), "instance")
    T.eq(first.db.clock.serverDay, DAY)
    T.deepEq(first.ctl.errors, {})
  end)

  T.it("write one for a pause that ended with the session, and keep the day while the server's time is unknown", function()
    local last = again(first, function(_, _, ctl) ctl.api("GetServerTime", function() end) end)
    last.ctl.clock = last.ctl.clock + 40 -- the loading screen, then the first step. It pays one second at most
    last.ctl.advance(0)
    T.eq(last.db.clock.played, 11)
    last.ctl.advance(9)
    T.eq(last.db.clock.played, 20)
    T.eq(rows(last), logged .. " 0;10;0;run")
    T.eq(last.db.clock.serverDay, DAY)
    T.deepEq(last.ctl.errors, {})
  end)
end)

-- docs/design/gdd.md:175: the server's day goes by "GetServerTime and the daily reset", whoever is online then.
T.describe("The tank's day", function()
  local RESET, DAY = 3200, 20775 -- a reset at 12:00 UTC, 3200 s after the login on day 20775 since 1970
  -- A client whose server day ends RESET seconds after the login. c.looks: how often it was asked for the reset. c.told: how
  -- often the windows heard that the view has changed. hides: what the client does not give yet, "time" or "reset".
  local function online(hides)
    local looks = 0
    local c = login(nil, function(_, env, ctl)
      local time = env.GetServerTime
      ctl.api("GetServerTime", function() if hides ~= "time" then return time() end end)
      ctl.api("C_DateAndTime.GetSecondsUntilDailyReset", function()
        looks = looks + 1
        if hides ~= "reset" then return (RESET - math.floor(ctl.clock - START)) % 86400 end
      end)
    end)
    c.told, c.looks = 0, function() return looks end
    c.ns.bus:On("LIVING_CHANGED", function() c.told = c.told + 1 end)
    function c.gives() hides = nil end
    return c
  end
  local function day(c) return c.db.clock.serverDay end

  T.it("follows the daily reset within a minute while the player stays online, and is told once", function()
    local c = online()
    T.eq(day(c), DAY)
    c.ctl.advance(RESET - 1)
    T.deepEq({ day(c), c.told }, { DAY, 0 })
    c.ctl.advance(61)
    T.deepEq({ day(c), c.told }, { DAY + 1, 1 })
    c.ctl.advance(3600)
    T.deepEq({ day(c), c.told }, { DAY + 1, 1 })
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("follows it in a pause too", function()
    local c = online()
    c.st.inside = true
    c.ctl.advance(1)
    c.told = 0
    c.ctl.advance(RESET + 60)
    T.deepEq({ c.db.clock.played, day(c), c.told }, { 0, DAY + 1, 1 })
  end)

  T.it("is set within a minute once the client gives both numbers, though it gave only one at the login", function()
    for _, hidden in ipairs({ "time", "reset" }) do
      local c = online(hidden)
      c.ctl.advance(300)
      T.deepEq({ day(c), c.told }, { 0, 0 }, hidden)
      c.gives()
      c.ctl.advance(60)
      T.deepEq({ day(c), c.told }, { DAY, 1 }, hidden)
    end
  end)

  T.it("costs one look a minute", function()
    local c = online()
    T.eq(c.looks(), 1, "the login's")
    c.ctl.advance(59)
    T.eq(c.looks(), 1)
    c.ctl.advance(541)
    T.eq(c.looks(), 11)
  end)
end)

-- docs/design/living-barrel.md section 6: "A fish released at an unknown server time (0) has its 24 hours from the first known one".
T.describe("A fish released while the server's time is unknown", function()
  local HOURS = 24 * 3600
  -- A tank whose only fish has just been let go, under the Watch view, where no played second passes. know(c) brings the time back.
  local function released()
    local c = login()
    catch(c)
    local answer = c.env.GetServerTime
    c.ctl.api("GetServerTime", function() end)
    T.eq(c.ns.Living.Release(1), true)
    c.ctl.slash("watch")
    c.ctl.advance(10)
    T.eq(c.db.aquarium.released[1].at, 0)
    return c, function() c.ctl.api("GetServerTime", answer) end
  end
  -- What the next login, at this server time, says of its undo.
  local function undone(c, at)
    local later = again(c, function(_, _, ctl) ctl.api("GetServerTime", function() return at end) end)
    return later.ns.Living.Undo(1)
  end

  T.it("has its 24 hours from the first known second, though the tank stands still", function()
    local c, know = released()
    know()
    c.ctl.advance(1)
    local first = c.env.GetServerTime()
    T.eq(c.db.aquarium.released[1].at, first)
    c.ctl.advance(3600)
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(c.db.clock.played, 0)
    T.eq(undone(c, first + HOURS - 1), true)
    T.eq(undone(c, first + HOURS), nil)
  end)

  T.it("has them from the logout when the time is first known there", function()
    local c, know = released()
    know()
    local first = c.env.GetServerTime()
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(undone(c, first + HOURS - 1), true)
    T.eq(undone(c, first + HOURS), nil)
  end)

  T.it("keeps them all when nobody knew the time at the logout either", function()
    local c = released()
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(undone(c, NOW + 10 * HOURS), true)
  end)
end)

-- A released fish's 24 hours are the server's, and a pause does not stop those.
T.describe("A released fish whose 24 hours end in a pause", function()
  T.it("goes in that second, and the windows hear of it once", function()
    local c, changes = login(), 0
    catch(c)
    c.ns.Living.Release(1)
    c.ctl.slash("watch")
    c.ctl.advance(24 * 3600 - 1)
    T.eq(#c.db.aquarium.released, 1)
    c.ns.bus:On("LIVING_CHANGED", function() changes = changes + 1 end)
    c.ctl.advance(10)
    T.deepEq({ #c.db.aquarium.released, #c.db.logs.pedigree, changes }, { 0, 1, 1 })
  end)
end)

-- Main.lua reports what stopped the tank. A second fault each second would bury it.
T.describe("Without a tank", function()
  T.it("the seconds never start", function()
    local env, ctl = W.new()
    local ns = W.loadAddon(env)
    ns.Tank.new = function() error("no tank") end
    ctl.fire("ADDON_LOADED", "AzerothAquarium")
    ctl.fire("PLAYER_LOGIN")
    local faults = #ctl.errors
    T.truthy(faults > 0)
    cast({ ctl = ctl }, "player", 7620)
    ctl.advance(10)
    T.eq(#ctl.errors, faults)
  end)
end)

T.describe("A safe time to ask for Fishing", function()
  T.it("retries a missing rank, defers in an instance and catches up exactly once", function()
    local c = login()
    c.ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, 40 } } }
    c.st.secret = 40
    c.ctl.fire("SKILL_LINES_CHANGED")
    T.eq(c.ns.charDB.credit.fishing, nil)
    c.st.secret = nil
    c.ctl.advance(60)
    T.eq(c.db.keeper.skills.fishing, 40)
    T.eq(c.db.keeper.total, 0)
    c.st.inside = true
    c.ctl.professions.info[7][3] = 43
    c.ctl.fire("SKILL_LINES_CHANGED")
    c.ctl.advance(2)
    T.eq(c.db.keeper.total, 0)
    c.st.inside = false
    c.ctl.advance(1)
    T.eq(c.db.keeper.total, 15)
    c.ctl.advance(60)
    T.eq(c.db.keeper.total, 15)
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("Fishing during a restriction", function()
  T.it("waits for combat to end before asking about the skill line", function()
    local c = login()
    local locked, reads = true, 0
    c.ctl.api("InCombatLockdown", function() return locked end)
    c.ctl.api("GetProfessions", function()
      reads = reads + 1
      return nil, nil, nil, 7
    end)
    c.ctl.professions.info[7] = { "Fishing", 1, 6 }
    -- The independent capture probe makes its own observation of this event. Test just the gameplay listener.
    local frame = c.ns.Ticker.frame
    frame:GetScript("OnEvent")(frame, "SKILL_LINES_CHANGED")
    c.ctl.advance(2)
    T.eq(reads, 0)
    locked = false
    c.ctl.advance(1)
    T.eq(reads, 1)
    T.eq(c.db.keeper.skills.fishing, 6)
    T.eq(c.db.keeper.total, 0)
  end)
end)

T.describe("A skill event ahead of its rank", function()
  local function trained()
    return login(nil, function(_, _, ctl)
      ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, 40 } } }
    end)
  end
  T.it("finds a new point even if the event still showed the old rank", function()
    local c = trained()
    c.ctl.fire("SKILL_LINES_CHANGED")
    c.ctl.professions.info[7][3] = 41
    c.ctl.advance(120)
    T.eq(c.db.keeper.total, 5)
    T.eq(c.db.keeper.skills.fishing, 41)
    T.eq(c.db.counts.live, 0)
  end)
  T.it("checks once more before an alt can raise the account best", function()
    local c = trained()
    c.ctl.professions.info[7][3] = nil
    c.ctl.fire("SKILL_LINES_CHANGED")
    c.ctl.professions.info[7][3] = 41
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(c.db.keeper.total, 5)
    local alt = login({ AzerothAquariumDB = copy(c.db) }, function(_, _, ctl)
      ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, 50 } } }
    end)
    T.eq(alt.db.keeper.total, 5)
    T.eq(alt.db.keeper.skills.fishing, 50)
    T.deepEq(alt.ctl.errors, {})
  end)
end)

T.describe("A level at logout", function()
  T.it("saves the XP and purse silently", function()
    local c = login(nil, function(_, _, ctl)
      ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, 10 } } }
    end)
    local heard = 0
    for _, name in ipairs({ "LIVING_LEVELS", "LIVING_CHANGED" }) do
      c.ns.bus:On(name, function() heard = heard + 1 end)
    end
    c.ctl.professions.info[7][3] = 23
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(heard, 0)
    T.eq(c.db.keeper.total, 65)
    T.eq(c.db.keeper.level, 2)
    T.eq(c.db.wallet.glimmer, 20)
  end)
end)
