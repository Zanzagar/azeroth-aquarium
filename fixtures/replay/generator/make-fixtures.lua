-- Writes the SYNTHETIC replay fixtures in fixtures/replay/. Run from the repository root:
--   tools/lua51/bin/lua fixtures/replay/generator/make-fixtures.lua
-- Each scenario drives the stub client (tests/stubs/wow_env.lua) through a stretch of play with this addon loaded, then
-- saves what Capture/Probe.lua recorded, in the client's SavedVariables layout. Stub-verified only: the events follow the
-- client patterns the research documents (docs/research/forever-api.md, docs/research/fishing-log-addon.md), and every
-- item, object, creature, map and spell ID is synthetic (99xxxx). meta.synthetic says what the scenario is and
-- meta.fishingSpells names the made-up spell it casts as Fishing, which tools/replay.lua adds to Data/FishingSpells.lua.
-- As a library: local F = dofile("fixtures/replay/generator/make-fixtures.lua")
--   F.record(name) -> the AzerothAquariumDB table a scenario leaves; F.files() -> { { path, text }, ... }, every fixture
--   file exactly as this script writes it (tests/test_replay.lua checks the committed files against it);
--   F.session() -> s, env, ctl, ns and F.ids, F.slot, F.bobber, F.money, F.currency, to play other scenarios the same way.
local W = dofile("tests/stubs/wow_env.lua")

local F = {}

local FISH, JUNK, FISH2 = 990001, 990002, 990003
local FISHING = 990100
local ITEMS = {
  [FISH] = { name = "Test Smallfish", quality = 1, class = 7, sub = 8, icon = 991001 },
  [JUNK] = { name = "Test Wine Bottle", quality = 0, class = 15, sub = 0, icon = 991002 },
  [FISH2] = { name = "Test Lakefish", quality = 1, class = 7, sub = 8, icon = 991003 },
}
local POOL = "GameObject-0-1-2-3-990901-00004E2A3B"
local MOB = "Creature-0-1-2-3-990800-00000BEEF1"
local CHEST = "GameObject-0-1-2-3-990960-0000C4E5A1"
-- Open water: each cast's bobber is its own spawn of one object.
local function bobber(n) return ("GameObject-0-1-2-3-990950-00000B0B%02d"):format(n) end

-- The client's link form (fixtures/captures/capture-20261201-043743-1.lua): |cnIQ<quality>:, never |cffRRGGBB.
local function link(id)
  local it = ITEMS[id]
  return ("|cnIQ%d:|Hitem:%d::::::::39:1490:::::::::|h[%s]|h|r"):format(it.quality, id, it.name)
end

local function slot(id, qty, source)
  local it = ITEMS[id]
  return { link = link(id), name = it.name, qty = qty or 1, quality = it.quality, texture = it.icon,
    sources = { source, qty or 1 } }
end

-- Money and currency slots (Enum.LootSlotType Money 2, Currency 3: docs/research/forever-api.md:113) carry no item link.
-- GetLootSourceInfo names their source here as for an item; whether the client does is not client-verified (a lead:
-- Farscribe reads it for them, docs/research/forever-api.md:105).
local function money(source, copper)
  return { slotType = 2, name = copper .. " Copper", qty = 0, quality = 0, texture = 991006, sources = { source, copper } }
end
local function currency(source, n)
  return { slotType = 3, name = "Test Token", qty = n, currencyID = 990790, quality = 1, texture = 991007,
    sources = { source, n } }
end

