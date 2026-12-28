-- The fishing row's keys, Adapters/LineKeys (ns.LineKeys): which key casts, how this player reels, and whether the game can be heard. It
-- tells Adapters/Line.lua, and the row that goes out on the bus as LINE_ROW says it. Implements docs/design/owner-forks.md
-- #decided-line-home-2026-12-25, step 1 ("the words"), by docs/design/fishing-moment.md section 4.
-- Evidence tier: stub-verified. Whether the interact key reaches the bobber, what a gamepad says and what a macro looks like nobody has
-- seen yet (P53, P58, P63).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- The addon as the client loads it, read once, but for what the row has nothing to do with (as in tests/test_line_ears.lua).
local ASIDE = {}
for path in ([[Adapters/Export Adapters/Ticker Capture/Bench Capture/CommTest Capture/SelfTest UI/Renderer3D UI/TankBar UI/MoteView UI/CatchToast
  UI/LevelBanner UI/TripSummary UI/ResidentCard UI/Roster UI/CodexWindow UI/Compartment UI/Options]]):gmatch("%S+") do ASIDE[path .. ".lua"] = true end
local FILES = {}
for path in io.lines("AzerothAquarium/AzerothAquarium.toc") do
  path = path:gsub("\\", "/")
  if path:match("%.lua$") and not ASIDE[path] then FILES[#FILES + 1] = { path = path, chunk = assert(loadfile("AzerothAquarium/" .. path)) } end
end

local POLE = 6256 -- a Fishing Pole, class 2 and subclass 20 (docs/research/forever-fishing.md section 6)
local FISHING = 7620
local BOBBER, NPC = "GameObject-0-1-2-3-35591-00000B0B01", "Creature-0-1-2-3-990800-00000BEEF1"

-- A value that the client keeps secret. An addon may hand it on, and nothing else.
local function never() error("a secret value was used", 2) end
local SECRET = setmetatable({}, { __index = never, __newindex = never, __call = never, __concat = never, __eq = never, __lt = never,
  __le = never, __add = never, __sub = never, __mul = never, __div = never, __mod = never, __unm = never, __tostring = never })

-- Another, a number. As in the client, it is no key of a table.
local SECRET_NUMBER = 0 / 0

-- A row as one text, as tests/test_line.lua has it: "[3] Cast", two lines with " / " between them, "-" for none.
local function textOf(row)
  if not row then return "-" end
  local before = row.cap and "[" .. row.cap .. "] " or row.mouse and "(" .. row.mouse .. ") " or ""
  return before .. table.concat(row.lines, " / ")
end

-- The globals that Adapters/LineKeys.lua reads in any of these tests, for the last one of them. It may write none.
local ASKED = {}
local function watched(env)
  return setmetatable({}, { __index = function(_, name)
    ASKED[name] = true
    return env[name]
  end, __newindex = function(_, name) error("Adapters/LineKeys.lua writes the global " .. name, 2) end })
end

-- A login at 1000 with a pole in the hand, Blizzard's bars, Fishing learned and in slot 3, and "3" the key of the third button. before(c)
-- changes what the client says from the start. c.rows lists every row that went out, as { time, text }. c.isChecked: somebody asked whether a
-- secret value is one.
local function login(before)
  local env, ctl = W.new()
  local c = { env = env, ctl = ctl, rows = {} }
  ctl.clock = 1000
  ctl.items[POLE], ctl.equip[16] = { instant = { POLE, "", "", "", 0, 2, 20 } }, POLE
  env.issecretvalue = function(value)
    local is = rawequal(value, SECRET) or value ~= value
    c.isChecked = c.isChecked or is
    return is
  end
  ctl.api("InCombatLockdown", function() return false end)
  ctl.api("IsInInstance", function() return false, "none" end)
  ctl.api("C_RestrictedActions.GetAddOnRestrictionState", function() return 0 end)
  ctl.bars()
  ctl.known[FISHING], ctl.slots[3], ctl.keys = true, { "spell", FISHING }, { { "3", "ACTIONBUTTON3" } }
  if before then before(c) end
  local ns = {}
  for _, file in ipairs(FILES) do setfenv(file.chunk, file.path == "Adapters/LineKeys.lua" and watched(env) or env)("AzerothAquarium", ns) end
  c.ns, c.fire = ns, ctl.fire
  c.fire("ADDON_LOADED", "AzerothAquarium")
  ns.bus:On("LINE_ROW", function(row)
    c.row = row
    c.rows[#c.rows + 1] = { ctl.clock, textOf(row) }
  end)
  c.fire("PLAYER_LOGIN")
  return c
end

local function says(c) return textOf(c.row) end
local function to(c, at) c.ctl.advance(at - c.ctl.clock) end

-- A Fishing cast now, and its line at once.
local casts = 0
local function cast(c)
  casts = casts + 1
  local now = c.ctl.clock
  c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-" .. casts, FISHING)
  c.ctl.channel = { "Fishing", now * 1000, (now + 30) * 1000, FISHING }
  c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
end

local MOUSE, KEY = "(right) Right-click the bobber at the splash", "[F] Reel in at the splash"

-- The game's Interact Key switched on, and F for it, unless `more` changes that. The bobber lands within the first second.
local function waits(more, target)
  local c = login(function(c)
    c.ctl.cvars.SoftTargetInteract = "3"
    table.insert(c.ctl.keys, { "F", "INTERACTTARGET" })
    if more then more(c) end
  end)
  cast(c)
  to(c, 1000.5)
  if target ~= false then c.ctl.softInteract = target or BOBBER end
  c.fire("PLAYER_SOFT_INTERACT_CHANGED", nil, c.ctl.softInteract)
  to(c, 1001)
  return c
end

T.describe("The key that casts", function()
  T.it("is the key of the button that Fishing is on", function()
    local c = login()
    T.eq(says(c), "[3] Cast")
    T.eq(#c.rows, 1, "from the first row on")
    T.deepEq(c.ctl.errors, {})
  end)

  -- What the row says at the login when `before` is what the client says.
  local function first(before) return says(login(before)) end
  -- Fishing in this slot alone, a macro in another, and these bindings.
  local function at(slot, keys, more)
    return first(function(c)
      c.ctl.slots = { [slot] = { "spell", FISHING }, [9] = { "macro", 1 } }
      c.ctl.keys = keys
      if more then more(c) end
    end)
  end

  T.it("is found for each of the four spells that throw a line", function()
    for _, spell in ipairs({ 7620, 7731, 7732, 18248 }) do T.eq(first(function(c) c.ctl.slots[3] = { "spell", spell } end), "[3] Cast") end
    T.eq(first(function(c) c.ctl.slots = { [3] = { "spell", 1240948 }, [9] = { "macro", 1 } } end), "Cast", "that one opens the recipe window")
  end)

  T.it("is only the key of a button that he sees, on the page that is shown", function()
    local keys = { { "3", "ACTIONBUTTON3" }, { "SHIFT-4", "MULTIACTIONBAR1BUTTON4" } }
    T.eq(at(3, { { "1", "ACTIONBUTTON1" }, keys[1] }, function(c) c.ctl.slots[1] = { "spell", 6603 } end), "[3] Cast", "not another spell's")
    T.eq(at(15, keys), "Cast", "the second page")
    T.eq(at(15, keys, function(c) c.ctl.page(2) end), "[3] Cast", "and that one is shown")
    T.eq(at(3, keys, function(c) c.ctl.page(2) end), "Cast")
    T.eq(at(75, keys), "Cast", "a stance's bar")
    T.eq(at(75, keys, function(c) c.ctl.page(7) end), "[3] Cast", "and he stands so")
    T.eq(at(64, keys), "Cast", "a bar that is switched off")
    T.eq(at(64, keys, function(c) c.env.MultiBarBottomLeft:Show() end), "[SHIFT-4] Cast")
    T.eq(at(3, keys, function(c) c.env.MainActionBar:Hide() end), "Cast", "behind another addon's bars")
    T.eq(at(3, keys, function(c) c.env.ActionButton3:Hide() end), "Cast")
    T.eq(at(181, keys, function(c) c.env.ActionButton3.action = 181 end), "Cast", "a gamepad's")
  end)

  T.it("is not named while the client says that the button does nothing", function()
    local c = login()
    c.ctl.unusable[3] = true -- as for one who is dead: Blizzard's own button is dark then
    to(c, 1001)
    T.eq(says(c), "Cast")
    c.ctl.unusable = {}
    to(c, 1002)
    T.eq(says(c), "[3] Cast")
  end)

  T.it("is named in the client's own short form", function()
    T.eq(at(3, { { "NUMPADPLUS", "ACTIONBUTTON3" } }, function(c) c.ctl.shortKeys.NUMPADPLUS = "N+" end), "[N+] Cast")
  end)

  T.it("may be bound to a click on that button", function()
    T.eq(at(3, { { "F", "CLICK ActionButton3:LeftButton" } }), "[F] Cast")
    T.eq(at(3, { { "F", "CLICK ActionButton3:LeftButton" }, { "3", "ACTIONBUTTON3" } }), "[3] Cast", "as the button itself shows it")
  end)

  T.it("counts only while it runs that button's command", function()
    local three = { "3", "ACTIONBUTTON3" }
    local function overrides(key, command) return function(c) c.ctl.overrides[key] = command end end
    T.eq(at(3, { three }, overrides("3", "INTERACTTARGET")), "Cast", "another addon took it, or a vehicle did")
    T.eq(at(3, { three }, overrides("3", "CLICK SomeButton:LeftButton")), "Cast")
    T.eq(at(3, { three }, overrides("4", "ACTIONBUTTON3")), "[3] Cast")
    T.eq(at(3, { three, { "F", "ACTIONBUTTON3" } }), "[3] Cast", "the first of two")
    T.eq(at(3, { three, { "F", "ACTIONBUTTON3" } }, overrides("3", "JUMP")), "[F] Cast", "the one that still works")
    T.eq(at(3, { three, { "F", "CLICK ActionButton3:LeftButton" } }, overrides("3", "JUMP")), "[F] Cast")
    T.eq(at(3, { { "PAD1", "ACTIONBUTTON3" } }), "Cast", "a gamepad's")
    T.eq(at(3, { { "SHIFT-PADLSHOULDER", "ACTIONBUTTON3" }, three }), "[3] Cast")
    T.eq(at(3, {}), "Cast", "none")
    T.eq(at(3, { three }, function(c) c.ctl.shortKeys["3"] = "" end), "Cast", "a key without a name")
  end)

  T.it("is not named while a key goes to something else", function()
    local c = waits()
    local function check(what, set)
      set(true)
      to(c, c.ctl.clock + 1)
      T.eq(says(c), MOUSE, what)
      set(false)
      to(c, c.ctl.clock + 1)
      T.eq(says(c), KEY, what)
    end
    check("he casts something else, a lure say", function(on) c.ctl.casting = on and "Shiny Bauble" or nil end)
    check("he types", function(on) c.ctl.focus = on and c.env.CreateFrame("EditBox") or nil end)
    for _, name in ipairs({ "StackSplitFrame", "CoinPickupFrame", "QuickKeybindFrame", "SettingsPanel", "GameMenuFrame" }) do
      local window = c.env.CreateFrame("Frame", name, c.env.UIParent)
      check(name, function(on) window:SetShown(on) end)
      check(name .. ", for all that the client says", function(on)
        window:Show()
        rawset(window, "IsVisible", on and function() return SECRET end or nil)
        rawset(window, "IsShown", rawget(window, "IsVisible"))
        if not on then window:Hide() end
      end)
    end
    c.env.StaticPopupDialogs.ASKED = { text = "?", button1 = "Yes" }
    check("a dialog", function(on) if on then c.env.StaticPopup_Show("ASKED") else c.env.StaticPopup_Hide("ASKED") end end)
    T.eq(at(3, { { "3", "ACTIONBUTTON3" } }, function(made) made.ctl.focus = made.env.CreateFrame("EditBox") end), "Cast")
  end)

  T.it("is that of another button when the first has none", function()
    T.eq(at(3, { { "SHIFT-4", "MULTIACTIONBAR1BUTTON4" } }, function(c)
      c.ctl.slots[64] = { "spell", FISHING }
      c.env.MultiBarBottomLeft:Show()
    end), "[SHIFT-4] Cast")
  end)
end)

-- Counts the calls of a client function from now on: asked(c, name)() -> how many.
local function counter(c, name)
  local n, table_, field = 0, c.env, name
  if name:find("%.") then
    table_, field = c.env[name:match("^[^.]+")], name:match("[^.]+$")
  end
  local call = table_[field]
  table_[field] = function(...)
    n = n + 1
    return call(...)
  end
  return function() return n end
end

local SEARCH = "C_ActionBar.FindSpellActionButtons"

-- What Adapters/LineKeys.lua listens to, by its own frame.
local function hears(c)
  local events = {}
  for event in pairs(c.ns.LineKeys.frame.__events) do events[#events + 1] = event end
  table.sort(events)
  return table.concat(events, " ")
end

T.describe("The key that casts when something changes", function()
  local EVENTS = { "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_OVERRIDE_ACTIONBAR",
    "UPDATE_VEHICLE_ACTIONBAR" }

  T.it("is read a frame after the client tells of it", function()
    local c = login()
    for i, event in ipairs(EVENTS) do
      to(c, 1000 + i / 10)
      local page = i % 2 + 1
      c.fire(event, 3)
      c.ctl.slots, c.ctl.keys = { [page * 12 - 9] = { "spell", FISHING } }, { { event, "ACTIONBUTTON3" } }
      c.ctl.page(page) -- Blizzard's button hears it after us
      T.eq(says(c), "[" .. (EVENTS[i - 1] or "3") .. "] Cast", event)
      to(c, 1000 + i / 10)
      T.eq(says(c), "[" .. event .. "] Cast")
    end
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("is read once for all that the client tells in a frame", function()
    local c = login()
    to(c, 1000.5)
    local searches = counter(c, SEARCH)
    for _, event in ipairs(EVENTS) do c.fire(event, 3) end
    to(c, 1000.5)
    T.eq(searches(), 4, "one for each spell")
  end)

  T.it("is not named from the moment he casts something else, a lure say", function()
    local c = login()
    to(c, 1000.5)
    local searches = counter(c, SEARCH)
    c.fire("UNIT_SPELLCAST_START", "target", "", 20578)
    to(c, 1000.51)
    T.eq(searches(), 0, "nobody else's cast is asked about")
    c.ctl.casting = "Shiny Bauble"
    c.fire("UNIT_SPELLCAST_START", "player", "", 8087)
    T.eq(says(c), "Cast", "not a frame later")
  end)

  T.it("is not named from the moment he binds keys on the bars", function()
    local c = login()
    c.env.CreateFrame("Frame", "QuickKeybindFrame", c.env.UIParent)
    c.env.EventRegistry:TriggerEvent("QuickKeybindFrame.QuickKeybindModeEnabled") -- as it is shown (NOW/Blizzard_QuickKeybind/QuickKeybind.lua:150)
    T.eq(says(c), "Cast")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("is found within a second though nobody told", function()
    local c = login()
    to(c, 1000.5)
    c.ctl.overrides["3"] = "JUMP"
    to(c, 1001)
    T.eq(says(c), "Cast")
  end)

  T.it("is read before the row goes out", function()
    local c = login()
    to(c, 1010) -- the row is gone, and nobody listens any more
    T.eq(says(c), "-")
    local searches = counter(c, SEARCH)
    c.fire("UPDATE_BINDINGS")
    c.ctl.keys = { { "F", "ACTIONBUTTON3" } }
    to(c, 1015)
    T.eq(searches(), 0)
    c.ctl.mounted = true
    to(c, 1016)
    c.ctl.mounted = false
    to(c, 1017)
    T.eq(c.rows[#c.rows][2], "[F] Cast")
    T.eq(#c.rows, 3, "and no other row before it")
  end)

  T.it("is asked for only with a pole in the hand", function()
    local searches
    local c = login(function(c)
      c.ctl.equip[16] = nil
      searches = counter(c, SEARCH)
    end)
    local timers = #c.ctl.timers
    for _, event in ipairs(EVENTS) do c.fire(event, 3) end
    T.eq(hears(c), "")
    T.eq(#c.ctl.timers, timers)
    to(c, 1005)
    T.eq(searches(), 0)
    c.ctl.equip[16] = POLE
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(says(c), "[3] Cast")
    T.eq(hears(c), "ACTIONBAR_PAGE_CHANGED ACTIONBAR_SLOT_CHANGED CVAR_UPDATE PLAYER_SOFT_INTERACT_CHANGED PLAYER_TARGET_CHANGED UNIT_SPELLCAST_START UPDATE_BINDINGS UPDATE_BONUS_ACTIONBAR "
      .. "UPDATE_OVERRIDE_ACTIONBAR UPDATE_VEHICLE_ACTIONBAR")
    c.ctl.equip[16] = nil
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    T.eq(hears(c), "")
    searches = counter(c, SEARCH)
    to(c, 1010)
    T.eq(searches(), 0)
  end)

  T.it("is not named for longer than a second in an empty hand, though nobody told that he put the pole away", function()
    local c = login()
    to(c, 1003.5)
    c.ctl.equip[16] = nil
    to(c, 1004)
    T.eq(says(c), "-")
    T.eq(hears(c), "")
    for how, answer in pairs({ missing = false, failing = function() error("no answer") end, secret = function() return SECRET end }) do
      c = login()
      to(c, 1003.5)
      c.env.GetInventoryItemID = answer or nil
      to(c, 1005)
      T.eq(says(c), "[3] Cast", how .. ": that says nothing of the hand")
      T.eq(hears(c) == "", false, how)
    end
  end)

  T.it("is not asked for while the row says something else", function()
    local c = login()
    cast(c)
    to(c, 1005)
    c.ctl.channel = nil
    c.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, FISHING)
    T.eq(c.row.state, "reeled")
    local searches = counter(c, SEARCH)
    T.eq(hears(c), "")
    to(c, 1006.9)
    T.eq(searches(), 0)
  end)

  T.it("is not asked for in a fight, nor while the row is switched off", function()
    for _, hide in ipairs({ function(c) c.fire("PLAYER_REGEN_DISABLED") end, function(c)
      c.ns.db.settings.line = false
      c.ns.LineEars.Refresh()
    end }) do
      local c = login()
      hide(c)
      local searches = counter(c, SEARCH)
      T.eq(hears(c), "")
      to(c, 1005)
      T.eq(searches(), 0)
    end
  end)
end)

T.describe("How this player reels", function()
  T.it("is by the mouse", function()
    local c = login()
    cast(c)
    to(c, 1001)
    T.eq(says(c), MOUSE)
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("is by the game's own interact key when he switched it on and bound it", function()
    for setting, words in pairs({ ["0"] = MOUSE, ["1"] = MOUSE, ["2"] = KEY, ["3"] = KEY }) do
      T.eq(says(waits(function(c) c.ctl.cvars.SoftTargetInteract = setting end)), words, setting)
    end
    T.eq(says(waits(function(c) table.remove(c.ctl.keys) end)), MOUSE, "no key")
    T.eq(says(waits(function(c) c.ctl.overrides.F = "JUMP" end)), MOUSE, "a key that does something else now")
    T.eq(says(waits(function(c) c.ctl.keys[2][1] = "PAD1" end)), MOUSE, "a gamepad's")
  end)

  local TURN = "Turn to the bobber"
  -- The client says that the interact key reaches this now, by its event, by UnitGUID, or by both.
  local function target(c, guid, how)
    if how ~= "event" then c.ctl.softInteract = guid end
    if how ~= "unit" then c.fire("PLAYER_SOFT_INTERACT_CHANGED", nil, guid) end
    to(c, c.ctl.clock + 0.01)
  end

  T.it("has a cap only while the key reaches the bobber", function()
    local c = waits()
    T.eq(says(c), KEY)
    target(c, nil)
    T.eq(says(c), TURN, "he turned away")
    target(c, BOBBER)
    T.eq(says(c), KEY)
    target(c, NPC)
    T.eq(says(c), TURN)
    target(c, "GameObject-0-1-2-3-2843-00000B0B02") -- a chest
    T.eq(says(c), TURN)
    T.eq(says(waits(nil, false)), TURN, "nor when it never came near it")
    T.eq(#waits().rows, 3, "Cast, Casting and one for the whole wait")
    T.deepEq(c.ctl.errors, {})
  end)

  -- The key acts on "anyinteract", which can be his target: then it speaks to that one, or attacks it. The mouse always reels.
  T.it("is by the mouse while the key may act on somebody else, whom he has targeted", function()
    local c = waits()
    c.ctl.target = NPC
    c.fire("PLAYER_TARGET_CHANGED")
    T.eq(says(c), MOUSE, "not a frame later")
    c.ctl.target = nil
    c.fire("PLAYER_TARGET_CHANGED")
    T.eq(says(c), KEY)
    to(c, 1001.1)
    c.fire("PLAYER_TARGET_CHANGED")
    c.ctl.target = NPC -- should the client's own answer come behind its event
    to(c, 1001.2)
    T.eq(says(c), MOUSE)
    c.ctl.target = nil
    to(c, 1002)
    for what, guid in pairs({ player = "Player-1-0000000A", chest = "GameObject-0-1-2-3-2843-00000B0B02", secret = SECRET }) do
      c.ctl.target = guid
      to(c, c.ctl.clock + 1)
      T.eq(says(c), MOUSE, what .. ", though nobody told")
      c.ctl.target = nil
      to(c, c.ctl.clock + 1)
      T.eq(says(c), KEY, what)
    end
    local ask = c.env.UnitGUID
    c.ctl.api("UnitGUID", function(unit) if unit ~= "anyinteract" then return ask(unit) end end)
    to(c, c.ctl.clock + 1)
    T.eq(says(c), MOUSE, "a client that knows no such unit")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("finds within a second what nobody told", function()
    local c = waits()
    target(c, nil, "unit")
    T.eq(says(c), KEY)
    to(c, 1002)
    T.eq(says(c) == KEY, false)
  end)

  T.it("is by the mouse when nobody can say what the key reaches, for the mouse always can", function()
    local c = waits()
    target(c, SECRET, "unit")
    to(c, 1002)
    T.eq(says(c), MOUSE)
    c = waits()
    target(c, SECRET)
    T.eq(says(c), MOUSE)
    target(c, BOBBER, "unit")
    to(c, 1003)
    T.eq(says(c), MOUSE, "whatever changed then")
    target(c, nil, "unit")
    to(c, 1004)
    T.eq(says(c), MOUSE)
    target(c, BOBBER)
    T.eq(says(c), KEY)
    c = waits()
    target(c, nil, "unit")
    target(c, BOBBER, "event")
    T.eq(says(c), MOUSE, "the client says both")
    to(c, 1010)
    T.eq(says(c), MOUSE)
    c = waits()
    target(c, nil, "event")
    T.eq(says(c), MOUSE)
    c = waits(function(made) made.ctl.api("UnitGUID", function() end) end)
    T.eq(says(c), MOUSE, "also when only the event told of the bobber, before the row says how to reel")
    c = waits()
    cast(c) -- and no event tells of the new bobber
    c.ctl.softInteract = SECRET
    to(c, 1003)
    T.eq(says(c), MOUSE)
  end)

  T.it("knows nothing of the last line's bobber", function()
    local c = waits()
    cast(c)
    c.fire("PLAYER_SOFT_INTERACT_CHANGED", BOBBER, nil) -- as that one goes, in the very frame in which the next line goes out
    to(c, 1002.1)
    T.eq(says(c), KEY, "whose own bobber no event tells")
    c = waits()
    target(c, nil)
    cast(c)
    to(c, 1001.5)
    c.fire("PLAYER_SOFT_INTERACT_CHANGED", BOBBER, nil) -- that of the last one, which is gone
    to(c, 1001.6)
    cast(c) -- again at once, and the row says "Casting" on
    c.ctl.softInteract = BOBBER -- which no event tells
    to(c, 1002.7)
    T.eq(says(c), KEY)
    target(c, nil)
    T.eq(says(c), TURN)
    c.ns.TankWindow.watching = true
    to(c, 1003.7)
    T.eq(says(c), "-")
    target(c, BOBBER)
    c.ns.TankWindow.watching = false
    to(c, 1004.7)
    T.eq(says(c), KEY, "nor of what came while nobody listened")
    target(c, nil)
    T.eq(says(c), TURN)
    c.ns.db.settings.line = false
    c.ns.LineEars.Refresh()
    cast(c) -- nobody listens
    to(c, 1007)
    c.ctl.softInteract = BOBBER
    c.ns.db.settings.line = true
    c.ns.LineEars.Refresh()
    T.eq(says(c), KEY)
  end)
end)

local HINT = "Fishing is in your Professions window / "
local PRESS, DRAG = HINT .. "Press K and drag it to your bar", HINT .. "Drag it to your bar"
local function hint(more)
  return login(function(c)
    c.ctl.slots, c.ctl.keys = { [1] = { "spell", 6603 }, [2] = { "item", 6948 } }, { { "3", "ACTIONBUTTON3" }, { "K", "TOGGLEPROFESSIONBOOK" } }
    if more then more(c) end
  end)
end

T.describe("Whether he can hear the splash", function()
  T.it("says when the bobber dips while the game is mute", function()
    local c = login()
    cast(c)
    to(c, 1001)
    local function set(name, value)
      c.ctl.cvars[name] = value
      c.fire("CVAR_UPDATE", name, value)
      to(c, c.ctl.clock + 0.01)
      return says(c)
    end
    for name, off in pairs({ Sound_EnableAllSound = { "0" }, Sound_EnableSFX = { "0" }, Sound_MasterVolume = { "0", "0.000000" }, Sound_SFXVolume = { "0", "0.0" } }) do
      for _, value in ipairs(off) do T.eq(set(name, value), "(right) Right-click the bobber when the bobber dips", name .. " " .. value) end
      T.eq(set(name, name:find("Volume") and "0.01" or "1"), MOUSE, name)
    end
  end)
end)

T.describe("Beside another fishing addon", function()
  T.it("no key is named, and nobody is sent to the Professions window", function()
    for _, name in ipairs({ "BetterFishing", "TightLines" }) do -- the first and the last that it asks for
      local c = waits(function(c) c.ctl.addons[name] = true end)
      T.eq(c.rows[1][2], "Cast", name)
      T.eq(says(c), "Reel in at the splash", name)
    end
    T.eq(says(waits(function(c) c.ctl.addons.Angleur, c.ctl.cvars.Sound_EnableSFX = true, "0" end)), "Reel in when the bobber dips")
    T.eq(says(hint(function(c) c.ctl.addons.Angleur = true end)), "Cast")
  end)

  T.it("is each one whose archive was read and which gives a key to the cast or the reel", function()
    local asked = {}
    login(function(c) c.ctl.api("C_AddOns.IsAddOnLoaded", function(name)
      asked[#asked + 1] = name
      return false, false
    end) end)
    table.sort(asked)
    T.eq(table.concat(asked, " "), "Angleur BayzUI-Fishing BetterFishing DaylightFishing FischSurvivors FishFry FishMate FishingAlert FishingBuddy "
      .. "FishingCompanion FishingForever FishingJournal FishingMode FishyWashy ForeverAngler ForeverFishing Hooked ImprovedForever_Fishing LetsGoFish "
      .. "OneCast OneKeyFishing SchmendrickFishingForever SplashFish SuperRod TheFishingLog TightLines TresenFischer WoWFishCounter")
  end)

  T.it("is asked once", function()
    local asked
    local c = login(function(c) asked = counter(c, "C_AddOns.IsAddOnLoaded") end)
    local first = asked()
    T.truthy(first > 0)
    to(c, 1005)
    T.eq(asked(), first)
  end)
end)

T.describe("Fishing that is on no bar", function()
  T.it("is in the Professions window", function()
    T.eq(says(hint()), PRESS)
    T.eq(says(hint(function(c) c.ctl.keys = {} end)), DRAG)
    T.eq(says(hint(function(c) c.ctl.overrides.K = "JUMP" end)), DRAG)
    T.eq(says(hint(function(c) c.ctl.known = { [18248] = true } end)), PRESS)
    local c = hint(function(made) made.env.CreateFrame("Frame", "ProfessionsFrame", made.env.UIParent) end)
    T.eq(says(c), DRAG, "it is open, and K would close it")
    rawset(c.env.ProfessionsFrame, "IsVisible", function() return SECRET end)
    c.isChecked = nil
    to(c, 1000.5)
    c.fire("UPDATE_BINDINGS")
    to(c, 1000.6)
    T.eq(says(c), DRAG, "or may be")
    T.eq(c.isChecked, true)
    rawset(c.env.ProfessionsFrame, "IsVisible", nil)
    c.env.ProfessionsFrame:Hide()
    to(c, 1001)
    T.eq(says(c), PRESS)
    c.ctl.noPanels = true
    to(c, 1002)
    T.eq(says(c), DRAG, "K would not open it")
  end)

  T.it("is told as such only when it is certain", function()
    local cases = {
      ["he has not learned it"] = function(c) c.ctl.known = {} end,
      ["it is on a page that is not shown"] = function(c) c.ctl.slots[15] = { "spell", FISHING } end,
      ["a macro may cast it"] = function(c) c.ctl.slots[2] = { "macro", 1 } end,
      ["the last slot holds a macro"] = function(c) c.ctl.slots[180] = { "macro", 1 } end,
      ["another addon's bars stand in the place of Blizzard's"] = function(c) c.env.MainActionBar:Hide() end,
    }
    for why, more in pairs(cases) do T.eq(says(hint(more)), "Cast", why) end
    local c = hint()
    c.ctl.dead = true -- just now, and the window would not open
    c.fire("UPDATE_BINDINGS")
    to(c, 1000.1)
    T.eq(says(c), "Cast")
  end)

  T.it("is no news to one who has cast it", function()
    local c = hint()
    c.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3-x", FISHING) -- that brings no line
    to(c, 1005)
    T.eq(says(c), "Cast")
    c = hint()
    c.ctl.channel = { "Fishing", 1000000, 1030000, FISHING } -- a line whose cast nobody told
    c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
    to(c, 1005)
    c.ctl.channel = nil
    c.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, FISHING)
    to(c, 1010)
    T.eq(says(c), "Cast")
  end)

  T.it("is still news after he switched the row off and on", function()
    local c = hint()
    for _, on in ipairs({ false, true }) do
      c.ns.db.settings.line = on
      c.ns.LineEars.Refresh()
    end
    T.eq(says(c), PRESS)
  end)

  T.it("is forgotten as he drags it to his bar", function()
    local c = hint()
    c.ctl.slots[3] = { "spell", FISHING }
    c.fire("ACTIONBAR_SLOT_CHANGED", 3)
    to(c, 1000.1)
    T.eq(says(c), "[3] Cast")
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("The keys when the client does not answer", function()
  -- What each function's silence costs: the row before the cast, the one while the line is out, and the one that sends him to the window.
  local COSTS = {
    [SEARCH] = { "Cast", KEY, "Cast" }, ["C_ActionBar.IsUsableAction"] = { "Cast", KEY, PRESS },
    ["GetBindingKey"] = { "Cast", MOUSE, DRAG }, ["GetBindingAction"] = { "Cast", MOUSE, DRAG }, ["GetBindingText"] = { "Cast", MOUSE, DRAG },
    ["IsBindingForGamePad"] = { "Cast", MOUSE, DRAG }, ["GetCurrentKeyBoardFocus"] = { "Cast", MOUSE, DRAG },
    ["UnitCastingInfo"] = { "Cast", MOUSE, DRAG },
    ["C_CVar.GetCVar"] = { "[3] Cast", MOUSE, PRESS },
    ["UnitGUID"] = { "[3] Cast", MOUSE, PRESS },
    ["GetActionInfo"] = { "[3] Cast", KEY, "Cast" },
    ["C_SpellBook.IsSpellKnown"] = { "[3] Cast", KEY, "Cast" }, ["UnitIsDead"] = { "[3] Cast", KEY, "Cast" },
    ["CanOpenPanels"] = { "[3] Cast", KEY, DRAG },
  }
  for how, answer in pairs({ missing = false, failing = function() error("no answer") end, secret = function() return SECRET end }) do
    T.it("says less, and never more (" .. how .. ")", function()
      -- What the row says when this function gives no answer, and that it says the same as before when it does again.
      local function check(c, column)
        local before = says(c)
        for name, costs in pairs(COSTS) do
          local parent, field = name:match("^([^.]+)%.(.+)$")
          local table_ = parent and c.env[parent] or c.env
          field = field or name
          local call = table_[field]
          c.ctl.api(name, answer or function() end)
          if not answer then table_[field] = nil end
          for i = 1, 2 do
            c.fire("UPDATE_BINDINGS")
            to(c, c.ctl.clock + 0.01)
            T.eq(says(c), i == 1 and costs[column] or before, name)
            table_[field] = call
          end
        end
        T.deepEq(c.ctl.errors, {})
        if how == "secret" then T.deepEq(c.ns.Env.failures, {}, "no secret is handed on to a function that would refuse it") end
      end
      check(login(), 1)
      check(waits(), 2)
      check(hint(), 3)
      local c = waits(function(c)
        c.ctl.api("C_AddOns.IsAddOnLoaded", answer or function() end)
        if not answer then c.env.C_AddOns = nil end
      end)
      T.eq(c.rows[1][2], "Cast", "another fishing addon may be there")
      T.eq(says(c), "Reel in at the splash")
    end)
  end

  T.it("reads of Blizzard's buttons only what is plain", function()
    local cases = {
      function(c) c.ctl.api(SEARCH, function() return { SECRET_NUMBER } end) end,
      function(c) c.env.ActionButton3.action = SECRET_NUMBER end,
      function(c) rawset(c.env.ActionButton3, "IsVisible", function() return SECRET end) end,
      function(c) c.env.ActionButtonUtil = nil end,
      function(c) for n = 1, 12 do c.env["ActionButton" .. n] = nil end end,
    }
    for i, more in ipairs(cases) do
      local c = waits(more)
      T.eq(c.rows[1][2], "Cast", i)
      T.eq(says(c), KEY, i)
      T.eq(#c.ns.capture.store.errors, 0, i)
      T.eq(c.isChecked == true, i <= 3, i)
    end
    T.eq(says(hint(function(c) c.ctl.api(SEARCH, function() return { SECRET_NUMBER } end) end)), "Cast")
    T.eq(says(hint(function(c) c.env.MainActionBar = nil end)), "Cast")
  end)

  T.it("goes on with no key when something else fails, and the addon hears of it", function()
    local c = login(function(c) rawset(c.env.ActionButton3, "IsVisible", function() error({ key = "9" }) end) end)
    T.eq(says(c), "Cast")
    T.eq(c.ns.capture.store.errors[1].where, "LineKeys")
    cast(c)
    to(c, 1001)
    T.eq(says(c), "Reel in at the splash")
    rawset(c.env.ActionButton3, "IsVisible", nil)
    to(c, 1002)
    T.eq(says(c), MOUSE)
  end)
end)

-- The promise "it borrows nothing", for this file: every function of the client that it calls, each of which only reads, and every method.
T.describe("Adapters/LineKeys.lua", function()
  local file = assert(io.open("AzerothAquarium/Adapters/LineKeys.lua"))
  local code = file:read("*a"):gsub("%-%-[^\n]*", "")
  file:close()
  local function words(text)
    local set = {}
    for word in text:gmatch("%S+") do set[word] = true end
    return set
  end

  T.it("calls nothing of the client but what only reads", function()
    local READS = words([[UnitCastingInfo UnitIsDead CanOpenPanels GetCurrentKeyBoardFocus C_ActionBar.FindSpellActionButtons C_ActionBar.IsUsableAction GetActionInfo GetBindingKey GetBindingAction GetBindingText IsBindingForGamePad
      C_SpellBook.IsSpellKnown C_CVar.GetCVar C_AddOns.IsAddOnLoaded UnitGUID C_Timer.After EventRegistry.RegisterCallback]])
    local named = {}
    for how in ("Env%.call ask answer"):gmatch("%S+") do
      for before, args in code:gmatch("([^%w_.])" .. how .. "(%b())") do
        local name = args:match('^%("([%w_.]+)"')
        if name then named[name] = true else T.truthy(args == "(path, ...)" or args == "(...)", how .. args .. before) end
      end
    end
    T.deepEq(named, READS)
    for name in code:gmatch("Env%.resolve(%b())") do
      T.truthy(words([[(path) (name) ("Enum.ActionBarSet.Mkb") ("Enum.SpellBookSpellBank.Player") ("ActionButtonUtil.ActionBarButtonNames") ("MainActionBar") ("EventRegistry")]])[name], name)
    end
    local METHODS = words("IsVisible RegisterEvent RegisterUnitEvent UnregisterEvent SetScript On OnAddonLoaded")
    for name in code:gmatch(":([%a_][%w_]*)%(") do T.truthy(METHODS[name], name) end
    T.truthy(next(ASKED))
    local LUA = words("type table ipairs pairs next tonumber CreateFrame")
    for name in pairs(ASKED) do T.truthy(LUA[name], name) end
  end)
end)
