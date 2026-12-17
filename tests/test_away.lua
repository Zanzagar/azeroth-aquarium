-- K301's idle state (docs/design/idle-progression.md section 2.1) as pure logic, Sim/Away (ns.AwaySim), with the
-- numbers the owner confirmed (docs/design/owner-forks.md#decided-round3-defaults-2026-12-07): away is the AFK flag on
-- with no presence for 300 real seconds; with no plain flag read, 900 s with no presence, and that guess never opens the
-- Watch view. The clock is passed in, so every edge runs here with no client. Stub-verified only.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local env0 = W.new()
local ns = W.loadAddon(env0)
local Away = ns.AwaySim

-- The first action of a kind in a list, or nil.
local function find(actions, kind)
  for _, a in ipairs(actions) do if a.kind == kind then return a end end
end

T.describe("Sim/Away: the confirmed numbers", function()
  T.it("are 300 s of presence, a 900 s fallback and a trusted flag, kept out of ns.K", function()
    T.eq(Away.PRESENCE_WINDOW, 300)
    T.eq(Away.FALLBACK_IDLE, 900)
    T.eq(Away.FLAG_TRUSTED, true)
    for code in pairs(ns.K) do T.truthy(tostring(code):match("^K%d+$"), "ns.K holds K-codes only: " .. tostring(code)) end
  end)
end)

T.describe("Sim/Away: trusted mode (a plain flag read since login)", function()
  T.it("with the flag on, away begins exactly 300 s after the last presence: not at 299, at 300, still at 301", function()
    local m = Away.new({ choice = "pause", now = 1000 })
    m:Flag(false, 1000) -- the baseline read at login
    m:Flag(true, 1010)  -- /afk: the presence window still counts from the login at 1000
    T.falsy(m:IsAway(1299))
    T.eq(find(m:Tick(1299), "away"), nil)
    T.truthy(m:IsAway(1300))
    local a = find(m:Tick(1300), "away")
    T.truthy(a and a.on == true, "away begins at 1300")
    T.eq(a.why, "idle")
    T.truthy(m:IsAway(1301))
    T.eq(find(m:Tick(1301), "away"), nil, "reported once")
  end)

  T.it("a repeated read of a flag already on is not what began away: the window running out is", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(false, 0)
    m:Flag(true, 10)
    local a = find(m:Flag(true, 300), "away") -- a PLAYER_FLAGS_CHANGED for another flag, as the window runs out
    T.truthy(a and a.on == true)
    T.eq(a.why, "idle")
  end)

  T.it("a cast, a catch, movement and a tank click each keep the player present for 300 s more", function()
    for _, kind in ipairs({ "cast", "catch", "move", "click" }) do
      local m = Away.new({ choice = "pause", now = 0 })
      m:Flag(false, 0)
      m:Flag(true, 10)
      m:Presence(kind, 250)
      T.falsy(m:IsAway(549), kind .. " at 250: present until 550")
      T.truthy(m:IsAway(550), kind .. " at 250: away from 550")
    end
  end)

  T.it("presence ends away at once, and the change names its kind", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(false, 0)
    m:Flag(true, 0)
    m:Tick(300)
    local a = find(m:Presence("cast", 400), "away")
    T.truthy(a and a.on == false, "away ends")
    T.eq(a.why, "cast")
    T.falsy(m:IsAway(400))
  end)

  T.it("only those four count as presence: an unknown kind changes nothing", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(false, 0)
    m:Flag(true, 0)
    m:Presence("chat", 200)
    T.truthy(m:IsAway(300), "chat is not presence (the client's autoClearAFK clears the flag on chat instead)")
  end)

  T.it("NextDeadline is when away can begin with no event: the last presence + 300 while the flag is on", function()
    local m = Away.new({ choice = "pause", now = 1000 })
    m:Flag(false, 1000)
    T.eq(m:NextDeadline(1000), nil, "the flag is off: only an event can make the player away")
    m:Flag(true, 1100)
    T.eq(m:NextDeadline(1100), 1300)
    m:Presence("move", 1200)
    T.eq(m:NextDeadline(1200), 1500)
    m:Tick(1500)
    T.eq(m:NextDeadline(1500), nil, "already away: nothing changes with time alone")
  end)

  T.it("each input's actions end with the deadline while there is one", function()
    local m = Away.new({ choice = "pause", now = 1000 })
    T.eq(find(m:Flag(false, 1000), "deadline"), nil)
    local acts = m:Flag(true, 1100)
    T.eq(acts[#acts].kind, "deadline")
    T.eq(acts[#acts].at, 1300)
    acts = m:Presence("click", 1250)
    T.eq(acts[#acts].kind, "deadline")
    T.eq(acts[#acts].at, 1550)
    T.eq(find(m:Tick(1550), "deadline"), nil, "away: no deadline")
  end)

  T.it("NextDeadline asked late, before the Tick, is the deadline already passed, so the caller ticks at once", function()
    local m = Away.new({ choice = "pause", now = 1000 })
    m:Flag(false, 1000)
    m:Flag(true, 1000)
    T.eq(m:NextDeadline(1400), 1300, "overdue: the timer fired late")
  end)

  T.it("numbers each AFK spell and says which mode each away change came from", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(false, 0)
    m:Flag(true, 0)
    local a = find(m:Tick(300), "away")
    T.eq(a.spell, 1)
    T.eq(a.mode, "trusted")
    local off = find(m:Presence("move", 310), "away")
    T.eq(off.spell, 1, "the spell that ended")
    T.eq(find(m:Tick(610), "away").spell, 2)
  end)
end)

T.describe("Sim/Away: a secret or unreadable read", function()
  T.it("keeps the last plain answer: the flag stays on, or stays off", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(false, 0)
    m:Flag(true, 10)
    m:Flag(nil, 20) -- secret during chat lockdown
    T.truthy(m:IsAway(300), "still on")
    local m2 = Away.new({ choice = "pause", now = 0 })
    m2:Flag(false, 0)
    m2:Flag(nil, 20)
    T.falsy(m2:IsAway(1000), "still off, and still trusted: no 900 s guess after a plain read")
    T.eq(m2:Mode(), "trusted")
  end)
end)

T.describe("Sim/Away: the fallback (no plain flag read, or FLAG_TRUSTED false)", function()
  T.it("with no plain read since login, away begins after 900 s with no presence: not at 899, at 900", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(nil, 0) -- the login read was secret, or the client has no flag API
    T.eq(m:Mode(), "fallback")
    T.falsy(m:IsAway(899))
    T.eq(find(m:Tick(899), "away"), nil)
    local a = find(m:Tick(900), "away")
    T.truthy(a and a.on == true, "away begins at 900")
    T.eq(a.mode, "fallback")
    T.eq(a.why, "idle")
  end)

  T.it("NextDeadline is the last presence + 900, and presence restarts it", function()
    local m = Away.new({ choice = "pause", now = 100 })
    T.eq(m:NextDeadline(100), 1000)
    m:Presence("catch", 400)
    T.eq(m:NextDeadline(400), 1300)
    T.falsy(m:IsAway(1299))
    T.truthy(m:IsAway(1300))
  end)

  T.it("FLAG_TRUSTED false (after a failed P33) ignores plain reads: 900 s, whether the flag is on or off", function()
    Away.FLAG_TRUSTED = false
    local ok, err = pcall(function()
      local m = Away.new({ choice = "watch", now = 0 })
      m:Flag(false, 0)
      m:Flag(true, 10)
      T.eq(m:Mode(), "fallback")
      T.falsy(m:IsAway(300), "the flag is not trusted")
      T.falsy(m:IsAway(899))
      T.truthy(m:IsAway(900))
      local m2 = Away.new({ choice = "watch", now = 0 })
      m2:Flag(false, 0)
      T.truthy(m2:IsAway(900), "the flag off does not keep the player present either")
    end)
    Away.FLAG_TRUSTED = true
    assert(ok, err)
  end)
end)

-- Under Keep watch, with the login read plain and off, so a later flag starts a live AFK spell.
local function watching(now)
  local m = Away.new({ choice = "watch", now = now or 0 })
  m:Flag(false, now or 0)
  return m
end

T.describe("Sim/Away: Keep watch opens the view", function()
  T.it("opens once per AFK spell, at the moment away begins", function()
    local m = watching(0)
    T.eq(find(m:Flag(true, 10), "open"), nil, "the flag alone: the player was present 10 s ago")
    T.eq(find(m:Tick(299), "open"), nil)
    local o = find(m:Tick(300), "open")
    T.truthy(o, "opens at the away transition")
    T.eq(o.reason, "away")
    T.eq(find(m:Tick(301), "open"), nil, "once")
    T.eq(find(m:Flag(true, 400), "open"), nil, "a repeated flag read does not open it again")
  end)

  T.it("opens at once when the flag sets after 300 s with no presence", function()
    local m = watching(0)
    local acts = m:Flag(true, 400)
    T.truthy(find(acts, "away").on)
    T.eq(find(acts, "away").why, "flag", "the flag turning on began it")
    T.eq(find(acts, "open").reason, "away")
  end)

  T.it("a new AFK spell opens it again", function()
    local m = watching(0)
    m:Flag(true, 0)
    T.truthy(find(m:Tick(300), "open"))
    m:Presence("cast", 310) -- fishing with /afk on: present again, the view closes
    T.truthy(find(m:Tick(610), "open"), "away again, a new spell")
  end)

  T.it("under Pause the tank, nothing ever opens", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(false, 0)
    m:Flag(true, 10)
    T.truthy(find(m:Tick(300), "away"), "the player is away all the same")
    for _, t in ipairs({ 301, 600, 6000 }) do T.eq(find(m:Tick(t), "open"), nil) end
  end)

  T.it("a fallback away never opens it, even under Keep watch", function()
    local m = Away.new({ choice = "watch", now = 0 }) -- no plain read yet
    local acts = m:Tick(900)
    T.truthy(find(acts, "away"), "away by the 900 s guess")
    T.eq(find(acts, "open"), nil, "a guess must not cover the screen")
    Away.FLAG_TRUSTED = false
    local ok, err = pcall(function()
      local m2 = watching(0)
      m2:Flag(true, 10)
      local acts2 = m2:Tick(900)
      T.truthy(find(acts2, "away"))
      T.eq(find(acts2, "open"), nil, "nor after a failed P33")
    end)
    Away.FLAG_TRUSTED = true
    assert(ok, err)
  end)
end)

T.describe("Sim/Away: the baseline (the first flag read after login or /reload)", function()
  T.it("a flag already on at the first read never opens the view, however long it stays on", function()
    local m = Away.new({ choice = "watch", now = 0 })
    T.eq(find(m:Flag(true, 0), "open"), nil, "the baseline read")
    local acts = m:Tick(300)
    T.truthy(find(acts, "away"), "the tank still pauses")
    T.eq(find(acts, "open"), nil, "but nothing opens")
    T.eq(find(m:Tick(3000), "open"), nil)
    T.eq(find(m:Flag(true, 3100), "open"), nil, "a later read of the same flag is not a new spell")
  end)

  T.it("once the flag clears, the next AFK spell opens it", function()
    local m = Away.new({ choice = "watch", now = 0 })
    m:Flag(true, 0)
    m:Flag(false, 100) -- back at the keyboard (autoClearAFK)
    m:Flag(true, 200)
    T.truthy(find(m:Tick(300), "open"), "a live spell")
  end)

  T.it("presence after the reload also ends the baseline: the next away is a live spell", function()
    local m = Away.new({ choice = "watch", now = 0 })
    m:Flag(true, 0) -- /afk survived the /reload
    m:Presence("cast", 100) -- still fishing with /afk on
    T.truthy(find(m:Tick(400), "open"), "idle 300 s after the cast")
  end)

  T.it("after a secret first read, the first plain read is the baseline", function()
    local m = Away.new({ choice = "watch", now = 0 })
    m:Flag(nil, 0)
    T.eq(find(m:Flag(true, 50), "open"), nil)
    T.eq(find(m:Tick(300), "open"), nil, "the flag was found on, not seen turning on")
  end)
end)

-- A Keep watch machine whose view the AFK spell opened at 300.
local function opened()
  local m = watching(0)
  m:Flag(true, 0)
  assert(find(m:Tick(300), "open"), "the view was requested")
  m:WatchOpened("afk", 300) -- the window actually opened
  return m
end

T.describe("Sim/Away: what closes the view (ui-style.md row 36)", function()
  T.it("movement, a cast and a catch close it, naming the cause, and end the spell", function()
    for _, kind in ipairs({ "move", "cast", "catch" }) do
      local m = opened()
      local acts = m:Presence(kind, 400)
      local c = find(acts, "close")
      T.truthy(c, kind .. " closes it")
      T.eq(c.reason, kind)
      T.eq(find(acts, "away").on, false)
      T.falsy(m:IsIdle(400), kind)
    end
  end)

  T.it("a tank click is presence, but it leaves the view open, and the player idle while it is up", function()
    local m = opened()
    local acts = m:Presence("click", 400)
    T.eq(find(acts, "close"), nil)
    T.eq(find(acts, "away").on, false)
    T.falsy(m:IsAway(400))
    T.truthy(m:IsIdle(400), "idle while the Watch view is up (idle-progression.md section 2.1)")
  end)

  T.it("the flag clearing closes it and ends the spell", function()
    local m = opened()
    local acts = m:Flag(false, 400)
    T.eq(find(acts, "close").reason, "flag")
    T.eq(find(acts, "away").on, false)
    T.falsy(m:IsIdle(400))
  end)

  T.it("sends no close while the view is shut", function()
    local m = watching(0)
    T.eq(find(m:Presence("move", 10), "close"), nil)
    m:Flag(true, 20)
    T.eq(find(m:Flag(false, 30), "close"), nil)
    local p = Away.new({ choice = "pause", now = 0 })
    p:Flag(false, 0)
    p:Flag(true, 0)
    p:Tick(300)
    T.eq(find(p:Presence("move", 400), "close"), nil, "under Pause nothing opened, so nothing closes")
  end)
end)

T.describe("Sim/Away: combat and instances", function()
  for _, case in ipairs({ { "combat", "Combat" }, { "an instance", "Instance" } }) do
    local name, input = case[1], case[2]
    local reason = input:lower()

    T.it(name .. " closes the view, and leaving it reopens the view while the player is still away", function()
      local m = opened()
      local c = find(m[input](m, true, 400), "close")
      T.truthy(c, "closed")
      T.eq(c.reason, reason)
      T.truthy(m:IsAway(400), "still away: " .. name .. " is not presence")
      local o = find(m[input](m, false, 500), "open")
      T.truthy(o, "opens again")
      T.eq(o.reason, reason)
    end)

    T.it("an AFK spell that begins in " .. name .. " opens the view once it is left", function()
      local m = watching(0)
      m:Flag(true, 0)
      m[input](m, true, 100)
      local acts = m:Tick(300)
      T.truthy(find(acts, "away"), "away begins")
      T.eq(find(acts, "open"), nil, "never in " .. name)
      T.truthy(find(m[input](m, false, 350), "open"), "opens on leaving " .. name)
    end)

    T.it("leaving " .. name .. " after the spell ended opens nothing", function()
      local m = opened()
      m[input](m, true, 400)
      m:Presence("cast", 450) -- the spell ends during " .. name
      T.eq(find(m[input](m, false, 500), "open"), nil)
    end)

    T.it("a repeated report of being out of " .. name .. " opens nothing", function()
      local m = Away.new({ choice = "pause", now = 0 })
      m:Flag(false, 0)
      m:Flag(true, 0)
      m:Tick(300) -- away under Pause: nothing opens
      m:SetChoice("watch") -- chosen in the middle of the spell
      T.eq(find(m[input](m, false, 310), "open"), nil, "not in " .. name .. " before, so not a moment to open")
    end)
  end
end)

T.describe("Sim/Away: the AFK choice", function()
  T.it("choosing Keep watch in the middle of an AFK spell opens nothing until the next spell", function()
    local m = Away.new({ choice = "pause", now = 0 })
    m:Flag(false, 0)
    m:Flag(true, 0)
    m:Tick(300)
    T.deepEq(m:SetChoice("watch"), {}, "no actions")
    T.eq(m:Choice(), "watch")
    T.eq(find(m:Tick(400), "open"), nil)
    m:Presence("cast", 500)
    T.truthy(find(m:Tick(800), "open"), "the next spell opens it")
  end)

  T.it("choosing Pause stops Keep watch from reopening the view after combat", function()
    local m = opened()
    m:Combat(true, 400)
    m:SetChoice("pause")
    T.eq(find(m:Combat(false, 500), "open"), nil)
  end)

  T.it("anything but watch means pause", function()
    T.eq(Away.new({ choice = "Watch", now = 0 }):Choice(), "pause")
    T.eq(Away.new({ now = 0 }):Choice(), "pause")
    local m = Away.new({ choice = "watch", now = 0 })
    m:SetChoice("loud")
    T.eq(m:Choice(), "pause")
  end)
end)

T.describe("Sim/Away: the player's own opens and closes (WatchOpened, WatchClosed)", function()
  for _, how in ipairs({ "escape", "lantern", "close", "slash" }) do
    T.it("a close by " .. how .. " in an AFK spell stops the view reopening until the spell ends", function()
      local m = opened()
      m:WatchClosed(how, 310)
      T.truthy(m:IsAway(310), "the tank stays paused")
      m:Combat(true, 320)
      T.eq(find(m:Combat(false, 330), "open"), nil, "no reopen after combat")
      m:Instance(true, 340)
      T.eq(find(m:Instance(false, 350), "open"), nil, "nor after an instance")
      m:Presence("move", 360) -- back at the keyboard: the spell ends
      T.truthy(find(m:Tick(660), "open"), "a new spell opens it again")
    end)
  end

  T.it("any other close (the window shut for another reason) does not stop the reopen after combat", function()
    local m = opened()
    m:WatchClosed("afk", 310)
    m:Combat(true, 320)
    T.truthy(find(m:Combat(false, 330), "open"))
  end)

  -- A close can be what finds the spell begun: the window may hold a close back during a loading screen (UI/TankWindow.lua),
  -- and the timer that begins the spell may run late.
  T.it("a close that finds an AFK spell begun asks for no open, whoever closed the view", function()
    for _, how in ipairs({ "client", "escape", "slash" }) do
      local m = watching(0)
      m:Flag(true, 0)
      m:WatchOpened("slash", 290)
      m:Combat(true, 295) -- asks for a close, which the window holds back
      m:Combat(false, 296)
      local acts = m:WatchClosed(how, 301)
      T.eq((find(acts, "away") or {}).on, true, how .. ": the spell has begun")
      T.eq(find(acts, "open"), nil, how)
    end
  end)

  T.it("a view opened by hand makes the player idle; movement closes it", function()
    local m = watching(0)
    m:WatchOpened("lantern", 50)
    T.falsy(m:IsAway(50))
    T.truthy(m:IsIdle(50), "idle while the view is up")
    T.eq(find(m:Presence("move", 60), "close").reason, "move")
    T.falsy(m:IsIdle(60))
    local p = Away.new({ choice = "pause", now = 0 })
    p:WatchOpened("slash", 10)
    T.eq(find(p:Combat(true, 20), "close").reason, "combat", "under Pause too, a view opened by hand closes in combat")
  end)

  T.it("closing a hand-opened view while present does not stop the next spell's open", function()
    local m = watching(0)
    m:WatchOpened("slash", 10)
    m:WatchClosed("escape", 20)
    m:Flag(true, 30)
    T.truthy(find(m:Tick(300), "open"), "the next spell is not the one the player closed it in")
  end)

  T.it("an AFK open the window confirms is still one open: no second open, and the closes still come", function()
    local m = opened()
    m:WatchOpened("afk", 300) -- the window reports the open it was told to make
    T.eq(find(m:Tick(400), "open"), nil)
    T.eq(find(m:Presence("catch", 410), "close").reason, "catch")
  end)
end)

T.describe("Sim/Away: what the evidence reads", function()
  T.it("LastPresence gives the last presence's time and kind; the login counts until one comes", function()
    local m = Away.new({ choice = "pause", now = 100 })
    local t, kind = m:LastPresence()
    T.eq(t, 100)
    T.eq(kind, "login")
    m:Presence("cast", 150)
    t, kind = m:LastPresence()
    T.eq(t, 150)
    T.eq(kind, "cast")
    m:Presence("chat", 160)
    t, kind = m:LastPresence()
    T.eq(t, 150, "not presence")
    T.eq(kind, "cast")
  end)

  T.it("Spell gives the AFK spell's number, and its start while it lasts", function()
    local m = watching(0)
    m:Flag(true, 0)
    local n, start = m:Spell()
    T.eq(n, 0)
    T.eq(start, nil)
    m:Tick(300)
    n, start = m:Spell()
    T.eq(n, 1)
    T.eq(start, 300)
    m:Presence("move", 400)
    n, start = m:Spell()
    T.eq(n, 1)
    T.eq(start, nil, "over")
  end)
end)

-- Adapters/Away through the stub client. The AFK APIs are stubbed per test with ctl.api (each exists in the Forever dump,
-- tools/forever_globals.lua), shaped as the client's own docs describe them (ForeverAPI d7ba56e): UnitIsAFK(unit) ->
-- bool, secret during chat lockdown (docs/systems/Unit.md:1345-1354); IsChatAFK() -> bool (docs/globals-undocumented.md:979);
-- IsInInstance() -> bool, string (docs/systems/Instance.md:135-142); IsResting() -> bool (docs/systems/PlayerScript.md:
-- 1519-1526); C_CVar.GetCVar(name) -> string? (docs/systems/CVarScripts.md:31-37), autoClearAFK defaulting to "1"
-- (docs/cvars.md:82); InCombatLockdown is undocumented (docs/globals-undocumented.md:962). A secret is a sentinel that
-- the test's issecretvalue recognises.
local SECRET = setmetatable({}, { __tostring = function() return "SECRET" end })

local function client(saved)
  local env, ctl = W.new()
  local st = { afk = false, chatAfk = false, instance = false, itype = "none", combat = false, resting = false, cvar = "1" }
  ctl.api("UnitIsAFK", function(unit) if unit == "player" then return st.afk end return false end)
  ctl.api("IsChatAFK", function() return st.chatAfk end)
  ctl.api("IsInInstance", function() return st.instance, st.itype end)
  ctl.api("InCombatLockdown", function() return st.combat end)
  ctl.api("IsResting", function() return st.resting end)
  ctl.api("C_CVar.GetCVar", function(name) if name == "autoClearAFK" then return st.cvar end end)
  env.issecretvalue = function(v) return v == SECRET end
  local ns2 = W.boot(env, saved)
  return env, ctl, ns2, st
end

local function afk(env) return env.AzerothAquariumDB.capture.afk end
local function records(env, e)
  local out = {}
  for _, r in ipairs(afk(env)) do if r.e == e then out[#out + 1] = r end end
  return out
end
local function flagsChanged(ctl, st, value, unit)
  st.afk = value
  ctl.fire("PLAYER_FLAGS_CHANGED", unit or "player")
end

T.describe("Adapters/Away: ns.Away and the login", function()
  T.it("boots with the saved choice, present, and records the login read and the autoClearAFK CVar (P33)", function()
    local env, ctl, ns2 = client({ AzerothAquariumDB = { schema = 4, settings = { afk = "watch", sound = true },
      export = { seq = 0 }, capture = { enabled = true, afk = {} } } })
    T.eq(ns2.Away.Choice(), "watch")
    T.eq(ns2.Away.IsAway(), false)
    T.eq(ns2.Away.IsIdle(), false)
    local cvar = records(env, "cvar")
    T.eq(#cvar, 1)
    T.eq(cvar[1].autoClearAFK, "1")
    local f = records(env, "flag")
    T.eq(#f, 1, "the login read")
    T.eq(f[1].v, false)
    T.eq(f[1].chat, false)
    T.eq(f[1].combat, false)
    T.eq(f[1].since, 0)
    T.eq(f[1].pk, "login")
    T.eq(f[1].login, true)
    T.eq(f[1].t, ctl.clock)
    T.eq(f[1].ts, ctl.serverTime)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a first login takes Pause, the default", function()
    local _, _, ns2 = client()
    T.eq(ns2.Away.Choice(), "pause")
  end)
end)

T.describe("Adapters/Away: the AFK flag (P33)", function()
  -- Giving the timer and event the same source hides a missed movement clear in P33.
  T.it("distinguishes a player flag event from a timer read on the same frame", function()
    local function sample(event)
      local env, ctl, _, st = client()
      flagsChanged(ctl, st, true)
      ctl.clock = 1300
      st.afk = false
      if event then ctl.fire("PLAYER_FLAGS_CHANGED", "player") end
      ctl.advance(0)
      local f = records(env, "flag")
      T.eq(#f, 3, "a new sample at the deadline")
      T.eq(f[3].t, 1300)
      T.eq(f[3].v, false)
      return f[3].source
    end
    T.eq(sample(true), "PLAYER_FLAGS_CHANGED")
    T.eq(sample(false), "timer")
  end)

  -- A blocker refresh is not evidence of PLAYER_FLAGS_CHANGED either.
  T.it("labels reads at login, combat end and world entry", function()
    local env, ctl, _, st = client()
    flagsChanged(ctl, st, true)
    ctl.advance(300)
    ctl.fire("PLAYER_REGEN_DISABLED")
    ctl.fire("PLAYER_REGEN_ENABLED")
    ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    local f = records(env, "flag")
    T.eq(f[1].source, "PLAYER_LOGIN")
    T.eq(f[4].source, "PLAYER_REGEN_ENABLED")
    T.eq(f[5].source, "PLAYER_ENTERING_WORLD")
  end)

  T.it("a PLAYER_FLAGS_CHANGED for player with the flag on, then 300 s with no presence: away, with no event at 300", function()
    local env, ctl, ns2, st = client()
    local seen = {}
    ns2.Away.Subscribe(function(a) seen[#seen + 1] = a end)
    ctl.advance(10)
    flagsChanged(ctl, st, true)
    local f = records(env, "flag")
    T.eq(#f, 2)
    T.eq(f[2].v, true)
    T.eq(f[2].since, 10)
    T.eq(f[2].login, nil)
    ctl.advance(289)
    T.eq(ns2.Away.IsAway(), false, "at 299 s")
    T.eq(#records(env, "away"), 0)
    ctl.advance(1)
    T.eq(ns2.Away.IsAway(), true, "at 300 s, from the timer alone")
    local a = records(env, "away")
    T.eq(#a, 1)
    T.eq(a[1].on, true)
    T.eq(a[1].why, "idle")
    T.eq(a[1].spell, 1)
    T.eq(a[1].mode, "trusted")
    T.eq(a[1].t, ctl.clock)
    T.eq(#seen, 1)
    T.eq(seen[1].kind, "away")
    T.eq(seen[1].on, true)
    T.eq(#ctl.errors, 0)
  end)

  T.it("acts only on PLAYER_FLAGS_CHANGED for player: the event fires for other units too", function()
    local env, ctl, ns2, st = client()
    flagsChanged(ctl, st, true, "party1")
    T.eq(#records(env, "flag"), 1, "only the login read")
    ctl.advance(300)
    T.eq(ns2.Away.IsAway(), false, "the party member's flag was never read as ours")
  end)

  T.it("a secret read is recorded as <secret> and keeps the last plain answer", function()
    local env, ctl, ns2, st = client()
    flagsChanged(ctl, st, true)
    flagsChanged(ctl, st, SECRET)
    local f = records(env, "flag")
    T.eq(f[3].v, "<secret>")
    ctl.advance(300)
    T.eq(ns2.Away.IsAway(), true, "the flag stays on")
  end)
end)

-- A Keep watch client whose player went AFK at 1000 (the stub's login time), so the view opens at 1300.
local function keepWatch()
  local env, ctl, ns2, st = client({ AzerothAquariumDB = { schema = 4, settings = { afk = "watch", sound = true },
    export = { seq = 0 }, capture = { enabled = true, afk = {} } } })
  local seen = {}
  ns2.Away.Subscribe(function(a) seen[#seen + 1] = a end)
  flagsChanged(ctl, st, true)
  ctl.advance(300)
  assert(seen[#seen] and seen[#seen].kind == "open", "the view opened")
  return env, ctl, ns2, st, seen
end

local function last(seen, kind)
  for i = #seen, 1, -1 do if seen[i].kind == kind then return seen[i] end end
end

T.describe("Adapters/Away: presence", function()
  local cases = {
    { "PLAYER_STARTED_MOVING", "move", function(ctl) ctl.fire("PLAYER_STARTED_MOVING") end },
    { "UNIT_SPELLCAST_SENT for player", "cast", function(ctl) ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620) end },
    { "the bus's CATCH_CONFIRMED", "catch", function(_, ns2) ns2.bus:Emit("CATCH_CONFIRMED", { itemID = 6291, qty = 1 }) end },
  }
  for _, case in ipairs(cases) do
    T.it(case[1] .. " is presence " .. case[2] .. ": it ends away and closes the view", function()
      local env, ctl, ns2, _, seen = keepWatch()
      ctl.advance(5)
      case[3](ctl, ns2)
      T.eq(ns2.Away.IsAway(), false)
      T.eq(last(seen, "close").reason, case[2])
      local a = records(env, "away")
      T.eq(a[#a].on, false)
      T.eq(a[#a].why, case[2])
      T.eq(#ctl.errors, 0)
    end)
  end

  T.it("ns.Away.Presence('click') is presence that leaves the view up, so the player stays idle", function()
    local _, _, ns2, _, seen = keepWatch()
    ns2.Away.Presence("click")
    T.eq(ns2.Away.IsAway(), false)
    T.eq(ns2.Away.IsIdle(), true)
    T.eq(last(seen, "close"), nil)
  end)
end)

T.describe("Adapters/Away: combat and instances", function()
  T.it("PLAYER_REGEN_DISABLED closes the view and PLAYER_REGEN_ENABLED reopens it while the player is still away", function()
    local _, ctl, _, st, seen = keepWatch()
    st.combat = true
    ctl.fire("PLAYER_REGEN_DISABLED")
    T.eq(seen[#seen].kind, "close")
    T.eq(seen[#seen].reason, "combat")
    st.combat = false
    ctl.fire("PLAYER_REGEN_ENABLED")
    T.eq(seen[#seen].kind, "open")
    T.eq(seen[#seen].reason, "combat")
  end)

  T.it("PLAYER_ENTERING_WORLD reads IsInInstance: entering one closes the view, leaving one reopens it", function()
    local _, ctl, _, st, seen = keepWatch()
    st.instance, st.itype = true, "party"
    ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    T.eq(seen[#seen].reason, "instance")
    T.eq(seen[#seen].kind, "close")
    st.instance, st.itype = false, "none"
    ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    T.eq(seen[#seen].kind, "open")
  end)

  T.it("a login in combat or in an instance opens nothing until it is left", function()
    local env, ctl = W.new()
    local st = { afk = false, combat = true }
    ctl.api("UnitIsAFK", function() return st.afk end)
    ctl.api("InCombatLockdown", function() return st.combat end)
    ctl.api("IsInInstance", function() return false, "none" end)
    local ns2 = W.boot(env, { AzerothAquariumDB = { schema = 4, settings = { afk = "watch", sound = true } } })
    local seen = {}
    ns2.Away.Subscribe(function(a) seen[#seen + 1] = a end)
    flagsChanged(ctl, st, true)
    ctl.advance(300)
    T.eq(last(seen, "open"), nil, "in combat since the login")
    st.combat = false
    ctl.fire("PLAYER_REGEN_ENABLED")
    T.truthy(last(seen, "open"), "opens once combat ends")
  end)
end)

T.describe("Adapters/Away: the login and /reload baseline", function()
  T.it("a flag already on at login (it survives a /reload) opens nothing, even 300 s later", function()
    local env, ctl = W.new()
    ctl.api("UnitIsAFK", function() return true end)
    local ns2 = W.boot(env, { AzerothAquariumDB = { schema = 4, settings = { afk = "watch", sound = true } } })
    local seen = {}
    ns2.Away.Subscribe(function(a) seen[#seen + 1] = a end)
    ctl.fire("PLAYER_ENTERING_WORLD", false, true) -- the reload's PLAYER_ENTERING_WORLD
    ctl.advance(600)
    T.eq(ns2.Away.IsAway(), true, "the tank pauses")
    T.eq(last(seen, "open"), nil, "but the view never opens")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("Adapters/Away: the view's reports", function()
  T.it("WatchOpened makes the player idle; a close by Escape in the spell stops the reopen after combat", function()
    local _, ctl, ns2, st, seen = keepWatch()
    local before = #seen
    ns2.Away.WatchClosed("escape")
    st.combat = true
    ctl.fire("PLAYER_REGEN_DISABLED")
    st.combat = false
    ctl.fire("PLAYER_REGEN_ENABLED")
    T.eq(#seen, before, "nothing reopens in the spell the player closed it in")
    local _, _, ns3 = client()
    ns3.Away.WatchOpened("lantern")
    T.eq(ns3.Away.IsIdle(), true)
    T.eq(ns3.Away.IsAway(), false)
  end)
end)

T.describe("Adapters/Away: the AFK logout (P34)", function()
  T.it("records PLAYER_CAMPING and PLAYER_LOGOUT with the spell's age, resting, zone and map", function()
    local env, ctl, _, st = keepWatch() -- away since 1300
    st.resting = true
    ctl.zone = { real = "Test Inn Zone", sub = "", map = 990701 }
    ctl.advance(100)
    ctl.fire("PLAYER_CAMPING")
    ctl.advance(20)
    ctl.fire("PLAYER_LOGOUT")
    local c = records(env, "camping")[1]
    T.eq(c.away, true)
    T.eq(c.spellAge, 100)
    T.eq(c.resting, true)
    T.eq(c.zone, "Test Inn Zone")
    T.eq(c.map, 990701)
    T.eq(c.t, 1400)
    local l = records(env, "logout")[1]
    T.eq(l.away, true)
    T.eq(l.spellAge, 120)
    T.eq(l.resting, true)
    T.eq(l.zone, "Test Inn Zone")
    T.eq(l.map, 990701)
    T.eq(l.t, 1420)
    T.eq(l.ts, ctl.serverTime)
  end)

  T.it("a logout while present records away = false and no spell age", function()
    local env, ctl = client()
    ctl.fire("PLAYER_LOGOUT")
    local l = records(env, "logout")[1]
    T.eq(l.away, false)
    T.eq(l.spellAge, nil)
  end)
end)

T.describe("Adapters/Away: the evidence store", function()
  -- Trusting # on a sparse table lets login jump ahead of older records or leave rows past the cap.
  T.it("appends to sparse saved evidence in numeric order on the first writable record", function()
    local sparse = { [300] = { e = "later" }, [3] = { e = "earlier" } }
    local env, ctl, ns2 = client({ AzerothAquariumDB = { schema = 4, capture = { enabled = false, afk = sparse } } })
    T.deepEq(afk(env), { [300] = { e = "later" }, [3] = { e = "earlier" } })
    ctl.slash("capture on")
    ns2.Away.Record({ e = "new" })
    T.deepEq(afk(env), { { e = "earlier" }, { e = "later" }, { e = "new" } })
  end)

  T.it("the 200 new records evict a saved row beyond the first hole", function()
    local env, _, ns2 = client({ AzerothAquariumDB = { schema = 4,
      capture = { afk = { [300] = { e = "old" } } } } })
    for i = 1, 200 do ns2.Away.Record({ e = "new", i = i }) end
    T.eq(afk(env)[300], nil)
    T.eq(afk(env)[1].i, 1)
    T.eq(afk(env)[200].i, 200)
  end)

  T.it("capture.afk keeps the newest 200 records", function()
    local env, ctl, _, st = client()
    for i = 1, 250 do flagsChanged(ctl, st, i % 2 == 0) end
    local list = afk(env)
    T.eq(#list, 200)
    T.eq(list[200].e, "flag")
    T.eq(list[200].v, true, "the 250th read, the newest")
    T.eq(list[1].v, false, "the oldest kept: the 51st read (two login records and 50 reads went first)")
  end)

  T.it("a read-only boot (a newer addon's save) writes nothing, whatever happens", function()
    local function save()
      return { schema = 5, settings = { afk = "watch", sound = true }, capture = { enabled = true, afk = {} } }
    end
    local saved = save()
    local env, ctl, ns2, st = client({ AzerothAquariumDB = saved })
    T.truthy(ns2.readOnly)
    flagsChanged(ctl, st, true)
    ctl.advance(400)
    ctl.fire("PLAYER_STARTED_MOVING")
    ctl.fire("PLAYER_CAMPING")
    ctl.fire("PLAYER_LOGOUT")
    T.truthy(ns2.Away.SetChoice("pause"), "the choice changes for this session")
    T.eq(ns2.Away.Choice(), "pause")
    T.deepEq(saved, save(), "nothing written into it")
    T.eq(env.AzerothAquariumDB, saved)
    T.eq(#ctl.errors, 0)
  end)

  T.it("replaces a capture.afk that something damaged during the session", function()
    local env, ctl, _, st = client()
    env.AzerothAquariumDB.capture.afk = "damaged"
    flagsChanged(ctl, st, true)
    T.eq(#afk(env), 1)
    T.eq(afk(env)[1].e, "flag")
  end)

  T.it("records nothing while the capture is off", function()
    local env, ctl, _, st = client({ AzerothAquariumDB = { schema = 4, capture = { enabled = false, afk = {} } } })
    flagsChanged(ctl, st, true)
    ctl.advance(300)
    ctl.fire("PLAYER_LOGOUT")
    T.deepEq(afk(env), {})
  end)

  T.it("/aquarium capture counts the AFK records, and /aquarium capture clear empties them", function()
    local env, ctl, _, st = client()
    flagsChanged(ctl, st, true)
    ctl.slash("capture")
    T.truthy(ctl.printed[#ctl.printed]:find("3 AFK records", 1, true), ctl.printed[#ctl.printed])
    ctl.slash("capture clear")
    T.deepEq(afk(env), {})
    T.truthy(ctl.printed[#ctl.printed]:find("0 AFK records", 1, true), ctl.printed[#ctl.printed])
    flagsChanged(ctl, st, false)
    T.eq(#afk(env), 1, "recording goes on after a clear")
  end)
end)

T.describe("Adapters/Away: the choice", function()
  T.it("SetChoice saves the choice account-wide, and the next AFK spell follows it", function()
    local env, ctl, ns2, st = client()
    local seen = {}
    ns2.Away.Subscribe(function(a) seen[#seen + 1] = a end)
    T.truthy(ns2.Away.SetChoice("watch"))
    T.eq(env.AzerothAquariumDB.settings.afk, "watch")
    T.eq(ns2.Away.Choice(), "watch")
    flagsChanged(ctl, st, true)
    ctl.advance(300)
    T.truthy(last(seen, "open"), "Keep watch opens the view")
    T.falsy(ns2.Away.SetChoice("loud"), "neither pause nor watch")
    T.eq(env.AzerothAquariumDB.settings.afk, "watch")
    T.truthy(ns2.Away:SetChoice("pause"), "a colon call works too")
    T.eq(env.AzerothAquariumDB.settings.afk, "pause")
  end)
end)

T.describe("Adapters/Away: the timer", function()
  T.it("keeps one C_Timer.After for the next deadline, however many presences move it", function()
    local _, ctl, ns2, st = client()
    flagsChanged(ctl, st, true)
    local before = #ctl.timers
    for _ = 1, 50 do
      ctl.advance(2)
      ctl.fire("PLAYER_STARTED_MOVING")
    end
    T.eq(#ctl.timers, before, "no new timer: the pending one is earlier and reschedules when it fires")
    ctl.advance(299)
    T.eq(ns2.Away.IsAway(), false, "299 s after the last movement")
    ctl.advance(1)
    T.eq(ns2.Away.IsAway(), true)
  end)
end)

T.describe("Adapters/Away: subscribers", function()
  T.it("a failing subscriber is recorded in capture.errors and the others still hear every action", function()
    local env, ctl, ns2, st = client()
    ns2.Away.Subscribe(function() error("subscriber boom") end)
    local seen = {}
    ns2.Away.Subscribe(function(a) seen[#seen + 1] = a end)
    flagsChanged(ctl, st, true)
    ctl.advance(300)
    T.eq(#seen, 1)
    T.eq(seen[1].kind, "away")
    local e = env.AzerothAquariumDB.capture.errors[1]
    T.truthy(e and e.msg:find("subscriber boom", 1, true), "recorded")
    T.eq(e.where, "bus:AWAY_ACTION")
  end)
end)

T.describe("Adapters/Away: Record, for the Watch view's own evidence (P35: UI/TankWindow.lua)", function()
  T.it("writes a record of any kind into capture.afk with the same sanitizer, cap and guards", function()
    local env, ctl, ns2 = client()
    ns2.Away.Record({ e = "watch", t = 1000.5, open = true, how = "afk", popup = SECRET })
    local r = afk(env)[#afk(env)]
    T.eq(r.e, "watch")
    T.eq(r.open, true)
    T.eq(r.popup, "<secret>", "a secret is never stored")
    for _ = 1, 210 do ns2.Away:Record({ e = "watch" }) end
    T.eq(#afk(env), 200, "the same cap (and a colon call works too)")
    ctl.slash("capture off")
    ns2.Away.Record({ e = "watch", late = true })
    T.eq(afk(env)[200].late, nil, "nothing while the capture is off")
    local saved = { schema = 5, capture = { enabled = true, afk = {} } }
    local _, _, ns3 = client({ AzerothAquariumDB = saved })
    ns3.Away.Record({ e = "watch" })
    T.deepEq(saved.capture.afk, {}, "nothing into a newer addon's save")
  end)
end)

T.describe("Adapters/Away: reads that must not count", function()
  -- In the client a secret can be any type, a boolean included, and comparing one is an error. Here the read's value is a
  -- real true that issecretvalue calls secret: it must reach Sim/Away as no answer, never as true.
  T.it("a secret flag whose value is true is no answer: the last plain answer (off) stands", function()
    local env, ctl, ns2, st = client()
    local secretTrue = false
    env.issecretvalue = function(v) return secretTrue and v == true end
    secretTrue = true
    flagsChanged(ctl, st, true)
    T.eq(records(env, "flag")[2].v, "<secret>")
    -- Accepting the boolean by type would hide the missed secret check until a plain read.
    T.eq(ns2.Away.machine:NeedsFlag(), true)
    ctl.advance(299)
    T.eq(ns2.Away.IsAway(), false, "the secret true never counted")
    secretTrue = false
    ctl.advance(1)
    T.eq(ns2.Away.IsAway(), true, "only the plain confirmation at 300 counts")
  end)

  T.it("a UNIT_SPELLCAST_SENT for another unit is not presence, even if the unit filter is missing", function()
    local _, ctl, ns2, st = client()
    flagsChanged(ctl, st, true)
    ctl.advance(299)
    local frame = ns2.Away.frame
    frame:GetScript("OnEvent")(frame, "UNIT_SPELLCAST_SENT", "party1", "", "Cast-2", 7620)
    ctl.advance(1)
    T.eq(ns2.Away.IsAway(), true, "the party member's cast kept nobody present")
  end)

  T.it("a login inside an instance opens nothing until the instance is left", function()
    local env, ctl = W.new()
    local st = { afk = false, instance = true }
    ctl.api("UnitIsAFK", function() return st.afk end)
    ctl.api("InCombatLockdown", function() return false end)
    ctl.api("IsInInstance", function() return st.instance, st.instance and "party" or "none" end)
    local ns2 = W.boot(env, { AzerothAquariumDB = { schema = 4, settings = { afk = "watch", sound = true } } })
    local seen = {}
    ns2.Away.Subscribe(function(a) seen[#seen + 1] = a end)
    flagsChanged(ctl, st, true)
    ctl.advance(300)
    T.eq(last(seen, "open"), nil, "in an instance since the login")
    st.instance = false
    ctl.fire("PLAYER_ENTERING_WORLD", false, false)
    T.truthy(last(seen, "open"), "opens once the instance is left")
  end)
end)

-- Codex pass 1 (minor findings, both reproduced red first).
T.describe("Adapters/Away: Codex pass 1", function()
  -- Finding 1: the login queued a 900 s fallback timer before its first flag read, and a later AFK flag queued a 300 s
  -- one beside it. Counted absolutely here: no other module schedules a timer in these steps.
  T.it("never has more than one C_Timer.After pending, after a plain or a secret login read", function()
    for _, loginRead in ipairs({ false, SECRET }) do
      local env, ctl = W.new()
      local value = loginRead
      ctl.api("UnitIsAFK", function() return value end)
      env.issecretvalue = function(v) return v == SECRET end
      local ns2 = W.boot(env)
      local name = loginRead == SECRET and "secret login read" or "plain login read"
      T.truthy(#ctl.timers <= 1, name .. ": at login, " .. #ctl.timers .. " pending")
      ctl.advance(10)
      value = true
      ctl.fire("PLAYER_FLAGS_CHANGED", "player")
      T.eq(#ctl.timers, 1, name .. ": after the flag sets")
      for _ = 1, 20 do
        ctl.advance(7)
        ctl.fire("PLAYER_STARTED_MOVING")
        T.truthy(#ctl.timers <= 1, name .. ": while presence moves the deadline")
      end
      ctl.advance(299)
      T.eq(ns2.Away.IsAway(), false, name)
      ctl.advance(1)
      T.eq(ns2.Away.IsAway(), true, name .. ": away 300 s after the last movement")
      T.truthy(#ctl.timers <= 1, name .. ": after the timer fired")
    end
  end)

  -- Subtracting 1000.1 from the rounded deadline loses a fraction of a second.
  -- Bound the broken timer loop so the regression fails without hanging a replay.
  for _, delay in ipairs({ 300, 900 }) do
    T.it("a fractional start reaches the exact " .. delay .. " second deadline once", function()
      local env, ctl = W.new()
      ctl.clock = 1000.1
      local active = false
      if delay == 300 then ctl.api("UnitIsAFK", function() return active end) end
      local ns2 = W.boot(env)
      local after, zeros = env.C_Timer.After, 0
      env.C_Timer.After = function(seconds, fn)
        if seconds <= 0 then zeros = zeros + 1; return end
        after(seconds, fn)
      end
      if delay == 300 then
        active = true
        ctl.fire("PLAYER_FLAGS_CHANGED", "player")
      end
      ctl.advance(delay)
      T.eq(zeros, 0, "no immediate reschedule")
      T.eq(ns2.Away.IsAway(), true)
      T.eq(#records(env, "away"), 1)
    end)
  end

  -- The early wake-up above must never fall due in the past: a whole session in the fallback (no flag API at all) wakes
  -- every 300 s at most (Codex pass 2), at 300, 600 and 900 s, and never spins. C_Timer.After is the stub's own
  -- (tests/stubs/wow_env.lua), counted.
  T.it("with no flag API at all, away comes from the 900 s fallback by timers alone, and the timer never spins", function()
    local env, ctl = W.new()
    local scheduled = 0
    ctl.api("C_Timer.After", function(sec, fn)
      scheduled = scheduled + 1
      if scheduled > 50 then error("the timer spins") end
      ctl.timers[#ctl.timers + 1] = { due = ctl.clock + sec, fn = fn }
    end)
    local ns2 = W.boot(env) -- no UnitIsAFK: every read is no answer
    ctl.advance(899)
    T.eq(ns2.Away.IsAway(), false)
    ctl.advance(1)
    T.eq(ns2.Away.IsAway(), true, "away at 900 s")
    local a = records(env, "away")
    T.eq(#a, 1)
    T.eq(a[1].mode, "fallback")
    T.eq(scheduled, 3, "wakes at 300, 600 and 900 s")
    T.eq(#ctl.errors, 0)
  end)

  -- Codex pass 2 (minor, reproduced red first): in the fallback, the 300 s wake scheduled 900 s, and movement at 400 s then
  -- queued a 700 s timer beside it.
  T.it("in the fallback, movement after a wake adds no second pending timer, and away still comes 900 s after it", function()
    local env, ctl = W.new()
    local ns2 = W.boot(env) -- no UnitIsAFK: the fallback all session
    ctl.advance(300) -- the first wake
    T.eq(#ctl.timers, 1, "after the first wake")
    ctl.advance(100)
    ctl.fire("PLAYER_STARTED_MOVING") -- at 400 s
    T.eq(#ctl.timers, 1, "after the movement")
    for _ = 1, 8 do
      ctl.advance(100)
      T.truthy(#ctl.timers <= 1, "while waiting")
    end
    ctl.advance(99) -- 1299: 899 s after the movement
    T.eq(ns2.Away.IsAway(), false)
    ctl.advance(1)
    T.eq(ns2.Away.IsAway(), true, "900 s after the movement")
    T.eq(#ctl.errors, 0)
  end)

  -- The other cap: a presence before a fallback wake, the wake, then a plain read. The read makes away due at that
  -- presence + 300 s, which must not be earlier than the timer the wake scheduled.
  T.it("a plain read after a fallback wake adds no second pending timer, and away comes 300 s after the last presence", function()
    local env, ctl = W.new()
    local value = SECRET
    ctl.api("UnitIsAFK", function() return value end)
    env.issecretvalue = function(v) return v == SECRET end
    local ns2 = W.boot(env) -- 1000: a secret login read, so the fallback
    ctl.advance(250)
    ctl.fire("PLAYER_STARTED_MOVING") -- 1250
    ctl.advance(50) -- 1300: the first wake
    T.eq(#ctl.timers, 1, "after the wake")
    ctl.advance(50) -- 1350
    value = true
    ctl.fire("PLAYER_FLAGS_CHANGED", "player") -- the first plain read: trusted, the flag on, away due at 1550
    T.eq(#ctl.timers, 1, "after the plain read")
    ctl.advance(199)
    T.eq(ns2.Away.IsAway(), false, "at 1549")
    ctl.advance(1)
    T.eq(ns2.Away.IsAway(), true, "at 1550")
    T.eq(#ctl.errors, 0)
  end)

  -- Finding 2: a logout that comes after the away deadline but before the timer's callback recorded away = true with no
  -- spell age, because the snapshot read the machine before it caught up.
  T.it("a camping or logout snapshot taken before the timer has run catches the machine up first", function()
    for _, event in ipairs({ "PLAYER_CAMPING", "PLAYER_LOGOUT" }) do
      local env, ctl, _, st = client()
      flagsChanged(ctl, st, true) -- at 1000: away due at 1300
      ctl.clock = 1301 -- the event lands in the frame after the deadline, before the timer's callback
      ctl.fire(event)
      local a = records(env, "away")
      T.eq(#a, 1, event .. ": the away change is recorded first")
      local snap = afk(env)[#afk(env)]
      T.eq(snap.away, true, event)
      T.eq(snap.spellAge, 0, event .. ": the spell begins as the snapshot catches up")
    end
  end)
end)