-- One session in a fresh stub client. Every step takes the absolute GetTime it happens at; time() follows the clock.
local function session()
  local env, ctl = W.new()
  ctl.zone = { real = "Test Lake Zone", sub = "Test Cove", map = 990701 }
  ctl.spells[FISHING] = "Fishing"
  for id, it in pairs(ITEMS) do
    ctl.items[id] = { instant = { id, "Type", "SubType", "", it.icon, it.class, it.sub } }
  end
  local ns = W.boot(env)
  ns.FISHING_SPELLS[FISHING] = true
  local s = {}
  local function at(t)
    assert(t >= ctl.clock, "steps go forward in time")
    ctl.advance(t - ctl.clock)
    ctl.clock = t
    ctl.serverTime = 1795000000 + math.floor(t - 1000)
  end
  function s.cast(t)
    at(t)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-" .. t, FISHING)
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-" .. t, FISHING)
  end
  -- A LOOT_READY or LOOT_OPENED: what IsFishingLoot and the slots read at that moment.
  function s.read(t, event, autoLoot, isFishing, slots)
    at(t)
    ctl.loot = { isFishing = isFishing, slots = slots }
    if event == "LOOT_OPENED" then ctl.fire(event, autoLoot, false) else ctl.fire(event, autoLoot) end
  end
  function s.clear(t, index) at(t); ctl.fire("LOOT_SLOT_CLEARED", index) end
  -- LOOT_CLOSED (`times` of them): `left` is what the client still shows at the close; then the window is gone.
  function s.close(t, times, left)
    at(t)
    ctl.loot = left and { isFishing = false, slots = left } or nil
    for _ = 1, times or 1 do ctl.fire("LOOT_CLOSED") end
    ctl.loot = nil
  end
  -- The player's own loot line, in the client's form: "." after one item, "x<n>" after a stack.
  function s.receipt(t, id, n)
    at(t)
    ctl.fire("CHAT_MSG_LOOT", "You receive loot: " .. link(id) .. ((n and n > 1) and ("x" .. n) or "."), "", "", "", "",
      "", 0, 0, "", 0, 1, ctl.playerGUID)
  end
  function s.bagsFull(t) at(t); ctl.fire("UI_ERROR_MESSAGE", 3, "Inventory is full.") end
  -- The player moves on: an event after every tail, so the last record ends as the client would end it.
  function s.finish(t) at(t); ctl.fire("ZONE_CHANGED") end
  return s, env, ctl, ns
end

F.session, F.slot, F.bobber, F.money, F.currency = session, slot, bobber, money, currency
F.ids = { FISH = FISH, JUNK = JUNK, FISH2 = FISH2, FISHING = FISHING, POOL = POOL, MOB = MOB, CHEST = CHEST }

local R, O = "LOOT_READY", "LOOT_OPENED"

