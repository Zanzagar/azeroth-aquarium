-- Keeper's Path at the client boundary. Stub-verified only. The real logout is probe P9.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")
local NOW = 1795000000 -- 11:06:40 UTC, day 20775, week 2967

-- Set the client answers before loading and listen before PLAYER_LOGIN.
local function login(saved, prepare, reload, entering)
  local env, ctl = W.new()
  ctl.api("InCombatLockdown", function() return false end)
  ctl.api("IsInInstance", function() return false, "none" end)
  ctl.serverTime, ctl.untilReset, ctl.untilWeek = NOW, 3200, 3200
  if prepare then prepare(ctl) end
  local ns = W.loadAddon(env, nil, saved)
  ctl.fire("ADDON_LOADED", "AzerothAquarium")
  local c = { ctl = ctl, ns = ns, heard = {} }
  ns.bus:On("LIVING_LEVELS", function(levels)
    c.heard[#c.heard + 1] = { "levels", #levels, levels[#levels].level, ns.game.db.rested.centiHours }
  end)
  ns.bus:On("LIVING_LEDGER", function()
    local clock = ns.game.db.clock
    c.heard[#c.heard + 1] = { "ledger", clock.serverDay, clock.serverWeek }
  end)
  ctl.fire("PLAYER_LOGIN")
  if entering then entering(ctl) end
  ctl.fire("PLAYER_ENTERING_WORLD", not reload, reload or false)
  c.db = ns.game.db
  return c
end

T.describe("The server calendar", function()
  local function crossing(remaining, entryTime, sawReset)
    local db = login().db
    db.clock.lastLogout = NOW
    local c = login({ AzerothAquariumDB = db }, function(ctl)
      ctl.serverTime, ctl.untilReset, ctl.untilWeek = NOW + 3199, remaining, remaining
    end, false, function(ctl)
      if sawReset then
        ctl.serverTime = NOW + 3201
        ctl.fire("PLAYER_UPDATE_RESTING")
      end
      ctl.serverTime = entryTime
    end)
    T.deepEq(c.heard, {})
    c.ctl.serverTime, c.ctl.untilReset, c.ctl.untilWeek = NOW + 3202, 86398, 604798
    c.ctl.advance(60)
    T.deepEq(c.heard, { { "ledger", 20776, 2968 } })
  end

  T.it("waits for a fresh pair if a reset falls between login and entering the world", function()
    crossing(1, NOW + 3201)
  end)

  T.it("uses the same reset hour for a countdown one second high and for the ledger", function()
    crossing(2, NOW + 3200)
  end)

  T.it("uses a zero countdown immediately when world entry is in the same second", function()
    local db = login().db
    db.clock.lastLogout = NOW
    local c = login({ AzerothAquariumDB = db }, function(ctl)
      ctl.serverTime, ctl.untilReset, ctl.untilWeek = NOW + 3200, 0, 0
    end)
    T.deepEq(c.heard, { { "ledger", 20775, 2967 } })
  end)

  T.it("never extends a zero countdown when the nearest hour is still ahead", function()
    local db = login().db
    db.clock.lastLogout = NOW
    local c = login({ AzerothAquariumDB = db }, function(ctl)
      ctl.serverTime, ctl.untilReset, ctl.untilWeek = NOW + 2300, 0, 900
    end, false, function(ctl)
      ctl.serverTime = NOW + 2301
    end)
    T.deepEq(c.heard, {})
    c.ctl.serverTime, c.ctl.untilReset, c.ctl.untilWeek = NOW + 2361, 86339, 839
    c.ctl.advance(60)
    T.deepEq(c.heard, { { "ledger", 20776, 2967 } })
  end)

  T.it("waits when the time goes missing on world entry after a reset", function()
    crossing(1, 0, true)
  end)

  T.it("waits when world entry cannot confirm which side of the reset it is on", function()
    crossing(1, 0)
  end)

  T.it("remembers a reset already seen before the clock went back on world entry", function()
    crossing(1, NOW + 3199, true)
  end)

  T.it("never pairs a new day with a stale week, even in an instance", function()
    local c = login(nil, function(ctl)
      ctl.api("IsInInstance", function() return true, "party" end)
      ctl.untilWeek = nil
    end)
    local clock = c.db.clock
    T.deepEq({ clock.serverDay, clock.serverWeek }, { 0, 0 })
    T.deepEq(c.heard, {})
    c.ctl.untilWeek = 3200
    c.ctl.advance(60)
    T.deepEq({ clock.serverDay, clock.serverWeek }, { 20775, 2967 })
    c.ctl.untilWeek = 604800
    c.ctl.advance(60)
    T.eq(clock.serverWeek, 2968, "weekly reset alone")
    c.ctl.serverTime = NOW + 7 * 86400
    c.ctl.advance(60)
    T.deepEq({ clock.serverDay, clock.serverWeek, clock.played }, { 20782, 2969, 0 })
    T.deepEq(c.heard, { { "ledger", 20775, 2967 } })
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("moves one week for every seven extra days, independently of the server", function()
    local c = login()
    for _ = 1, 6 do c.ctl.slash("day") end
    T.truthy(c.ctl.printed[#c.ctl.printed]:find("day 20781, week 2967", 1, true))
    c.ctl.slash("day")
    T.truthy(c.ctl.printed[#c.ctl.printed]:find("day 20782, week 2968", 1, true))
    T.deepEq({ c.db.clock.serverDay, c.db.clock.serverWeek }, { 20775, 2967 })
  end)
end)

T.describe("The login ledger", function()
  T.it("credits an absence before announcing the upgrade and reports the purses without paying again", function()
    local db = dofile("fixtures/saves/schema6.lua")
    db.clock.lastLogout = NOW - 8 * 3600
    local c = login({ AzerothAquariumDB = db })
    T.deepEq(c.heard, { { "levels", 6, 16, 499 }, { "ledger", 20775, 2967 } })
    local entries = c.ns.Living.Ledger()
    T.deepEq(entries[1], { kind = "rested", args = { centiHours = 100 } })
    T.deepEq(entries[2], { kind = "levels", args = { count = 6, level = 16, glimmer = 810 } })
    T.deepEq(entries[3], { kind = "offers", args = { levels = { 5, 10, 15 } } })
    T.deepEq(entries[4], { kind = "points", args = { count = 12 } })
    entries[2].args.count = 0
    T.eq(c.ns.Living.Ledger()[2].args.count, 6)
    c.ctl.fire("PLAYER_LOGOUT")
    local nextLogin = login({ AzerothAquariumDB = c.db })
    T.deepEq(nextLogin.heard, { { "ledger", 20775, 2967 } })
    T.deepEq(nextLogin.ns.Living.Ledger(), { { kind = "points", args = { count = 12 } } })
    T.deepEq({ nextLogin.db.wallet.glimmer, nextLogin.db.rested.centiHours }, { 2850, 499 })
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- P9 keeps the last of each in capture metadata so it cannot displace a fishing event.
local function evidence(c)
  local rows = {}
  for _, key in ipairs({ "p9Login", "p9Logout" }) do
    local r = c.db.capture.meta[key]
    if r then rows[#rows + 1] = { key, r.serverTime, r.resting, r.known, r.gained } end
  end
  return rows
end

T.describe("A logout in an inn", function()
  T.it("uses the last resting event if the logout answer is missing, even across characters", function()
    local c = login()
    c.ctl.resting = true
    c.ctl.fire("PLAYER_UPDATE_RESTING")
    c.ctl.resting = nil
    c.ctl.fire("PLAYER_LOGOUT")
    local later = NOW + 4 * 3600
    local alt = login({ AzerothAquariumDB = c.db }, function(ctl) ctl.serverTime = later end)
    T.eq(alt.db.rested.centiHours, 500)
    T.deepEq(evidence(alt), {
      { "p9Login", later, false, true, 100 }, { "p9Logout", NOW, true, false, 0 },
    })
    T.deepEq({ alt.db.clock.lastLogout, alt.db.clock.lastResting }, { 0 })
    alt.ctl.resting = true
    alt.ctl.fire("PLAYER_UPDATE_RESTING")
    alt.ctl.resting = false
    alt.ctl.fire("PLAYER_LOGOUT")
    T.eq(alt.db.clock.lastResting, nil, "a plain false at logout wins")
    local meta = alt.db.capture.meta
    T.deepEq({ meta.p9Login.lastLogout, meta.p9Login.lastResting, meta.p9Logout.updates }, { NOW, true, 1 })
  end)

  T.it("respects the cap, clock reversal and capture switch", function()
    local c = login()
    c.ctl.slash("capture off")
    c.ctl.fire("PLAYER_LOGOUT")
    local function after(seconds)
      return login({ AzerothAquariumDB = c.db }, function(ctl) ctl.serverTime = NOW + seconds end)
    end
    local earlier = after(-3600)
    T.eq(earlier.db.rested.centiHours, 400)
    T.eq(earlier.db.clock.lastLogout, NOW)
    local later = after(90 * 86400)
    T.eq(later.db.rested.centiHours, 800)
    T.eq(#evidence(later), 1)
  end)
end)

local function inn(ctl) ctl.resting = true end

T.describe("Time online in an inn", function()
  T.it("uses real seconds through a pause, even two minutes after a cast", function()
    local c = login(nil, inn)
    c.ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620) -- Data/FishingSpells.lua
    c.ctl.serverTime = NOW + 120
    c.ctl.advance(120)
    T.eq(c.db.rested.centiHours, 397)
    T.eq(c.db.rested.gain, nil, "no gain while fishing")
    c.ctl.slash("watch")
    c.ctl.serverTime = NOW + 3720
    c.ctl.advance(1)
    T.deepEq({ c.db.rested.centiHours, c.db.clock.played }, { 422, 120 })
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("updates the view only on a whole hundredth and recovers a missed resting event", function()
    local c = login(nil, inn)
    local changes = 0
    c.ns.bus:On("LIVING_CHANGED", function() changes = changes + 1 end)
    c.ctl.serverTime = NOW + 143
    c.ctl.advance(1)
    T.deepEq({ c.db.rested.gain, changes }, { 286, 0 })
    c.ctl.serverTime = NOW + 144
    c.ctl.advance(1)
    T.deepEq({ c.db.rested.centiHours, changes }, { 401, 1 })
    c.ctl.resting = false
    c.ctl.advance(58)
    c.ctl.serverTime = NOW + 288
    c.ctl.advance(1)
    T.deepEq({ c.db.rested.centiHours, changes }, { 401, 1 })
  end)

  T.it("never pays a gap with an unknown endpoint or the same seconds after a rollback", function()
    local c = login(nil, inn)
    for _, delta in ipairs({ 144, 0, 144, 288, -NOW, 7200, 7344 }) do
      c.ctl.serverTime = NOW + delta
      c.ctl.advance(1)
    end
    T.eq(c.db.rested.centiHours, 403)
  end)

  T.it("settles a late login once, without also paying the online interval as time away", function()
    local db = login().db
    db.clock.lastLogout = NOW - 8 * 3600
    local c = login({ AzerothAquariumDB = db }, function(ctl)
      ctl.resting, ctl.serverTime = true, 0
    end)
    c.ctl.advance(60)
    T.deepEq({ c.db.rested.centiHours, #c.heard }, { 400, 0 })
    c.ctl.serverTime = NOW
    c.ctl.advance(1)
    c.ctl.serverTime = NOW + 288
    c.ctl.advance(59)
    c.ctl.advance(120)
    T.deepEq({ c.db.rested.centiHours, c.db.clock.lastLogout, #c.heard }, { 502, 0, 1 })
    T.deepEq(c.ns.Living.Ledger(), { { kind = "rested", args = { centiHours = 100 } } })
  end)

  T.it("plays on the temporary copy under a newer character save", function()
    local before = login()
    local db, char = before.db, { schema = 99 }
    db.clock.lastLogout = NOW - 8 * 3600
    local original = before.ns.Util.deepCopy(db)
    local c = login({ AzerothAquariumDB = db, AzerothAquariumCharDB = char }, inn)
    c.ctl.serverTime = NOW + 144
    c.ctl.advance(1)
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(c.db.rested.centiHours, 501)
    T.deepEq({ db, char }, { original, { schema = 99 } })
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("When the clock comes back", function()
  T.it("keeps the previous absence through a logout before the next minute", function()
    local db = login().db
    db.clock.lastLogout = NOW - 8 * 3600
    local c = login({ AzerothAquariumDB = db }, function(ctl) ctl.serverTime = 0 end)
    c.ctl.serverTime = NOW
    c.ctl.advance(1)
    c.ctl.fire("PLAYER_LOGOUT")
    T.deepEq({ c.db.rested.centiHours, c.db.clock.lastLogout }, { 500, NOW })
    T.deepEq(c.heard, {}, "the calendar is still unknown")
  end)

  T.it("records the login even if neither clock reading arrives", function()
    local c = login(nil, function(ctl) ctl.serverTime = 0 end)
    c.ctl.fire("PLAYER_LOGOUT")
    T.deepEq(evidence(c), { { "p9Login", 0, false, true, 0 }, { "p9Logout", 0, false, true, 0 } })
  end)
end)

T.describe("A reload in an inn", function()
  T.it("consumes the logout without even a fraction of rested time", function()
    local c = login(nil, inn)
    c.db.rested.gain = 286
    c.ctl.fire("PLAYER_LOGOUT")
    local again = login({ AzerothAquariumDB = c.db }, function(ctl) ctl.serverTime = NOW + 4 end, true)
    again.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    T.deepEq(again.db.rested, { centiHours = 400, sec = 0, gain = 286 })
    T.deepEq({ again.db.clock.lastLogout, again.db.clock.lastResting }, { 0 })
    T.deepEq(again.ns.Living.Ledger(), {})
  end)
end)

T.describe("A server clock correction", function()
  T.it("cannot pay the same four hours online and then again after a logout", function()
    local c = login(nil, inn)
    c.ctl.serverTime = NOW + 14400
    c.ctl.advance(1)
    T.eq(c.db.rested.centiHours, 500)
    c.ctl.serverTime = NOW
    c.ctl.fire("PLAYER_LOGOUT")
    local again = login({ AzerothAquariumDB = c.db }, function(ctl) ctl.serverTime = NOW + 14400 end)
    T.eq(again.db.rested.centiHours, 500)
  end)

  T.it("retries an early login and counts the corrected interval as an absence alone", function()
    local db = login().db
    db.clock.lastLogout = NOW + 1
    local c = login({ AzerothAquariumDB = db }, inn)
    c.ctl.serverTime = NOW + 1 + 28800
    c.ctl.advance(1)
    T.deepEq(c.heard, {}, "the earlier calendar cannot complete this login")
    c.ctl.advance(59)
    T.deepEq({ c.db.rested.centiHours, c.db.clock.lastLogout, #c.heard }, { 500, 0, 1 })
    T.deepEq(c.ns.Living.Ledger(), { { kind = "rested", args = { centiHours = 100 } } })
  end)

  T.it("can first learn the time on leaving, without crediting a reload", function()
    for _, reload in ipairs({ true, false }) do
      local db = login().db
      db.clock.lastLogout = NOW - 28800
      local c = login({ AzerothAquariumDB = db }, function(ctl) ctl.serverTime = 0 end, reload)
      c.ctl.serverTime = NOW
      c.ctl.fire("PLAYER_LOGOUT")
      T.deepEq({ c.db.rested.centiHours, c.db.clock.lastLogout }, { reload and 400 or 500, NOW })
    end
  end)
end)

T.describe("Crossing the door of an inn", function()
  T.it("counts the time before each resting event at the previous rate", function()
    local c = login()
    c.ctl.resting, c.ctl.serverTime = true, NOW + 144
    c.ctl.fire("PLAYER_UPDATE_RESTING")
    c.ctl.advance(1)
    T.eq(c.db.rested.centiHours, 400)
    c.ctl.resting, c.ctl.serverTime = false, NOW + 288
    c.ctl.fire("PLAYER_UPDATE_RESTING")
    c.ctl.advance(1)
    T.eq(c.db.rested.centiHours, 401)
  end)
end)

T.describe("When the server stops answering at logout", function()
  T.it("protects time already credited through a reload without treating the gap as an absence", function()
    local c = login(nil, inn)
    c.ctl.serverTime = NOW + 14400
    c.ctl.advance(1)
    c.ctl.serverTime = 0
    c.ctl.fire("PLAYER_LOGOUT")
    T.eq(c.db.clock.lastLogout, 0)
    local again = login({ AzerothAquariumDB = c.db }, inn, true)
    again.ctl.serverTime = NOW + 14400
    again.ctl.advance(1)
    T.eq(again.db.rested.centiHours, 500)
    again.ctl.serverTime = NOW + 14544
    again.ctl.advance(1)
    T.eq(again.db.rested.centiHours, 501)
    again.ctl.serverTime = 0
    again.ctl.fire("PLAYER_LOGOUT")
    local later = login({ AzerothAquariumDB = again.db }, function(ctl) ctl.serverTime = NOW + 86400 end)
    T.eq(later.db.rested.centiHours, 501, "unknown logout cannot earn time away")
  end)
end)

T.describe("Levels earned at login", function()
  local function rankAtLogin(lastLogout)
    local db = dofile("fixtures/saves/schema6.lua")
    db.clock.lastLogout = lastLogout
    local char = { schema = 3, credit = { fishing = 1, fishingBest = 35, feats = {} } }
    return login({ AzerothAquariumDB = db, AzerothAquariumCharDB = char }, function(ctl)
      ctl.professions = { indices = { [4] = 7 }, info = { [7] = { "Fishing", 1, 135 } } }
    end)
  end

  T.it("announces the migrated levels before a new Fishing level", function()
    local c = rankAtLogin(NOW)
    T.eq(c.db.keeper.level, 17)
    T.deepEq({ c.heard[1], c.heard[2] }, { { "levels", 6, 16, 399 }, { "levels", 1, 17, 399 } })
  end)

  T.it("includes the initial rank award in the ledger even without a prior logout", function()
    local c = rankAtLogin(0)
    T.deepEq(c.ns.Living.Ledger()[2], { kind = "offers", args = { levels = { 5, 10, 15 } } })
    T.deepEq(c.ns.Living.Ledger()[3], { kind = "points", args = { count = 13 } })
  end)
end)

T.describe("The first trustworthy reading", function()
  T.it("does not count a jump from before the last online second as time in an inn", function()
    local db = login().db
    db.clock.restThrough = NOW + 1
    local again = login({ AzerothAquariumDB = db }, inn, true)
    again.ctl.serverTime = NOW + 1 + 14400
    again.ctl.advance(1)
    T.eq(again.db.rested.centiHours, 400)
    again.ctl.serverTime = NOW + 1 + 14400 + 144
    again.ctl.advance(1)
    T.eq(again.db.rested.centiHours, 401)
  end)
end)

T.describe("The waiting choices after login", function()
  T.it("refreshes observers after the ledger, then offers the next choice inside its catch", function()
    local db = login().db
    db.clock.lastLogout = NOW
    local env, ctl = W.new()
    ctl.serverTime, ctl.untilReset, ctl.untilWeek = NOW, 3200, 3200
    local ns = W.boot(env, { AzerothAquariumDB = db })
    ns.Keeper.add(ns.game.db.keeper, 2114) -- one short of Keeper 10
    local seen = {}
    ns.bus:On("LIVING_LEDGER", function() seen[#seen + 1] = "ledger" end)
    ns.bus:On("LIVING_CHANGED", function() seen[#seen + 1] = ns.Living.View().keeper.waiting end)
    ctl.fire("PLAYER_ENTERING_WORLD", true, false)
    T.deepEq(seen, { "ledger", { 5 } })
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = 6455, qty = 1 })
    T.deepEq(seen[3], { 5, 10 })
  end)
end)

T.describe("A waiting choice at login", function()
  T.it("refreshes a repaired choice without listing it as a new one", function()
    local db = login().db
    db.clock.lastLogout = NOW
    db.keeper.level, db.keeper.total = 5, 455
    db.keeper.offers[5] = { p = 500, v = "stall" }
    local env, ctl = W.new()
    ctl.serverTime, ctl.untilReset, ctl.untilWeek = NOW, 3200, 3200
    local ns = W.boot(env, { AzerothAquariumDB = db })
    local seen
    ns.bus:On("LIVING_CHANGED", function() seen = ns.Living.Path()[4].offer.k end)
    ctl.fire("PLAYER_ENTERING_WORLD", true, false)
    T.truthy(seen)
    T.deepEq(ns.Living.Ledger(), { { kind = "points", args = { count = 1 } } })
  end)
end)