-- name -> { about, play(s) }, in the order they are written.
F.scenarios = {
  { name = "auto-loot-on", about = "open water, auto-loot ON: a fish; a junk item whose only LOOT_READY read IsFishingLoot "
      .. "false (no LOOT_OPENED with auto-loot), so Catch infers it from the Fishing cast; a stack of 2 in one slot; then a "
      .. "chest on the shore opened 4 s later without a new cast, no catch (the stack's window used the cast)",
    play = function(s)
      s.cast(1000)
      s.read(1007.253, R, true, true, { slot(FISH, 1, bobber(1)) })
      s.clear(1007.253, 1)
      s.close(1007.393, 2)
      s.receipt(1007.433, FISH)
      s.cast(1015)
      s.read(1021.5, R, true, false, { slot(JUNK, 1, bobber(2)) })
      s.clear(1021.5, 1)
      s.close(1021.64, 2)
      s.receipt(1021.68, JUNK)
      s.cast(1030)
      s.read(1038.75, R, true, true, { slot(FISH, 2, bobber(3)) })
      s.clear(1038.75, 1)
      s.close(1038.89, 2)
      s.receipt(1038.93, FISH, 2)
      s.read(1043, R, true, false, { slot(JUNK, 1, CHEST) })
      s.clear(1043, 1)
      s.close(1043.14, 2)
      s.receipt(1043.18, JUNK)
      s.finish(1055)
    end },
  { name = "auto-loot-off", about = "open water, auto-loot OFF: LOOT_READY reads IsFishingLoot false and LOOT_OPENED true; "
      .. "a fish taken after 2 s of reading the window; a fish left in the window; a window where the fish is taken and the "
      .. "junk left",
    play = function(s)
      s.cast(1000)
      s.read(1006, R, false, false, { slot(FISH, 1, bobber(1)) })
      s.read(1006.016, O, false, true, { slot(FISH, 1, bobber(1)) })
      s.clear(1008.2, 1)
      s.receipt(1008.25, FISH)
      s.close(1008.3, 1)
      s.cast(1015)
      s.read(1022, R, false, true, { slot(FISH, 1, bobber(2)) })
      s.read(1022.016, O, false, true, { slot(FISH, 1, bobber(2)) })
      s.close(1024.5, 1, { slot(FISH, 1, bobber(2)) })
      s.cast(1035)
      s.read(1041, R, false, true, { slot(JUNK, 1, bobber(3)), slot(FISH, 1, bobber(3)) })
      s.read(1041.016, O, false, true, { slot(JUNK, 1, bobber(3)), slot(FISH, 1, bobber(3)) })
      s.clear(1043, 2)
      s.receipt(1043.05, FISH)
      s.close(1043.6, 1, { slot(JUNK, 1, bobber(3)) })
      s.finish(1060)
    end },
  { name = "double-ready", about = "LOOT_READY repeats: twice 0.25 s apart before LOOT_OPENED; auto-loot's second READY "
      .. "after LOOT_CLOSED still listing the looted slot; a first READY that lists nothing, the receipt, then a READY that "
      .. "lists the fish",
    play = function(s)
      s.cast(1000)
      s.read(1007, R, false, false, { slot(FISH, 1, bobber(1)) })
      s.read(1007.25, R, false, true, { slot(FISH, 1, bobber(1)) })
      s.read(1007.266, O, false, true, { slot(FISH, 1, bobber(1)) })
      s.clear(1008.3, 1)
      s.receipt(1008.35, FISH)
      s.close(1008.4, 1)
      s.cast(1015)
      s.read(1021, R, true, true, { slot(FISH, 1, bobber(2)) })
      s.clear(1021, 1)
      s.close(1021.14, 2)
      s.receipt(1021.18, FISH)
      s.read(1021.25, R, true, true, { slot(FISH, 1, bobber(2)) })
      s.close(1021.3, 1)
      s.cast(1030)
      s.read(1036, R, true, true, {})
      s.close(1036.14, 2)
      s.receipt(1036.18, FISH2)
      s.read(1036.25, R, true, true, { slot(FISH2, 1, bobber(3)) })
      s.finish(1050)
    end },
  { name = "late-receipt", about = "a receipt after the next window's READY: the player casts again at once, the next "
      .. "bobber bites 2 s later, and the first window's fish reaches the bags 0.3 s after that window opened; then the "
      .. "same again with one fish for both windows, the second left in its window (auto-loot off): the late receipt is "
      .. "the first window's",
    play = function(s)
      s.cast(1000)
      s.read(1007, R, true, true, { slot(FISH, 1, bobber(1)) })
      s.clear(1007, 1)
      s.close(1007.14, 2)
      s.cast(1007.6)
      s.read(1009.6, R, true, true, { slot(JUNK, 1, bobber(2)) })
      s.clear(1009.6, 1)
      s.close(1009.74, 2)
      s.receipt(1009.9, FISH)
      s.receipt(1010, JUNK)
      s.cast(1020)
      s.read(1027, R, true, true, { slot(FISH2, 1, bobber(3)) })
      s.clear(1027, 1)
      s.close(1027.14, 2)
      s.cast(1027.6)
      s.read(1029.6, R, false, false, { slot(FISH2, 1, bobber(4)) })
      s.read(1029.616, O, false, true, { slot(FISH2, 1, bobber(4)) })
      s.receipt(1029.9, FISH2)
      s.close(1031, 1, { slot(FISH2, 1, bobber(4)) })
      s.finish(1045)
    end },
  { name = "mob-after-cast", about = "a mob looted 2 s after a Fishing cast, before the bobber bites: the mob's loot is no "
      .. "catch and leaves the cast to the bobber, whose READY reads IsFishingLoot false (inferred)",
    play = function(s)
      s.cast(1000)
      s.read(1002, R, true, false, { slot(JUNK, 1, MOB), slot(FISH, 1, MOB) })
      s.clear(1002, 1)
      s.clear(1002, 2)
      s.close(1002.14, 2)
      s.receipt(1002.2, JUNK)
      s.receipt(1002.25, FISH)
      s.read(1007.5, R, true, false, { slot(FISH, 1, bobber(1)) })
      s.clear(1007.5, 1)
      s.close(1007.64, 2)
      s.receipt(1007.68, FISH)
      s.finish(1020)
    end },
  { name = "pool", about = "one pool fished until it is gone (each catch's source is the pool object): the second catch "
      .. "is left in the window, and the third, the same fish, is taken while the second still awaits its receipt",
    play = function(s)
      s.cast(1000)
      s.read(1006, R, true, true, { slot(FISH, 1, POOL) })
      s.clear(1006, 1)
      s.close(1006.14, 2)
      s.receipt(1006.18, FISH)
      s.cast(1007)
      s.read(1010, R, false, true, { slot(FISH2, 1, POOL) })
      s.read(1010.016, O, false, true, { slot(FISH2, 1, POOL) })
      s.close(1010.6, 1, { slot(FISH2, 1, POOL) })
      s.cast(1010.8)
      s.read(1013.2, R, true, true, { slot(FISH2, 1, POOL) })
      s.clear(1013.2, 1)
      s.close(1013.34, 2)
      s.receipt(1013.4, FISH2)
      s.cast(1015)
      s.read(1021, R, true, true, { slot(FISH, 1, POOL) })
      s.clear(1021, 1)
      s.close(1021.14, 2)
      s.receipt(1021.18, FISH)
      s.finish(1035)
    end },
  { name = "full-bags", about = "bags full: auto-loot cannot take the fish (\"Inventory is full.\"), so the window stays "
      .. "until the player closes it; after making room, the next catch reaches the bags",
    play = function(s)
      s.cast(1000)
      s.read(1006, R, true, true, { slot(FISH, 1, bobber(1)) })
      s.bagsFull(1006.02)
      s.close(1010, 1, { slot(FISH, 1, bobber(1)) })
      s.cast(1020)
      s.read(1026, R, true, true, { slot(FISH2, 1, bobber(2)) })
      s.clear(1026, 1)
      s.close(1026.14, 2)
      s.receipt(1026.18, FISH2)
      s.finish(1040)
    end },
  { name = "mob-money-only", about = "a mob looted 2 s after a Fishing cast drops only money, and its LOOT_CLOSED never "
      .. "comes; the bobber bites 1 s later. Catch reads only item slots, so it joins the bobber's read to the mob's window, "
      .. "while the probe sees the mob as the money's source and files the fish under the bobber's record, whose read "
      .. "listed it",
    play = function(s)
      s.cast(1000)
      s.read(1002, R, true, false, { money(MOB, 12) })
      s.clear(1002, 1)
      s.read(1003, R, true, true, { slot(FISH, 1, bobber(1)) })
      s.clear(1003, 1)
      s.close(1003.14, 2)
      s.receipt(1003.18, FISH)
      s.finish(1015)
    end },
  { name = "mob-currency-only", about = "the same with a mob that drops only currency; the bobber's READY reads "
      .. "IsFishingLoot false and its LOOT_OPENED true, and the fish is left in the window: unconfirmed, filed under the "
      .. "bobber's record",
    play = function(s)
      s.cast(1000)
      s.read(1002, R, true, false, { currency(MOB, 1) })
      s.clear(1002, 1)
      s.read(1003, R, false, false, { slot(FISH, 1, bobber(1)) })
      s.read(1003.016, O, false, true, { slot(FISH, 1, bobber(1)) })
      s.close(1003.5, 1, { slot(FISH, 1, bobber(1)) })
      s.finish(1015)
    end },
}

local byName = {}
for _, sc in ipairs(F.scenarios) do byName[sc.name] = sc end

-- The capture a scenario leaves: its window records as recorded, the errors list, and a meta saying what it is. The
-- general ring, the catch records and the client meta are left out (the replay reads none of them).
function F.record(name)
  local sc = assert(byName[name], "no scenario " .. tostring(name))
  local s, env, ctl = session()
  sc.play(s)
  assert(#ctl.errors == 0, name .. ": a Lua error while recording")
  local db = env.AzerothAquariumDB
  local cap = db.capture
  return { schema = db.schema, capture = { enabled = true, sessions = cap.sessions, windows = cap.windows,
    errors = cap.errors, events = {}, catches = {}, apiPresence = {},
    meta = { synthetic = sc.about, fishingSpells = { FISHING } } } }
end

-- The client's SavedVariables layout: ["key"] = value, one per line; array items in order without keys.
local function serialize(v, out)
  local t = type(v)
  if t == "string" then out[#out + 1] = ("%q"):format(v)
  elseif t == "number" or t == "boolean" then out[#out + 1] = tostring(v)
  elseif t == "table" then
    out[#out + 1] = "{\n"
    local n = #v
    for i = 1, n do serialize(v[i], out); out[#out + 1] = ",\n" end
    local keys = {}
    for k in pairs(v) do
      if not (type(k) == "number" and k >= 1 and k <= n and k == math.floor(k)) then keys[#keys + 1] = k end
    end
    table.sort(keys, function(a, b)
      if type(a) == type(b) then return a < b end
      return type(a) == "number"
    end)
    for _, k in ipairs(keys) do
      out[#out + 1] = type(k) == "string" and ("[%q] = "):format(k) or ("[%s] = "):format(tostring(k))
      serialize(v[k], out)
      out[#out + 1] = ",\n"
    end
    out[#out + 1] = "}"
  else
    error("cannot save a " .. t)
  end
end

function F.text(db, about)
  local out = { "-- SYNTHETIC replay fixture (stub-verified, not client evidence): ", about, "\n",
    "-- Recorded from the stub client by fixtures/replay/generator/make-fixtures.lua; every ID is synthetic (99xxxx).\n",
    "AzerothAquariumDB = " }
  serialize(db, out)
  out[#out + 1] = "\n"
  return table.concat(out)
end

-- Every fixture file: one per scenario, and the deliberately wrong one under mismatch/.
function F.files()
  local files = {}
  for _, sc in ipairs(F.scenarios) do
    files[#files + 1] = { path = "fixtures/replay/" .. sc.name .. ".lua", text = F.text(F.record(sc.name), sc.about) }
  end
  -- auto-loot-on with the stack's recorded verdict cut to 1, as a Catch that counts a stack as 1 would have recorded
  -- it: the replay must call that window a MISMATCH and exit 1.
  local db = F.record("auto-loot-on")
  local stack = db.capture.windows[3].verdicts[1]
  assert(stack.itemID == FISH and stack.qty == 2, "the third window's verdict is the stack of 2")
  stack.qty = 1
  local about = "auto-loot-on with the stack of 2 recorded as confirmed x1 (TAMPERED: the replay must report a MISMATCH)"
  db.capture.meta.synthetic = about
  files[#files + 1] = { path = "fixtures/replay/mismatch/stack-counted-as-one.lua", text = F.text(db, about) }
  return files
end

-- Run as a script: write them all.
local isMain = type(arg) == "table" and type(arg[0]) == "string" and arg[0]:find("make%-fixtures%.lua$") ~= nil
if isMain then
  for _, file in ipairs(F.files()) do
    local f = assert(io.open(file.path, "wb"))
    f:write(file.text)
    f:close()
    print("wrote " .. file.path)
  end
end

return F
