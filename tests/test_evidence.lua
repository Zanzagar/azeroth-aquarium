-- Client-evidence recording for the owner's next play session (Capture/Probe.lua, Main.lua), driven
-- through the stub client: stub-verified only, so these runs prove our recording logic against our own
-- beliefs about the client, never the client itself. IDs are synthetic (99xxxx), except the Fishing
-- rank 7620 from Data/FishingSpells.lua used to check the real spell list. Links use the client's real |cnIQ<q>: form (fixtures/captures/README.md).
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FISH, JUNK, FISH2 = 990001, 990002, 990003
local FISHING, CRAFT = 990100, 990300
-- GameObject-<0>-<server>-<instance>-<zoneUID>-<id>-<spawn>: the spawn part's last 6 characters tag it.
local POOL = "GameObject-0-1-2-3-990900-00004E2A3B"
local MOB = "Creature-0-1-2-3-990800-00000BEEF1"

local function setup(saved)
  local env, ctl = W.new()
  ctl.spells[FISHING] = "Fishing"
  ctl.spells[CRAFT] = "Test Bolt of Cloth"
  local ns = W.boot(env, saved)
  ns.FISHING_SPELLS[FISHING] = true
  return env, ctl, ns
end

local function cap(env) return env.AzerothAquariumDB.capture end

local function quality(id) return id == JUNK and 0 or 1 end -- the junk is Poor quality, like real junk

local function link(id)
  return ("|cnIQ%d:|Hitem:%d::::::::39:1490:::::::::|h[Test Item %d]|h|r"):format(quality(id), id, id)
end

local function slot(id, qty, source)
  return { link = link(id), name = "Test Item " .. id, qty = qty or 1, quality = quality(id), texture = 991000,
    sources = { source or POOL, qty or 1 } }
end

local function cast(ctl, spell, castGUID)
  ctl.fire("UNIT_SPELLCAST_SENT", "player", "", castGUID or "Cast-1", spell or FISHING)
  ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", castGUID or "Cast-1", spell or FISHING)
end

local function receipt(ctl, id, count, guid)
  local text = "You receive loot: " .. link(id) .. ((count and count > 1) and ("x" .. count) or "") .. "."
  ctl.fire("CHAT_MSG_LOOT", text, "", "", "", "", "", 0, 0, "", 0, 1, guid or ctl.playerGUID)
end

local function names(list)
  local out = {}
  for i, e in ipairs(list) do out[i] = e.e end
  return out
end

-- No Lua error anywhere: none raised to the client's handler, none recorded in the capture.
local function noErrors(env, ctl)
  T.deepEq(ctl.errors, {}, "errors reported to the client's handler")
  T.deepEq(cap(env).errors or {}, {}, "errors recorded in the capture")
end

T.describe("Fishing windows (capture.windows)", function()
  T.it("keep one record per loot window: the cast before it, its events in order to the ms, and its receipts", function()
    local env, ctl = setup()
    cast(ctl) -- at 1000.000
    ctl.advance(7.253)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, FISH)
    ctl.advance(6) -- past the 5 s tail after the close
    ctl.fire("ZONE_CHANGED")
    local windows = cap(env).windows
    T.eq(#windows, 1)
    local w = windows[1]
    T.eq(w.cast.spell, FISHING)
    T.eq(w.cast.name, "Fishing")
    T.eq(w.cast.t, 1000)
    T.eq(w.cast.start.spell, FISHING)
    T.deepEq(names(w.ev), { "LOOT_READY", "LOOT_CLOSED", "CHAT_MSG_LOOT" })
    T.eq(w.ev[1].t, 1007.253)
    T.eq(w.ev[2].t, 1007.393)
    T.eq(w.ev[3].t, 1007.593)
    T.eq(w.ev[1].n, 1)
    T.eq(w.ev[1].slots[1].itemID, FISH)
    T.eq(#w.receipts, 1)
    T.eq(w.receipts[1].itemID, FISH)
    T.eq(w.receipts[1].count, 1)
    T.eq(w.receipts[1].t, 1007.593)
    T.eq(w.ended, "tail")
    noErrors(env, ctl)
  end)

  -- The probe's boundary rule (Capture/Probe.lua, SameWindow): a READY or OPENED from another loot
  -- source starts a new window; while a window is open, a repeat joins it unless the player cast again
  -- first; after its LOOT_CLOSED, only a repeat within 2 s of its first event joins it. Adapters/Catch.lua
  -- splits at 2 s alone; the differential check below drives sequences on which the two agree.
  T.it("hold a repeated READY, the OPENED and auto-loot's late second READY in one window", function()
    local env, ctl = setup()
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", false)
    ctl.advance(0.25)
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(1)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.1) -- 1.35 s after the first READY
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", false)
    ctl.loot = nil
    local windows = cap(env).windows
    T.eq(#windows, 1)
    T.deepEq(names(windows[1].ev), { "LOOT_READY", "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED", "LOOT_READY" })
    T.eq(windows[1].closes, 1)
    noErrors(env, ctl)
  end)

  T.it("start a new record at the next cast's window, which ends the previous one inside its tail", function()
    local env, ctl = setup()
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.86)
    cast(ctl, FISHING, "Cast-2") -- 1 s after the first window's READY, inside its 5 s tail
    ctl.advance(2.5)
    ctl.loot = { isFishing = true, slots = { slot(FISH2) } }
    ctl.fire("LOOT_READY", true)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.deepEq(names(windows[1].ev), { "LOOT_READY", "LOOT_CLOSED", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_CHANNEL_START" })
    T.eq(windows[1].ended, "next")
    T.eq(windows[1].cast.t, 1000)
    T.eq(windows[2].cast.t, 1008, "the second window's own cast")
    T.deepEq(names(windows[2].ev), { "LOOT_READY" })
    T.eq(windows[2].ev[1].slots[1].itemID, FISH2)
    noErrors(env, ctl)
  end)

  T.it("start a new record for loot from another source, even within 2 s (a mob looted right after a cast)", function()
    local env, ctl = setup()
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.5)
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.fire("LOOT_READY", true)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(windows[1].ended, "next")
    T.eq(windows[2].ev[1].slots[1].srcKind, "Creature")
    noErrors(env, ctl)
  end)

  T.it("count a receipt for the earlier window when it arrives after the next window's READY", function()
    local env, ctl = setup()
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- at 1007.14
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2.86)
    ctl.loot = { isFishing = true, slots = { slot(FISH2) } }
    ctl.fire("LOOT_READY", true) -- at 1010.0: the second window
    ctl.advance(1)
    receipt(ctl, FISH) -- at 1011.0, 3.86 s after the first window's close
    ctl.advance(1.5)
    receipt(ctl, FISH2)
    ctl.advance(4)
    receipt(ctl, FISH2) -- at 1016.5: more than 5 s after the first window's close
    local windows = cap(env).windows
    T.eq(#windows, 2)
    local first, second = windows[1], windows[2]
    T.eq(#first.receipts, 1, "a receipt more than 5 s after the close does not count")
    T.eq(first.receipts[1].itemID, FISH)
    T.eq(first.receipts[1].t, 1011)
    T.truthy(first.receipts[1].t > second.t0, "it came after the next window's READY")
    T.eq(#second.receipts, 3, "the second window is still open, so all three are in its period")
    T.deepEq(names(second.ev), { "LOOT_READY", "CHAT_MSG_LOOT", "CHAT_MSG_LOOT", "CHAT_MSG_LOOT" })
    noErrors(env, ctl)
  end)

  T.it("end a window whose LOOT_CLOSED never comes at the next cast's window, or after two minutes", function()
    local env, ctl = setup()
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(8)
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(5)
    ctl.fire("LOOT_READY", true) -- the same pool, no close in between: still a new cast's window
    ctl.advance(120.5)
    ctl.fire("ZONE_CHANGED")
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(windows[1].ended, "next")
    T.eq(windows[1].closes, 0)
    T.eq(windows[2].ended, "timeout")
    T.deepEq(names(windows[2].ev), { "LOOT_READY" }, "the late ZONE_CHANGED is not in the window")
    noErrors(env, ctl)
  end)

  -- Codex pass 1, finding 1: auto-loot's second READY after the close must not cancel the 5 s tail.
  T.it("end 5 s after the last LOOT_CLOSED even when auto-loot's second READY came after it", function()
    local env, ctl = setup()
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- at 1007.14
    ctl.advance(0.11)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true) -- the repeat, with no LOOT_CLOSED after it
    ctl.loot = nil
    ctl.advance(5.99) -- 6.1 s after the close
    ctl.fire("ZONE_CHANGED")
    local w = cap(env).windows[1]
    T.deepEq(names(w.ev), { "LOOT_READY", "LOOT_CLOSED", "LOOT_READY" })
    T.eq(w.ended, "tail")
    noErrors(env, ctl)
  end)
end)

local function ringHas(env, event, t)
  for _, e in ipairs(cap(env).events) do
    if e.e == event and (t == nil or e.t == t) then return true end
  end
  return false
end

T.describe("The general event ring", function()
  T.it("drops bag noise and other spells' casts outside a fishing context, and counts what it dropped", function()
    local env, ctl = setup()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-9", CRAFT)
    ctl.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-9", CRAFT)
    ctl.fire("ITEM_PUSH", 0, 991000)
    ctl.fire("BAG_UPDATE_DELAYED")
    ctl.fire("BAG_UPDATE_DELAYED")
    ctl.fire("CHAT_MSG_SKILL", "Your skill in Tailoring has increased to 31.")
    T.deepEq(names(cap(env).events), { "CHAT_MSG_SKILL" })
    local dropped = cap(env).meta.ringDropped
    T.eq(dropped.BAG_UPDATE_DELAYED, 2)
    T.eq(dropped.ITEM_PUSH, 1)
    T.eq(dropped.UNIT_SPELLCAST_SENT, 1)
    noErrors(env, ctl)
  end)

  T.it("keeps them within 40 s of a Fishing SENT, and while a loot window is open", function()
    local env, ctl = setup()
    local SECRET = -990999
    env.issecretvalue = function(v) return v == SECRET end
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING) -- at 1000
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", SECRET)
    ctl.advance(10)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", CRAFT)
    ctl.advance(29)
    ctl.fire("BAG_UPDATE_DELAYED") -- at 1039: kept
    ctl.advance(2)
    ctl.fire("BAG_UPDATE_DELAYED") -- at 1041: dropped
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.fire("LOOT_READY", false)
    ctl.advance(0.5)
    ctl.fire("ITEM_PUSH", 0, 991000) -- at 1041.5, the window is open: kept
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(6)
    ctl.fire("ITEM_PUSH", 0, 991000) -- at 1047.5, the window's tail is over: dropped
    T.truthy(ringHas(env, "UNIT_SPELLCAST_SENT", 1000), "a Fishing SENT is always kept")
    T.truthy(ringHas(env, "UNIT_SPELLCAST_CHANNEL_START", 1000), "a secret channel in a fishing context")
    T.eq(cap(env).events[2].spellID, "<secret>")
    T.truthy(ringHas(env, "UNIT_SPELLCAST_SENT", 1010), "another spell inside the 40 s")
    T.truthy(ringHas(env, "BAG_UPDATE_DELAYED", 1039))
    T.falsy(ringHas(env, "BAG_UPDATE_DELAYED", 1041))
    T.truthy(ringHas(env, "ITEM_PUSH", 1041.5))
    T.falsy(ringHas(env, "ITEM_PUSH", 1047.5))
    noErrors(env, ctl)
  end)

  T.it("never treats a secret SENT spellID as Fishing (a secret is never compared or used as a key)", function()
    local env, ctl = setup()
    env.issecretvalue = function(v) return v == FISHING end -- this run's client hides the spellID
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ctl.fire("BAG_UPDATE_DELAYED")
    T.deepEq(names(cap(env).events), {}, "no fishing context from an unreadable cast")
    noErrors(env, ctl)
  end)
end)

-- One auto-loot fishing cast: SENT, channel, a bite after 7 s, READY, close, receipt.
local function fishOnce(ctl, id, castGUID)
  cast(ctl, FISHING, castGUID)
  ctl.advance(7)
  ctl.loot = { isFishing = true, slots = { slot(id) } }
  ctl.fire("LOOT_READY", true)
  ctl.advance(0.14)
  ctl.loot = nil
  ctl.fire("LOOT_CLOSED")
  ctl.advance(0.2)
  receipt(ctl, id)
  ctl.advance(10)
end

-- Client item data for the synthetic items, so Sim/Classify's fallback sees a raw fish (7/8) and junk.
local function items(ctl)
  ctl.items[FISH] = { instant = { FISH, "Trade Goods", "Cooking", "", 991001, 7, 8 } }
  ctl.items[FISH2] = { instant = { FISH2, "Trade Goods", "Cooking", "", 991003, 7, 8 } }
  ctl.items[JUNK] = { instant = { JUNK, "Miscellaneous", "Junk", "", 991002, 15, 0 } }
end

local function only(list, msg)
  T.eq(#list, 1, msg)
  return list[1]
end

-- Catch names the window each verdict judged (windowID, windowAt) and the read that listed its unit (unitAt), and the
-- probe files it by that read ("window"). Without them (an older Catch) the probe infers the window ("fifo");
-- `withoutWindowIDs` strips them from Catch's verdicts on their way to the probe, so a scenario can be run both ways
-- and must land in the same record.
local function withoutWindowIDs(ns)
  local emit = ns.bus.Emit
  ns.bus.Emit = function(bus, event, c, ...)
    if (event == "CATCH_CONFIRMED" or event == "CATCH_UNCONFIRMED") and type(c) == "table" then
      c.windowID, c.windowAt, c.unitAt = nil, nil, nil
    end
    return emit(bus, event, c, ...)
  end
end

local MODES = { "window", "fifo" } -- how the probe matched: Catch's own window id, or inference without it
local function setupFor(mode)
  local env, ctl, ns = setup()
  if mode == "fifo" then withoutWindowIDs(ns) end
  return env, ctl, ns
end

T.describe("Catch verdicts in their windows", function()
  T.it("record Catch's verdict in its window: item, qty, kind, confirmed, inferred and window ids", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 2) } } -- a Luremaster stack of two in one slot
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, FISH, 2)
    local w = cap(env).windows[1]
    local v = only(w.verdicts)
    T.eq(v.confirmed, true)
    T.eq(v.itemID, FISH)
    T.eq(v.qty, 2)
    T.eq(v.kind, "fish")
    T.eq(v.inferred, false)
    T.eq(v.reason, nil)
    T.eq(v.window, w.id)
    T.eq(v.how, "window")
    T.eq(v.catchWindow, 1, "Catch's number for the window")
    T.eq(v.catchAt, 1007, "when Catch's window opened")
    T.eq(v.catchUnitAt, 1007, "the read that listed the stack")
    T.eq(v.t, 1007.34)
    noErrors(env, ctl)
  end)

  T.it("file a verdict without Catch's window ids (an older Catch) by inference, marked fifo", function()
    local env, ctl = setupFor("fifo")
    items(ctl)
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, FISH)
    local w = cap(env).windows[1]
    local v = only(w.verdicts)
    T.eq(v.how, "fifo")
    T.eq(v.window, w.id)
    T.eq(v.catchWindow, nil)
    T.eq(v.catchUnitAt, nil)
    noErrors(env, ctl)
  end)

  T.it("record an unconfirmed verdict with its reason", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(JUNK) } }
    ctl.fire("LOOT_READY", false)
    ctl.advance(2)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- closed with nothing taken
    ctl.advance(4)
    local v = only(cap(env).windows[1].verdicts)
    T.eq(v.confirmed, false)
    T.eq(v.reason, "leftInWindow")
    T.eq(v.kind, "junk", "Sim/Classify: Poor quality")
    noErrors(env, ctl)
  end)

  T.it("put a late unconfirmed verdict in the fishing window, not the mob window opened after it", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- taken, but no receipt ever comes
    ctl.advance(1)
    ctl.loot = { isFishing = false, slots = { slot(FISH, 1, MOB) } } -- the mob dropped the same fish
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(3)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    local v = only(windows[1].verdicts, "the fishing window")
    T.eq(v.confirmed, false)
    T.eq(v.reason, "noReceipt")
    T.eq(#windows[2].verdicts, 0, "the mob window")
    noErrors(env, ctl)
  end)

  T.it("never give a fishing window's verdict to an earlier mob window that listed the same item", function()
    local env, ctl = setup()
    items(ctl)
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.5)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    cast(ctl)
    ctl.advance(5)
    ctl.loot = { isFishing = true, slots = { slot(JUNK, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, JUNK)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(#windows[1].verdicts, 0, "the mob window")
    T.eq(only(windows[2].verdicts, "the fishing window").confirmed, true)
    noErrors(env, ctl)
  end)

  T.it("give a receipt that lands after the next READY to the earlier window of the same pool", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2.36)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } } -- the same fish from the same pool
    ctl.fire("LOOT_READY", true) -- at 1009.5
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.16)
    receipt(ctl, FISH) -- at 1009.8: the first cast's fish
    ctl.advance(0.2)
    receipt(ctl, FISH) -- the second cast's fish
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(only(windows[1].verdicts, "first window").t, 1009.8)
    T.eq(only(windows[2].verdicts, "second window").t, 1010)
    noErrors(env, ctl)
  end)

  T.it("owe a window every unit any read listed, even after a re-read lists fewer", function()
    for _, mode in ipairs(MODES) do
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL), slot(FISH, 1, POOL) } }
      ctl.fire("LOOT_READY", false)
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
      ctl.fire("LOOT_OPENED", false, false) -- the re-read lists the one fish left
      ctl.advance(0.1)
      receipt(ctl, FISH)
      ctl.advance(1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED") -- the second fish is left behind
      ctl.advance(4)
      local verdicts = cap(env).windows[1].verdicts
      T.eq(#verdicts, 2, mode)
      T.eq(verdicts[1].confirmed, true, mode)
      T.eq(verdicts[2].confirmed, false, mode)
      T.eq(verdicts[2].how, mode, "still owed after the re-read")
      noErrors(env, ctl)
    end
  end)

  -- Codex pass 1, finding 2: Catch confirms a unit of an earlier window only if something taken from it
  -- is still unconfirmed (Adapters/Catch.lua's Confirm). A fish left in a closed window cannot take the
  -- next window's receipt.
  T.it("never give the next window's confirmation to an earlier window whose fish was left behind", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", false)
    ctl.advance(0.1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- closed with the fish still in it
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2.1)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } } -- the same fish, the same pool
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    receipt(ctl, FISH)
    ctl.advance(1)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    local first = only(windows[1].verdicts, "the window with the fish left behind")
    T.eq(first.confirmed, false)
    T.eq(first.reason, "leftInWindow")
    T.eq(only(windows[2].verdicts, "the window whose fish was taken").confirmed, true)
    noErrors(env, ctl)
  end)

  T.it("give a stack's second receipt to the stack's window, even after the next window began", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 2, POOL) } } -- a stack of two
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    receipt(ctl, FISH) -- one of the two
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2.1)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    receipt(ctl, FISH) -- the stack's second fish
    ctl.advance(0.1)
    receipt(ctl, FISH) -- the second cast's fish
    local windows = cap(env).windows
    T.eq(#windows[1].verdicts, 2, "both units of the stack")
    T.eq(only(windows[2].verdicts, "the second cast").confirmed, true)
    noErrors(env, ctl)
  end)

  -- Codex pass 2, finding 1: Catch tracks each slot (its counted flag and its window's taken count), so
  -- one confirmed slot does not make a second, untouched slot of the same fish confirmable later.
  T.it("never let a window with one slot confirmed and another left take the next window's confirmation", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL), slot(FISH, 1, POOL) } } -- two slots
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- the second fish stays behind
    receipt(ctl, FISH) -- the first fish
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2.1)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    receipt(ctl, FISH) -- the second cast's fish
    ctl.advance(1)
    local windows = cap(env).windows
    local first = windows[1].verdicts
    T.eq(#first, 2, "the first window: its taken fish and its left one")
    T.eq(first[1].confirmed, true)
    T.eq(first[2].confirmed, false)
    T.eq(first[2].reason, "noReceipt")
    T.eq(only(windows[2].verdicts, "the second window").confirmed, true)
    noErrors(env, ctl)
  end)

  T.it("count a slot that several reads list as one unit", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false) -- the same slot, read again
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    receipt(ctl, FISH)
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2.1)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", false)
    ctl.advance(0.1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- this one is left behind
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(only(windows[1].verdicts, "the first window").confirmed, true)
    local v = only(windows[2].verdicts, "the second window")
    T.eq(v.confirmed, false)
    T.eq(v.reason, "leftInWindow")
    noErrors(env, ctl)
  end)

  -- Codex pass 3, finding 1: Catch stamps each window it admits (the verdict's ts, from time()); a window
  -- Catch rejected cannot take a verdict stamped for a later window of the same pool.
  T.it("never file a verdict under an earlier window of the same pool that Catch did not admit", function()
    local env, ctl = setup()
    items(ctl)
    ctl.loot = { isFishing = false, slots = { slot(FISH, 1, POOL) } } -- no cast before it: Catch rejects it
    ctl.fire("LOOT_READY", false)
    ctl.advance(0.5)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    cast(ctl)
    ctl.advance(4)
    ctl.serverTime = ctl.serverTime + 5 -- time() moves on with the clock in the client
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", false)
    ctl.advance(0.5)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- left behind
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(#windows[1].verdicts, 0, "the window Catch rejected")
    T.eq(only(windows[2].verdicts, "the fishing window").reason, "leftInWindow")
    noErrors(env, ctl)
  end)

  T.it("still match a window Catch admitted at a later read, after time() ticked over", function()
    for _, mode in ipairs(MODES) do
      local env, ctl = setupFor(mode)
      items(ctl)
      ctl.loot = { isFishing = false, slots = { slot(FISH, 1, POOL) } } -- no cast: Catch waits for a vouching read
      ctl.fire("LOOT_READY", false)
      ctl.advance(0.5)
      ctl.serverTime = ctl.serverTime + 1 -- the next second
      ctl.loot.isFishing = true
      ctl.fire("LOOT_OPENED", false, false) -- Catch admits and stamps the window now
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      receipt(ctl, FISH)
      local v = only(cap(env).windows[1].verdicts, mode)
      T.eq(v.confirmed, true, mode)
      T.eq(v.how, mode)
      noErrors(env, ctl)
    end
  end)

  -- Codex pass 3, finding 2: Catch's window ends at LOOT_CLOSED, so it ignores a clear after a repeat READY.
  T.it("count no LOOT_SLOT_CLEARED that comes after the window's first close", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.1)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.15)
    ctl.fire("LOOT_READY", true) -- the repeat
    ctl.fire("LOOT_SLOT_CLEARED", 1) -- Catch ignores it: its window ended at the close
    ctl.loot = nil
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    receipt(ctl, FISH) -- the second cast's fish
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(only(windows[1].verdicts, "the first window").confirmed, false)
    T.eq(only(windows[2].verdicts, "the second window").confirmed, true)
    noErrors(env, ctl)
  end)

  -- Codex pass 1, finding 3: a verdict matched only by item is held provisionally, like an unlisted one.
  local function heldAfterEarlier(catchFirst, mode)
    local env, ctl, ns = setupFor(mode)
    items(ctl)
    cast(ctl, FISHING, "Cast-1") -- an earlier window that confirmed the same fish, 7 s before
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.1)
    receipt(ctl, FISH)
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.1)
    receipt(ctl, FISH)
    ctl.advance(0.15)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    local frames = catchFirst and { ns.Catch.frame, ns.Probe.frame } or { ns.Probe.frame, ns.Catch.frame }
    for _, f in ipairs(frames) do f:GetScript("OnEvent")(f, "LOOT_READY", true) end
    ctl.advance(0.02) -- the next frame: a verdict judged inside a read is filed once both frames have seen that read
    noErrors(env, ctl)
    return cap(env).windows
  end
  T.it("give a held receipt's verdict to its own window even when an earlier window had the same fish", function()
    for _, mode in ipairs(MODES) do
      for _, catchFirst in ipairs({ true, false }) do
        local label = (catchFirst and "Catch first, " or "Probe first, ") .. mode
        local windows = heldAfterEarlier(catchFirst, mode)
        T.eq(#windows, 2, label)
        T.eq(#windows[1].verdicts, 1, label .. ": the earlier window keeps only its own")
        T.eq(only(windows[2].verdicts, label).how, mode, label)
      end
    end
  end)

  -- Catch can confirm inside its own LOOT_READY handler (a receipt held until a repeated READY lists
  -- its slot). The client calls the two frames in some order; the record must not depend on it.
  local function heldReceipt(catchFirst, mode)
    local env, ctl, ns = setupFor(mode)
    items(ctl)
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = {} } -- the first READY lists nothing
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.1)
    receipt(ctl, FISH)
    ctl.advance(0.15)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    local frames = { ns.Catch.frame, ns.Probe.frame }
    if not catchFirst then frames = { ns.Probe.frame, ns.Catch.frame } end
    for _, f in ipairs(frames) do f:GetScript("OnEvent")(f, "LOOT_READY", true) end
    ctl.advance(0.02) -- the next frame: a verdict judged inside a read is filed once both frames have seen that read
    noErrors(env, ctl)
    return cap(env).windows
  end
  T.it("give the same window whichever frame sees a READY first", function()
    for _, mode in ipairs(MODES) do
      for _, catchFirst in ipairs({ true, false }) do
        local windows = heldReceipt(catchFirst, mode)
        local label = (catchFirst and "Catch first, " or "Probe first, ") .. mode
        T.eq(#windows, 1, label)
        local v = only(windows[1].verdicts, label)
        T.eq(v.itemID, FISH, label)
        T.eq(v.confirmed, true, label)
        T.eq(v.how, mode, label)
      end
    end
  end)

  T.it("keep a verdict no window listed: in the current window as unlisted, or in the ring", function()
    local env, ctl, ns = setup()
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = 990777, qty = 1, kind = "fish", confirmed = true, inferred = false })
    local ring = cap(env).events
    T.eq(ring[#ring].e, "CATCH_CONFIRMED")
    T.eq(ring[#ring].itemID, 990777)
    T.eq(ring[#ring].how, "none")
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.fire("LOOT_READY", true)
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = 990778, qty = 1, kind = "fish", confirmed = false, reason = "noReceipt" })
    local v = only(cap(env).windows[1].verdicts)
    T.eq(v.itemID, 990778)
    T.eq(v.how, "unlisted")
    T.eq(v.reason, "noReceipt")
    noErrors(env, ctl)
  end)
end)

-- Errors are forced by replacing a function a handler calls (the only way to break our own code on
-- purpose); everything else runs as it would.
local function errorAt(env, where)
  for _, e in ipairs(cap(env).errors or {}) do
    if e.where == where then return e end
  end
end

T.describe("Errors and modules", function()
  T.it("record an error in the probe's own event handler (where, message, count) and still raise it", function()
    local env, ctl, ns = setup()
    ns.Probe.FishingSkill = function() error("probe boom") end
    for _ = 1, 2 do T.falsy(pcall(ctl.fire, "SKILL_LINES_CHANGED"), "the error still reaches the client") end
    local e = errorAt(env, "Probe:SKILL_LINES_CHANGED")
    T.truthy(e, "recorded")
    T.truthy(e.msg:find("probe boom", 1, true), e.msg)
    T.eq(e.n, 2, "the same error twice is one entry, counted")
    T.eq(#cap(env).errors, 1)
  end)

  T.it("record an error in Catch's event handler, and still raise it", function()
    local env, ctl, ns = setup()
    ns.Classify.catch = function() error("classify boom") end
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    local ok = true
    for _ = 1, 3 do ok = ok and pcall(ctl.fire, "LOOT_READY", true) end -- the frames' order is the client's
    T.falsy(ok, "the error still reaches the client")
    local e = errorAt(env, "Catch:LOOT_READY")
    T.truthy(e, "recorded")
    T.truthy(e.msg:find("classify boom", 1, true), e.msg)
  end)

  T.it("record a failing bus handler with its event; the other handlers still run", function()
    local env, ctl, ns = setup()
    local ran = false
    ns.bus:On("CATCH_CONFIRMED", function() error("bus boom") end)
    ns.bus:On("CATCH_CONFIRMED", function() ran = true end)
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = FISH, qty = 1, kind = "fish", confirmed = true })
    T.truthy(ran)
    local e = errorAt(env, "bus:CATCH_CONFIRMED")
    T.truthy(e and e.msg:find("bus boom", 1, true), "recorded")
    T.eq(#ctl.errors, 1, "handed to the client's error handler as before")
  end)

  T.it("record failing module hooks, and which modules loaded and how each hook went", function()
    local env, ctl = W.new()
    local ns = W.loadAddon(env)
    ns.RegisterModule("Broken", {
      OnAddonLoaded = function() error("early boom") end, -- before the probe starts
      OnLogin = function() error("login boom") end,
    })
    ctl.fire("ADDON_LOADED", "AzerothAquarium")
    ctl.fire("PLAYER_LOGIN")
    T.truthy(errorAt(env, "Broken:OnAddonLoaded"), "an error before the probe started")
    T.truthy(errorAt(env, "Broken:OnLogin"))
    local m = cap(env).meta.modules
    T.eq(m.OnAddonLoaded.Broken, "error")
    T.eq(m.OnLogin.Broken, "error")
    T.eq(m.OnLogin.Catch, "ok")
    T.eq(m.OnAddonLoaded.Catch, "none", "Catch has no OnAddonLoaded")
    T.eq(m.OnAddonLoaded.Comm, "ok")
    T.eq(m.order[#m.order], "Broken")
    T.eq(m.boot.savedData, "ok")
    T.eq(m.boot.probe, "ok")
    T.eq(m.boot.tank, "ok")
    local loaded = {}
    for _, name in ipairs(m.loaded) do loaded[name] = true end
    T.truthy(loaded.Catch and loaded.Probe and loaded.Wire and loaded.Rolls and loaded.Genetics, "namespace modules")
    T.eq(#ctl.errors, 2, "both handed to the client's error handler")
  end)

  T.it("record a failing boot step, and boot on past it", function()
    local env, ctl = W.new()
    local ns = W.loadAddon(env)
    ns.TankWindow.Create = function() error("tank boom") end
    ctl.fire("ADDON_LOADED", "AzerothAquarium")
    ctl.fire("PLAYER_LOGIN")
    local e = errorAt(env, "boot:tank")
    T.truthy(e and e.msg:find("tank boom", 1, true), "recorded")
    local m = cap(env).meta.modules
    T.eq(m.boot.tank, "error")
    T.eq(m.boot.probe, "ok")
    T.eq(m.OnLogin.Catch, "ok", "the modules still started")
    T.eq(#ctl.errors, 1, "handed to the client's error handler")
  end)

  T.it("keep at most 50 distinct errors plus one overflow count, and never fail while recording", function()
    local env, ctl, ns = setup()
    for i = 1, 55 do ns.Probe.RecordError("test:" .. i, "distinct boom " .. i) end
    ns.Probe.RecordError("test:1", "distinct boom 1")
    local list = cap(env).errors
    T.eq(#list, 51)
    T.eq(list[1].n, 2)
    T.eq(list[51].where, "<overflow>")
    T.eq(list[51].n, 5)
    local hostile = setmetatable({}, { __tostring = function() error("tostring boom") end })
    ns.Probe.RecordError("test:hostile", hostile) -- must not raise
    T.eq(#ctl.errors, 0)
  end)
end)

-- capture.windows and capture.errors are keys of the account's evidence store since account schema 2
-- (Core/SavedData.lua: its migration makes a damaged value a table; schema 3 added fields inside their
-- records). The probe also creates each key when it first needs it and replaces a damaged value, so a
-- save from the build before them works either way.
T.describe("Windows and errors in the saved data", function()
  T.it("are created on a save from the previous build, and replace damaged values", function()
    local saved = { schema = 1, capture = { enabled = true, events = {}, catches = {}, meta = {}, apiPresence = {},
      sessions = 4, windows = "damaged", errors = 5 } }
    local env, ctl, ns = setup({ AzerothAquariumDB = saved })
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", false)
    ns.Probe.RecordError("test:one", "boom")
    T.eq(#cap(env).windows, 1)
    T.eq(cap(env).windows[1].id, "5.1", "this load is session 5")
    T.eq(#cap(env).errors, 1)
  end)

  T.it("are emptied by /aquarium capture clear and counted in its status line", function()
    local env, ctl, ns = setup()
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", false)
    ns.Probe.RecordError("test:one", "boom")
    ctl.slash("capture")
    T.truthy(ctl.printed[#ctl.printed]:find("1 windows, 1 errors", 1, true), ctl.printed[#ctl.printed])
    ctl.slash("capture clear")
    T.deepEq(cap(env).windows, {})
    T.deepEq(cap(env).errors, {})
    ctl.fire("LOOT_READY", false) -- the same open window repeats: it must land in the cleared buffer
    T.eq(#cap(env).windows, 1, "recording goes on after a clear")
  end)

  T.it("are not recorded with capture off, nor into saved data from a newer version", function()
    local env, ctl, ns = setup()
    ctl.slash("capture off")
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", false)
    ns.Probe.RecordError("test:one", "boom")
    T.eq(#(cap(env).windows or {}), 0)
    T.eq(#(cap(env).errors or {}), 0)
    local raw = { schema = 999, capture = { enabled = true, catches = {}, events = {} } }
    local env2, ctl2, ns2 = setup({ AzerothAquariumDB = raw })
    ctl2.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl2.fire("LOOT_READY", false)
    ns2.Probe.RecordError("test:one", "boom")
    T.eq(raw.capture.windows, nil)
    T.eq(raw.capture.errors, nil)
    T.eq(env2.AzerothAquariumDB, raw)
  end)
end)

-- Differential check of verdict attribution. Adapters/Catch.lua knows the read that listed each unit it judges
-- (p.listedAt). Wrapping Catch:Emit gives the ground truth: every verdict must sit in the window record holding that
-- read. Seeded random sessions mix pools, slots taken or left, stacks, two slots of one fish, early, late and
-- missing receipts, IsFishingLoot reading false, mobs between casts, repeated READYs and OPENED, and
-- both orders in which the client may call the probe's and Catch's frames.
local POOL2 = "GameObject-0-1-2-3-990902-0000FEED01"

-- Does a window record hold a LOOT_READY or LOOT_OPENED at GetTime t (to the millisecond, as the record keeps it)?
local function holdsRead(rec, t)
  for _, e in ipairs(rec.ev) do
    if (e.e == "LOOT_READY" or e.e == "LOOT_OPENED") and e.t == t then return true end
  end
  return false
end

local function randomSession(seed)
  local env, ctl, ns = setup()
  items(ctl)
  local rng = ns.Rolls.newStream(seed)
  local function chance(p) return rng() < p end
  local function pick(list) return list[math.floor(rng() * #list) + 1] end
  local function fire(event, ...)
    local first, second = ns.Probe.frame, ns.Catch.frame
    if chance(0.5) then first, second = second, first end
    first:GetScript("OnEvent")(first, event, ...)
    second:GetScript("OnEvent")(second, event, ...)
  end
  local truth, unfiled = {}, 0
  local emit = ns.Catch.Emit
  ns.Catch.Emit = function(self, event, p, qty, confirmed)
    local before, early = {}, #ns.Probe.early
    for _, w in ipairs(cap(env).windows or {}) do before[w] = #w.verdicts end
    emit(self, event, p, qty, confirmed)
    local t = { listed = ns.Util.round(p.listedAt, 3) }
    for _, w in ipairs(cap(env).windows or {}) do
      if #w.verdicts > (before[w] or 0) then
        t.v = w.verdicts[#w.verdicts]
        truth[#truth + 1] = t
        return
      end
    end
    if #ns.Probe.early > early then -- Catch judged it inside the read, before the probe's frame saw that read
      t.v = ns.Probe.early[#ns.Probe.early].v
      truth[#truth + 1] = t
      return
    end
    unfiled = unfiled + 1
  end
  local due = {} -- receipts still to come: { at, id, n }
  local function wait(dt)
    local target = ctl.clock + dt
    repeat
      local nextAt = target
      for _, r in ipairs(due) do if r.at < nextAt then nextAt = r.at end end
      ctl.advance(math.max(0, nextAt - ctl.clock))
      ctl.serverTime = 1795000000 + math.floor(ctl.clock - 1000) -- time() follows the clock, as in the client
      table.sort(due, function(a, b) return a.at < b.at end)
      while due[1] and due[1].at <= ctl.clock do
        local r = table.remove(due, 1)
        fire("CHAT_MSG_LOOT", "You receive loot: " .. link(r.id) .. (r.n > 1 and ("x" .. r.n) or "") .. ".",
          "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
      end
    until ctl.clock >= target
  end
  local function receiptNow(id, n)
    fire("CHAT_MSG_LOOT", "You receive loot: " .. link(id) .. (n > 1 and ("x" .. n) or "") .. ".",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
  end
  for step = 1, 7 do
    local kind = rng()
    local fishing = kind < 0.7
    local src = MOB -- 20%: a mob
    if fishing then
      fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-" .. step, FISHING)
      wait(1.5 + rng() * 6)
      src = pick({ POOL, POOL, POOL2, ("GameObject-0-1-2-3-990903-%010d"):format(step) })
    elseif kind >= 0.9 then
      src = pick({ POOL, POOL2 }) -- 10%: a pool looted with no cast, IsFishingLoot false: Catch rejects it
    end
    local slots, ids = {}, {}
    for i = 1, (chance(0.3) and 2 or 1) do
      ids[i] = pick({ FISH, FISH, JUNK })
      slots[i] = slot(ids[i], chance(0.2) and 2 or 1, src)
    end
    local isFishing = fishing and chance(0.8)
    local heldFirst = fishing and chance(0.2) -- the first READY lists nothing, and slot 1's receipt comes before the repeat
    if heldFirst then
      ctl.loot = { isFishing = isFishing, slots = {} }
      fire("LOOT_READY", true)
      wait(0.05)
      receiptNow(ids[1], slots[1].qty)
      wait(0.1)
    end
    ctl.loot = { isFishing = isFishing, slots = slots }
    fire("LOOT_READY", true)
    if chance(0.4) then wait(0.1); fire("LOOT_READY", true) end
    if chance(0.3) then fire("LOOT_OPENED", false, false) end
    local taken = {}
    for i = 1, #slots do
      if (heldFirst and i == 1) or chance(0.8) then
        fire("LOOT_SLOT_CLEARED", i)
        if not (heldFirst and i == 1) then taken[#taken + 1] = i end
      end
    end
    wait(0.1 + rng())
    ctl.loot = nil
    fire("LOOT_CLOSED")
    if chance(0.15) then -- a repeat READY after the close, then a clear Catch ignores (its window ended)
      wait(0.1)
      ctl.loot = { isFishing = isFishing, slots = slots }
      fire("LOOT_READY", true)
      for i = 1, #slots do
        local wasTaken = heldFirst and i == 1
        for _, t in ipairs(taken) do wasTaken = wasTaken or t == i end
        if not wasTaken then
          fire("LOOT_SLOT_CLEARED", i)
          taken[#taken + 1] = i
        end
      end
      ctl.loot = nil
    end
    for _, i in ipairs(taken) do
      local q, r = slots[i].qty, rng()
      if r < 0.85 then
        local at = ctl.clock + (r < 0.6 and 0.05 + rng() * 0.3 or 0.5 + rng() * 2.4)
        if q > 1 and chance(0.5) then
          due[#due + 1] = { at = at, id = ids[i], n = 1 }
          due[#due + 1] = { at = at + 0.1, id = ids[i], n = q - 1 }
        else
          due[#due + 1] = { at = at, id = ids[i], n = q }
        end
      end -- else the receipt never comes
    end
    wait(rng() * 3)
  end
  wait(20)
  local wrong = {}
  for _, t in ipairs(truth) do
    local home
    for _, w in ipairs(cap(env).windows) do
      for _, v in ipairs(w.verdicts) do if v == t.v then home = w end end
    end
    if not home or not holdsRead(home, t.listed) then
      wrong[#wrong + 1] = ("seed %d: %s verdict for %s filed under %s, its unit was listed by the read at %s"):format(seed,
        t.v.confirmed and "confirmed" or "unconfirmed", tostring(t.v.itemID), home and tostring(home.t0) or "nothing",
        tostring(t.listed))
    end
  end
  noErrors(env, ctl)
  return #truth, unfiled, wrong
end

T.describe("Verdict attribution against Catch's own windows", function()
  T.it("files every verdict under the window Catch judged it in, over 120 seeded sessions", function()
    local verdicts, unfiled, wrong = 0, 0, {}
    for seed = 1, 120 do
      local n, u, w = randomSession(seed)
      verdicts, unfiled = verdicts + n, unfiled + u
      for _, line in ipairs(w) do wrong[#wrong + 1] = line end
    end
    T.truthy(verdicts > 600, "enough verdicts to mean something: " .. verdicts)
    T.eq(unfiled, 0, "verdicts no window record took")
    T.eq(#wrong, 0, table.concat(wrong, "\n", 1, math.min(#wrong, 15)))
  end)

  -- Codex review of the run-2 merge, finding 1: seed 433 is the session where it first showed (the case below).
  T.it("files seed 433's verdicts under Catch's own windows (Codex run-2 review, finding 1)", function()
    local n, unfiled, wrong = randomSession(433)
    T.truthy(n > 0, "the session made verdicts")
    T.eq(unfiled, 0)
    T.eq(#wrong, 0, table.concat(wrong, "\n"))
  end)
end)

-- The client calls the frames registered for an event in an order it does not promise, and the stub's ctl.fire walks
-- them in pairs() order, which changes from run to run. inOrder makes ctl.fire call Catch's frame and the probe's in
-- the order asked, then every other frame as ctl.fire does, so a scenario can be run in both orders.
local function inOrder(ctl, ns, catchFirst)
  local pair = catchFirst and { ns.Catch.frame, ns.Probe.frame } or { ns.Probe.frame, ns.Catch.frame }
  ctl.fire = function(event, ...)
    local frames, fired = { pair[1], pair[2] }, 0
    for f in pairs(ctl.eventFrames) do
      if f ~= pair[1] and f ~= pair[2] then frames[#frames + 1] = f end
    end
    for _, f in ipairs(frames) do
      local reg, handler = f.__events[event], f.__scripts.OnEvent
      local unitOk = reg ~= nil
      if type(reg) == "table" and #reg > 0 then
        unitOk = false
        for _, u in ipairs(reg) do if u == (...) then unitOk = true end end
      end
      if unitOk and handler then
        handler(f, event, ...)
        fired = fired + 1
      end
    end
    return fired
  end
end

local ORDERS = { true, false } -- Catch's frame first, then the probe's first
local function orderName(catchFirst) return catchFirst and "Catch's frame first" or "the probe's frame first" end

-- Catch names the window each verdict judged (windowID, windowAt) and the read that listed its unit (unitAt:
-- Adapters/Catch.lua), so the probe files it under the record that holds that read ("window"), whatever loot the
-- records around it list.
T.describe("Verdicts filed by the window Catch judged", function()
  -- Codex review of the run-2 merge, finding 1 (attribution seed 433): Catch rejected the first window (a pool
  -- looted with no cast), but it listed the same fish from the same pool, its slot was cleared, and its time()
  -- stamp was within 2 s of the next window's, so the probe's inference gave it the next window's confirmation.
  T.it("never give a confirmation to an earlier window of the same pool that Catch rejected", function()
    local env, ctl = setup()
    items(ctl)
    ctl.loot = { isFishing = false, slots = { slot(FISH, 1, POOL) } } -- no cast before it: Catch rejects it
    ctl.fire("LOOT_READY", true) -- at 1000, time() 1795000000
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.6)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, FISH) -- the pool's fish reached the bags; no catch claims it
    cast(ctl)
    ctl.advance(1.6) -- at 1002.4: more than 2 s after the first window opened, so a new window for both
    ctl.serverTime = 1795000002 -- time() moves on with the clock, as in the client
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, FISH)
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(#windows[1].verdicts, 0, "the window Catch rejected")
    local v = only(windows[2].verdicts, "the fishing window")
    T.eq(v.confirmed, true)
    T.eq(v.how, "window")
    T.eq(v.catchWindow, 2, "Catch's second window")
    noErrors(env, ctl)
  end)

  T.it("give a receipt that lands after the next window's READY to the window Catch confirmed it for", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl, FISHING, "Cast-1")
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true) -- at 1007: Catch's window 1
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    cast(ctl, FISHING, "Cast-2")
    ctl.advance(2.36)
    ctl.loot = { isFishing = true, slots = { slot(FISH2, 1, POOL2) } }
    ctl.fire("LOOT_READY", true) -- at 1009.5: window 2
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.3)
    receipt(ctl, FISH) -- window 1's fish, after window 2's READY
    ctl.advance(0.1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    receipt(ctl, FISH2)
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    local first, second = only(windows[1].verdicts, "window 1"), only(windows[2].verdicts, "window 2")
    T.eq(first.itemID, FISH)
    T.eq(first.confirmed, true)
    T.eq(first.how, "window")
    T.eq(first.catchWindow, 1)
    T.eq(second.itemID, FISH2)
    T.eq(second.how, "window")
    T.eq(second.catchWindow, 2)
    noErrors(env, ctl)
  end)

  T.it("give the catch after a mob window whose LOOT_CLOSED never came to the catch's own window", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl)
    ctl.advance(2)
    ctl.loot = { isFishing = false, slots = { slot(FISH, 1, MOB) } } -- the mob dropped the same fish
    ctl.fire("LOOT_READY", true) -- at 1002
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH) -- the mob's fish; its LOOT_CLOSED never arrives
    ctl.advance(1)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true) -- at 1003: the bobber
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, FISH)
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(#windows[1].verdicts, 0, "the mob window")
    local v = only(windows[2].verdicts, "the fishing window")
    T.eq(v.confirmed, true)
    T.eq(v.how, "window")
    T.eq(v.catchWindow, 2)
    noErrors(env, ctl)
  end)

  -- Verifier finding on this slice (a mob window that missed LOOT_CLOSED): Catch reads only item slots
  -- (Adapters/Catch.lua ReadSlots), so a mob window holding only money, only currency or only an item whose link does
  -- not read names no loot source for Catch. Its LOOT_CLOSED never comes, so Catch joins the bobber's read 1 s later to
  -- it (WindowFor: within 2 s, and the window never ended). The probe sees the mob's source and starts a second record at
  -- the bobber. The fish's verdict names Catch's window, which opened at the mob's read, but it belongs to the record
  -- whose read listed the fish.
  local function mobThenBobber(mobSlot, catchFirst, mode, fishLeft)
    local env, ctl, ns = setupFor(mode)
    items(ctl)
    inOrder(ctl, ns, catchFirst)
    cast(ctl)
    ctl.advance(2)
    ctl.loot = { isFishing = false, slots = { mobSlot } }
    ctl.fire("LOOT_READY", true) -- at 1002: the mob; its LOOT_CLOSED never arrives
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(1)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    if fishLeft then
      ctl.fire("LOOT_READY", false) -- at 1003: the bobber, auto-loot off
      ctl.fire("LOOT_OPENED", false, false)
      ctl.advance(0.5)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED") -- the fish is left in the window: unconfirmed 3 s later
    else
      ctl.fire("LOOT_READY", true) -- at 1003: the bobber
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.14)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.2)
      receipt(ctl, FISH)
    end
    ctl.advance(4)
    noErrors(env, ctl)
    return cap(env).windows
  end

  -- The fish's verdict sits in the bobber's record (windows[2]) and none in the mob's (windows[1]).
  local function fishFiledAtBobber(windows, mode, confirmed)
    T.eq(#windows, 2, mode)
    T.eq(#windows[1].verdicts, 0, mode .. ": the mob's record, whose reads never listed the fish")
    local v = only(windows[2].verdicts, mode .. ": the bobber's record, whose read listed the fish")
    T.eq(v.itemID, FISH, mode)
    T.eq(v.confirmed, confirmed, mode)
    T.eq(v.how, mode, mode)
    if mode == "window" then
      T.eq(v.catchWindow, 1, "Catch joined the bobber's read to the mob's window")
      T.eq(v.catchAt, 1002, "where Catch's window opened: the mob's read")
      T.eq(v.catchUnitAt, 1003, "the read that listed the fish")
    end
    return v
  end

  local MOB_ONLY = { -- SYNTHETIC: 99xxxx IDs; slot types from Enum.LootSlotType (docs/research/forever-api.md:113)
    { "money only", { slotType = 2, name = "12 Copper", qty = 0, texture = 991004, sources = { MOB, 12 } } },
    { "currency only", { slotType = 3, name = "Test Token", qty = 1, currencyID = 990790, texture = 991005,
      sources = { MOB, 1 } } },
    { "only an item whose link does not read", { qty = 1, quality = 1, texture = 991000, sources = { MOB, 1 } } },
  }
  for _, m in ipairs(MOB_ONLY) do
    for _, catchFirst in ipairs(ORDERS) do
      T.it(("give the catch after a mob window of %s that missed LOOT_CLOSED to the record that listed it (%s)")
        :format(m[1], orderName(catchFirst)), function()
        for _, mode in ipairs(MODES) do fishFiledAtBobber(mobThenBobber(m[2], catchFirst, mode), mode, true) end
      end)
    end
  end

  -- The same, with the bobber's first READY listing nothing and the fish's receipt before the READY that lists it:
  -- Catch holds the receipt, then claims it inside that READY, the read that also starts the probe's second record.
  -- With Catch's frame first the verdict comes before the probe has seen that read, and waits for it.
  for _, catchFirst in ipairs(ORDERS) do
    T.it(("give a held receipt's catch after a money-only mob window to the record whose read listed it (%s)")
      :format(orderName(catchFirst)), function()
      for _, mode in ipairs(MODES) do
        local env, ctl, ns = setupFor(mode)
        items(ctl)
        inOrder(ctl, ns, catchFirst)
        cast(ctl)
        ctl.advance(2)
        ctl.loot = { isFishing = false, slots = { MOB_ONLY[1][2] } }
        ctl.fire("LOOT_READY", true) -- at 1002: the mob, money only; its LOOT_CLOSED never arrives
        ctl.fire("LOOT_SLOT_CLEARED", 1)
        ctl.advance(1)
        ctl.loot = { isFishing = true, slots = {} }
        ctl.fire("LOOT_READY", true) -- at 1003: the bobber's first READY lists nothing
        ctl.advance(0.1)
        receipt(ctl, FISH) -- Catch holds it
        ctl.advance(0.15)
        ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
        ctl.fire("LOOT_READY", true) -- at 1003.25: lists the fish; Catch claims the held receipt inside it
        ctl.fire("LOOT_SLOT_CLEARED", 1)
        ctl.advance(0.14)
        ctl.loot = nil
        ctl.fire("LOOT_CLOSED")
        ctl.advance(4)
        noErrors(env, ctl)
        local windows = cap(env).windows
        T.eq(#windows, 2, mode)
        T.eq(#windows[1].verdicts, 0, mode .. ": the mob's record, whose reads never listed the fish")
        local v = only(windows[2].verdicts, mode .. ": the record whose read listed the fish")
        T.eq(v.itemID, FISH, mode)
        T.eq(v.confirmed, true, mode)
        T.eq(v.how, mode, mode)
        if mode == "window" then
          T.eq(v.catchAt, 1002, "Catch's window opened at the mob's read")
          T.eq(v.catchUnitAt, 1003.25, "the read that listed the fish")
        end
      end
    end)
  end

  -- Codex review of the whole branch, pass 1, finding 1: a verdict judged inside the read that listed its unit (a held
  -- receipt claimed there) reached the probe before that read when the client called Catch's frame first, and the
  -- probe filed it at once under any record already holding a read within READ_SLACK of it: the mob's record, whose
  -- bobber READY came a millisecond (or no time at all) before the read that listed the fish. It now waits for the
  -- probe's own read, then files it by every read the records hold: the nearer read wins, and equally near ones tie.
  local function heldAtListingRead(catchFirst, gap)
    local env, ctl, ns = setup()
    items(ctl)
    inOrder(ctl, ns, catchFirst)
    cast(ctl)
    ctl.advance(2)
    ctl.loot = { isFishing = false, slots = { MOB_ONLY[1][2] } }
    ctl.fire("LOOT_READY", true) -- at 1002: the mob, money only; its LOOT_CLOSED never arrives
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(1)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true) -- at 1003: the bobber's first READY lists nothing (the mob's record)
    receipt(ctl, FISH) -- Catch holds it
    ctl.advance(gap)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true) -- lists the fish from the pool (a second record); Catch claims the receipt inside it
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.advance(0.14)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(4)
    noErrors(env, ctl)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(#windows[1].verdicts, 0, "the mob's record, whose reads never listed the fish")
    return env, windows
  end

  for _, catchFirst in ipairs(ORDERS) do
    T.it(("file a verdict judged inside its listing read under that read's record, not one with a read 1 ms before (%s)")
      :format(orderName(catchFirst)), function()
      local _, windows = heldAtListingRead(catchFirst, 0.001)
      local v = only(windows[2].verdicts, "the record whose read listed the fish")
      T.eq(v.itemID, FISH)
      T.eq(v.confirmed, true)
      T.eq(v.how, "window")
      T.eq(v.catchUnitAt, 1003.001, "the read that listed the fish")
    end)

    T.it(("keep a verdict judged inside its listing read in the ring when another record holds a read at that GetTime (%s)")
      :format(orderName(catchFirst)), function()
      local env, windows = heldAtListingRead(catchFirst, 0)
      T.eq(#windows[2].verdicts, 0, "the records' reads at 1003 are equally near: neither can be told to be the one")
      local verdict
      for _, e in ipairs(cap(env).events) do
        if e.e == "CATCH_CONFIRMED" then verdict = e end
      end
      T.truthy(verdict, "the verdict is in the ring")
      T.eq(verdict.how, "none")
      T.eq(verdict.catchUnitAt, 1003)
    end)
  end

  -- Codex review of the whole branch, pass 2, finding 3: a held receipt claimed at one pool's READY, and another pool's
  -- READY at the same GetTime. With Catch's frame first the probe filed the waiting verdict at its own OnLoot of the
  -- first read, before the second read made the two records equally near; with the probe's frame first it went to the
  -- ring. The verdict now waits for the next frame in both orders, when both reads are recorded: a tie, so the ring.
  for _, catchFirst in ipairs(ORDERS) do
    T.it(("file a verdict judged inside a read only once every read of that GetTime is recorded (%s)")
      :format(orderName(catchFirst)), function()
      local env, ctl, ns = setup()
      items(ctl)
      inOrder(ctl, ns, catchFirst)
      ctl.loot = { isFishing = true, slots = {} }
      ctl.fire("LOOT_READY", true) -- at 1000: the first READY lists nothing
      receipt(ctl, FISH) -- Catch holds it
      ctl.advance(0.2)
      ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
      ctl.fire("LOOT_READY", true) -- at 1000.2: lists the fish; Catch claims the receipt inside it
      ctl.loot = { isFishing = true, slots = { slot(FISH2, 1, POOL2) } }
      ctl.fire("LOOT_READY", true) -- also at 1000.2: another pool, a second record
      ctl.advance(0.02) -- the next frame
      local windows = cap(env).windows
      T.eq(#windows, 2)
      T.eq(#windows[1].verdicts + #windows[2].verdicts, 0, "both records hold a read at 1000.2: neither can be told to be the one")
      local verdict
      for _, e in ipairs(cap(env).events) do
        if e.e == "CATCH_CONFIRMED" then verdict = e end
      end
      T.truthy(verdict, "the verdict is in the ring")
      T.eq(verdict.how, "none")
      T.eq(verdict.catchUnitAt, 1000.2)
      noErrors(env, ctl)
    end)
  end

  -- When no read follows (the probe never recorded the read that listed the unit), the waiting verdict goes to the ring
  -- by the next frame.
  T.it("keep a verdict judged inside a read the probe never records in the ring, by the next frame", function()
    local env, ctl, ns = setup()
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = FISH, qty = 1, kind = "fish", confirmed = true, inferred = false,
      windowID = 1, windowAt = 1000, unitAt = 1000 })
    local function inRing()
      for _, e in ipairs(cap(env).events) do
        if e.e == "CATCH_CONFIRMED" then return e end
      end
    end
    T.falsy(inRing(), "within the frame it waits for the read")
    ctl.advance(0.02) -- the next frame
    local v = inRing()
    T.truthy(v, "no read came: the ring")
    T.eq(v.how, "none")
    T.eq(v.catchUnitAt, 1000)
    T.eq(#(cap(env).windows or {}), 0)
    noErrors(env, ctl)
  end)

  for _, catchFirst in ipairs(ORDERS) do
    T.it(("give a fish left in its window after a money-only mob window to the record that listed it (%s)")
      :format(orderName(catchFirst)), function()
      for _, mode in ipairs(MODES) do fishFiledAtBobber(mobThenBobber(MOB_ONLY[1][2], catchFirst, mode, true), mode, false) end
    end)
  end

  -- Catch opens a new window for a read more than 2 s after its window's first one; the probe keeps one record
  -- while its window stays open (no LOOT_CLOSED, no new cast). The read is in that record, so its verdicts are too.
  T.it("file the verdicts of a window Catch opened inside a record under that record", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", false) -- at 1007: Catch's window 1
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(2.5)
    ctl.fire("LOOT_READY", false) -- at 1009.5, the window still open: Catch's window 2, the same record
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 1)
    local byWindow = {}
    for _, v in ipairs(windows[1].verdicts) do
      T.eq(v.how, "window")
      byWindow[v.catchWindow] = v
    end
    T.eq(#windows[1].verdicts, 2)
    T.truthy(byWindow[1] and byWindow[2], "a verdict from each of Catch's two windows")
    T.eq(byWindow[2].catchAt, 1009.5, "where Catch's second window opened")
    noErrors(env, ctl)
  end)

  -- Codex review of this slice, pass 1, finding 1: read times rounded to the millisecond tied two windows whose reads
  -- were 0.3 ms apart (only the stub's clock does that: the client's GetTime is one value per frame), and the first
  -- window's verdict went to the second. The probe matches the exact GetTime Catch saw.
  T.it("tell apart two windows whose reads were less than a millisecond apart", function()
    local env, ctl = setup()
    items(ctl)
    ctl.clock = 1000.0001
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true) -- Catch's window 1
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- its fish is left: unconfirmed 3 s later
    ctl.clock = 1000.0004
    ctl.loot = { isFishing = true, slots = { slot(FISH2, 1, POOL2) } }
    ctl.fire("LOOT_READY", true) -- window 2, from another source
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(only(windows[1].verdicts, "window 1").itemID, FISH)
    T.eq(only(windows[2].verdicts, "window 2").itemID, FISH2)
    noErrors(env, ctl)
  end)

  -- Codex pass 2, finding 1: two records holding a read at exactly the verdict's GetTime cannot be told apart, so the
  -- verdict goes to the ring rather than to the newer record.
  T.it("keep a verdict whose opening read two records hold at the same GetTime in the ring", function()
    local env, ctl = setup()
    items(ctl)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true) -- at 1000: Catch's window 1
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.fire("LOOT_READY", true) -- the same GetTime: a mob's window, a second record
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.2)
    receipt(ctl, FISH) -- confirms window 1's fish
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(#windows[1].verdicts + #windows[2].verdicts, 0, "neither record can be told to be the one")
    -- The verdict comes inside the receipt's event, so the ring holds it before or after that CHAT_MSG_LOOT,
    -- depending on which frame the client calls first.
    local verdict
    for _, e in ipairs(cap(env).events) do
      if e.e == "CATCH_CONFIRMED" then verdict = e end
    end
    T.truthy(verdict, "the verdict is in the ring")
    T.eq(verdict.how, "none")
    T.eq(verdict.itemID, FISH)
    noErrors(env, ctl)
  end)

  -- The verifier's z1 (contrived): two pools' READYs in one frame, at the same GetTime, each a fishing window and a record
  -- of its own. Both records hold the read that listed each fish, equally near, so both verdicts go to the ring: never
  -- to the wrong record. (Whether the client fires two windows' READYs in one frame is not client-verified.)
  for _, catchFirst in ipairs(ORDERS) do
    T.it(("keep the verdicts of two pools' READYs at the same GetTime in the ring, never in a wrong record (%s)")
      :format(orderName(catchFirst)), function()
      local env, ctl, ns = setup()
      items(ctl)
      inOrder(ctl, ns, catchFirst)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
      ctl.fire("LOOT_READY", true) -- at 1007
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.loot = { isFishing = true, slots = { slot(FISH2, 1, POOL2) } }
      ctl.fire("LOOT_READY", true) -- also at 1007: another pool, a second record
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.14)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.2)
      receipt(ctl, FISH)
      receipt(ctl, FISH2)
      ctl.advance(4)
      local windows = cap(env).windows
      T.eq(#windows, 2)
      T.eq(#windows[1].verdicts + #windows[2].verdicts, 0, "neither record can be told to be the one")
      local ring = {}
      for _, e in ipairs(cap(env).events) do
        if e.e == "CATCH_CONFIRMED" then ring[e.itemID] = e end
      end
      for _, id in ipairs({ FISH, FISH2 }) do
        T.truthy(ring[id], "the ring holds the verdict for " .. id)
        T.eq(ring[id].how, "none", id)
        T.eq(ring[id].catchUnitAt, 1007, id)
      end
      noErrors(env, ctl)
    end)
  end

  -- Closeout verifier, E1 to E3d: the probe looked for the read a verdict names only in its RECENT_WINDOWS (8) newest
  -- records. Eight more loot windows inside Catch's 3 s (clams opened from the bags, mobs looted) put the read in an
  -- older record: the verdict went to the ring, or, where the newer of two records holding a read at that GetTime was
  -- still among the 8, to that wrong record. Every record still in capture.windows counts.
  local function clam(k) return ("Item-0-1-2-3-990700-0000EF%04d"):format(k) end -- opened from the bags
  local function corpse(k) return ("Creature-0-1-2-3-%d-0000CD%04d"):format(990810 + k, k) end
  -- `count` loot windows that are no catch, `gap` seconds apart: each auto-looted from its own source (item 992000 + k,
  -- SYNTHETIC), then its receipt.
  local function otherWindows(ctl, count, gap, source)
    for k = 1, count do
      ctl.advance(gap)
      ctl.loot = { isFishing = false, slots = { slot(992000 + k, 1, source(k)) } }
      ctl.fire("LOOT_READY", true)
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      receipt(ctl, 992000 + k)
    end
  end

  local function ringVerdicts(env)
    local ring = {}
    for _, e in ipairs(cap(env).events) do
      if e.e == "CATCH_CONFIRMED" or e.e == "CATCH_UNCONFIRMED" then ring[#ring + 1] = e end
    end
    return ring
  end

  -- A fish at 1007, then 8 clams one every 0.35 s, all before Catch judges the fish: left in its window (E1, unconfirmed
  -- at 1010.55), or taken with its receipt 2.9 s after the close (E2, confirmed at 1010.04).
  for _, taken in ipairs({ false, true }) do
    for _, catchFirst in ipairs(ORDERS) do
      T.it(("file a fish's verdict under its record after 8 newer loot windows: %s (%s)"):format(
        taken and "taken, its receipt late (E2)" or "left in its window (E1)", orderName(catchFirst)), function()
        local env, ctl, ns = setup()
        items(ctl)
        inOrder(ctl, ns, catchFirst)
        cast(ctl)
        ctl.advance(7)
        ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
        ctl.fire("LOOT_READY", true) -- at 1007
        if taken then ctl.fire("LOOT_SLOT_CLEARED", 1) end
        ctl.advance(taken and 0.14 or 0.5)
        ctl.loot = nil
        ctl.fire("LOOT_CLOSED")
        otherWindows(ctl, 8, 0.25, clam)
        if taken then
          ctl.advance(0.1)
          receipt(ctl, FISH) -- at 1010.04, inside Catch's 3 s
        end
        ctl.advance(10)
        noErrors(env, ctl)
        local windows = cap(env).windows
        T.eq(#windows, 9, "the fish's record and 8 newer ones")
        local v = only(windows[1].verdicts, "the record whose read listed the fish")
        T.eq(v.itemID, FISH)
        T.eq(v.confirmed, taken)
        if not taken then T.eq(v.reason, "leftInWindow") end
        T.eq(v.how, "window")
        T.eq(v.catchUnitAt, 1007)
        T.eq(#ringVerdicts(env), 0, "no verdict in the ring")
      end)
    end
  end

  -- The same eviction for receipts: a receipt goes to every record whose receipt period covers it (RECEIPT_TAIL after
  -- its end), however many newer records came since. In E2 the fish's receipt comes 2.9 s after its record's close,
  -- behind 8 clams' records; that record must hold it, or the capture report, which backs a confirmation only with the
  -- receipts its own Catch window's records hold, finds nothing behind the fish's confirmation.
  for _, catchFirst in ipairs(ORDERS) do
    T.it(("keep a fish's receipt in its record after 8 newer loot windows (E2, %s)"):format(orderName(catchFirst)), function()
      local env, ctl, ns = setup()
      items(ctl)
      inOrder(ctl, ns, catchFirst)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
      ctl.fire("LOOT_READY", true) -- at 1007
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.14)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED") -- at 1007.14: the record's receipt period runs to 1012.14
      otherWindows(ctl, 8, 0.25, clam)
      ctl.advance(0.1)
      receipt(ctl, FISH) -- at 1010.04
      ctl.advance(10)
      ctl.fire("ZONE_CHANGED")
      noErrors(env, ctl)
      local windows = cap(env).windows
      T.eq(#windows, 9)
      local fish = 0
      for _, r in ipairs(windows[1].receipts) do
        if r.itemID == FISH then fish = fish + 1 end
      end
      T.eq(fish, 1, "the fish's record holds its receipt")
      T.eq(#windows[1].receipts, 9, "and every clam's: each came inside its receipt period")
      local lines = assert(loadfile("tools/capture-report.lua"))().lines(env.AzerothAquariumDB)
      local score
      for i, l in ipairs(lines) do
        if l:find("^window 1%.1 ") then
          for k = i + 1, #lines do
            if lines[k]:find("^  score: ") then score = lines[k] break end
          end
          break
        end
      end
      T.truthy(score and score:find("^  score: ok %(listed 990001x1; received 990001x1 .*; confirmed 990001x1%)$"),
        "the fish's record scores ok: " .. tostring(score))
    end)
  end

  -- Two pools' READYs at one GetTime (1007), the first pool's fish left (E3), or taken with its receipt too late (E3c);
  -- the second's fish taken and confirmed. Then 7 loot windows, clams (E3, E3c) or mobs (E3d), keep the second record
  -- among the 8 newest but not the first. At 1010.05 Catch judges the first fish: two records hold the read at 1007, so
  -- the ring, never the second record.
  local SAME_TIME = {
    { "the first fish left, then 7 clams (E3)", false, clam },
    { "the first fish taken, its receipt too late, then 7 clams (E3c)", true, clam },
    { "the first fish left, then 7 mobs (E3d)", false, corpse },
  }
  for _, case in ipairs(SAME_TIME) do
    for _, catchFirst in ipairs(ORDERS) do
      T.it(("keep the verdict of a read two records hold in the ring after 7 newer loot windows: %s (%s)"):format(case[1],
        orderName(catchFirst)), function()
        local firstTaken, source = case[2], case[3]
        local env, ctl, ns = setup()
        items(ctl)
        inOrder(ctl, ns, catchFirst)
        cast(ctl)
        ctl.advance(7)
        ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
        ctl.fire("LOOT_READY", true) -- at 1007
        if firstTaken then ctl.fire("LOOT_SLOT_CLEARED", 1) end
        ctl.loot = { isFishing = true, slots = { slot(FISH2, 1, POOL2) } }
        ctl.fire("LOOT_READY", true) -- also at 1007: another pool, a second record; Catch's first window ends here
        ctl.fire("LOOT_SLOT_CLEARED", 1)
        ctl.advance(0.14)
        ctl.loot = nil
        ctl.fire("LOOT_CLOSED")
        receipt(ctl, FISH2)
        otherWindows(ctl, 7, 0.3, source)
        if firstTaken then
          ctl.advance(0.4)
          receipt(ctl, FISH) -- at 1010.34: Catch judged the first fish at 1010.05
        end
        ctl.advance(10)
        noErrors(env, ctl)
        local windows = cap(env).windows
        T.eq(#windows, 9, "the two pools' records and 7 newer ones")
        T.eq(#windows[1].verdicts + #windows[2].verdicts, 0, "neither record can be told to be the one")
        local first
        for _, e in ipairs(ringVerdicts(env)) do
          if e.itemID == FISH then first = e end
        end
        T.truthy(first, "the ring holds the first fish's verdict")
        T.eq(first.confirmed, false)
        T.eq(first.reason, firstTaken and "noReceipt" or "leftInWindow")
        T.eq(first.how, "none")
        T.eq(first.catchUnitAt, 1007)
      end)
    end
  end

  -- Codex pass 3, finding 1: reads a millisecond either side of windowAt are equally near, though in floating point
  -- one distance comes out a hair shorter: a tie, so the ring.
  T.it("treat reads a millisecond either side of windowAt as equally near: a tie, so the ring", function()
    local env, ctl, ns = setup()
    ctl.clock = 1000.001
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.fire("LOOT_READY", true) -- a mob's window
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.clock = 1000.003
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true) -- another source: a second record
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = FISH, qty = 1, kind = "fish", confirmed = true, inferred = false,
      windowID = 2, windowAt = 1000.002 })
    local windows = cap(env).windows
    T.eq(#windows, 2)
    T.eq(#windows[1].verdicts + #windows[2].verdicts, 0, "neither record can be told to be the one")
    local verdict
    for _, e in ipairs(cap(env).events) do
      if e.e == "CATCH_CONFIRMED" then verdict = e end
    end
    T.truthy(verdict, "the verdict is in the ring")
    T.eq(verdict.how, "none")
    noErrors(env, ctl)
  end)

  -- GetTime has millisecond precision, and that it holds one value for the whole frame is not client-verified: Catch
  -- and the probe may read it a tick apart at one event, so a read within READ_SLACK of windowAt is that read.
  T.it("take a read a millisecond off windowAt as the opening read, and nothing further off", function()
    local env, ctl, ns = setup()
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", true) -- at 1000: the record's read
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = FISH, qty = 1, kind = "fish", confirmed = false, reason = "noReceipt",
      windowID = 1, windowAt = 1000.001 })
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = FISH, qty = 1, kind = "fish", confirmed = false, reason = "noReceipt",
      windowID = 2, windowAt = 1000.003 })
    local v = only(cap(env).windows[1].verdicts, "the verdict a tick off")
    T.eq(v.catchWindow, 1)
    local ring = cap(env).events
    T.eq(ring[#ring].catchWindow, 2, "3 ms off is another read")
    T.eq(ring[#ring].how, "none")
    noErrors(env, ctl)
  end)

  -- Codex pass 1, finding 2: a record whose reads came at 1001 and 1003.6 does not hold the read at 1003.5 that the
  -- probe never saw (capture was off), so the verdict of the Catch window that read opened goes to the ring.
  T.it("never file a verdict under a record whose reads only surround the read that opened its window", function()
    local env, ctl = setup()
    items(ctl)
    cast(ctl)
    ctl.advance(1)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", false) -- at 1001: Catch's window 1 and the record's first read; no LOOT_CLOSED
    ctl.advance(2.5)
    ctl.slash("capture off")
    ctl.fire("LOOT_READY", false) -- at 1003.5, more than 2 s on: Catch's window 2, which the probe does not record
    ctl.slash("capture on")
    ctl.advance(0.1)
    ctl.fire("LOOT_READY", false) -- at 1003.6: window 2 again for Catch; the open record takes the read
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 1)
    T.eq(only(windows[1].verdicts, "only window 1's verdict").catchWindow, 1)
    local ring = cap(env).events
    T.eq(ring[#ring].e, "CATCH_UNCONFIRMED")
    T.eq(ring[#ring].how, "none")
    T.eq(ring[#ring].catchWindow, 2)
    noErrors(env, ctl)
  end)

  T.it("keep the verdict of a window whose read the probe never saw (capture was off) in the ring, not a record", function()
    local env, ctl = setup()
    items(ctl)
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.fire("LOOT_READY", true) -- at 1000: a mob window; its LOOT_CLOSED never comes, so its record stays open
    ctl.slash("capture off")
    ctl.advance(3)
    cast(ctl)
    ctl.advance(4)
    ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
    ctl.fire("LOOT_READY", false) -- at 1007: Catch's window 2, which the probe does not record
    ctl.advance(0.5)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED") -- the fish is left: Catch reports it unconfirmed 3 s later
    ctl.slash("capture on")
    ctl.advance(4)
    local windows = cap(env).windows
    T.eq(#windows, 1, "only the mob window was recorded")
    T.eq(#windows[1].verdicts, 0, "the verdict is not the mob window's")
    local ring = cap(env).events
    T.eq(ring[#ring].e, "CATCH_UNCONFIRMED")
    T.eq(ring[#ring].how, "none")
    T.eq(ring[#ring].catchWindow, 2)
    T.eq(ring[#ring].catchAt, 1007)
    noErrors(env, ctl)
  end)
end)

T.describe("The window buffer's capacity", function()
  T.it("keeps every fishing window through 2 hours of crafting noise", function()
    local env, ctl = setup()
    for i = 1, 3 do fishOnce(ctl, FISH, "Cast-" .. i) end
    local before = {}
    for i, w in ipairs(cap(env).windows) do before[i] = names(w.ev) end
    ctl.advance(60)
    local craftStart = ctl.clock
    -- A craft every 3 s for 2 hours: the cast, its item, the bag updates, the "You create" line, and
    -- now and then a skill-up.
    for n = 1, 2400 do
      ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-c" .. n, CRAFT)
      ctl.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-c" .. n, CRAFT)
      ctl.fire("ITEM_PUSH", 0, 991000)
      ctl.fire("BAG_UPDATE_DELAYED")
      ctl.fire("CHAT_MSG_LOOT", "You create: " .. link(990400) .. ".", "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
      ctl.fire("BAG_UPDATE_DELAYED")
      if n % 10 == 0 then ctl.fire("CHAT_MSG_SKILL", "Your skill in Tailoring has increased.") end
      ctl.advance(3)
    end
    local windows = cap(env).windows
    T.eq(#windows, 3)
    for i, w in ipairs(windows) do
      T.deepEq(names(w.ev), before[i], "window " .. i .. " is intact")
      T.eq(#w.receipts, 1)
    end
    local ring = cap(env).events
    T.truthy(#ring <= 600)
    for _, e in ipairs(ring) do
      if e.t >= craftStart then
        T.truthy(e.e ~= "BAG_UPDATE_DELAYED" and e.e ~= "ITEM_PUSH" and e.e:sub(1, 15) ~= "UNIT_SPELLCAST_",
          "noise in the ring: " .. e.e)
      end
    end
    noErrors(env, ctl)
  end)

  T.it("is capped by window count: the 401st window drops the oldest whole window", function()
    local env, ctl = setup()
    for i = 1, 401 do
      ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, ("Creature-0-1-2-3-990800-%010d"):format(i)) } }
      ctl.fire("LOOT_READY", true)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(3)
    end
    local windows = cap(env).windows
    T.eq(#windows, 400)
    T.eq(windows[1].id, "1.2", "the first window went")
    T.eq(windows[400].id, "1.401")
    T.deepEq(names(windows[1].ev), { "LOOT_READY", "LOOT_CLOSED" }, "whole windows, never part of one")
    noErrors(env, ctl)
  end)

  T.it("keeps at most 30 receipts and 30 verdicts in one record, counting the extra verdicts", function()
    local env, ctl, ns = setup()
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", false)
    for _ = 1, 35 do receipt(ctl, FISH2) end
    for _ = 1, 35 do
      ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = FISH, qty = 1, kind = "fish", confirmed = false, reason = "noReceipt" })
    end
    local w = cap(env).windows[1]
    T.eq(#w.receipts, 30)
    T.eq(#w.verdicts, 30)
    T.eq(w.verdictsDropped, 5)
    noErrors(env, ctl)
  end)

  T.it("keeps at most 200 events in one record and counts the rest", function()
    local env, ctl = setup()
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", false)
    for _ = 1, 249 do
      ctl.fire("BAG_UPDATE_DELAYED")
      ctl.advance(0.1)
    end
    local w = cap(env).windows[1]
    T.eq(#w.ev, 200)
    T.eq(w.dropped, 50)
    noErrors(env, ctl)
  end)
end)

T.describe("Window fields for the open questions", function()
  T.it("keep the cast's channel even when its spellID is secret, and a CHANNEL_STOP that comes after the READY", function()
    local env, ctl = setup()
    local SECRET = -990999
    env.issecretvalue = function(v) return v == SECRET end
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", SECRET)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.05)
    ctl.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", SECRET)
    local c = cap(env).windows[1].cast
    T.eq(c.start.spell, "<secret>")
    T.eq(c.start.t, 1000)
    T.eq(c.stop.spell, "<secret>")
    T.eq(c.stop.t, 1007.05)
    noErrors(env, ctl)
  end)

  T.it("never take a secret IsFishingLoot() for fishing loot (a secret is never tested)", function()
    local env, ctl = setup()
    local hidden = setmetatable({}, { __tostring = function() return "hidden" end }) -- truthy, but unusable
    env.issecretvalue = function(v) return v == hidden end
    ctl.api("IsFishingLoot", function() return hidden end)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    T.eq(cap(env).windows[1].ev[1].isFishing, "<secret>")
    T.eq(#cap(env).catches, 0, "no catch record from a reading that cannot be used")
    noErrors(env, ctl)
  end)

  T.it("survive a loot count the client hides (a secret is never used as a number)", function()
    local env, ctl = setup()
    local hidden = setmetatable({}, { __tostring = function() return "hidden" end }) -- unusable as a number
    env.issecretvalue = function(v) return v == hidden end
    ctl.api("GetNumLootItems", function() return hidden end)
    ctl.loot = { isFishing = true, slots = { slot(FISH) } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    local ev = cap(env).windows[1].ev
    T.eq(ev[1].n, "<secret>")
    T.eq(#ev[1].slots, 0)
    T.eq(ev[2].n, "<secret>")
    noErrors(env, ctl)
  end)

  T.it("LOOT_CLOSED records what GetNumLootItems() and IsFishingLoot() read at the close", function()
    local env, ctl = setup()
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH), slot(JUNK) } }
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.loot = { isFishing = true, slots = { slot(JUNK) } } -- the player closed it with the junk left
    ctl.fire("LOOT_CLOSED")
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    local ev = cap(env).windows[1].ev
    T.eq(ev[3].e, "LOOT_CLOSED")
    T.eq(ev[3].n, 1)
    T.eq(ev[3].isFishing, true)
    T.eq(ev[4].n, 0)
    T.eq(ev[4].isFishing, false)
    local ring = cap(env).events
    T.eq(ring[#ring].e, "LOOT_CLOSED")
    T.eq(ring[#ring].n, 0, "the ring has the same fields")
    noErrors(env, ctl)
  end)

  T.it("READY and OPENED record each slot's source kind, ID and spawn tag, so a pool repeating shows", function()
    local env, ctl = setup()
    for i = 1, 2 do
      cast(ctl, FISHING, "Cast-" .. i)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH, 1, POOL) } }
      ctl.fire("LOOT_READY", true)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(1)
    end
    local windows = cap(env).windows
    T.eq(#windows, 2)
    for i = 1, 2 do
      local s = windows[i].ev[1].slots[1]
      T.eq(s.srcKind, "GameObject")
      T.eq(s.srcId, 990900)
      T.eq(s.srcTag, "4E2A3B", "the last 6 characters of the source GUID")
      T.eq(windows[i].ev[1].n, 1)
    end
    noErrors(env, ctl)
  end)

  -- Codex pass 2, finding 4: Catch infers fishing only when every source of every slot is a GameObject.
  -- Codex review of this slice, pass 1, finding 3: with only the first source's ID and tag kept, tools/replay.lua could
  -- not rebuild the others, so a re-read naming only a later source split a window Catch kept whole.
  T.it("record the kind, ID and spawn tag of every source a slot merges, not just the first", function()
    local env, ctl = setup()
    ctl.loot = { isFishing = false, slots = { { link = link(FISH), name = "Test Item", qty = 2, quality = 1,
      texture = 991000, sources = { POOL, 1, MOB, 1 } } } }
    ctl.fire("LOOT_READY", true)
    local s = cap(env).windows[1].ev[1].slots[1]
    T.eq(s.srcKind, "GameObject")
    T.deepEq(s.srcKinds, { "GameObject", "Creature" })
    T.deepEq(s.srcIds, { 990900, 990800 })
    T.deepEq(s.srcTags, { "4E2A3B", "0BEEF1" }, "the last 6 characters of each GUID")
    noErrors(env, ctl)
  end)

  T.it("never tags a player's GUID among the sources a slot merges (false holds its place)", function()
    local env, ctl = setup()
    ctl.loot = { isFishing = false, slots = { { link = link(FISH), name = "Test Item", qty = 2, quality = 1,
      texture = 991000, sources = { "Player-1-0000000B", 1, POOL, 1 } } } }
    ctl.fire("LOOT_READY", true)
    local s = cap(env).windows[1].ev[1].slots[1]
    T.deepEq(s.srcKinds, { "Player", "GameObject" })
    T.deepEq(s.srcIds, { false, 990900 })
    T.deepEq(s.srcTags, { false, "4E2A3B" })
    noErrors(env, ctl)
  end)

  T.it("never tags a player's GUID, nor a secret one", function()
    local env, ctl = setup()
    local SECRET = "GameObject-0-1-2-3-990900-0000SECRET"
    env.issecretvalue = function(v) return v == SECRET end
    ctl.loot = { isFishing = false, slots = { slot(FISH, 1, "Player-1-0000000B"), slot(JUNK, 1, SECRET) } }
    ctl.fire("LOOT_READY", false)
    local slots = cap(env).windows[1].ev[1].slots
    T.eq(slots[1].srcKind, "Player")
    T.eq(slots[1].srcTag, nil)
    T.eq(slots[2].srcTag, nil)
    noErrors(env, ctl)
  end)

  T.it("keeps LOOT_SLOT_CLEARED's slot index and a UI error inside the window", function()
    local env, ctl = setup()
    cast(ctl)
    ctl.advance(7)
    ctl.loot = { isFishing = true, slots = { slot(FISH), slot(JUNK) } }
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_SLOT_CLEARED", 2)
    ctl.fire("UI_ERROR_MESSAGE", 3, "Inventory is full.")
    local ev = cap(env).windows[1].ev
    T.deepEq(names(ev), { "LOOT_READY", "LOOT_SLOT_CLEARED", "UI_ERROR_MESSAGE" })
    T.eq(ev[2].slot, 2)
    T.eq(ev[3].errorType, 3)
    T.eq(ev[3].message, "Inventory is full.")
    noErrors(env, ctl)
  end)
end)

-- tools/capture-report.lua, as a library: Report.lines(db) returns the report's lines.
local Report = assert(loadfile("tools/capture-report.lua"))()

local function hasLine(lines, pattern)
  for _, l in ipairs(lines) do
    if l:find(pattern, 1, true) then return l end
  end
  return nil
end

local function showLines(lines) return "\n" .. table.concat(lines, "\n") end

T.describe("The capture report", function()
  T.it("reads the committed crafting capture, which predates windows, errors and the self-test", function()
    local db = Report.load("fixtures/captures/capture-20261201-043743-1.lua")
    local lines = Report.lines(db)
    T.truthy(hasLine(lines, "windows 0, errors 0"), showLines(lines))
    T.truthy(hasLine(lines, "client 1.60.1 build 71139 toc 16001"), showLines(lines))
    T.truthy(hasLine(lines, "self-test: none recorded"), showLines(lines))
  end)

  T.it("prints each window's events, its cast, receipts and verdicts, scored against the raw events", function()
    local env, ctl = setup()
    items(ctl)
    fishOnce(ctl, FISH, "Cast-1")
    local lines = Report.lines(env.AzerothAquariumDB)
    local text = showLines(lines)
    T.truthy(hasLine(lines, "window 1.1 at +0.000"), text)
    T.truthy(hasLine(lines, "cast: SENT 990100 Fishing -7.000"), text)
    T.truthy(hasLine(lines, "+0.000 LOOT_READY auto=true fishing=true n=1 [990001x1 GameObject:990900 #4E2A3B]"), text)
    T.truthy(hasLine(lines, "+0.140 LOOT_CLOSED n=0 fishing=false"), text)
    T.truthy(hasLine(lines, "+0.340 CHAT_MSG_LOOT mine 990001x1"), text)
    T.truthy(hasLine(lines, "verdict +0.340 CONFIRMED 990001x1 fish window"), text)
    T.truthy(hasLine(lines, "score: ok (listed 990001x1; received 990001x1; confirmed 990001x1)"), text)
  end)

  -- A window as the probe records it, written out by hand: a fishing window whose fish was received but
  -- never confirmed, the trace a broken pipeline leaves.
  local function chat(r)
    return { t = r.t, e = "CHAT_MSG_LOOT", mine = true, itemID = r.itemID, count = r.count }
  end

  local function window(id, t0, extra)
    local w = { id = id, t0 = t0, ev = {}, receipts = {}, verdicts = {}, closes = 1, ended = "tail",
      cast = { spell = FISHING, name = "Fishing", t = t0 - 6 } }
    for k, v in pairs(extra or {}) do w[k] = v end
    -- Give hand-written reads the matching links and GUID tags that
    -- ReadSlot records. Damage tests change the completed rows.
    local hasChat = false
    for _, e in ipairs(w.ev) do
      if e.e == "CHAT_MSG_LOOT" then hasChat = true end
      for _, sl in ipairs(e.slots or {}) do
        if sl.itemID then sl.link = link(sl.itemID) end
        if sl.srcKind and sl.srcKind ~= "Player" and not sl.srcTag then
          sl.srcTag = sl.srcKind == "Creature" and "0BEEF1" or "4E2A3B"
        end
      end
    end
    -- A copied receipt has no second chat event. For overlapping
    -- windows, nextAt marks the first read of the next window.
    local nextAt = w.nextAt
    if nextAt then w.ended, w.nextAt = "next", nil end
    if not hasChat then
      for _, r in ipairs(w.receipts) do
        if not nextAt or r.t < nextAt then
          local at = #w.ev + 1
          while at > 1 and w.ev[at - 1].t > r.t do at = at - 1 end
          table.insert(w.ev, at, chat(r))
        end
      end
    end
    return w
  end
  local function ready(t, isFishing, n, id, tag)
    local slots = {}
    if n > 0 then slots[1] = { itemID = id, qty = 1, srcKind = "GameObject", srcId = 990900, srcTag = tag } end
    return { t = t, e = "LOOT_READY", autoLoot = true, isFishing = isFishing, n = n, slots = slots }
  end
  local function closed(t, n) return { t = t, e = "LOOT_CLOSED", n = n, isFishing = false } end

  -- Missing is not false. Scoring a verdict without its decision blames the
  -- pipeline for a missed catch. Losing the event name can invent a non-fishing read.
  for _, missing in ipairs({ "e", "confirmed" }) do
    T.it("skips fishing conclusions when the window record loses " .. missing, function()
      local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
        receipts = { { t = 100.3, itemID = FISH, count = 1 } },
        verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
      local row = missing == "e" and w.ev[1] or w.verdicts[1]
      row[missing] = nil
      local lines = Report.lines({ schema = 4, capture = { windows = { w } } })
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.falsy(hasLine(lines, "open questions:"), showLines(lines))
      T.truthy(hasLine(lines, "damaged window list"), showLines(lines))
      if missing == "confirmed" then T.truthy(hasLine(lines, "UNKNOWN 990001x1"), showLines(lines)) end
      -- Losing the event name must not hide the slot evidence.
      if missing == "e" then T.truthy(hasLine(lines, "990001x1 GameObject:990900"), showLines(lines)) end
    end)
  end

  -- BeginWindow initializes all three lists. Treating a missing one as
  -- empty invents a missed catch, an unbacked verdict or a non-fishing read.
  for _, missing in ipairs({ "ev", "receipts", "verdicts" }) do
    T.it("leaves a window without " .. missing .. " unscored", function()
      local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
        receipts = { { t = 100.3, itemID = FISH, count = 1 } },
        verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
      w[missing] = nil
      local lines = Report.lines({ schema = 4, capture = { windows = { w } } })
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "damaged window list"), showLines(lines))
    end)
  end

  -- Counting only the remaining slot keys misses a removed tail or whole list.
  for _, name in ipairs({ "LOOT_READY", "LOOT_OPENED" }) do
    for _, keep in ipairs({ true, false }) do
      T.it("detects a truncated " .. name .. " read, first slot kept " .. tostring(keep), function()
        local e = ready(100, true, 2, FISH, "4E2A3B")
        e.e = name
        if not keep then e.slots = nil end
        local w = window("1.1", 100, { ev = { e, closed(100.1, 0) } })
        local lines = Report.lines({ capture = { windows = { w } } })
        T.falsy(hasLine(lines, "score:"), showLines(lines))
        T.truthy(hasLine(lines, name), showLines(lines))
      end)
    end
  end

  -- SavedData creates windows at account schema 2. An older capture
  -- never had it. An empty table is still a valid zero-window session.
  for _, schema in ipairs({ 1, 2, 3, 4 }) do
    T.it("distinguishes absent and empty window lists for schema " .. schema, function()
      local lines = Report.lines({ schema = schema, capture = {} })
      T.eq(hasLine(lines, "damaged window list") ~= nil, schema >= 2)
      T.eq(hasLine(lines, "open questions:") ~= nil, schema == 1)
      local empty = Report.lines({ schema = schema, capture = { windows = {} } })
      T.truthy(hasLine(empty, "open questions:"))
    end)
  end

  -- Start from a complete replay trace. A lost receipt field can fabricate
  -- an UNBACKED verdict. Losing the opening read also invalidates scoring.
  for _, change in ipairs({
    { "empty event list", function(w) w.ev = {} end },
    { "only a close", function(w) w.ev = { closed(w.t0, 0) } end },
    { "missing start time", function(w) w.t0 = nil end },
    { "missing event time", function(w) w.ev[1].t = nil end },
    { "missing read count", function(w) w.ev[1].n = nil end },
    { "missing receipt item", function(w) w.receipts[1].itemID = nil end },
    { "missing receipt count", function(w) w.receipts[1].count = nil end },
    { "missing receipt time", function(w) w.receipts[1].t = nil end },
    { "missing verdict item", function(w) w.verdicts[1].itemID = nil end },
    { "missing verdict quantity", function(w) w.verdicts[1].qty = nil end },
    { "missing verdict time", function(w) w.verdicts[1].t = nil end },
  }) do
    T.it("withholds scores for " .. change[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      T.truthy(hasLine(Report.lines(db), "score: ok"), "clean trace")
      change[2](db.capture.windows[1])
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "window 1.2 at"), "later window remains visible")
    end)
  end

  -- The mismatch fixture really listed two fish but confirmed only one.
  -- Replacing a bad stack size with one hides SHORT. Non-items can have
  -- zero or no quantity and must never suppress a valid score.
  local function stackMismatch()
    return Report.load("fixtures/replay/mismatch/stack-counted-as-one.lua")
  end
  T.it("scores a real stack mismatch alongside money and empty slots", function()
    local db = stackMismatch()
    local read = db.capture.windows[3].ev[1]
    read.slots[2], read.slots[3], read.n = { slotType = 2, qty = 0 }, { slotType = 0 }, 3
    T.truthy(hasLine(Report.lines(db), "SHORT 990001 (received 2, confirmed 1)"))
  end)

  for _, qty in ipairs({ false, "2", 0, -1, 1.5, 2 ^ 53, "absent" }) do
    T.it("withholds scores when the stack quantity is " .. tostring(qty), function()
      local db = stackMismatch()
      local stackSlot = db.capture.windows[3].ev[1].slots[1]
      stackSlot.qty = qty
      if qty == "absent" then stackSlot.qty = nil end
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "990001x" .. tostring(stackSlot.qty) .. " GameObject:990950 #0B0B03"))
    end)
  end

  -- A legitimate secret is evidence, not a corrupt row or a known stack of one.
  T.it("shows a secret item quantity without scoring any window or reporting damage", function()
    local db = stackMismatch()
    db.capture.windows[3].ev[1].slots[1].qty = "<secret>"
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"), showLines(lines))
    T.falsy(hasLine(lines, "open questions:"))
    T.truthy(hasLine(lines, "secret item quantity, scoring and open questions skipped"))
    T.falsy(hasLine(lines, "damaged window"))
    T.truthy(hasLine(lines, "990001x<secret> GameObject:990950 #0B0B03"))
    T.truthy(hasLine(lines, "window 1.4 at"))
  end)

  T.it("skips scoring an item with both a secret link and a secret stack size", function()
    local db = stackMismatch()
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.link, sl.itemID, sl.qty = "<secret>", nil, "<secret>"
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"), showLines(lines))
    T.truthy(hasLine(lines, "secret item quantity"))
  end)

  for _, change in ipairs({
    { "lost link and ID", function(sl) sl.link, sl.itemID = nil, nil end },
    { "invalid quantity with a secret link", function(sl) sl.link, sl.itemID, sl.qty = "<secret>", nil, false end },
    { "missing quantity with a secret link", function(sl) sl.link, sl.itemID, sl.qty = "<secret>", nil, nil end },
  }) do
    T.it("flags a damaged item slot with " .. change[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      change[2](db.capture.windows[3].ev[1].slots[1])
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "damaged window list"))
    end)
  end

  T.it("distinguishes a hidden link with a readable stack size from a damaged item slot", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.link, sl.itemID = "<secret>", nil
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"), showLines(lines))
    T.truthy(hasLine(lines, "secret item link"))
    T.truthy(hasLine(lines, "<secret>x2 GameObject:990950 #0B0B03"))
    T.falsy(hasLine(lines, "damaged window"))
  end)

  -- Keep a valid overlapping source even when only the repeat's item
  -- source is damaged. Neither the first read nor a disjoint GUID
  -- should mask a missing validation on the repeated slot.
  local function overlappingMoney(ev)
    local source = ev[1].slots[1]
    ev[2].n = 2
    ev[2].slots[2] = { slotType = 2, qty = 0, srcKind = source.srcKind, srcId = source.srcId, srcTag = source.srcTag }
  end

  for _, tag in ipairs({ "0B0B0", "000B0B0" }) do
    T.it("detects a malformed Item source tag of length " .. #tag, function()
      local db = Report.load("fixtures/replay/double-ready.lua")
      local ev = db.capture.windows[1].ev
      for i = 1, 3 do
        local sl = ev[i].slots[1]
        sl.srcKind, sl.srcId = "Item", nil
      end
      overlappingMoney(ev)
      T.truthy(hasLine(Report.lines(db), "score: ok"))
      ev[2].slots[1].srcTag = tag
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  -- A secret link can hide both the ID and type. Only definite
  -- non-items are safe to ignore (forever-api.md, LootSlotType).
  for _, kind in ipairs({ "missing", "<secret>", 0, 2, 3 }) do
    T.it("checks a secret link with slot type " .. tostring(kind), function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local read = db.capture.windows[3].ev[1]
      local sl = { link = "<secret>", slotType = kind, qty = 1 }
      read.n, read.slots[2] = 2, sl
      if kind == "missing" then sl.slotType = nil end
      local lines = Report.lines(db)
      T.eq(hasLine(lines, "score:") ~= nil, type(kind) == "number")
      T.eq(hasLine(lines, "secret item link") ~= nil, type(kind) ~= "number")
    end)
  end

  for _, kind in ipairs({ "missing", "<secret>", 0, 2, 3 }) do
    T.it("checks a secret quantity without a link for slot type " .. tostring(kind), function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local read = db.capture.windows[3].ev[1]
      local sl = { slotType = kind, qty = "<secret>" }
      read.n, read.slots[2] = 2, sl
      if kind == "missing" then sl.slotType = nil end
      local lines = Report.lines(db)
      T.eq(hasLine(lines, "score:") ~= nil, type(kind) == "number")
      T.eq(hasLine(lines, "secret item quantity") ~= nil, type(kind) ~= "number")
    end)
  end

  for _, kind in ipairs({ -1, 1.5, 4, false, "1" }) do
    T.it("rejects an invalid recorded slot type " .. tostring(kind), function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      db.capture.windows[3].ev[1].slots[1].slotType = kind
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("preserves both a secret link marker and a contradictory recorded ID", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.windows[3].ev[1].slots[1].link = "<secret>"
    T.truthy(hasLine(Report.lines(db), "990001 (link <secret>)x2 GameObject:990950 #0B0B03"))
  end)

  -- The December 7 client capture has six empty slots with "item::"
  -- in their links (windows 4.31, 6.14 and 7.23).
  T.it("keeps the empty item field of a cleared slot scorable", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local read = db.capture.windows[3].ev[1]
    read.n, read.slots[2] = 2, { slotType = 0, link = "|Hitem::|h[]|h" }
    T.truthy(hasLine(Report.lines(db), "pipeline: 4 ok"))
  end)

  -- An opaque slot type gives no reason to treat a broken link as
  -- money or currency. Show both IDs when the readable link disagrees.
  for _, case in ipairs({
    { "missing ID", "|Hitem:bad|h", nil, "nil (invalid item link)" },
    { "missing colon", "|Hitem990001|h[Fish]|h", nil, "nil (invalid item link)" },
    { "embedded item", "|Hitemitem:990001|h[Fish]|h", FISH, "990001 (invalid item link)" },
    { "embedded bare item", "otheritem:990001", FISH, "990001 (invalid item link)" },
    { "missing link", nil, FISH, "990001 (missing link)" },
    { "no item header", "no item", FISH, "990001 (invalid item link)" },
    { "unreadable header", "no item", nil, "nil (invalid item link)" },
    { "junk after ID", "|Hitem:990001bad|h", FISH, "990001 (invalid item link)" },
    { "wrong ID", "item:990001", JUNK, "990002 (link 990001)" },
    { "missing recorded ID", "item:990001", nil, "nil (link 990001)" },
    { "non-string", false, nil, "nil (invalid item link)" },
  }) do
    T.it("shows a damaged link in an opaque slot, " .. case[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local sl = db.capture.windows[3].ev[1].slots[1]
      sl.slotType, sl.link, sl.itemID = "<secret>", case[2], case[3]
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, case[4] .. "x2 GameObject:990950 #0B0B03"))
    end)
  end

  T.it("rejects zero even when the item ID agrees with the link", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.link, sl.itemID = "item:0", 0
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, kind in ipairs({ "missing", "<secret>" }) do
    T.it("recognizes linkless currency with slot type " .. kind, function()
      local db = Report.load("fixtures/replay/mob-currency-only.lua")
      local sl = db.capture.windows[1].ev[1].slots[1]
      sl.slotType = kind
      if kind == "missing" then sl.slotType = nil end
      sl.qty = "<secret>"
      T.truthy(hasLine(Report.lines(db), "score: ok (not fishing loot)"))
      sl.link, sl.qty = "<secret>", 1
      T.truthy(hasLine(Report.lines(db), "score: ok (not fishing loot)"))
      sl.currencyID = 0
      T.truthy(hasLine(Report.lines(db), "secret item link"))
    end)
  end

  T.it("does not let a currency ID override a plain item type or identity", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.currencyID = Report.load("fixtures/replay/mob-currency-only.lua").capture.windows[1].ev[1].slots[1].currencyID
    sl.slotType, sl.qty = "<secret>", "<secret>"
    T.truthy(hasLine(Report.lines(db), "secret item quantity"))
    sl.slotType, sl.itemID, sl.link, sl.qty = 1, nil, "<secret>", 1
    T.truthy(hasLine(Report.lines(db), "secret item link"))
  end)

  T.it("flags a missing item link and ID even when the quantity is secret", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.slotType, sl.itemID, sl.link, sl.qty = 1, nil, nil, "<secret>"
    T.truthy(hasLine(Report.lines(db), "damaged window list"))
  end)

  for _, kind in ipairs({ "missing", "<secret>" }) do
    T.it("withholds scores for an unidentified stack with slot type " .. kind, function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local sl = db.capture.windows[3].ev[1].slots[1]
      sl.slotType, sl.itemID, sl.link = kind, nil, nil
      if kind == "missing" then sl.slotType = nil end
      T.falsy(hasLine(Report.lines(db), "score:"))
      sl.currencyID = Report.load("fixtures/replay/mob-currency-only.lua").capture.windows[1].ev[1].slots[1].currencyID
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, kind in ipairs({ "missing", "<secret>" }) do
    for _, qty in ipairs({ "missing", 0 }) do
      T.it("needs non-item evidence for slot type " .. kind .. " and quantity " .. qty, function()
        local db = Report.load("fixtures/replay/auto-loot-on.lua")
        local sl = db.capture.windows[3].ev[1].slots[1]
        sl.itemID, sl.link, sl.slotType, sl.qty = nil, nil, kind, qty
        if kind == "missing" then sl.slotType = nil end
        if qty == "missing" then sl.qty = nil end
        T.falsy(hasLine(Report.lines(db), "score:"))
      end)
    end
  end

  T.it("rejects an unsafe integer in a currency link when the type is hidden", function()
    local db = Report.load("fixtures/replay/mob-currency-only.lua")
    local sl = db.capture.windows[1].ev[1].slots[1]
    sl.slotType, sl.currencyID, sl.link = "<secret>", nil, "currency:9007199254740992"
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("rejects a second hyperlink in the same slot", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.link = sl.link .. link(JUNK)
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, FISH .. " (invalid item link)x2"))
  end)

  T.it("requires the item hyperlink to agree with the first ID read by the recorder", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.link = "item:" .. JUNK .. sl.link
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("does not treat a currency hyperlink as a malformed item", function()
    local db = Report.load("fixtures/replay/mob-currency-only.lua")
    local sl = db.capture.windows[1].ev[1].slots[1]
    sl.link = "|Hcurrency:" .. sl.currencyID .. "|h[Test Token]|h"
    sl.currencyID = nil
    T.truthy(hasLine(Report.lines(db), "score: ok (not fishing loot)"))
    sl.slotType = "<secret>"
    T.truthy(hasLine(Report.lines(db), "score: ok (not fishing loot)"))
    sl.qty = "<secret>"
    T.truthy(hasLine(Report.lines(db), "score: ok (not fishing loot)"))
  end)

  for _, broken in ipairs({ "|Hitem:", "|Hitem:|h[]|h", "item:" }) do
    T.it("requires the item:: placeholder for an empty item field, " .. broken, function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local read = db.capture.windows[3].ev[1]
      read.n, read.slots[2] = 2, { slotType = 0, link = broken }
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("retains the ID in a long link shortened by Capture:Sanitize", function()
    local _, _, ns = setup()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.link = ns.capture:Sanitize("|Hitem:" .. FISH .. string.rep(":", 320) .. "|h[Fish]|h")
    T.truthy(hasLine(Report.lines(db), "pipeline: 4 ok"))
    sl.link = "|Hitem:" .. FISH
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("distinguishes a currency link from an item with a missing identity", function()
    local db = Report.load("fixtures/replay/mob-currency-only.lua")
    local sl = db.capture.windows[1].ev[1].slots[1]
    sl.link, sl.slotType = "currency:" .. sl.currencyID, 1
    T.falsy(hasLine(Report.lines(db), "score:"))
    sl.link, sl.slotType = "currency:0", 3
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, kind in ipairs({ 3, "<secret>", "missing" }) do
    T.it("checks currency identity for slot type " .. tostring(kind), function()
      local db = Report.load("fixtures/replay/mob-currency-only.lua")
      local sl = db.capture.windows[1].ev[1].slots[1]
      local id = sl.currencyID
      sl.slotType, sl.link = kind, "|Hcurrency:" .. id .. "|h[Test Token]|h"
      if kind == "missing" then sl.slotType = nil end
      T.truthy(hasLine(Report.lines(db), "score: ok (not fishing loot)"))
      sl.currencyID = id + 1
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"))
      T.truthy(hasLine(lines, "currency " .. sl.currencyID .. " (currency link " .. id .. ")x1"))
    end)
  end

  T.it("shows both identities when an item ID conflicts with a currency hyperlink", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    local currency = Report.load("fixtures/replay/mob-currency-only.lua").capture.windows[1].ev[1].slots[1].currencyID
    sl.link = "|Hcurrency:" .. currency .. "|h[Test Token]|h"
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, FISH .. " (currency link " .. currency .. ")x2"))
  end)

  T.it("rejects an unsafe integer even when the item link and ID agree", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local sl = db.capture.windows[3].ev[1].slots[1]
    sl.itemID, sl.link = 2 ^ 53, "item:9007199254740992"
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  -- ReadSlot derives the item ID from the link. A missing or different
  -- ID can create an OVER score for a stack that Catch got right.
  for _, damage in ipairs({
    { "missing ID", function(s) s.itemID = nil end },
    { "ID disagrees with link", function(s) s.itemID = JUNK end },
    { "zero ID", function(s) s.itemID = 0 end },
    { "fractional ID", function(s) s.itemID = 1.5 end },
    { "invalid ID", function(s) s.itemID = false end },
  }) do
    T.it("withholds scores for an item slot with " .. damage[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      damage[2](db.capture.windows[3].ev[1].slots[1])
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "window 1.4 at"))
    end)
  end

  for _, change in ipairs({
    { "missing source kind", function(ws) ws[2].ev[1].slots[1].srcKind = nil end },
    { "source ID alone", function(ws)
      local sl = ws[2].ev[1].slots[1]
      sl.srcKind, sl.srcTag = nil, nil
    end },
    { "source tag alone", function(ws)
      local sl = ws[2].ev[1].slots[1]
      sl.srcKind, sl.srcId = nil, nil
    end },
    { "invalid source kind", function(ws) ws[2].ev[1].slots[1].srcKind = false end },
    { "empty source kind", function(ws) ws[2].ev[1].slots[1].srcKind = "" end },
  }) do
    T.it("prints the surviving windows without scores for " .. change[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      change[2](db.capture.windows)
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "window 1.3 at"))
    end)
  end

  T.it("allows a missing cast and a genuinely unreadable source", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local w = db.capture.windows[1]
    w.cast = nil
    local sl = w.ev[1].slots[1]
    sl.srcKind, sl.srcId, sl.srcTag = nil, nil, nil
    T.truthy(hasLine(Report.lines(db), "score: ok (listed 990001x1; received 990001x1; confirmed 990001x1)"))
  end)

  -- Probe derives both parts of a slot's identity from the raw read.
  -- Without the spawn tag a repeated stack looks like three separate fish.
  for _, change in ipairs({
    { "missing link", function(sl) sl.link = nil end },
    { "secret link with an ID", function(sl) sl.link = "<secret>" end },
    { "wrong link type", function(sl) sl.link = false end },
    { "malformed link", function(sl) sl.link = "no item" end },
    { "missing tag", function(sl) sl.srcTag = nil end },
    { "short tag", function(sl) sl.srcTag = sl.srcTag:sub(2) end },
    { "empty tag", function(sl) sl.srcTag = "" end },
    { "wrong tag type", function(sl) sl.srcTag = true end },
    { "missing object ID", function(sl) sl.srcId = nil end },
    { "invalid object ID", function(sl) sl.srcId = "990950" end },
    { "fractional object ID", function(sl) sl.srcId = 1.5 end },
  }) do
    T.it("does not score a repeated slot with " .. change[1], function()
      local db = Report.load("fixtures/replay/double-ready.lua")
      local ev = db.capture.windows[1].ev
      overlappingMoney(ev)
      T.truthy(hasLine(Report.lines(db), "score: ok"))
      change[2](ev[2].slots[1])
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "damaged window list"))
      T.truthy(hasLine(lines, "window 1.2 at"))
    end)
  end

  -- Player sources have no tag. Item sources have no numeric GUID ID.
  for _, kind in ipairs({ "Player", "Item" }) do
    T.it("accepts the fields recorded for a " .. kind .. " source", function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local sl = db.capture.windows[1].ev[1].slots[1]
      sl.srcKind, sl.srcId = kind, nil
      if kind == "Player" then sl.srcTag = nil end
      T.truthy(hasLine(Report.lines(db), "score: ok"))
    end)
  end

  -- Only receipt recording survives the event timeout. Neither a chat
  -- message nor a read or close can restart an expired record.
  for _, case in ipairs({
    { "chat at expiry", 1126, "CHAT_MSG_LOOT", true },
    { "chat after expiry", 1129, "CHAT_MSG_LOOT", false },
    { "last possible repeat Log", 1126.003, "LOOT_READY", true },
    { "new read after expiry", 1126.004, "LOOT_READY", false },
    { "last possible close", 1126.002, "LOOT_CLOSED", true },
    { "late close", 1126.003, "LOOT_CLOSED", false },
    { "event before previous", 1006.01, "CHAT_MSG_LOOT", false },
  }) do
    T.it("checks active window timing, " .. case[1], function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w, at, name = db.capture.windows[1], case[2], case[3]
      db.capture.windows[2] = nil
      w.closes, w.ended = 0, "timeout"
      if name == "LOOT_READY" then
        w.ev[3] = ready(at, false, 0)
        -- Leave only the raw dispatch boundary. A channel age can
        -- independently disprove the late Log even without expiry.
        w.cast.start, w.ev[1].channelAge, w.ev[1].channelSpell = nil, nil, nil
      elseif name == "LOOT_CLOSED" then
        w.closes, w.ended, w.ev[3] = 1, "tail", closed(at, 0)
      else
        w.receipts[1] = { t = at, itemID = FISH, count = 1 }
        w.ev[3] = chat(w.receipts[1])
      end
      T.eq(hasLine(Report.lines(db), "score:") ~= nil, case[4])
    end)
  end

  T.it("withholds scoring if events continue past the successor's opening", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ws = db.capture.windows
    local ev = ws[3].ev
    ev[#ev + 1] = { t = ws[4].t0 + 0.001, e = "LOOT_SLOT_CLEARED", slot = 1 }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  -- Probe compares the live doubles before rounding the results. Even
  -- whole-millisecond inputs can cross the boundary by a fraction of a
  -- tick in binary arithmetic. Do not discard these recorded splits.
  for _, case in ipairs({ { 2.001, 4.001, "next" }, { 0.238, 5.238, "tail" }, { 2.058, 122.058, "timeout" } }) do
    T.it("keeps a recorder trace at the displayed boundary for " .. case[3], function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = case[1], { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      if case[3] ~= "timeout" then ns.Probe:OnEvent("LOOT_CLOSED") end
      ctl.clock = case[2]
      ns.Probe:OnEvent("LOOT_READY")
      local ws = cap(env).windows
      T.eq(ws[1].ended, case[3])
      T.eq(ws[2].t0, case[2])
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  -- Probe:SameWindow joins a repeat when a source change is impossible.
  -- A cast after the last read can split an open window. A closed one
  -- needs the two seconds from its first read to have elapsed.
  for _, case in ipairs({
    { "closed, empty successor", true, false, 101, 1, 0, false },
    { "closed, empty predecessor", true, false, 101, 0, 1, false },
    { "closed, new cast", true, true, 101, 1, 0, false },
    { "closed, later", true, false, 102.001, 1, 0, true },
    { "open, later", false, false, 103, 1, 0, false },
    { "open, new cast", false, true, 101, 1, 0, true },
    { "open, different sources", false, false, 101, 1, 1, true },
  }) do
    T.it("checks whether a window could have split, " .. case[1], function()
      local _, close, sent, at, n, m, valid = unpack(case)
      local ev = { ready(100, false, n, FISH, "4E2A3B") }
      if close then ev[#ev + 1] = closed(100.1, 0) end
      if sent then ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 100.2, spellID = FISHING, name = "Fishing" } end
      local a = window("1.1", 100, { ev = ev, ended = "next", closes = close and 1 or 0 })
      local b = window("1.2", at, { ev = { ready(at, false, m, JUNK, "C0FFEE"), closed(at + 0.1, 0) } })
      b.cast = sent and { t = 100.2, spell = FISHING, name = "Fishing" } or a.cast
      local lines = Report.lines({ schema = 4, capture = { windows = { a, b } } })
      T.eq(hasLine(lines, "score:") ~= nil, valid, showLines(lines))
    end)
  end

  -- A dense list can still have lost its last window. Probe:WindowFor
  -- ends a record as "next" only when opening a new one in this session.
  for _, change in ipairs({
    { "no successor", function(ws) ws[4] = nil end },
    -- Remove the overlap copy as well, so no unmatched receipt can
    -- independently mask the missing successor in the first session.
    { "no successor or overlap", function(ws) ws[4], ws[3].receipts[2] = nil, nil end },
    { "successor in a new session", function(ws) ws[4].id, ws[3].receipts[2] = "2.1", nil end },
    { "lost end reason", function(ws) ws[3].ended = nil end },
    { "premature tail", function(ws) ws[3].ended = "tail" end },
    { "premature timeout", function(ws)
      local w = ws[3]
      w.closes, w.ended = 0, "timeout"
      table.remove(w.ev, 3)
      table.remove(w.ev, 3)
    end },
    { "missing cast time", function(ws) ws[2].cast.t = nil end },
    { "cast after the read", function(ws)
      ws[2].cast.start, ws[2].cast.stop, ws[2].cast.t = nil, nil, ws[2].t0 + 1
    end },
    { "invalid cast", function(ws) ws[1].cast = false end },
  }) do
    T.it("prints the surviving windows without scores for " .. change[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      change[2](db.capture.windows)
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "window 1.3 at"))
    end)
  end

  for _, part in ipairs({ "start", "stop" }) do
    for _, field in ipairs({ "absent", "spell", "name", "t" }) do
      T.it("requires inherited channel " .. part .. " data, " .. field, function()
        local db = Report.load("fixtures/replay/auto-loot-on.lua")
        local ws = db.capture.windows
        local a, b = ws[3].cast, ws[4].cast
        if part == "stop" then
          a.stop = { t = 1037, name = "Fishing", spell = FISHING }
          b.stop = { t = 1037, name = "Fishing", spell = FISHING }
        end
        T.truthy(hasLine(Report.lines(db), "score:"))
        if field == "absent" then b[part] = nil else b[part][field] = ({ spell = CRAFT, name = "Other", t = 1030.001 })[field] end
        T.falsy(hasLine(Report.lines(db), "score:"))
      end)
    end

    T.it("bounds channel " .. part .. " by the replacement cast", function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      db.capture.windows[1].cast[part] = { t = 1021, spell = FISHING }
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("allows a tick in the general ring before lastCloseAt", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local readings, i = { 1010, 1010, 1010.001, 1010.002, 1015.002, 1015.003 }, 0
    ctl.api("GetTime", function()
      i = i + 1
      return readings[i] or 1015.003
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local ring = cap(env).events
    T.eq(ring[#ring].t, 1010.001)
    ns.Probe:OnEvent("LOOT_READY")
    local ws = cap(env).windows
    T.eq(ws[1].ev[2].t, 1010)
    T.eq(ws[1].ended, "next")
    T.eq(ws[2].t0, 1015.003)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("caps lastCloseAt at the next logged event", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    w.ended = "next"
    w.ev[4] = { t = 1010, e = "BAG_UPDATE_DELAYED" }
    db.capture.windows[2] = window("1.2", 1015.002, { cast = w.cast, ev = {
      ready(1015.002, false, 0), closed(1015.1, 0) } })
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("cannot insert a cast while the tail demonstrably continued logging", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local a, b = unpack(db.capture.windows)
    a.ev[4] = { e = "BAG_UPDATE_DELAYED", t = 1015.002 }
    b.cast.t = 1015
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.cast.t = 1015.003
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, part in ipairs({ "start", "stop" }) do
    T.it("cannot gain an old channel " .. part .. " while copying an unchanged cast", function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local a, b = db.capture.windows[3], db.capture.windows[4]
      a.cast[part] = nil
      b.cast[part] = { t = 1030, spell = FISHING, name = "Fishing" }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.cast[part].t = b.t0 + 0.1
      table.insert(b.ev, 3, { e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), t = b.t0 + 0.1,
        spellID = FISHING, name = "Fishing" })
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)

    T.it("requires a channel " .. part .. " recorded before its log for the current cast", function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w = db.capture.windows[1]
      w.cast[part] = nil
      w.ev[4] = { e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), t = 1011, spellID = FISHING, name = "Fishing" }
      T.falsy(hasLine(Report.lines(db), "score:"))
      w.cast[part] = { t = 1011.001, spell = FISHING, name = "Fishing" }
      T.falsy(hasLine(Report.lines(db), "score:"))
      w.cast[part].t = 1011
      T.truthy(hasLine(Report.lines(db), "score:"))
      w.cast[part] = nil
      table.insert(w.ev, 4, { e = "UNIT_SPELLCAST_SENT", t = 1010.5, spellID = FISHING, name = "Fishing" })
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, field in ipairs({ "name", "spell" }) do
    for _, place in ipairs({ "sent", "start", "stop", "event" }) do
      T.it("checks the type of " .. field .. " on " .. place, function()
        local db = Report.load("fixtures/replay/auto-loot-on.lua")
        local w = db.capture.windows[2]
        local target, key = w.cast, field
        if place == "event" then
          target = { e = "UNIT_SPELLCAST_SENT", t = 1022 }
          w.ev[#w.ev + 1] = target
          if field == "spell" then key = "spellID" end
        elseif place ~= "sent" then
          target = { t = w.cast.t }
          w.cast[place] = target
        end
        if field == "spell" then target.name = nil else target[place == "event" and "spellID" or "spell"] = FISHING end
        target[key] = false
        T.falsy(hasLine(Report.lines(db), "score:"))
        target[key] = "<secret>"
        T.truthy(hasLine(Report.lines(db), "score:"))
        target[key] = nil
        T.eq(hasLine(Report.lines(db), "score:") ~= nil, field == "name")
      end)
    end
  end

  for _, part in ipairs({ "start", "stop" }) do
    T.it("checks the first channel " .. part .. " after the last SENT", function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local ws = db.capture.windows
      local ev = ws[3].ev
      local name = "UNIT_SPELLCAST_CHANNEL_" .. part:upper()
      ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 1040, name = "Fishing", spellID = FISHING }
      ev[#ev + 1] = { e = name, t = 1041, name = "Fishing", spellID = FISHING }
      ev[#ev + 1] = { e = name, t = 1042, spellID = "<secret>" }
      local snapshot = { t = 1040, name = "Fishing", spell = FISHING }
      ws[4].cast = snapshot
      if part == "start" then
        ws[4].ev[1].channelAge, ws[4].ev[1].channelSpell = 1, "<secret>"
      end
      T.falsy(hasLine(Report.lines(db), "score:"))
      snapshot[part] = { t = 1040.999, spell = FISHING, name = "Fishing" }
      T.truthy(hasLine(Report.lines(db), "score:"))
      for _, field in ipairs({ "spell", "name", "t" }) do
        local value = snapshot[part][field]
        snapshot[part][field] = ({ spell = CRAFT, name = "Other", t = 1042 })[field]
        T.falsy(hasLine(Report.lines(db), "score:"))
        snapshot[part][field] = value
      end
      -- A tick can cross two recorded milliseconds at these ties.
      snapshot[part].t = 1040.998
      T.truthy(hasLine(Report.lines(db), "score:"))
      snapshot[part].t = 1040.997
      T.falsy(hasLine(Report.lines(db), "score:"))
      ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 1042.5, name = "Fishing", spellID = FISHING }
      snapshot.t, snapshot[part] = 1042.5, nil
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, event in ipairs({ "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED" }) do
    T.it("validates the recorded spell on " .. event, function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local e = { t = 1011, e = event, spellID = "<secret>" }
      db.capture.windows[1].ev[4] = e
      T.truthy(hasLine(Report.lines(db), "score:"))
      e.name = "Fishing"
      T.falsy(hasLine(Report.lines(db), "score:"))
      e.spellID = FISHING
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("accepts the recorder's exact spell name truncation", function()
    local _, _, ns = setup()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local c = db.capture.windows[1].cast
    local limit = string.rep("x", 300)
    c.name = limit
    T.truthy(hasLine(Report.lines(db), "score:"))
    for _, extra in ipairs({ ".", "..", "xxx", "x..." }) do
      c.name = limit .. extra
      T.falsy(hasLine(Report.lines(db), "score:"))
    end
    c.name = ns.capture:Sanitize(limit .. "x")
    T.eq(c.name, limit .. "...")
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, fields in ipairs({
    { "UNIT_SPELLCAST_SEN", FISHING, "Fishing" }, { "UNIT_SPELLCAST_SEN" }, { "UNIT_SPELLCAST" },
    { "BAG_UPDATE_DELAYED", FISHING }, { "BAG_UPDATE_DELAYED", nil, "Fishing" },
  }) do
    T.it("rejects a disguised cast in " .. fields[1] .. " with " .. tostring(fields[2]) .. "/" .. tostring(fields[3]), function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local ev = db.capture.windows[3].ev
      ev[#ev + 1] = { t = 1040, e = "BAG_UPDATE_DELAYED" }
      T.truthy(hasLine(Report.lines(db), "score:"))
      ev[#ev] = { t = 1040, e = fields[1], spellID = fields[2], name = fields[3] }
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("cannot hide a repeated READY by renaming it to SENT", function()
    local db = Report.load("fixtures/replay/double-ready.lua")
    local w = db.capture.windows[3]
    local e = w.ev[#w.ev]
    T.eq(e.e, "LOOT_READY")
    e.e, e.spellID = "UNIT_SPELLCAST_SENT", FISHING
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"), showLines(lines))
  end)

  for _, key in ipairs({ "n", "slots", "itemID", "isFishing" }) do
    T.it("rejects a spell event carrying " .. key, function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local e = { t = 1011, e = "UNIT_SPELLCAST_SENT", spellID = FISHING }
      db.capture.windows[1].ev[4] = e
      T.truthy(hasLine(Report.lines(db), "score:"))
      e[key] = ({ n = 0, slots = {}, itemID = FISH, isFishing = false })[key]
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, place in ipairs({ "cast", "start", "stop" }) do
    T.it("detects a renamed spell name on " .. place, function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local c = db.capture.windows[2].cast
      local target = c
      if place ~= "cast" then
        c[place] = { t = c.t, spell = FISHING, name = "Fishing" }
        target = c[place]
      end
      target.nam, target.name = target.name, nil
      T.falsy(hasLine(Report.lines(db), "score:"))
      target.nam = nil
      T.truthy(hasLine(Report.lines(db), "score:"))
      if place ~= "cast" then
        target.start = {}
        T.falsy(hasLine(Report.lines(db), "score:"))
      end
    end)
  end

  for _, key in ipairs({ "Cast", "sent" }) do
    T.it("a cast snapshot cannot be hidden under " .. key, function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w = db.capture.windows[1]
      w.cast.stop = { spell = w.cast.spell, t = w.t0 }
      w[key], w.cast = w.cast, nil
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"))
      T.truthy(hasLine(lines, "misplaced cast: SENT 990100 Fishing -6.000, CHANNEL_START 990100 -6.000, CHANNEL_STOP 990100 +0.000"))
      w[key] = nil
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  -- Probe does not look up a name for a missing or secret spell ID.
  for _, id in ipairs({ "missing", "<secret>" }) do
    T.it("rejects a Fishing name without a readable spell, " .. id, function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local snapshot = db.capture.windows[2].cast
      snapshot.spell = id
      if id == "missing" then snapshot.spell = nil end
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, part in ipairs({ "start", "stop" }) do
    T.it("checks a channel " .. part .. " first recorded during the window", function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w = db.capture.windows[1]
      local name = "UNIT_SPELLCAST_CHANNEL_" .. part:upper()
      w.ev[4] = { t = 1011, e = name, spellID = FISHING, name = "Fishing" }
      w.ev[5] = { t = 1012, e = name, spellID = "<secret>" }
      local c = { t = 1010.998, spell = FISHING, name = "Fishing" }
      w.cast[part] = c
      T.truthy(hasLine(Report.lines(db), "score:"))
      for _, field in ipairs({ "spell", "name", "t" }) do
        local value = c[field]
        c[field] = ({ spell = CRAFT, name = "Other", t = 1010.997 })[field]
        T.falsy(hasLine(Report.lines(db), "score:"))
        c[field] = value
      end
      c.t, c.spell, c.name = 1005, CRAFT, "Test Bolt of Cloth"
      if part == "start" then
        T.falsy(hasLine(Report.lines(db), "score:"))
        w.ev[1].channelAge, w.ev[1].channelSpell = 1, CRAFT
      end
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)

    T.it("a channel " .. part .. " after opening needs an event while logging", function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w = db.capture.windows[1]
      w.cast[part] = { t = 1011, spell = FISHING, name = "Fishing" }
      T.falsy(hasLine(Report.lines(db), "score:"))
      w.cast[part].t = 1016
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)

    T.it("a replacement cast needs a logged channel " .. part .. " before the next window", function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local ev = db.capture.windows[3].ev
      ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 1040, name = "Fishing", spellID = FISHING }
      local snapshot = { t = 1040, spell = FISHING, name = "Fishing" }
      db.capture.windows[4].cast = snapshot
      snapshot[part] = { t = 1041, spell = FISHING, name = "Fishing" }
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, part in ipairs({ "start", "stop" }) do
    T.it("a newly gained " .. part .. " at the successor opening needs an event", function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local a, b = db.capture.windows[3], db.capture.windows[4]
      a.cast[part] = nil
      b.cast[part] = { t = b.t0, spell = FISHING, name = "Fishing" }
      T.falsy(hasLine(Report.lines(db), "score:"))
      local e = { t = b.t0 + 0.001, e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), spellID = FISHING, name = "Fishing" }
      table.insert(b.ev, 3, e)
      T.truthy(hasLine(Report.lines(db), "score:"))
      e.spellID = CRAFT
      T.falsy(hasLine(Report.lines(db), "score:"))
      -- 1043.00049999999998 and 1043.00149999999998 are one
      -- millisecond apart and round to 1043 and 1043.002.
      e.spellID, e.t = FISHING, b.t0 + 0.002
      T.truthy(hasLine(Report.lines(db), "score:"))
      e.t = b.t0 + 0.003
      T.falsy(hasLine(Report.lines(db), "score:"))
      e.t = b.t0
      table.insert(b.ev, 2, { e = "UNIT_SPELLCAST_SENT", t = b.t0, spellID = FISHING, name = "Fishing" })
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, change in ipairs({
    { "missing spell", function(r) r.channelSpell = nil end },
    { "invalid spell", function(r) r.channelSpell = false end },
    { "zero spell", function(r) r.channelSpell = 0 end },
    { "missing age", function(r) r.channelAge = nil end },
    { "missing channel", function(r) r.channelAge, r.channelSpell = nil, nil end },
  }) do
    T.it("checks the opening channel with an older start, " .. change[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      change[2](db.capture.windows[1].ev[1])
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("requires the latest logged channel even when there is no cast snapshot", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local a, b = db.capture.windows[3], db.capture.windows[4]
    db.capture.windows = { a, b }
    a.cast, b.cast = nil, nil
    a.ev[#a.ev + 1] = { t = 1041, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" }
    local read = b.ev[1]
    read.channelAge = 2
    T.truthy(hasLine(Report.lines(db), "score:"))
    read.channelAge, read.channelSpell = nil, nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("requires a recorded start when the channel is newer than the cast", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.windows[2].cast = { t = 1014, spell = CRAFT, name = "Test Bolt of Cloth" }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, change in ipairs({
    { "age", function(r) r.channelAge = 10 end },
    { "spell", function(r) r.channelSpell = CRAFT end },
    { "missing age", function(r) r.channelAge = nil end },
    { "missing channel", function(r) r.channelAge, r.channelSpell = nil, nil end },
  }) do
    T.it("preserves the last channel across a continuous window pair, " .. change[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      change[2](db.capture.windows[4].ev[1])
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, offset in ipairs({ 0.0004, -0.0004 }) do
    T.it("allows opposite rounding at a channel start and a new window, offset " .. offset, function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 1039, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = 1040
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ctl.clock = 1041 + offset
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      ctl.clock = 1043 - offset
      ns.Probe:OnEvent("LOOT_READY")
      local second = cap(env).windows[2]
      T.eq(second.cast.start.t, 1041)
      T.eq(second.t0, 1043)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)

    T.it("allows opposite rounding when a channel precedes SENT, offset " .. offset, function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 1041 + offset, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", FISHING)
      ctl.clock = 1043 - offset
      ns.Probe:OnEvent("LOOT_READY")
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  for _, missing in ipairs({ true, false }) do
    T.it("checks inherited start at the opening tick, missing " .. tostring(missing), function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w = db.capture.windows[1]
      w.cast.start.t = w.t0
      if missing then w.ev[1].channelAge, w.ev[1].channelSpell = nil, nil end
      T.falsy(hasLine(Report.lines(db), "score:"))
      table.insert(w.ev, 2, { t = w.t0, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" })
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("keeps the last START clock when SENT replaces the cast before the next opening", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.meta = nil -- check client precision, without the fixture writer
    db.capture.windows[1].ev[1].channelAge = 1007.253 - 1000
    local a, b = db.capture.windows[3], db.capture.windows[4]
    a.cast = { t = 1037, spell = FISHING, name = "Fishing", start = { t = 1041, spell = FISHING, name = "Fishing" } }
    a.ev[#a.ev + 1] = { t = 1041, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" }
    a.ev[#a.ev + 1] = { t = 1042, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
    b.cast = { t = 1042, spell = FISHING, name = "Fishing" }
    b.ev[1].channelAge = 1043.002 + 2 ^ -42 - 1041
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1043.001 - 1041
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("rejects a decreasing age between openings in one millisecond", function()
    local left, right = ready(101, false, 1, FISH, "4E2A3B"), ready(101, false, 1, JUNK, "0BEEF1")
    left.channelAge, left.channelSpell = 10, FISHING
    right.channelAge, right.channelSpell = 9.9995, FISHING
    local a = window("1.1", 101, { closes = 0, ended = "next", ev = { left } })
    local b = window("1.2", 101, { cast = a.cast, ev = { right, closed(102, 0) } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    right.channelAge = 10
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a part acquired at opening cannot explain an earlier channel after SENT", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    w.cast.start.t = w.t0
    table.insert(w.ev, 2, { t = w.t0, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" })
    w.ev[1].channelAge = 2
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 0
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 6
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("only the same channel can account for a tick before the recorded part", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    w.cast.start.t = 1005
    w.ev[1].channelAge, w.ev[1].channelSpell = 1.0015, CRAFT
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelSpell = FISHING
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.cast.t = 1005
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 1.0008
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, delta in ipairs({ -0.001, 0.001, -0.0008, 0.0008 }) do
    T.it("bounds the difference between two rounded openings, delta " .. delta, function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      db.capture.meta = nil -- check client precision, without the fixture writer
      db.capture.windows[1].ev[1].channelAge = 1007.253 - 1000
      -- Leave a full second between SENT and CastPart, so the cast's
      -- own lower bound cannot mask the drift between opening times.
      local ws = db.capture.windows
      ws[3].cast.t, ws[4].cast.t = 1029, 1029
      ws[4].ev[1].channelAge = (1043 + delta) - 1030
      T.eq(hasLine(Report.lines(db), "score:") ~= nil, math.abs(delta) < 0.001)
    end)
  end

  T.it("a START in the opening tick cannot replace proven inheritance", function()
    local a = window("1.1", 94, { ev = { ready(94, false, 0), closed(95, 0) } })
    a.cast.start = { t = 101, spell = FISHING, name = "Fishing" }
    local b = window("1.2", 101, { ev = { ready(101, false, 0),
      { t = 101, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" }, closed(102, 0) } })
    b.cast.t = a.cast.t
    b.cast.start = { t = 101, spell = FISHING, name = "Fishing" }
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 0
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a first START during opening still bounds the last channel clock", function()
    local a = window("1.1", 100, { closes = 0, ended = "next", ev = { ready(100, false, 1, FISH, "4E2A3B"),
      { t = 100.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    a.cast.start = { t = 100, spell = FISHING, name = "Fishing" }
    local b = window("1.2", 101, { cast = a.cast, ev = { ready(101, false, 1, JUNK, "0BEEF1"), closed(102, 0) } })
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 100.9985 - 100
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 100.9992 - 100
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, sign in ipairs({ -1, 1 }) do
    T.it("retains a single feasible channel clock across three openings, sign " .. sign, function()
      local ws = {}
      for i = 1, 3 do
        local at = 99 + i
        local r = ready(at, false, 1, FISH, i == 2 and "0BEEF1" or "4E2A3B")
        r.channelSpell, r.channelAge = FISHING, 9 + i + sign * 0.0008 * (i - 1)
        ws[i] = window("1." .. i, at, { closes = 0, ended = "next", ev = { r } })
        ws[i].cast = nil
      end
      ws[3].ended = nil
      local db = { schema = 1, capture = { windows = ws } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      ws[3].ev[1].channelAge = 12
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("retains the preceding opening's lower bound through a new START", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local a, b = db.capture.windows[3], db.capture.windows[4]
    a.ev[1].channelAge = 8.7508
    table.insert(a.ev, 2, { t = a.t0, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" })
    b.ev[1].channelAge = 4.2508
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 4.25
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("honors a recorded START even when expiry and a new START round to the opening", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(101, 0),
      { t = 102, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" },
      { t = 106, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    local b = window("1.2", 106, { ev = { ready(106, false, 0),
      { t = 106, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" }, closed(107, 0) } })
    b.cast.t = 102
    b.cast.start = { t = 106, spell = FISHING, name = "Fishing" }
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge, b.ev[1].channelSpell = 106.0002 - 106, FISHING
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(a.ev, 4, { t = 106, e = "BAG_UPDATE_DELAYED" })
    b.ev[1].channelAge = 106.0015 - 106
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 106.0008 - 106
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, at in ipairs({ 100, 16.003 }) do
    T.it("uses the recorder rounding at the maximum channel age, " .. at, function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 0, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      ctl.clock = at + 0.0005
      ns.Probe:OnEvent("LOOT_READY")
      local w = cap(env).windows[1]
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      -- The preceding double at 100.0005 also saves as 100.0005 but
      -- its rounded opening is 100, so both traces must score.
      w.t0, w.ev[1].t = at, at
      if at == 100 then
        local preceding = at + 0.0005 - 2 ^ -46
        T.eq(tonumber(("%.16g"):format(preceding)), w.ev[1].channelAge)
        T.eq(math.floor(preceding * 1000 + 0.5) / 1000, at)
      end
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      w.ev[1].channelAge = at + 0.00050001
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("keeps a valid whole tick difference when opening and start ties round opposite ways", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1.0625, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 16.0035
    ns.Probe:OnEvent("LOOT_READY")
    local w = cap(env).windows[1]
    T.eq(w.cast.start.t, 1.063)
    T.eq(w.t0, 16.003)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    w.ev[1].channelAge = w.ev[1].channelAge + 0.00001
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a prior channel cannot precede clock zero", function()
    local a = window("1.1", 100, { closes = 0, ended = "next", ev = { ready(100, false, 1, FISH, "4E2A3B"),
      { t = 100, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    local b = window("1.2", 101, { ev = { ready(101, false, 1, JUNK, "0BEEF1"), closed(102, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 100
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 101.0008 - 100
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 101.0004 - 100
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("keeps a logged START followed by SENT just before a gap", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 100, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 101
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 105.9992
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", FISHING)
    ctl.clock = 107
    ns.Probe:OnEvent("LOOT_READY")
    local ws = cap(env).windows
    T.eq(ws[1].ended, "tail")
    T.eq(ws[2].cast.t, 105.999)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ws[2].ev[1].channelAge = 0.5
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  for _, age in ipairs({ false, 2.5 }) do
    T.it("a START copied to an expired snapshot survives SENT, age " .. tostring(age), function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 94, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ctl.clock = 100
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = 101
      ns.Probe:OnEvent("LOOT_CLOSED")
      ctl.clock = 107
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      ctl.clock = 108
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", FISHING)
      ctl.clock = 109
      ns.Probe:OnEvent("LOOT_READY")
      local ws = cap(env).windows
      T.eq(ws[1].cast.start.t, 107)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      local read = ws[2].ev[1]
      read.channelAge, read.channelSpell = age or nil, age and FISHING or nil
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("starts the close tail no earlier than the known opening", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0) } })
    a.cast.t, a.cast.start = 90, { t = 90, spell = FISHING, name = "Fishing" }
    local b = window("1.2", 106, { cast = a.cast, ev = { ready(106, false, 0), closed(106, 0) } })
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10.0008
    b.ev[1].channelSpell, b.ev[1].channelAge = CRAFT, 106.0008 - 105
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a new START on the replacement cast rules out the previous clock", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 100, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 101
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 105.9992
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", FISHING)
    ctl.clock = 106.0002
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-2", FISHING)
    ctl.clock = 107
    ns.Probe:OnEvent("LOOT_READY")
    local w = cap(env).windows[2]
    T.eq(w.cast.start.t, 106)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    w.ev[1].channelAge = 107.0012 - 106
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("retains the age of a repeat even when the next opening rounds to the same time", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 90, { isFishing = false, slots = { slot(FISH, 1, POOL) } }
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 100
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 101.0004
    ns.Probe:OnEvent("LOOT_OPENED")
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ns.Probe:OnEvent("LOOT_READY")
    local a, b = unpack(cap(env).windows)
    T.eq(a.ev[2].t, b.t0)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    b.ev[1].channelAge = 11
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("bounds a repeat by its fresh START even without a successor", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 100, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 101
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 101.5
    ns.Probe:OnEvent("LOOT_OPENED")
    local e = cap(env).windows[1].ev[3]
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    e.channelAge = 1.5
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    e.channelAge, e.channelSpell = 0.5, CRAFT
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("bounds an unlogged START by the repeat's age and timeout", function()
    local a = window("1.1", 100, { closes = 0, ended = "timeout", ev = { ready(100, false, 0), ready(101, false, 0) } })
    local b = window("1.2", 222, { ev = { ready(222, false, 0), closed(222, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10
    a.ev[2].channelSpell, a.ev[2].channelAge = FISHING, 11
    b.ev[1].channelSpell, b.ev[1].channelAge = CRAFT, 222.0015 - 221
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 222.0004 - 221
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, tail in ipairs({ false, true }) do
    T.it("requires enough elapsed time on a continuing channel for expiry, tail " .. tostring(tail), function()
      local a = window("1.1", 100, { closes = 0, ended = "timeout", ev = { ready(100, false, 0) } })
      if tail then a.ended, a.closes, a.ev[2] = "tail", 1, closed(100, 0) end
      local duration = tail and 5 or 120
      local at = 100 + duration
      local b = window("1.2", at, { ev = { ready(at, false, 0), closed(at, 0) } })
      a.cast, b.cast = nil, nil
      a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10
      b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 10 + duration - 0.0004
      local db = { schema = 1, capture = { windows = { a, b } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.ev[1].channelAge = 10 + duration + 0.0004
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("requires a START in the gap for a replacement cast at the expiry tick", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0),
      { t = 105, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    a.cast.t, a.cast.start = 90, { t = 90, spell = FISHING, name = "Fishing" }
    local b = window("1.2", 106, { ev = { ready(106, false, 0), closed(106, 0) } })
    b.cast.t, b.cast.start = 105, { t = 105, spell = FISHING, name = "Fishing" }
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10.0008
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 106.0008 - 105
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("bounds a gap START by the last repeat even after a close", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0),
      ready(101, false, 0), ready(105, false, 0) } })
    local b = window("1.2", 106, { ev = { ready(106, false, 0), closed(106, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10
    a.ev[3].channelSpell, a.ev[3].channelAge = FISHING, 11
    a.ev[4].channelSpell, a.ev[4].channelAge = FISHING, 15.0004
    b.ev[1].channelSpell, b.ev[1].channelAge = CRAFT, 106.0008 - 105
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a continuing channel at the exact five-second boundary has no expired tail", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0) } })
    local b = window("1.2", 105, { ev = { ready(105, false, 0), closed(105, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 0
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 5
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 5 + 2 ^ -46
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("limits the next opening by expiry even after the original channel is replaced", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0),
      { t = 101, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" },
      { t = 101, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    a.cast.t, a.cast.start = 90, { t = 90, spell = FISHING, name = "Fishing" }
    local b = window("1.2", 105, { ev = { ready(105, false, 0), closed(105, 0) } })
    b.cast.t, b.cast.start = 101, { t = 101, spell = FISHING, name = "Fishing" }
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10.0008
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 104.9992 - 101
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 4
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeat can tighten the preceding close time on the same channel", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0), ready(101, false, 0) } })
    local b = window("1.2", 106, { ev = { ready(106, false, 0), closed(106, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10
    a.ev[3].channelSpell, a.ev[3].channelAge = FISHING, 10.9982
    b.ev[1].channelSpell, b.ev[1].channelAge = CRAFT, 106.0008 - 105
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, which in ipairs({ "READY", "SENT", "START", "STOP" }) do
    T.it("keeps one tick from a " .. which .. " sample to its Log across opposite ties", function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 7, { isFishing = false, slots = {} }
      local function fire(event)
        if event == "READY" then ns.Probe:OnEvent("LOOT_READY")
        elseif event == "SENT" then ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
        else ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_" .. event, "player", "Cast-1", FISHING) end
      end
      if which ~= "READY" then fire("READY") end
      ctl.clock = 8.0075
      if which == "START" or which == "STOP" then fire("SENT") end
      local tick = 0
      ns.Env.now = function()
        tick = tick + 1
        if which == "START" and tick <= 2 then return 8.0085 end
        return tick <= (which == "START" and 3 or 2) and 8.0095 or 8.0105
      end
      fire(which)
      local ws = cap(env).windows
      local ev = ws[1].ev
      local logged = ev[#ev]
      ns.Env.now = function() return 8.1355 end
      if which ~= "READY" then fire("READY") end
      local sample = which == "READY" and ws[1].t0 or
        (which == "SENT" and ws[2].cast.t or ws[2].cast[which:lower()].t)
      T.eq(sample, 8.009)
      T.eq(logged.t, 8.011)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      logged.t = 8.012
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("honors the fixture writer's precision only for a marked replay", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 999.9995, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 1006.0005 - 2 ^ -43
    ns.Probe:OnEvent("LOOT_READY")
    local db = { schema = 3, capture = { windows = cap(env).windows, meta = { synthetic = "clock" } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    local writer = dofile("fixtures/replay/generator/make-fixtures.lua")
    local saved = {}
    setfenv(assert(loadstring(writer.text(db, "clock"))), saved)()
    local reloaded = saved.AzerothAquariumDB
    T.eq(reloaded.capture.windows[1].ev[1].channelAge, 6.0009999999999)
    T.truthy(hasLine(Report.lines(reloaded), "score:"))
    reloaded.capture.meta = nil
    T.falsy(hasLine(Report.lines(reloaded), "score:"))
  end)

  T.it("requires a positive age to span at least one representable clock step", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    w.cast.start.t, w.ev[1].channelAge = w.t0, 1e-15
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 2 ^ -43
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 0
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("bounds the opening age by the first Log as well as the rounded opening", function()
    local r = ready(8.011, false, 0)
    local w = window("1.1", 8.009, { ev = { r, closed(8.5, 0) } })
    w.cast.t = 8.008
    r.channelSpell, r.channelAge = FISHING, 2 ^ -11
    local db = { schema = 1, capture = { windows = { w } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    r.channelAge = 2 ^ -9
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("requires a clock step for a positive repeat age too", function()
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), ready(1006, false, 0), closed(1007, 0) } })
    w.cast = nil
    w.ev[1].channelSpell, w.ev[1].channelAge = FISHING, 0
    w.ev[2].channelSpell, w.ev[2].channelAge = FISHING, 1e-15
    local db = { schema = 1, capture = { windows = { w } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[2].channelAge = 2 ^ -43
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, case in ipairs({
    { 5.65, 20.018, 22.018000000000004, 16 },
    { 9.96, 16.78, 18.780000000000005, 14 },
    -- Recorder traces isolating an exact age difference after
    -- subtraction, then rounding of just the second age by each writer.
    { 0.18453823038588196, 7.2534273049111606, 9.2534273049111615, 16 },
    { 0.8800312852859643, 9.4681356602665669, 11.468135660266569, 16 },
    { 1.8059487742399558, 10.266303848599225, 12.266303848599227, 14 },
  }) do
    local start, first, second, digits = unpack(case)
    T.it("keeps a two-second split after writing ages with " .. digits .. " digits at " .. first, function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = start, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      ctl.clock = first
      ns.Probe:OnEvent("LOOT_READY")
      ns.Probe:OnEvent("LOOT_CLOSED")
      ctl.clock = second
      ns.Probe:OnEvent("LOOT_READY")
      local ws = cap(env).windows
      T.eq(#ws, 2)
      if digits == 14 then cap(env).meta.synthetic = "two-second split" end
      for _, w in ipairs(ws) do
        local r = w.ev[1]
        r.channelAge = tonumber(("%." .. digits .. "g"):format(r.channelAge))
      end
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("checks a repeat after close against the channel's elapsed time", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(100.5, 0), ready(102.001, false, 0) } })
    a.cast = nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 10
    a.ev[3].channelSpell, a.ev[3].channelAge = FISHING, 12.001
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- The two absolute ranges can still overlap at this offset.
    -- Only subtracting the ages on the same channel rules it out.
    a.ev[3].channelAge = 12.0006
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[3].channelAge = 12
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, case in ipairs({ { 200, 201.999, 101, 103 }, { 10, 12, 6, 8 }, { 100, 102, 10, 12 },
    { 58, 60, 11, 13 } }) do
    T.it("does not let age rounding invent a split at " .. case[1], function()
      local x, y, first, second = unpack(case)
      local a = window("1.1", x, { ended = "next", ev = { ready(x, false, 0), closed(x + 1, 0) } })
      local b = window("1.2", y, { ev = { ready(y, false, 0), closed(y + 1, 0) } })
      a.cast, b.cast = nil, nil
      a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, first
      b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, second
      local db = { schema = 1, capture = { windows = { a, b } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.t0, b.ev[1].t, b.ev[1].channelAge = x + 2.001, x + 2.001, second + 0.001
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a fresh START still bounds a repeat after a close", function()
    local w = window("1.1", 100, { ev = { ready(100, false, 0), closed(101.001, 0),
      { t = 101.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" },
      ready(102.001, false, 0) } })
    w.cast = nil
    w.ev[4].channelAge, w.ev[4].channelSpell = 1, FISHING
    local db = { schema = 1, capture = { windows = { w } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[4].channelAge = 0.99951171875
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("limits a repeat after START by the original channel's latest opening", function()
    local w = window("1.1", 100, { ev = { ready(100, false, 0), closed(101.001, 0),
      { t = 101.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" },
      ready(102.001, false, 0) } })
    w.cast.start = { t = 101.001, spell = FISHING, name = "Fishing" }
    w.ev[1].channelAge, w.ev[1].channelSpell = 5.9990234375, FISHING
    w.ev[4].channelAge, w.ev[4].channelSpell = 0.99951171875, FISHING
    local db = { schema = 1, capture = { windows = { w } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 6
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a split must advance past a joined repeat of the new channel", function()
    local a = window("1.1", 100, { ended = "next", closes = 2,
      ev = { ready(100, false, 0), closed(100.5, 0),
        { t = 101, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" },
        ready(102, false, 0), closed(102, 0) } })
    local b = window("1.2", 102, { ev = { ready(102, false, 0), closed(103, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[4].channelSpell, a.ev[4].channelAge = FISHING, 1
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 1
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1 + 2 ^ -46
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a split requiring two halfway ties cannot round to odd significands", function()
    local a = window("1.1", 6, { ended = "next", ev = { ready(6, false, 0), closed(7, 0) } })
    local b = window("1.2", 8, { ev = { ready(8, false, 0), closed(9, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 5 + 2 ^ -50
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 7 + 2 ^ -50
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 7 + 2 ^ -49
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeat with exact ages cannot exceed the two-second boundary by one step", function()
    local a = window("1.1", 15, { ev = { ready(15, false, 0), closed(16, 0), ready(17, false, 0) } })
    a.cast = nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 6
    a.ev[3].channelSpell, a.ev[3].channelAge = FISHING, 8 + 2 ^ -49
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[3].channelAge = 8
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("carries a joined read's deadline forward on the new channel", function()
    local a = window("1.1", 100, { ended = "next", closes = 2,
      ev = { ready(100, false, 0), closed(100.5, 0),
        { t = 101.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" },
        ready(102.001, false, 0), closed(102.001, 0) } })
    local b = window("1.2", 102.002, { ev = { ready(102.002, false, 0), closed(103, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[4].channelSpell, a.ev[4].channelAge = FISHING, 1
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 1 + 2 ^ -11
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1 + 3 * 2 ^ -11
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("one timestamp step can still round back to two seconds", function()
    local a = window("1.1", 0.75, { ended = "next", ev = { ready(0.75, false, 0), closed(1, 0) } })
    local b = window("1.2", 2.75, { ev = { ready(2.75, false, 0), closed(4, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 0.25 + 2 ^ -51
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 2.25
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 2.25 + 2 ^ -49
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an elapsed time has to round past the split limit", function()
    local a = window("1.1", 1.5, { ended = "next", ev = { ready(1.5, false, 0), closed(2, 0) } })
    local b = window("1.2", 3.5, { ev = { ready(3.5, false, 0), closed(4, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 0.5 + 2 ^ -51
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 2.5
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 2.5 + 2 ^ -49
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeat cannot round away a full age step beyond the limit", function()
    local a = window("1.1", 6, { ev = { ready(6, false, 0), closed(7, 0), ready(8, false, 0) } })
    a.cast = nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 5
    a.ev[3].channelSpell, a.ev[3].channelAge = FISHING, 7 + 2 ^ -49
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[3].channelAge = 7
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("checks a split's required halfway ties against an intervening read of the same channel", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1 - 2 ^ -51, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 6 - 2 ^ -50
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 6.25
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 6.5
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 7
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 8
    ns.Probe:OnEvent("LOOT_READY")
    local a, b = unpack(cap(env).windows)
    T.eq(a.ev[1].channelAge, 5)
    T.eq(b.ev[1].channelAge, 7)
    T.eq(a.ev[3].channelAge, 5.5)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ctl.clock = 8.5
    ns.Probe:OnEvent("LOOT_READY")
    T.eq(b.ev[2].channelAge, 7.5)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    b.ev[2].channelAge = 7.5 + 2 ^ -50
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    b.ev[2].channelAge = 7.5
    a.ev[3].channelAge = 5.5 + 2 ^ -50
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("uses the START spacing before allowing either age to round", function()
    local a = window("1.1", 12, { ended = "next", ev = { ready(12, false, 0), closed(13, 0) } })
    local b = window("1.2", 14, { ev = { ready(14, false, 0), closed(15, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 7 + 2 ^ -50
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 9 + 2 ^ -49
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 9 + 2 ^ -48
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("carries the minimum elapsed time through consecutive splits on the same channel", function()
    local ws = {}
    for i, t in ipairs({ 30.5, 32.5, 34.5 }) do
      local w = window("1." .. i, t, { ended = i == 3 and "tail" or "next",
        ev = { ready(t, false, 0), closed(t + 1, 0) } })
      w.cast = nil
      w.ev[1].channelSpell, w.ev[1].channelAge = FISHING, t - 19.5
      ws[i] = w
    end
    local db = { schema = 1, capture = { windows = ws } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ws[3].ev[1].channelAge = 15 + 2 ^ -47
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("requires an elapsed time on the timestamps' grid even when the ages use a finer one", function()
    local a = window("1.1", 65, { ended = "next", ev = { ready(65, false, 0), closed(66, 0) } })
    local b = window("1.2", 67, { ev = { ready(67, false, 0), closed(68, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 6
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 8 + 3 * 2 ^ -47
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 8 + 2 ^ -46
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START cannot move the successor before the last joined repeat", function()
    local a = window("1.1", 100, { ended = "next", closes = 2,
      ev = { ready(100, false, 0), closed(101.001, 0),
        { t = 101.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" },
        ready(102, false, 0), closed(102, 0),
        { t = 102, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    local b = window("1.2", 102, { ev = { ready(102, false, 0), closed(103, 0) } })
    a.cast, b.cast = nil, nil
    -- The first possible channel reading forces the repeat to the
    -- last representable instant still rounded to 102.
    a.ev[4].channelSpell, a.ev[4].channelAge = FISHING, 1 - 2 ^ -46
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 0
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[4].channelAge = 1 - 2 ^ -45
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("requires a possible clock difference after a fresh START at the split", function()
    local a = window("1.1", 100, { ended = "next", ev = { ready(100, false, 0), closed(100.5, 0),
      { t = 101, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    local b = window("1.2", 102, { ev = { ready(102, false, 0), closed(103, 0) } })
    a.cast, b.cast = nil, nil
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 1 + 2 ^ -47
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1 + 2 ^ -46
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("excludes a split requiring a halfway tie to an odd age at the grid boundary", function()
    local a = window("1.1", 12, { ended = "next", ev = { ready(12, false, 0), closed(13, 0) } })
    local b = window("1.2", 14, { ev = { ready(14, false, 0), closed(15, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 7 - 2 ^ -50
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 9 + 2 ^ -49
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 9 + 2 ^ -48
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("keeps all 343 December 7 client windows scorable at the recorded precision", function()
    local db = Report.load("fixtures/captures/capture-20261207-161832-1.lua")
    local scores = 0
    for _, line in ipairs(Report.lines(db)) do
      if line:find("  score:", 1, true) then scores = scores + 1 end
    end
    T.eq(scores, 343)
  end)

  T.it("allows the channel age written to SavedVariables at 16 significant digits", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1.0625, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 16.0035
    ns.Probe:OnEvent("LOOT_READY")
    local read = cap(env).windows[1].ev[1]
    -- docs/research/curator-addon.md, Float precision. Both recorded
    -- mob captures also use up to 16 significant digits for channelAge.
    read.channelAge = tonumber(("%.16g"):format(read.channelAge))
    T.eq(read.channelAge, 14.941)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    read.channelAge = 14.9410000000001
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  -- A tick may cross two rounded milliseconds. At 8.0095 the sum
  -- with 0.001 also rounds one double short of the next reading.
  for _, case in ipairs({
    { 16, 16.0035, 16.0045, 16.1285, 16.003, 16.005 },
    { 8, 8.0095, 8.0105, 8.1345, 8.009, 8.011 },
  }) do
    local sent, first, second, opened, part, log = unpack(case)
    T.it("allows a single tick between lastChannel and CastPart across opposite ties at " .. sent, function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = sent, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      local tick = 0
      ns.Env.now = function()
        tick = tick + 1
        return tick <= 2 and first or second
      end
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      ns.Env.now = function() return opened end
      ns.Probe:OnEvent("LOOT_READY")
      local w = cap(env).windows[1]
      T.eq(w.cast.start.t, log)
      T.eq(w.ev[1].channelAge, 0.125)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)

    T.it("allows opposite ties from the opening CastPart to Log at " .. sent, function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = sent, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ctl.clock = first
      ns.Probe:OnEvent("LOOT_READY")
      local tick = 0
      ns.Env.now = function()
        tick = tick + 1
        return tick <= 3 and first or second
      end
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      local w = cap(env).windows[1]
      T.eq(w.cast.start.t, part)
      T.eq(w.ev[2].t, log)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      w.ev[2].t = log + 0.001
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("preserves one-tick addition across a power of two", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 63, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    local tick = 0
    ns.Env.now = function()
      tick = tick + 1
      return tick <= 2 and 63.9995 or 64.0005
    end
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ns.Env.now = function() return 64.0015 end
    ns.Probe:OnEvent("LOOT_READY")
    local w = cap(env).windows[1]
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    w.ev[1].channelAge = 0.00201
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("keeps the recorded age when inverse subtraction loses the lower bound", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1.0025, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 16.0035
    ns.Probe:OnEvent("LOOT_READY")
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("checks the forward subtraction against an inherited cast's clock", function()
    local a = window("1.1", 10, { ev = { ready(10, true, 0), closed(10.1, 0) } })
    a.cast.t, a.cast.start = 9, { t = 9, spell = FISHING, name = "Fishing" }
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 1.001
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[1].channelAge = 1.0009
    T.truthy(hasLine(Report.lines(db), "score:"))
    for _, age in ipairs({ -1, 0 / 0, math.huge, "1" }) do
      a.ev[1].channelAge = age
      T.falsy(hasLine(Report.lines(db), "score:"))
    end
  end)

  T.it("compares the previous age in the recorded direction at a new START", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 100.0505, { isFishing = false, slots = { slot(FISH, 1, POOL) } }
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 1000.0625 - 2 ^ -43
    ns.Probe:OnEvent("LOOT_READY")
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
    ctl.clock = 1001
    ns.Probe:OnEvent("LOOT_READY")
    local ws = cap(env).windows
    T.eq(#ws, 2)
    T.eq(ws[1].ev[1].channelAge, 900.012)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("keeps the previous channel until a gap can contain another START", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(101, 0) } })
    local b = window("1.2", 107, { ev = { ready(107, false, 0), closed(108, 0) } })
    a.cast, b.cast = nil, nil
    local read = b.ev[1]
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 6
    local db = { schema = 1, capture = { windows = { a, b } } }
    read.channelSpell, read.channelAge = FISHING, 13
    T.truthy(hasLine(Report.lines(db), "score:"))
    read.channelSpell = CRAFT
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 3
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 0.5
    T.truthy(hasLine(Report.lines(db), "score:"))
    read.channelAge, read.channelSpell = nil, nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.id = "2.1"
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, times in ipairs({ { 16.0035, 16.0045, 16.1285 }, { 63.9995, 64.0005, 64.0015 } }) do
    T.it("retains a measured channel tick across openings at " .. times[1], function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 15, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = times[1] - 0.001
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      local tick = 0
      ns.Env.now = function()
        tick = tick + 1
        return tick <= 2 and times[1] or times[2]
      end
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
      ns.Env.now = function() return times[3] end
      ns.Probe:OnEvent("LOOT_READY")
      local ws = cap(env).windows
      T.eq(#ws, 2)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("keeps a real recorder split when subtracting channel ages loses the final bit", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 0.001, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 2.001
    ns.Probe:OnEvent("LOOT_READY")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 4.001
    ns.Probe:OnEvent("LOOT_READY")
    local a, b = unpack(cap(env).windows)
    T.eq(a.ended, "next")
    T.eq(b.ev[1].channelAge - a.ev[1].channelAge, 2)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("bounds a split by the two channel clocks on opposite sides of a START", function()
    local a = window("1.1", 100, { ended = "next", ev = { ready(100, false, 0), closed(100.5, 0),
      { t = 101, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" } } })
    a.cast.start = { t = 94, spell = FISHING, name = "Fishing" }
    local b = window("1.2", 102, { cast = a.cast, ev = { ready(102, false, 0), closed(102.1, 0) } })
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 6 + 3 * 2 ^ -12
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 1 - 3 * 2 ^ -12
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 1
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("uses exact elapsed time for a split with the same channel and no sources", function()
    local a = window("1.1", 100, { ended = "next", ev = { ready(100, false, 0), closed(101, 0) } })
    local b = window("1.2", 102, { cast = a.cast, ev = { ready(102, false, 0), closed(102.1, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelSpell, a.ev[1].channelAge = FISHING, 6
    b.ev[1].channelSpell, b.ev[1].channelAge = FISHING, 8
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 8 + 2 ^ -12
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(a.ev, 2, { t = 100.5, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" })
    b.ev[1].channelAge = 1.5 + 2 ^ -12
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("times lastChannel before the first CastPart for the same event", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ws = db.capture.windows
    local ev, read = ws[3].ev, ws[4].ev[1]
    ev[#ev + 1] = { t = 1040, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
    ev[#ev + 1] = { t = 1041, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" }
    ws[4].cast = { t = 1040, spell = FISHING, name = "Fishing",
      start = { t = 1040.999, spell = FISHING, name = "Fishing" } }
    read.channelAge = 2
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 2.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 2.002
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an age placing a start in the previous active window needs a channel event", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ws = db.capture.windows
    local ev, read = ws[3].ev, ws[4].ev[1]
    -- Keep the new age larger than the preceding one. A decreasing
    -- age would reject the row independently of the missing START.
    ws[3].cast.start.t, ev[1].channelAge, read.channelAge = 1037, 1.75, 6
    ev[#ev + 1] = { t = 1040, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
    ws[4].cast = { t = 1040, spell = FISHING, name = "Fishing" }
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- Put START before the next SENT, so only the missing event rejects it.
    read.channelAge = 4
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the channel clock cannot predate the preceding event", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ws = db.capture.windows
    local ev, read = ws[3].ev, ws[4].ev[1]
    ev[#ev + 1] = { t = 1040, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
    ev[#ev + 1] = { t = 1040, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" }
    ws[4].cast = { t = 1040, spell = FISHING, name = "Fishing",
      start = { t = 1040, spell = FISHING, name = "Fishing" } }
    read.channelAge = 3
    T.truthy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 3.002
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- Keep the inherited part much older than the latest channel.
    -- Only the intervening event can now rule out that age.
    ev[#ev + 1] = { t = 1041, e = "BAG_UPDATE_DELAYED" }
    ev[#ev + 1] = { t = 1041, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING, name = "Fishing" }
    read.channelAge = 2.002
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 2
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("checks the most recent logged channel start against the next opening read", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ws = db.capture.windows
    local ev, read = ws[3].ev, ws[4].ev[1]
    ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 1040, spellID = FISHING, name = "Fishing" }
    ev[#ev + 1] = { e = "UNIT_SPELLCAST_CHANNEL_START", t = 1041, spellID = FISHING, name = "Fishing" }
    ev[#ev + 1] = { e = "UNIT_SPELLCAST_CHANNEL_START", t = 1042, spellID = "<secret>" }
    ws[4].cast = { t = 1040, spell = FISHING, name = "Fishing",
      start = { t = 1041, spell = FISHING, name = "Fishing" } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelSpell = "<secret>"
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 1.002
    T.truthy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 1.003
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelAge = 0.999
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.channelAge, read.channelSpell = 1, FISHING
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("rejects a cast introduced while the last tail was still logging", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.windows[2].cast.t = 1008
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("bounds the recorded SENT by the event before it", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ws = db.capture.windows
    local ev = ws[3].ev
    ev[#ev + 1] = { t = 1040, e = "BAG_UPDATE_DELAYED" }
    ev[#ev + 1] = { t = 1040, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
    ws[4].cast = { t = 1039.999, spell = FISHING, name = "Fishing" }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ws[4].cast.t = 1040
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, part in ipairs({ "start", "stop" }) do
    T.it("bounds channel " .. part .. " by the next window and an intervening SENT", function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w, successor = unpack(db.capture.windows)
      -- Neither the five-second tail nor a replacement cast should
      -- independently invalidate this otherwise inherited part.
      local shared = { t = successor.t0 + 0.001, spell = "<secret>" }
      w.cast[part], successor.cast = shared, w.cast
      table.insert(successor.ev, 3, { e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), t = shared.t, spellID = "<secret>" })
      T.falsy(hasLine(Report.lines(db), "score:"))
      shared.t = successor.t0
      if part == "start" then
        T.falsy(hasLine(Report.lines(db), "score:"))
        successor.ev[1].channelAge, successor.ev[1].channelSpell = 0, "<secret>"
      end
      T.truthy(hasLine(Report.lines(db), "score:"))
      db.capture.windows[2] = nil
      w.ev[4] = { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
      shared.t = 1015.001
      T.falsy(hasLine(Report.lines(db), "score:"))
      shared.t = 1015
      T.falsy(hasLine(Report.lines(db), "score:"))
      table.insert(w.ev, 4, { e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), t = 1015, spellID = "<secret>" })
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  -- In addition to dispatch and Log, SENT reads the cast clock,
  -- CHANNEL_STOP calls CastPart and CHANNEL_START also times lastChannel.
  for _, case in ipairs({
    { "UNIT_SPELLCAST_SENT", 2 }, { "UNIT_SPELLCAST_CHANNEL_START", 3 }, { "UNIT_SPELLCAST_CHANNEL_STOP", 2 },
  }) do
    T.it("uses the recorder's clock reads for " .. case[1] .. " at expiry", function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      local tick = -1
      ns.Env.now = function()
        tick = tick + 1
        return 1126 + tick / 1000
      end
      if case[1] == "UNIT_SPELLCAST_SENT" then
        ns.Probe:OnEvent(case[1], "player", "", "Cast-1", FISHING)
      else
        ns.Probe:OnEvent(case[1], "player", "Cast-1", FISHING)
      end
      local event = cap(env).windows[1].ev[2]
      T.eq(event.t, 1126 + case[2] / 1000)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      -- The half-millisecond edges can account for one extra
      -- displayed tick. Two are outside the raw dispatch bound.
      event.t = 1126 + (case[2] + 2) / 1000
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  for _, part in ipairs({ "start", "stop" }) do
    T.it("bounds the recorded " .. part .. " separately from Log at timeout", function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ns.Probe:OnEvent("LOOT_READY")
      local tick = -1
      ns.Env.now = function()
        tick = tick + 1
        return 1126 + tick / 1000
      end
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_" .. part:upper(), "player", "Cast-1", FISHING)
      local w = cap(env).windows[1]
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      -- Endpoint rounding can add one displayed millisecond. Move
      -- Log to its last possible tick before moving CastPart to it.
      w.ev[2].t = part == "start" and 1126.004 or 1126.003
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      w.cast[part].t = w.ev[2].t
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  -- At 101.001 the next millisecond distinguishes the deadlines.
  -- At 101 the two upper endpoints round to the same saved time.
  for _, first in ipairs({ "start", "stop" }) do
    T.it("bounds the close clock by a recorded " .. first .. " before Log", function()
      local env, ctl, ns = setup()
      local second = first == "start" and "stop" or "start"
      ctl.clock, ctl.loot = 100, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = 101.001
      ns.Probe:OnEvent("LOOT_CLOSED")
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_" .. first:upper(), "player", "Cast-1", FISHING)
      local w = cap(env).windows[1]
      w.ev[3].t = 101.002
      local tick = -1
      ns.Env.now = function()
        tick = tick + 1
        return 106.001 + tick / 1000
      end
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_" .. second:upper(), "player", "Cast-1", FISHING)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      w.cast[second].t = w.ev[4].t
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      w.cast[first].t = 101.002
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      -- A part inherited before the window is not this event's clock.
      w.cast[first].t = 100
      if first == "start" then w.ev[1].channelAge, w.ev[1].channelSpell = 0, FISHING end
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  for _, key in ipairs({ "sent", "start", "stop" }) do
    T.it("bounds the preceding close by the replacement cast's " .. key, function()
      local function scored(at, recorded, replace)
        local sent = { t = 100.5, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
        local a = window("1.1", 100, { ended = "next", ev = { ready(100, false, 0), sent, closed(101, 0) } })
        local c = { t = 100.5, spell = FISHING, name = "Fishing" }
        local read = ready(at, false, 0)
        if key == "sent" then
          a.ev[4] = { t = 101.001, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
          c.t = recorded
        else
          a.ev[4] = { t = 101.001, e = "UNIT_SPELLCAST_CHANNEL_" .. key:upper(), spellID = FISHING, name = "Fishing" }
          c[key] = { t = recorded, spell = FISHING, name = "Fishing" }
          if key == "start" then read.channelAge, read.channelSpell = at - recorded, FISHING end
        end
        if replace then
          a.ev[5] = { t = 102, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
          c = { t = 102, spell = FISHING, name = "Fishing" }
        end
        local b = window("1.2", at, { cast = c, ev = { read, closed(at, 0) } })
        return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
      end
      T.truthy(scored(106.001, 101))
      -- The cast clock can round down and WindowFor up. A START
      -- additionally supplies the actual elapsed channel age.
      if key == "start" then T.falsy(scored(106.002, 101))
      else T.truthy(scored(106.002, 101)) end
      T.falsy(scored(106.003, 101))
      T.truthy(scored(106.002, 101.001))
      T.truthy(scored(106.002, 101.001, true))
    end)
  end

  for _, part in ipairs({ "start", "stop" }) do
    T.it("requires the last SENT clock even when the window ends by tail before a " .. part .. " snapshot", function()
      local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(101.001, 0),
        { e = "UNIT_SPELLCAST_SENT", t = 101.002, spellID = FISHING, name = "Fishing" } } })
      local at = part == "stop" and 106.003 or 106.004
      a.ev[4] = { e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), t = at, spellID = FISHING, name = "Fishing" }
      local read = ready(107, false, 0)
      -- lastChannel is sampled one call before CastPart. Keep both
      -- ages within one tick of the dispatch deadline under test.
      if part == "start" then read.channelAge, read.channelSpell = 107 - 106.002, FISHING end
      local b = window("1.2", 107, { ev = { read, closed(107, 0) } })
      b.cast.t = 101.001
      b.cast[part] = { t = at, spell = FISHING, name = "Fishing" }
      local db = { schema = 1, capture = { windows = { a, b } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.cast[part].t = at == 106.003 and 106.002 or 106.003
      T.truthy(hasLine(Report.lines(db), "score:"))
      b.cast[part].t, b.cast.t = at, 101.002
      if part == "start" then read.channelAge = 107 - 106.003 end
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)

    T.it("uses a " .. part .. " first gained in the opening millisecond to bound a close", function()
      local a = window("1.1", 98, { ended = "next", ev = { ready(98, false, 0), closed(98, 0) } })
      local b = window("1.2", 101.001, { ev = { ready(101.001, false, 0), closed(101.001, 0) } })
      b.cast.t = a.cast.t
      b.cast[part] = { t = 101.001, spell = FISHING, name = "Fishing" }
      b.ev[3] = { e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), t = 101.002, spellID = FISHING, name = "Fishing" }
      local later = part == "start" and "stop" or "start"
      local at = later == "stop" and 106.003 or 106.004
      b.ev[4] = { e = "UNIT_SPELLCAST_CHANNEL_" .. later:upper(), t = at, spellID = FISHING, name = "Fishing" }
      b.cast[later] = { t = at, spell = FISHING, name = "Fishing" }
      local db = { schema = 1, capture = { windows = { a, b } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.cast[later].t = at == 106.003 and 106.002 or 106.003
      T.truthy(hasLine(Report.lines(db), "score:"))
      b.cast[later].t, b.cast[part].t = at, 101.002
      T.truthy(hasLine(Report.lines(db), "score:"))
      -- The cast can also arrive by SENT during the preceding tail.
      a.ev[3] = { e = "UNIT_SPELLCAST_SENT", t = 99, spellID = FISHING, name = "Fishing" }
      b.cast.t = 99
      T.truthy(hasLine(Report.lines(db), "score:"))
      b.cast[part].t = 101.001
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("recognizes a channel stop recorded with capture off", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ns.Probe:OnEvent("LOOT_READY")
    ctl.slash("capture off")
    ctl.clock = 1007
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", FISHING)
    local w = cap(env).windows[1]
    T.eq(w.cast.stop.t, 1007)
    T.eq(#w.ev, 1)
    ctl.slash("capture on")
    local lines = Report.lines(env.AzerothAquariumDB)
    T.truthy(hasLine(lines, "CHANNEL_STOP 990100 +1.000"))
    T.falsy(hasLine(lines, "score:"))
  end)

  -- Expire can run just before the new channel, with both times
  -- rounding to the final log and the next opening. CastPart then
  -- fills the replacement cast while no window is logging events.
  T.it("allows an unlogged replacement channel in a rounded tail gap", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 100, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 100.1
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 102
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ctl.clock = 105.1
    ns.Probe:OnEvent("BAG_UPDATE_DELAYED")
    ctl.clock = 105.1002
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 105.1004
    ns.Probe:OnEvent("LOOT_READY")
    local a, b = unpack(cap(env).windows)
    T.eq(a.ended, "tail")
    T.eq(a.ev[#a.ev].t, b.t0)
    T.eq(b.cast.start.t, b.t0)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("rejects an unlogged cast while the preceding window was active", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ws = db.capture.windows
    ws[4].cast = { t = 1040, name = "Fishing", spell = FISHING }
    T.falsy(hasLine(Report.lines(db), "score:"))
    local ev = ws[3].ev
    ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 1040.001, name = "Fishing", spellID = FISHING }
    T.truthy(hasLine(Report.lines(db), "score: MISSED 990002 (received, never confirmed)"))
    ws[4].cast.t = 1041
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, field in ipairs({ "name", "spell" }) do
    T.it("checks the cast " .. field .. " against the snapshot and the last SENT", function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local ws = db.capture.windows
      ws[4].cast[field] = field == "name" and "Test Bolt of Cloth" or CRAFT
      T.falsy(hasLine(Report.lines(db), "score:"))
      local ev = ws[3].ev
      ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 1040, name = "Fishing", spellID = FISHING }
      ws[4].cast.t = 1040
      ws[4].cast.start, ws[4].cast.stop = nil, nil
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, part in ipairs({ "start", "stop" }) do
    T.it("checks the recorded channel " .. part .. " against its SENT", function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local w = db.capture.windows[2]
      w.cast[part] = { t = w.t0 + 0.001, name = "Fishing", spell = FISHING }
      table.insert(w.ev, 3, { e = "UNIT_SPELLCAST_CHANNEL_" .. part:upper(), t = w.t0 + 0.001,
        name = "Fishing", spellID = FISHING })
      T.truthy(hasLine(Report.lines(db), "score:"))
      w.cast[part].t = w.cast.t - 1
      T.falsy(hasLine(Report.lines(db), "score:"))
      w.cast[part].t = nil
      T.falsy(hasLine(Report.lines(db), "score:"))
      w.cast[part] = false
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("accepts a repeat with a tick before WindowFor and another before Log", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local readings, i = { 1126, 1126.001, 1126.002 }, 0
    ns.Env.now = function()
      i = i + 1
      return readings[i]
    end
    ns.Probe:OnEvent("LOOT_READY")
    local w = cap(env).windows[1]
    T.eq(w.ev[2].t, 1126.002)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a repeat cannot be read before a close already past the join deadline", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    db.capture.windows[2] = nil
    w.ev[3].t = w.t0 + 2.001
    w.ev[4] = ready(w.ev[3].t, false, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("rejects a new cast already old when the previous window opened", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.windows[2].cast = { t = 1005, name = "Fishing", spell = FISHING }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("cannot introduce a previously absent cast before the preceding opening", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.windows[1].cast = nil
    db.capture.windows[2].cast.t = 1005
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("cannot dispatch a second event after a late Log at expiry", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    db.capture.windows[2] = nil
    w.ev[2].t, w.ev[3].t = 1126.001, 1126.001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("requires the opening read to be logged within one tick", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    db.capture.windows[2] = nil
    w.closes, w.ended, w.ev[3], w.ev[2] = 0, "timeout", nil, nil
    w.ev[1].t = w.t0 + 0.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.ev[1].t = w.t0 + 40
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("accounts for separate ticks after logging a close and before WindowFor", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local readings, i = { 1010, 1010, 1010.001, 1015.001, 1015.002, 1015.002 }, 0
    ns.Env.now = function()
      i = i + 1
      return readings[i]
    end
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    local ws = cap(env).windows
    T.eq(ws[1].ev[2].t, 1010)
    T.eq(ws[1].ended, "next")
    T.eq(ws[2].t0, 1015.002)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  -- A dispatch at expiry can reach WindowFor on the next tick.
  for _, afterClose in ipairs({ true, false }) do
    T.it("accepts one tick before WindowFor, after close " .. tostring(afterClose), function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = 1010
      if afterClose then
        ns.Probe:OnEvent("LOOT_CLOSED")
      else
        ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      end
      local reads, deadline = 0, afterClose and 1015 or 1126
      ns.Env.now = function()
        reads = reads + 1
        return reads == 1 and deadline or deadline + 0.001
      end
      ns.Probe:OnEvent("LOOT_READY")
      local ws = cap(env).windows
      T.eq(ws[1].ended, "next")
      T.eq(ws[2].t0, deadline + 0.001)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  for _, case in ipairs({
    { 1015, true, true }, { 1015.004, true, true }, { 1015.005, true, false }, { 1126, false, true }, { 1126.002, false, false },
  }) do
    T.it("checks the latest possible successor at " .. case[1], function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w, at = db.capture.windows[1], case[1]
      w.ended = "next"
      if not case[2] then w.closes, w.ev[3] = 0, nil end
      local read = ready(at, false, 1, JUNK, "C0FFEE")
      read.channelAge, read.channelSpell = at - w.cast.start.t, w.ev[1].channelSpell
      db.capture.windows[2] = window("1.2", at, { cast = w.cast, ev = { read, closed(at, 0) } })
      T.eq(hasLine(Report.lines(db), "score:") ~= nil, case[3])
    end)
  end

  -- Probe:Expire and Probe:Log read the clock separately. A message
  -- dispatched at expiry can reach Log on the following tick.
  T.it("scores a real probe trace with one tick between Expire and Log", function()
    local env, ctl, ns = setup()
    ctl.clock = 1006
    ctl.loot = { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local reads = 0
    ns.Env.now = function()
      reads = reads + 1
      return reads == 1 and 1126 or 1126.001
    end
    ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    ns.Probe:Expire(1127)
    local w = cap(env).windows[1]
    T.eq(w.ended, "timeout")
    T.eq(w.receipts[1].t, 1126.001)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score: ok"))
  end)

  -- A closed repeat has to reach WindowFor before the two-second
  -- boundary. Its later Log cannot move the first close beyond that.
  for _, case in ipairs({ { 107.001, true }, { 107.002, true }, { 107.003, false } }) do
    T.it("bounds a second close following a repeat logged one tick late, " .. case[1], function()
      local w = window("1.1", 100, { closes = 2, ev = {
        ready(100, false, 0), closed(102, 0), ready(102.001, false, 0), closed(case[1], 0),
      } })
      local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
      T.eq(hasLine(lines, "score:") ~= nil, case[2])
    end)
  end

  T.it("requires millisecond timestamps as recorded by Probe", function()
    local w = window("1.1", 1006, { ev = {
      ready(1006, false, 0), closed(1008.00025, 0), ready(1008.00125, false, 0),
    } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.falsy(hasLine(lines, "score:"))
  end)

  -- SameWindow cannot add a repeat after another cast while open,
  -- or after two seconds when closed. Allow one tick before Log.
  for _, case in ipairs({
    { "open, no new cast", 103, nil, true },
    { "open, new cast", 101, "UNIT_SPELLCAST_SENT", false },
    { "closed, last tick", 102.001, "LOOT_CLOSED", true },
    { "closed, opposite rounding", 102.002, "LOOT_CLOSED", true },
    { "closed, too late", 102.003, "LOOT_CLOSED", false },
  }) do
    T.it("checks whether a repeat could have joined, " .. case[1], function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local ev = { ready(100, false, 0) }
      local wasClosed = case[3] == "LOOT_CLOSED"
      if wasClosed then
        ev[2] = closed(100.5, 0)
      elseif case[3] then
        ev[2] = { t = 100.5, e = case[3], spellID = FISHING, name = "Fishing" }
      end
      ev[#ev + 1] = ready(case[2], false, 0)
      db.capture.windows = { window("1.1", 100, {
        ev = ev, closes = wasClosed and 1 or 0, ended = wasClosed and "tail" or "timeout",
      }) }
      T.eq(hasLine(Report.lines(db), "score:") ~= nil, case[4])
    end)
  end

  -- A repeat can introduce a source alongside a known one. If it
  -- has none in common with any earlier read, Probe starts a new window.
  for _, change in ipairs({
    { "new object", function(sl) sl.srcId = 990900 end },
    { "new spawn", function(sl) sl.srcTag = "0B0B02" end },
    { "new kind", function(sl) sl.srcKind = "Creature" end },
  }) do
    T.it("detects a repeated read with a disjoint source, " .. change[1], function()
      local db = Report.load("fixtures/replay/double-ready.lua")
      change[2](db.capture.windows[1].ev[2].slots[1])
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  -- The second read can join via either of two unknown sources. The
  -- third forces one choice, leaving no free tag for the fourth read.
  for _, creatureFirst in ipairs({ true, false }) do
    T.it("limits ambiguous legacy overlaps, Creature first " .. tostring(creatureFirst), function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local function source(t, creature, tag)
        local e = ready(t, false, 1, FISH, tag)
        if creature then e.slots[1].srcKind, e.slots[1].srcId = "Creature", 990800 end
        return e
      end
      local a, b = source(100, false, "0B0B01"), source(101, false, "0B0B02")
      a.slots[2], a.n = source(100, true, "0BEEF1").slots[1], 2
      b.slots[1].srcKinds = { "GameObject", "Creature", "GameObject" }
      local ev = { a, b, source(102, creatureFirst, "0B0B03") }
      db.capture.windows = { window("1.1", 100, { ev = ev, closes = 0, ended = "timeout" }) }
      T.truthy(hasLine(Report.lines(db), "score:"))
      ev[4] = source(103, not creatureFirst, "C0FFEE")
      ev[4].slots[1].link = link(FISH)
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  -- A missing tag from an old merged source can explain one overlap,
  -- but it cannot take a different value on the next read.
  for _, index in ipairs({ 1, 2 }) do
    T.it("uses an unknown legacy tag only once from read " .. index, function()
      local db = Report.load("fixtures/replay/double-ready.lua")
      local ev = db.capture.windows[1].ev
      local sl = ev[index].slots[1]
      sl.nSources, sl.srcKinds = 2, { sl.srcKind, sl.srcKind }
      ev[2].slots[1].srcTag = "0B0B02"
      T.truthy(hasLine(Report.lines(db), "score:"))
      ev[3].slots[1].srcTag = "0B0B03"
      T.falsy(hasLine(Report.lines(db), "score:"))
      sl.nSources, sl.srcKinds[3] = 3, sl.srcKind
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("keeps an overlapping source that was added during a repeated read", function()
    local db = Report.load("fixtures/replay/double-ready.lua")
    local ev = db.capture.windows[1].ev
    local sl = ev[2].slots[1]
    sl.nSources = 2
    sl.srcKinds, sl.srcIds, sl.srcTags = { sl.srcKind, sl.srcKind }, { sl.srcId, sl.srcId }, { sl.srcTag, "0B0B02" }
    ev[3].slots[1].srcTag = "0B0B02"
    T.truthy(hasLine(Report.lines(db), "score: ok"))
  end)

  T.it("checks all readable sources including non-item slots", function()
    local db = Report.load("fixtures/replay/double-ready.lua")
    local ev = db.capture.windows[1].ev
    ev[2].slots[1].srcTag = "0B0B02"
    ev[2].slots[2] = { slotType = 2, srcKind = "GameObject", srcId = 990950, srcTag = "0B0B01", qty = 0 }
    ev[2].n = 2
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("cannot replay an older Fishing cast as a fresh one", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.windows[2].cast = { t = 999, name = "Fishing", spell = FISHING }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("cannot lose an established cast in a later record of the same session", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    db.capture.windows[2].cast = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("cannot predate the cast logged during a previous window", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ev = db.capture.windows[1].ev
    ev[#ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = 1008, name = "Fishing", spellID = FISHING }
    db.capture.windows[2].cast.t = 1007.5
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("preserves an exact dispatch tick when the raw repeat rounds up", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1000, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock = 1029.9995
    ns.Probe:OnEvent("LOOT_READY")
    local tick = 0
    ns.Env.now = function()
      tick = tick + 1
      return tick <= 2 and 1029.9995 or 1030
    end
    ns.Probe:OnEvent("LOOT_READY")
    tick = 0
    ns.Env.now = function()
      tick = tick + 1
      return tick == 1 and 1149.9995 or 1150.0005
    end
    ns.Probe:OnEvent("LOOT_READY")
    ns.Env.now = function() return 1270.0005 end
    ns.Probe:OnEvent("BAG_UPDATE_DELAYED")
    ns.Probe:OnEvent("BAG_UPDATE_DELAYED")
    local w = cap(env).windows[1]
    T.eq(#w.ev, 5)
    T.eq(w.ev[2].channelAge, w.ev[1].channelAge)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    w.ev[4].t, w.ev[5].t = 1270.002, 1270.002
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  for _, ending in ipairs({ "active", "next" }) do
    T.it("checks the last dispatch against the repeat clock when " .. ending, function()
      local r = { t = 1620.001, itemID = FISH, count = 1 }
      local a = window("1.1", 1500, { closes = 0, ev = { ready(1500, false, 1, JUNK, "C0FFEE"),
        ready(1500.001, false, 0), { t = 1620, e = "BAG_UPDATE_DELAYED" }, chat(r) }, receipts = { r } })
      a.cast, a.ended = nil, nil
      a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
      a.ev[2].channelAge, a.ev[2].channelSpell = 6, FISHING
      local db = { schema = 1, capture = { windows = { a } } }
      if ending == "next" then
        a.ended = "next"
        local b = window("1.2", 1620.001, { ev = { ready(1620.001, false, 1, FISH, "0BEEF1"), closed(1621, 0) } })
        b.cast = nil
        b.ev[1].channelAge, b.ev[1].channelSpell = 126.001, FISHING
        db.capture.windows[2] = b
        -- A further opening needs its own active dispatch.
        r.t, a.ev[4].t = 1620, 1620
      end
      T.truthy(hasLine(Report.lines(db), "score:"))
      r.t, a.ev[4].t = 1620.001, 1620.001
      if ending == "active" then a.ev[3].t = 1620.001 end
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, event in ipairs({ "close", "repeat" }) do
    T.it("checks the active deadline before a " .. event .. " resets it", function()
      local r = { t = 1620, itemID = FISH, count = 1 }
      local last = event == "close" and closed(1620.001, 0) or ready(1620.001, false, 0)
      if event == "repeat" then last.channelAge, last.channelSpell = 126.001, FISHING end
      local a = window("1.1", 1500, { ev = { ready(1500, false, 0), ready(1500.001, false, 0),
        chat(r), last }, receipts = { r } })
      a.cast = nil
      if event == "repeat" then a.ended, a.closes = nil, 0 end
      a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
      a.ev[2].channelAge, a.ev[2].channelSpell = 6, FISHING
      local db = { schema = 1, capture = { windows = { a } } }
      T.truthy(hasLine(Report.lines(db), "score:"))
      r.t, a.ev[3].t = 1620.001, 1620.001
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("bounds a close by the following channel clock", function()
    local a = window("1.1", 1000, { ev = { ready(1000, false, 0), closed(1001, 0),
      { e = "UNIT_SPELLCAST_CHANNEL_START", t = 1001.002, spellID = FISHING, name = "Fishing" },
      ready(1002, false, 0), { t = 1006, e = "BAG_UPDATE_DELAYED" }, { t = 1006, e = "BAG_UPDATE_DELAYED" } } })
    a.cast = nil
    a.ev[4].channelAge, a.ev[4].channelSpell = 1, FISHING
    local db = { schema = 1, capture = { windows = { a } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.ev[5].t, a.ev[6].t = 1006.002, 1006.002
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("bounds a timeout repeat by the elapsed channel time before Log", function()
    local a = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 0), ready(1126.002, false, 0) } })
    a.ended, a.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    a.ev[2].channelAge, a.ev[2].channelSpell = 126.0009765625, FISHING
    local db = { schema = 1, capture = { windows = { a } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.ev[2].channelAge = 126.00146484375
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("checks elapsed channel time from a read after close to a later repeat", function()
    local a = window("1.1", 1000, { ev = { ready(1000, false, 0), closed(1000, 0),
      ready(1000, false, 0), ready(1005.002, false, 0) } })
    a.cast = nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    a.ev[3].channelAge, a.ev[3].channelSpell = 6, FISHING
    a.ev[4].channelAge, a.ev[4].channelSpell = 11.0009765625, FISHING
    local db = { schema = 1, capture = { windows = { a } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.ev[4].channelAge = 11.00146484375
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("carries dispatch evidence into the following read", function()
    local a = window("1.1", 1500, { ended = "timeout", closes = 0, ev = {
      ready(1500, false, 0), ready(1500.001, false, 0), { t = 1620.001, e = "BAG_UPDATE_DELAYED" },
      ready(1620.001, false, 0), ready(1620.002, false, 0) } })
    a.cast = nil
    for i, age in pairs({ 6, 6.00048828125, nil, 126.00146484375, 126.001953125 }) do
      a.ev[i].channelAge, a.ev[i].channelSpell = age, FISHING
    end
    a.ended = nil
    local db = { schema = 1, capture = { windows = { a } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.ev[5].t = 1620.001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("caps the close clock by the next opening", function()
    local a = window("1.1", 1006, { ended = "next", ev = { ready(1006, false, 0), closed(1010, 0) } })
    local r = { t = 1015.002, itemID = FISH, count = 1 }
    local b = window("1.2", 1010, { cast = a.cast, ev = { ready(1010, false, 0), closed(1016, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    a.receipts[1] = r
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later message can round to the same millisecond as the cutoff", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 1014
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1015.0002
    ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    local a, b = unpack(cap(env).windows)
    T.eq(#a.receipts, 0)
    T.eq(b.receipts[1].t, 1015)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    b.receipts[1].t, b.ev[2].t = 1014.999, 1014.999
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("can copy just the earlier of two messages rounding to the last tick", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local reads = 0
    ctl.api("GetTime", function()
      reads = reads + 1
      return reads <= 2 and 1010 or 1010.001
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.api("GetTime", function() return ctl.clock end)
    ctl.clock = 1014
    ns.Probe:OnEvent("LOOT_READY")
    for i, id in ipairs({ FISH, JUNK }) do
      ctl.clock = i == 1 and 1015.0008 or 1015.0012
      ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(id) .. ".",
        "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    end
    local a, b = unpack(cap(env).windows)
    T.eq(#a.receipts, 1)
    T.eq(b.receipts[1].t, b.receipts[2].t)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    a.receipts[1] = b.receipts[2]
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("the repeat clock can expire before its log time implies", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 100, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local reads = 0
    ctl.api("GetTime", function()
      reads = reads + 1
      return reads <= 2 and 101 or 101.001
    end)
    ns.Probe:OnEvent("LOOT_READY")
    ctl.api("GetTime", function() return ctl.clock end)
    ctl.clock = 222
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 226.001
    ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    local a, b = unpack(cap(env).windows)
    T.eq(a.ended, "timeout")
    T.eq(a.ev[2].t, 101.001)
    T.eq(#a.receipts, 0)
    T.eq(#b.receipts, 1)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    a.receipts[1] = b.receipts[1]
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    b.receipts[1].t, b.ev[2].t = 226.002, 226.002
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a timeout receipt must follow even the last late event", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    db.capture.windows[2] = nil
    w.closes, w.ended = 0, "timeout"
    w.ev[3] = { e = "BAG_UPDATE_DELAYED", t = 1126.001 }
    w.receipts[1] = { t = 1126, itemID = FISH, count = 1 }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.receipts[1].t = 1126.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("rejects a timeout gap longer than Probe's receipt buffer", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0) } })
    local db = { schema = 1, capture = { windows = { a } } }
    for i = 1, 31 do a.receipts[i] = { t = 221, itemID = FISH, count = 1 } end
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[31] = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a copied message must reach every intervening window", function()
    local a = window("1.1", 100, { ended = "next", closes = 0, ev = { ready(100, false, 1, FISH, "4E2A3B") } })
    local b = window("1.2", 101, { ended = "next", cast = a.cast, closes = 0,
      ev = { ready(101, false, 1, FISH, "C0FFEE") } })
    local r = { t = 106, itemID = FISH, count = 1 }
    local c = window("1.3", 101, { cast = a.cast, ev = { ready(101, false, 1, FISH, "0BEEF1"), closed(107, 0) },
      receipts = { r } })
    a.receipts[1] = r
    local db = { schema = 1, capture = { windows = { a, b, c } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("requires one timeout to explain both a gap receipt and a later copy", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0), ready(101.001, false, 0) } })
    local r = { t = 226.001, itemID = FISH, count = 1 }
    local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), closed(227, 0) }, receipts = { r } })
    a.receipts = { { t = 221, itemID = JUNK, count = 1 }, r }
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1].t = 221.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("adds both timeout durations before rounding the receipt cutoff", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 100.00049999999999, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = ctl.clock + 120 + 5
    ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    local w = cap(env).windows[1]
    T.eq(w.t0, 100)
    T.eq(w.receipts[1].t, 225.001)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    w.receipts[1].t = 225.002
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("requires copies through the last proven active dispatch", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0), ready(101.001, false, 0),
      { e = "BAG_UPDATE_DELAYED", t = 221.001 }, { e = "BAG_UPDATE_DELAYED", t = 221.001 } } })
    local r = { t = 226, itemID = FISH, count = 1 }
    local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), closed(227, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later opening narrows the prior read through an intervening channel start", function()
    local first, last = ready(100, false, 0), ready(221, false, 0)
    first.channelSpell, last.channelSpell = FISHING, FISHING
    first.channelAge, last.channelAge = 6, 121 + 1 / 2048
    local start = { t = 100, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local a = window("1.1", 100, { ev = { first, start }, closes = 0, ended = "timeout" })
    local r = { t = 225.001, itemID = FISH, count = 1 }
    local b = window("1.2", 221, { ev = { last, chat(r), closed(r.t, 0) }, receipts = { r } })
    a.cast, b.cast = nil, nil
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "pipeline: 2 ok"))
    a.receipts[1] = r
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later opening narrows an unaged last read before the first channel start", function()
    local start = { t = 100, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local a = window("1.1", 100, { ev = { ready(100, false, 0), start }, closes = 0, ended = "timeout" })
    local last = ready(221, false, 0)
    last.channelSpell, last.channelAge = FISHING, 121 + 1 / 2048
    local r = { t = 225.001, itemID = FISH, count = 1 }
    local b = window("1.2", 221, { ev = { last, chat(r), closed(r.t, 0) }, receipts = { r } })
    a.cast, b.cast = nil, nil
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "pipeline: 2 ok"))
    a.receipts[1] = r
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later opening narrows the repeat before a later channel start", function()
    local start = { t = 100, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local a = window("1.1", 99.999, { ev = { ready(99.999, false, 0), ready(100, false, 0), start }, closes = 0, ended = "timeout" })
    local last = ready(221, false, 0)
    last.channelSpell, last.channelAge = FISHING, 121 + 1 / 2048
    local r = { t = 225.001, itemID = FISH, count = 1 }
    local b = window("1.2", 221, { ev = { last, chat(r), closed(r.t, 0) }, receipts = { r } })
    a.cast, b.cast = nil, nil
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "pipeline: 2 ok"))
    a.receipts[1] = r
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("identical ages cap a repeat's clock before its late Log", function()
    local a = window("1.1", 1006, { ended = "timeout", closes = 0, ev = { ready(1006, false, 0), ready(1006.001, false, 0) } })
    a.cast = nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    a.ev[2].channelAge, a.ev[2].channelSpell = 6, FISHING
    a.receipts[1] = { t = 1131.001, itemID = FISH, count = 1 }
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1].t = 1131
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, part in ipairs({ "sent", "start", "stop" }) do
    T.it("uses an unlogged " .. part .. " to cap the timeout", function()
      local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0), ready(101.001, false, 0) } })
      local r = { t = 226.001, itemID = FISH, count = 1 }
      local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), closed(227, 0) }, receipts = { r } })
      if part == "sent" then
        b.cast = { t = 221, spell = FISHING, name = "Fishing" }
      else
        a.cast[part] = { t = 221, spell = FISHING, name = "Fishing" }
        if part == "start" then b.ev[1].channelAge, b.ev[1].channelSpell = 1, FISHING end
      end
      local db = { schema = 1, capture = { windows = { a, b } } }
      a.receipts[1] = r
      T.falsy(hasLine(Report.lines(db), "score:"))
      a.receipts[1] = nil
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("allows close and tail to round in opposite directions over two clock ticks", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 8, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local n = 0
    ctl.api("GetTime", function()
      n = n + 1
      if n <= 2 then return 8.0095 end
      return n == 3 and 8.0105 or 8.0115
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.api("GetTime", function() return ctl.clock end)
    ctl.clock = 12
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 13.0115
    ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    local a = cap(env).windows[1]
    T.eq(a.ev[2].t, 8.009)
    T.eq(a.receipts[1].t, 13.012)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("caps the close time by a repeat with the original channel age", function()
    local a = window("1.1", 1006, { nextAt = 1010, ev = { ready(1006, false, 1, FISH, "C0FFEE"),
      closed(1006, 0), ready(1006.001, false, 1, FISH, "C0FFEE") } })
    local r = { t = 1011.001, itemID = FISH, count = 1 }
    local b = window("1.2", 1010, { ev = { ready(1010, false, 1, FISH, "0BEEF1"), closed(1012, 0) }, receipts = { r } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    a.ev[3].channelAge, a.ev[3].channelSpell = 6, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 10, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later window can tighten the latest rejoin after a close", function()
    local a = window("1.1", 1006, { nextAt = 1010, ev = { ready(1006, false, 1, FISH, "C0FFEE"),
      closed(1006, 0), ready(1006.001, false, 1, FISH, "C0FFEE") } })
    local r = { t = 1011.001, itemID = FISH, count = 1 }
    local b = window("1.2", 1010, { ev = { ready(1010, false, 1, FISH, "0BEEF1"), closed(1012, 0) }, receipts = { r } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    a.ev[3].channelAge, a.ev[3].channelSpell = 6 + 1 / 4096, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 10, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 10 + 2 / 4096
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START just before the close still precedes any receipt copy", function()
    local function trial(age, copied)
      local start = { t = 600, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local a = window("1.1", 599, { ended = "next", ev = { ready(599, false, 1, JUNK), start, closed(600, 0) } })
      local r = { t = 605, itemID = FISH, count = 1 }
      local last = ready(601.001, false, 1, FISH, "0BEEF1")
      last.channelSpell, last.channelAge = FISHING, age
      local b = window("1.2", 601.001, { closes = 0, ended = "timeout", ev = { last }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
    end
    local tick = 2 ^ -43
    T.truthy(trial(1 + tick, true))
    T.truthy(trial(1 + 2 * tick, false))
    T.falsy(trial(1 + tick, false))
  end)

  T.it("requires receipts before a repeat whose latest time is known across a START", function()
    local function trial(age, copied)
      local first, opening, last = ready(600, false, 1, JUNK), ready(604, false, 1, FISH, "0BEEF1"), ready(605, false, 0)
      first.channelSpell, opening.channelSpell, last.channelSpell = FISHING, FISHING, FISHING
      first.channelAge, opening.channelAge, last.channelAge = 1, 5 - 1 / 2048, age
      local a = window("1.1", 600, { ended = "next", ev = { first, closed(600, 0) } })
      local r = { t = 605, itemID = FISH, count = 1 }
      local start = { t = 604, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local b = window("1.2", 604, { closes = 0, ended = "timeout",
        ev = { opening, start, chat(r), last }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
    end
    T.truthy(trial(1 - 3 / 4096, true))
    T.truthy(trial(1, false))
    T.falsy(trial(1 - 3 / 4096, false))
  end)

  T.it("compares a repeat against the deadline after all readings have narrowed its clock", function()
    local function trial(age, copied)
      local first, opening, last = ready(600, false, 1, JUNK), ready(604, false, 1, FISH, "0BEEF1"), ready(605, false, 0)
      first.channelSpell, opening.channelSpell, last.channelSpell = FISHING, FISHING, FISHING
      first.channelAge, opening.channelAge, last.channelAge = 1, 5 - 1 / 2048, 1
      local a = window("1.1", 600, { ended = "next", ev = { first, closed(600, 0) } })
      local r = { t = 605, itemID = FISH, count = 1 }
      local start = { t = 604, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local later = ready(606, false, 0)
      later.channelSpell, later.channelAge = FISHING, age
      local b = window("1.2", 604, { closes = 0, ended = "timeout",
        ev = { opening, start, chat(r), last, later }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
    end
    T.truthy(trial(2 + 3 / 4096, true))
    T.truthy(trial(2, false))
    T.falsy(trial(2 + 3 / 4096, false))
  end)

  T.it("a second channel start bounds the first through the read between them", function()
    local function trial(age, copied)
      local first, opening = ready(600, false, 1, JUNK), ready(604, false, 1, FISH, "0BEEF1")
      first.channelSpell, opening.channelSpell = FISHING, FISHING
      first.channelAge, opening.channelAge = 1, 5 - 1 / 2048
      local a = window("1.1", 600, { ended = "next", ev = { first, closed(600, 0) } })
      local r = { t = 605, itemID = FISH, count = 1 }
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local middle, last = ready(606, false, 0), ready(607, false, 0)
      middle.channelSpell, last.channelSpell = FISHING, FISHING
      middle.channelAge, last.channelAge = 1, age
      local b = window("1.2", 604, { closes = 0, ended = "timeout",
        ev = { opening, chat(r), start(605.001), middle, start(606.001), last }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
    end
    T.truthy(trial(1 + 3 / 4096, true))
    T.truthy(trial(1, false))
    T.falsy(trial(1 + 3 / 4096, false))
  end)

  T.it("requires a receipt before a START narrowed by the next reading", function()
    local function trial(age, copied)
      local first, opening, last = ready(600, false, 1, JUNK), ready(604, false, 1, FISH, "0BEEF1"), ready(606, false, 0)
      first.channelSpell, opening.channelSpell, last.channelSpell = FISHING, FISHING, FISHING
      first.channelAge, opening.channelAge, last.channelAge = 1, 5 - 1 / 2048, age
      local a = window("1.1", 600, { ended = "next", ev = { first, closed(600, 0) } })
      local r = { t = 605, itemID = FISH, count = 1 }
      local start = { t = 605, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local b = window("1.2", 604, { closes = 0, ended = "timeout",
        ev = { opening, chat(r), start, last }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
    end
    T.truthy(trial(1 + 3 / 4096, true))
    T.truthy(trial(1, false))
    T.falsy(trial(1 + 3 / 4096, false))
  end)

  local function replacementWindow()
    local first, rejoin = ready(599, false, 1, JUNK), ready(600, false, 1, JUNK)
    local opening = ready(604.5, false, 1, FISH, "0BEEF1")
    first.channelSpell, rejoin.channelSpell, opening.channelSpell = FISHING, FISHING, FISHING
    first.channelAge, rejoin.channelAge, opening.channelAge = 1, 2 - 1 / 2048, 6.5 - 1 / 2048
    local a = window("1.1", 599, { ended = "next", ev = { first, closed(600, 0), rejoin } })
    local r = { t = 605, itemID = FISH, count = 1 }
    local start = { t = 605, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    return a, opening, r, start
  end

  for _, key in ipairs({ "channelAge", "channelSpell" }) do
    T.it("each recorded START keeps the close carrying an unexpected " .. key, function()
      local function trial(value)
        local a, opening, _, start = replacementWindow()
        local close = closed(605, 0)
        close[key] = value
        local b = window("1.2", opening.t, { ev = { opening, start, close } })
        a.cast, b.cast = nil, nil
        local lines = Report.lines({ schema = 1, capture = { windows = { a, b } } })
        local rows, details = {}, {}
        for _, line in ipairs(lines) do
          local id = line:match("^window (%S+) at")
          local event = line:match("^  (%+[%d.]+ [%u_]+)")
          if event then details[#details + 1] = line end
          rows[#rows + 1] = id or event or line:match("^  (score:.*)")
        end
        return table.concat(rows, " | "), lines, table.concat(details, "\n")
      end
      local first = "1.1 | +0.000 LOOT_READY | +1.000 LOOT_CLOSED | +1.000 LOOT_READY"
      local second = "1.2 | +0.000 LOOT_READY | +0.500 UNIT_SPELLCAST_CHANNEL_START | +0.500 LOOT_CLOSED"
      local rows, lines, recovered = trial(key == "channelAge" and 0 or FISHING)
      T.eq(rows, first .. " | " .. second)
      T.falsy(hasLine(lines, "score:"))
      T.falsy(hasLine(lines, "pipeline:"))
      T.falsy(hasLine(lines, "open questions:"))
      local ok = " | score: ok (not fishing loot)"
      local control, _, original = trial(nil)
      T.eq(control, first .. ok .. " | " .. second .. ok)
      T.eq(recovered, original)
    end)
  end

  local function checkTimingLimit(limited, db)
    -- Keep the expected rows independent of any in-place changes
    -- the report might make, including the loss of repeated events.
    local expected = {}
    for _, w in ipairs(db.capture.windows) do
      expected[#expected + 1] = "window " .. w.id .. " at"
      for _, event in ipairs(w.ev) do
        expected[#expected + 1] = ("  %+.3f %s"):format(event.t - w.t0, event.e)
      end
      for _, r in ipairs(w.receipts) do
        expected[#expected + 1] = ("  receipt %+.3f %sx%s"):format(r.t - w.t0, r.itemID, r.count)
      end
    end
    local scored = Report.lines(db)
    local lines = limited.lines(db)
    T.truthy(hasLine(lines, "timing search limit reached, scoring and open questions skipped"))
    T.falsy(hasLine(lines, "score:"))
    T.falsy(hasLine(lines, "pipeline:"))
    T.falsy(hasLine(lines, "open questions:"))
    T.falsy(hasLine(lines, "damaged window list"))
    -- Both fixtures have just window headers, events and receipts.
    -- Compare the complete text too, including slots and source tags.
    local function firstWindow(report)
      for i, line in ipairs(report) do if line:find("^window ") then return i end end
    end
    local row, full = assert(firstWindow(lines)), assert(firstWindow(scored))
    for _, part in ipairs(expected) do
      if scored[full]:find("^  score:") then full = full + 1 end
      T.truthy(lines[row] and lines[row]:find(part, 1, true) == 1, part)
      T.eq(lines[row], scored[full])
      row, full = row + 1, full + 1
    end
    return scored
  end

  T.it("a later dispatch can rule out the combined ages of consecutive channels", function()
    local function recording(ticks, finalAge, mode)
      local a, opening, r = replacementWindow()
      for i = 1, 29 do
        local own = { t = 599, itemID = JUNK, count = 1 }
        a.receipts[i] = own
        table.insert(a.ev, i + 1, chat(own))
      end
      local function start(at) return { t = at, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read()
        local event = ready(605, false, 0)
        event.channelAge, event.channelSpell = ticks / 8192, FISHING
        return event
      end
      local ev = { opening, closed(604.999, 0), start(605), read(), start(605), read(), chat(r), start(606),
        { e = "ZONE_CHANGED", t = 610.001 } }
      local c, d
      if mode == "next" or mode == "reclose" or mode == "rejoin" or mode == "chain" then
        ev[#ev] = nil
        local again = mode == "reclose"
        if again then ev[#ev + 1] = closed(610, 0) end
        local nextRead = ready(again and 615.003 or 610.001, false, 1, JUNK)
        nextRead.channelAge, nextRead.channelSpell = finalAge, FISHING
        c = window("1.3", nextRead.t, { ev = { nextRead, closed(again and 615.1 or 610.1, 0) } })
        if mode == "rejoin" or mode == "chain" then
          local join = ready(612.001, false, 0)
          join.channelAge, join.channelSpell = 1 / 2048, FISHING
          c.ev = { nextRead, closed(612.001, 0), start(612.001), join }
          if mode == "chain" then
            join.channelAge = 1 / 4096
            c.ev[5], c.ev[6] = start(613), closed(617.002, 0)
            c.closes, c.ended = 2, "next"
            local last = ready(622.005, false, 1, JUNK, "0BEEF1")
            last.channelAge, last.channelSpell = 9 + 29 / 4096, FISHING
            d = window("1.4", last.t, { ev = { last, closed(622.1, 0) } })
            d.cast = nil
          end
        end
        c.cast = nil
      elseif mode == "tail" then
        ev[#ev], ev[#ev - 1] = nil, start(610.002)
        local nextRead = ready(611, false, 1, JUNK)
        nextRead.channelAge, nextRead.channelSpell = finalAge, FISHING
        c = window("1.3", 611, { ev = { nextRead, closed(611.1, 0) } })
        c.cast = nil
      elseif mode == "repeat" then
        local first, second = ready(610, false, 0), ready(610.002, false, 0)
        first.channelAge, first.channelSpell = 4 + 8 / 4096, FISHING
        second.channelAge, second.channelSpell = finalAge, FISHING
        ev[#ev], ev[#ev + 1] = first, second
      elseif finalAge then
        local final = ready(610.001, false, 0)
        final.channelAge, final.channelSpell = finalAge, FISHING
        ev[#ev] = final
      end
      local b = window("1.2", opening.t, { ev = ev, receipts = { r } })
      if mode == "reclose" then b.closes = 2 end
      if c and mode ~= "tail" then b.ended = "next" end
      a.cast, b.cast = nil, nil
      return { schema = 1, capture = { windows = { a, b, c, d } } }
    end
    local function trial(...)
      return hasLine(Report.lines(recording(...)), "score:")
    end
    T.truthy(trial(4))
    T.falsy(trial(5))
    T.truthy(trial(4, 4 + 3 / 1024))
    T.falsy(trial(5, 4 + 3 / 1024))
    T.truthy(trial(3, 4 + 13 / 4096, "next"))
    T.truthy(trial(3, 4 + 11 / 4096, "repeat"))
    T.falsy(trial(4, 4 + 13 / 4096, "next"))
    T.falsy(trial(4, 4 + 11 / 4096, "repeat"))
    T.truthy(trial(4, 9 + 6 / 1024, "reclose"))
    T.falsy(trial(5, 9 + 6 / 1024, "reclose"))
    T.truthy(trial(4, 1 - 1 / 1024, "tail"))
    T.falsy(trial(5, 1 - 1 / 1024, "tail"))
    T.truthy(trial(2, 4 + 13 / 4096, "rejoin"))
    T.falsy(trial(3, 4 + 13 / 4096, "rejoin"))
    T.truthy(trial(2, 4 + 13 / 4096, "chain"))
    T.falsy(trial(3, 4 + 13 / 4096, "chain"))

    -- The chain needs one more pass through 48 events. With
    -- one fewer visit available we still have every original row.
    local limited = assert(loadfile("tools/capture-report.lua"))()
    local db = recording(2, 4 + 13 / 4096, "chain")
    local budget = 47
    function limited.timingBudget(events) T.eq(events, 48); return budget end
    checkTimingLimit(limited, db)
    budget = 48
    T.truthy(hasLine(limited.lines(db), "score:"))
    -- The other recording fails during the first pass. This is
    -- a proven conflict even when no further retries are available.
    budget = 0
    local conflict = limited.lines(recording(3, 4 + 13 / 4096, "chain"))
    T.truthy(hasLine(conflict, "damaged window list"))
    T.falsy(hasLine(conflict, "timing search limit reached"))
  end)

  T.it("a rejoin can leave too little time even before the first channel", function()
    local function trial(ticks)
      local function start(at) return { t = at, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local first, join = ready(101, false, 0), ready(102, false, 0)
      first.channelAge, first.channelSpell = 1 + 3 / 4096, FISHING
      join.channelAge, join.channelSpell = 0.25 + ticks / 4096, FISHING
      local a = window("1.1", 100, { ev = { ready(100, false, 0), start(100.001), first, closed(101.5, 0),
        start(101.75), join } })
      a.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a } } }), "score:")
    end
    T.truthy(trial(9))
    T.falsy(trial(11))
  end)

  T.it("an exact clock duration cannot serialize as a nearby age", function()
    local start = { t = 100.003, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local join = ready(102, false, 0)
    join.channelAge, join.channelSpell = 2, FISHING
    local w = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0), start, join } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    join.channelAge = 2.000000000000001
    T.falsy(hasLine(Report.lines(db), "score:"))
    start.t = 100.503
    join.channelAge = 1.5
    T.truthy(hasLine(Report.lines(db), "score:"))
    join.channelAge = 1.5000000000000004
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeat with time to spare still needs a possible serialized age", function()
    local start = { t = 100.002, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local join = ready(102, false, 0)
    join.channelAge, join.channelSpell = 2, FISHING
    local w = window("1.1", 100, { ev = { ready(100, false, 0), closed(100, 0), start, join } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    join.channelAge = 2.000000000000001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an age halfway between steps can round from the earlier candidate", function()
    local start = { t = 600, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local first, again = ready(600, false, 0), ready(700.07, false, 0)
    again.channelSpell = FISHING
    again.channelAge = tonumber(("%.16g"):format(700.07 - 600))
    local w = window("1.1", 600, { ev = { first, start, again, closed(700.071, 0) } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the serialized age must reach even a four-step clock grid", function()
    local start = { t = 10.002, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local join = ready(12, false, 0)
    join.channelAge, join.channelSpell = 2, FISHING
    local w = window("1.1", 10, { ev = { ready(10, false, 0), closed(10, 0), start, join } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    join.channelAge = 2.000000000000001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeat can move its own START across a clock boundary", function()
    local start = { t = 16.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local first, again = ready(15.5, false, 0), ready(17.002, false, 0)
    again.channelSpell, again.channelAge = FISHING, 1 + 2 ^ -48
    local w = window("1.1", 15.5, { ev = { first, closed(15.6, 0), start, again } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    again.channelAge = 1.000000000000002
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a paired START must leave time to reach the general log", function()
    local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
    local join = ready(9.008, false, 0)
    join.channelAge, join.channelSpell = 1 + 1 / 4096, FISHING
    local w = window("1.1", 7.007, { ev = { ready(7.007, false, 0), closed(8, 0), start(8.009), join } })
    w.cast = nil
    local ring = { w.ev[1], w.ev[2], start(8.010), join }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 8.011
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a serialized age keeps its clock step at a rejoin deadline", function()
    local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
    local first, join = ready(100.227, false, 0), ready(102.001, false, 0)
    first.channelAge, first.channelSpell = 0.2269999999552823, FISHING
    join.channelAge, join.channelSpell = 1.773000000044704, FISHING
    local w = window("1.1", 100, { ev = { ready(100.001, false, 0), start(100.001), first,
      closed(100.227, 0), start(100.227), join } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    first.channelAge = first.channelAge + 2 ^ -46
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  local function rejoinDuration(t, at, firstAge, joinAge, priorAge)
    local function start(when) return { t = when, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
    local opening, first, join = ready(t, false, 0), ready(at, false, 0), ready(t + 2, false, 0)
    first.channelAge, first.channelSpell = firstAge, FISHING
    join.channelAge, join.channelSpell = joinAge, FISHING
    local ev = { opening, start(t), first, closed(at, 0), start(at), join }
    if priorAge then
      opening.channelAge, opening.channelSpell = priorAge, FISHING
      table.remove(ev, 2)
    end
    local w = window("1.1", t, { ev = ev })
    w.cast = nil
    return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
  end

  T.it("uses the client's serialized duration at the two-second rejoin boundary", function()
    -- First age from capture-20261207-161832-1.lua:6609. The second
    -- is the remaining portion of two seconds on the same clock.
    local age, rest = 1.773000000044704, 0.2269999999552965
    T.truthy(rejoinDuration(630495.015, 630496.788, age, rest))
    T.falsy(rejoinDuration(630495.015, 630496.788, age, rest + 2 ^ -33))
  end)

  T.it("preserves the exact elapsed portion of a continuing channel", function()
    T.truthy(rejoinDuration(5, 6, 1.25, 1, 0.25))
    T.falsy(rejoinDuration(5, 6, 1.25, 1 + 2 ^ -50, 0.25))
  end)

  T.it("exact early clock differences do not buy an extra step", function()
    T.truthy(rejoinDuration(1.5, 3, 1.5, 0.5))
    T.falsy(rejoinDuration(1.5, 3, 1.5, 0.5 + 2 ^ -50))
  end)

  T.it("compares the rounded sum before discarding a fractional step", function()
    T.truthy(rejoinDuration(0.875, 1.625, 0.7499999999999997, 1.25))
    T.falsy(rejoinDuration(0.875, 1.625, 0.7499999999999997, 1.250000000000001))
  end)

  T.it("an odd age cannot use a halfway endpoint of the opening clock", function()
    T.truthy(rejoinDuration(5, 6, 5.25, 1, 4.25))
    T.falsy(rejoinDuration(5, 6, 5.250000000000001, 1, 4.25))
  end)

  T.it("both ages on an inherited channel share the same START spacing", function()
    T.truthy(rejoinDuration(5, 6, 4.5, 1, 3.5))
    T.falsy(rejoinDuration(5, 6, 4.500000000000001, 1, 3.5))
  end)

  T.it("a later short channel cannot rescue an age between clock steps", function()
    T.truthy(rejoinDuration(20, 21, 1 + 2 ^ -48, 1 - 2 ^ -48))
    T.falsy(rejoinDuration(20, 21, 1.000000000000002, 1 - 2 ^ -48))
  end)

  T.it("the inherited repeat forces the opening past a power of two", function()
    T.truthy(rejoinDuration(16, 17.002, 7.000244140625, 0.99853515625, 6))
    T.falsy(rejoinDuration(16, 17.002, 7.000244140625 + 2 ^ -49, 0.99853515625, 6))
  end)

  T.it("the middle inherited age fixes the alignment of both endpoints", function()
    local function trial(rest)
      local function read(t, age)
        local e = ready(t, false, 0)
        e.channelAge, e.channelSpell = age, FISHING
        return e
      end
      local w = window("1.1", 8.75, { ev = { read(8.75, 1.250000000000004), read(9, 1.5),
        read(9.25, 1.750000000000012), closed(9.25, 0),
        { t = 9.25, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, read(10.75, rest) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(1.5 - 5 * 2 ^ -49))
    T.falsy(trial(1.5 - 4 * 2 ^ -49))
  end)

  T.it("an opening age must fit a real channel clock even without a repeat", function()
    local function trial(age, replaced)
      local opening = ready(20, false, 0)
      opening.channelAge, opening.channelSpell = age, FISHING
      local events = { opening, closed(20, 0) }
      if replaced then
        local last = ready(21, false, 0)
        last.channelAge, last.channelSpell = 1, FISHING
        events[3] = { t = 20, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
        events[4] = last
      end
      local w = window("1.1", 20, { ev = events })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    for _, replaced in ipairs({ false, true }) do
      T.truthy(trial(1, replaced))
      T.falsy(trial(1.000000000000002, replaced))
    end
  end)

  T.it("the inherited age itself must be attainable on the START grid", function()
    T.truthy(rejoinDuration(20, 21, 2, 1, 1))
    T.falsy(rejoinDuration(20, 21, 2, 1, 1.000000000000002))
  end)

  T.it("inherited ages must admit a difference on the opening grid", function()
    T.truthy(rejoinDuration(17, 18, 7 + 2 ^ -48, 1 - 2 ^ -48, 6))
    T.falsy(rejoinDuration(17, 18, 7 + 2 ^ -49, 1 - 2 ^ -48, 6))
  end)

  T.it("carries half a clock step through a later START", function()
    T.truthy(rejoinDuration(0.375, 1.125, 0.75, 1.25))
    T.falsy(rejoinDuration(0.375, 1.125, 0.7500000000000008, 1.25))
  end)

  T.it("carries the rounding remainder across three recorded STARTs", function()
    local function trial(extra)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function timed(t, age)
        local e = ready(t, false, 0)
        e.channelAge, e.channelSpell = age, FISHING
        return e
      end
      local w = window("1.1", 0.625, { ev = { ready(0.625, false, 0), start(0.625),
        timed(1.25, 0.625 + extra), start(1.25), timed(1.875, 0.625), closed(1.875, 0),
        start(1.875), timed(2.625, 0.75 + 2 ^ -52) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0))
    T.falsy(trial(2 ^ -53))
  end)

  T.it("an intermediate odd age rules out a half-step on the inherited clock", function()
    local function trial(extra)
      local function timed(t, age)
        local e = ready(t, false, 0)
        e.channelAge, e.channelSpell = age, FISHING
        return e
      end
      local w = window("1.1", 5, { ev = { timed(5, 4.25), timed(5.5, 4.75 + extra), timed(6, 5.25),
        closed(6, 0), { t = 6, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING },
        timed(7, 1 + 2 ^ -50) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0))
    T.falsy(trial(2 ^ -50))
  end)

  T.it("a successor can move the whole channel above a power of two", function()
    local function trial(age)
      local first, later = ready(17, false, 0), ready(18.501, false, 0)
      first.channelAge, first.channelSpell = age, FISHING
      later.channelAge, later.channelSpell = 2.500244140625, FISHING
      local start = { t = 16, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local w = window("1.1", 16, { ended = "next", ev = { ready(16, false, 0), start, first, closed(17, 0) } })
      local b = window("1.2", 18.501, { ev = { later, closed(19, 0) } })
      w.cast, b.cast = nil, nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w, b } } }), "score:")
    end
    T.truthy(trial(1 + 2 ^ -48))
    T.falsy(trial(1.000000000000002))
  end)

  T.it("a later age can force the whole channel onto a coarser clock", function()
    local function trial(age, at, last)
      local first, join = ready(17, false, 0), ready(at, false, 0)
      first.channelAge, first.channelSpell = age, FISHING
      join.channelAge, join.channelSpell = last, FISHING
      local start = { t = 16, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local w = window("1.1", 16, { ev = { ready(16, false, 0), start, first, closed(17, 0), join } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    local age, later = 1.000000000000002, 1.500244140625
    T.truthy(trial(1 + 2 ^ -48, 17.502, later))
    T.falsy(trial(age, 17.502, later))
    -- At the earlier tick START can be just below 16. Both
    -- reads are above 16 and must still share its alignment.
    T.truthy(trial(age, 17.501, 1.500244140625002))
    T.falsy(trial(age, 17.501, later))
  end)

  T.it("the opening cannot move past the first START to make a late rejoin fit", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local first, join = ready(100.5, false, 0), ready(102, false, 0)
      first.channelAge, first.channelSpell = 0.500244140625, FISHING
      join.channelAge, join.channelSpell = age, FISHING
      local w = window("1.1", 100, { ev = { ready(100, false, 0), start(100), first, closed(101.001, 0),
        start(101.001), join } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(1 - 3 / 8192))
    T.falsy(trial(1 - 1 / 8192))
  end)

  T.it("time before an intermediate START still counts against the opening", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelAge, event.channelSpell = elapsed, FISHING
        return event
      end
      local w = window("1.1", 100, { ev = { ready(100, false, 0), start(100), read(100.25, 0.25),
        start(100.25), read(100.5, 0.250244140625), closed(101.001, 0), start(101.001), read(102, age) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(1 - 3 / 8192))
    T.falsy(trial(1 - 1 / 8192))
  end)

  T.it("the first possible read can force the whole channel onto a coarser grid", function()
    local function trial(age)
      local first, join = ready(16.001, false, 0), ready(16.5, false, 0)
      first.channelAge, first.channelSpell = age, FISHING
      join.channelAge, join.channelSpell = 1, FISHING
      local start = { t = 15.5, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local w = window("1.1", 15.5, { ev = { ready(15.5, false, 0), start, first, closed(16.001, 0), join } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0.5009765625 + 2 ^ -48))
    T.falsy(trial(0.5009765625 + 2 ^ -49))
  end)

  T.it("a later read on the same channel can date the earlier rejoin", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelAge, event.channelSpell = elapsed, FISHING
        return event
      end
      local w = window("1.1", 100, { ev = { ready(100, false, 0), start(100), read(100.5, 0.500244140625),
        closed(101, 0), start(101), read(102, 1), read(102.502, age) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(1.5 + 3 / 8192))
    T.falsy(trial(1.5 + 1 / 8192))
  end)

  local function sharedStart(t, firstAt, age, nextAt, later)
    local start = { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local first, again = ready(firstAt, false, 0), ready(nextAt, false, 0)
    first.channelSpell, first.channelAge = FISHING, age
    again.channelSpell, again.channelAge = FISHING, later
    local w = window("1.1", t, { ev = { ready(t, false, 0), start, first, again, closed(nextAt, 0) } })
    w.cast = nil
    return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
  end

  T.it("the START spacing can keep a subtraction exact beyond twice its time", function()
    T.truthy(sharedStart(7.5, 8.25, 0.75, 15.25, 7.75))
    T.falsy(sharedStart(7.5, 8.25, 0.75, 15.25, 7.75 + 2 ^ -50))
  end)

  T.it("identical observations share one channel alignment retry", function()
    local function read(t, age)
      local r = ready(t, false, 0)
      r.channelSpell, r.channelAge = FISHING, age
      return r
    end
    local ev = { ready(7.563, false, 0), { t = 7.563, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } }
    for _ = 1, 128 do ev[#ev + 1] = read(7.563, 0) end
    ev[#ev + 1] = read(8.313, 0.75 + 2 ^ -50)
    ev[#ev + 1] = closed(8.313, 0)
    local w = window("1.1", 7.563, { ev = ev })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    local limited = assert(loadfile("tools/capture-report.lua"))()
    limited.START_LIMIT = 2
    local lines = limited.lines(db)
    T.truthy(hasLine(lines, "score:"))
    local count = 0
    for _, line in ipairs(lines) do
      if line:find("LOOT_READY", 1, true) then count = count + 1 end
    end
    T.eq(count, 130)
    -- A later opening forces another pass on the second login.
    -- The first login has already used its START retries.
    local first, join = ready(100, false, 1, JUNK, "4E2A3B"), ready(102, false, 0)
    join.channelAge, join.channelSpell = 1 / 4096, FISHING
    local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
    local other = window("2.1", 100, { ev = { first, closed(102, 0), start(102), join, start(103),
      closed(107.001, 0) }, closes = 2, ended = "next" })
    local last = ready(112.004, false, 1, JUNK, "0BEEF1")
    last.channelAge, last.channelSpell = 9 + 25 / 4096, FISHING
    local nextWindow = window("2.2", last.t, { ev = { last, closed(112.104, 0) } })
    other.cast, nextWindow.cast = nil, nil
    db.capture.windows[2], db.capture.windows[3] = other, nextWindow
    T.truthy(hasLine(limited.lines(db), "score:"))
    limited.START_LIMIT = 1
    T.truthy(hasLine(limited.lines(db), "timing search limit reached"))
  end)

  T.it("incompatible tiny ages can be disproved before exhausting retries", function()
    local function read(t, age)
      local r = ready(t, false, 0)
      r.channelSpell, r.channelAge = FISHING, age
      return r
    end
    local start = { t = 0, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local w = window("1.1", 0, { ev = { ready(0, false, 0), start, read(0, 2 ^ -60),
      read(0, 2 ^ -60 + 2 ^ -112), { t = 0.001, e = "ZONE_CHANGED" },
      read(0.001, 0.000499999999999999), closed(0.001, 0) } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    local hook, mask, interval = debug.gethook()
    local count = 0
    debug.sethook(function()
      count = count + 1
      if count > 10000 then error("unbounded START search") end
    end, "", 1000)
    local ok, lines = pcall(Report.lines, db)
    debug.sethook(hook, mask, interval)
    T.truthy(ok, lines)
    T.truthy(hasLine(lines, "damaged window list"))
    T.falsy(hasLine(lines, "timing search limit reached"))
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, "ZONE_CHANGED"))
  end)

  T.it("one START retry can suffice when a valid read falls between ticks", function()
    local start = { t = 7.5, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local first, again = ready(8.25, false, 0), ready(16.25, false, 0)
    first.channelSpell, first.channelAge = FISHING, 0.75
    again.channelSpell, again.channelAge = FISHING, 8.75
    local w = window("1.1", 7.5, { ev = { ready(7.5, false, 0), start, first,
      { t = 10, e = "ZONE_CHANGED" }, again, closed(16.25, 0) } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    local limited = assert(loadfile("tools/capture-report.lua"))()
    limited.START_LIMIT = 0
    local lines = limited.lines(db)
    T.truthy(hasLine(lines, "timing search limit reached, scoring and open questions skipped"))
    T.falsy(hasLine(lines, "score:"))
    T.falsy(hasLine(lines, "open questions:"))
    T.falsy(hasLine(lines, "damaged window list"))
    T.truthy(hasLine(lines, "window 1.1 at"))
    T.truthy(hasLine(lines, "ZONE_CHANGED"))
    limited.START_LIMIT = 1
    T.truthy(hasLine(limited.lines(db), "score:"))
  end)

  T.it("different saved ages cannot come from one raw subtraction", function()
    local function read(t, age)
      local event = ready(t, false, 0)
      event.channelSpell, event.channelAge = FISHING, age
      return event
    end
    local start = { t = 7.5, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local last = read(8.751, 1.249999999999980)
    local w = window("1.1", 7.5, { ev = { ready(7.5, false, 0), start, read(8.25, 0.75),
      read(8.75, 1.249999999999980), last, closed(8.751, 0) } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    last.channelAge = 1.249999999999982
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- Both saved spellings can match 1.25 - 88 * 2^-52. One
    -- writer cannot spell the very same subtraction both ways.
    last.channelAge = 1.249999999999981
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("one START step can separate distinct saved ages at the last read", function()
    T.truthy(sharedStart(2.5, 6.521, 4.021999999999998, 6.521, 4.021999999999999))
  end)

  T.it("three real readings at the end of the open millisecond", function()
    local origin = 2.4994999999999994
    local function read(t)
      local r = ready(6.521, false, 0)
      r.channelSpell, r.channelAge = FISHING, t - origin
      return r
    end
    local start = { t = 2.499, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local w = window("1.1", 2.499, { ev = { ready(2.499, false, 0), start,
      read(6.5214999999999961), read(6.521499999999997), read(6.5214999999999979), closed(6.521, 0) } })
    w.cast = nil
    T.truthy(hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:"))
  end)

  T.it("a zone event can pin the first of two unrounded reads", function()
    local start = { t = 0.75, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local first, last = ready(1.75, false, 0), ready(1.75, false, 0)
    first.channelSpell, first.channelAge = FISHING, 1
    last.channelSpell, last.channelAge = FISHING, 1 + 2 ^ -51
    local w = window("1.1", 0.749, { ev = { ready(0.749, false, 0), start,
      { e = "ZONE_CHANGED", t = 1.75 }, first, last, closed(1.75, 0) } })
    w.cast = nil
    T.truthy(hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:"))
  end)

  T.it("a later zone change can pin two reads to the same instant after a close", function()
    local start = { t = 2.813, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local first, last = ready(4.062, false, 0), ready(4.062, false, 0)
    first.channelSpell, first.channelAge = FISHING, 1.249999999999980
    last.channelSpell, last.channelAge = FISHING, first.channelAge
    local w = window("1.1", 2.813, { ev = { ready(2.813, false, 0), start, closed(4.062, 0), first, last,
      { e = "ZONE_CHANGED", t = 9.063 }, { e = "ZONE_CHANGED", t = 9.063 } } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    last.channelAge = 1.249999999999981
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[7].t = 9.062
    w.ev[6].t = 9.062
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START pinned by the opening and first read must reach the next read", function()
    T.truthy(sharedStart(7.563, 7.812, 0.25 - 2 ^ -50, 8.313, 0.75))
    T.falsy(sharedStart(7.563, 7.812, 0.25 - 2 ^ -50, 8.313, 0.75 + 2 ^ -50))
  end)

  T.it("an earlier read can force exact later ages on a coarser grid", function()
    local function trial(age, later, middle)
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelSpell, event.channelAge = FISHING, elapsed
        return event
      end
      local start = { t = 7.5, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local w = window("1.1", 7.5, { ev = { ready(7.5, false, 0), start, read(8.25, age),
        read(16.25, middle or 8.75), read(16.75, later), closed(16.75, 0) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0.75, 9.25))
    -- Halfway between the two later clock steps, both rounded
    -- differences can still land on even low bits.
    T.truthy(trial(0.75 + 2 ^ -50, 9.25))
    T.falsy(trial(0.75, 9.25 + 2 ^ -49))
    T.falsy(trial(0.75 + 2 ^ -50, 9.25 + 2 ^ -49))
    -- Both later differences are individually possible and agree
    -- on the same offset. Only the first read distinguishes them.
    T.truthy(trial(0.75, 9.25 + 2 ^ -49, 8.75 + 2 ^ -49))
    T.falsy(trial(0.75 + 2 ^ -50, 9.25 + 2 ^ -49, 8.75 + 2 ^ -49))
  end)

  T.it("two rounded ages still need a common START", function()
    T.truthy(sharedStart(7.5, 16.25, 8.75, 16.75, 9.25))
    T.falsy(sharedStart(7.5, 16.25, 8.75, 16.75, 9.25 + 2 ^ -49))
  end)

  T.it("rounding a second subtraction cannot move a pinned START", function()
    T.truthy(sharedStart(7.501, 8.5, 1 - 2 ^ -49, 16.251, 8.75 + 2 ^ -49))
    T.falsy(sharedStart(7.501, 8.5, 1 - 2 ^ -49, 16.251, 8.75))
  end)

  T.it("a late alignment can move the first read across a clock boundary", function()
    local function trial(age)
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelSpell, event.channelAge = FISHING, elapsed
        return event
      end
      local start = { t = 7.563, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local w = window("1.1", 7.563, { ev = { ready(7.563, false, 0), start, read(8, 0.4375 - 2 ^ -50),
        read(8.313, 0.75), read(16.313, age), closed(16.313, 0) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(8.75))
    T.falsy(trial(8.75 + 2 ^ -49))
  end)

  T.it("a replacement channel still owes the preceding read's rounded duration", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelSpell, event.channelAge = FISHING, elapsed
        return event
      end
      local w = window("1.1", 0.313, { ev = { ready(0.313, false, 0), start(0.313), read(0.438, age),
        start(0.438), read(0.688, 0.2500000000000005), read(2.313, 1.875), closed(2.313, 0),
        start(2.313), read(2.313, 0) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0.125))
    T.falsy(trial(0.1250000000000008))
  end)

  -- Probe saves a millisecond clock but the age is the difference
  -- between two unrounded readings. The replacement must still have
  -- time for its last read after the preceding channel finishes.
  local function channelRejoinScore(t0, build)
    local ev = { ready(t0, false, 0) }
    local function start(t)
      ev[#ev + 1] = { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    end
    local function read(t, age)
      local event = ready(t, false, 0)
      event.channelSpell, event.channelAge = FISHING, age
      ev[#ev + 1] = event
    end
    local function replace(t)
      ev[#ev + 1] = closed(t, 0)
      start(t)
    end
    start(t0)
    build(start, read, replace)
    local w = window("1.1", t0, { ev = ev })
    w.cast = nil
    return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
  end

  T.it("an odd age can fix the offset for the next subtraction", function()
    local function trial(age)
      return channelRejoinScore(0.438, function(_, read, replace)
        read(1.063, 0.6250000000000001)
        read(1.938, 1.500000000000001)
        replace(1.938)
        read(2.438, age)
      end)
    end
    T.truthy(trial(0.5 - 3 * 2 ^ -52))
    T.falsy(trial(0.4999999999999996))
  end)

  for _, case in ipairs({
    { name = "a power of two can require an extra half step after an odd age",
      t = 0.75, first = 1.25, age = 0.5000000000000001, last = 1.75, join = 2.75 },
    { name = "a finer START grid can still force a duration above one second",
      t = 0.156, first = 1.063, age = 0.9062500000000001, last = 1.156, join = 2.156 },
  }) do
    T.it(case.name, function()
      local function trial(age)
        return channelRejoinScore(case.t, function(_, read, replace)
          read(case.first, case.age)
          read(case.last, 1)
          replace(case.last)
          read(case.join, age)
        end)
      end
      T.truthy(trial(1))
      T.falsy(trial(1 + 2 ^ -52))
    end)
  end

  for _, zero in ipairs({ false, true }) do
    T.it("a rounded even age constrains the next grid, initial zero read " .. tostring(zero), function()
      local function trial(ticks)
        return channelRejoinScore(0.313, function(start, read, replace)
          read(0.438, 0.125 + ticks * 2 ^ -54)
          start(0.438)
          if zero then read(0.438, 0) end
          read(1.063, 0.625)
          read(1.938, 1.500000000000003)
          replace(1.938)
          read(2.313, 0.375 - 12 * 2 ^ -52)
        end)
      end
      T.truthy(trial(4))
      T.falsy(trial(6))
    end)
  end

  T.it("reopening between identical reads keeps the evidence without spending every retry", function()
    local function read(t, age)
      local r = ready(t, false, 0)
      r.channelSpell, r.channelAge = FISHING, age
      return r
    end
    local ws = {}
    for i = 1, 32 do
      local ev = { ready(7.563, false, 0), { t = 7.563, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } }
      for _ = 1, 64 do
        ev[#ev + 1] = read(7.563, 0)
        ev[#ev + 1] = closed(7.563, 0)
        ev[#ev + 1] = read(7.563, 0)
      end
      ev[#ev + 1] = read(8.313, 0.75 + 2 ^ -50)
      ev[#ev + 1] = closed(8.313, 0)
      ws[i] = window(i .. ".1", 7.563, { ev = ev, closes = 65 })
      ws[i].cast = nil
    end
    local lines = Report.lines({ schema = 1, capture = { windows = ws } })
    local count = 0
    for _, line in ipairs(lines) do
      if line:find("LOOT_READY", 1, true) then count = count + 1 end
    end
    T.eq(count, 32 * 130)
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("a subnormal channel clock cannot abort the report", function()
    local function start() return { t = 0, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
    local function read(age)
      local r = ready(0, false, 0)
      r.channelSpell, r.channelAge = FISHING, age
      return r
    end
    local w = window("1.1", 0, { ev = { ready(0, false, 0), start(), read(2 ^ -1030),
      start(), read(0), read(2 ^ -1022 + 23 * 2 ^ -1074), closed(0, 0) } })
    w.cast = nil
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "window 1.1 at"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("a rounded first age can constrain the duration before switching channels", function()
    local function trial(ticks)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, age)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, age
        return r
      end
      local d = 2 ^ -52
      local w = window("1.1", 0.375, { ev = { ready(0.375, false, 0), start(0.375), read(1.125, 0.75 + d / 2),
        read(1.5, 1.125000000000002), closed(1.5, 0), start(1.5), read(2.375, 0.875 - ticks * d) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(8))
    T.falsy(trial(6))
  end)

  for _, saved in ipairs({ false, true }) do
    T.it("keeps the extra opening tick after subtracting a longer duration, saved " .. tostring(saved), function()
      local function ms(t) return math.floor(t * 1000 + 0.5) / 1000 end
      local function read(t, start)
        local e = ready(ms(t), false, 0)
        local age = t - start
        e.channelSpell, e.channelAge = FISHING, saved and tonumber(("%.16g"):format(age)) or age
        return e
      end
      local start = 0.1875 + 3 * 2 ^ -55
      local opening = 0.4375 + 2 ^ -54
      local last = 1.9375 - 2 ^ -51
      local w = window("1.1", ms(opening), { ev = { read(opening, start), read((opening + last) / 2, start),
        read(last, start), closed(ms(last), 0), { t = ms(last), e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING },
        read(opening + 2, last) } })
      w.cast = nil
      T.truthy(hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:"))
    end)
  end

  T.it("an identical inherited read across a close needs no new START search", function()
    local function read()
      local r = ready(5, false, 0)
      r.channelSpell, r.channelAge = FISHING, 4.25
      return r
    end
    local w = window("1.1", 5, { ev = { read(), closed(5, 0), read() } })
    w.cast = nil
    local limited = assert(loadfile("tools/capture-report.lua"))()
    limited.START_LIMIT = 0
    local lines = limited.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score:"), showLines(lines))
    T.falsy(hasLine(lines, "timing search limit reached"))
  end)

  T.it("a first channel can pin the opening before a later rejoin", function()
    local function trial(age, inherited)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, elapsed
        return r
      end
      local w = window("1.1", 3.563, { ev = { ready(3.563, false, 0), start(3.563), read(4, 0.4375 - 2 ^ -51),
        read(4.313, 0.75), closed(4.563, 0), start(4.563), read(5.563, 1), read(8.063, age) } })
      if inherited then
        w.ev[1] = read(3.563, 0)
        table.remove(w.ev, 2)
      end
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(3.5))
    T.falsy(trial(3.5 + 2 ^ -50))
    T.truthy(trial(3.5, true))
    T.falsy(trial(3.5 + 2 ^ -50, true))
  end)

  T.it("an inherited rejoin must meet the deadline on the shared START", function()
    local function trial(age)
      local function read(t, elapsed)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, elapsed
        return r
      end
      local w = window("1.1", 7.5, { ev = { read(7.5, 0.5000000000000036), read(8.5, 1.500000000000001),
        closed(8.5, 0), read(9.5, age) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(2.500000000000003))
    T.falsy(trial(2.500000000000004))
  end)

  T.it("a later alignment can move the rejoin beyond every feasible opening", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, elapsed
        return r
      end
      local w = window("1.1", 1.5, { ev = { ready(1.5, false, 0), start(1.5), read(2, 0.5000117187500006),
        read(3.125, 1.624511718750001), closed(3.125, 0), start(3.125), read(3.5, 0.3754882812499996),
        read(4.062, age) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0.9375 - 2 ^ -51))
    T.falsy(trial(0.9375))
  end)

  T.it("a repeat can move the inherited opening onto a coarser clock", function()
    local function trial(ticks)
      local first, second = ready(2, false, 0), ready(2.063, false, 0)
      first.channelSpell, first.channelAge = FISHING, 0.5
      second.channelSpell, second.channelAge = FISHING, 0.5625 - ticks * 2 ^ -52
      local w = window("1.1", 2, { ev = { first, { e = "ZONE_CHANGED", t = 2.063 }, second, closed(2.063, 0) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    -- The second read is at least 2.0625. A shorter duration
    -- forces the opening past two, where both times use even ticks.
    T.truthy(trial(-1))
    T.falsy(trial(1))
    T.truthy(trial(2))
  end)

  for _, reopened in ipairs({ false, true }) do
    T.it("a later deadline cannot fix incompatible STARTs, early rejoin " .. tostring(reopened), function()
      local function trial(ticks, later, inherited)
        local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
        local function read(t, age)
          local r = ready(t, false, 0)
          r.channelSpell, r.channelAge = FISHING, age
          return r
        end
        -- The first pair pins START from opposite ends of the
        -- millisecond. The next distinct ages then need two ticks.
        local ev = { ready(0.188, false, 0), start(0.313), { e = "ZONE_CHANGED", t = 1.063 },
          read(1.063, 0.75 - 177 * 2 ^ -53), read(1.312, 1 - 179 * 2 ^ -53),
          { e = "ZONE_CHANGED", t = 1.563 }, read(1.563, 1.249999999999980), read(1.563, 1.249999999999981),
          start(1.563), read(2.062, 0.5 - ticks * 2 ^ -52), closed(2.062, 0) }
        if reopened then table.insert(ev, 5, closed(1.063, 0)) end
        if inherited then
          -- The opening records the same channel, already active.
          ev[1] = read(0.938, 0.625 - 177 * 2 ^ -53)
          table.remove(ev, 2)
        end
        local closes = reopened and 2 or 1
        if later == "same channel" then
          -- The first read can land just below two. At or above
          -- two, both ages must use the same parity of START.
          ev[#ev - 1] = read(2, 0.4375 - ticks * 2 ^ -52)
          ev[#ev] = read(2.031, 0.46875 - 2 ^ -52)
          ev[#ev + 1] = closed(2.031, 0)
          ev[#ev + 1] = read(2.188, 0.625 - 2 ^ -52)
          ev[#ev + 1] = closed(2.188, 0)
          closes = closes + 1
        elseif later then
          ev[#ev + 1] = start(2.188)
          ev[#ev + 1] = read(2.188, 0)
          ev[#ev + 1] = closed(2.188, 0)
          closes = closes + 1
        end
        local w = window("1.1", ev[1].t, { ev = ev, closes = closes })
        w.cast = nil
        return Report.lines({ schema = 1, capture = { windows = { w } } })
      end
      T.truthy(hasLine(trial(4, false, true), "score:"))
      T.falsy(hasLine(trial(3, false, true), "score:"))
      T.falsy(hasLine(trial(2, "same channel", true), "score:"))
      for _, later in ipairs({ false, "new channel", "same channel" }) do
        T.truthy(hasLine(trial(4, later), "score:"))
        local lines = trial(later == "same channel" and 2 or 3, later)
        T.falsy(hasLine(lines, "timing search limit reached"))
        T.truthy(hasLine(lines, "damaged window list"))
        T.falsy(hasLine(lines, "score:"))
      end
    end)
  end

  T.it("no deadline search is needed when no later read rejoins", function()
    local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
    local function read(t, age)
      local r = ready(t, false, 0)
      r.channelSpell, r.channelAge = FISHING, age
      return r
    end
    local ev = { ready(7.563, false, 0), start(7.563) }
    for i = 1, 128 do ev[#ev + 1] = read(7.563, i / 2 ^ 20) end
    ev[#ev + 1] = read(8, 0.4375 - 2 ^ -50)
    ev[#ev + 1] = read(8.313, 0.75)
    ev[#ev + 1] = start(8.313)
    ev[#ev + 1] = closed(8.313, 0)
    local w = window("1.1", 7.563, { ev = ev })
    w.cast = nil
    local limited = assert(loadfile("tools/capture-report.lua"))()
    limited.START_LIMIT = 0
    local lines = limited.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score:"), showLines(lines))
    T.falsy(hasLine(lines, "timing search limit reached"))
  end)

  for _, kind in ipairs({ "final", "rejoin", "following START", "later opening" }) do
    T.it("distinct ages that already fit do not replay earlier reads for " .. kind, function()
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, age)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, age
        return r
      end
      local ws = {}
      local report = assert(loadfile("tools/capture-report.lua"))()
      local later = kind == "later opening"
      local closedAgain = kind == "rejoin" or later
      local sessions = (kind == "final" or later) and 32 or 1
      local opening, first, second, last = 1, 1, 1.5, 2.75
      -- Moving the opening one tick is enough. All the channel
      -- starts and reads still fit without another search.
      if later then opening, first, second, last = 3.563, 3.688, 4.313, 5.563 end
      report.START_LIMIT = 128 * sessions
      for i = 1, sessions do
        local ev = { ready(opening, false, 0), start(first) }
        for j = 1, 128 do ev[#ev + 1] = read(first, j / 2 ^ 20) end
        ev[#ev + 1] = start(second)
        ev[#ev + 1] = { t = last, e = "ZONE_CHANGED" }
        ev[#ev + 1] = read(last, 1.249999999999980)
        if closedAgain then ev[#ev + 1] = closed(last, 0) end
        ev[#ev + 1] = read(last, 1.249999999999981)
        if kind == "following START" then ev[#ev + 1] = start(last) end
        ev[#ev + 1] = closed(last, 0)
        ws[i] = window(i .. ".1", opening, { ev = ev, closes = closedAgain and 2 or 1 })
        ws[i].cast = nil
      end
      local lines = report.lines({ schema = 1, capture = { windows = ws } })
      T.falsy(hasLine(lines, "timing search limit reached"))
      T.truthy(hasLine(lines, "score:"))
    end)
  end

  T.it("the rejoin needs a real pair of distinct reads on the same alignment", function()
    local function trial(age, first, tail)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, elapsed
        return r
      end
      local w = window("1.1", 3.563, { ev = { ready(3.563, false, 0), start(3.563), read(4, first or 0.4375 - 2 ^ -51),
        read(4.188, 0.625), start(4.313), { e = "ZONE_CHANGED", t = 5.563 },
        read(5.563, 1.249999999999980), closed(5.563, 0), read(5.563, age) } })
      if tail then
        w.ev[#w.ev + 1] = start(5.563)
        w.ev[#w.ev + 1] = read(6.062, tail)
      end
      w.cast = nil
      local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
      return hasLine(lines, "score:"), lines
    end
    T.truthy(trial(1.249999999999980))
    T.falsy(trial(1.249999999999981))
    T.truthy(trial(1.249999999999981, 0.4375))
    -- The later channel starts after both distinct reads. It
    -- can start one tick after the deadline only in the first case.
    T.truthy(trial(1.249999999999981, 0.4375, 0.5 - 2 ^ -49))
    local score, lines = trial(1.249999999999981, 0.4375, 0.5 - 2 ^ -50)
    T.falsy(score)
    T.falsy(hasLine(lines, "timing search limit reached"))
    T.truthy(hasLine(lines, "damaged window list"))
  end)

  T.it("a rounded middle read can rule out the shortest duration on an earlier grid", function()
    local function trial(firstAge)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, age)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, age
        return r
      end
      local w = window("1.1", 0.313, { ev = { ready(0.313, false, 0), start(0.313),
        read(0.375, firstAge), start(0.375), read(0.438, 0.0625), read(0.938, 0.5625000000000001),
        read(1.25, 0.875), closed(1.25, 0), start(1.25), read(2.313, 1.0625) } })
      w.cast = nil
      return Report.lines({ schema = 1, capture = { windows = { w } } })
    end
    T.truthy(hasLine(trial(0.0625), "score:"))
    local lines = trial(0.06250000000000072)
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, "damaged window list"))
    T.falsy(hasLine(lines, "timing search limit reached"))
  end)

  T.it("a middle read can exclude a half step even when START has a finer grid", function()
    local function trial(firstAge)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, age)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, age
        return r
      end
      local w = window("1.1", 0.125, { ev = { ready(0.125, false, 0), start(0.125),
        read(0.188, firstAge), start(0.188), read(0.313, 0.125), read(0.75, 0.5625000000000001),
        read(1.063, 0.875), closed(1.063, 0), start(1.063), read(2.125, 1.0625) } })
      w.cast = nil
      return Report.lines({ schema = 1, capture = { windows = { w } } })
    end
    T.truthy(hasLine(trial(0.0625), "score:"))
    local lines = trial(0.06250000000000072)
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, "damaged window list"))
    T.falsy(hasLine(lines, "timing search limit reached"))
  end)

  T.it("a feasible duration at time zero needs no retry when there is time to spare", function()
    local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
    local function read(t, age)
      local r = ready(t, false, 0)
      r.channelSpell, r.channelAge = FISHING, age
      return r
    end
    local w = window("1.1", 0, { ev = { ready(0, false, 0), start(0), read(0.625, 0.625), read(0.75, 0.75),
      read(0.875, 0.875), closed(0.875, 0), start(0.875), read(1, 0.125) } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    local limited = assert(loadfile("tools/capture-report.lua"))()
    limited.START_LIMIT = 0
    T.truthy(hasLine(limited.lines(db), "score:"))
    -- An odd first read cannot use the exact midpoint. The best
    -- feasible START is one step below that midpoint.
    w.ev[3].channelAge = 0.625 + 2 ^ -53
    T.truthy(hasLine(Report.lines(db), "score:"))
    T.truthy(hasLine(limited.lines(db), "score:"))
  end)

  for _, kind in ipairs({ "long", "mixed", "tiny", "near-zero" }) do
    T.it("keeps valid time-zero durations within budget for " .. kind .. " readings", function()
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, age)
        local r = ready(t, false, 0)
        r.channelSpell, r.channelAge = FISHING, age
        return r
      end
      local ev = { ready(0, false, 0), start(0) }
      if kind == "tiny" or kind == "near-zero" then
        ev[#ev + 1] = read(0, kind == "tiny" and 2 ^ -120 or 2 ^ -1000)
        ev[#ev + 1] = read(0.625, 0.625)
      else
        if kind == "mixed" then ev[#ev + 1] = read(0.25, 0.25) end
        ev[#ev + 1] = read(0.625, 0.625 + 2 ^ -53)
        for i = 1, 63 do
          local age = 0.625 + i / 512
          ev[#ev + 1] = read(math.floor(age * 1000 + 0.5) / 1000, age)
        end
      end
      ev[#ev + 1] = read(0.75, 0.75)
      ev[#ev + 1] = read(0.875, 0.875)
      ev[#ev + 1] = closed(0.875, 0)
      ev[#ev + 1] = start(0.875)
      ev[#ev + 1] = read(1, 0.125)
      local w = window("1.1", 0, { ev = ev })
      w.cast = nil
      T.truthy(hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:"))
    end)
  end

  T.it("a rounded rejoin must leave time on its only possible START alignment", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelSpell, event.channelAge = FISHING, elapsed
        return event
      end
      local w = window("1.1", 0.313, { ev = { ready(0.313, false, 0), start(0.313), read(0.438, age),
        start(0.438), read(0.688, 0.2500000000000005), closed(0.688, 0), read(2.313, 1.875) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0.125))
    T.falsy(trial(0.1250000000000008))
  end)

  T.it("the final START bound can put both later reads above 16 seconds", function()
    local function trial(age)
      local first, join = ready(16, false, 0), ready(16.501, false, 0)
      first.channelAge, first.channelSpell = age, FISHING
      join.channelAge, join.channelSpell = 1.000244140625, FISHING
      local start = { t = 15.5, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
      local w = window("1.1", 15.5, { ev = { ready(15.5, false, 0), start, first, closed(16.501, 0), join } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0.5 + 2 ^ -48))
    T.falsy(trial(0.5 + 2 ^ -49))
  end)

  T.it("a serialized middle age must use the same START as the earlier read", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelAge, event.channelSpell = elapsed, FISHING
        return event
      end
      local w = window("1.1", 8, { ev = { ready(8, false, 0), start(8), read(8.5, 0.5 + 2 ^ -50),
        read(9.5, 1.500000000000004), closed(9.5, 0), start(9.5), read(10, age) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(0.5 - 3 * 2 ^ -49))
    T.falsy(trial(0.5 - 2 ^ -48))
  end)

  T.it("the final read cannot depend on an alignment the rejoin ruled out", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelAge, event.channelSpell = elapsed, FISHING
        return event
      end
      local w = window("1.1", 7.5, { ev = { ready(7.5, false, 0), start(7.5), read(8, 0.5 - 2 ^ -48),
        closed(8, 0), start(8), read(9.5, 1.500000000000004), read(9.75, age) } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(1.75))
    T.falsy(trial(1.750000000000001))
  end)

  T.it("a rejoin can move an earlier START onto a coarser clock grid", function()
    T.truthy(rejoinDuration(16, 17.001, 1 + 2 ^ -48, 1 - 1 / 4096))
    T.falsy(rejoinDuration(16, 17.001, 1.000000000000002, 1 - 1 / 4096))
  end)

  T.it("a read without a channel can rejoin before the next START", function()
    local start = { t = 102, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
    local last = ready(103, false, 0)
    last.channelAge, last.channelSpell = 1, FISHING
    local w = window("1.1", 100, { ev = { ready(100, false, 0), closed(100.5, 0),
      ready(101, false, 0), start, last } })
    w.cast = nil
    local db = { schema = 1, capture = { windows = { w } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(w.ev, 3)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a serialized age leaves room for the minimum gap before a late rejoin", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local first, join = ready(630496.788, false, 0), ready(630497.015, false, 0)
      first.channelAge, first.channelSpell = 1.773000000044704, FISHING
      join.channelAge, join.channelSpell = age, FISHING
      local w = window("1.1", 630495.015, { ev = { ready(630495.015, false, 0), start(630495.015), first,
        closed(630496.790, 0), start(630496.790), join } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    local remaining = 0.2259999999077991
    T.truthy(trial(remaining))
    T.falsy(trial(remaining + 2 ^ -33))
  end)

  T.it("a late dispatch can move a post-close START and its rejoin together", function()
    local function trial(age)
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read(t, elapsed)
        local event = ready(t, false, 0)
        event.channelAge, event.channelSpell = elapsed, FISHING
        return event
      end
      local w = window("1.1", 16, { ev = { ready(16, false, 0), start(16), read(17, age), closed(17, 0),
        start(17), read(18, 1 - 1 / 8192), start(21.002), read(22, 1 + 3 / 4096),
        { t = 22, e = "ZONE_CHANGED" } } })
      w.cast = nil
      return hasLine(Report.lines({ schema = 1, capture = { windows = { w } } }), "score:")
    end
    T.truthy(trial(1 + 2 ^ -48))
    T.falsy(trial(1.000000000000002))
  end)

  T.it("a contradictory rejoin does not keep rescanning unrelated windows", function()
    local function work(n, conflict, kind)
      local ws = {}
      local edge = kind == "edge" or kind == "pair"
      for i = 1, n do
        local t = i * 10
        local w = window(edge and i .. ".1" or "1." .. i, t, { ev = { ready(t, false, 0), closed(t + 1, 0) } })
        w.cast, ws[i] = nil, w
      end
      local function start(at) return { t = at, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local t = edge and 5 or 5000
      local first, join = ready(t + 1, false, 0), ready(t + 2, false, 0)
      first.channelAge, first.channelSpell = 1 + 1 / 4096, FISHING
      join.channelAge, join.channelSpell = 1 - 1 / 4096 + (conflict and 2 ^ -33 or 0), FISHING
      local w = window(edge and (n + 1) .. ".1" or "1." .. (n + 1), t, { ev = { ready(t, false, 0), start(t), first,
        closed(t + 1, 0), start(t + 1), join } })
      if kind == "pair" then
        join.channelAge = 1 - 1 / 4096 + (conflict and 2 ^ -50 or 0)
      elseif kind == "running" or kind == "old" then
        w.ev[1].channelAge, w.ev[1].channelSpell = 1, FISHING
        first.channelAge = first.channelAge + 1
        if kind == "old" then
          w.ev[1].channelAge = 4500
          first.channelAge = 4501
          join.channelAge = 1 + (conflict and 2 ^ -39 or 0)
        end
        table.remove(w.ev, 2)
      elseif kind == "tiny" then
        join.channelAge = 1 - 1 / 4096 + (conflict and 2 ^ -51 or 0)
      elseif kind ~= "double" then
        join.channelAge = 2 + (conflict and (kind == "edge" and 2 ^ -50 or 2 ^ -30) or 0)
        w.ev = { ready(t, false, 0), closed(t, 0), start(t), join }
      end
      w.cast, ws[n + 1] = nil, w
      local count = 0
      local hook, mask, interval = debug.gethook()
      debug.sethook(function() count = count + 1 end, "", 1000)
      local ok, lines = pcall(Report.lines, { schema = 1, capture = { windows = ws } })
      debug.sethook(hook, mask, interval)
      assert(ok, lines)
      if conflict then T.falsy(hasLine(lines, "score:")) else T.truthy(hasLine(lines, "score:")) end
      return count
    end
    for _, kind in ipairs({ "edge", "pair", "single", "double", "tiny", "running", "old" }) do
      work(16, false, kind)
      local small, large = work(16, true, kind), work(32, true, kind)
      T.truthy(large < 2.5 * small, small .. " / " .. large)
    end
  end)

  T.it("each new opening can date the preceding window's rejoin through an inherited channel", function()
    local env, ctl, ns = setup()
    local t, duration = 100, 1 / 2048
    for i = 1, 48 do
      ctl.clock, ctl.loot = t, { isFishing = false, slots = { slot(JUNK, 1, i % 2 == 0 and POOL or MOB) } }
      ns.Probe:OnEvent("LOOT_READY", true)
      ctl.clock, ctl.loot = t + 2 - duration, nil
      ns.Probe:OnEvent("LOOT_CLOSED")
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", CRAFT)
      ctl.clock, ctl.loot = t + 2, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY", true)
      ctl.clock, ctl.loot = t + 7 - duration, nil
      ns.Probe:OnEvent("LOOT_CLOSED")
      t = t + 12 - duration
    end
    ns.Probe:Expire(t + 1)
    local lines = Report.lines(env.AzerothAquariumDB)
    T.truthy(hasLine(lines, "score:"))
    T.falsy(hasLine(lines, "timing search limit reached"))
  end)

  T.it("a rejoin floor already applied to the opening needs no further pass", function()
    local first, join = ready(100, false, 0), ready(102, false, 0)
    join.channelAge, join.channelSpell = 1 / 2048, FISHING
    local w = window("1.1", 100, { ev = { first, closed(102, 0),
      { t = 102, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, join } })
    w.cast = nil
    local limited = assert(loadfile("tools/capture-report.lua"))()
    function limited.timingBudget() return 0 end
    local lines = limited.lines({ schema = 1, capture = { windows = { w } } })
    T.falsy(hasLine(lines, "timing search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("the channel after each close can constrain every earlier split", function()
    local function trial(inherited, step)
      local ws = {}
      for i = 1, 30 do
        local t = 100000 + (i - 1) * 12004
        local open, at, late = t / 1000, (t + 2000) / 1000, (t + 7001) / 1000
        local tag = i % 2 == 0 and "0BEEF1" or "4E2A3B"
        local first, join = ready(open, false, 1, JUNK, tag), ready(at, false, 0)
        if inherited or i > 1 then first.channelAge, first.channelSpell = 9 + 21 / 4096, FISHING end
        join.channelAge, join.channelSpell = inherited and first.channelAge + 2 - step or step, FISHING
        local ev = { first, closed(at, 0), join,
          { t = (t + 3000) / 1000, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, closed(late, 0) }
        if not inherited then
          table.insert(ev, 3, { t = at, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING })
        end
        local w = window("1." .. i, open, { ev = ev, closes = 2, ended = i < 30 and "next" or "tail" })
        w.cast, ws[i] = nil, w
      end
      return Report.lines({ schema = 1, capture = { windows = ws } })
    end
    for _, inherited in ipairs({ false, true }) do
      local lines = trial(inherited, 1 / 65536)
      T.falsy(hasLine(lines, "timing search limit reached"))
      T.truthy(hasLine(lines, "score:"))
      -- The larger delay accumulates beyond the available tick.
      local conflict = trial(inherited, 1 / 16384)
      T.truthy(hasLine(conflict, "damaged window list"))
      T.falsy(hasLine(conflict, "score:"))
    end
  end)

  T.it("a chain of window splits carries a rejoin deadline without rescanning every window", function()
    local function work(n)
      local ws = {}
      for i = 1, n do
        local t = 100000 + (i - 1) * 12004
        local open, at, late = t / 1000, (t + 2000) / 1000, (t + 7001) / 1000
        local tag = i % 2 == 0 and "0BEEF1" or "4E2A3B"
        local ev = { ready(open, false, 1, JUNK, tag), closed(at, 0) }
        local join = ready(at, false, 0)
        if i == n then
          ev[#ev + 1] = { e = "UNIT_SPELLCAST_CHANNEL_START", t = at, spellID = FISHING }
          join.channelAge, join.channelSpell = 1 / 2048, FISHING
        end
        ev[#ev + 1], ev[#ev + 2] = join, closed(late, 0)
        local w = window("1." .. i, open, { ev = ev, closes = 2, ended = i < n and "next" or "tail" })
        w.cast, ws[i] = nil, w
      end
      local count = 0
      local hook, mask, interval = debug.gethook()
      debug.sethook(function() count = count + 1 end, "", 1000)
      local ok, lines = pcall(Report.lines, { schema = 1, capture = { windows = ws } })
      debug.sethook(hook, mask, interval)
      assert(ok, lines)
      T.truthy(hasLine(lines, "score:"), lines[1])
      return count
    end
    local small, large = work(12), work(24)
    T.truthy(large < 2.5 * small, small .. " / " .. large)
  end)

  T.it("a full buffer allows two complete retries for a late channel replacement", function()
    -- A shared channel spans the split. The later reads force
    -- a tighter lower bound for the preceding window. Preserve
    -- the full clock precision. Rounding removes the second retry.
    local env, ctl, ns = setup()
    local function start(t)
      ctl.clock = t
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", CRAFT)
    end
    local function read(t, source)
      ctl.clock = t
      ctl.loot = { isFishing = false, slots = source and { slot(JUNK, 1, source) } or {} }
      ns.Probe:OnEvent("LOOT_READY", true)
    end
    local function close(t)
      ctl.clock, ctl.loot = t, nil
      ns.Probe:OnEvent("LOOT_CLOSED")
    end
    start(0.125)
    read(1.0001169999999999, MOB)
    start(2.9996999999999998)
    close(ctl.clock)
    read(3.000111)
    read(7.9996999999999998, POOL)
    close(9.9993880000000015)
    read(9.999588000000001)
    start(ctl.clock)
    close(ctl.clock)
    read(9.9996430000000007)
    ns.Probe:Expire(200)
    local ws = cap(env).windows
    for i = 1, 398 do
      local t = 1000 + (i - 1) * 12
      local tag = i % 2 == 0 and "0BEEF1" or "4E2A3B"
      local first = ready(i == 398 and t + 0.004 or t, false, 1, JUNK, tag)
      local ev = { first, { t = first.t, e = "BAG_UPDATE_DELAYED" } }
      if i <= 49 then ev[3] = { t = t, e = "BAG_UPDATE_DELAYED" } end
      if i == 398 then
        first.channelAge, first.channelSpell = 9 + 25 / 4096, FISHING
        ev[#ev + 1] = closed(t + 0.104, 0)
      else
        ev[#ev + 1] = closed(t + 2, 0)
        local join = ready(t + 2, false, 0)
        if i == 397 then
          ev[#ev + 1] = { t = t + 2, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }
          join.channelAge, join.channelSpell = 1 / 4096, FISHING
        end
        ev[#ev + 1] = join
        if i == 397 then ev[#ev + 1] = { t = t + 3, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
        ev[#ev + 1] = closed(t + 7.001, 0)
      end
      local w = window("2." .. i, first.t, { ev = ev, closes = i < 398 and 2 or 1, ended = i < 398 and "next" or "tail" })
      w.cast, ws[i + 2] = nil, w
    end
    local db = { schema = 1, capture = { windows = ws } }
    local limited = assert(loadfile("tools/capture-report.lua"))()
    function limited.timingBudget(events)
      T.eq(events, 2049)
      return 4097
    end
    T.eq(Report.timingBudget(2049), 4098)
    local lines = checkTimingLimit(limited, db)
    T.falsy(hasLine(lines, "timing search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("two successive channel ages both consume time after a late close", function()
    local function trial(ticks, copied, full, later)
      local a, opening, r = replacementWindow()
      local function start() return { t = 605, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } end
      local function read()
        local event = ready(605, false, 0)
        event.channelAge, event.channelSpell = ticks / 8192, FISHING
        return event
      end
      local ev = { opening, closed(604.999, 0), start(), read(), start(), read(), chat(r), start(),
        { e = "ZONE_CHANGED", t = 610.001 } }
      local b = window("1.2", opening.t, { ev = ev, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      if full then
        for i = 1, 30 do
          local own = { t = 599, itemID = JUNK, count = 1 }
          a.receipts[i] = own
          table.insert(a.ev, i + 1, chat(own))
        end
      end
      local ring = {}
      if later then
        for _, w in ipairs({ a, b }) do
          for _, e in ipairs(w.ev) do ring[#ring + 1] = e end
        end
        ring[#ring + 1] = { t = 620, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
      end
      local db = { schema = 1, capture = { sessions = 1, events = ring, windows = { a, b } } }
      return hasLine(Report.lines(db), "score:")
    end
    T.truthy(trial(2, true))
    T.truthy(trial(3, false))
    T.falsy(trial(3, true))
    -- A cast after both windows expired cannot change the
    -- receipt deadline. Only the two-tick copy could be lost.
    for _, later in ipairs({ false, true }) do
      T.falsy(trial(2, false, true, later))
      T.truthy(trial(3, false, true, later))
    end
  end)

  T.it("a dispatch can date the earlier channel before a copied receipt", function()
    local function trial(ticks, copied, before)
      local a, opening, r, start = replacementWindow()
      local last = ready(605.001, false, 0)
      last.channelAge, last.channelSpell = ticks / 8192, FISHING
      local ev = { opening, start, chat(r), closed(605, 0), last, { t = 606, e = start.e, spellID = FISHING } }
      if before then
        local prior = ready(605, false, 0)
        prior.channelAge, prior.channelSpell = 1 / 8192, FISHING
        table.insert(ev, 3, prior)
      end
      local b = window("1.2", opening.t, { ended = "next", ev = ev, receipts = { r } })
      local first, join = ready(610.001, false, 1, JUNK), ready(612.001, false, 0)
      first.channelAge, first.channelSpell = 4 + 9 / 8192, FISHING
      join.channelAge, join.channelSpell = 7 / 8192, FISHING
      local c = window("1.3", first.t, { ev = { first, closed(join.t, 0),
        { t = join.t, e = start.e, spellID = FISHING }, join } })
      a.cast, b.cast, c.cast = nil, nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b, c } } }), "score:")
    end
    -- The last opening puts the middle close at 605.000354
    -- or later. Its rejoin dates START. At three ticks START
    -- can precede the copy cutoff, but one more read cannot.
    T.truthy(trial(3, true))
    T.truthy(trial(2, false))
    T.falsy(trial(2, true))
    T.truthy(trial(4, true, true))
    T.truthy(trial(3, false, true))
    T.falsy(trial(3, true, true))
  end)

  T.it("a replacement channel cannot exclude a dropped receipt from an earlier full list", function()
    local function trial(count, afterStart, later, opening)
      local env, ctl = setup()
      local function start() ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", CRAFT) end
      local function sent() ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", CRAFT) end
      local function read() ctl.fire("LOOT_READY", true) end
      ctl.clock = 999
      start()
      ctl.clock = 1000
      ctl.loot = { isFishing = false, slots = { slot(JUNK) } }
      read()
      for _ = 1, count do receipt(ctl, JUNK) end
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.loot = { isFishing = false, slots = { slot(JUNK) } }
      read()
      ctl.clock = 1004 + 1 / 2048
      if opening then read() end
      ctl.loot = { isFishing = false, slots = { slot(FISH, 1, MOB) } }
      if not opening then read() end
      local earlyStart = opening and opening ~= "zero"
      ctl.clock = earlyStart and 1005 - 1 / 4096 or 1005
      start()
      ctl.clock = 1005
      if afterStart then read() end
      if opening == "repeat" then read() end
      receipt(ctl, FISH)
      if opening then ctl.fire("LOOT_CLOSED") end
      if later then ctl.clock = 1005 + 5 / 8192 end
      sent()
      -- The old recorder could resume without a marker. The
      -- last SENT replaces the hidden channel's cast snapshot.
      cap(env).enabled = false
      ctl.clock = 1005 + (later and 6 or earlyStart and 1 or 2) / 8192
      start()
      sent()
      cap(env).enabled = true
      ctl.clock = 1006 + (later and 7 or earlyStart and 6 or 5) / 8192
      if opening then ctl.fire("ZONE_CHANGED") end
      read()
      noErrors(env, ctl)
      -- Model the old save, which has no interruption markers.
      for _, w in ipairs(cap(env).windows) do w.interrupted = nil end
      return hasLine(Report.lines(env.AzerothAquariumDB), "score:")
    end
    -- In the second run, the visible SENT is in the next millisecond.
    -- Only the independent time of the final read includes the new START.
    for _, later in ipairs({ false, true }) do
      for _, repeatRead in ipairs({ false, true }) do
        T.falsy(trial(30, repeatRead, later))
        T.truthy(trial(29, repeatRead, later))
        T.truthy(trial(28, repeatRead, later))
      end
    end
    -- The next window can open just before that fish. The zone
    -- timestamp constrains the later read on the replacement.
    T.falsy(trial(30, true, false, true))
    T.truthy(trial(29, true, false, true))
    T.truthy(trial(28, true, false, true))
    T.falsy(trial(30, true, false, "repeat"))
    T.truthy(trial(29, true, false, "repeat"))
    T.truthy(trial(28, true, false, "repeat"))
    -- At age zero the channel timestamps conflict, even with
    -- spare capacity. SENT by itself cannot supply a new START.
    T.falsy(trial(29, true, false, "zero"))
  end)

  T.it("uses the sampled STOP to bound the final active dispatch", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0), ready(101.001, false, 0),
      { e = "UNIT_SPELLCAST_CHANNEL_STOP", t = 221.002, spellID = FISHING, name = "Fishing" } } })
    a.cast.stop = { t = 221.002, spell = FISHING, name = "Fishing" }
    local r = { t = 226, itemID = FISH, count = 1 }
    local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), closed(227, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("caps the close by the joining repeat's two-second deadline", function()
    local a = window("1.1", 1006, { nextAt = 1010, ev = { ready(1006, false, 1, FISH, "C0FFEE"),
      closed(1008, 0), ready(1008.001, false, 1, FISH, "C0FFEE") } })
    local r = { t = 1013.001, itemID = FISH, count = 1 }
    local b = window("1.2", 1010, { cast = a.cast, ev = { ready(1010, false, 1, FISH, "0BEEF1"),
      closed(1014, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("withholds scores if a full timeout buffer might have lost a copy", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0), ready(101, false, 0) } })
    for i = 1, 30 do
      local r = { t = 102, itemID = JUNK, count = 1 }
      a.ev[#a.ev + 1], a.receipts[i] = chat(r), r
    end
    local r = { t = 226.002, itemID = FISH, count = 1 }
    local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), chat(r), closed(227, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- A repeat at 101.00049999999999 rounds down to 101, while
    -- adding 120 and then 5 rounds the cutoff up to 226.001.
    r.t, b.ev[2].t = 226.001, 226.001
    T.falsy(hasLine(Report.lines(db), "score:"))
    r.t, b.ev[2].t = 226, 226
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("uses the first gap receipt to bound possible drops from a full buffer", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0), ready(101, false, 0) } })
    for i = 1, 30 do a.receipts[i] = { t = 220.999, itemID = JUNK, count = 1 } end
    local r = { t = 226.001, itemID = FISH, count = 1 }
    local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), chat(r), closed(227, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    r.t, b.ev[2].t = 225.998, 225.998
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("narrows the first post-close read when the next read bounds its clock", function()
    local a = window("1.1", 1006, { nextAt = 1010, ev = { ready(1006, false, 1, JUNK, "C0FFEE"), closed(1006, 0),
      ready(1006.001, false, 0), ready(1007, false, 0) } })
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    a.ev[3].channelAge, a.ev[3].channelSpell = 6.00048828125, FISHING
    a.ev[4].channelAge, a.ev[4].channelSpell = 7.0009765625, FISHING
    for i = 1, 30 do
      local r = { t = 1008, itemID = JUNK, count = 1 }
      a.ev[#a.ev + 1], a.receipts[i] = chat(r), r
    end
    local r = { t = 1011.001, itemID = FISH, count = 1 }
    local b = window("1.2", 1010, { ev = { ready(1010, false, 1, FISH, "0BEEF1"), chat(r), closed(1012, 0) }, receipts = { r } })
    a.cast, b.cast = nil, nil
    b.ev[1].channelAge, b.ev[1].channelSpell = 10, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    r.t, b.ev[2].t = 1010.999, 1010.999
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("does not mistake a full buffer's last gap receipt for an identical copy", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0) } })
    for i = 1, 29 do
      local r = { t = 101, itemID = JUNK, count = 1 }
      a.ev[#a.ev + 1], a.receipts[i] = chat(r), r
    end
    local r = { t = 221.001, itemID = FISH, count = 1 }
    local b = window("1.2", 221, { cast = a.cast, ev = { ready(221, false, 0), chat(r), closed(222, 0) }, receipts = { r } })
    a.receipts[30] = { t = r.t, itemID = FISH, count = 1 }
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.receipts[30].t, r.t, b.ev[2].t = 221, 221, 221
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("retains dispatch evidence when a repeat restarts the timeout", function()
    local a = window("1.1", 1500, { ended = "timeout", closes = 0, ev = {
      ready(1500, false, 0), ready(1500.001, false, 0), { t = 1620.001, e = "BAG_UPDATE_DELAYED" },
      ready(1620.001, false, 0), ready(1620.002, false, 0) } })
    a.cast = nil
    for i, age in pairs({ 6, 6.00048828125, nil, 126.00146484375, 126.001953125 }) do
      a.ev[i].channelAge, a.ev[i].channelSpell = age, FISHING
    end
    a.receipts[1] = { t = 1740.002, itemID = FISH, count = 1 }
    local db = { schema = 1, capture = { windows = { a } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.receipts[1].t = 1740.001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a non-full window can rule out a lost receipt in an earlier full one", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = { ready(100, false, 0), ready(101, false, 0) } })
    for i = 1, 30 do
      local r = { t = 102, itemID = JUNK, count = 1 }
      a.ev[#a.ev + 1], a.receipts[i] = chat(r), r
    end
    local b = window("1.2", 221.001, { cast = a.cast, nextAt = 225,
      ev = { ready(221.001, false, 0), closed(221.001, 0) } })
    local r = { t = 226.001, itemID = FISH, count = 1 }
    local c = window("1.3", 225, { cast = a.cast, ev = { ready(225, false, 0), closed(227, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b, c } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.receipts[1] = r
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, trace in ipairs({
    { 8.0095, 10.0105, 8.009, 10.011 },
    { 100.00049999999999, 100.00049999999999 + 2 + 0.001, 100, 102.002 },
  }) do
    T.it("can log a two-second repeat at " .. trace[4], function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = trace[1], { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = trace[1] + 0.1
      ns.Probe:OnEvent("LOOT_CLOSED")
      local n = 0
      ctl.api("GetTime", function()
        n = n + 1
        return n <= 2 and trace[1] + 2 or trace[2]
      end)
      ns.Probe:OnEvent("LOOT_READY")
      local w = cap(env).windows[1]
      T.eq(w.t0, trace[3])
      T.eq(w.ev[3].t, trace[4])
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("dispatches a second close at the exact tail after a two-second rejoin", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 8.0095, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local n = 0
    ctl.api("GetTime", function()
      n = n + 1
      return n <= 2 and 10.009 or 10.0095
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    n = 0
    ctl.api("GetTime", function()
      n = n + 1
      return n == 1 and 15.0095 or 15.0105
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local w = cap(env).windows[1]
    T.eq(w.ev[4].t, 15.011)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a second close can be recorded at 107.002 after rejoining at two seconds", function()
    local env, ctl, ns = setup()
    local t = 100.00049999999999
    ctl.clock, ctl.loot = t, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = t + 2
    ns.Probe:OnEvent("LOOT_CLOSED")
    local n = 0
    ctl.api("GetTime", function()
      n = n + 1
      return n <= 2 and t + 2 or 102.001
    end)
    ns.Probe:OnEvent("LOOT_READY")
    n = 0
    ctl.api("GetTime", function()
      n = n + 1
      return n == 1 and t + 2 + 5 or t + 2 + 5 + 0.001
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local w = cap(env).windows[1]
    T.eq(w.t0, 100)
    T.eq(w.ev[2].t, 102)
    T.eq(w.ev[3].t, 102.001)
    T.eq(w.ev[4].t, 107.002)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("keeps the raw rejoin deadline when the repeat Log rounds down", function()
    local env, ctl, ns = setup()
    local t = 100.00049999999999
    ctl.clock, ctl.loot = t, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = t + 2
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    local n = 0
    ctl.api("GetTime", function()
      n = n + 1
      return n == 1 and t + 2 + 5 or t + 2 + 5 + 0.001
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local w = cap(env).windows[1]
    T.eq(w.ev[3].t, 102)
    T.eq(w.ev[4].t, 107.002)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  for _, which in ipairs({ "sent", "stop" }) do
    T.it("can open at 106.002 after the close and " .. which .. " both round to 101", function()
      local env, ctl, ns = setup()
      local t = 101.00049999999999
      ctl.clock, ctl.loot = 100, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = 100.5
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ctl.clock = t
      ns.Probe:OnEvent("LOOT_CLOSED")
      local n = 0
      ctl.api("GetTime", function()
        n = n + 1
        return n <= 2 and t or 101.001
      end)
      if which == "sent" then
        ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", FISHING)
      else
        ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", FISHING)
      end
      n = 0
      ctl.api("GetTime", function()
        n = n + 1
        return n == 1 and t + 5 or t + 5 + 0.001
      end)
      ns.Probe:OnEvent("LOOT_READY")
      local a, b = unpack(cap(env).windows)
      T.eq(a.ended, "next")
      T.eq(a.ev[4].t, 101.001)
      T.eq((which == "sent" and b.cast or b.cast.stop).t, 101)
      T.eq(b.t0, 106.002)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("a bad successor age following a post-close START leaves the records readable", function()
    local a = window("1.1", 100, { nextAt = 104, ev = { ready(100, false, 0), closed(101, 0),
      { t = 102, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } } })
    local b = window("1.2", 104, { ev = { ready(104, false, 0), closed(105, 0) } })
    a.cast, b.cast = nil, nil
    b.ev[1].channelAge, b.ev[1].channelSpell = "bad", FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, "window 1.1 at +0.000"))
    T.truthy(hasLine(lines, "window 1.2 at +0.000"))
    b.ev[1].channelAge = 2
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a direct floating-point sum can round short of the second close Log", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1.0094999999999996, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = ctl.clock + 2
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    local n = 0
    ctl.api("GetTime", function()
      n = n + 1
      return n == 1 and 8.0095 or 8.0105
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local w = cap(env).windows[1]
    T.eq(w.ev[4].t, 8.011)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  -- At 1006 the upper opening and lower event readings differ by
  -- one tick per call plus less than the two endpoint half-steps.
  for _, name in ipairs({ "LOOT_CLOSED", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_STOP" }) do
    T.it("accepts opposite endpoint rounding for " .. name, function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 1006.0004999999999, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      local reads = { ctl.clock + 120, 1126.0015, 1126.0025, 1126.0035 }
      local at = 0
      ctl.api("GetTime", function()
        at = math.min(at + 1, #reads)
        return reads[at]
      end)
      if name == "UNIT_SPELLCAST_SENT" then
        ns.Probe:OnEvent(name, "player", "", "Cast-1", FISHING)
      else
        ns.Probe:OnEvent(name, "player", "Cast-1", FISHING)
      end
      local w = cap(env).windows[1]
      T.eq(w.t0, 1006)
      local expected = name == "LOOT_CLOSED" and 1126.002 or name == "UNIT_SPELLCAST_CHANNEL_START" and 1126.004 or 1126.003
      T.eq(w.ev[2].t, expected)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("can open at 1015.004 after a close recorded at 1010", function()
    local env, ctl, ns = setup()
    ctl.clock = 999.9995
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", FISHING)
    ctl.clock, ctl.loot = 1005.9995, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local reads = { 1010, 1010.0004999999999, 1010.0015, 1010.0024999999999, 1015.0024999999999, 1015.0035 }
    local at = 0
    ctl.api("GetTime", function()
      at = math.min(at + 1, #reads)
      return reads[at]
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    local a, b = unpack(cap(env).windows)
    T.eq(a.ev[2].t, 1010)
    T.eq(a.ended, "next")
    T.eq(b.t0, 1015.004)
    T.eq(b.ev[1].channelAge, 1015.004 - 1000)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("bounds a disjoint successor by the channel age at the first rejoin", function()
    local a = window("1.1", 100, { nextAt = 107.002, ev = {
      ready(100, false, 1, JUNK, "C0FFEE"), closed(102, 0), ready(102, false, 0) } })
    local b = window("1.2", 107.002, { ev = { ready(107.002, false, 1, FISH, "0BEEF1"), closed(108, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    a.ev[3].channelAge, a.ev[3].channelSpell = 8, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 13.001953125, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.t0, b.ev[1].t, b.ev[1].channelAge = 107.001, 107.001, 13.00146484375
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.t0, b.ev[1].t, b.ev[1].channelAge = 107.001, 107.001, 13.0009765625
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, split in ipairs({ false, true }) do
    T.it("limits elapsed time since START after the last loot read, split=" .. tostring(split), function()
      local a = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 1, JUNK, "C0FFEE"),
        { t = 1006, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } } })
      local read = ready(split and 1126.002 or 1126.003, false, 1, FISH, split and "0BEEF1" or "C0FFEE")
      local b = window("1.2", read.t, { ev = { read, closed(1127, 0) } })
      a.cast, b.cast = nil, nil
      if split then a.ended = "next" else a.ev[3], a.ended = read, "timeout" end
      read.channelAge, read.channelSpell = 120.001953125, FISHING
      local db = { schema = 1, capture = { windows = { a, split and b or nil } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.t0, read.t, read.channelAge = 1126.001, 1126.001, 120.00146484375
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.t0, read.t, read.channelAge = 1126.001, 1126.001, 120.0009765625
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("the successor Log must follow dispatch by at most two ticks", function()
    local a = window("1.1", 1006, { nextAt = 1126.002, closes = 0, ev = { ready(1006, false, 1, JUNK, "C0FFEE") } })
    local b = window("1.2", 1126.002, { cast = a.cast, ev = {
      ready(1126.004, false, 1, FISH, "0BEEF1"), closed(1127, 0) } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].t = 1126.003
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, split in ipairs({ false, true }) do
    T.it("a late START constrains the next loot read before Log, split=" .. tostring(split), function()
      local a = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 1, JUNK, "C0FFEE"),
        { t = 1006.004, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } } })
      local read = ready(1126.003, false, 1, FISH, split and "0BEEF1" or "C0FFEE")
      local b = window("1.2", 1126.002, { ev = { read, closed(1127, 0) } })
      a.cast, b.cast = nil, nil
      if split then a.ended = "next" else a.ev[3], a.ev[4], a.closes = read, closed(1127, 0), 1 end
      read.channelAge, read.channelSpell = 120.00048828125, FISHING
      local db = { schema = 1, capture = { windows = { a, split and b or nil } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.t0, read.t, read.channelAge = 1126.001, 1126.001, 119.9990234375
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("the opening of a successor inherits the previous dispatch limit", function()
    local a = window("1.1", 1006, { nextAt = 1126.002, closes = 0, ev = { ready(1006, false, 1, JUNK, "C0FFEE") } })
    local b = window("1.2", 1126.002, { cast = a.cast, ev = {
      ready(1126.002, false, 1, FISH, "0BEEF1"), closed(1127, 0), ready(1128.004, false, 0) } })
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[3].t = 1128.003
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the second close cannot reclaim the first close's rounding allowance", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1126.002, 0), closed(1131.006, 0) } })
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[3].t = 1131.005
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, split in ipairs({ false, true }) do
    T.it("a late read must precede the following dispatch, split=" .. tostring(split), function()
      local a = window("1.1", 100, { ev = { ready(100, false, 1, JUNK, "C0FFEE"), closed(100, 0),
        { t = 100.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING },
        ready(102.002, false, 0), ready(105.001, false, 0) } })
      local b = window("1.2", 105.001, { ev = { ready(105.001, false, 1, FISH, "0BEEF1"), closed(106, 0) } })
      a.cast, b.cast = nil, nil
      a.ev[4].channelAge, a.ev[4].channelSpell = 1.99951171875, FISHING
      a.ev[5].channelAge, a.ev[5].channelSpell = 5.000244140625, FISHING
      b.ev[1].channelAge, b.ev[1].channelSpell = a.ev[5].channelAge, FISHING
      if split then a.ended = "next" else a.ev[6], a.closes = closed(105.001, 0), 2 end
      local db = { schema = 1, capture = { windows = { a, split and b or nil } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      a.ev[5].t, b.t0, b.ev[1].t = 105, 105, 105
      a.ev[5].channelAge, b.ev[1].channelAge = 4.999267578125, 4.999267578125
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, key in ipairs({ "START", "STOP" }) do
    T.it("opposite endpoint rounding with a retained channel " .. key, function()
      local env, ctl, ns = setup()
      ctl.clock = 1000
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ctl.clock, ctl.loot = 1006.0004999999999, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      local reads = { ctl.clock + 120, 1126.0015, 1126.0025, 1126.0035 }
      local at = 0
      ctl.api("GetTime", function()
        at = math.min(at + 1, #reads)
        return reads[at]
      end)
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_" .. key, "player", "Cast-1", FISHING)
      local w = cap(env).windows[1]
      T.eq(w.cast[key:lower()].t, key == "START" and 1126.003 or 1126.002)
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  T.it("a channel started on the last active dispatch has only one tick to sample its start", function()
    local a = window("1.1", 1006, { ended = "timeout", closes = 0, ev = { ready(1006, false, 0),
      { t = 1126.004, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING } } })
    local b = window("1.2", 1127, { ev = { ready(1127, false, 0), closed(1128, 0) } })
    a.cast, b.cast = nil, nil
    b.ev[1].channelAge, b.ev[1].channelSpell = 0.9970703125, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 0.99853515625
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later age cannot move an earlier read past its dispatch allowance", function()
    local a = window("1.1", 1006, { ended = "timeout", closes = 0, ev = { ready(1006, false, 0),
      { t = 1007, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, ready(1126.003, false, 0),
      ready(1127.002, false, 0) } })
    a.cast = nil
    a.ev[3].channelAge, a.ev[3].channelSpell = 119.00146484375, FISHING
    a.ev[4].channelAge, a.ev[4].channelSpell = 120.000244140625, FISHING
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[4].t = 1127
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a late rejoin Log leaves no time to dispatch another close", function()
    local a = window("1.1", 10, { closes = 2, ev = { ready(10, false, 0), closed(12, 0),
      ready(12, false, 0), ready(17.001, false, 0), closed(17.001, 0) } })
    a.cast = nil
    for i, age in pairs({ 6, nil, 8, 13.00048828125 }) do
      a.ev[i].channelAge, a.ev[i].channelSpell = age, FISHING
    end
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[5], a.closes = nil, 1
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a split must stay active through the previous Log on its shared channel", function()
    local a = window("1.1", 100, { nextAt = 220.001, closes = 0, ev = {
      ready(100, false, 1, JUNK, "C0FFEE"), { t = 220.001, e = "BAG_UPDATE_DELAYED" } } })
    local b = window("1.2", 220.001, { ev = { ready(220.001, false, 1, FISH, "0BEEF1"),
      ready(220.001, false, 0), closed(221, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 126.00048828125, FISHING
    b.ev[2].channelAge, b.ev[2].channelSpell = 126.00146484375, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(a.ev, 2, ready(100.001, false, 0))
    a.ev[2].channelAge, a.ev[2].channelSpell = 6.000244140625, FISHING
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[3].t = 220
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START following a rejoin must also leave room for the next close", function()
    local a = window("1.1", 100, { nextAt = 108, closes = 2, ev = {
      ready(100, false, 0), closed(102, 0), ready(102, false, 0),
      { t = 102, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, closed(107.002, 0) } })
    local b = window("1.2", 108, { ev = { ready(108, false, 0), closed(109, 0) } })
    a.cast, b.cast = nil, nil
    b.ev[1].channelAge, b.ev[1].channelSpell = 6.00048828125, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 5.99951171875
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START must precede the following close even before the next read", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0),
      { t = 220.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, closed(220.001, 0) } })
    local b = window("1.2", 230, { ev = { ready(230, false, 0), closed(231, 0) } })
    a.cast, b.cast = nil, nil
    b.ev[1].channelAge, b.ev[1].channelSpell = 9.99853515625, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 10
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START after opening must follow the opening that kept a late close in time", function()
    local a = window("1.1", 1006, { nextAt = 1127, ev = { ready(1006, false, 0),
      { t = 1006, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, closed(1126.002, 0) } })
    local b = window("1.2", 1127, { ev = { ready(1127, false, 0), closed(1128, 0) } })
    a.cast, b.cast = nil, nil
    b.ev[1].channelAge, b.ev[1].channelSpell = 121.00048828125, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 120.99951171875
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START follows the final repeat even when a later CLOSE narrows its clock", function()
    local a = window("1.1", 100, { nextAt = 108, closes = 2, ev = {
      ready(100, false, 0), closed(102, 0), ready(102, false, 0), ready(102.001, false, 0),
      { t = 102.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, closed(107.002, 0) } })
    local b = window("1.2", 108, { ev = { ready(108, false, 0), closed(109, 0) } })
    a.cast, b.cast = nil, nil
    for i, age in pairs({ [1] = 6, [3] = 8, [4] = 8.0009765625 }) do
      a.ev[i].channelAge, a.ev[i].channelSpell = age, FISHING
    end
    b.ev[1].channelAge, b.ev[1].channelSpell = 5.99951171875, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 5.99853515625
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a late close cannot grant a successor more elapsed time than the recorder sampled", function()
    local a = window("1.1", 889.999, { nextAt = 1015.004, ev = { ready(889.999, false, 0), closed(1010, 0) } })
    local b = window("1.2", 1015.004, { ev = { ready(1015.004, false, 0), closed(1016, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 131.0048828125, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.t0, b.ev[1].t, b.ev[1].channelAge = 1015.003, 1015.003, 131.00390625
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the last read and the following close can share a timestamp but not a tick of extra time", function()
    local a = window("1.1", 10, { closes = 2, ev = { ready(10, false, 0), closed(12, 0),
      ready(12, false, 0), ready(17, false, 0), closed(17, 0) } })
    a.cast = nil
    for i, age in pairs({ 6, nil, 8, 13.000244140625 }) do
      a.ev[i].channelAge, a.ev[i].channelSpell = age, FISHING
    end
    local db = { schema = 1, capture = { windows = { a } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[4].channelAge = 13
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a second close retains the first rejoin's shorter channel deadline", function()
    local a = window("1.1", 1004.999, { closes = 2, nextAt = 1015.004, ev = {
      ready(1004.999, false, 0), closed(1004.999, 0), ready(1004.999, false, 0), closed(1010, 0) } })
    local b = window("1.2", 1015.004, { ev = { ready(1015.004, false, 0), closed(1016, 0) } })
    a.cast, b.cast = nil, nil
    for _, i in ipairs({ 1, 3 }) do
      a.ev[i].channelAge, a.ev[i].channelSpell = 6, FISHING
    end
    b.ev[1].channelAge, b.ev[1].channelSpell = 16.0048828125, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.t0, b.ev[1].t, b.ev[1].channelAge = 1015.003, 1015.003, 16.00390625
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later age must allow the preceding close dispatches to stay active", function()
    local a = window("1.1", 1006, { closes = 2, nextAt = 1132, ev = {
      ready(1006, false, 0), closed(1126.001, 0), closed(1131.005, 0) } })
    local b = window("1.2", 1132, { ev = { ready(1132, false, 0), closed(1133, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 132.00048828125, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 132.0000000000009
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 131.99951171875
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a START inherits only time left after earlier repeats before a second close", function()
    local a = window("1.1", 100, { nextAt = 112.005, closes = 2, ev = {
      ready(100, false, 0), closed(102, 0), ready(102, false, 0), ready(102.001, false, 0),
      { t = 102.001, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = FISHING }, closed(107.001, 0) } })
    local b = window("1.2", 112.005, { ev = { ready(112.005, false, 0), closed(113, 0) } })
    a.cast, b.cast = nil, nil
    for i, age in pairs({ [1] = 6, [3] = 8, [4] = 8.0009765625 }) do
      a.ev[i].channelAge, a.ev[i].channelSpell = age, FISHING
    end
    b.ev[1].channelAge, b.ev[1].channelSpell = 10.00390625, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.t0, b.ev[1].t, b.ev[1].channelAge = 112.004, 112.004, 10.0029296875
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("inverts Probe's expiry sum without adding a second sampling allowance", function()
    local a = window("1.1", 1006, { nextAt = 1127, ev = { ready(1006, false, 0), closed(1126.002, 0) } })
    local b = window("1.2", 1127, { ev = { ready(1127, false, 0), closed(1128, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 6, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 127.0000000000001, FISHING
    local db = { schema = 1, capture = { windows = { a, b } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[1].channelAge = 126.99951171875
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  -- These timestamps fit the rounded dispatch checks individually.
  -- The elapsed age also has to fit from the read through the close
  -- (three clock calls), the five-second tail and the next read.
  for _, rejoin in ipairs({ false, true }) do
    T.it("retains the channel time budget across a close, rejoin=" .. tostring(rejoin), function()
      local t, tail, age = 1006, 1126.001, 131
      if rejoin then t, tail, age = 100, 107.001, 18 end
      local reads = { ready(t, false, 0) }
      reads[1].channelAge, reads[1].channelSpell = 6, FISHING
      if rejoin then
        reads[2], reads[3] = closed(102, 0), ready(102, false, 0)
        reads[3].channelAge, reads[3].channelSpell = 8, FISHING
      end
      reads[#reads + 1] = closed(tail, 0)
      local at = rejoin and 112.004 or 1131.004
      local a = window("1.1", t, { closes = rejoin and 2 or 1, nextAt = at, ev = reads })
      local b = window("1.2", at, { ev = { ready(at, false, 0), closed(at + 1, 0) } })
      a.cast, b.cast = nil, nil
      b.ev[1].channelAge, b.ev[1].channelSpell = age + 0.00439453125, FISHING
      local db = { schema = 1, capture = { windows = { a, b } } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.ev[1].channelAge = age + 0.00390625
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("uses a matched ring read to bound the following repeat", function()
    local a = window("1.1", 101, { ended = "timeout", closes = 0, ev = { ready(101, false, 0), ready(101.001, false, 0) } })
    local r = { t = 226, itemID = FISH, count = 1 }
    local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), closed(227, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b }, events = {
      ready(101.001, false, 0), ready(101.001, false, 0), ready(222, false, 0), chat(r), closed(227, 0) } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, field in ipairs({ "autoLoot", "channelAge", "slots" }) do
    T.it("ignores a ring read with different " .. field, function()
      local n = field == "slots" and 1 or 0
      local a = window("1.1", 101, { ended = "timeout", closes = 0, ev = {
        ready(101, false, n, FISH), ready(101.001, false, 0) } })
      local r = { t = 226, itemID = FISH, count = 1 }
      local b = window("1.2", 222, { cast = a.cast, ev = { ready(222, false, 0), chat(r), closed(227, 0) }, receipts = { r } })
      local first = ready(101.001, false, n, FISH)
      local db = { schema = 1, capture = { windows = { a, b }, events = {
        first, a.ev[2], b.ev[1], b.ev[2], b.ev[3] } } }
      if field == "autoLoot" then first.autoLoot = false
      elseif field == "channelAge" then first.channelAge = 2
      else
        for k, v in pairs(a.ev[1].slots[1]) do first.slots[1][k] = v end
        first.slots[1].qty = 2
      end
      T.truthy(hasLine(Report.lines(db), "score:"))
      first.autoLoot, first.channelAge, first.slots = true, nil, a.ev[1].slots
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a paired read must fit both clock ticks after the two-second limit", function()
    local a = window("1.1", 8.009, { ev = { ready(8.009, false, 0), closed(10.009, 0), ready(10.011, false, 0) } })
    a.cast = nil
    local events = { a.ev[1], a.ev[2], ready(10.013, false, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = events } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    events[3].t = 10.012
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("bounds the next read and both logs by the previous dispatch deadline", function()
    local a = window("1.1", 100, { nextAt = 106.002, ev = {
      ready(100, false, 0), closed(101, 0), { t = 101, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 106.002, { cast = a.cast, ev = { ready(106.003, false, 0), closed(107, 0) } })
    local events = { ready(106.005, false, 0), b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = events } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    events[1].t = 106.003
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a judgment before a split also precedes the dispatch that checks expiry", function()
    local a = window("1.1", 100, { nextAt = 106.002, ev = {
      ready(100, false, 0), closed(101, 0), { t = 101, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 106.002, { cast = a.cast, ev = { ready(106.003, false, 0), closed(107, 0) } })
    local verdict = { t = 106.002, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { verdict, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    verdict.catchUnitAt = verdict.t
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 106 -- the last tick before expiry
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = verdict.t
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("bounds the start of the next window by its paired opening Log", function()
    local a = window("1.1", 7, { nextAt = 8.009, closes = 0, ev = { ready(7, false, 1, JUNK, "C0FFEE") } })
    local r = { t = 13.009, itemID = FISH, count = 1 }
    local b = window("1.2", 8.009, { ev = { ready(8.010, false, 1, FISH, "0BEEF1"), chat(r), closed(14, 0) },
      receipts = { r } })
    a.cast, b.cast = nil, nil
    local paired = {}
    for k, v in pairs(b.ev[1]) do paired[k] = v end
    paired.t = 8.012
    local db = { schema = 1, capture = { windows = { a, b }, events = { paired, b.ev[2], b.ev[3] } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("uses only one rounding allowance across the three successor clock reads", function()
    local a = window("1.1", 9, { nextAt = 15.002, ev = {
      ready(9, false, 0), closed(10, 0), { t = 10, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 15.002, { ev = { ready(15.003, false, 0), closed(17, 0) } })
    a.cast, b.cast = nil, nil
    local events = { ready(15.004, false, 0), b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = events } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    events[1].t = 15.003
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, key in ipairs({ "start", "stop" }) do
    T.it("the paired opening Log must precede a newly gained " .. key, function()
      local a = window("1.1", 100, { nextAt = 104, ev = { ready(100, false, 0), closed(101, 0) } })
      local b = window("1.2", 104, { ev = { ready(104, false, 0),
        { t = 104.001, e = "UNIT_SPELLCAST_CHANNEL_" .. key:upper(), spellID = FISHING }, closed(105, 0) } })
      b.cast.t, b.cast[key] = a.cast.t, { t = 104, spell = FISHING }
      local ring = { ready(104.001, false, 0), b.ev[2], b.ev[3] }
      local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[1].t = 104
      T.truthy(hasLine(Report.lines(db), "score:"))
      local verdict = { t = 104.001, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      table.insert(ring, 2, verdict)
      verdict.catchUnitAt = verdict.t
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = nil
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.t = 104
      T.truthy(hasLine(Report.lines(db), "score:"))
      if key == "stop" then
        -- Without the older snapshot the STOP may already
        -- have been present at the opening, before the verdict.
        verdict.t, b.id = 104.001, "1.1"
        db.capture.windows = { b }
        T.truthy(hasLine(Report.lines(db), "score:"))
      end
    end)
  end

  for _, key in ipairs({ "sent", "start", "stop" }) do
    T.it("a judgment bounds the retained " .. key .. " before a window", function()
      local snapshot = { t = 103, spell = 7620 }
      local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
      local part = snapshot
      local sent = { t = 103.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }
      local ring = { sent }
      if key ~= "sent" then
        part = { t = 103.5, spell = 7620 }
        snapshot[key] = part
        ring[2] = { t = 103.501, e = "UNIT_SPELLCAST_CHANNEL_" .. key:upper(), spellID = 7620 }
        if key == "start" then w.ev[1].channelSpell, w.ev[1].channelAge = 7620, 0.5 end
      end
      local verdict = { t = ring[#ring].t, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      verdict.catchUnitAt = verdict.t
      table.insert(ring, #ring, verdict)
      table.insert(ring, w.ev[1])
      table.insert(ring, w.ev[2])
      local db = { schema = 1, capture = { windows = { w }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = nil
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.t = part.t
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = verdict.t
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, key in ipairs({ "start", "stop" }) do
    T.it("a judgment bounds the retained " .. key .. " after an evicted SENT", function()
      local snapshot = { t = 103, spell = 7620, [key] = { t = 103.5, spell = 7620 } }
      local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
      if key == "start" then w.ev[1].channelSpell, w.ev[1].channelAge = 7620, 0.5 end
      local verdict = { t = 103.501, catchUnitAt = 103.501, e = "CATCH_UNCONFIRMED",
        how = "none", confirmed = false, itemID = FISH }
      local ring = { { t = 103.25, e = "ZONE_CHANGED" }, verdict,
        { t = 103.501, e = "UNIT_SPELLCAST_CHANNEL_" .. key:upper(), spellID = 7620 }, w.ev[1], w.ev[2] }
      local db = { schema = 1, capture = { windows = { w }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.t = 103.5
      T.truthy(hasLine(Report.lines(db), "score:"))
      if key == "stop" then
        verdict.t = 103.501
        ring[1].t = 103.5 -- a possible eviction alone cannot establish a repeat
        T.falsy(hasLine(Report.lines(db), "score:"))
        ring[1].t = 103.501 -- the retained zone event itself postdates the saved STOP
        T.truthy(hasLine(Report.lines(db), "score:"))
        ring[1].t = 103.5
        ring[3].t = 103.6 -- too late to have logged the first STOP
        T.truthy(hasLine(Report.lines(db), "score:"))
        ring[1].t = 103.25 -- this earlier row rules out eviction again
        T.falsy(hasLine(Report.lines(db), "score:"))
      end
    end)
  end

  T.it("a judgment before a crafting SENT bounds its snapshot too", function()
    local snapshot = { t = 103, spell = CRAFT }
    local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
    local verdict = { t = 103.001, catchUnitAt = 103.001, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH }
    local ring = { { t = 100, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, verdict,
      { t = 103.001, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT }, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    snapshot.t = 103.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    snapshot.stop = { t = 103.5, spell = CRAFT }
    ring[2], ring[3] = ring[3], ring[2]
    verdict.t, verdict.catchUnitAt = 103.501, 103.501
    table.insert(ring, 4, { t = 103.501, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = CRAFT })
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 103.5
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    verdict.t = 103.501
    T.falsy(hasLine(Report.lines(db), "score:")) -- the retained STOP proves visibility
    ring[1] = { t = 103.25, e = "ZONE_CHANGED" }
    T.falsy(hasLine(Report.lines(db), "score:")) -- the first STOP still could not have been evicted
  end)

  T.it("a STOP before a filtered cast cannot hide a later judgment", function()
    local snapshot = { t = 103, spell = CRAFT, stop = { t = 103.5, spell = 7620 } }
    local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
    local verdict = { t = 103.501, catchUnitAt = 103.501, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH }
    local ring = { { t = 102, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, verdict,
      { t = 103.501, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 103 -- tied with the cast, but still earlier than the recorded STOP
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 103.5
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.t = 103.501
    ring[1].t, snapshot.stop.t = 103, 103
    table.insert(ring, 1, { t = 102, e = "ZONE_CHANGED" })
    T.truthy(hasLine(Report.lines(db), "score:")) -- that first STOP can now belong to the cast
    ring[2].spellID = 7731 -- different Fishing rank, Data/FishingSpells.lua
    ring[4].t, verdict.t, verdict.catchUnitAt = 103.001, 103.001, 103.001
    T.falsy(hasLine(Report.lines(db), "score:")) -- only the second STOP can fill this snapshot
    ring[2].spellID = 7620
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].name = "Fishing" -- the saved spell name must agree as well
    T.falsy(hasLine(Report.lines(db), "score:"))
    snapshot.stop.name = "Fishing"
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the first STOP after a retained SENT fills the snapshot before the opening", function()
    local snapshot = { t = 103, spell = 7620, stop = { t = 103.501, spell = 7620 } }
    local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
    local verdict = { t = 103.501, catchUnitAt = 103.501, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH }
    local first = { t = 103.5, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }
    local ring = { { t = 103, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, verdict, first,
      { t = 103.502, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    first.t = 103.501
    T.truthy(hasLine(Report.lines(db), "score:"))
    first.spellID = 7731
    T.falsy(hasLine(Report.lines(db), "score:"))
    first.spellID, first.name = 7620, "Fishing"
    T.falsy(hasLine(Report.lines(db), "score:"))
    snapshot.stop.name = "Fishing"
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    snapshot.spell, first.t = CRAFT, 103.5 -- the crafting SENT was filtered
    snapshot.stop.name, first.name = nil, nil
    T.falsy(hasLine(Report.lines(db), "score:")) -- earlier than the snapshot, later than SENT
    first.t = 103.501
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 1, { t = 103.25, e = "ZONE_CHANGED" })
    first.spellID = 7731
    T.falsy(hasLine(Report.lines(db), "score:")) -- no ambiguity with a STOP strictly after SENT
    first.t = nil
    ring[1].t = 102
    T.falsy(hasLine(Report.lines(db), "score:")) -- the preceding judgment still places that STOP
    ring[1].t = 103.25
    verdict.t, verdict.catchUnitAt = 103, 103
    T.falsy(hasLine(Report.lines(db), "score:")) -- the earlier zone change also places it
    ring[1].t = 102
    T.truthy(hasLine(Report.lines(db), "score:")) -- the STOP could now precede the cast
    verdict.t, verdict.catchUnitAt, first.t = 103.501, 103.501, 103.501
    first.spellID = 7620
    T.truthy(hasLine(Report.lines(db), "score:"))
    snapshot.stop = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a delayed judgment cannot rewind the clock between SENT and STOP", function()
    local snapshot = { t = 103, spell = 7620, stop = { t = 103, spell = 7620 } }
    local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
    local verdict = { t = 103, catchUnitAt = 103, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH }
    local ring = { { t = 103.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, verdict,
      { t = 103.001, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    snapshot.stop.t = 103.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t, snapshot.stop.t = 103, 103
    table.insert(ring, 2, { t = 103.001, e = "ZONE_CHANGED" })
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 103
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a visible Fishing STOP can repeat a filtered secret STOP before the judgment", function()
    local env, ctl, ns = setup()
    local hidden = {}
    env.issecretvalue = function(value) return value == hidden end
    ctl.spells[7620] = "Fishing"
    ctl.clock = 102
    ns.Probe:OnEvent("ZONE_CHANGED")
    ctl.clock = 103
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", CRAFT)
    ctl.clock = 103.5
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", hidden)
    ctl.clock = 103.501
    ns.Probe:OnVerdict(false, { unitAt = ctl.clock, itemID = FISH })
    ns.Probe:SettleEarly()
    ctl.clock = 103.502
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
    ctl.clock, ctl.loot = 104, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 105
    ns.Probe:OnEvent("LOOT_CLOSED")
    local store = cap(env)
    T.eq(store.windows[1].cast.stop.spell, "<secret>")
    T.eq(store.meta.ringDropped.UNIT_SPELLCAST_CHANNEL_STOP, 1)
    T.eq(store.events[#store.events - 2].spellID, 7620)
    T.eq(store.events[#store.events - 3].catchUnitAt, 103.501)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    store.windows[1].cast.stop.spell = 7731 -- Fishing would have been visible
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a judgment before START precedes the channel clock as well as CastPart", function()
    local snapshot = { t = 103, spell = 7620, start = { t = 103.5, spell = 7620 } }
    local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
    w.ev[1].channelSpell, w.ev[1].channelAge = 7620, 0.50146484375
    local verdict = { t = 103.5, catchUnitAt = 103.5, e = "CATCH_UNCONFIRMED", how = "none",
      confirmed = false, itemID = FISH }
    local ring = { { t = 103, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, verdict,
      { t = 103.501, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = 7620 }, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 0.5
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.ev[1].channelAge = 0.50146484375
    verdict.t = 103.499
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained Fishing SENT cannot predate its judgment or snapshot", function()
    local snapshot = { t = 103.001, spell = 7620 }
    local w = window("1.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
    local verdict = { t = 103.001, catchUnitAt = 103.001, e = "CATCH_UNCONFIRMED", how = "none",
      confirmed = false, itemID = FISH }
    local ring = { verdict, { t = 103, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 103
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 103.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an older crafting SENT must still follow the preceding judgment", function()
    local w = window("1.1", 104, { cast = { t = 103.001, spell = CRAFT },
      ev = { ready(104, false, 0), closed(105, 0) } })
    local verdict = { t = 103.001, catchUnitAt = 103.001, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH }
    local ring = { verdict, { t = 103, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT }, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 103.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a delayed judgment cannot rewind a STOP before the opening", function()
    local snapshot = { t = 103, spell = 7620, stop = { t = 103.999, spell = 7620 } }
    local w = window("1.1", 104, { cast = snapshot, ev = { ready(104.001, false, 0), closed(105, 0) } })
    local verdict = { t = 103.999, catchUnitAt = 103.999, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH }
    local ring = { { t = 103, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 104.001, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, verdict, w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 104
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained Fishing SENT places the following judgment in the new login", function()
    local snapshot = { t = 103, spell = 7620, stop = { t = 103.5, spell = 7620 } }
    local w = window("2.1", 104, { cast = snapshot, ev = { ready(104, false, 0), closed(105, 0) } })
    local verdict = { t = 103.501, catchUnitAt = 103.501, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH }
    local sent = { t = 103, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }
    local ring = { sent, verdict, { t = 103.501, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 },
      w.ev[1], w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1], ring[2] = verdict, sent
    T.truthy(hasLine(Report.lines(db), "score:")) -- before SENT the prior login is possible
    ring[1], ring[2] = sent, verdict
    verdict.t = 103.5
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 2, { t = 103.501, e = "ZONE_CHANGED" })
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a STOP tied with an evicted Fishing SENT proves a repeat before the judgment", function()
    local env, ctl, ns = setup()
    local hidden = {}
    env.issecretvalue = function(value) return value == hidden end
    ns.capture.maxEvents = 5
    ctl.spells[7620] = "Fishing"
    ctl.clock = 103
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", hidden)
    ctl.clock = 103.001
    ns.Probe:OnVerdict(false, { unitAt = ctl.clock, itemID = FISH })
    ns.Probe:SettleEarly()
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
    ctl.clock, ctl.loot = 104, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 105
    ns.Probe:OnEvent("LOOT_CLOSED")
    local w, ring = cap(env).windows[1], cap(env).events
    T.eq(w.cast.stop.t, 103)
    T.eq(ring[1].spellID, "<secret>")
    T.eq(ring[2].catchUnitAt, 103.001)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[1].t = nil
    table.insert(ring, 1, { t = 103, catchUnitAt = 103, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH })
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:")) -- at least 103 even without a time
    ring[1].t, ring[1].catchUnitAt = 102, 102
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:")) -- the bound no longer reaches SENT
    table.remove(ring, 1)
    table.remove(ring, 1) -- no surviving proof of a second STOP
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a secret repeat after the judgment proves the crafting SENT was logged", function()
    local env, ctl, ns = setup()
    local hidden = {}
    env.issecretvalue = function(value) return value == hidden end
    ns.capture.maxEvents = 5
    ctl.clock = 100
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
    ctl.clock = 103
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", CRAFT)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", hidden)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", 7620)
    ctl.clock = 103.001
    ns.Probe:OnVerdict(false, { unitAt = ctl.clock, itemID = FISH })
    ns.Probe:SettleEarly()
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", hidden)
    ctl.clock, ctl.loot = 104, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 105
    ns.Probe:OnEvent("LOOT_CLOSED")
    local w, ring = cap(env).windows[1], cap(env).events
    T.eq(w.cast.spell, CRAFT)
    T.eq(w.cast.stop.t, 103)
    T.eq(ring[1].spellID, 7620)
    T.eq(ring[2].catchUnitAt, 103.001)
    T.eq(ring[3].spellID, "<secret>")
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[3].t = nil -- the preceding judgment still places the secret STOP after SENT
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    table.remove(ring, 1)
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  for _, prior in ipairs({ "older", "zone", "cast", "tie" }) do
    T.it("a STOP before capture pauses cannot replace the STOP after the judgment, prior=" .. prior, function()
      local env, ctl, ns = setup()
      ctl.spells[7620] = "Fishing"
      ctl.clock = 102
      if prior == "tie" then
        ctl.clock = 103
      elseif prior == "cast" then
        ctl.clock = 103
        ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7731)
      elseif prior == "zone" then
        ns.Probe:OnEvent("ZONE_CHANGED")
        ctl.clock = 103
      end
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", prior == "cast" and 7731 or 7620)
      ctl.slash("capture off")
      ctl.clock = 103
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 7620)
      ctl.slash("capture on")
      ctl.clock = 104
      ns.Probe:OnVerdict(false, { unitAt = ctl.clock, itemID = FISH })
      ns.Probe:SettleEarly()
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", 7620)
      ctl.clock, ctl.loot = 105, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = 106
      ns.Probe:OnEvent("LOOT_CLOSED")
      local w, ring = cap(env).windows[1], cap(env).events
      T.eq(w.cast.t, 103)
      T.eq(w.cast.stop.t, 104)
      T.eq(ring[1].t, (prior == "cast" or prior == "tie") and 103 or 102)
      T.eq(ring[(prior == "older" or prior == "tie") and 1 or 2].e, "UNIT_SPELLCAST_CHANNEL_STOP")
      T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      w.cast.stop.t = 103.999 -- before the judgment
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    end)
  end

  for _, secret in ipairs({ false, true }) do
    T.it("a saved STOP without its event during a capture pause, secret=" .. tostring(secret), function()
      local env, ctl, ns = setup()
      local hidden = {}
      env.issecretvalue = function(value) return value == hidden end
      ctl.clock = 102
      ns.Probe:OnEvent("ZONE_CHANGED")
      ctl.slash("capture off")
      ctl.clock = 103
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
      ctl.clock = 104
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", secret and hidden or 7620)
      ctl.slash("capture on")
      ctl.clock, ctl.loot = 105, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      ctl.clock = 106
      ns.Probe:OnEvent("LOOT_CLOSED")
      local w = cap(env).windows[1]
      T.eq(w.cast.stop.t, 104)
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "window 1.1"))
      T.truthy(hasLine(lines, secret and "CHANNEL_STOP <secret>" or "CHANNEL_STOP 7620"))
      T.falsy(hasLine(lines, "score:"))
      if secret then
        -- A secret STOP could have been filtered after 40 seconds.
        w.cast.t, cap(env).events[1].t = 64, 63
        T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
        w.cast.t = 64.01 -- even the latest possible Log was still in context
        T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      end
    end)
  end

  T.it("a fixed event before SENT rules out an untimed STOP before a judgment", function()
    local env, ctl, ns = setup()
    ctl.spells[7620] = "Fishing"
    ctl.clock = 101
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
    ctl.clock = 102
    ns.Probe:OnEvent("ZONE_CHANGED")
    ctl.slash("capture off")
    ctl.clock = 103
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 7620)
    ctl.slash("capture on")
    ctl.clock = 104
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", 7620)
    ctl.clock, ctl.loot = 105, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 106
    ns.Probe:OnEvent("LOOT_CLOSED")
    local ring = cap(env).events
    T.eq(ring[2].e, "UNIT_SPELLCAST_CHANNEL_STOP")
    ring[2].t = nil
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[3] = { t = 102, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    -- Leave only the original evidence, as in a pre-W1 capture.
    if ring[4].e == "CAPTURE_RESUMED" then table.remove(ring, 4) end
    ring[4].t = 104.001
    table.insert(ring, 4, { t = 104.001, catchUnitAt = 104.001, e = "CATCH_UNCONFIRMED",
      how = "none", confirmed = false, itemID = FISH })
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[3].catchUnitAt = 102 -- delayed filing cannot rule out a STOP at 104
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("an earlier SENT rules out STOP eviction even when the timestamps tie", function()
    local env, ctl, ns = setup()
    ctl.clock = 102
    ns.Probe:OnEvent("ZONE_CHANGED")
    ctl.clock = 103
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7731)
    ctl.slash("capture off")
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 7620)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", 7620)
    ctl.slash("capture on")
    ctl.clock, ctl.loot = 105, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 106
    ns.Probe:OnEvent("LOOT_CLOSED")
    local w, ring = cap(env).windows[1], cap(env).events
    T.eq(ring[2].spellID, 7731)
    T.eq(w.cast.stop.t, ring[2].t)
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    table.remove(ring, 1) -- the other rank alone proves this SENT came first
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    table.remove(ring, 1) -- both could have left the ring
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("the intact read suffix survives an older bad row but cannot cross a hole", function()
    local a = window("1.1", 101, { ended = "timeout", closes = 0, ev = {
      ready(101, false, 0), ready(101.001, false, 0) } })
    local r = { t = 226, itemID = FISH, count = 1 }
    local b = window("1.2", 222, { cast = a.cast, ev = {
      ready(222, false, 0), chat(r), closed(227, 0) }, receipts = { r } })
    local events = { false, ready(101.001, false, 0), a.ev[2], b.ev[1], b.ev[2], b.ev[3] }
    local db = { schema = 1, capture = { windows = { a, b }, events = events } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(events, 1, ready(98, false, 0))
    events[2] = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    events[4] = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, kind in ipairs({ "LOOT_OPENED", "LOOT_READY" }) do
    T.it("a bag event mislabeled " .. kind .. " must not shift earlier reads", function()
      local a = window("1.1", 100, { closes = 0, ended = "timeout", ev = {
        ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" }, ready(100.001, false, 0),
        { t = 100.002, e = "BAG_UPDATE_DELAYED" } } })
      local extra = { t = 100.002, e = kind, n = 0 }
      if kind == "LOOT_OPENED" then extra.slots = {} end
      local events = { ready(90, false, 0), a.ev[2], a.ev[3], a.ev[4], extra, a.ev[4] }
      local db = { schema = 1, capture = { windows = { a }, events = events } }
      T.truthy(hasLine(Report.lines(db), "score:"))
      events[1], events[5], events[6] = ready(100.001, false, 0), nil, nil
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("an extra slot list without a read count cannot shift earlier timestamps", function()
    local a = window("1.1", 100, { closes = 0, ended = "timeout", ev = {
      ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" }, ready(100.001, false, 0),
      { t = 100.002, e = "BAG_UPDATE_DELAYED" } } })
    local extra = { t = 100.002, e = "LOOT_READY", slots = {} }
    local events = { ready(90, false, 0), a.ev[2], a.ev[3], a.ev[4], extra, a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = events } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    extra.n = 1
    T.truthy(hasLine(Report.lines(db), "score:"))
    events[1], events[5], events[6] = ready(100.001, false, 0), nil, nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a renamed read cannot borrow the preceding session's clock", function()
    local a = window("2.1", 100, { closes = 0, ended = "timeout", ev = {
      ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } })
    local renamed = ready(100, false, 0)
    renamed.e = "BAG_UPDATE_DELAYED"
    local events = { ready(100.001, false, 0), renamed, a.ev[2] }
    local db = { schema = 1, capture = { windows = { a }, events = events } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    events[2] = a.ev[2]
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a duplicated read cannot shift a timestamp across an intervening bag event", function()
    local a = window("1.1", 100, { closes = 0, ended = "timeout", ev = {
      ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" }, ready(100.001, false, 0) } })
    local ring = { ready(90, false, 0), a.ev[2], a.ev[3], ready(100.001, false, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1], ring[4] = ready(100.001, false, 0), nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a duplicated final read cannot shift equal reads across a different event kind", function()
    local a = window("1.1", 99, { closes = 0, ended = "timeout", ev = {
      ready(99, false, 0), ready(100, false, 0), ready(100, false, 0) } })
    a.ev[1].e = "LOOT_OPENED"
    local ring = { a.ev[1], a.ev[2], ready(100.001, false, 0), ready(100.001, false, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2], ring[4] = ready(100.001, false, 0), nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an extra compatible read at the oldest boundary makes the run ambiguous", function()
    local a = window("1.1", 100, { closes = 0, ended = "timeout", ev = {
      ready(100, false, 0), ready(100, false, 0) } })
    local events = { a.ev[1], ready(100.001, false, 0), ready(100.001, false, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = events } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    events[1] = ready(90, false, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a secret count cannot legitimize an extra read with recorded slots", function()
    local a = window("1.1", 100, { closes = 0, ended = "timeout", ev = {
      ready(100, false, 0), ready(100, false, 0) } })
    local extra = ready(100.001, false, 1, FISH)
    extra.n = "<secret>"
    local events = { ready(90, false, 0), ready(100.001, false, 0), extra }
    local db = { schema = 1, capture = { windows = { a }, events = events } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    extra.slots = {}
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  -- The default cast in each synthetic window would require an
  -- additional SENT, evicting the very prefix under test.
  local function fillReadLog(ws, ring)
    for _, w in ipairs(ws) do w.cast = nil end
    local first = tonumber(ws[#ws].id:match("%.(%d+)$")) - #ws
    for i = #ws + 1, 400 do
      local t = 200 * i
      ws[i] = window("2." .. (i + first), t, { ended = "timeout", closes = 0, ev = { ready(t, false, 0) } })
      ws[i].cast = nil
      ring[#ring + 1] = ws[i].ev[1]
    end
    local needed = #ring
    for _, w in ipairs(ws) do
      if w.cast then needed = needed + 1 end
    end
    T.truthy(needed <= 600, "retaining the prefix needs " .. needed .. " events")
  end

  T.it("an older compatible read cannot displace the next distinct read in a full buffer", function()
    local ws, ring = {}, { ready(100, false, 0) }
    local a = window("2.1", 100, { ended = "timeout", closes = 0, ev = {
      ready(100, false, 0), ready(101, false, 0), { t = 101, e = "BAG_UPDATE_DELAYED" } } })
    ws[1] = a
    ring[2], ring[3], ring[4] = a.ev[1], ready(101.001, false, 0), a.ev[3]
    fillReadLog(ws, ring)
    local db = { schema = 1, capture = { windows = ws, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 101
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a duplicated final read can hide the oldest read's eviction", function()
    local a = window("1.1", 99, { closes = 0, ended = "timeout", ev = {
      ready(99, false, 0), ready(100, false, 0), ready(100, false, 0) } })
    local ring = { ready(100, false, 0), ready(100.001, false, 0), ready(100.001, false, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a lost read cannot borrow the timestamp before an older session's close", function()
    local a = window("2.1", 100, { ended = "timeout", closes = 0,
      ev = { ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } })
    local ring = { ready(100.001, false, 0), closed(100.001, 0), a.ev[2] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    for _, kind in ipairs({ "CATCH_CONFIRMED", "CATCH_UNCONFIRMED" }) do
      ring[2] = { t = 100.001, e = kind, how = "none" }
      T.falsy(hasLine(Report.lines(db), "score:"))
    end
  end)

  T.it("a close separates the evicted read from the first retained timestamp", function()
    local ws = { window("2.1", 100, { ended = "timeout", closes = 0,
      ev = { ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } }) }
    local ring = { ready(100, false, 0), closed(100, 0), ready(100.001, false, 0), ws[1].ev[2] }
    fillReadLog(ws, ring)
    local db = { schema = 1, capture = { windows = ws, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 2, ws[1].ev[2])
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 2)
    local latestWindow, latestRead = ws[400], ring[#ring]
    ws[400], ring[#ring] = nil, nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    ws[400], ring[#ring + 1] = latestWindow, latestRead
    -- With no duplicate, a compatible read can simply be evicted.
    ring[2] = { t = 100, e = "CATCH_CONFIRMED", how = "none" }
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- Without eviction, that same extra read is ambiguous.
    ws[400], ring[#ring] = nil, nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a split cannot borrow a read followed by an extra SENT", function()
    local sent = { t = 100, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
    local a = window("2.1", 100, { ended = "next", closes = 0, ev = { ready(100, false, 0), sent } })
    local b = window("2.2", 106, { ev = { ready(106, false, 0), closed(107, 0) } })
    local ring = { ready(100.001, false, 0), sent, sent, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"), showLines(Report.lines(db)))
    ring[3] = { t = 100, e = "CATCH_UNCONFIRMED", how = "none" }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 100
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeated read and bag pair cannot shift the previous read", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = {
      ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" },
      ready(100.001, false, 0), { t = 100.001, e = "BAG_UPDATE_DELAYED" } } })
    local ring = { a.ev[1], a.ev[2], a.ev[3], a.ev[4], a.ev[3], a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2] = closed(100, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted read with a different bag cannot stand in for a lost read", function()
    local a = window("2.1", 100, { ended = "timeout", closes = 0, ev = {
      ready(100, false, 0), { t = 100, e = "ITEM_PUSH", bag = 1 } } })
    local ring = { ready(100.001, false, 0), { t = 100.001, e = "ITEM_PUSH", bag = 2 } }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].bag = 1
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a duplicated READY and OPENED pair cannot shift an earlier pair", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = {
      ready(100, false, 0), ready(100, false, 0), ready(100.001, false, 0), ready(100.001, false, 0) } })
    a.ev[2].e, a.ev[4].e = "LOOT_OPENED", "LOOT_OPENED"
    local ring = { a.ev[1], a.ev[2], a.ev[3], a.ev[4], a.ev[3], a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1] = ready(90, false, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an equal first timestamp can precede a shifted second sample", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = {
      ready(100, false, 0), ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } })
    local extra = ready(100.001, false, 0)
    a.ev[2].e, extra.e = "LOOT_OPENED", "LOOT_OPENED"
    local ring = { a.ev[1], a.ev[2], a.ev[1], extra, a.ev[3] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1] = ready(90, false, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted prefix with a different second read cannot shift a full log", function()
    local ws = { window("2.1", 100, { ended = "timeout", closes = 0,
      ev = { ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } }) }
    local ring = { ready(100, false, 0), ready(101, false, 0), closed(101, 0), ready(100.001, false, 0), ws[1].ev[2] }
    ring[2].e = "LOOT_OPENED"
    fillReadLog(ws, ring)
    local db = { schema = 1, capture = { windows = ws, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ws[400], ring[#ring] = nil, nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[4].t = 100
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("activity after timeout does not rule out a duplicate in the next session", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = {
      ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } })
    local b = window("2.1", 100.001, { ended = "timeout", closes = 0, ev = {
      ready(100.001, false, 0), { t = 100.001, e = "BAG_UPDATE_DELAYED" } } })
    b.cast = nil
    local ring = { a.ev[1], a.ev[2], { t = 230, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2], b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 220.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- At capacity the older prefix may instead have been evicted.
    -- Do not use it to forgive a contradictory timestamp.
    fillReadLog(db.capture.windows, ring)
    T.falsy(hasLine(Report.lines(db), "score:"))
    db.capture.windows[400], ring[#ring] = nil, nil
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 101
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the suffix guard stops at a renamed read that retained its slot list", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0,
      ev = { ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } })
    local renamed = ready(100.001, false, 0)
    renamed.e = "ZONE_CHANGED"
    local ring = { ready(100.001, false, 0), a.ev[2], renamed }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3] = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted READY cannot displace a retained READY followed by OPENED", function()
    local a = window("2.1", 101, { ended = "timeout", closes = 0, ev = {
      ready(101, false, 0), ready(101.001, false, 0) } })
    a.ev[2].e = "LOOT_OPENED"
    local r = { t = 226, itemID = FISH, count = 1 }
    local b = window("2.2", 222, { ev = { ready(222, false, 0), chat(r), closed(227, 0) }, receipts = { r } })
    local ws, ring = { a, b }, { ready(101, false, 0), ready(101.001, false, 0), a.ev[2], b.ev[1], b.ev[2], b.ev[3] }
    fillReadLog(ws, ring)
    local db = { schema = 1, capture = { windows = ws, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[2].e = "LOOT_READY"
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[2].e = "LOOT_OPENED"
    local older = ready(101.002, false, 0)
    older.e = "LOOT_OPENED"
    table.insert(ring, 2, older)
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the next login can record SENT before duplicating a read on a reset clock", function()
    local a = window("1.1", 100, { ended = "timeout", closes = 0, ev = {
      ready(100, false, 0), { t = 100, e = "BAG_UPDATE_DELAYED" } } })
    local b = window("2.1", 100.001, { ended = "timeout", closes = 0, ev = {
      ready(100.001, false, 0), { t = 100.001, e = "BAG_UPDATE_DELAYED" } } })
    local sent = { t = b.cast.t, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" }
    local ring = { a.ev[1], a.ev[2], sent, b.ev[1], b.ev[2], b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 101
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("uses the matching general log between the close and its last clock read", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local reads = 0
    ctl.api("GetTime", function()
      reads = reads + 1
      return reads <= 2 and 1010 or 1010.001
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.api("GetTime", function() return ctl.clock end)
    ctl.clock = 1014
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1015
    ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    local store = cap(env)
    local a, ring = store.windows[1], store.events
    T.eq(a.ev[2].t, 1010)
    T.eq(ring[2].t, 1010.001)
    T.eq(#a.receipts, 1)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    a.receipts[1] = nil
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    -- The surviving close still bounds copies at the split
    -- even when the opening read has left the ring.
    store.events = { ring[2], ring[3], ring[4] }
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    -- A shorter ring can no longer establish the close's precise time.
    store.events = { ring[3], ring[4] }
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    -- Another close with the same timestamp but different payload
    -- must not be used as the missing sample.
    store.events = ring
    ring[2].n = 1
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("retains a matched close after an older ring mismatch", function()
    local a = window("1.1", 1006, { nextAt = 1014, ev = { ready(1006, false, 0), closed(1010, 0) } })
    local r = { t = 1015, itemID = FISH, count = 1 }
    local b = window("1.2", 1014, { cast = a.cast, ev = { ready(1014, false, 0), chat(r), closed(1016, 0) }, receipts = { r } })
    local db = { schema = 1, capture = { windows = { a, b }, events = {
      ready(998, false, 0), closed(1010.001, 0), ready(1014, false, 0), chat(r), closed(1016, 0) } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("joins an exact two-second repeat after a close with a later ring timestamp", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 8.0095, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    local n = 0
    ctl.api("GetTime", function()
      n = n + 1
      return n <= 2 and 10.009 or 10.0095
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.api("GetTime", function() return 11 end)
    ns.Probe:OnEvent("LOOT_READY")
    local store = cap(env)
    local w = store.windows[1]
    T.eq(w.ended, "next")
    T.eq(w.ev[2].t, 10.009)
    T.eq(store.events[2].t, 10.010)
    T.eq(w.ev[3].t, 10.010)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  for _, ending in ipairs({ "tail", "active" }) do
    T.it("a bracketed close bounds the repeat in a window ending " .. ending, function()
      local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(102, 0), ready(102.001, false, 0) } })
      if ending == "active" then a.ended = nil end
      local events = { a.ev[1], closed(102.001, 0), a.ev[3] }
      local db = { schema = 1, capture = { windows = { a }, events = events } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      events[2].t = 102
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("matches the last active close forward from a read before tail expiry", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    local b = window("1.2", 1015, { cast = a.cast, ev = { ready(1015, false, 0), closed(1016, 0) } })
    local events = { a.ev[1], closed(1010.001, 0), closed(1015, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = events } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    events[2].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an orphan close at login cannot hide earlier paired timestamps", function()
    local a = window("1.1", 1006, { nextAt = 1014, ev = { ready(1006, false, 0), closed(1010, 0) } })
    local r = { t = 1015, itemID = FISH, count = 1 }
    local b = window("1.2", 1014, { cast = a.cast, ev = { ready(1014, false, 0), chat(r) }, receipts = { r }, closes = 0 })
    b.ended = nil
    local c = window("2.1", 10, { ev = { ready(10, false, 0), closed(11, 0) } })
    local db = { schema = 1, capture = { windows = { a, b, c }, events = {
      a.ev[1], closed(1010.001, 0), b.ev[1], b.ev[2], closed(9, 0), c.ev[1], c.ev[2] } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the close before a two-second rejoin bounds the previous receipt cutoff", function()
    local a = window("1.1", 7, { nextAt = 8.009, closes = 0, ev = { ready(7, false, 1, JUNK, "C0FFEE") } })
    local r = { t = 13.009, itemID = FISH, count = 1 }
    local b = window("1.2", 8.009, { closes = 2, receipts = { r }, ev = {
      ready(8.009, false, 1, FISH, "0BEEF1"), closed(10.009, 0), ready(10.010, false, 0), chat(r), closed(14, 0) } })
    a.cast, b.cast = nil, nil
    local ring = { b.ev[1], closed(10.010, 0), b.ev[3], b.ev[4], b.ev[5] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.receipts, ring[2].t = {}, 10.009
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the paired close bounds an unlogged SENT in the tail", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    local b = window("1.2", 1021, { ev = { ready(1021, false, 0), closed(1022, 0) } })
    local ring = { a.ev[1], closed(1010.001, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.cast.t = 1015.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a mismatched read cannot erase the recorded tail close that followed it", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    local b = window("1.2", 1015, { cast = a.cast, ev = { ready(1015, false, 0), closed(1016, 0) } })
    local ring = { ready(998, false, 0), closed(1010.001, 0), closed(1015, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 2)
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an unrelated close mismatch keeps the matched close before a rejoin", function()
    local a = window("1.1", 100, { nextAt = 104, closes = 2, ev = {
      ready(100, false, 0), closed(102, 0), ready(102.001, false, 0), closed(103, 0) } })
    local b = window("1.2", 104, { cast = a.cast, ev = { ready(104, false, 0), closed(105, 0) } })
    local ring = { a.ev[1], closed(102.001, 0), a.ev[3], closed(103, 1), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 102
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a mismatched successor read keeps the paired closes between earlier reads", function()
    local a = window("1.1", 100, { nextAt = 104, closes = 2, ev = {
      ready(100, false, 0), closed(102, 0), ready(102.001, false, 0), closed(103, 0) } })
    local b = window("1.2", 104, { cast = a.cast, ev = { ready(104, false, 0), closed(105, 0) } })
    local ring = { a.ev[1], closed(102.001, 0), a.ev[3], a.ev[4], ready(104, false, 0), b.ev[2] }
    ring[5].autoLoot = false
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 102
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a mismatched read still identifies the closes before a login", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0), { t = 1010, e = "ZONE_CHANGED" } } })
    local ring = { ready(1006, false, 0), closed(1010.001, 0), a.ev[3] }
    ring[1].autoLoot = false
    local db = { schema = 1, capture = { windows = { a }, sessions = 2, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a duplicated final read and close can shift both timestamps", function()
    local a = window("1.1", 100, { closes = 2, ev = {
      ready(100, false, 0), closed(100, 0), ready(100, false, 0), closed(100.001, 0) } })
    local ring = { a.ev[1], a.ev[2], ready(100.001, false, 0), a.ev[4], ready(100.001, false, 0), a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1] = ready(90, false, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a surplus close cannot overwrite the first of two close samples", function()
    local a = window("1.1", 1009, { closes = 2, ev = {
      ready(1009, false, 0), closed(1010, 0), closed(1010, 0), ready(1010.002, false, 0) } })
    local ring = { a.ev[1], a.ev[2], closed(1010.001, 0), closed(1010.001, 0), a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 2)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed bag before a duplicated close still permits the earlier interval", function()
    local a = window("1.1", 100, { closes = 2, ev = {
      ready(100, false, 0), { t = 100, e = "ITEM_PUSH", bag = 1 }, closed(100, 0),
      ready(100, false, 0), { t = 100, e = "ITEM_PUSH", bag = 2 }, closed(100.001, 0) } })
    local e = a.ev
    local ring = { e[1], e[2], e[3], e[4], e[5], e[6], e[4], e[5], e[6] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2] = { t = 100, e = "ITEM_PUSH", bag = 3 }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a mismatched read in a duplicated block keeps its position", function()
    local a = window("1.1", 100, { closes = 2, ev = {
      ready(100, false, 0), closed(100, 0), ready(100, false, 0),
      ready(100, false, 0), closed(100.001, 0), ready(100.010, false, 0) } })
    local e = a.ev
    local ring = { e[1], e[2], e[3], e[4], e[5], e[6], e[4], e[5], e[6] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2] = closed(100.001, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a copied receipt cannot arrive more than one clock read past the ring close and tail", function()
    local a = window("1.1", 1006, { nextAt = 1014, ev = { ready(1006, false, 0), closed(1010.001, 0) } })
    local r = { t = 1015.003, itemID = FISH, count = 1 }
    local b = window("1.2", 1014, { cast = a.cast, ev = { ready(1014, false, 0), chat(r), closed(1016, 0) }, receipts = { r } })
    a.receipts[1] = r
    local ring = { a.ev[1], closed(1010.001, 0), b.ev[1], b.ev[2], b.ev[3] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1010.002
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an uninterrupted channel bounds the earlier receipt at a paired close", function()
    local a = window("1.1", 7.009, { nextAt = 8.009, closes = 0, ev = { ready(7.009, false, 1, JUNK, "C0FFEE") } })
    local r = { t = 13.009, itemID = FISH, count = 1 }
    local b = window("1.2", 8.009, { closes = 2, receipts = { r }, ev = {
      ready(8.009, false, 1, FISH, "0BEEF1"), closed(9.009, 0), ready(9.010, false, 0), chat(r), closed(14, 0) } })
    a.cast, b.cast = nil, nil
    a.ev[1].channelAge, a.ev[1].channelSpell = 1, FISHING
    b.ev[1].channelAge, b.ev[1].channelSpell = 2, FISHING
    b.ev[3].channelAge, b.ev[3].channelSpell = 3, FISHING
    local ring = { b.ev[1], closed(9.010, 0), b.ev[3], b.ev[4], b.ev[5] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    a.receipts[1] = r
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.receipts[1] = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 9.009
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a duplicated two-read block retains positions through a mismatched bag", function()
    local a = window("1.1", 100, { closes = 3, ev = {
      ready(100, false, 0), { t = 100, e = "ITEM_PUSH", bag = 1 }, closed(100, 0),
      ready(100, false, 0), { t = 100, e = "ITEM_PUSH", bag = 2 }, closed(100, 0),
      ready(100, false, 0), { t = 100, e = "ITEM_PUSH", bag = 2 }, closed(100.001, 0) } })
    local e, ring = a.ev, {}
    for i = 1, #e do ring[#ring + 1] = e[i] end
    for i = 4, #e do ring[#ring + 1] = e[i] end
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2] = { t = 100, e = "ITEM_PUSH", bag = 3 }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("matches the surviving closes of a still active window", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    a.ended = nil
    local events = { closed(1010.001, 0), closed(1010.001, 0) }
    local db = { schema = 1, capture = { windows = { a }, sessions = 1, events = events } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(events, 1)
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted first read leaves the close before a logged rejoin in its session", function()
    local a = window("1.1", 1006, { closes = 2, ev = {
      ready(1006, false, 0), closed(1007, 0), ready(1007, false, 0), closed(1008, 0) } })
    local events = { closed(1007.001, 0), a.ev[3], a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = events, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    events[1].t = 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a damaged final close keeps its position after the read is evicted", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    a.ended = nil
    local ring = { closed(1010.001, 0), closed(nil, 0) }
    local db = { schema = 1, capture = { windows = { a }, sessions = 1, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a damaged older row cannot hide a surviving close before a rejoin", function()
    local a = window("1.1", 100, { ev = { ready(100, false, 0), closed(102, 0), ready(102.001, false, 0) } })
    local ring = { false, closed(102.001, 0), a.ev[3] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 102
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted read cannot let a duplicate close shift an earlier close, active", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    a.ended = nil
    local ring = { closed(1010, 0), closed(1010.001, 0), closed(1010.001, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("identical openings across logins cannot shift two genuine closes", function()
    local a = window("1.1", 99, { closes = 2, ev = { ready(99, false, 0), closed(100, 0), closed(100, 0) } })
    local b = window("2.1", 100, { closes = 2, ev = { ready(100, false, 0), closed(100, 0), closed(100, 0) } })
    local c = window("3.1", 100, { closes = 2, ev = { ready(100, false, 0), closed(100, 0), closed(100.001, 0) } })
    a.cast, b.cast, c.cast = nil, nil, nil
    a.ended, b.ended = nil, nil
    local ring = { closed(100, 0), closed(100, 0), ready(100, false, 0), closed(100.001, 0),
      closed(100.001, 0), ready(100, false, 0), closed(100.001, 0), closed(100.001, 0) }
    local db = { schema = 1, capture = { windows = { a, b, c }, events = ring, sessions = 3 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.ev[3].t = 100.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a stray close cannot displace a genuine pair with a different second close", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 5
    ctl.loot = { isFishing = false, slots = {} }
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    ctl.advance(1)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local ring = cap(env).events
    T.eq(ring[1].e, "LOOT_CLOSED")
    T.eq(ring[2].e, "LOOT_READY")
    T.eq(ring[4].e, "LOOT_READY")
    T.eq(ring[5].t, 1001)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[3].t = 1000.001 -- cannot precede the second READY
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a surviving close still bounds the repeat after its opening is evicted", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 3
    ctl.loot = { isFishing = false, slots = {} }
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    ctl.advance(1)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local ring = cap(env).events
    T.eq(ring[1].e, "LOOT_CLOSED")
    T.eq(ring[3].t, 1001)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[1].t = 1000.001 -- cannot precede the second READY
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a matching tail close can survive the preceding read", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    local b = window("1.2", 1015, { cast = a.cast, ev = { ready(1015, false, 0), closed(1016, 0) } })
    local events = { closed(1010.001, 0), closed(1015, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = events } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(events, 1)
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("cannot match an orphan close across a login that has no windows", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0), { t = 1010, e = "ZONE_CHANGED" } } })
    local db = { schema = 1, capture = { windows = { a }, sessions = 2, events = { closed(1010.001, 0), { t = 1010, e = "ZONE_CHANGED" } } } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.ended = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
    db.capture.sessions = 1
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ended = "tail"
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted read cannot let a duplicate close shift an earlier close, tail", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    local ring = { closed(1010, 0), closed(1010.001, 0), closed(1010.001, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a duplicated close cannot cross a surviving bag update after eviction", function()
    local a = window("1.1", 1006, { closes = 2, ev = {
      ready(1006, false, 0), closed(1010, 0), { t = 1010, e = "BAG_UPDATE_DELAYED" }, closed(1010, 0) } })
    local ring = { a.ev[3], closed(1010.001, 0), closed(1010.001, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1], ring[2] = ring[2], ring[1]
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an unrelated final close cannot hide the contradiction between the preceding pair", function()
    local a = window("1.1", 1006, { closes = 3, ev = {
      ready(1006, false, 0), closed(1009, 0), closed(1010, 0), closed(1010, 0) } })
    local ring = { closed(1010.001, 0), closed(1010.001, 0), closed(1016, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 2, { t = 1009, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH })
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 3, { t = 1009, e = "CATCH_CONFIRMED", how = "none", confirmed = true, itemID = FISH })
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[5].t = 1011 -- still incompatible with every recorded close
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1010
    T.falsy(hasLine(Report.lines(db), "score:")) -- the verdicts still predate the first close
    ring[2].catchUnitAt, ring[3].catchUnitAt = 1009, 1009 -- both can be deferred
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later verdict also follows a matched close across unrelated events", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    local verdict = { t = 1010, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { closed(1010.001, 0), { t = 1016, e = "ZONE_CHANGED" }, verdict }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = verdict.t
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt, verdict.t = nil, 1010.001
    T.truthy(hasLine(Report.lines(db), "score:")) -- only the unmatched row is later
    table.insert(ring, 3, { t = 1010, e = "CATCH_CONFIRMED", how = "none", confirmed = true, itemID = FISH })
    T.falsy(hasLine(Report.lines(db), "score:")) -- the earlier bound survives
  end)

  for _, opening in ipairs({ false, true }) do
    T.it("an immediate verdict follows the active close, retained read=" .. tostring(opening), function()
      local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
      a.ended = nil
      local verdict = { t = 1010, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      local ring = { closed(1010.001, 0), verdict }
      if opening then table.insert(ring, 1, a.ev[1]) end
      local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = verdict.t
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt, verdict.t = nil, 1010.001
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a missing rejoin time cannot hide a judgment preceding the first close", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1007, 0),
      ready(1007.5, false, 0), closed(1008, 0) } })
    local verdict = { t = 1006.999, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local rejoin = ready(1007.5, false, 0)
    rejoin.t = nil
    local ring = { a.ev[2], rejoin, verdict, a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = verdict.t
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt, verdict.t = nil, 1007.5
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a real post-expiry close and zone change cannot shift the active pair", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 6
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("ZONE_CHANGED")
    local reads = 0
    ctl.api("GetTime", function()
      reads = reads + 1
      return reads <= 2 and 1010 or 1010.001
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.api("GetTime", function() return ctl.clock end)
    ctl.clock = 1015.001
    ns.Probe:OnEvent("ZONE_CHANGED")
    ctl.clock = 1015.002
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("ZONE_CHANGED")
    local w, ring = cap(env).windows[1], cap(env).events
    T.eq(w.ended, "tail")
    T.eq(w.closes, 2)
    T.eq(w.ev[5].t, 1015.001)
    T.eq(#ring, 6)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[1].t = 1010.001 -- cannot precede the active zone change
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    -- Also exercise the same history after two more evictions.
    table.remove(ring, 1)
    table.remove(ring, 1)
    T.deepEq(names(ring), { "LOOT_CLOSED", "ZONE_CHANGED", "LOOT_CLOSED", "ZONE_CHANGED" })
    T.eq(ring[1].t, 1010.001)
    T.eq(ring[3].t, 1015.002)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    w.ev[5].t, ring[2].t = 1010, 1010
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[1].t = 1010
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a damaged post-expiry time cannot force the genuine last close onto its predecessor", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 2
    ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    local reads = 0
    ctl.api("GetTime", function()
      reads = reads + 1
      return reads <= 2 and 1010 or 1010.001
    end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.api("GetTime", function() return 1016 end)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local ring = cap(env).events
    T.eq(ring[1].t, 1010.001)
    T.eq(ring[2].t, 1016)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[2].t = 1011
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("the remaining bag cannot be logged later than the next zone change", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0),
      { t = 1011, e = "BAG_UPDATE_DELAYED" }, { t = 1011, e = "ZONE_CHANGED" } } })
    local ring = { { t = 1011.001, e = "BAG_UPDATE_DELAYED" }, a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, sessions = 1, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1011
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted opening still orders the final bag against the next window", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0),
      { t = 1015, e = "BAG_UPDATE_DELAYED" } } })
    local b = window("1.2", 1015, { cast = a.cast, ev = { ready(1015, false, 0), closed(1016, 0) } })
    local ring = { closed(1010, 0), { t = 1015.001, e = "BAG_UPDATE_DELAYED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, "window 1.1"))
    T.truthy(hasLine(lines, "window 1.2"))
    table.remove(ring, 1)
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1015
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, kept in ipairs({ true, false }) do
    T.it("bag order survives a rejoin with opening retained=" .. tostring(kept), function()
      local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1011, e = "BAG_UPDATE_DELAYED" }, { t = 1011, e = "ZONE_CHANGED" } } })
      local ring = { { t = 1011.001, e = "BAG_UPDATE_DELAYED" }, a.ev[5] }
      if kept then
        for j = 3, 1, -1 do table.insert(ring, 1, a.ev[j]) end
      end
      local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[#ring - 1].t = 1011
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("no paired event can be later than the following opening after eviction", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0),
      { t = 1015, e = "BAG_UPDATE_DELAYED" }, { t = 1015, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1015, { cast = a.cast, ev = { ready(1015, false, 0), closed(1016, 0) } })
    local ring = { { t = 1015.001, e = "BAG_UPDATE_DELAYED" }, { t = 1015.001, e = "ZONE_CHANGED" },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1015
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 2)
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1015
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  -- At expiry the same two events might have occurred a second time.
  -- A spell that allows Probe to log them does not establish a repeat.
  for _, name in ipairs({ "BAG_UPDATE_DELAYED", "ITEM_PUSH" }) do
    T.it("a matching " .. name .. " at expiry cannot invert the recorded order", function()
      local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1014.999, e = name }, { t = 1014.999, e = "ZONE_CHANGED" } } })
      local b = window("1.2", 1016, { ev = { ready(1016, false, 0), closed(1017, 0) } })
      a.cast, b.cast = nil, nil
      local ring = { { t = 1015, e = name }, { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
      local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"))
      T.truthy(hasLine(lines, "window 1.1"))
      T.truthy(hasLine(lines, "window 1.2"))
      ring[1].t = 1014.999
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, c in ipairs({
    { "secret spell", "UNIT_SPELLCAST_SUCCEEDED", "<secret>" },
    { "expired cast", "BAG_UPDATE_DELAYED", nil, 974.999 },
  }) do
    T.it("a possible second sequence cannot resolve timing for " .. c[1], function()
      local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1014.999, e = c[2], spellID = c[3] }, { t = 1014.999, e = "ZONE_CHANGED" } } })
      local b = window("1.2", 1016, { ev = { ready(1016, false, 0), closed(1017, 0) } })
      a.cast = c[4] and { spell = 7620, name = "Fishing", t = c[4] }
      b.cast = a.cast
      local ring = { { t = 1015, e = c[2], spellID = c[3] }, { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
      local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      if a.cast then
        a.cast.t = 975
      else
        a.ev[4].spellID, ring[1].spellID = 7620, 7620 -- Data/FishingSpells.lua
      end
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("the spell cast in the window cannot resolve a contradictory bag timestamp", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
      { t = 1011, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT },
      { t = 1014.999, e = "BAG_UPDATE_DELAYED" }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    a.cast = nil
    local b = window("1.2", 1016, { cast = { t = 1011, spell = CRAFT },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "BAG_UPDATE_DELAYED" }, { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[4].spellID, b.cast.spell = 7620, 7620 -- Data/FishingSpells.lua
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained SENT cannot follow expiry if the next snapshot predates expiry", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
      { t = 1014.999, e = "ZONE_CHANGED" }, { t = 1014.999, e = "UNIT_SPELLCAST_SENT", spellID = 7620 } } })
    local b = window("1.2", 1016, { cast = { t = 1014.999, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.ev[5].t = 1015 -- the paired zone must still precede the retained cast
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1014.999
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a previous cast cannot explain contradictory times after a split", function()
    local first = window("1.1", 1006, { nextAt = 1009, closes = 0,
      ev = { ready(1006, false, 0), { t = 1007, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT } } })
    first.cast = nil
    local a = window("1.2", 1009, { cast = { t = 1007, spell = CRAFT },
      ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1014.999, e = "BAG_UPDATE_DELAYED" }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.3", 1016, { cast = a.cast, ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "BAG_UPDATE_DELAYED" }, { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { first, a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    first.cast = { t = 1000, spell = 7620 }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later cast does not establish a second bag and zone sequence", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
      { t = 1014.999, e = "BAG_UPDATE_DELAYED" }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    a.cast = nil
    local b = window("1.2", 1016, { cast = { t = 1015.5, spell = CRAFT },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "BAG_UPDATE_DELAYED" }, { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 3, { t = 1015.5, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT })
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the following channel age places a retained START before expiry", function()
    local a = window("1.1", 1009, { cast = { t = 1000, spell = 7620, start = { t = 1014.999, spell = 7620 } },
      ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1014.999, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = 7620 }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1016, { cast = a.cast, ev = { ready(1016, false, 0), closed(1017, 0) } })
    b.ev[1].channelAge, b.ev[1].channelSpell = 1.00146484375, 7620
    local ring = { { t = 1015, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = 7620 },
      { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1014.999
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an inherited cast does not establish a second bag and zone sequence", function()
    local first = window("1.1", 1000, { ev = { ready(1000, false, 0),
      { t = 1002, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT }, closed(1003, 0) } })
    first.cast = nil
    local a = window("1.2", 1009, { cast = { t = 1002, spell = CRAFT },
      ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1014.999, e = "BAG_UPDATE_DELAYED" }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.3", 1016, { cast = a.cast, ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "BAG_UPDATE_DELAYED" }, { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { first, a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.cast.t = 1008.5
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a gap SENT has to follow the final logged event", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT },
      { t = 1015.001, e = "BAG_UPDATE_DELAYED" }, { t = 1015.001, e = "ZONE_CHANGED" } } })
    a.cast = nil
    local b = window("1.2", 1016, { cast = { t = 1015, spell = CRAFT },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015.002, e = "BAG_UPDATE_DELAYED" }, { t = 1015.002, e = "ZONE_CHANGED" },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1015.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeat read can place the previous window's START before expiry", function()
    local a = window("1.1", 1009, { cast = { t = 1000, spell = 7620, start = { t = 1014.999, spell = 7620 } },
      ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1014.999, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = 7620 }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1016, { cast = a.cast,
      ev = { ready(1016, false, 0), ready(1016.5, false, 0), closed(1017, 0) } })
    b.ev[1].channelAge, b.ev[1].channelSpell = 1.0009765625, 7620
    b.ev[2].channelAge, b.ev[2].channelSpell = 1.50146484375, 7620
    local ring = { { t = 1015, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = 7620 },
      { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2], b.ev[3] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1014.999
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained SENT follows the previous general event", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 } } })
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015.001, e = "ZONE_CHANGED" }, { t = 1015.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1015
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("rounding the inherited Fishing time cannot erase a contradiction", function()
    local first = window("1.1", 974, { nextAt = 1009, closes = 0, ev = { ready(974, false, 0),
      { t = 975, e = "UNIT_SPELLCAST_SENT", spellID = 7620 } } })
    first.cast = nil
    local a = window("1.2", 1009, { cast = { t = 974.999, spell = 7620 },
      ev = { ready(1009, false, 0), closed(1010, 0), ready(1010, false, 0),
        { t = 1011, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT },
        { t = 1014.999, e = "BAG_UPDATE_DELAYED" }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.3", 1016, { cast = { t = 1011, spell = CRAFT },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "BAG_UPDATE_DELAYED" }, { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { first, a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.cast.t = 975
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an extra spell in the same millisecond cannot establish another zone change", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1014.999, e = "ZONE_CHANGED" }, { t = 1014.999, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT } } })
    a.cast = nil
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 3, { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 })
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a longer match can contradict the order even when just one zone is certain", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1014.999, e = "ZONE_CHANGED" }, { t = 1014.999, e = "BAG_UPDATE_DELAYED" },
      { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1016, { ev = { ready(1016, false, 0), closed(1017, 0) } })
    a.cast, b.cast = nil, nil
    local ring = { a.ev[3], { t = 1015, e = "BAG_UPDATE_DELAYED" }, { t = 1015, e = "ZONE_CHANGED" },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1014.999
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an independently timed replacement cast places the second SENT after expiry", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1014.999, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1015, e = "ZONE_CHANGED" },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.cast.stop = { t = 1015.5, spell = 7620 }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.cast.stop.t = 1016 -- could be acquired at the opening only with a matching event
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(b.ev, 2, { t = 1016, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 })
    table.insert(ring, 4, b.ev[2])
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 4)
    table.remove(b.ev, 2)
    b.cast.stop.t = 1015.5
    table.insert(ring, 3, { t = 1015.5, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 })
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.cast.stop.t, ring[3].t, b.ev[1].t = 1015.999, 1016.001, 1016.001
    T.falsy(hasLine(Report.lines(db), "score:")) -- STOP completes before the opening
    ring[3].t = 1016
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.ev[1].t = 1016
    table.remove(ring, 3)
    b.cast.stop = nil
    table.insert(ring, 1, a.ev[2]) -- the retained close needs both following events
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    table.insert(ring, 3, { t = 1015.5, e = "UNIT_SPELLCAST_SENT", spellID = CRAFT })
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 3)
    b.cast.t = 1014.999
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later channel part independently places a replacement cast in the same millisecond", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 1015, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 } } })
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620, stop = { t = 1015.001, spell = 7620 } },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 1015.001, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.cast.stop.t = 1015
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, prior in ipairs({ true, false }) do
    T.it("a replacement needs compatible surrounding samples, late zone=" .. tostring(prior), function()
      local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
        { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
        { t = 1015, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 } } })
      local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620, stop = { t = 1015.001, spell = 7620 } },
        ev = { ready(1016, false, 0), closed(1017, 0) } })
      local ring = { { t = 1015.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
        { t = 1015.001, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, b.ev[1], b.ev[2] }
      if prior then
        table.insert(a.ev, 3, { t = 1015, e = "ZONE_CHANGED" })
        table.insert(ring, 1, { t = 1015.001, e = "ZONE_CHANGED" })
      else
        b.cast.stop.t = 1015.5
      end
      local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[1].t, b.cast.stop.t = 1015, 1015.001
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a replacement sequence cannot run backwards after the first channel part", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 1015, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, { t = 1015, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620, stop = { t = 1015.001, spell = 7620 } },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 1015.001, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, { t = 1015, e = "ZONE_CHANGED" },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1015.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("identical SENT and STOP snapshots do not establish two sets of zone changes", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 1015, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 },
      { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "ZONE_CHANGED_NEW_AREA" } } })
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620, stop = { t = 1015, spell = 7620 } },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { a.ev[3], a.ev[4], { t = 1015.001, e = "ZONE_CHANGED" }, { t = 1015.001, e = "ZONE_CHANGED_NEW_AREA" },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a replacement SENT cannot erase reversed times in the preceding events", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "ZONE_CHANGED_NEW_AREA" },
      { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 } } })
    local b = window("1.2", 1016, { cast = { t = 1015.001, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015.001, e = "ZONE_CHANGED" }, { t = 1015, e = "ZONE_CHANGED_NEW_AREA" },
      { t = 1015.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1015.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeated STOP can outlive both the replacement SENT and its first STOP", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 4
    ctl.spells[7620] = "Fishing"
    ctl.clock, ctl.loot = 1009, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 1014
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
    ctl.clock = 1015
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
    ctl.clock = 1015.0001
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 7620)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", 7620)
    ctl.clock = 1015.001
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-2", 7620)
    ctl.clock = 1016
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1017
    ns.Probe:OnEvent("LOOT_CLOSED")
    local windows, ring = cap(env).windows, cap(env).events
    T.eq(windows[2].cast.stop.t, 1015)
    T.eq(ring[2].t, 1015.001)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    windows[2].cast.stop = nil
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("an evicted Fishing SENT places both surviving zone events after it", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1014.999, e = "ZONE_CHANGED" }, { t = 1014.999, e = "ZONE_CHANGED_NEW_AREA" } } })
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local ring = { { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "ZONE_CHANGED_NEW_AREA" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.cast.t = 1015.5
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an earlier STOP cannot disappear from an inherited cast", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 4
    ctl.spells[7620] = "Fishing"
    ctl.clock, ctl.loot = 1009, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 1015
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
    ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", 7620)
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("ZONE_CHANGED_NEW_AREA")
    ctl.clock = 1015.0001
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 7620)
    ctl.clock = 1015.001
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("ZONE_CHANGED_NEW_AREA")
    ctl.clock = 1016
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1017
    ns.Probe:OnEvent("LOOT_CLOSED")
    local windows = cap(env).windows
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    windows[2].cast.stop = { t = 1015, spell = 7620, name = "Fishing" }
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("an immediate verdict bounds eviction of both the replacement SENT and its STOP", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "ZONE_CHANGED_NEW_AREA" } } })
    a.cast = nil
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620, stop = { t = 1015.001, spell = 7620 } },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local verdict = { t = 1015, e = "CATCH_UNCONFIRMED", confirmed = false, itemID = FISH,
      catchWindow = 1, catchAt = 1005, how = "none" }
    local ring = { verdict, { t = 1015.001, e = "ZONE_CHANGED" }, { t = 1015.001, e = "ZONE_CHANGED_NEW_AREA" },
      b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 4, { t = 1015.001, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 })
    T.truthy(hasLine(Report.lines(db), "score:"))
    local later = { t = 1015.002, e = "CATCH_UNCONFIRMED", confirmed = false, itemID = FISH,
      catchWindow = 2, catchAt = 1006, how = "none" }
    ring[4].t = 1015.002
    table.insert(ring, 4, later)
    T.falsy(hasLine(Report.lines(db), "score:")) -- the STOP sample would predate the verdict
    local middle = { t = 1015.001, e = "CATCH_UNCONFIRMED", confirmed = false, itemID = FISH,
      catchWindow = 3, catchAt = 1007, how = "none" }
    table.insert(ring, 2, middle)
    T.falsy(hasLine(Report.lines(db), "score:")) -- the evicted SENT still needs a consistent STOP
    b.cast.stop.t = 1015.002
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.cast.stop.t = 1015.001
    table.remove(ring, 2)
    later.t = 1015.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    later.t = 1015
    T.falsy(hasLine(Report.lines(db), "score:")) -- cannot precede the earlier zone change
    later.catchUnitAt = later.t
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 4)
    later.t, later.catchUnitAt = 1016.001, nil
    table.insert(ring, 5, later)
    T.falsy(hasLine(Report.lines(db), "score:")) -- insertion would follow the next opening
    table.remove(ring, 5)
    table.remove(ring, 4)
    b.cast.stop.t = 1015
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.cast.stop.t, b.cast.t = 1015.001, 1015.001
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 2, middle)
    T.falsy(hasLine(Report.lines(db), "score:")) -- SENT must have preceded the first verdict too
    table.remove(ring, 2)
    verdict.catchUnitAt = verdict.t -- delayed insertion is possible
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, confirmed in ipairs({ false, true }) do
    T.it("an earlier verdict requires the following Fishing events, confirmed=" .. tostring(confirmed), function()
      local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
        { t = 1014.999, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1014.999, e = "ZONE_CHANGED" } } })
      a.cast = nil
      local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620 },
        ev = { ready(1016, false, 0), closed(1017, 0) } })
      local verdict = { t = 1011, e = confirmed and "CATCH_CONFIRMED" or "CATCH_UNCONFIRMED",
        confirmed = confirmed, itemID = FISH, how = "none", catchWindow = 1, catchAt = 1005 }
      local ring = { verdict, { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
        { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
      local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = 1010.997 -- too far from the verdict to be deferred
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = 1010.998 -- the unrounded difference could be within READ_SLACK
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = nil
      verdict.t = 1015
      T.truthy(hasLine(Report.lines(db), "score:"))
      b.cast.t = 1014.999
      T.falsy(hasLine(Report.lines(db), "score:")) -- even a later verdict cannot move this Fishing SENT
      b.cast = nil
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.cast = { t = 1015, spell = 7620 }
      a.ev[4].t = 1015 -- the two window entries now fit the ring times alone
      b.cast.t = 1014.999 -- no independent replacement explains this log
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = verdict.t
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, opening in ipairs({ false, true }) do
    T.it("a verdict precedes both samples of an active close, retained read=" .. tostring(opening), function()
      local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
      a.ended = nil
      local verdict = { t = 1010.001, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      local ring = { verdict, closed(1010.001, 0) }
      if opening then table.insert(ring, 1, a.ev[1]) end
      local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 1 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = verdict.t
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt, verdict.t = nil, 1010
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, prior in ipairs({ "retained", "evicted", "none" }) do
    T.it("a judgment bounds the opening before its Log, prior=" .. prior, function()
      local a = window("1.1", 1001, { ev = { ready(1001, false, 0), closed(1002, 0) } })
      local b = window("1.2", 1014, { ev = { ready(1014.001, false, 0), closed(1015, 0) } })
      a.cast, b.cast = nil, nil
      local verdict = { t = 1014.001, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      local ring = { verdict, b.ev[1], b.ev[2] }
      local db = { schema = 1, capture = { windows = { a, b }, events = ring, sessions = 1 } }
      if prior == "retained" then
        table.insert(ring, 1, a.ev[2])
        table.insert(ring, 1, a.ev[1])
      elseif prior == "none" then
        table.remove(db.capture.windows, 1)
        b.id = "1.1"
      end
      verdict.catchUnitAt = verdict.t
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = nil
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.t = 1014
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = verdict.t
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a later immediate judgment follows preceding judgments even after delayed filing", function()
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1011, 0) } })
    local first = { t = 1010, catchUnitAt = 1010, e = "CATCH_CONFIRMED", how = "none", confirmed = true, itemID = FISH }
    local second = { t = 1009, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { w.ev[1], first, second, w.ev[2] }
    local db = { schema = 1, capture = { windows = { w }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    second.catchUnitAt = second.t
    T.truthy(hasLine(Report.lines(db), "score:"))
    first.catchUnitAt, second.catchUnitAt = nil, nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    second.t = first.t
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a verdict precedes both copies of a retained window event", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1014.999, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1014.999, e = "ZONE_CHANGED" },
      { t = 1014.999, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1016, { cast = { t = 1015, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local verdict = { t = 1015, e = "CATCH_UNCONFIRMED", confirmed = false, itemID = FISH,
      catchWindow = 1, catchAt = 1005, how = "none" }
    local ring = { a.ev[3], verdict, { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 1015, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = verdict.t
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t, verdict.catchUnitAt = 1014.999, nil
    T.truthy(hasLine(Report.lines(db), "score:"))
    a.ev[6].t, b.cast.t, verdict.t = 1015, 1015.5, 1015
    table.insert(ring, 6, { t = 1015.5, e = "UNIT_SPELLCAST_SENT", spellID = 7620 })
    T.falsy(hasLine(Report.lines(db), "score:")) -- a shorter match cannot erase the first contradiction
    ring[3].t, verdict.t = 1014.999, 1014.999
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a verdict after the last window log independently places both repeats", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 3
    ctl.spells[7620] = "Fishing"
    ctl.clock, ctl.loot = 1009, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 1015
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
    ns.Probe:OnEvent("ZONE_CHANGED")
    ctl.clock = 1015.001
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = FISH, qty = 1, kind = "fish", reason = "noReceipt",
      windowID = 1, windowAt = 1005 })
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 7620)
    ns.Probe:OnEvent("ZONE_CHANGED")
    local first = cap(env).events[1]
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    first.t = 1015
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    first.t, ns.capture.maxEvents = 1015.001, 6
    ctl.clock = 1015.5
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-3", 7620)
    ctl.clock = 1016
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1017
    ns.Probe:OnEvent("LOOT_CLOSED")
    local ring = cap(env).events
    T.eq(ring[1].e, "CATCH_UNCONFIRMED")
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[1].t = 1015
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a verdict after a Fishing SENT cannot discard that cast on an unmatched prefix", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1015, e = "ZONE_CHANGED" } } })
    a.cast = nil
    local b = window("1.2", 1016, { cast = { t = 1014.999, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local verdict = { t = 1015.001, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { a.ev[3], verdict, { t = 1015.001, e = "ZONE_CHANGED" }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = verdict.t
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = nil
    b.cast.t = 1015.5
    table.insert(ring, 4, { t = 1015.5, e = "UNIT_SPELLCAST_SENT", spellID = 7620 })
    T.falsy(hasLine(Report.lines(db), "score:")) -- the later cast proves nothing about this earlier pair
  end)

  T.it("a late judgment separates a required Fishing SENT from its repeat", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 3
    ctl.spells[7620] = "Fishing"
    ctl.clock, ctl.loot = 1009, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 1014.999
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 7620)
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 7620)
    ctl.clock = 1015.0001
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = FISH, qty = 1, kind = "fish", reason = "noReceipt",
      windowID = 1, windowAt = 1005 })
    ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-3", 7620)
    local store = cap(env)
    T.eq(store.windows[1].ended, "tail")
    T.eq(#store.windows[1].ev, 4)
    T.eq(store.events[2].e, "CATCH_UNCONFIRMED")
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ns.capture.maxEvents = 5
    ctl.clock = 1016
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1017
    ns.Probe:OnEvent("LOOT_CLOSED")
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    store.windows[2].cast.t = 1014.999
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("a later verdict can separate the final window event from a repeat", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 3
    ctl.clock, ctl.loot = 1009, { isFishing = false, slots = {} }
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1010
    ns.Probe:OnEvent("LOOT_CLOSED")
    ctl.clock = 1015
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("ZONE_CHANGED")
    ctl.clock = 1015.001
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = FISH, qty = 1, kind = "fish", reason = "noReceipt",
      windowID = 1, windowAt = 1005 })
    ns.Probe:OnEvent("ZONE_CHANGED")
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    cap(env).events[2].t = 1015
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:")) -- both copies can follow a tied verdict
    cap(env).events[2].t, ns.capture.maxEvents = 1015.001, 5
    ctl.clock = 1016
    ns.Probe:OnEvent("LOOT_READY")
    ctl.clock = 1017
    ns.Probe:OnEvent("LOOT_CLOSED")
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:")) -- a zone change needs no second cast
  end)

  T.it("an active prefix cannot reuse a window copy preceding an immediate verdict", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1014.998, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1014.999, e = "ZONE_CHANGED" } } })
    local b = window("1.2", 1016, { cast = { t = 1015.5, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local verdict = { t = 1015, e = "CATCH_UNCONFIRMED", confirmed = false, itemID = FISH,
      catchWindow = 1, catchAt = 1005, how = "none" }
    local ring = { a.ev[3], verdict, { t = 1015, e = "ZONE_CHANGED" },
      { t = 1015.5, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, "window 1.1"))
    table.insert(ring, 3, { t = 1014.999, e = "CATCH_CONFIRMED", confirmed = true, itemID = FISH,
      catchWindow = 1, catchAt = 1005, how = "none" })
    T.falsy(hasLine(Report.lines(db), "score:")) -- the second verdict cannot erase the first
    table.remove(ring, 3)
    verdict.catchUnitAt = verdict.t
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt, verdict.t = nil, 1014.999
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2], ring[3] = ring[3], ring[2]
    T.falsy(hasLine(Report.lines(db), "score:")) -- an immediate verdict follows the preceding general copy
    verdict.catchUnitAt = verdict.t
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt, verdict.t = nil, 1015
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a verdict tied with the last window event cannot place the whole sequence after it", function()
    local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
      { t = 1014.999, e = "UNIT_SPELLCAST_SENT", spellID = 7620 },
      { t = 1014.999, e = "ZONE_CHANGED" }, { t = 1015, e = "ZONE_CHANGED_NEW_AREA" } } })
    local b = window("1.2", 1016, { cast = { t = 1015.5, spell = 7620 },
      ev = { ready(1016, false, 0), closed(1017, 0) } })
    local verdict = { t = 1015, e = "CATCH_UNCONFIRMED", confirmed = false, itemID = FISH,
      catchWindow = 1, catchAt = 1005, how = "none" }
    local ring = { { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, verdict,
      { t = 1015, e = "ZONE_CHANGED" }, { t = 1015, e = "ZONE_CHANGED_NEW_AREA" },
      { t = 1015.5, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t, a.ev[4].t = 1014.999, 1015
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, confirmed in ipairs({ false, true }) do
    T.it("the inherited Fishing cast follows the judgment before its SENT, confirmed=" .. tostring(confirmed), function()
      local a = window("1.1", 1009, { ev = { ready(1009, false, 0), closed(1010, 0),
        { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, { t = 1015, e = "ZONE_CHANGED" } } })
      a.cast = nil
      local b = window("1.2", 1016, { cast = { t = 1014.999, spell = 7620 },
        ev = { ready(1016, false, 0), closed(1017, 0) } })
      local verdict = { t = 1015, e = confirmed and "CATCH_CONFIRMED" or "CATCH_UNCONFIRMED",
        confirmed = confirmed, itemID = FISH, how = "none", catchWindow = 1, catchAt = 1005 }
      local ring = { verdict, a.ev[3], a.ev[4], b.ev[1], b.ev[2] }
      local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = verdict.t
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt, verdict.t = nil, 1014.999
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.t, b.cast.t = 1015, 1015
      T.truthy(hasLine(Report.lines(db), "score:"))
      ring[2] = { e = "UNIT_SPELLCAST_SENT", spellID = 7620 }
      table.insert(ring, 1, a.ev[2])
      table.insert(ring, 1, a.ev[1])
      b.cast.t = 1014.999
      T.falsy(hasLine(Report.lines(db), "score:")) -- losing the ring time does not change the order
      verdict.catchUnitAt = verdict.t
      T.falsy(hasLine(Report.lines(db), "score:"))
      a.ev[3].name, b.cast.name = "Fishing", "Fishing"
      verdict.catchUnitAt, ring[4].t = nil, 1015
      T.falsy(hasLine(Report.lines(db), "score:")) -- a missing name leaves the SENT position intact
      verdict.catchUnitAt = verdict.t
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[4].t, a.ev[3].name, b.cast.name = nil, nil, nil
      verdict.catchUnitAt, b.cast.t = nil, 1015
      ring[3], ring[4] = ring[4], ring[3]
      verdict.t = 1014.999
      T.falsy(hasLine(Report.lines(db), "score:")) -- the window time still precedes the verdict
      verdict.t = 1015
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a judgment bounds the last SENT even when the next snapshot ties its Log", function()
    local a = window("1.1", 1009, { ended = "timeout", closes = 0, ev = { ready(1009, false, 0),
      { t = 1015, e = "UNIT_SPELLCAST_SENT", spellID = 7620 } } })
    a.cast = nil
    local b = window("1.2", 1130, { cast = { t = 1015, spell = 7620 },
      ev = { ready(1130, false, 0), closed(1131, 0) } })
    local verdict = { t = 1015.001, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { a.ev[1], verdict, { t = 1015.001, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = verdict.t
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt, verdict.t = nil, 1015
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted read leaves both closes on the older side of a clock reset", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    a.ended = nil
    local b = window("2.1", 10, { ev = { ready(10, false, 0), closed(11, 0) } })
    a.cast, b.cast = nil, nil
    local ring = { closed(1010.001, 0), closed(1010.001, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1010 -- this first general sample can precede the second close
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1010.001
    b.id = "3.1" -- the intervening session could have supplied either close
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a backward jump before the new opening separates the two logins", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    a.ended = nil
    local b = window("2.1", 1100, { ev = { ready(1100, false, 0), closed(1101, 0) } })
    a.cast, b.cast = nil, nil
    local ring = { closed(1010.001, 0), closed(1010.001, 0), closed(9, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1011
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a clock reset also identifies the prefix when the new login has no window", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    a.ended = nil
    local ring = { closed(1010.001, 0), closed(1010.001, 0), closed(9, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3] = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("two observed clock resets separate closes from two subsequent logins", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    a.ended = nil
    local b = window("3.1", 10, { ev = { ready(10, false, 0), closed(11, 0) } })
    a.cast, b.cast = nil, nil
    local ring = { closed(1010.001, 0), closed(1010.001, 0), closed(100, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.id = "4.1"
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, event in ipairs({ "CATCH_CONFIRMED", "CATCH_UNCONFIRMED" }) do
    T.it("a delayed " .. event .. " can prove only the later clock reset", function()
      local a = window("1.1", 99, { closes = 2, ev = { ready(99, false, 0), closed(100, 0), closed(100, 0) } })
      local b = window("2.1", 101, { ev = { ready(101, false, 0), closed(102, 0) } })
      a.cast, b.cast, a.ended = nil, nil, nil
      local verdict = { t = 103, catchUnitAt = 103, e = event, how = "none", confirmed = event == "CATCH_CONFIRMED", itemID = FISH }
      local ring = { closed(100.001, 0), closed(100.001, 0), verdict, b.ev[1], b.ev[2] }
      local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      b.id = "3.1"
      T.truthy(hasLine(Report.lines(db), "score:"))
      b.id, verdict.t, verdict.catchUnitAt = "2.1", 100, 100
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = nil -- no next-frame deferral is possible
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("an extra leading close does not prove that the next read was duplicated", function()
    local a = window("1.1", 100, { closes = 2, ev = {
      ready(100, false, 0), closed(100, 0), ready(100, false, 0), closed(100.001, 0) } })
    local ring = { a.ev[2], a.ev[3], a.ev[4], a.ev[3], a.ev[4] }
    local db = { schema = 1, capture = { windows = { a }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3] = closed(100, 0)
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a missing earlier login cannot explain away a contradictory close", function()
    local a = window("1.1", 10, { ev = { ready(10, false, 0), closed(11, 0) } })
    local b = window("2.1", 100, { closes = 2, ev = {
      ready(100, false, 0), closed(100, 0), ready(100, false, 0), closed(100.001, 0) } })
    local ring = { b.ev[2], b.ev[3], b.ev[4], b.ev[3], b.ev[4] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3] = closed(100, 0)
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a stray close cannot displace a genuine pair with a second close one millisecond later", function()
    local env, ctl, ns = setup()
    ns.capture.maxEvents = 5
    ctl.loot = { isFishing = false, slots = {} }
    ns.Probe:OnEvent("ZONE_CHANGED")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    ns.Probe:OnEvent("LOOT_CLOSED")
    ns.Probe:OnEvent("LOOT_READY")
    ctl.advance(0.001)
    ns.Probe:OnEvent("LOOT_CLOSED")
    local ring = cap(env).events
    T.eq(ring[1].e, "LOOT_CLOSED")
    T.eq(ring[5].t, 1000.001)
    T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
    ring[3].t = 1000.001 -- cannot precede the second READY
    T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
  end)

  T.it("two duplicated blocks can contradict each other without resetting the clock", function()
    local w = window("1.1", 100, { closes = 3, ev = {
      ready(100, false, 0), closed(101, 0), closed(101, 0), closed(101, 0) } })
    w.ended, w.cast = nil, nil
    local ring = { w.ev[1], closed(101, 0), closed(101.001, 0), closed(101, 0),
      w.ev[1], closed(101.001, 0), closed(101, 0), closed(101, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 1 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t, ring[4].t = 101, 101.003 -- only the matching interval rules out this final close
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[4].t = 101
    ring[2].t, ring[3].t, ring[6].t, ring[7].t = 101.001, 101, 101, 101.001
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t, ring[7].t = 101, 101
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, event in ipairs({ "CATCH_CONFIRMED", "CATCH_UNCONFIRMED" }) do
    T.it("an alternative copy must respect an intervening " .. event, function()
      local w = window("1.1", 100, { closes = 3, ev = {
        ready(100, false, 0), closed(101, 0), closed(101, 0), closed(101, 0) } })
      w.ended, w.cast = nil, nil
      local verdict = { t = 100, e = event, how = "none", confirmed = event == "CATCH_CONFIRMED", itemID = FISH }
      local ring = { w.ev[1], closed(101, 0), verdict, closed(101, 0), closed(101, 0),
        w.ev[1], closed(101.001, 0), closed(101, 0), closed(101, 0) }
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 1 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = 100 -- filed late, so its time need not follow the first close
      T.truthy(hasLine(Report.lines(db), "score:"))
      -- A prior login can also supply judgments before the retained read.
      -- Isolate the order inside the alternative itself.
      w.id, db.capture.sessions = "2.1", 2
      verdict.t, verdict.catchUnitAt = 102, 102
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.t, verdict.catchUnitAt = 101, nil
      T.truthy(hasLine(Report.lines(db), "score:"))
      -- Between the read at 100 and first close at 101, only
      -- the preceding judgment can rule out one at 100.5.
      ring[2], ring[3] = verdict, ring[2]
      verdict.t = 100.75
      table.insert(ring, 3, { t = 100.5, e = event, how = "none", confirmed = event == "CATCH_CONFIRMED", itemID = FISH })
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[3].catchUnitAt = 100.5
      T.truthy(hasLine(Report.lines(db), "score:"))
      -- Delayed filing cannot move the lower bound backwards.
      table.insert(ring, 4, { t = 100.6, e = event, how = "none", confirmed = event == "CATCH_CONFIRMED", itemID = FISH })
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[4].t = 100.75
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a partial copy must precede the missing final close", function()
    local w = window("1.1", 100, { closes = 3, ev = {
      ready(100, false, 0), closed(101, 0), closed(101, 0), closed(101, 0) } })
    w.ended, w.cast = nil, nil
    local ring = { w.ev[1], closed(101, 0), closed(101.001, 0),
      w.ev[1], closed(101.001, 0), closed(101, 0), closed(101, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 1 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 101
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the final timestamp in an alternative must precede the next opening in this login", function()
    local a = window("1.1", 100, { nextAt = 103, closes = 2, ev = {
      ready(100, false, 0), closed(103, 0), closed(103, 0) } })
    local b = window("1.2", 103, { ev = { ready(103, false, 0), closed(104, 0) } })
    a.cast, b.cast = nil, nil
    local ring = { a.ev[1], closed(103, 0), closed(103.001, 0),
      a.ev[1], closed(103.001, 0), closed(103, 0), b.ev[1], b.ev[2] }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring, sessions = 1 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 103
    T.truthy(hasLine(Report.lines(db), "score:"))
    b.id, a.ended, db.capture.sessions, ring[3].t = "2.1", nil, 2, 103.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("resets before the first matched opening also need enough logins", function()
    local a = window("2.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    a.ended = nil
    local ring = { closed(3000, 0), closed(2000, 0), a.ev[1], a.ev[2], closed(9, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 3 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    a.id, db.capture.sessions = "3.1", 4
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a delayed judgment before the first read only bounds following handlers", function()
    local a = window("2.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    a.cast, a.ended = nil, nil
    local verdict = { t = 2000, catchUnitAt = 2000, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { closed(3000, 0), verdict, a.ev[1], a.ev[2] }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 3000
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = 3000
    table.insert(ring, 3, closed(2000, 0))
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1) -- the delayed judgment alone still bounds the next close
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t, verdict.catchUnitAt = 2000, 2000
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, id in ipairs({ "0.1", "2.2", "9.10" }) do
    T.it("a prefix without a read cannot reach an earlier login for window " .. id, function()
      local a = window(id, 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
      a.cast, a.ended = nil, nil
      local ring = { closed(2000, 0), a.ev[1], a.ev[2] }
      local db = { schema = 1, capture = { windows = { a }, events = ring } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[1].t = 1006
      T.truthy(hasLine(Report.lines(db), "score:"))
      table.insert(ring, 1, closed(3000, 0))
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, retained in ipairs({ false, true }) do
    T.it("an excess clock reset cannot hide the old closes, retained=" .. tostring(retained), function()
      local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
      a.ended = nil
      local ring = { closed(1010.001, 0), closed(1010.001, 0), closed(9, 0), closed(8, 0) }
      if retained then table.insert(ring, 1, a.ev[1]) end
      local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      T.truthy(hasLine(Report.lines(db), "window 1.1"))
      a.ev[2].t, a.ev[3].t = 1010.001, 1010.001
      T.falsy(hasLine(Report.lines(db), "score:"))
      db.capture.sessions = 3
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a reset before a surviving read can belong to the preceding login", function()
    local a = window("2.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    a.ended = nil
    local ring = { closed(3000, 0), a.ev[1], a.ev[2], closed(9, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 3 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the opening read also establishes a reset before orphan closes", function()
    local a = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 0) } })
    a.cast, a.ended = nil, nil
    local ring = { a.ev[1], closed(9, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    db.capture.sessions = 3
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, marker in ipairs({ "evicted", "untimed", "earlier" }) do
    T.it("the window read bounds a reset when the general read is " .. marker, function()
      local a = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 0) } })
      a.cast, a.ended = nil, nil
      local ring = { closed(9, 0), closed(8, 0) }
      if marker ~= "evicted" then table.insert(ring, 1, ready(marker == "earlier" and 9 or nil, false, 0)) end
      local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      db.capture.sessions = 3
      T.truthy(hasLine(Report.lines(db), "score:"))
      db.capture.sessions = 2
      -- An unfiled judgment can appear in the ring alone.
      ring[#ring - 1] = { t = 1006, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("the general read can establish a later lower bound than its window", function()
    local a = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 0) } })
    a.cast, a.ended = nil, nil
    local verdict = { t = 1006, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { ready(1006.001, false, 0), verdict, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1006.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the clock of the general opening also bounds orphan closes", function()
    local w = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1006.001, false, 0), closed(1006, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    db.capture.sessions = 3
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed opening kind cannot hide extra clock resets", function()
    local w = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1006, false, 0), closed(9, 0), closed(8, 0) }
    ring[1].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    db.capture.sessions = 3
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed opening cannot hide resets in earlier logins", function()
    local function login(id, t)
      local w = window(id, t, { closes = 0, ev = { ready(t, false, 0) } })
      w.cast, w.ended = nil, nil
      return w
    end
    local a, b = login("1.1", 1006), login("2.1", 8)
    local ring = { a.ev[1], closed(9, 0), ready(8, false, 0) }
    ring[3].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { a, b }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1) -- even the evicted read still bounds its login
    T.falsy(hasLine(Report.lines(db), "score:"))
    b.id, db.capture.sessions = "3.1", 3
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 1, a.ev[1])
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a mismatched read does not assign preceding rows to its login", function()
    local w = window("1.1", 1006, { closes = 0, ev = { ready(1006, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { closed(3000, 0), ready(1006, false, 0) }
    ring[2].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 1 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].e = "LOOT_READY"
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the last read bounds a reset when both general readings are gone", function()
    local w = window("1.1", 1005, { closes = 0, ev = { ready(1005, false, 0), ready(1006, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { closed(1005.5, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    db.capture.sessions = 3
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a zone event after an evicted close cannot precede that close", function()
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    a.cast = nil
    local ring = { { t = 1009, e = "ZONE_CHANGED" }, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1016 -- this can be after expiry in the first login
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1] = { t = 1009, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].catchUnitAt = 1009
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an earlier time remains possible when the window suffix survives", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1009, 0), closed(1010, 0) } })
    a.cast = nil
    local ring = { closed(1009, 0), closed(1010, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 2) -- the first close alone cannot survive eviction of the second
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, multiple in ipairs({ false, true }) do
    T.it("a judgment can precede a single retained close, earlier close=" .. tostring(multiple), function()
      local a = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
      a.cast, a.ended = nil, nil
      if multiple then
        table.insert(a.ev, 2, closed(1009, 0))
        a.closes = 2
      end
      local verdict = { t = 1009, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      local ring = { verdict, closed(1010, 0), closed(8, 0) }
      local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.t = multiple and 1008 or 1005
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = verdict.t
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("matching close payloads cannot rescue an incompatible clock", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1009, 0), closed(1010, 0) } })
    a.cast, a.ended = nil, nil
    local ring = { closed(1009, 0), closed(1009.5, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].t = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("each surviving general copy precedes the next event in a timeout window", function()
    local function bag(t) return { e = "BAG_UPDATE_DELAYED", t = t } end
    local w = window("1.1", 1006, { closes = 0, ended = "timeout",
      ev = { ready(1006, false, 0), bag(1009), bag(1010), bag(1010) } })
    w.cast = nil
    local ring = { bag(1009), bag(1010.001), bag(1010.001), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, delayed in ipairs({ false, true }) do
    T.it("a judgment in a surviving suffix precedes the next window event, delayed=" .. tostring(delayed), function()
      local function bag(t) return { e = "BAG_UPDATE_DELAYED", t = t } end
      local w = window("1.1", 1006, { closes = 0, ended = "timeout",
        ev = { ready(1006, false, 0), bag(1009), bag(1010) } })
      w.cast = nil
      local verdict = { t = 1010.001, catchUnitAt = delayed and 1010.001 or nil,
        e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
      local ring = { bag(1009), verdict, bag(1010.001), closed(8, 0) }
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.t, verdict.catchUnitAt = 1010, delayed and 1010 or nil
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a judgment after an untimed final bag still follows that bag", function()
    local function bag(t) return { t = t, e = "BAG_UPDATE_DELAYED" } end
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0), bag(1009), bag(1010) } })
    w.cast = nil
    local verdict = { t = 1009.5, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { bag(1009), bag(nil), verdict, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = verdict.t
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.t, verdict.catchUnitAt = 1010, nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, retained in ipairs({ false, true }) do
    T.it("an untimed event orders later handlers, retained=" .. tostring(retained), function()
      local function bag(t) return { t = t, e = "BAG_UPDATE_DELAYED" } end
      local w = window("1.1", 1006, { closes = 0, ended = "timeout",
        ev = { ready(1006, false, 0), bag(1009), bag(1010) } })
      w.cast = nil
      local zone = { t = 1009.5, e = "ZONE_CHANGED" }
      local ring = { bag(1009), bag(nil), zone, closed(8, 0) }
      if retained then table.insert(ring, 1, w.ev[1]) end
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      table.insert(ring, #ring - 1, bag(nil))
      T.falsy(hasLine(Report.lines(db), "score:"))
      db.capture.sessions = 3
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("the surviving close before an untimed close can precede a judgment", function()
    local w = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1009, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local verdict = { t = 1009.5, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { closed(1009, 0), verdict, closed(nil, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.t = 1010.001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed close count does not shift the preceding close after eviction", function()
    local w = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1009, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { closed(1009, 0), closed(1010, 1), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1009.5
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an untimed zone change at expiry cannot establish a second sequence", function()
    local function zone(t) return { e = "ZONE_CHANGED", t = t } end
    local w = window("1.1", 1100, { closes = 0, ev = { ready(1100, false, 0), zone(1220), zone(1220.001) } })
    w.cast, w.ended = nil, nil
    local ring = { zone(1220.001), zone(nil), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 8 -- independent evidence of the later login
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t, ring[2].t = 1220, nil -- both events can belong to the first login
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a judgment before the last zone change cannot prove another sequence", function()
    local function zone(t) return { t = t, e = "ZONE_CHANGED" } end
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), zone(1009), zone(1009.001), zone(1010) } })
    local b = window("2.1", 8, { closes = 0, ev = { ready(8, false, 0) } })
    w.cast, w.ended, b.cast, b.ended = nil, nil, nil, nil
    local verdict = { t = 1009.5, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { zone(1009.001), verdict, zone(nil), zone(nil), b.ev[1] }
    local db = { schema = 1, capture = { windows = { w, b }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[4].t = 8
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a deferred judgment bounds untimed handlers before the only reset", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { t = 1009, e = "BAG_UPDATE_DELAYED" }, { t = 1010, e = "ZONE_CHANGED" } } })
    w.cast, w.ended = nil, nil
    local verdict = { t = 1009.5, catchUnitAt = 1009.5, e = "CATCH_CONFIRMED",
      how = "none", confirmed = true, itemID = FISH }
    local ring = { verdict, { e = "BAG_UPDATE_DELAYED" }, { e = "ZONE_CHANGED" }, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t, verdict.catchUnitAt = 1009, 1009
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained opening still requires a compatible final close before the clock resets", function()
    local a = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1009, 0), closed(1010, 0) } })
    a.cast, a.ended = nil, nil
    local ring = { a.ev[1], closed(1009, 0), closed(1009.5, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { a }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a close with a different count still cannot follow the next window event", function()
    local w = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1010, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { w.ev[1], closed(1010.001, 1), closed(1010.001, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained opening cannot follow the first close even when its timestamp cannot pair", function()
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1010.001, false, 0), closed(1010.001, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeated loot read cannot turn the clock back inside a single window", function()
    local second = ready(1007, false, 0)
    second.e = "LOOT_OPENED"
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), second, closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local again = ready(1005, false, 0)
    again.e = "LOOT_OPENED"
    local ring = { w.ev[1], again, w.ev[3], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    again.t = 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the earlier read of a repeated pair cannot follow the second one", function()
    local second = ready(1007, false, 0)
    second.e = "LOOT_OPENED"
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), second, closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1008, false, 0), second, w.ev[3], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, kind in ipairs({ "CATCH_CONFIRMED", "CATCH_UNCONFIRMED" }) do
    T.it("earlier events still bound immediate judgments before a repeated read, " .. kind, function()
      local second = ready(1007, false, 0)
      second.e = "LOOT_OPENED"
      local w = window("1.1", 1006, { ev = { ready(1006, false, 0), second, closed(1010, 0) } })
      w.cast, w.ended = nil, nil
      local verdict = { t = 1005, e = kind, how = "none", confirmed = kind == "CATCH_CONFIRMED", itemID = FISH }
      local ring = { verdict, second, w.ev[3], closed(8, 0) }
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt = 1005
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt, verdict.t = nil, 1006
      T.truthy(hasLine(Report.lines(db), "score:"))
      verdict.catchUnitAt, verdict.t = 1007.001, 1007.001
      ring[2] = ready(1007.001, false, 0)
      ring[2].e = second.e
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a login without loot cannot split a repeated read", function()
    local second = ready(1007, false, 0)
    second.e = "LOOT_OPENED"
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), { t = 1006, e = "BAG_UPDATE_DELAYED" },
      second, closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local again = ready(1004, false, 0)
    again.e = second.e
    local ring = { w.ev[1], { t = 1006, e = "BAG_UPDATE_DELAYED" }, again, w.ev[4], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 3 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    again.t = 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a late copy of the final close cannot be paired across a reset", function()
    local w = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1009, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { w.ev[1], closed(1009, 0), closed(1010.5, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1010.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the next login cannot detach a bag from its following close", function()
    local function bag(t) return { t = t, e = "BAG_UPDATE_DELAYED" } end
    local a = window("1.1", 1006, { ev = { ready(1006, false, 0), bag(1010), closed(1010, 0) } })
    local b = window("2.1", 8, { closes = 0, ev = { ready(8, false, 0) } })
    a.cast, b.cast, a.ended, b.ended = nil, nil, nil, nil
    local ring = { a.ev[1], bag(1010.001), closed(1010.001, 0), ready(8, false, 0) }
    ring[4].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { a, b }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a judgment following an untimed bag can also belong to another login", function()
    local function bag(t) return { t = t, e = "BAG_UPDATE_DELAYED" } end
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0), bag(1009), bag(1010) } })
    w.cast = nil
    local verdict = { t = 8, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { w.ev[1], bag(1009), bag(nil), verdict }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.t = 1009.5
    ring[5] = closed(8, 0)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a detached judgment still follows an untimed final bag", function()
    local function bag(t) return { t = t, e = "BAG_UPDATE_DELAYED" } end
    local a = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0), bag(1009), bag(1010) } })
    local b = window("2.1", 8, { closes = 0, ev = { ready(8, false, 0) } })
    a.cast, b.cast, b.ended = nil, nil, nil
    local verdict = { t = 1009.5, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { a.ev[1], bag(1009), bag(nil), verdict, ready(8, false, 0) }
    ring[5].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { a, b }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)


  T.it("a spare login can contain a judgment earlier than an untimed final bag", function()
    local function bag(t) return { t = t, e = "BAG_UPDATE_DELAYED" } end
    local w = window("1.1", 1006, { closes = 0, ended = "timeout",
      ev = { ready(1006, false, 0), bag(1009), bag(1010) } })
    w.cast = nil
    local verdict = { t = 1009.5, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { w.ev[1], bag(1009), bag(nil), verdict, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 3 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    db.capture.sessions = 2
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed loot read still locates the final close", function()
    local w = window("1.1", 1006, { closes = 2, ev = { ready(1006, false, 0), closed(1009, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1006, false, 0), closed(1009, 0), closed(1009.5, 0), closed(8, 0) }
    ring[1].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed close payload cannot drop the clock on its opening", function()
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1006, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1006.001, false, 0), closed(1006.001, 1), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later read cannot hide a changed close count in the first interval", function()
    local second = ready(1007, false, 0)
    second.e = "LOOT_OPENED"
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1006, 0), second } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1006.001, false, 0), closed(1006.001, 1), second, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the first assigned opening cannot arrive two seconds late", function()
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1008, false, 0), w.ev[2], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed read still bounds a following bag before a repeat", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1007 }, ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1006, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1007.001 }, ready(1007.001, false, 0), closed(8, 0) }
    ring[1].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed middle read cannot hide the first copy crossing the second read", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), ready(1006, false, 0), ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1006.001, false, 0), ready(1006.001, false, 0), w.ev[3], closed(8, 0) }
    ring[2].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed event before a bag cannot hide a late copy before another read", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "ZONE_CHANGED", t = 1006.5 },
      { e = "BAG_UPDATE_DELAYED", t = 1007 }, ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { w.ev[1], { e = "BAG_UPDATE_DELAYED", t = 1006.5 },
      { e = "BAG_UPDATE_DELAYED", t = 1007.001 }, ready(1007.001, false, 0), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    table.remove(ring, 1)
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1007.001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an absent bag cannot pull a later login's judgment into the window", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1010 } } })
    w.cast, w.ended = nil, nil
    local verdict = { t = 8, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { w.ev[1], verdict }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3] = { t = 9, e = "ZONE_CHANGED" }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3] = w.ev[2]
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 1010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a timed follow-up locates an opening that predates the read", function()
    local w = window("1.1", 1006, { ev = { ready(1006, false, 0), closed(1010, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1005.999, false, 0), w.ev[2], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2] = closed(1010, 1)
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t, ring[2] = 1005.999, closed(nil, 0)
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(w.ev, 2, { e = "BAG_UPDATE_DELAYED", t = 1009 })
    table.insert(ring, 2, w.ev[2])
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed close count cannot reset the two-tick budget for an opening", function()
    local w = window("1.1", 16.067, { ev = { ready(16.069, false, 0), closed(17, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(16.071, false, 0), closed(17, 1), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 16.069
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].n = 0
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 16.071
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed handler does not hide the earlier pair of retained reads", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), ready(1006, false, 0), { e = "ZONE_CHANGED", t = 1006.5 }, ready(1007, false, 0) } })
    w.ev[2].e = "LOOT_OPENED"
    w.cast, w.ended = nil, nil
    local ring = { ready(1006.001, false, 0), ready(1006.001, false, 0),
      { e = "BAG_UPDATE_DELAYED", t = 1006.5 }, w.ev[4], closed(8, 0) }
    ring[2].e = "LOOT_OPENED"
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1008
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3].t = 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("unmatched events still share the clock of the reads on both sides", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "ZONE_CHANGED", t = 1006.5 }, ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local a, b = { t = 1006.75, e = "BAG_UPDATE_DELAYED" }, { t = 1006.5, e = "BAG_UPDATE_DELAYED" }
    local ring = { w.ev[1], a, b, w.ev[3], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 3 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    local verdict = { t = 1006.5, catchUnitAt = 1006.5, e = "CATCH_CONFIRMED",
      how = "none", confirmed = true, itemID = FISH }
    ring[3] = verdict
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.catchUnitAt = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t, verdict.catchUnitAt = 1007.001, 1007.001
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t, verdict.catchUnitAt = 1007, 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a gap after an evicted read still ends before the next read", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "ZONE_CHANGED", t = 1006.5 }, ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { { t = 1008, e = "BAG_UPDATE_DELAYED" }, w.ev[3], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1007
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1005
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a missing bag does not place an immediate judgment after it", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1006.5 }, ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local verdict = { t = 1006.25, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { w.ev[1], verdict, w.ev[3], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    verdict.t = 1005
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 1007.001
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a judgment in a gap follows the last assigned bag even if its copy lost its time", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1006.25 },
      { e = "ZONE_CHANGED", t = 1006.5 }, ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local verdict = { t = 1006.125, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { w.ev[1], { e = "BAG_UPDATE_DELAYED" }, verdict, w.ev[4], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    verdict.t = 1006.25
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a changed handler cannot hide a late opening before the first bag", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1006 },
      { e = "ZONE_CHANGED", t = 1006.5 }, ready(1007, false, 0) } })
    w.cast, w.ended, w.ev[4].e = nil, nil, "LOOT_OPENED"
    local ring = { ready(1006.001, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1006.001 },
      { e = "ITEM_PUSH", t = 1006.5 }, w.ev[4], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained opening with a changed close count still has only one tick for its copy", function()
    local w = window("1.1", 1000.001, { ev = { ready(1000.001, false, 0), closed(1001, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(1000.003, false, 0), closed(1001, 1), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1000.002
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("moving Log can restore the same two-tick span after a mismatched close", function()
    local w = window("1.1", 16.068, { ev = { ready(16.068, false, 0), closed(17, 0) } })
    w.cast, w.ended = nil, nil
    local ring = { ready(16.070, false, 0), closed(17, 1), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].t = 16.069
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a timed repeat still locates an earlier opening across a missing handler", function()
    local w = window("1.1", 1006, { closes = 0, ev = {
      ready(1006, false, 0), { e = "BAG_UPDATE_DELAYED", t = 1006.5 }, ready(1007, false, 0) } })
    w.cast, w.ended = nil, nil
    local verdict = { t = 1006.25, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { ready(1005.999, false, 0), verdict, w.ev[3], closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[3] = ready(nil, false, 0)
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(w.ev, { e = "ZONE_CHANGED", t = 1007.5 })
    table.insert(w.ev, ready(1008, false, 0))
    table.insert(ring, 4, w.ev[5])
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1006
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a timeout receipt can set the earliest time of a surviving handler", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 } }
    local ring = { { t = 1127, e = "ZONE_CHANGED" }, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1128
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a retained chat cannot account for an earlier evicted timeout receipt as well", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 }, { t = 1129, itemID = FISH, count = 1 } }
    local ring = { { t = 1127, e = "ZONE_CHANGED" }, chat(w.receipts[2]), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 2, chat(w.receipts[1]))
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].mine = false
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].mine, ring[2].t = true, 1128.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("tied timeout receipts still bound the first general copy", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 }, { t = 1128, itemID = FISH, count = 1 } }
    local ring = { { t = 1127, e = "ZONE_CHANGED" }, chat(w.receipts[1]), chat(w.receipts[2]), closed(8, 0) }
    ring[2].t, ring[3].t = 1128.001, 1128.001
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1128
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an intervening handler must precede the following timeout receipt", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 } }
    local ring = { { t = 1127, e = "ZONE_CHANGED" }, { t = 1128.001, e = "ZONE_CHANGED" },
      chat(w.receipts[1]), closed(8, 0) }
    ring[3].t = 1128.001
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1128
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("untimed timeout chats still precede the next handler after eviction", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 } }
    local ring = { chat(w.receipts[1]), { t = 1127, e = "ZONE_CHANGED" }, closed(8, 0) }
    local zone = ring[2]
    ring[1].t = nil
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    zone.t = 1128
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an evicted opening leaves disjoint active and timeout chat copies", function()
    local r = { t = 1126, itemID = FISH, count = 1 }
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = {
      ready(1006, false, 0), { t = 1009, e = "BAG_UPDATE_DELAYED" }, chat(r) } })
    w.cast, w.receipts = nil, { r, { t = 1126, itemID = FISH, count = 1 } }
    local ring = { w.ev[2], chat(r), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 3, chat(r))
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    table.remove(ring, 1)
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, field in ipairs({ "mine", "itemID", "count" }) do
    T.it("a conflicting active chat cannot hide a short timeout list, changed " .. field, function()
      local first = { t = 1126, itemID = FISH, count = 1 }
      local last = { t = 1128, itemID = JUNK, count = 1 }
      local recorded = chat(first)
      local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = {
        ready(1006, false, 0), { t = 1009, e = "BAG_UPDATE_DELAYED" }, recorded } })
      w.cast, w.receipts = nil, { first, last }
      if field == "mine" then
        recorded.mine, w.receipts = false, { last }
      end
      local ring = { w.ev[2], chat(first), chat(last), closed(8, 0) }
      ring[2].t = 1126.001
      if field == "itemID" then ring[2].itemID = JUNK end
      if field == "count" then ring[2].count = 2 end
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      ring[2][field] = recorded[field]
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a timeout receipt cannot skip earlier own chat after eviction", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 } }
    local first = { t = 1127, itemID = FISH, count = 1 }
    local ring = { chat(first), chat(w.receipts[1]), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(w.receipts, 1, first)
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.remove(w.receipts)
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an untimed own chat before a recorded receipt must also be filed after eviction", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 } }
    local first = chat({ itemID = JUNK, count = 1 })
    local ring = { first, chat(w.receipts[1]), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(w.receipts, 1, { t = 1127, itemID = JUNK, count = 1 })
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a bag before a repeat bounds its timeout receipts after eviction", function()
    local w = window("1.1", 1100, { closes = 0, ended = "timeout", ev = { ready(1100, false, 0),
      { t = 1101.001, e = "BAG_UPDATE_DELAYED" }, ready(1101.001, false, 0) } })
    w.cast = nil
    local r = { t = 1226, itemID = FISH, count = 1 }
    local ring = { chat(r), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.receipts = { r }
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.receipts, ring[#ring - 1].t = {}, 1226.002
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an active dispatch does not start a fresh timeout after eviction", function()
    local w = window("1.1", 1100, { closes = 0, ended = "timeout", ev = { ready(1100, false, 0),
      ready(1101.001, false, 0), { t = 1221.001, e = "BAG_UPDATE_DELAYED" },
      { t = 1221.001, e = "BAG_UPDATE_DELAYED" } } })
    w.cast = nil
    local ring = { chat({ t = 1226.002, itemID = FISH, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1226
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an own chat after eviction needs the right item even with a matching quantity", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, { { t = 1128, itemID = FISH, count = 1 } }
    local ring = { chat(w.receipts[1]), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].itemID = JUNK
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the general copy before the last dispatch can force a late receipt", function()
    local function bag(t) return { e = "BAG_UPDATE_DELAYED", t = t } end
    local w = window("1.1", 1100, { closes = 0, ended = "timeout", ev = { ready(1100, false, 0),
      ready(1101.001, false, 0), bag(1220), bag(1221), bag(1221.001) } })
    w.cast = nil
    local r = { t = 1226, itemID = FISH, count = 1 }
    local ring = { bag(1220), bag(1221.001), bag(1221.001), chat(r), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.receipts = { r }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].t, w.receipts = 1221, {}
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a judgment can bound the last dispatch before a timeout", function()
    local w = window("1.1", 1100, { closes = 0, ended = "timeout", ev = { ready(1100, false, 0),
      ready(1101.001, false, 0), { t = 1220, e = "BAG_UPDATE_DELAYED" }, { t = 1221.001, e = "BAG_UPDATE_DELAYED" } } })
    w.cast = nil
    local judgment = { e = "CATCH_UNCONFIRMED", t = 1221.001, how = "none", confirmed = false, itemID = FISH }
    local ring = { w.ev[3], judgment, w.ev[4], chat({ t = 1226, itemID = FISH, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    judgment.t = 1221
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("another player's active chat cannot account for a missing own receipt", function()
    local r = { t = 1126, itemID = FISH, count = 1 }
    local other = chat(r)
    other.mine = false
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = {
      ready(1006, false, 0), { t = 1009, e = "BAG_UPDATE_DELAYED" }, other } })
    w.cast = nil
    local ring = { w.ev[2], chat(r), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].mine = false
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the receipt limit cannot excuse an observed loss after timeout", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, {}
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    local ring = { chat({ t = 1128, itemID = JUNK, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1132
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t, ring[1].mine = 1128, false
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later receipt cannot erase conflicting ownership in the active period", function()
    local a = { t = 1010, itemID = FISH, count = 1 }
    local b = { t = 1128, itemID = JUNK, count = 1 }
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0), chat(a) } })
    w.cast, w.receipts = nil, { a, b }
    local ring = { chat(a), chat(b), closed(8, 0) }
    ring[1].mine = false
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].mine = true
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].mine, ring[1].t = false, 1127
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an immediate judgment can force an untimed chat into the active period", function()
    local a = { t = 1010, itemID = FISH, count = 1 }
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0), chat(a) } })
    w.cast, w.receipts = nil, { a }
    local judgment = { t = 1010, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    local ring = { chat(a), judgment, closed(8, 0) }
    ring[1].t, ring[1].mine = nil, false
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1127
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the final timeout receipt and first unfiled chat must share an expiry", function()
    local w = window("1.1", 1100, { closes = 0, ended = "timeout", ev = {
      ready(1100, false, 0), ready(1101.001, false, 0) } })
    local r = { t = 1226.001, itemID = FISH, count = 1 }
    w.cast, w.receipts = nil, { r }
    local other = chat({ t = 1221, itemID = JUNK, count = 1 })
    other.mine = false
    local ring = { other, chat(r), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    other.t = 1221.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    r.t, ring[2].t, other.t = 1226, 1226, 1221
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later receipt can force a zone change into the active window", function()
    local w = window("1.1", 1100, { closes = 0, ended = "timeout",
      ev = { ready(1100, false, 0), ready(1101.001, false, 0) } })
    local r = { t = 1226.001, itemID = FISH, count = 1 }
    w.cast, w.receipts = nil, { r }
    local ring = { { t = 1221, e = "ZONE_CHANGED" }, chat(r), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1221.001
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1] = { t = 1221, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the last dispatch must still fit the repeat's latest possible expiry", function()
    local function bag(t) return { e = "BAG_UPDATE_DELAYED", t = t } end
    local w = window("1.1", 1100, { closes = 0, ended = "timeout", ev = { ready(1100, false, 0),
      ready(1101, false, 0), bag(1220), bag(1221), bag(1221.001) } })
    local r = { t = 1226, itemID = FISH, count = 1 }
    w.cast, w.receipts = nil, { r }
    local ring = { bag(1220), bag(1221.001), bag(1221.001), chat(r), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[2].t = 1101.001
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a later general copy can narrow the last receipt to a single tick", function()
    local w = window("1.1", 915.998, { closes = 0, ended = "timeout", ev = { ready(915.998, false, 0) } })
    local r = { t = 1040.998, itemID = FISH, count = 1 }
    w.cast, w.receipts = nil, { r }
    local ring = { { t = 1035.998, e = "ZONE_CHANGED" }, chat(r), closed(8, 0) }
    ring[2].t = 1041
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1040.998
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the final bag copy also tightens the dispatch at timeout", function()
    local function bag(t) return { e = "BAG_UPDATE_DELAYED", t = t } end
    local w = window("1.1", 920.997, { closes = 0, ended = "timeout", ev = {
      ready(920.997, false, 0), bag(1040), bag(1040.998) } })
    w.cast = nil
    local ring = { bag(1040), bag(1041), chat({ t = 1045.997, itemID = FISH, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1040.998
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a repeat cannot extend the active timeout beyond its own dispatch and one tick", function()
    local function bag(t) return { e = "BAG_UPDATE_DELAYED", t = t } end
    local w = window("1.1", 1100.009, { closes = 0, ended = "timeout", ev = {
      ready(1100.009, false, 0), ready(1220.011, false, 0), bag(1340), bag(1340.010), bag(1340.011) } })
    w.cast = nil
    local ring = { bag(1340), bag(1340.011), bag(1340.011), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1340.010
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("the previous window limits a timeout after the next opening is evicted", function()
    local a = window("1.1", 795.996, { closes = 0, ended = "next",
      ev = { ready(795.996, false, 1, JUNK, "0B0B01") } })
    local b = window("1.2", 915.998, { closes = 0, ended = "timeout",
      ev = { ready(915.998, false, 1, JUNK, "0B0B02") } })
    local r = { t = 1040.998, itemID = FISH, count = 1 }
    a.cast, b.cast, b.receipts = nil, nil, { r }
    local ring = { { t = 1037, e = "ZONE_CHANGED" }, chat(r), closed(8, 0) }
    ring[2].t = 1041
    local db = { schema = 1, capture = { windows = { a, b }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1040.998
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a zero item ID still triggers the recorder's receipt check after eviction", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast = nil
    local ring = { chat({ t = 1127, itemID = 0, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].itemID = nil
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a full list cannot exclude a receipt exactly at the timeout cutoff", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast, w.receipts = nil, {}
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    local ring = { chat({ t = 1131, itemID = JUNK, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1131.002
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1131.003
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, case in ipairs({ { 29, 1 }, { 29, 2 }, { 30, 1 } }) do
    local prior, late = case[1], case[2]
    T.it("a chat at the cutoff may log two displayed ticks later, " .. prior .. "+" .. late, function()
      local env, ctl, ns = setup()
      local opening = 1006.0004999999999
      ctl.clock, ctl.loot = opening, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      local w = cap(env).windows[1]
      local function receive()
        ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
          "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
      end
      ctl.clock = 1010
      for _ = 1, prior do receive() end
      ctl.clock = opening + 120 + 5
      if late == 2 then receive() end
      ns.capture.now = function() return 1131.0015000000001 end
      receive()
      local store = cap(env)
      local events = store.events
      T.eq(w.t0, 1006)
      T.eq(#w.receipts, 30)
      T.eq(w.receipts[30].t, prior == 29 and 1131 or 1010)
      T.eq(events[#events - 1].t, late == 2 and 1131 or 1010)
      T.eq(events[#events].t, 1131.002)
      -- With only the last chat, 29+1 and 29+2 look identical.
      -- Keeping the preceding copy distinguishes them.
      store.events, store.sessions = { events[#events], closed(8, 0) }, 2
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      if prior == 29 then
        table.insert(store.events, 1, events[#events - 1])
        T.eq(not not hasLine(Report.lines(env.AzerothAquariumDB), "score:"), late == 1)
      else
        store.events[1].t = 1131.003
        T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      end
    end)
  end

  T.it("a split can rule out receipt loss before a full buffer is checked", function()
    local a = window("1.1", 795.996, { closes = 0, ended = "next",
      ev = { ready(795.996, false, 1, JUNK, "0B0B01") } })
    local b = window("1.2", 915.998, { closes = 0, ended = "timeout",
      ev = { ready(915.998, false, 1, JUNK, "0B0B02") } })
    a.cast, b.cast = nil, nil
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      b.receipts[i], b.ev[i + 1] = r, chat(r)
    end
    local ring = { chat({ t = 1041, itemID = JUNK, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { a, b }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t = 1040.998
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a handler after expiry can exclude a lost receipt at capacity", function()
    local w = window("1.1", 1005, { closes = 0, ended = "timeout",
      ev = { ready(1005, false, 0), ready(1006, false, 0) } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 2] = r, chat(r)
    end
    local ring = { { t = 1125.999, e = "ZONE_CHANGED" },
      chat({ t = 1131.002, itemID = JUNK, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- A copy in the window can still be an active handler.
    -- Do not reuse it as proof that the receipt arrived too late.
    table.insert(w.ev, ring[1])
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(w.ev)
    ring[2].t = 1131
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1] = { t = 1125.999, e = "CATCH_UNCONFIRMED", how = "none", confirmed = false, itemID = FISH }
    ring[2].t = 1131.002
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 1, { e = "ZONE_CHANGED" })
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].catchUnitAt = ring[2].t
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a surviving zone and receipt can both follow evicted copies", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast = nil
    for i = 1, 29 do
      local r = { t = 1010, itemID = JUNK, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    w.ev[31] = { t = 1126, e = "ZONE_CHANGED" }
    w.receipts[30] = { t = 1126.001, itemID = FISH, count = 1 }
    local ring = { { t = 1126.001, e = "ZONE_CHANGED" }, chat(w.receipts[30]), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 1, chat(w.receipts[29]))
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  for _, replaced in ipairs({ false, true }) do
    T.it("a silent Fishing cast renews the filter and replaces the saved cast, replaced=" .. tostring(replaced), function()
      local env, ctl, ns = setup()
      ctl.clock = 1000
      ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", FISHING)
      ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      local store = cap(env)
      local opening = store.windows[1].cast
      ctl.clock = 1126.1
      ctl.slash("capture off")
      local before = #store.events
      if replaced then ns.Probe:OnEvent("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", FISHING) end
      T.eq(#store.events, before)
      ctl.slash("capture on")
      before = #store.events
      ctl.clock = 1126.2
      ns.Probe:OnEvent("BAG_UPDATE_DELAYED")
      T.eq(#store.events, before + (replaced and 1 or 0))
      if replaced then T.eq(store.events[#store.events].e, "BAG_UPDATE_DELAYED") end
      ctl.clock = 1127
      ns.Probe:OnEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player", "Cast-1", FISHING)
      T.eq(opening.stop and opening.stop.t, not replaced and 1127 or nil)
    end)
  end

  T.it("an item reply consumes its pending request even if the load fails", function()
    local env, ctl, ns = setup()
    ctl.clock, ctl.loot = 1006, { isFishing = true, slots = { slot(FISH) } }
    ns.Probe:OnEvent("LOOT_READY")
    local store = cap(env)
    local before = #store.events
    ns.Probe:OnEvent("GET_ITEM_INFO_RECEIVED", FISH, false)
    T.eq(#store.events, before + 1)
    T.eq(store.events[#store.events].itemID, FISH)
    ns.Probe:OnEvent("GET_ITEM_INFO_RECEIVED", FISH, true)
    T.eq(#store.events, before + 1)
  end)

  for _, extra in ipairs({ false, true }) do
    T.it("an active receipt can share its tick with a dropped chat, extra=" .. tostring(extra), function()
      local env, ctl, ns = setup()
      ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
      ns.Probe:OnEvent("LOOT_READY")
      local function receive()
        ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
          "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
      end
      ctl.clock = 1010
      for _ = 1, 29 do receive() end
      ctl.clock = 1126
      receive()
      ctl.clock = 1126.0004
      if extra then receive() end
      ns.Probe:Expire(ctl.clock)
      local store = cap(env)
      local w, events = store.windows[1], store.events
      T.eq(#w.receipts, 30)
      T.eq(w.receipts[30].t, 1126)
      T.eq(w.ev[#w.ev].t, 1126)
      T.eq(events[#events].t, 1126)
      store.events, store.sessions = { events[#events], closed(8, 0) }, 2
      T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
      local at = #events - (extra and 2 or 1)
      for i = #events - 1, at, -1 do table.insert(store.events, 1, events[i]) end
      T.eq(not not hasLine(Report.lines(env.AzerothAquariumDB), "score:"), not extra)
    end)
  end

  T.it("only the shorter active suffix can explain a lost chat", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    -- The first chat must be active. The second can either
    -- be the last active copy or a new message after expiry.
    local ring = { chat(w.receipts[29]), chat(w.receipts[30]), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[2].t = 1126
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- The recorder copies the text into both logs. An intact
    -- pair of different messages rules out the shorter match.
    local one, two = "You receive loot: " .. link(FISH) .. ".", "You receive loot: " .. link(FISH) .. "x1."
    w.ev[30].text, ring[1].text = one, one
    w.ev[31].text, ring[2].text = two, two
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].text = two
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- With neither payload intact, the first message still
    -- predates expiry. Complete eviction cannot explain it.
    ring[1].text = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, kind in ipairs({ "BAG_UPDATE_DELAYED", "ITEM_PUSH", "UNIT_SPELLCAST_FAILED", "ZONE_CHANGED" }) do
    T.it("an unmarked pause can allow a later " .. kind .. " after expiry", function()
      local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
      w.cast = nil
      for i = 1, 30 do
        local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
        w.receipts[i], w.ev[i + 1] = r, chat(r)
      end
      local spell = kind == "UNIT_SPELLCAST_FAILED" and CRAFT or nil
      table.insert(w.ev, 31, { e = kind, t = 1125.999, spellID = spell })
      local ring = { chat(w.receipts[29]), { e = kind, spellID = spell }, chat(w.receipts[30]), closed(8, 0) }
      ring[3].t = 1126
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      -- A visible Fishing SENT can explain the row. A stale
      -- SENT alone cannot rule out another during a silent pause.
      local sent = { e = "UNIT_SPELLCAST_SENT", t = 1100, spellID = 7620 } -- Data/FishingSpells.lua
      table.insert(w.ev, 30, sent)
      T.falsy(hasLine(Report.lines(db), "score:"))
      sent.t = 1085
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("a Fishing cast with capture off can expose a bag after a lost receipt", function()
    local bag = { t = 1141, e = "BAG_UPDATE_DELAYED" }
    local w = window("1.1", 1005, { closes = 0, ended = "timeout",
      ev = { ready(1005, false, 0), ready(1006, false, 0) } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 2] = r, chat(r)
    end
    w.ev[33] = { t = 1125.999, e = "ZONE_CHANGED" }
    local ring = { w.ev[33], chat({ t = 1131.002, itemID = JUNK, count = 1 }), bag, closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 3, { e = "CAPTURE_RESUMED", t = 1140 })
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- If capture resumes before the bag, Fishing can have
    -- renewed the context while its SENT went unrecorded.
    ring[2], ring[3], ring[4] = ring[3], bag, ring[2]
    ring[2].t, bag.t = 1126.1, 1126.2
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- Earlier recordings have no CAPTURE_RESUMED marker.
    table.remove(ring, 2)
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 2, { e = "UNIT_SPELLCAST_SENT", t = 1126.1, spellID = 7620 }) -- Data/FishingSpells.lua
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a stale cast cannot exclude a pause after a matched untimed chat", function()
    local a, b = 1125.999, 1126
    local sent = { e = "UNIT_SPELLCAST_SENT", t = 1085.999, spellID = 7620 } -- Data/FishingSpells.lua
    local w = window("1.1", 1005, { closes = 0, ended = "timeout",
      ev = { ready(1005, false, 0), ready(1006, false, 0) } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = i < 28 and 1010 or (i < 30 and a or b), itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 2] = r, chat(r)
    end
    table.insert(w.ev, 30, sent)
    table.insert(w.ev, 32, { t = a, e = "BAG_UPDATE_DELAYED" })
    table.insert(w.ev, 34, { t = a, e = "BAG_UPDATE_DELAYED" })
    local ring = { chat(w.receipts[28]), w.ev[32], chat(w.receipts[29]),
      { t = b, e = "BAG_UPDATE_DELAYED" }, chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = nil
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    sent.t = 1086
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an untimed chat before a possible loss still has its saved receipt time", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast.spell = 7620 -- Data/FishingSpells.lua
    for i = 1, 29 do
      local r = { t = i < 28 and 1010 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    table.insert(w.ev, 30, { e = "BAG_UPDATE_DELAYED", t = 1125.999 })
    w.receipts[30] = { t = 1126.001, itemID = FISH, count = 1 }
    local ring = { chat(w.receipts[28]), { e = "BAG_UPDATE_DELAYED" }, chat(w.receipts[29]),
      chat(w.receipts[30]), closed(8, 0) }
    ring[3].t, ring[4].t = nil, nil
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    w.cast.stop = { spell = 7620, t = 1127 }
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.cast.stop = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  for _, kind in ipairs({ "BAG_UPDATE_DELAYED", "ITEM_PUSH", "UNIT_SPELLCAST_FAILED", "GET_ITEM_INFO_RECEIVED" }) do
    T.it("a competing active suffix must account for the " .. kind .. " handler", function()
      local reply = kind == "GET_ITEM_INFO_RECEIVED"
      local w = window("1.1", 1006, { closes = 0, ended = "timeout",
        ev = { ready(1006, reply, reply and 1 or 0, JUNK) } })
      w.cast.spell = 7620 -- Data/FishingSpells.lua
      for i = 1, 30 do
        local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
        w.receipts[i], w.ev[i + 1] = r, chat(r)
      end
      local spell = kind == "UNIT_SPELLCAST_FAILED" and CRAFT or nil
      local id = reply and JUNK or nil
      table.insert(w.ev, 31, { e = kind, t = 1125.999, spellID = spell, itemID = id })
      local ring = { chat(w.receipts[29]), { e = kind, spellID = spell, itemID = id }, chat(w.receipts[30]), closed(8, 0) }
      ring[3].t = 1126
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
      if not reply then w.cast.stop = { spell = 7620, name = "Fishing", t = 1127 } end
      T.truthy(hasLine(Report.lines(db), "score:"))
      if not reply then
        -- Even an untimed chat must land by the receipt cutoff
        -- for the preceding filtered event to imply a loss.
        ring[3].t, w.cast.stop.t = nil, 1133
        T.truthy(hasLine(Report.lines(db), "score:"))
        w.cast.stop.t = 1131
        T.falsy(hasLine(Report.lines(db), "score:"))
        w.cast.stop.t = 1131.002
        T.truthy(hasLine(Report.lines(db), "score:"))
        ring[3].t, w.cast.stop = 1126, nil
        T.falsy(hasLine(Report.lines(db), "score:"))
        w.cast.start = { spell = 7620, name = "Fishing", t = 1127 }
        T.truthy(hasLine(Report.lines(db), "score:"))
      end
      -- Neither a pending request nor Fishing context is needed.
      w.ev[31], ring[2] = { e = "ZONE_CHANGED", t = 1125.999 }, { e = "ZONE_CHANGED" }
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  for _, kind in ipairs({ "GET_ITEM_INFO_RECEIVED", "BAG_UPDATE_DELAYED" }) do
    T.it("an impossible second " .. kind .. " cannot rule out receipt loss", function()
      local w = window("1.1", 1005, { closes = 0, ended = "timeout",
        ev = { ready(1005, true, 1, JUNK), ready(1006, true, 1, JUNK) } })
      w.cast.spell = 7620 -- Data/FishingSpells.lua
      for i = 1, 30 do
        local r = { t = 1010, itemID = FISH, count = 1 }
        w.receipts[i], w.ev[i + 2] = r, chat(r)
      end
      local function message(text) return { t = 1125.999, e = "UI_ERROR_MESSAGE", message = text } end
      local middle = { e = kind, t = 1125.999 }
      if kind == "GET_ITEM_INFO_RECEIVED" then middle.itemID = JUNK
      else w.cast.stop = { spell = 7620, t = 1127 } end
      w.ev[33], w.ev[34], w.ev[35] = message("A"), middle, message("B")
      local ring = { message("B"), middle, message("B"), chat({ t = 1131.002, itemID = JUNK, count = 1 }), closed(8, 0) }
      local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
      T.falsy(hasLine(Report.lines(db), "score:"))
      -- A zone change can happen twice, once on each side of expiry.
      w.ev[34], ring[2] = { e = "ZONE_CHANGED", t = middle.t }, { e = "ZONE_CHANGED", t = middle.t }
      T.truthy(hasLine(Report.lines(db), "score:"))
    end)
  end

  T.it("complete eviction can place the untimed chat safely after the receipt cutoff", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    w.cast.spell = 7620 -- Data/FishingSpells.lua
    w.cast.stop = { t = 1133, spell = 7620 }
    for i = 1, 30 do
      local r = { t = i < 30 and 1010 or 1126, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    local function push(t, bag) return { e = "ITEM_PUSH", t = t, bag = bag } end
    table.insert(w.ev, 31, push(1126, 1))
    table.insert(w.ev, push(1126, 2))
    local ring = { push(nil, 3), chat(w.receipts[30]), push(nil, 4), { e = "ZONE_CHANGED", t = 1140 }, closed(8, 0) }
    ring[2].t = nil
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- Even a plain Fishing SENT replaces the opening cast.
    -- It cannot precede a STOP still filed on that cast.
    table.insert(ring, 1, { e = "UNIT_SPELLCAST_SENT", spellID = 7620, t = 1127 })
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- The first channel event of either kind fills that part
    -- of the same snapshot until another SENT replaces it.
    ring[1].e = "UNIT_SPELLCAST_CHANNEL_STOP"
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[1].e = "UNIT_SPELLCAST_CHANNEL_START"
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.cast.start = { spell = 7620, t = 1130 }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.cast.start.t = 1127
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.cast.start, ring[1].e = nil, "UNIT_SPELLCAST_SENT"
    ring[1].t = 1133
    T.truthy(hasLine(Report.lines(db), "score:"))
    ring[1].t = nil
    table.insert(ring, 2, { e = "ZONE_CHANGED", t = 1132 })
    T.falsy(hasLine(Report.lines(db), "score:"))
    table.remove(ring, 1)
    table.remove(ring, 1)
    ring[2].t = 1126
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("a reply without an ID still needs an unused request after expiry", function()
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, true, 1, JUNK) } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    table.insert(w.ev, 31, { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = JUNK })
    local ring = { chat(w.receipts[29]), { e = "GET_ITEM_INFO_RECEIVED" }, chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = 1126
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- An ID absent from the only read cannot supply it either.
    ring[2].itemID = FISH
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.ev[1].n = 2
    w.ev[1].slots[2] = ready(1006, true, 1, FISH, "4E2A3B").slots[1]
    w.ev[1].slots[2].link = link(FISH)
    T.falsy(hasLine(Report.lines(db), "score:"))
    ring[2].itemID = nil
    T.falsy(hasLine(Report.lines(db), "score:"))
    -- Duplicate slots still create only one pending key.
    w.ev[1].slots[2] = w.ev[1].slots[1]
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- Earlier windows in this login could have left another request.
    w.id = "1.2"
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("expiry can force the final read inside the duplicate guard", function()
    local w = window("1.1", 1004, { closes = 0, ended = "timeout",
      ev = { ready(1004, true, 1, JUNK), ready(1006, true, 1, FISH) } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 2] = r, chat(r)
    end
    local function message(text) return { t = 1125.999, e = "UI_ERROR_MESSAGE", message = text } end
    w.ev[33] = message("A")
    w.ev[34] = { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = JUNK }
    w.ev[35] = message("B")
    local ring = { message("B"), { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999 },
      message("B"), chat({ t = 1131.002, itemID = JUNK, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    w.ev[1].t, w.t0 = 1003.999, 1003.999
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("even an active reply needs a request in the first window", function()
    local opening = ready(1006, false, 1, JUNK)
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { opening } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    local reply = { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = JUNK }
    table.insert(w.ev, 31, reply)
    local ring = { chat(w.receipts[29]), reply, chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = 1126
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    opening.isFishing = true
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  local function repeatRequest(separation, secondID, firstReply, fishing, openingCast)
    local first = ready(1006 - separation, true, 2, JUNK)
    first.slots[2] = ready(first.t, true, 1, FISH).slots[1]
    local w = window("1.1", first.t, { closes = 0, ended = "timeout", ev = {
      first, { e = "GET_ITEM_INFO_RECEIVED", t = first.t + 0.1, itemID = firstReply },
      ready(1006, fishing, secondID and 1 or 0, secondID) } })
    w.cast = openingCast
    for i = 1, 30 do
      local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 3] = r, chat(r)
    end
    table.insert(w.ev, 33, { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = JUNK })
    local ring = { chat(w.receipts[29]), { e = "GET_ITEM_INFO_RECEIVED" }, chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = 1126
    return hasLine(Report.lines({ schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }), "score:")
  end

  T.it("an anonymous reply can consume the request before it is renewed", function()
    T.falsy(repeatRequest(3, FISH, nil, true))
    T.falsy(repeatRequest(3, JUNK, nil, true))
    T.truthy(repeatRequest(3, JUNK, FISH, true))
    T.truthy(repeatRequest(3, nil, nil, true))
  end)

  T.it("a suppressed second read cannot create a pending request", function()
    T.truthy(repeatRequest(1, FISH2, FISH, true))
    T.truthy(repeatRequest(1, FISH2, nil, true))
    T.falsy(repeatRequest(3, FISH2, FISH, true))
  end)

  T.it("a non-fishing read needs a recent Fishing cast to renew a request", function()
    T.truthy(repeatRequest(3, FISH, FISH, false))
    T.falsy(repeatRequest(3, FISH, FISH, false, { t = 1000, spell = 7620 })) -- Data/FishingSpells.lua
    T.truthy(repeatRequest(3, FISH, FISH, false, { t = 970, spell = 7620 }))
  end)

  T.it("only one of many same-tick reads can have created requests", function()
    local reads = {}
    for i = 1, 24 do reads[i] = ready(1006, true, 1, i % 2 == 0 and FISH or JUNK) end
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = reads })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 24] = r, chat(r)
    end
    table.insert(w.ev, 54, { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = JUNK })
    local ring = { chat(w.receipts[29]), { e = "GET_ITEM_INFO_RECEIVED" }, chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = 1126
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- A pause before the window could have suppressed the earlier
    -- reads. The last one alone can now account for both replies.
    w.ev[24].n, w.ev[24].slots[2] = 2, w.ev[1].slots[1]
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("recognizes the recorder's event names and both general verdicts", function()
    local _, _, ns = setup()
    local recordedNames, events = {}, {}
    for _, keys in ipairs({ ns.Probe.EVENTS, ns.Probe.UNIT_EVENTS, { "CATCH_CONFIRMED", "CATCH_UNCONFIRMED" } }) do
      for _, key in ipairs(keys) do
        recordedNames[#recordedNames + 1] = key
        events[#events + 1] = { e = key }
      end
    end
    T.truthy(hasLine(Report.lines({ capture = { events = events } }), "last events: " .. table.concat(recordedNames, " > ")))
  end)

  T.it("an unresolved search for compatible requests cannot justify a score", function()
    local reads = {}
    for k = 1, 14 do
      -- Competing requests at each timestamp, with the only
      -- possible sources for these two replies together at the end.
      local t = 1006 - (14 - k) * 3
      reads[#reads + 1] = ready(t, true, 1, k == 14 and JUNK or FISH2)
      reads[#reads + 1] = ready(t, true, 1, k == 14 and FISH or FISH2)
      if k < 14 then reads[#reads + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 } end
    end
    local w = window("1.1", reads[1].t, { closes = 0, ended = "timeout", ev = reads })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = i < 29 and 1010 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 41] = r, chat(r)
    end
    table.insert(w.ev, 71, { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = JUNK })
    local ring = { chat(w.receipts[29]), { e = "GET_ITEM_INFO_RECEIVED", itemID = FISH },
      chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = 1126
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    -- A single candidate per item makes the conflicting
    -- pair conclusive before the unrelated choices begin.
    T.truthy(hasLine(Report.lines(db), "score:"))
    -- Multiple candidates for each item leave a search.
    local pair = window("1.1", 1005.8, { ev = { ready(1005.8, true, 1, JUNK), ready(1005.9, true, 1, FISH) } })
    table.insert(w.ev, 40, pair.ev[2])
    table.insert(w.ev, 40, pair.ev[1])
    local lines = Report.lines(db)
    T.falsy(hasLine(lines, "score:"))
    local row
    for i, line in ipairs(lines) do
      if line:find("window 1.1 at", 1, true) then row = i end
    end
    T.truthy(row)
    for i, event in ipairs(w.ev) do T.truthy(lines[row + i]:find(event.e, 1, true)) end
    for i, saved in ipairs(w.receipts) do
      local line = lines[row + #w.ev + i]
      T.truthy(line:find("  receipt ", 1, true) and line:find(saved.itemID .. "x1", 1, true))
    end
    T.truthy(hasLine(lines, "item request search limit reached, scoring and open questions skipped"))
    T.falsy(hasLine(lines, "damaged window list"))
    -- The middle reply and chat are the disputed suffix. The
    -- earlier chat was matched and the close is from a new login.
    local details = row + #w.ev + #w.receipts
    T.eq(lines[details + 1], "  disputed general events for window 1.1")
    T.eq(lines[details + 2], "    GetTime unknown GET_ITEM_INFO_RECEIVED itemID=" .. FISH)
    T.eq(lines[details + 3], "    GetTime 1126.000 CHAT_MSG_LOOT itemID=" .. FISH .. " count=1")
    T.falsy(hasLine(lines, "GetTime 8.000 LOOT_CLOSED"))
    ring[2].itemID = "<secret>"
    T.eq(Report.lines(db)[details + 2], "    GetTime unknown GET_ITEM_INFO_RECEIVED itemID=<secret>")
    ring[2].itemID, ring[2].message = {}, "unrelated text"
    T.eq(Report.lines(db)[details + 2], "    GetTime unknown GET_ITEM_INFO_RECEIVED itemID=unknown")
    ring[2].itemID, ring[2].message = FISH, nil
    -- A damaged name should not paste arbitrary text into the
    -- new detail lines or the general summary underneath.
    table.insert(ring, 4, { e = "EVENT\nunrelated text" })
    local malformed = Report.lines(db)
    T.eq(malformed[details + 4], "    GetTime unknown UNKNOWN")
    T.falsy(hasLine(malformed, "unrelated text"))
    ring[4].e = "UNRELATED_TEXT_123"
    T.falsy(hasLine(Report.lines(db), "UNRELATED_TEXT_123"))
    table.remove(ring, 4)
    -- The window alone can consume the whole search budget.
    local limited = assert(loadfile("tools/capture-report.lua"))()
    limited.REQUEST_LIMIT = 1
    db.capture.events = { ring[3], ring[4] }
    local empty = limited.lines(db)
    T.truthy(hasLine(empty, "item request search limit reached"))
    T.falsy(hasLine(empty, "disputed general events"))
    db.capture.events = ring
    local later = window("2.1", 8, { ev = { ready(8, false, 1, JUNK), closed(8, 0) } })
    later.cast = nil
    db.capture.windows[2] = later
    db.capture.events = { ring[1], ring[2], ring[3], later.ev[1], later.ev[2] }
    local both = Report.lines(db)
    T.eq(both[details + 1], "  disputed general events for window 1.1")
    T.truthy(both[details + 4]:find("window 2.1 at", 1, true))
    db.capture.windows[2] = nil
    db.capture.events = ring
    -- Without those earlier choices the conflict is conclusive.
    for _ = 1, 39 do table.remove(w.ev, 1) end
    w.t0 = w.ev[1].t
    T.truthy(hasLine(Report.lines(db), "score:"))
    T.falsy(hasLine(Report.lines(db), "disputed general events"))
  end)

  local function contestedLines(id, reads, consumed, prior, openingCast, firstChat, earlier, omitChat, report)
    local w = window(id, reads[1].t, { closes = 0, ended = "timeout", ev = reads })
    w.cast = openingCast
    local last = reads[#reads].t
    for i = 1, 30 do
      local r = { t = i == 1 and firstChat or last + 6, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[#w.ev + 1] = r, chat(r)
    end
    local at = last + 120
    local function message(text) return { t = at, e = "UI_ERROR_MESSAGE", message = text } end
    w.ev[#w.ev + 1] = message("A")
    w.ev[#w.ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = at, itemID = JUNK }
    w.ev[#w.ev + 1] = message("B")
    local ring = { message("B"), { e = "GET_ITEM_INFO_RECEIVED", t = at, itemID = consumed },
      message("B"), chat({ t = last + 125.002, itemID = JUNK, count = 1 }), closed(8, 0) }
    if omitChat then table.remove(ring, 4) end
    local windows = prior and { prior, w } or { w }
    if earlier then table.insert(windows, 1, earlier) end
    report = report or Report
    return report.lines({ schema = 1, capture = { windows = windows, events = ring, sessions = id == "2.1" and 3 or 2 } })
  end

  local function contestedReply(...)
    return hasLine(contestedLines(...), "score:")
  end

  T.it("a cast between a close and a repeat changes the pending item", function()
    local function trial(spell)
      local prior = window("1.1", 800, { ev = { ready(800, false, 0), closed(800.1, 0),
        { e = "UNIT_SPELLCAST_SENT", t = 800.5, spellID = spell }, ready(801, false, 1, FISH) } })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior, { t = 800.5, spell = spell })
    end
    T.truthy(trial(7620)) -- Data/FishingSpells.lua
    T.falsy(trial(FISHING)) -- synthetic spell absent from the recorder's list
  end)

  T.it("a paused Fishing cast can enable an inferred request at a repeat after a close", function()
    local function trial(later, stop, object)
      local repeatRead = ready(801, false, 1, FISH)
      if not object then repeatRead.slots[1].srcKind = "Creature" end
      local ev = { ready(800, false, 0), closed(800.1, 0), repeatRead }
      local prior = window("1.1", 800, { ev = ev })
      prior.cast = nil
      if stop then
        prior.cast = { t = 798, spell = FISHING, stop = { t = 802, spell = FISHING } }
        ev[4] = { e = "UNIT_SPELLCAST_CHANNEL_STOP", t = 802, spellID = FISHING }
      end
      local successor = later and { t = 900, spell = FISHING } or prior.cast
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior, successor)
    end
    T.truthy(trial(true, false, true))
    T.falsy(trial(false, false, true))
    T.falsy(trial(true, true, true))
    T.falsy(trial(true, false, false))
  end)

  T.it("a reply in a previous window needs a request even without a later reply", function()
    local prior = window("1.1", 800, { ev = { ready(800, false, 1, FISH),
      { e = "GET_ITEM_INFO_RECEIVED", t = 800.1 }, closed(801, 0) } })
    local w = window("1.2", 1006, { closes = 0, ended = "timeout", ev = { ready(1006, false, 0) } })
    prior.cast, w.cast = nil, nil
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 1] = r, chat(r)
    end
    local ring = { chat(w.receipts[30]), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { prior, w }, events = ring, sessions = 2 } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    prior.ev[1].isFishing = true
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("only unspent requests in the same login survive into another window", function()
    local function trial(consumed, reply, renew, id)
      local ev = { ready(800, true, 1, FISH) }
      if consumed then ev[2] = { e = "GET_ITEM_INFO_RECEIVED", t = 801, itemID = FISH } end
      local prior = window("1.1", 800, { closes = 0, ended = "timeout", ev = ev })
      prior.cast = nil
      local read = ready(1006, true, 1, JUNK)
      if renew then read.n, read.slots[2] = 2, ready(1006, true, 1, FISH).slots[1] end
      return contestedReply(id or "1.2", { read }, reply, prior)
    end
    T.falsy(trial(true, FISH))
    T.truthy(trial(false, FISH))
    T.falsy(trial(true, nil))
    T.truthy(trial(false, nil))
    T.truthy(trial(true, FISH, true))
    T.falsy(trial(false, FISH2))
    T.falsy(trial(false, FISH, false, "2.1"))
  end)

  T.it("a hidden slot count cannot create an item request from a populated list", function()
    local read = ready(1006, true, 2, JUNK)
    read.slots[2] = ready(1006, true, 1, FISH).slots[1]
    read.n = "<secret>"
    T.falsy(contestedReply("1.1", { read }, FISH))
    local w = window("1.1", 1006, { closes = 0, ended = "timeout", ev = { read } })
    local db = { schema = 1, capture = { windows = { w } } }
    T.falsy(hasLine(Report.lines(db), "score:"))
    read.slots = {}
    T.truthy(hasLine(Report.lines(db), "score:"))
  end)

  T.it("an earlier window can leave one request per item until its first reply", function()
    local function trial(reply, id)
      return contestedReply("1.2", { ready(1003, true, 0),
        { e = "GET_ITEM_INFO_RECEIVED", t = 1004, itemID = reply }, ready(1006, true, id and 1 or 0, id) }, FISH)
    end
    T.falsy(trial(FISH))
    T.truthy(trial(FISH2))
    T.truthy(trial(FISH, FISH))
  end)

  T.it("a rejoin keeps earlier requests in the same two-second interval", function()
    local function trial(reset)
      local ev = { ready(800, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = 800.1, itemID = FISH2 } }
      if reset then ev[#ev + 1] = closed(800.2, 0) end
      ev[#ev + 1] = ready(802, true, 1, FISH)
      ev[#ev + 1] = closed(802, 0)
      ev[#ev + 1] = ready(802, false, 0)
      local prior = window("1.1", 800, { closes = reset and 2 or 1, ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(false))
    T.truthy(trial(true))
  end)

  T.it("the next opening can force the prior requests inside the guard", function()
    local function trial(start)
      local ev = { ready(start, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = 884.1, itemID = FISH2 },
        ready(886.001, true, 1, FISH) }
      local prior = window("1.1", start, { closes = 0, ended = "timeout", ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(884.001))
    T.truthy(trial(884))
  end)

  T.it("a receipt before the next opening can shorten the prior request interval", function()
    local function trial(at)
      local ev = { ready(883.001, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = 883.1, itemID = FISH2 },
        ready(885.001, true, 1, FISH) }
      local prior = window("1.1", 883.001, { closes = 0, ended = "timeout", ev = ev })
      prior.cast, prior.receipts[1] = nil, { t = at, itemID = FISH, count = 1 }
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(1005))
    T.truthy(trial(1005.001))
  end)

  T.it("a single cast cannot outlast fifteen strict request intervals", function()
    local function trial(count, fishing, split, repeated)
      local ev = {}
      for i = 1, count do
        local at = 1006 - (count - i) * 2
        local read = ready(at, true, 1, FISH2)
        if i == 1 then read.n, read.slots[2] = 2, ready(at, true, 1, JUNK).slots[1] end
        ev[#ev + 1] = read
        if i < count then
          ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = at + 1, itemID = FISH2 }
        else
          ev[#ev] = ready(at, fishing, 1, FISH)
        end
      end
      local snapshot = { t = ev[1].t, spell = 7620 } -- Data/FishingSpells.lua
      if split then
        local first = table.remove(ev, 1)
        first.slots[1].srcTag, first.slots[2].srcTag = "0BEEF1", "0BEEF1"
        local prior = window("1.1", first.t, { closes = 0, ended = "next", ev = { first, table.remove(ev, 1) } })
        prior.cast = { t = snapshot.t, spell = snapshot.spell }
        if repeated then prior.ev[3] = ready(first.t + 1, false, 0) end
        return contestedReply("1.2", ev, FISH, prior, snapshot)
      end
      return contestedReply("1.1", ev, FISH, nil, snapshot)
    end
    T.falsy(trial(16, false))
    T.truthy(trial(15, false))
    T.truthy(trial(16, true))
    -- A silent SENT can share the opening millisecond. Another
    -- read without a close would have split if that had happened.
    T.truthy(trial(16, false, true))
    T.falsy(trial(16, false, true, true))
    T.truthy(trial(15, false, true, true))
  end)

  local function rejoinedCast(logged, request)
    -- Data/FishingSpells.lua. A silent repeat can share the
    -- recorded SENT millisecond, even after another logged SENT.
    local before = { ready(976, false, 0), closed(976, 0) }
    if logged then before[#before + 1] = { t = 976, e = "UNIT_SPELLCAST_SENT", spellID = 7620 } end
    local first = ready(request, true, 1, FISH2, "0BEEF1")
    first.n, first.slots[2] = 2, ready(request, true, 1, JUNK, "0BEEF1").slots[1]
    before[#before + 1] = first
    before[#before + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = 977, itemID = FISH2 }
    local prior = window("1.1", 976, { ended = "next", ev = before })
    if logged then prior.cast = nil else prior.cast = { t = 976, spell = 7620 } end
    local ev = {}
    for i = 1, 14 do
      local t = 976 + i * 2
      ev[#ev + 1] = ready(t, true, 1, FISH2)
      ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
    end
    ev[#ev + 1] = ready(1006, false, 1, FISH)
    return contestedReply("1.2", ev, FISH, prior, { t = 976, spell = 7620 })
  end

  T.it("a logged SENT can be silently replaced after a tied request", function()
    T.truthy(rejoinedCast(true, 976))
    T.truthy(rejoinedCast(false, 976))
  end)

  T.it("a later rejoin still spends time after every possible renewal", function()
    T.falsy(rejoinedCast(false, 976.001))
    T.falsy(rejoinedCast(true, 976.001))
  end)

  T.it("late dispatches after a close can force requests inside the guard", function()
    local function trial(at)
      local ev = { ready(800, false, 0), closed(800.5, 0), ready(800.501, true, 1, FISH2),
        { e = "GET_ITEM_INFO_RECEIVED", t = 801, itemID = FISH2 }, ready(802.5, true, 1, FISH),
        { e = "UI_ERROR_MESSAGE", t = at, message = "A" }, { e = "UI_ERROR_MESSAGE", t = at, message = "B" } }
      local prior = window("1.1", 800, { ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(805.501))
    T.truthy(trial(805.5))
  end)

  T.it("a late read cannot renew the request beyond the final dispatch tick", function()
    local function trial(at)
      local ev = { ready(800, false, 0), closed(800, 0), ready(800, false, 0),
        { e = "UI_ERROR_MESSAGE", t = at, message = "A" }, ready(803.002, true, 1, FISH2),
        { e = "GET_ITEM_INFO_RECEIVED", t = 804, itemID = FISH2 }, ready(805.002, true, 1, FISH) }
      local prior = window("1.1", 800, { ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(803.002))
    T.truthy(trial(803.001))
  end)

  T.it("a cast near expiry can skip an opening without a competing timestamp", function()
    local function trial(required)
      local ev = { ready(1023, true, 1, FISH2), { e = "UI_ERROR_MESSAGE", t = 1025, message = "A" } }
      if required then table.insert(ev, 2, { e = "GET_ITEM_INFO_RECEIVED", t = 1024, itemID = FISH2 }) end
      for i = 1, 14 do
        local t = 1023 + i * 2
        local read = ready(t, true, 1, FISH2)
        if i == 1 then read.n, read.slots[2] = 2, ready(t, true, 1, JUNK).slots[1] end
        ev[#ev + 1] = read
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1053, false, 1, FISH)
      return contestedReply("1.1", ev, FISH, nil, { t = 1023, spell = 7620 }) -- Data/FishingSpells.lua
    end
    T.truthy(trial(false))
    T.falsy(trial(true))
  end)

  T.it("a close resets one interval without renewing the Fishing cast", function()
    local function trial(second, duplicate)
      local before = { ready(976, true, 1, FISH2, "0BEEF1"),
        { e = "GET_ITEM_INFO_RECEIVED", t = 977, itemID = FISH2 },
        ready(978, true, 1, JUNK, "0BEEF1"), closed(978, 0) }
      if not second then before[3] = ready(978, duplicate == true, 0) end
      local prior = window("1.1", 976, { ended = "next", ev = before })
      prior.cast = { t = 976, spell = 7620 } -- Data/FishingSpells.lua
      local ev = {}
      for i = 1, 14 do
        local t = 976 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        if not second and i == 1 then ev[1].n, ev[1].slots[2] = 2, ready(t, true, 1, JUNK).slots[1] end
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, false, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, { t = 976, spell = prior.cast.spell })
    end
    T.falsy(trial(true))
    T.truthy(trial(false))
    T.truthy(trial(false, true))
  end)

  T.it("a mandatory split spends cast time even when the close resets requests", function()
    -- Fishing spell 7620 from Data/FishingSpells.lua
    local function trial(source, count, renew, overlap, silent)
      local at = 1006 - count * 2
      local before = { ready(at, false, source and 1 or 0, FISH, "0BEEF1"), closed(at + 1, 0) }
      if renew then before[3] = { e = "UNIT_SPELLCAST_SENT", t = at + 1, spellID = 7620 } end
      if not silent then table.insert(before, 2, ready(at + 0.5, false, 0)) end
      if overlap then
        before = { ready(at, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = at + 1, itemID = FISH2 },
          ready(at + 2, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = at + 2, itemID = FISH2 }, closed(at + 2, 0) }
        for _, i in ipairs({ 1, 3 }) do
          local sl = before[i].slots[1]
          sl.srcKind, sl.srcId = nil, nil
        end
      end
      if silent == "rejoin" then
        before = { before[1], closed(at, 0), ready(at + 0.5, false, 0), closed(at + 1, 0) }
      end
      local prior = window("1.1", at, { ended = "next", ev = before, closes = silent == "rejoin" and 2 or 1 })
      prior.cast = { t = at, spell = 7620 }
      local ev = {}
      for i = 1, count - 1 do
        local t = at + i * 2
        local read = ready(t, true, 1, FISH2)
        if i == 1 then read.n, read.slots[2] = 2, ready(t, true, 1, JUNK).slots[1] end
        ev[#ev + 1] = read
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, false, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, { t = at + (renew and 1 or 0), spell = 7620 })
    end
    T.falsy(trial(false, 15))
    T.truthy(trial(false, 15, false, false, true))
    T.truthy(trial(false, 15, false, false, "rejoin"))
    T.truthy(trial(false, 14))
    T.truthy(trial(true, 15))
    T.truthy(trial(false, 15, true))
    T.truthy(trial(false, 14, false, true))
    T.falsy(trial(false, 15, false, true))
  end)

  local function disputedAfter(windows, openingCast, inferred)
    local reads = { ready(1006, true, 1, JUNK), ready(1006, true, 1, FISH) }
    if inferred == "late" then
      -- The first request needs the cast. A later explicit
      -- fishing read can still supply the active reply.
      reads = { ready(1003, false, 1, JUNK), ready(1006, true, 1, FISH) }
    elseif inferred then
      -- Only this inference can provide the disputed reply.
      -- The active reply already has a source in an earlier window.
      reads = { ready(1006, false, 1, JUNK) }
    end
    local w = window("1." .. (#windows + 1), reads[1].t, { closes = 0, ended = "timeout", ev = reads })
    w.cast = openingCast
    windows[#windows + 1] = w
    for i = 1, 30 do
      local r = { t = i < 29 and 1012 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[#w.ev + 1] = r, chat(r)
    end
    table.insert(w.ev, #w.ev, { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = inferred and FISH or JUNK })
    local ring = { chat(w.receipts[29]), { e = "GET_ITEM_INFO_RECEIVED", itemID = inferred and JUNK or FISH },
      chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = 1126
    local db = { schema = 1, capture = { windows = windows, events = ring, sessions = 2 } }
    return Report.lines(db)
  end

  T.it("retrying from the first request must still cover its reply after six tails", function()
    local function trial(n)
      local start = 1003 - n * 5
      local function snapshot()
        -- Data/FishingSpells.lua
        return { t = start, spell = 7620, stop = { t = start + 1, spell = 7620 } }
      end
      local windows = {}
      for i = 1, n do
        local t = start + (i - 1) * 5
        local ev = { ready(t, false, 0), closed(t, 0) }
        if i == 1 then ev[3] = { e = "UNIT_SPELLCAST_CHANNEL_STOP", t = start + 1, spellID = 7620 } end
        windows[i] = window("1." .. i, t, { ev = ev, cast = snapshot() })
      end
      return hasLine(disputedAfter(windows, snapshot(), "late"), "score:")
    end
    T.falsy(trial(5))
    T.truthy(trial(6))
  end)

  T.it("a retained channel stop rules out a second cast before six tails", function()
    local function trial(n, stopped, rejoined)
      local start = 1006 - n * 5
      local function snapshot()
        local sent = { t = start, spell = 7620 } -- Data/FishingSpells.lua
        if stopped then sent.stop = { t = start + 1, spell = sent.spell } end
        return sent
      end
      local windows = {}
      for i = 1, n do
        local t = start + (i - 1) * 5
        local ev = { ready(t, true, 1, FISH), closed(t, 0) }
        if i == 1 and stopped then
          ev[3] = { e = "UNIT_SPELLCAST_CHANNEL_STOP", t = start + 1, spellID = 7620 }
        end
        if rejoined then
          for j = 0, 1 do
            local at = t + 1 + 3 * j
            ev[#ev + 1] = ready(at, true, 1, FISH2)
            ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = at, itemID = FISH2 }
          end
        end
        windows[i] = window("1." .. i, t, { ev = ev, cast = snapshot() })
      end
      local lines = disputedAfter(windows, snapshot(), true)
      T.falsy(hasLine(lines, "item request search limit reached"))
      return hasLine(lines, "score:")
    end
    T.falsy(trial(6, false))
    T.falsy(trial(5, true))
    T.falsy(trial(5, true, true))
    T.truthy(trial(6, true))
    T.truthy(trial(6, true, true))
  end)

  T.it("a rejoin cannot hide an interval already counted inside the split", function()
    local function reply(t) return { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 } end
    local function snapshot() return { t = 976, spell = 7620 } end -- Data/FishingSpells.lua
    local first = ready(976, true, 1, FISH2)
    first.n, first.slots[2] = 2, ready(976, true, 1, FISH).slots[1]
    local w = window("1.1", 976, { closes = 0, ended = "next", ev = { first, reply(976.1), ready(976.2, false, 0) } })
    local another = ready(976.5, false, 1, FISH2, "0BEEF1")
    local other = window("1.2", 976.5, { closes = 2, ended = "next", ev = {
      another, ready(978.1, true, 1, FISH2, "0BEEF1"), reply(978.1), closed(978.2, 0),
      ready(978.3, true, 1, FISH2, "0BEEF1"), reply(978.3), closed(978.4, 0) } })
    local ev = {}
    for i = 0, 12 do
      local t = (9787 + i * 21) / 10
      ev[#ev + 1] = ready(t, true, 1, FISH2, "0BEEF1")
      ev[#ev + 1] = reply((9788 + i * 21) / 10)
    end
    local sl = ev[1].slots[1]
    sl.srcKind, sl.srcId, sl.srcTag = nil, nil, nil
    local later = window("1.3", 978.7, { closes = 0, ended = "next", ev = ev })
    w.cast, other.cast, later.cast = snapshot(), snapshot(), snapshot()
    local lines = disputedAfter({ w, other, later }, snapshot(), true)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("an unrelated SENT does not add branches to a disputed request search", function()
    local windows = {}
    for i = 1, 10 do
      local t = i * 100
      local w = window("1." .. i, t, { ev = { ready(t, true, 1, FISH2), closed(t + 1, 0) } })
      w.cast = { t = t, spell = FISHING }
      windows[i] = w
    end
    local lines = disputedAfter(windows, { t = 1000, spell = FISHING }, false)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("fifteen independent closes consume no strict cast intervals", function()
    local windows = {}
    for i = 1, 15 do
      local t = 975 + i * 2
      local tag = i % 2 == 1 and "0BEEF1" or "4E2A3B"
      local read = ready(t, true, 1, FISH2, tag)
      if i == 1 then read.n, read.slots[2] = 2, ready(t, true, 1, FISH, tag).slots[1] end
      local w = window("1." .. i, t, { ended = "next", ev = { read,
        { e = "GET_ITEM_INFO_RECEIVED", t = t + 0.05, itemID = FISH2 }, closed(t + 0.1, 0) } })
      w.cast = { t = 976, spell = 7620 } -- Data/FishingSpells.lua
      windows[i] = w
    end
    local lines = disputedAfter(windows, { t = 976, spell = windows[1].cast.spell }, true)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("isolated reads do not spend the search budget of a later cast conflict", function()
    local windows = {}
    for i = 1, 10 do
      local tag = i % 2 == 1 and "0BEEF1" or "4E2A3B"
      local w = window("1." .. i, 976, { ended = "next", ev = { ready(976, true, 1, FISH, tag), closed(976, 0) } })
      w.cast = { t = 976, spell = 7620 } -- Data/FishingSpells.lua
      windows[i] = w
    end
    local ev = {}
    for i = 1, 15 do
      local t = 974 + i * 2
      ev[#ev + 1] = ready(t, true, 1, FISH2, "0BEEF1")
      ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
    end
    local prior = window("1.11", 976, { ended = "next", closes = 0, ev = ev })
    prior.cast = { t = 976, spell = windows[1].cast.spell }
    windows[11] = prior
    local lines = disputedAfter(windows, { t = 976, spell = windows[1].cast.spell }, true)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("resolve a cast conflict before branching on unrelated later reads", function()
    local ev = {}
    for i = 1, 15 do
      local t = 974 + i * 2
      ev[#ev + 1] = ready(t, true, 1, FISH2)
      ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
    end
    for _, fishing in ipairs({ false, true }) do
      local read = ready(1006, fishing, 2, FISH)
      read.slots[2] = ready(1006, fishing, 1, JUNK).slots[1]
      ev[#ev + 1] = read
    end
    for i = 1, 10 do
      ev[#ev + 1] = ready(1006 + i * 3, true, 0)
      ev[#ev + 1] = ready(1006 + i * 3, true, 0)
    end
    local lines = contestedLines("1.1", { unpack(ev) }, FISH, nil, { t = 976, spell = 7620 }) -- Data/FishingSpells.lua
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
    -- A hidden activation can force the same conflict.
    ev[3] = ready(978.5, true, 0)
    table.remove(ev, 4)
    lines = contestedLines("1.1", ev, FISH, nil, { t = 976, spell = 7620 })
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  local function tiedRequests(windows, openingCast, count)
    local ev = {}
    for i = 1, count do
      ev[i] = ready(1006, i == count, 2, JUNK)
      ev[i].slots[2] = ready(1006, i == count, 1, FISH).slots[1]
    end
    local w = window("1." .. (#windows + 1), 1006, { closes = 0, ended = "timeout", ev = ev })
    w.cast = openingCast
    windows[#windows + 1] = w
    for i = 1, 30 do
      local r = { t = i < 29 and 1012 or 1125.999, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[#w.ev + 1] = r, chat(r)
    end
    table.insert(w.ev, #w.ev, { e = "GET_ITEM_INFO_RECEIVED", t = 1125.999, itemID = JUNK })
    local ring = { chat(w.receipts[29]), { e = "GET_ITEM_INFO_RECEIVED", itemID = FISH },
      chat(w.receipts[30]), closed(8, 0) }
    ring[3].t = 1126
    return Report.lines({ schema = 1, capture = { windows = windows, events = ring, sessions = 2 } })
  end

  T.it("skip tied expired inferences before reconsidering required earlier requests", function()
    local windows = {}
    for i = 1, 15 do
      local t, tag = 974 + i * 2, i % 2 == 1 and "0BEEF1" or "4E2A3B"
      local ev = { ready(t, true, 1, FISH2, tag), { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 },
        ready(t + 2, true, 1, FISH2, tag), { e = "GET_ITEM_INFO_RECEIVED", t = t + 2, itemID = FISH2 }, closed(t + 2, 0) }
      local w = window("1." .. i, t, { ended = "next", ev = ev })
      w.cast = { t = 976, spell = 7620 } -- Data/FishingSpells.lua
      windows[i] = w
    end
    local lines = tiedRequests(windows, { t = 976, spell = windows[1].cast.spell }, 65)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("resolve an earlier hidden conflict before retrying later expired inferences", function()
    local function snapshot()
      return { t = 976, spell = 7620, stop = { t = 977, spell = 7620 } } -- Data/FishingSpells.lua
    end
    local ev = {}
    for i = 1, 10 do ev[i] = ready(876, true, 1, FISH2) end
    ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = 877, itemID = FISH2 }
    ev[#ev + 1] = ready(878.5, true, 0)
    for i = 2, 15 do
      local t = 876 + 2 * i
      ev[#ev + 1] = ready(t, i < 15, 1, FISH2)
      ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 }
    end
    ev[#ev + 1] = closed(906, 0)
    local windows = { window("1.1", 876, { ev = ev, cast = { t = 876, spell = 7620 } }) }
    for i = 1, 6 do
      local t = 971 + 5 * i
      local rows = { ready(t, false, 0), closed(t, 0) }
      if i == 1 then rows[3] = { t = 977, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 } end
      windows[i + 1] = window("1." .. (i + 1), t, { ev = rows, cast = snapshot() })
    end
    -- The first cast cannot supply the final FISH2 reply.
    -- Repeating the expired reads must not obscure that result.
    local lines = tiedRequests(windows, snapshot(), 111)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "damaged window list"))
  end)

  T.it("the first uncopied receipt can shorten an earlier request interval", function()
    local function trial(at)
      local ev = { ready(883.001, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = 883.1, itemID = FISH2 },
        ready(885.001, true, 1, FISH) }
      local prior = window("1.1", 883.001, { closes = 0, ended = "timeout", ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior, nil, at)
    end
    T.falsy(trial(1010))
    T.truthy(trial(1010.001))
  end)

  T.it("a copied receipt can force a late close before the next request", function()
    local function trial(at)
      local ev = { ready(800, false, 0), closed(800.5, 0), ready(800.501, true, 1, FISH2),
        { e = "GET_ITEM_INFO_RECEIVED", t = 801, itemID = FISH2 }, ready(802.5, true, 1, FISH) }
      ev[5].n, ev[5].slots[2] = 2, ready(802.5, true, 1, JUNK).slots[1]
      local prior = window("1.1", 800, { ended = "next", ev = ev })
      prior.cast, prior.receipts[1] = nil, { t = at, itemID = FISH, count = 1 }
      return contestedReply("1.2", { ready(803, false, 1, JUNK, "0BEEF1") }, FISH, prior, nil, at)
    end
    T.falsy(trial(805.501))
    T.truthy(trial(805.5))
  end)

  T.it("a later dispatch must follow the last request before a tail expires", function()
    local function trial(follow)
      local ev = { ready(1020.002, false, 0), closed(1020.002, 0), ready(1020.002, false, 0),
        { e = "UI_ERROR_MESSAGE", t = 1023.003, message = "A" }, ready(1023.003, true, 1, FISH2),
        { e = "GET_ITEM_INFO_RECEIVED", t = 1024, itemID = FISH2 }, ready(1025.003, true, 1, FISH) }
      if follow then ev[#ev + 1] = { e = "UI_ERROR_MESSAGE", t = 1025.003, message = "B" } end
      local prior = window("1.1", 1020.002, { ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1300, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(true))
    T.truthy(trial(false))
  end)

  T.it("a copied receipt can narrow the successor's opening with or without a close", function()
    local function trial(at, withClose)
      local prior = window("1.1", 1000, { closes = 0, ended = "next", ev = { ready(1000, false, 1, FISH2, "0BEEF1") } })
      prior.cast, prior.receipts[1] = nil, { t = at, itemID = FISH, count = 1 }
      if withClose then prior.closes, prior.ev[2] = 1, closed(1020.002, 0) end
      local ev = { ready(1020.002, true, 1, JUNK), ready(1022.002, true, 1, FISH) }
      return contestedReply("1.2", ev, FISH, prior, nil, at)
    end
    T.falsy(trial(1025.003))
    T.truthy(trial(1025.002))
    T.falsy(trial(1025.003, true))
    T.truthy(trial(1025.002, true))
  end)

  T.it("a source change opens a new window without resetting the request guard", function()
    local function trial(at)
      local prior = window("1.1", at, { closes = 0, ended = "next",
        ev = { ready(at, true, 1, FISH, "0BEEF1") } })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(1005))
    T.truthy(trial(1003))
  end)

  T.it("a suppressed read in the previous window cannot supply another item", function()
    local function trial(at, reset)
      local ev = { ready(800, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = 800.1, itemID = FISH2 } }
      if reset then ev[#ev + 1] = closed(800.2, 0) end
      ev[#ev + 1] = ready(at, true, 1, FISH)
      local prior = window("1.1", 800, { closes = reset and 1 or 0, ended = reset and "tail" or "timeout", ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(801, false))
    T.truthy(trial(801, true))
    T.truthy(trial(803, false))
  end)

  T.it("an empty fishing read can still suppress the final request", function()
    local function trial(t, fishing)
      return contestedReply("1.1", { ready(1002.5, true, 1, JUNK), ready(t, fishing, 0), ready(1006, true, 1, FISH) })
    end
    T.falsy(trial(1005, true))
    T.truthy(trial(1005, false))
    T.truthy(trial(1004, true))
  end)

  T.it("a close resets the earliest possible hidden activation", function()
    local function trial(fishing)
      local ev = { ready(800, false, 0), closed(800.1, 0), ready(800.2, fishing, 0), ready(801, true, 1, FISH) }
      local prior = window("1.1", 800, { ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(true))
    T.truthy(trial(false))
  end)

  T.it("a close after expiry can reset the guard without another saved close", function()
    local function trial(ending)
      local ev = { ready(1000, false, 0), closed(1000.1, 0), ready(1001, false, 0), ready(1005, true, 1, FISH) }
      local prior = window("1.1", 1000, { ended = ending, ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK, "0BEEF1") }, FISH, prior)
    end
    T.truthy(trial("tail"))
    -- A successor before expiry leaves no room for an unlogged close.
    local prior = window("1.1", 1000, { ended = "next", ev = { ready(1000, false, 0), closed(1001.5, 0),
      ready(1001.6, false, 0), ready(1005, true, 1, FISH) } })
    prior.cast = nil
    T.falsy(contestedReply("1.2", { ready(1006, true, 1, JUNK, "0BEEF1") }, FISH, prior))
  end)

  T.it("a rounded cast age can leave the inferred middle request optional", function()
    local function trial(sent)
      local ev = { ready(1002.5, true, 1, JUNK), ready(1005, false, 1, FISH2), ready(1006, true, 1, FISH) }
      return contestedReply("1.1", ev, FISH, nil, { t = sent, spell = 7620 }) -- Data/FishingSpells.lua
    end
    T.truthy(trial(975))
    T.falsy(trial(976))
    T.truthy(trial(974))
  end)

  T.it("a hidden activation can suppress a read before the first competing pair", function()
    local function trial(both)
      local final = ready(1006, true, 1, FISH)
      if both then final.n, final.slots[2] = 2, ready(1006, true, 1, JUNK).slots[1] end
      return contestedReply("1.1", { ready(1002.5, true, 1, JUNK), ready(1005, true, 0), final }, FISH)
    end
    T.truthy(trial(true))
    T.falsy(trial(false))
  end)

  T.it("a possible reset after expiry must precede the next opening", function()
    local function trial(fishing)
      local prior = window("1.1", 1000, { ev = { ready(1000, false, 0), closed(1000.1, 0),
        ready(1001, false, 0), ready(1005, true, 1, FISH) } })
      prior.cast = nil
      return contestedReply("1.2", { ready(1005.5, fishing, 0), ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(true))
    T.truthy(trial(false))
  end)

  T.it("a cast recent enough for the final read also covers the earlier object", function()
    local function trial(object)
      local first = ready(1006, false, object and 1 or 0, FISH2)
      local ev = { ready(1003.5, true, 1, JUNK), first, ready(1006, false, 1, FISH) }
      return contestedReply("1.1", ev, FISH, nil, { t = 976, spell = 7620 }) -- Data/FishingSpells.lua
    end
    T.falsy(trial(true))
    T.truthy(trial(false))
  end)

  T.it("a silent activation can survive an expired tail without a close", function()
    local function trial(relist)
      local ev = { ready(1000, false, 0), closed(1000.1, 0), ready(1001, false, 0), ready(1005, true, 1, FISH) }
      local prior = window("1.1", 1000, { ev = ev })
      prior.cast = nil
      local final = ready(1006, true, 1, JUNK)
      if relist then final.n, final.slots[2] = 2, ready(1006, true, 1, FISH).slots[1] end
      return contestedReply("1.2", { ready(1005.5, true, 0), final }, FISH, prior)
    end
    T.truthy(trial(true))
    T.falsy(trial(false))
  end)

  T.it("a final inference can require suppression of both earlier reads", function()
    local function trial(relist)
      local final = ready(1006, false, 1, FISH)
      if relist then final.n, final.slots[2] = 2, ready(1006, true, 1, JUNK).slots[1] end
      local ev = { ready(1003.5, true, 1, JUNK), ready(1006, false, 1, FISH2), final }
      return contestedReply("1.1", ev, FISH, nil, { t = 976, spell = 7620 }) -- Data/FishingSpells.lua
    end
    T.truthy(trial(true))
    T.falsy(trial(false))
  end)

  local function channelRequests(start, age, split, added)
    local first, second = ready(1001, true, 1, JUNK), ready(1003, true, 1, FISH)
    first.channelAge, second.channelAge = start, age
    first.channelSpell, second.channelSpell = 7620, 7620 -- Data/FishingSpells.lua
    local w = window("1.1", 1001, { closes = 0, ended = "timeout", ev = { first, second } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = i < 29 and 1010 or 1123, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 2] = r, chat(r)
    end
    table.insert(w.ev, 32, { e = "GET_ITEM_INFO_RECEIVED", t = 1123, itemID = JUNK })
    local ring = { chat(w.receipts[29]), { e = "GET_ITEM_INFO_RECEIVED" }, chat(w.receipts[30]), closed(8, 0) }
    local windows = { w }
    if split then
      local prior = window("1.1", 1001, { closes = 0, ended = "next", ev = { table.remove(w.ev, 1) } })
      prior.cast, first.slots[1].srcTag = nil, "0BEEF1"
      w.id, w.t0, windows = "1.2", 1003, { prior, w }
    elseif added == "odd" or added == "even" then
      local read = ready(1002, false, 0)
      read.channelAge, read.channelSpell = added == "odd" and 601 + 2 ^ -43 or 601, first.channelSpell
      table.insert(w.ev, 2, read)
    end
    return hasLine(Report.lines({ schema = 1, capture = { windows = windows, events = ring, sessions = 2 } }), "score:")
  end

  T.it("either request must fit before its inferred cast expires", function()
    local function trial(sent, earlier)
      local ev = { ready(999, false, 0), ready(1000, not earlier, 1, JUNK),
        ready(1002, earlier == true, 1, FISH), ready(1003.002, false, 0), ready(1004, false, 0) }
      local ages = { 15 + 2 ^ -12, 16, 18 + 2 ^ -13, 19 + 2 ^ -11, 20 }
      for i, read in ipairs(ev) do
        read.channelSpell, read.channelAge = 7620, ages[i] -- Data/FishingSpells.lua
      end
      ev[3].n, ev[3].slots[2] = 2, ready(1002, true, 1, FISH2).slots[1]
      ev[#ev + 1] = { t = 1004, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      local start = { t = 984, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = 7620 }
      table.insert(ev, 1, start)
      table.insert(ev, 1, ready(983, false, 0))
      local openingCast = { t = sent, spell = 7620, start = { t = 984, spell = 7620 } }
      return contestedReply("1.1", ev, FISH, nil, openingCast)
    end
    T.truthy(trial(972))
    T.falsy(trial(971.999))
    T.truthy(trial(970, true))
    T.falsy(trial(969.999, true))
  end)

  T.it("a later read can force the channel start onto a coarser grid", function()
    local function trial(at)
      local first, second, last = ready(64, true, 1, JUNK), ready(66, true, 1, FISH), ready(at, false, 0)
      first.channelAge, second.channelAge, last.channelAge = 32 + 2 ^ -12, 34 + 2 ^ -12, 35 + 2 ^ -11
      first.channelSpell, second.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local start = { t = 32, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = first.channelSpell }
      local final = ready(70, false, 0)
      final.channelSpell, final.channelAge = first.channelSpell, 38
      second.n, second.slots[2] = 2, ready(66, true, 1, FISH2).slots[1]
      local reply = { t = 66.5, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { ready(31, false, 0), start, first, second, reply, last, final }, FISH)
    end
    T.truthy(trial(67.001))
    T.falsy(trial(67.002))
  end)

  T.it("a forced coarser halfway alignment makes earlier finer ages exact", function()
    local function trial(second)
      local ev = {}
      for i, value in ipairs({ 7, second, 40, 42 }) do
        local at = math.floor(value) + 0.25
        local read = ready(at, true, 1, i == 1 and JUNK or i == 4 and FISH or FISH2)
        read.channelSpell, read.channelAge = 7620, value -- Data/FishingSpells.lua
        ev[#ev + 1] = read
        if i == 2 or i == 3 then ev[#ev + 1] = { t = at + 1, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } end
      end
      return contestedReply("1.1", ev, FISH)
    end
    T.truthy(trial(9.000244140625))
    T.falsy(trial(9))
  end)

  local function competingReplies(n, missing, early)
    local ev = { ready(10, true, 1, JUNK), ready(10.25, true, 1, FISH) }
    local unforced = early == "unforced" or early == "seed"
    local chain = early == "chain"
    if chain then ev[2] = nil end
    local competing = early == "owners"
    if competing then
      ev = { ready(7, true, 1, FISH2), ready(7, true, 1, FISH), ready(10, true, 1, JUNK), ready(10, true, 1, FISH2),
        { e = "GET_ITEM_INFO_RECEIVED", t = 10, itemID = FISH2 } }
    end
    if unforced then ev = {} end
    if early == "seed" then
      ev = { ready(10, true, 1, FISH2), { t = 10, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } }
    end
    local length = unforced and 9 or competing and 21 or chain and 16 or early and 32 or 1
    for i = 1, length do
      local at = 10 + i * 3
      if unforced then
        for _ = 1, 2 do
          local read = ready(at, true, 1, i == length and JUNK or FISH2)
          if i == length then read.n, read.slots[2] = 2, ready(at, true, 1, FISH).slots[1] end
          ev[#ev + 1] = read
        end
      else
        if early then ev[#ev + 1] = ready(at - 2, true, 1, FISH2) end
        ev[#ev + 1] = ready(at, true, 1, FISH2)
      end
      if not unforced or i < length then ev[#ev + 1] = { t = at, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } end
    end
    for _, read in ipairs(ev) do
      if read.slots and early ~= "plain" and not unforced then
        read.channelSpell, read.channelAge = 7620, read.t - 1 -- Data/FishingSpells.lua
      end
    end
    local last = ev[#ev].t
    if chain then last = last + 3 end
    ev[#ev + 1] = chain and ready(last, true, 1, FISH) or ready(last, false, 0)
    if early ~= "plain" and not unforced then ev[#ev].channelAge, ev[#ev].channelSpell = last - 1, ev[1].channelSpell end
    local w = window("1.1", ev[1].t, { closes = 0, ended = "timeout", ev = ev })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = last + 6, itemID = FISH, count = 1 }
      w.receipts[i], ev[#ev + 1] = r, chat(r)
    end
    local at, ring = last + 120, {}
    if competing then
      for _ = 1, n do ev[#ev + 1] = { e = "UI_ERROR_MESSAGE", t = at, message = "B" } end
    end
    ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = at, itemID = JUNK }
    for i = 1, n do
      ev[#ev + 1] = { e = "UI_ERROR_MESSAGE", t = at, message = "B" }
      ring[i] = { e = "UI_ERROR_MESSAGE", t = at, message = "B" }
    end
    ring[n + 1] = { t = at, e = "GET_ITEM_INFO_RECEIVED", itemID = missing and FISH2 or FISH }
    if competing then
      for i = 1, n do ring[n + 1 + i] = { e = "UI_ERROR_MESSAGE", t = at, message = "B" } end
    end
    ring[#ring + 1] = closed(8, 0)
    local report = Report
    if not early then
      -- Exercise the exact cutoff within both recorder caps.
      report = assert(loadfile("tools/capture-report.lua"))()
      report.REQUEST_LIMIT = 16
    end
    return report.lines({ schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } })
  end

  T.it("candidate reads must overlap the owners of required items before propagation", function()
    for _, n in ipairs({ 1, 48 }) do
      local lines = competingReplies(n, false, "owners")
      T.falsy(hasLine(lines, "item request search limit reached"))
      T.truthy(hasLine(lines, "score:"))
    end
  end)

  T.it("one unrelated source does not double charge the first pass", function()
    local lines = competingReplies(100, false, "seed")
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("unforced candidates cannot eliminate one another before the search", function()
    for _, n in ipairs({ 1, 100 }) do
      local lines = competingReplies(n, false, "unforced")
      T.falsy(hasLine(lines, "item request search limit reached"))
      T.truthy(hasLine(lines, "score:"))
    end
  end)

  T.it("a missing source still consumes the initial search step of each suffix", function()
    -- Each suffix plus one possible complete eviction.
    T.falsy(hasLine(competingReplies(15, true), "item request search limit reached"))
    T.truthy(hasLine(competingReplies(16, true), "item request search limit reached"))
  end)

  T.it("an impossible channel interval still counts once per suffix", function()
    T.falsy(hasLine(competingReplies(15), "item request search limit reached"))
    T.truthy(hasLine(competingReplies(16), "item request search limit reached"))
  end)

  T.it("a known channel contradiction comes before unrelated candidate passes", function()
    local lines = competingReplies(32, false, true)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "damaged window list"))
    local plain = competingReplies(32, false, "plain")
    T.falsy(hasLine(plain, "item request search limit reached"))
    T.truthy(hasLine(plain, "damaged window list"))
  end)

  T.it("a forced request chain does not search the excluded candidates again", function()
    local lines = competingReplies(32, false, "chain")
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("two replies on one instant must share an actual read", function()
    local function trial(second, other)
      local ev = {}
      for i = 1, 11 do
        for _ = 1, 2 do ev[#ev + 1] = ready(3 * i, true, 0) end
      end
      for i, t in ipairs({ 36, second }) do
        local id = other and i == 2 and JUNK or FISH2
        local read = ready(t, true, 1, id)
        if other == "shared" and i == 1 then read.n, read.slots[2] = 2, ready(t, true, 1, JUNK).slots[1] end
        ev[#ev + 1] = read
        ev[#ev + 1] = { t = t, e = "GET_ITEM_INFO_RECEIVED", itemID = id }
      end
      ev[#ev + 1] = ready(42, true, 1, JUNK)
      ev[#ev + 1] = ready(45, true, 1, FISH)
      for _, read in ipairs(ev) do
        if read.slots then read.channelSpell, read.channelAge = 7620, read.t - 1 end -- Data/FishingSpells.lua
      end
      local lines = contestedLines("1.1", ev, FISH)
      T.falsy(hasLine(lines, "item request search limit reached"))
      return hasLine(lines, "score:")
    end
    T.truthy(trial(39))
    T.falsy(trial(36))
    T.truthy(trial(36, "shared"))
    T.falsy(trial(36, "disjoint"))
  end)

  T.it("resolving one more request per pass shares the window search limit", function()
    local function trial(n, repeated, report)
      local ev = { ready(10, true, 1, JUNK) }
      for i = 1, n do
        local at = 10 + 3 * i
        ev[#ev + 1] = ready(at - 2, true, 1, FISH2)
        ev[#ev + 1] = ready(at, true, 1, FISH2)
        ev[#ev + 1] = { t = at, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      end
      ev[#ev + 1] = ready(13 + 3 * n, true, 1, FISH)
      return contestedLines("1.1", ev, repeated and FISH2 or FISH, nil, nil, nil, nil, repeated, report)
    end
    T.truthy(hasLine(trial(16), "score:"))
    -- Excluding impossible candidates now resolves the long
    -- stress case. A smaller limit still tests the cutoff.
    T.truthy(hasLine(trial(256), "score:"))
    local limited = assert(loadfile("tools/capture-report.lua"))()
    limited.REQUEST_LIMIT = 80
    local lines = trial(32, false, limited)
    T.truthy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
    T.truthy(hasLine(lines, "  +96.000 GET_ITEM_INFO_RECEIVED"))
    local settled = trial(32, true, limited)
    T.falsy(hasLine(settled, "item request search limit reached"))
    T.truthy(hasLine(settled, "score:"))
  end)

  local function forcedRequests(ages, offset, restart)
    local ev = {}
    local function add(age, item)
      local read = ready(age + offset, true, item and 1 or 0, item)
      read.channelSpell, read.channelAge = 7620, age -- Data/FishingSpells.lua
      ev[#ev + 1] = read
    end
    for i, age in ipairs(ages) do
      local required = restart and i < 3
      add(age, (required or i == #ages) and FISH2)
      if required then ev[#ev + 1] = { t = age + offset + 1, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } end
    end
    ev[#ev + 1] = { t = offset + ages[#ages] + 1, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
    if restart then
      for i = 1, 11 do
        add(42 + 3 * i)
        add(42 + 3 * i)
      end
      offset = 80
      ev[#ev + 1] = { e = "UNIT_SPELLCAST_CHANNEL_START", t = offset, spellID = 7620 }
      add(80)
    end
    add(160)
    add(260, JUNK)
    add(262, FISH)
    return contestedLines("1.1", ev, FISH)
  end

  T.it("a mandatory alignment does not implicate unrelated earlier requests", function()
    local ages = {}
    for i = 1, 12 do ages[i] = 5 + i * 3 end
    ages[13], ages[14] = 63, 65
    local lines = forcedRequests(ages, 0.25)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("a mandatory alignment on a second channel still lets the first be rechecked", function()
    local lines = forcedRequests({ 7, 9, 40, 42 }, 0.25, true)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.truthy(hasLine(lines, "score:"))
  end)

  T.it("simultaneous candidates with different ages remain separate", function()
    local function trial(age)
      local ev = {}
      for i, at in ipairs({ 470, 472, 513.25, 515.25, 515.25 }) do
        local read = ready(at, true, 1, i == 3 and JUNK or FISH2)
        read.channelSpell, read.channelAge = 7620, i == 5 and age or at - 1 -- Data/FishingSpells.lua
        if i >= 4 then read.n, read.slots[2] = 2, ready(at, true, 1, FISH).slots[1] end
        ev[#ev + 1] = read
        if i <= 2 or i == 5 then
          ev[#ev + 1] = { t = at, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
        end
      end
      return contestedReply("1.1", ev, FISH)
    end
    T.truthy(trial(514.250244140625))
    T.falsy(trial(514.25))
  end)

  T.it("a tie forced by later replies rules out an earlier pair before the search branches", function()
    local function trial(count, duplicate)
      local ev = { ready(470, true, 0), ready(472, true, 0), ready(472, true, 0) }
      for i = 1, count do
        for _ = 1, 2 do ev[#ev + 1] = ready(472 + i * 3, true, 0) end
      end
      ev[#ev + 1] = ready(513.25, true, 1, JUNK)
      if duplicate == "late" then ev[#ev + 1] = ready(513.25, true, 1, JUNK) end
      ev[#ev + 1] = ready(515.25, true, 1, FISH)
      if duplicate and duplicate ~= "late" then ev[#ev + 1] = ready(515.25, true, 1, FISH) end
      for _, read in ipairs(ev) do
        read.channelSpell, read.channelAge = 7620, read.t - 1 -- Data/FishingSpells.lua
      end
      if duplicate == "early" then ev[#ev - 1].channelAge = 514.25 - 2 ^ -12 end
      if duplicate == "late" then ev[#ev - 1].channelAge = 512.25 + 2 ^ -12 end
      if duplicate == "reply" then
        local source = ev[#ev - 2]
        source.n, source.slots[2] = 2, ready(source.t, true, 1, FISH2).slots[1]
        table.insert(ev, #ev, { e = "GET_ITEM_INFO_RECEIVED", t = 515.25, itemID = FISH2 })
      end
      local lines = contestedLines("1.1", ev, FISH)
      T.falsy(hasLine(lines, "item request search limit reached"))
      return hasLine(lines, "score:")
    end
    T.truthy(trial(1))
    T.truthy(trial(11))
    T.truthy(trial(11, true))
    T.truthy(trial(11, "reply"))
    T.truthy(trial(11, "late"))
    T.truthy(trial(11, "early"))
  end)

  T.it("an independently separated request still has to reach the next interval", function()
    local function trial(age)
      local first, middle, last = ready(270, true, 1, JUNK), ready(272, true, 1, FISH2), ready(274, true, 1, FISH)
      first.channelAge, middle.channelAge, last.channelAge = 99.49999999999994, 101.5, age
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local reply = { t = 273, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      -- Both replies are logged, so the later request cannot
      -- be dropped when testing an alternative alignment.
      last.n, last.slots[2] = 2, ready(274, true, 1, FISH2).slots[1]
      local secondReply = { t = 274, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { first, middle, reply, last, secondReply }, FISH)
    end
    T.truthy(trial(103.500244140625))
    T.falsy(trial(103.5))
  end)

  T.it("a later age conflict need not retry independent pairs forcing the same tie", function()
    local ev = {}
    for i = 11, 1, -1 do
      local at = 1002 - i * 5
      ev[#ev + 1] = ready(at, true, 0)
      ev[#ev + 1] = ready(at + 2, true, 0)
    end
    ev[#ev + 1] = ready(1002, true, 1, JUNK)
    ev[#ev + 1] = ready(1004, true, 1, FISH2)
    ev[#ev + 1] = { t = 1005, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
    ev[#ev + 1] = ready(1006, true, 1, FISH)
    for _, read in ipairs(ev) do
      if read.slots then read.channelSpell, read.channelAge = 7620, read.t - 402 end -- Data/FishingSpells.lua
    end
    local lines = contestedLines("1.1", ev, FISH)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("a later forced tie also restricts earlier requests on the channel", function()
    local function trial(age)
      local ev, u = {}, 2 ^ -48
      for i, value in ipairs({ 17, 19, age, 24 + 3 * u, 26 + 3 * u, 28 + 3 * u, 30 + 3 * u }) do
        local at = math.floor(value) + 1
        local read = ready(at, true, 1, i == 1 and JUNK or i == 7 and FISH or FISH2)
        read.channelSpell, read.channelAge = 7620, value -- Data/FishingSpells.lua
        ev[#ev + 1] = read
        if i > 1 and i < 7 then ev[#ev + 1] = { t = at + 1, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } end
      end
      return contestedReply("1.1", ev, FISH)
    end
    T.truthy(trial(21.000244140625))
    T.falsy(trial(21))
  end)

  T.it("check selected ages before branching on later simultaneous reads", function()
    local ev = { ready(1002, true, 1, JUNK), ready(1004, true, 1, FISH2),
      { t = 1005, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }, ready(1006, true, 1, FISH) }
    for i = 1, 11 do
      for _ = 1, 2 do ev[#ev + 1] = ready(1006 + 3 * i, true, 0) end
    end
    for _, read in ipairs(ev) do
      if read.slots then read.channelSpell, read.channelAge = 7620, read.t - 402 end -- Data/FishingSpells.lua
    end
    local lines = contestedLines("1.1", ev, FISH)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("a forced halfway alignment excludes odd neighbours of saved ages", function()
    local function trial(last)
      local ev = {}
      for i, age in ipairs({ 20 + 2 ^ -47, 22 + 2 ^ -47, 26, 28, last }) do
        local at = i < 3 and 19 + 2 * i or 21 + 2 * i
        local read = ready(at, true, 1, i == 1 and JUNK or i == 5 and FISH or FISH2)
        read.channelSpell, read.channelAge = 7620, age -- Data/FishingSpells.lua
        ev[#ev + 1] = read
        if i > 1 and i < 5 then ev[#ev + 1] = { t = at + 1, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } end
      end
      return contestedReply("1.1", ev, FISH)
    end
    T.truthy(trial(30.000244140625))
    T.falsy(trial(30))
  end)

  T.it("ages proving separation save the budget of a later age conflict", function()
    local ev = {}
    for i = 11, 1, -1 do ev[#ev + 1] = ready(1002 - i * 2, true, 0) end
    ev[#ev + 1] = ready(1002, true, 1, JUNK)
    ev[#ev + 1] = ready(1004, true, 1, FISH2)
    ev[#ev + 1] = { t = 1005, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
    ev[#ev + 1] = ready(1006, true, 1, FISH)
    for _, read in ipairs(ev) do
      if read.slots then read.channelSpell, read.channelAge = 7620, read.t - 402 end -- Data/FishingSpells.lua
    end
    for i = 1, 11 do ev[i].channelAge = ev[i].channelAge - (12 - i) / 16384 end
    local lines = contestedLines("1.1", ev, FISH)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("the first of two recorded starts must follow the preceding request", function()
    local function trial(age, added)
      local opening, first = ready(1000, false, 0), ready(1000, true, 1, FISH2)
      local middle, empty, last = ready(1002, true, 1, FISH2), ready(1002.001, false, 0), ready(1004, true, 1, FISH)
      local ages = { 0, 2 / 4096, 2, age, 1 }
      for i, read in ipairs({ opening, first, middle, empty, last }) do
        read.channelAge, read.channelSpell = ages[i], 7620 -- Data/FishingSpells.lua
      end
      local function start(t) return { t = t, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = middle.channelSpell } end
      local earlier = { t = 1001, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      last.n, last.slots[2] = 2, ready(1004, true, 1, JUNK).slots[1]
      local reply = { t = 1003, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      local ev = { opening, first, earlier, middle, start(1002), empty, start(1003), reply, last }
      if added then
        local extra = ready(1002, false, 0)
        extra.channelSpell, extra.channelAge = middle.channelSpell, middle.channelAge
        table.insert(ev, 5, extra)
      end
      return contestedReply("1.1", ev, FISH)
    end
    T.truthy(trial(4 / 4096))
    T.truthy(trial(4 / 4096, true))
    T.falsy(trial(7 / 4096))
    T.falsy(trial(7 / 4096, true))
  end)

  T.it("the next opening can narrow the preceding close before a receipt", function()
    local function trial(age, copied, split)
      local first, last = ready(600, false, 1, JUNK), ready(601.001, false, 1, FISH, "0BEEF1")
      first.channelSpell, last.channelSpell = 7620, 7620 -- Data/FishingSpells.lua
      first.channelAge, last.channelAge = 1 / 4096, age
      local r = { t = 605, itemID = FISH, count = 1 }
      local a = window("1.1", 600, { ended = "next", ev = { first, closed(600, 0) } })
      local b = window("1.2", 601.001, { closes = 0, ended = "timeout", ev = { last }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      local windows = { a, b }
      if split then
        local read = ready(600.5, false, 1, JUNK, "C0FFEE")
        read.channelAge, read.channelSpell = 0.5 + 1 / 4096, first.channelSpell
        local middle = window("1.2", 600.5, { closes = 0, ended = "next", ev = { read } })
        middle.cast, middle.receipts[1], b.id = nil, r, "1.3"
        table.insert(windows, 2, middle)
      end
      return hasLine(Report.lines({ schema = 1, capture = { windows = windows } }), "score:")
    end
    local tick = 2 ^ -43
    local limit = 1 + 1 / 4096 + tick
    T.truthy(trial(limit, true))
    T.truthy(trial(limit + tick, false))
    T.falsy(trial(limit, false))
    T.truthy(trial(limit, true, true))
    T.truthy(trial(limit + tick, false, true))
    T.falsy(trial(limit, false, true))
  end)

  T.it("a later split does not change the age observed before a close", function()
    local function trial(at, copied)
      local first, last = ready(600, false, 0), ready(603, false, 0)
      first.channelSpell, last.channelSpell = 7620, 7620 -- Data/FishingSpells.lua
      first.channelAge, last.channelAge = 1, 4
      local r = { t = at, itemID = FISH, count = 1 }
      local a = window("1.1", 600, { ended = "next", ev = { first, closed(601, 0) } })
      local b = window("1.2", 603, { closes = 0, ended = "timeout", ev = { last }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
    end
    -- The close can happen at 601 and the receipt at 606.0002.
    T.truthy(trial(606, true))
    T.falsy(trial(605.999, false))
    T.truthy(trial(606, false))
  end)

  T.it("a possible restart cannot excuse a missing copy after a close", function()
    local function trial(age, copied, withOpening)
      local first, later, last = ready(600, false, 1, JUNK), ready(601.001, false, 0), ready(602, false, 1, FISH, "0BEEF1")
      first.channelSpell, later.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      first.channelAge, later.channelAge, last.channelAge = 1 / 4096, age, 2 + 1 / 4096
      local ev = { first, closed(600, 0), { t = 601.001, e = "ZONE_CHANGED" }, later }
      if withOpening then
        local opening = ready(600, false, 0)
        opening.channelSpell, opening.channelAge = first.channelSpell, 0
        table.insert(ev, 1, opening)
      end
      local r = { t = 605, itemID = FISH, count = 1 }
      local a = window("1.1", 600, { ended = "next", ev = ev })
      local b = window("1.2", 602, { ended = "timeout", closes = 0, ev = { last }, receipts = { r } })
      a.cast, b.cast = nil, nil
      if copied then a.receipts[1] = r end
      return hasLine(Report.lines({ schema = 1, capture = { windows = { a, b } } }), "score:")
    end
    local tick = 2 ^ -43
    local limit = 1 + 1 / 4096 + tick
    T.truthy(trial(limit, true))
    T.truthy(trial(limit + tick, false))
    T.falsy(trial(limit, false))
    T.truthy(trial(limit, true, true))
    T.truthy(trial(limit + tick, false, true))
    T.falsy(trial(limit, false, true))
  end)

  T.it("a saved channel start must respect the final timeout", function()
    local function trial(age, recorded, second)
      local opening, first = ready(880, false, 0), ready(880, true, 1, JUNK)
      local middle, last = ready(882, true, 1, FISH), ready(884.001, false, 0)
      local ages = { 0, 2 / 4096, recorded and 1.5 or 2, age }
      for i, read in ipairs({ opening, first, middle, last }) do
        read.channelAge, read.channelSpell = ages[i], 7620 -- Data/FishingSpells.lua
      end
      local ev = { opening, first, middle, last }
      if recorded then
        table.insert(ev, 3, { t = 880.5, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = middle.channelSpell })
      end
      if second then
        table.insert(ev, #ev, { t = 882, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = middle.channelSpell })
      end
      local prior = window("1.1", 880, { ended = "timeout", closes = 0, ev = ev })
      prior.cast = nil
      local nextRead = ready(1004, false, 0)
      nextRead.channelSpell, nextRead.channelAge = middle.channelSpell, 0
      return contestedReply("1.2", { nextRead }, FISH, prior)
    end
    T.truthy(trial(3.5 + 2 / 4096, true))
    T.falsy(trial(3.5 + 3 / 4096, true))
    T.truthy(trial(4 + 2 / 4096, false))
    T.falsy(trial(4 + 3 / 4096, false))
    T.truthy(trial(2 + 2 / 4096, true, true))
    T.falsy(trial(2 + 3 / 4096, true, true))
  end)

  T.it("a saved channel start cannot precede the middle request", function()
    local function trial(age)
      local opening, first = ready(1000, false, 0), ready(1000, true, 1, FISH2)
      local middle, last = ready(1002, true, 1, FISH2), ready(1004, true, 1, FISH)
      local ages = { 0, 2 / 4096, 2, age }
      for i, read in ipairs({ opening, first, middle, last }) do
        read.channelAge, read.channelSpell = ages[i], 7620 -- Data/FishingSpells.lua
      end
      local start = { t = 1002, e = "UNIT_SPELLCAST_CHANNEL_START", spellID = middle.channelSpell }
      local earlier = { t = 1001, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      last.n, last.slots[2] = 2, ready(1004, true, 1, JUNK).slots[1]
      local reply = { t = 1003, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { opening, first, earlier, middle, start, reply, last }, FISH)
    end
    T.truthy(trial(2))
    T.falsy(trial(2 + 3 / 4096))
  end)

  T.it("an intervening odd age rules out rounding both requests halfway", function()
    T.falsy(channelRequests(600, 602, false, "even"))
    T.truthy(channelRequests(600, 602, false, "odd"))
  end)

  T.it("a later age limits how late the middle request can follow a restart", function()
    local function trial(age)
      local first, middle, last = ready(1000, true, 1, JUNK), ready(1002, true, 1, FISH2), ready(1004, true, 1, FISH)
      first.channelAge, middle.channelAge, last.channelAge = 0, 2 - 1 / 2048, age
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local reply = { t = 1003, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { first, middle, reply, last }, FISH)
    end
    T.truthy(trial(4 + 1 / 4096))
    T.falsy(trial(4 + 3 / 4096))
  end)

  T.it("well separated requests do not spend the budget of a later age conflict", function()
    local ev = {}
    for i = 11, 1, -1 do ev[#ev + 1] = ready(1002 - i * 3, true, 0) end
    ev[#ev + 1] = ready(1002, true, 1, JUNK)
    ev[#ev + 1] = ready(1004, true, 1, FISH2)
    ev[#ev + 1] = { t = 1005, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
    ev[#ev + 1] = ready(1006, true, 1, FISH)
    for _, read in ipairs(ev) do
      if read.slots then read.channelSpell, read.channelAge = 7620, read.t - 402 end -- Data/FishingSpells.lua
    end
    local lines = contestedLines("1.1", ev, FISH)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("an item request before a rejoin must fit the opening deadline", function()
    local function trial(openingAge)
      local first, second = ready(220, true, 1, JUNK), ready(220, false, 1, FISH2, "0BEEF1")
      local request, rejoin = ready(222, true, 1, FISH, "0BEEF1"), ready(222, false, 0)
      local ages = { 99.5, openingAge, 101.5, 101.5 }
      for i, read in ipairs({ first, second, request, rejoin }) do
        read.channelSpell, read.channelAge = 7620, ages[i] -- Data/FishingSpells.lua
      end
      local a = window("1.1", 220, { ended = "next", closes = 0, ev = { first } })
      local b = window("1.2", 220, { ended = "next", closes = 2,
        ev = { second, request, closed(222, 0), rejoin, closed(222, 0) } })
      a.cast, b.cast = nil, nil
      local last = ready(222.25, false, 0)
      last.channelAge, last.channelSpell = 101.75, first.channelSpell
      return contestedReply("1.3", { last }, FISH, b, nil, nil, a)
    end
    T.truthy(trial(99.500244140625))
    T.falsy(trial(99.5))
  end)

  T.it("a newer split can supersede earlier requests on the same channel", function()
    local epoch, shift
    local function sample(t, id)
      local read = ready(t, true, 1, id)
      read.slots[1].srcKind, read.slots[1].srcId = nil, nil
      read.channelSpell, read.channelAge = 7620, t - epoch + shift -- Data/FishingSpells.lua
      return read
    end
    local function reply(t, id) return { t = t, e = "GET_ITEM_INFO_RECEIVED", itemID = id } end
    local function work(n, tie, alternate)
      local t = alternate and 505 or 1002
      epoch, shift = alternate and 226 or 402, 0
      local windows = {}
      for i = 1, n do
        -- Cross the next power of two, then alternate the low
        -- bit of the age while keeping the initial halfway tie.
        local gap = alternate and i <= 3 and 104 or 6
        shift = alternate and i >= 6 and i % 2 == 0 and 2 ^ -43 or 0
        local w = window("1." .. i, t, { ended = "next", ev = { sample(t, JUNK), reply(t + 1, JUNK),
          sample(t + (tie and i == 1 and 2 or 3), FISH2), reply(t + 3.5, FISH2), closed(t + gap - 2, 0) } })
        w.cast, windows[i], t = nil, w, t + gap
      end
      local count = 0
      local function measure(db)
        windows[n + 1] = db.capture.windows[1]
        db.capture.windows = windows
        local hook, mask, interval = debug.gethook()
        debug.sethook(function() count = count + 1 end, "", 1000)
        local ok, lines = pcall(Report.lines, db)
        debug.sethook(hook, mask, interval)
        assert(ok, lines)
        return lines
      end
      -- A later observation raises the lower bound for START.
      if alternate then epoch, shift = epoch + 1 / 4096, 0 end
      local ev = { sample(t, JUNK), sample(t + 3, FISH) }
      T.truthy(contestedReply("1." .. (n + 1), ev, FISH, nil, nil, nil, nil, nil, { lines = measure }))
      return count
    end
    for _, tie in ipairs({ false, true }) do
      local small, large = work(32, tie), work(64, tie)
      T.truthy(large < 2.5 * small)
    end
    local small, large = work(16, true, true), work(32, true, true)
    T.truthy(large < 2.5 * small)
  end)

  T.it("a single request after a close carries the earlier minimum into the split", function()
    local function trial(age, selected)
      local first, second = ready(1002, true, 1, JUNK), ready(1004, true, 1, FISH2)
      local third, last = ready(1004, selected, 1, FISH, "0BEEF1"), ready(1006, false, 0)
      local ages = { 600, 602, 602, age }
      for i, read in ipairs({ first, second, third, last }) do
        read.channelSpell, read.channelAge = 7620, ages[i] -- Data/FishingSpells.lua
      end
      local a = window("1.1", 1002, { ended = "next", ev = { first, second,
        { t = 1004, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }, closed(1004, 0) } })
      local b = window("1.2", 1004, { ended = "next", ev = { third, closed(1005, 0) } })
      a.cast, b.cast = nil, nil
      if not selected then table.remove(a.ev, 3) end
      return contestedReply("1.3", { last }, selected and FISH or FISH2, b, nil, nil, a)
    end
    T.truthy(trial(604.000244140625, true))
    T.truthy(trial(604.000244140625, false))
    T.falsy(trial(604, false))
    T.falsy(trial(604, true))
  end)

  T.it("a timeout narrows the latest possible restart on an earlier read", function()
    local function trial(age)
      local first, middle, last = ready(880, true, 1, JUNK), ready(882, true, 1, FISH2), ready(884.001, true, 1, FISH)
      first.channelAge, middle.channelAge, last.channelAge = 1 / 2048, 2, age
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local reply = { t = 883, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      local prior = window("1.1", 880, { ended = "timeout", closes = 0, ev = { first, middle, reply, last } })
      prior.cast = nil
      local opening = ready(1004, false, 0)
      opening.channelSpell, opening.channelAge = first.channelSpell, 0
      return contestedReply("1.2", { opening }, FISH, prior)
    end
    T.truthy(trial(4 + 3 / 4096))
    T.falsy(trial(4 + 5 / 4096))
  end)

  T.it("a restart between requests cannot be later than the final channel start", function()
    local function trial(age)
      local first, middle, last = ready(1000, true, 1, JUNK), ready(1002, true, 1, FISH2), ready(1004, true, 1, FISH)
      first.channelAge, middle.channelAge, last.channelAge = 1 / 2048, 2, age
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local reply = { t = 1003, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { first, middle, reply, last }, FISH)
    end
    T.truthy(trial(4 + 3 / 4096))
    T.falsy(trial(4 + 5 / 4096))
  end)

  T.it("an empty read can bound a restart between earlier requests", function()
    local function trial(age)
      local first, middle, last = ready(1000, true, 1, JUNK), ready(1002, true, 1, FISH), ready(1004, false, 0)
      first.channelAge, middle.channelAge, last.channelAge = 1 / 2048, 2, age
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      return contestedReply("1.1", { first, middle, last }, FISH)
    end
    T.truthy(trial(4 + 3 / 4096))
    T.falsy(trial(4 + 5 / 4096))
  end)

  T.it("a close cannot reverse the age of two selected requests", function()
    local function trial(age)
      local first, second = ready(1002, true, 1, JUNK), ready(1004, true, 1, FISH2)
      local third, last = ready(1004, true, 1, FISH2, "0BEEF1"), ready(1006, true, 1, FISH, "0BEEF1")
      local ages = { 600, 602, 602, age }
      for i, read in ipairs({ first, second, third, last }) do
        read.channelSpell, read.channelAge = 7620, ages[i] -- Data/FishingSpells.lua
      end
      local prior = window("1.1", 1002, { ended = "next", ev = { first, second,
        { t = 1004, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }, closed(1004, 0) } })
      prior.cast = nil
      local reply = { t = 1005, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.2", { third, reply, last }, FISH, prior)
    end
    T.truthy(trial(604.000244140625))
    T.falsy(trial(604))
  end)

  T.it("a mandatory split carries the selected minimum into the following request", function()
    local function trial(age)
      local first, second = ready(1102, true, 1, JUNK), ready(1104, true, 1, FISH2, "0BEEF1")
      local third, last = ready(1106, true, 1, FISH2), ready(1108, true, 1, FISH)
      third.slots[1].srcKind, third.slots[1].srcId, third.slots[1].srcTag = nil, nil, nil
      local ages = { 998, 1000, 1002, age }
      for i, read in ipairs({ first, second, third, last }) do
        read.channelSpell, read.channelAge = 7620, ages[i] -- Data/FishingSpells.lua
      end
      local a = window("1.1", 1102, { ended = "next", closes = 0, ev = { first } })
      local b = window("1.2", 1104, { ended = "next", ev = { second,
        { t = 1105, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }, closed(1105, 0) } })
      a.cast, b.cast = nil, nil
      local reply = { t = 1107, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.3", { third, reply, last }, FISH, b, nil, nil, a)
    end
    T.truthy(trial(1004.000244140625))
    T.falsy(trial(1004))
  end)

  T.it("an odd lower endpoint cannot supply two consecutive request intervals", function()
    local function trial(age)
      local first, middle, last = ready(45, true, 1, JUNK), ready(47, true, 1, FISH2), ready(49, true, 1, FISH)
      first.channelAge, middle.channelAge, last.channelAge = age, 42.00000000000001, 44.00000000000001
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local reply = { t = 48, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { first, middle, reply, last }, FISH)
    end
    T.truthy(trial(40))
    T.falsy(trial(40.00000000000001))
  end)

  T.it("the request before a close also bounds the following mandatory split", function()
    local function trial(age)
      local first, middle = ready(1002, true, 1, JUNK), ready(1004, true, 1, FISH, "0BEEF1")
      local last = ready(1006, false, 0)
      first.channelAge, middle.channelAge, last.channelAge = 600, 602, age
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local a = window("1.1", 1002, { ended = "next", closes = 0, ev = { first } })
      local b = window("1.2", 1004, { ended = "next", ev = { middle, closed(1005, 0) } })
      a.cast, b.cast = nil, nil
      return contestedReply("1.3", { last }, FISH, b, nil, nil, a)
    end
    T.truthy(trial(604.000244140625))
    T.falsy(trial(604))
  end)

  T.it("a carried minimum can force the first age onto an excluded midpoint", function()
    local function trial(age)
      local first, middle, last = ready(1002, true, 1, JUNK), ready(1004, true, 1, FISH2), ready(1006, true, 1, FISH)
      first.channelAge, middle.channelAge, last.channelAge = age, 1000, 1002
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local reply = { t = 1005, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { first, middle, reply, last }, FISH)
    end
    T.truthy(trial(998 + 2 * 2 ^ -43))
    T.falsy(trial(998 + 3 * 2 ^ -43))
  end)

  T.it("consecutive requests cannot require two different halfway alignments", function()
    local function trial(age, close)
      local ev = {}
      for i, at in ipairs({ 509, 511, 513.25, 515.25 }) do
        local read = ready(at, true, 1, i == 1 and JUNK or i == 4 and FISH or FISH2)
        read.channelSpell, read.channelAge = 7620, i == 4 and age or at - 1 -- Data/FishingSpells.lua
        ev[#ev + 1] = read
        if i == 2 or i == 3 then ev[#ev + 1] = { t = at + 1, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } end
      end
      if close then
        local prior = window("1.1", 509, { ended = "next", ev = { ev[1], ev[2], ev[3], closed(512, 0) } })
        prior.cast = nil
        ev[4].slots[1].srcTag, ev[6].slots[1].srcTag = "0BEEF1", "0BEEF1"
        return contestedReply("1.2", { ev[4], ev[5], ev[6] }, FISH, prior)
      end
      return contestedReply("1.1", ev, FISH)
    end
    T.truthy(trial(514.250244140625))
    T.falsy(trial(514.25))
    T.truthy(trial(514.250244140625, true))
    T.falsy(trial(514.25, true))
  end)

  T.it("the exact age after a mandatory split carries into the next request", function()
    local function trial(age)
      local prior = window("1.1", 1002, { ended = "next", ev = { ready(1002, false, 0), closed(1003, 0) } })
      prior.cast = nil
      local first, last = ready(1004, true, 1, JUNK), ready(1006, true, 1, FISH)
      prior.ev[1].channelSpell, prior.ev[1].channelAge = FISHING, 600
      first.channelSpell, first.channelAge = FISHING, 602
      last.channelSpell, last.channelAge = FISHING, age
      return contestedReply("1.2", { first, last }, FISH, prior)
    end
    T.truthy(trial(604.000244140625))
    T.falsy(trial(604))
  end)

  T.it("the minimum age after a mandatory split carries into the next request", function()
    local function trial(age)
      local prior = window("1.1", 30.5, { ended = "next", ev = { ready(30.5, false, 0), closed(31.5, 0) } })
      prior.cast = nil
      local first, last = ready(32.5, true, 1, JUNK), ready(34.5, true, 1, FISH)
      prior.ev[1].channelSpell, prior.ev[1].channelAge = FISHING, 11
      first.channelSpell, first.channelAge = FISHING, 13
      last.channelSpell, last.channelAge = FISHING, age
      return contestedReply("1.2", { first, last }, FISH, prior)
    end
    T.truthy(trial(15 + 2 ^ -47))
    T.falsy(trial(15))
  end)

  T.it("three requests must agree on the rounding of their shared middle age", function()
    local function trial(age)
      local first, middle, last = ready(1002, true, 1, JUNK), ready(1004, true, 1, FISH2), ready(1006, true, 1, FISH)
      first.channelAge, middle.channelAge, last.channelAge = 600, 602, age
      first.channelSpell, middle.channelSpell, last.channelSpell = 7620, 7620, 7620 -- Data/FishingSpells.lua
      local reply = { t = 1005, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }
      return contestedReply("1.1", { first, middle, reply, last }, FISH)
    end
    T.falsy(trial(604))
    T.truthy(trial(604.000244140625))
  end)

  T.it("ages from the same channel can prove two requests were too close", function()
    T.truthy(channelRequests(1, 2.999755859375))
    T.falsy(channelRequests(1, 3.000244140625))
  end)

  T.it("changing source can leave the same channel clock running", function()
    T.truthy(channelRequests(1, 2.999755859375, true))
    T.falsy(channelRequests(1, 3.000244140625, true))
  end)

  T.it("a zero age leaves room for a hidden channel restart between the reads", function()
    T.falsy(channelRequests(0, 2))
    T.truthy(channelRequests(1, 3))
  end)

  T.it("a third guard interval has to fit after two confirmed requests", function()
    local function trial(t)
      local ev = { ready(1000, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = 1000.1, itemID = FISH2 },
        ready(1002, true, 1, JUNK), ready(1004.5, true, 0), ready(t, true, 1, FISH) }
      return contestedReply("1.1", ev, FISH)
    end
    T.falsy(trial(1005.999))
    T.truthy(trial(1006.001))
  end)

  T.it("separate rejoins can infer different casts during pauses", function()
    local function trial(first)
      local ev = { ready(800, false, 1, FISH2), closed(800.1, 0), ready(800.2, first, 1, FISH2),
        ready(800.3, true, 1, FISH), closed(800.4, 0), ready(800.5, false, 1, JUNK) }
      local prior = window("1.1", 800, { closes = 2, ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, false, 0) }, FISH, prior, { t = 900, spell = FISHING })
    end
    T.truthy(trial(false))
    T.falsy(trial(true))
  end)

  T.it("a hidden close after the tail can save one interval of cast time", function()
    local function trial(tail)
      local before = { ready(975.7, false, 0), closed(975.7, 0),
        { t = 976, e = "UNIT_SPELLCAST_SENT", spellID = 7620 } } -- Data/FishingSpells.lua
      for _, t in ipairs({ 976.1, 978.2, 980.3 }) do
        local read = ready(t, true, 1, FISH2, "0BEEF1")
        if #before == 3 then read.n, read.slots[2] = 2, ready(t, true, 1, JUNK, "0BEEF1").slots[1] end
        before[#before + 1] = read
        before[#before + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 }
      end
      local prior = window("1.1", 975.7, { ended = tail and "tail" or "next", ev = before })
      prior.cast = nil
      local ev = {}
      for i = 0, 11 do
        local t = ((tail and 98140 or 98060) + 205 * i) / 100
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, false, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, { t = 976, spell = 7620 })
    end
    T.truthy(trial(true))
    T.falsy(trial(false))
  end)

  T.it("a source change preserves the same cast for inferred requests", function()
    local function trial(object)
      local before = { ready(1003.5, true, 1, JUNK, "0BEEF1"), ready(1006, false, 1, FISH2, "0BEEF1") }
      if not object then before[2] = ready(1006, false, 0) end
      local prior = window("1.1", 1003.5, { closes = 0, ended = "next", ev = before })
      prior.cast = { t = 976, spell = 7620 } -- Data/FishingSpells.lua
      return contestedReply("1.2", { ready(1006, false, 1, FISH) }, FISH, prior, { t = 976, spell = 7620 })
    end
    T.falsy(trial(true))
    T.truthy(trial(false))
  end)

  T.it("the last dispatch can force a later reset before an empty fishing read", function()
    local function trial(at)
      local ev = { ready(800, false, 0), closed(800.5, 0), ready(800.501, true, 0), ready(802.5, true, 1, FISH),
        { e = "UI_ERROR_MESSAGE", t = at, message = "A" }, { e = "UI_ERROR_MESSAGE", t = at, message = "B" } }
      local prior = window("1.1", 800, { ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(805.501))
    T.truthy(trial(805.5))
  end)

  T.it("a hidden activation tightens the next two requests", function()
    local function trial(t)
      local ev = { ready(1000, true, 1, FISH2), { e = "GET_ITEM_INFO_RECEIVED", t = 1000.1, itemID = FISH2 },
        ready(1002.5, true, 0), ready(1004, true, 1, JUNK), ready(t, true, 1, FISH) }
      return contestedReply("1.1", ev, FISH)
    end
    T.falsy(trial(1005.999))
    T.truthy(trial(1006.001))
  end)

  T.it("independent reads three seconds apart leave room for a tied request", function()
    local ev = {}
    for i = 1, 12 do ev[i] = ready(967 + i * 3, true, 0) end
    ev[13], ev[14] = ready(1006, true, 1, JUNK), ready(1006, true, 1, FISH)
    local lines = contestedLines("1.1", ev, FISH)
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
    ev[13].n, ev[13].slots[2] = 2, ev[14].slots[1]
    T.truthy(hasLine(contestedLines("1.1", { unpack(ev, 1, 14) }, FISH), "score:"))
  end)

  T.it("two mandatory empty reads can require separate hidden activations", function()
    local function trial(start, second)
      local ev = { ready(start, true, 1, JUNK), ready(1002.75, true, 0), ready(second, true, 0),
        ready(1006, true, 1, FISH) }
      return contestedReply("1.1", ev, FISH)
    end
    T.falsy(trial(1000.5, 1005))
    T.truthy(trial(1000, 1005))
    T.truthy(trial(1000.5, 1004))
  end)

  T.it("a hidden activation still spends two seconds on the inferred cast", function()
    local function trial(mid)
      local first = ready(976, true, 1, FISH2)
      first.n, first.slots[2] = 2, ready(976, true, 1, JUNK).slots[1]
      local ev = { first, { e = "GET_ITEM_INFO_RECEIVED", t = 977, itemID = FISH2 }, ready(mid, true, 0) }
      for i = 2, 14 do
        local t = 976 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, false, 1, FISH)
      return contestedReply("1.1", ev, FISH, nil, { t = 976, spell = 7620 }) -- Data/FishingSpells.lua
    end
    T.falsy(trial(978.5))
    T.truthy(trial(977.5))
  end)

  T.it("a guard can continue across a possible reset between skipped reads", function()
    local function trial(needed)
      local before = { ready(999, false, 0), closed(999.5, 0), ready(1000, false, 0),
        ready(1002.5, true, needed and 1 or 0, JUNK) }
      local prior = window("1.1", 999, { ev = before })
      prior.cast = nil
      local final = ready(1006, true, 1, FISH)
      if not needed then final.n, final.slots[2] = 2, ready(1006, true, 1, JUNK).slots[1] end
      return contestedReply("1.2", { ready(1005, true, 0), final }, FISH, prior)
    end
    T.truthy(trial(false))
    T.falsy(trial(true))
  end)

  T.it("suppression can require dropping an earlier isolated read", function()
    local function trial(relist)
      local final = ready(1006, true, 1, FISH)
      if relist then final.n, final.slots[2] = 2, ready(1006, true, 1, JUNK).slots[1] end
      local ev = { ready(1000.5, true, 0), ready(1003, true, 1, JUNK), ready(1005.25, true, 0), final }
      return contestedReply("1.1", ev, FISH)
    end
    T.truthy(trial(true))
    T.falsy(trial(false))
  end)

  T.it("a hidden guard after a close cannot expire before a required rejoin", function()
    local function trial(closedFirst, rejoin)
      local ev = { ready(800, false, 0), ready(800.1, true, 0), ready(802, true, 1, FISH), closed(802, 0) }
      if closedFirst then table.insert(ev, 2, closed(800, 0)) end
      if rejoin then ev[#ev + 1] = ready(802, false, 0) end
      local prior = window("1.1", 800, { closes = closedFirst and 2 or 1, ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1006, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(true, true))
    T.truthy(trial(false, true))
    T.truthy(trial(true, false))
  end)

  T.it("a hidden guard after a close on the same cast consumes cast time", function()
    local function trial(close, fishing)
      local function snapshot()
        return { t = 976, spell = 7620, stop = { t = 976.2, spell = 7620 } } -- Data/FishingSpells.lua
      end
      local first = ready(978, true, 1, FISH2, "0BEEF1")
      first.n, first.slots[2] = 2, ready(978, true, 1, JUNK, "0BEEF1").slots[1]
      local before = { ready(976, false, 0), ready(976.1, true, 0),
        { t = 976.2, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, first,
        { e = "GET_ITEM_INFO_RECEIVED", t = 979, itemID = FISH2 } }
      if close then table.insert(before, 2, closed(976, 0)) end
      local prior = window("1.1", 976, { closes = close and 1 or 0, ended = "next", ev = before, cast = snapshot() })
      local ev = {}
      for i = 2, 14 do
        local t = 976 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, fishing, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, snapshot())
    end
    T.falsy(trial(true, false))
    T.truthy(trial(false, false))
    T.truthy(trial(true, true))
  end)

  T.it("a hidden activation can overlap a tail before the first required read", function()
    local function snapshot()
      return { t = 976, spell = 7620, stop = { t = 977, spell = 7620 } } -- Data/FishingSpells.lua
    end
    local prior = window("1.1", 976, { cast = snapshot(), ev = { ready(976, false, 0), closed(976, 0),
      { t = 977, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 } } })
    local ev = { ready(981.1, true, 0) }
    for i = 0, 11 do
      local t = (98150 + 204 * i) / 100
      local read = ready(t, true, 1, FISH2)
      if i == 0 then read.n, read.slots[2] = 2, ready(t, true, 1, JUNK).slots[1] end
      ev[#ev + 1] = read
      ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 }
    end
    ev[#ev + 1] = ready(1006, false, 1, FISH)
    T.truthy(contestedReply("1.2", ev, FISH, prior, snapshot()))
  end)

  T.it("two optional inferences can both expire before a tied explicit request", function()
    local function trial(sent)
      local ev = { ready(1003.5, true, 1, JUNK, "0BEEF1"), ready(1006, false, 1, FISH2, "0BEEF1"),
        ready(1006, true, 1, FISH, "0BEEF1"), closed(1006, 0) }
      local prior = window("1.1", 1003.5, { ended = "next", ev = ev })
      prior.cast = { t = sent, spell = 7620 } -- Data/FishingSpells.lua
      return contestedReply("1.2", { ready(1006, false, 1, FISH2) }, FISH, prior, { t = sent, spell = 7620 })
    end
    T.truthy(trial(976))
    T.falsy(trial(977))
  end)

  T.it("an unlogged close must follow the last recorded handler", function()
    local function trial(last)
      local ev = { ready(1000, false, 0), closed(1000, 0), ready(1000, false, 0), ready(last, true, 1, FISH) }
      local prior = window("1.1", 1000, { ev = ev })
      prior.cast = nil
      return contestedReply("1.2", { ready(1005.003, true, 0), ready(1007, true, 1, JUNK) }, FISH, prior)
    end
    T.falsy(trial(1005.002))
    T.truthy(trial(1005))
  end)

  T.it("repeated objects do not retry the same inference", function()
    local ev = { ready(800, false, 0), closed(800.1, 0), ready(800.2, false, 1, JUNK) }
    for _ = 1, 32 do ev[#ev + 1] = ready(802.7, false, 1, FISH2) end
    ev[#ev + 1] = ready(803.7, true, 1, FISH)
    local prior = window("1.1", 800, { ev = ev })
    prior.cast = { t = 773, spell = 7620 } -- Data/FishingSpells.lua
    local lines = contestedLines("1.2", { ready(1006, false, 0) }, FISH, prior, { t = 900, spell = FISHING })
    T.falsy(hasLine(lines, "item request search limit reached"))
    T.falsy(hasLine(lines, "score:"))
  end)

  T.it("an inferred request after a silent cast also covers later objects", function()
    local function trial(object, sent)
      local ev = { ready(800, false, 0), closed(800.1, 0), ready(800.2, false, 1, JUNK),
        ready(802.7, false, object and 1 or 0, FISH2), ready(803.7, true, 1, FISH) }
      local prior = window("1.1", 800, { ev = ev })
      prior.cast = sent and { t = sent, spell = 7620 } or nil -- Data/FishingSpells.lua
      return contestedReply("1.2", { ready(1006, false, 0) }, FISH, prior, { t = 900, spell = FISHING })
    end
    T.falsy(trial(true))
    T.truthy(trial(false))
    -- The saved SENT can supply the first request, yet expire
    -- before the next read. An older SENT forces a fresh cast.
    T.truthy(trial(true, 771))
    T.falsy(trial(true, 770))
    T.falsy(trial(true, 773))
    T.truthy(trial(true, 770.2))
    T.truthy(trial(true, 772.7))
  end)

  T.it("the duplicate guard measures subtraction across a power of two", function()
    local function trial(at)
      local ev = { ready(1023.062, true, 1, JUNK), { e = "UI_ERROR_MESSAGE", t = at, message = "A" },
        ready(at, true, 0), ready(1026, true, 1, FISH) }
      return contestedReply("1.1", ev, FISH)
    end
    T.falsy(trial(1025.063))
    T.truthy(trial(1025.062))
  end)

  T.it("a cast discarded on one rejoin cannot expire on a later rejoin", function()
    local function trial(firstObject, laterObject)
      local ev = { ready(800, false, 0), closed(800.1, 0), ready(800.2, false, firstObject and 1 or 0, JUNK),
        ready(800.3, true, 1, FISH2), { t = 800.3, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 },
        closed(800.4, 0), ready(800.5, false, 1, JUNK), ready(803, false, laterObject and 1 or 0, FISH2),
        ready(804, true, 1, FISH) }
      local prior = window("1.1", 800, { closes = 2, ev = ev })
      prior.cast = { t = 771, spell = 7620 } -- Data/FishingSpells.lua
      return contestedReply("1.2", { ready(1006, false, 0) }, FISH, prior, { t = 900, spell = FISHING })
    end
    T.falsy(trial(true, true))
    T.truthy(trial(false, true))
    T.truthy(trial(true, false))
  end)

  T.it("a tied renewal can follow a silent nonfishing cast on a rejoin", function()
    local function trial(last)
      local before = { ready(800, false, 0), closed(800, 0), ready(800, false, 1, FISH2, "0BEEF1"),
        ready(last, true, 1, FISH, "0BEEF1") }
      local prior = window("1.1", 800, { ended = "next", ev = before })
      prior.cast = { t = 800, spell = 7620 } -- Data/FishingSpells.lua
      return contestedReply("1.2", { ready(803, true, 1, JUNK) }, FISH, prior, { t = 800, spell = 7620 })
    end
    T.truthy(trial(800))
    T.falsy(trial(800.001))
  end)

  T.it("an object before a close cannot outlive the cast reused after it", function()
    local function trial(first, last)
      local function snapshot() return { t = 770, spell = 7620 } end -- Data/FishingSpells.lua
      local function reply(t) return { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 } end
      local start = first and 797.5 or 798
      local previous = window("1.1", start, { cast = snapshot(), closes = 0, ended = "next",
        ev = { ready(start, true, 1, FISH2, "0BEEF1"), reply(798) } })
      local ev = { ready(800, false, 1, JUNK), ready(800, true, 1, FISH2), reply(800), closed(800, 0),
        ready(800, false, 1, FISH), ready(802.5, false, last and 1 or 0, FISH),
        ready(803.5, true, 1, FISH2), reply(804) }
      local prior = window("1.2", 800, { cast = snapshot(), ev = ev })
      local lines = disputedAfter({ previous, prior }, { t = 990, spell = 7620 }, false)
      return hasLine(lines, "score:")
    end
    T.truthy(trial(true, true))
    T.falsy(trial(true, false))
    T.falsy(trial(false, true))
  end)

  T.it("a cast after the last close gets no credit for the earlier tail", function()
    local function trial(first, fishing)
      local before = { ready(974.5, false, 0), closed(974.5, 0),
        { t = 976, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, ready(first, true, 1, JUNK) } -- Data/FishingSpells.lua
      local prior = window("1.1", 974.5, { ev = before })
      prior.cast = nil
      local ev = { ready(979.6, true, 0) }
      for i = 2, 14 do
        local t = 976 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, fishing, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, { t = 976, spell = 7620 })
    end
    T.truthy(trial(976, false)) -- The guard could start just before a second, tied SENT.
    T.truthy(trial(976.001, true))
    T.falsy(trial(976.001, false))
  end)

  T.it("a pair spanning the split leaves no time for a hidden guard after the close", function()
    local function trial(fishing)
      local function snapshot()
        return { t = 976, spell = 7620, stop = { t = 977, spell = 7620 } } -- Data/FishingSpells.lua
      end
      local prior = window("1.1", 976, { ended = "next", cast = snapshot(), ev = {
        ready(976, true, 1, JUNK), { t = 977, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 },
        ready(978, true, 1, FISH2), { t = 978, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }, closed(978, 0) } })
      local ev = { ready(978, true, 0) }
      for i = 2, 14 do
        local t = 976 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, fishing, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, snapshot())
    end
    T.truthy(trial(true))
    T.falsy(trial(false))
  end)

  T.it("a hidden guard can continue at the earliest possible reset after expiry", function()
    local function trial(at, earlier)
      local function snapshot()
        return { t = 976, spell = 7620, stop = { t = 977, spell = 7620 } } -- Data/FishingSpells.lua
      end
      local before = { ready(976, false, 0), closed(976, 0),
        { t = 977, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 }, ready(977, false, 0),
        { e = "UI_ERROR_MESSAGE", t = at, message = "A" }, ready(at, true, 1, FISH) }
      if earlier then
        before[4] = ready(977, true, 1, FISH2)
        table.insert(before, 5, { t = 978, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 })
      end
      local first = window("1.1", 976, { cast = snapshot(), ev = before })
      local second = window("1.2", 981.5, { cast = snapshot(), ev = { ready(981.5, true, 0),
        ready(983, true, 1, FISH2), { t = 983, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 }, closed(983, 0) } })
      local ev = {}
      for i = 0, 8 do
        local t = 988 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2, "0BEEF1")
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      local third = window("1.3", 988, { ended = "next", closes = 0, cast = snapshot(), ev = ev })
      local lines = disputedAfter({ first, second, third }, snapshot(), true)
      T.falsy(hasLine(lines, "item request search limit reached"))
      return hasLine(lines, "score:")
    end
    T.falsy(trial(978.999))
    T.falsy(trial(979))
    T.falsy(trial(979, true))
  end)

  T.it("a continuing guard spends the part of its interval beyond the tail", function()
    local function trial(fishing)
      local function snapshot()
        return { t = 976, spell = 7620, stop = { t = 977, spell = 7620 } } -- Data/FishingSpells.lua
      end
      local prior = window("1.1", 976, { cast = snapshot(), ev = {
        ready(976, false, 0), closed(976, 0), ready(976, true, 1, JUNK),
        { t = 977, e = "UNIT_SPELLCAST_CHANNEL_STOP", spellID = 7620 },
        ready(978, true, 1, FISH2), { t = 979, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 },
        ready(980.5, true, 0) } })
      local ev = { ready(981.1, true, 0) }
      for i = 3, 14 do
        local t = 976 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, fishing, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, snapshot())
    end
    T.truthy(trial(true))
    T.falsy(trial(false))
  end)

  T.it("the earliest activation must fit the same history as the shorter wait", function()
    local function trial(close, fishing)
      local prior = window("1.1", close, { ev = { ready(close, false, 0), closed(close, 0),
        { t = 976, e = "UNIT_SPELLCAST_SENT", spellID = 7620 }, ready(976.001, true, 1, JUNK),
        ready(978, true, 1, FISH2), { t = 979, e = "GET_ITEM_INFO_RECEIVED", itemID = FISH2 } } })
      prior.cast = nil
      local ev = { ready(980.5, true, 0) }
      for i = 3, 14 do
        local t = i == 3 and 982.001 or 976 + i * 2
        ev[#ev + 1] = ready(t, true, 1, FISH2)
        ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t + 1, itemID = FISH2 }
      end
      ev[#ev + 1] = ready(1006, fishing, 1, FISH)
      return contestedReply("1.2", ev, FISH, prior, { t = 976, spell = 7620 }) -- Data/FishingSpells.lua
    end
    T.truthy(trial(975.001, true))
    T.truthy(trial(975, false))
    T.falsy(trial(975.001, false))
  end)

  T.it("repeated inferences do not rebuild every earlier prefix", function()
    local function work(n, single)
      local windows = {}
      for i = 1, n do
        local t = 1006 - (n + 1 - i) * 0.01
        local tag = i % 2 == 0 and "0BEEF1" or "4E2A3B"
        local ev = { ready(t, false, 1, FISH, tag), closed(t, 0) }
        if i == 1 or not single then table.insert(ev, 2, ready(t, false, 1, FISH, tag)) end
        windows[i] = window("1." .. i, t, { ev = ev, ended = "next", cast = { t = 976, spell = 7620 } })
      end
      -- Use Lua instructions, so machine load cannot change the
      -- comparison. Preserve the caller's hook on test failure.
      local hook, mask, interval = debug.gethook()
      local count = 0
      debug.sethook(function() count = count + 1 end, "", 1000)
      local ok, lines = pcall(disputedAfter, windows, { t = 976, spell = 7620 }, true) -- Data/FishingSpells.lua
      debug.sethook(hook, mask, interval)
      assert(ok, lines)
      T.falsy(hasLine(lines, "item request search limit reached"))
      T.falsy(hasLine(lines, "score:"))
      return count
    end
    local small = work(32)
    T.truthy(work(64) < 4 * small)
    -- With only the first window duplicated there is a single
    -- choice. The later closes do not require a new search.
    local once = work(128, true)
    T.truthy(work(256, true) < 2.5 * once)
  end)

  T.it("a guard surviving an old tail can start before the next cast", function()
    local before = { ready(800, false, 0), closed(800, 0), ready(800.1, true, 1, FISH2),
      { e = "GET_ITEM_INFO_RECEIVED", t = 800.2, itemID = FISH2 } }
    local prior = window("1.1", 800, { ev = before })
    prior.cast = nil
    local ev = { ready(976.1, true, 0) }
    for i = 1, 14 do
      local t = 976 + i * 2
      local read = ready(t, true, 1, FISH2)
      if i == 1 then read.n, read.slots[2] = 2, ready(t, true, 1, JUNK).slots[1] end
      ev[#ev + 1] = read
      ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 }
    end
    ev[#ev + 1] = ready(1006, false, 1, FISH)
    T.truthy(contestedReply("1.2", ev, FISH, prior, { t = 976, spell = 7620 })) -- Data/FishingSpells.lua
  end)

  T.it("a hidden activation can overlap a mandatory split before a skipped opening", function()
    local prior = window("1.1", 976, { ended = "next", ev = {
      ready(976, false, 0), ready(976.05, false, 0), closed(976.1, 0) } })
    prior.cast = { t = 976, spell = 7620 } -- Data/FishingSpells.lua
    local ev = { ready(978.1, true, 0) }
    for i = 0, 12 do
      local t = (9782 + 21 * i) / 10
      local read = ready(t, true, 1, FISH2)
      if i == 0 then read.n, read.slots[2] = 2, ready(t, true, 1, JUNK).slots[1] end
      ev[#ev + 1] = read
      ev[#ev + 1] = { e = "GET_ITEM_INFO_RECEIVED", t = t, itemID = FISH2 }
    end
    ev[#ev + 1] = ready(1006, false, 1, FISH)
    T.truthy(contestedReply("1.2", ev, FISH, prior, { t = 976, spell = prior.cast.spell }))
  end)

  T.it("a shorter intact match can locate an error after expiry", function()
    local w = window("1.1", 1005, { closes = 0, ended = "timeout",
      ev = { ready(1005, false, 0), ready(1006, false, 0) } })
    w.cast = nil
    for i = 1, 30 do
      local r = { t = 1010, itemID = FISH, count = 1 }
      w.receipts[i], w.ev[i + 2] = r, chat(r)
    end
    local function message(text)
      return { t = 1125.999, e = "UI_ERROR_MESSAGE", message = text }
    end
    w.ev[33], w.ev[34] = message("A"), message("B")
    local ring = { message("B"), message("C"), chat({ t = 1131.002, itemID = JUNK, count = 1 }), closed(8, 0) }
    local db = { schema = 1, capture = { windows = { w }, events = ring, sessions = 2 } }
    -- The first B is too early to follow expiry. Only the
    -- shorter intact match leaves C outside the window.
    w.ev[33].t, w.ev[34].t, ring[1].t = 1125.998, 1125.998, 1125.998
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.ev[33].t, w.ev[34].t = 1125.999, 1125.999
    -- If only C survives, neither logged error matches it.
    -- Both active copies can have rolled out before C.
    table.remove(ring, 1)
    T.truthy(hasLine(Report.lines(db), "score:"))
    table.insert(ring, 1, message("A"))
    ring[2] = message("B")
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  -- The close timestamp is logged before the general ring and lastCloseAt.
  -- Messages at the edge can be copied or absent depending on those reads.
  for _, delay in ipairs({ 0, 1, 2 }) do
    for _, tick in ipairs({ 1, 2, 3 }) do
      T.it("checks a copied message at tick " .. tick .. " with a close delay of " .. delay, function()
        local env, ctl, ns = setup()
        ctl.clock, ctl.loot = 1006, { isFishing = false, slots = {} }
        ns.Probe:OnEvent("LOOT_READY")
        local reads = 0
        ctl.api("GetTime", function()
          reads = reads + 1
          return 1010 + math.min(delay, math.max(0, reads - 2)) / 1000
        end)
        ns.Probe:OnEvent("LOOT_CLOSED")
        ctl.api("GetTime", function() return ctl.clock end)
        ctl.clock = 1014
        ns.Probe:OnEvent("LOOT_READY")
        ctl.clock = 1015 + tick / 1000
        ns.Probe:OnEvent("CHAT_MSG_LOOT", "You receive loot: " .. link(FISH) .. ".",
          "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
        local ws = cap(env).windows
        T.eq(#ws[1].receipts, tick <= delay and 1 or 0)
        T.eq(#ws[2].receipts, 1)
        T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
        if tick == 3 then
          ws[1].receipts[1] = ws[2].receipts[1]
          T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
        elseif tick <= delay then
          -- Isolate the upper bound from the later ring sample.
          cap(env).events = {}
          ws[1].ev[3] = { t = 1010, e = "BAG_UPDATE_DELAYED" }
          T.falsy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
          ws[1].receipts[1] = nil
          T.truthy(hasLine(Report.lines(env.AzerothAquariumDB), "score:"))
        end
      end)
    end
  end

  -- WindowFor uses the time before the opening read. Its first Log
  -- can be later, but a real repeat read resets the 120-second timeout.
  for _, case in ipairs({ { 1131, false, true }, { 1131.001, false, false }, { 1131.001, true, true } }) do
    T.it("bounds a receipt at " .. case[1] .. " with a repeat " .. tostring(case[2]), function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w = db.capture.windows[1]
      db.capture.windows[2] = nil
      w.ev[1].t, w.closes, w.ended, w.ev[3] = 1006.001, 0, "timeout", nil
      if case[2] then
        w.ev[3] = ready(1007, false, 0)
        w.ev[3].channelAge, w.ev[3].channelSpell = w.ev[1].channelAge + 1, w.ev[1].channelSpell
      end
      w.receipts[1] = { t = case[1], itemID = FISH, count = 1 }
      T.eq(hasLine(Report.lines(db), "score:") ~= nil, case[3])
    end)
  end

  -- A receipt logged while the probe was still taking events must have
  -- a CHAT_MSG_LOOT, even at the opening or the last instant of the tail.
  for _, at in ipairs({ 1006, 1011, 1015 }) do
    T.it("rejects an unmatched receipt in an active window at " .. at, function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      db.capture.windows[1].receipts[1] = { t = at, itemID = FISH, count = 1 }
      T.falsy(hasLine(Report.lines(db), "score:"))
    end)
  end

  -- Reaching a timeout leaves five seconds with no active window.
  -- A new window during that interval must log any receipts from then on.
  for _, case in ipairs({
    { "during a gap", 1127, true }, { "after the gap", 1129, false },
  }) do
    T.it("checks extra receipts " .. case[1], function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local w = db.capture.windows[1]
      w.closes, w.ended, w.ev[3] = 0, "timeout", nil
      w.receipts[1] = { t = case[2], itemID = FISH, count = 1 }
      local read = ready(1128, false, 0)
      read.channelAge, read.channelSpell = 1128 - w.cast.start.t, w.ev[1].channelSpell
      db.capture.windows[2] = window("1.2", 1128, { cast = w.cast, ev = { read, closed(1128.1, 0) } })
      T.eq(hasLine(Report.lines(db), "score:") ~= nil, case[3])
    end)
  end

  -- No event timestamps can mask a receipt order error in this gap.
  T.it("checks the order of extra receipts after the event timeout", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    db.capture.windows[2] = nil
    w.closes, w.ended, w.ev[3] = 0, "timeout", nil
    w.receipts = { { t = 1127, itemID = FISH, count = 1 }, { t = 1128, itemID = JUNK, count = 1 } }
    T.truthy(hasLine(Report.lines(db), "score:"))
    w.receipts[1], w.receipts[2] = w.receipts[2], w.receipts[1]
    T.falsy(hasLine(Report.lines(db), "score:"))
  end)

  -- A receipt for a full bag well after the tail invents a MISSED catch.
  -- The bounds include both the opening read and the last recorded millisecond.
  for _, case in ipairs({
    { "before open", 1005.999, false }, { "at open", 1006, true },
    { "at close plus five", 1015, true }, { "outside tail", 1022, false },
    { "last window", 1015.001, false, "last" },
    { "timeout end", 1131, true, "timeout" }, { "after timeout", 1131.001, false, "timeout" },
    { "next read end", 1031, true, "next" }, { "after next read", 1031.001, false, "next" },
  }) do
    T.it("bounds extra receipts, " .. case[1], function()
      local db = Report.load("fixtures/replay/full-bags.lua")
      local ws, how = db.capture.windows, case[4]
      local w = ws[1]
      if how == "timeout" or how == "next" then
        w.ended, w.closes, w.ev[3] = how, 0, nil
      end
      if how == "last" or how == "timeout" then ws[2] = nil end
      local r = { t = case[2], itemID = FISH, count = 1 }
      w.receipts[1] = r
      if how == "next" then
        ws[2] = window("1.2", 1026, { cast = w.cast, ev = { ready(1026, false, 1, JUNK, "C0FFEE"), closed(1026.1, 0) }, receipts = { r } })
        ws[2].ev[1].channelAge, ws[2].ev[1].channelSpell = 1026 - w.cast.start.t, w.ev[1].channelSpell
      elseif case[3] and how ~= "timeout" and how ~= "last" then
        table.insert(w.ev, r.t <= w.t0 and 2 or #w.ev + 1, chat(r))
      end
      local lines = Report.lines(db)
      T.eq(hasLine(lines, "score:") ~= nil, case[3], showLines(lines))
    end)
  end

  T.it("allows a matched own message logged one tick after dispatch at tail expiry", function()
    local db = Report.load("fixtures/replay/full-bags.lua")
    local w = db.capture.windows[1]
    w.receipts[1] = { t = 1015.001, itemID = FISH, count = 1 }
    w.ev[4] = chat(w.receipts[1])
    T.truthy(hasLine(Report.lines(db), "score: MISSED"))
  end)

  -- Probe:Log mirrors each identified own-item message into a receipt.
  -- Losing the last receipt leaves no gap and can invent an UNBACKED catch.
  -- A later window's messages may also reach this window during its tail.
  for _, damage in ipairs({
    { "absent", function(w) w.receipts[1] = nil end },
    { "wrong item", function(w) w.receipts[1].itemID = JUNK end },
    { "wrong count", function(w) w.receipts[1].count = 2 end },
    { "wrong time", function(w) w.receipts[1].t = w.receipts[1].t + 1 end },
    { "one receipt used twice", function(w) w.ev[#w.ev + 1] = w.ev[#w.ev] end },
    { "receipt cap reached", function(w)
      local msg = w.ev[#w.ev]
      for i = 2, 31 do
        w.ev[#w.ev + 1] = msg
        if i <= 30 then w.receipts[i] = w.receipts[1] end
      end
    end },
  }) do
    T.it("skips scores when the matching receipt is " .. damage[1], function()
      local db = Report.load("fixtures/replay/auto-loot-on.lua")
      local windows = db.capture.windows
      T.truthy(#windows[3].receipts > 1 and hasLine(Report.lines(db), "score: ok"), "extra tail receipt is valid")
      damage[2](windows[1])
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      -- Another window also has a loot message. Require this window's.
      local first = showLines(lines):match("window 1%.1 at(.-)window 1%.2 at")
      T.truthy(first and first:find("CHAT_MSG_LOOT mine", 1, true), "show the affected window's message")
    end)
  end

  -- Other players' messages and unreadable links have no matching receipt.
  T.it("does not demand a receipt for a message without an identified own item", function()
    local db = Report.load("fixtures/replay/auto-loot-on.lua")
    local ev = db.capture.windows[1].ev
    ev[#ev + 1] = { e = "CHAT_MSG_LOOT", t = 1007.5, mine = false }
    ev[#ev + 1] = { e = "CHAT_MSG_LOOT", t = 1007.6, mine = true }
    T.truthy(hasLine(Report.lines(db), "score: ok"))
  end)

  -- A delayed fish receipt appears in the next window's events. The
  -- earlier record also kept it unless the receipt buffer was full.
  for _, case in ipairs({
    { "full buffer", 30, 101.2, "1.2", false, false },
    { "missing tail", 0, 101.2, "1.2", false, false },
    { "last receipt fits", 29, 101.2, "1.2", true, true },
    { "last instant with space", 29, 105.1, "1.2", false, true },
    { "last instant of tail", 30, 105.1, "1.2", false, false },
    { "after tail", 30, 105.2, "1.2", false, true },
    { "new session", 30, 101.2, "2.1", false, true },
  }) do
    T.it("checks receipts across windows, " .. case[1], function()
      local _, n, at, id, copied, score = unpack(case)
      local a = window("1.1", 100, { ended = "next", ev = { ready(100, true, 1, FISH, "4E2A3B") } })
      if id == "2.1" then a.ended = "tail" end -- no successor in the first session
      for i = 1, n do
        a.ev[#a.ev + 1] = { t = 100.05, e = "CHAT_MSG_LOOT", mine = true, itemID = JUNK, count = 1 }
        a.receipts[i] = { t = 100.05, itemID = JUNK, count = 1 }
      end
      a.ev[#a.ev + 1] = closed(100.1, 0)
      local r = { t = at, itemID = FISH, count = 1 }
      if copied then a.receipts[n + 1] = r end
      if at == 101.2 and id == "1.2" then
        a.verdicts[1] = { t = at, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" }
      end
      local mob = ready(101, false, 1, JUNK, "0000AB")
      mob.slots[1].srcKind, mob.slots[1].srcId = "Creature", 990800
      local b = window(id, 101, { cast = a.cast, ev = { mob,
        { t = at, e = "CHAT_MSG_LOOT", mine = true, itemID = FISH, count = 1 }, closed(math.floor(at * 1000 + 100.5) / 1000, 0) },
        receipts = { r } })
      local lines = Report.lines({ schema = 4, capture = { windows = { a, b } } })
      T.eq(hasLine(lines, "score:") ~= nil, score, showLines(lines))
    end)
  end

  -- An incomplete trace can still be dense. The writer records each close
  -- separately and flags any events or verdicts dropped at the cap.
  for _, change in ipairs({
    { "lost last close", function(w) table.remove(w.ev) end },
    { "lost close counter", function(w) w.closes = nil end },
    { "dropped events", function(w) w.dropped = 1 end },
    { "dropped verdicts", function(w) w.verdictsDropped = 1 end },
  }) do
    T.it("prints but does not score a trace with " .. change[1], function()
      local w = window("4.15", 100, { ev = { ready(100, false, 0), closed(100.1, 0), closed(100.2, 0) }, closes = 2 })
      local db = { schema = 3, capture = { windows = { w } } }
      T.truthy(hasLine(Report.lines(db), "score: ok"))
      change[2](w)
      local lines = Report.lines(db)
      T.falsy(hasLine(lines, "score:"), showLines(lines))
      T.truthy(hasLine(lines, "LOOT_CLOSED"))
    end)
  end

  -- A Creature lost from a mixed source slot can turn mob loot into a
  -- fishing catch. Schema 2 wrote only kinds, retained through migration.
  for _, change in ipairs({
    { "secret legacy kind", function(sl)
      sl.srcIds, sl.srcTags, sl.srcKinds[2] = nil, nil, "<secret>"
    end },
    { "legacy", function(sl) sl.srcIds, sl.srcTags = nil, nil end, true },
    { "complete", function() end, true },
    { "merged player", function(sl) sl.srcKinds[2], sl.srcIds[2], sl.srcTags[2] = "Player", false, false end, true },
    { "invalid merged tag", function(sl) sl.srcTags[2] = "0BEEF" end },
    { "invalid merged ID", function(sl) sl.srcIds[2] = false end },
    { "mismatched first tag", function(sl) sl.srcTags[1] = "0000AB" end },
    { "mismatched first ID", function(sl) sl.srcIds[1] = 990800 end },
    { "mismatched first kind", function(sl) sl.srcKinds[1] = "Creature" end },
    { "missing kind", function(sl) sl.srcKinds[2] = nil end },
    { "missing ID", function(sl) sl.srcIds[2] = nil end },
    { "missing tag", function(sl) sl.srcTags[1] = nil end },
    { "missing kinds", function(sl) sl.srcKinds = nil end },
    { "missing tags", function(sl) sl.srcTags = nil end },
    { "same size gap", function(sl) sl.srcKinds[3], sl.srcKinds[2] = sl.srcKinds[2], nil end },
    { "lost tail", function(sl) sl.srcKinds[2], sl.srcIds[2], sl.srcTags[2] = nil, nil, nil end },
    { "empty sources", function(sl) sl.srcKinds, sl.srcIds, sl.srcTags = nil, nil, nil end },
  }) do
    T.it("checks merged source lists before scoring, " .. change[1], function()
      local e = ready(100, false, 1, FISH, "4E2A3B")
      local sl = e.slots[1]
      sl.nSources, sl.srcKinds = 2, { "GameObject", "Creature" }
      sl.srcIds, sl.srcTags = { 990900, 990800 }, { "4E2A3B", "0000AB" }
      change[2](sl)
      local w = window("1.1", 100, { ev = { e, closed(100.1, 0) },
        receipts = { { t = 100.3, itemID = FISH, count = 1 } } })
      local lines = Report.lines({ schema = 4, capture = { windows = { w } } })
      T.eq(hasLine(lines, "score:") ~= nil, change[3] == true, showLines(lines))
    end)
  end

  -- The buffer can evict the prefix. An internal gap, duplicate or invalid
  -- ID could otherwise pair a later window with the missing one's receipt.
  for _, pair in ipairs({ { "1.8", "1.9", true }, { "1.8", "2.1", true },
    { "1.8", "5.1", true }, { "5.1", "6.2", false }, { "5.1", "4.1", false },
    { "1.8", "1.10", false }, { "1.8", "1.8", false }, { "1.8", "bad", false } }) do
    T.it("checks window continuity from " .. pair[1] .. " to " .. pair[2], function()
      local a = window(pair[1], 100, { ev = { ready(100, false, 0), closed(100.1, 0) } })
      local b = window(pair[2], 106, { cast = a.cast, ev = { ready(106, false, 0), closed(106.1, 0) } })
      local lines = Report.lines({ capture = { windows = { a, b } } })
      T.eq(hasLine(lines, "score:") ~= nil, pair[3], showLines(lines))
    end)
  end

  T.it("flags a fishing window whose fish was received but never judged", function()
    local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: MISSED 990001 (received, never confirmed)"), showLines(lines))
    T.truthy(hasLine(lines, "pipeline: 0 ok, 1 missed"), showLines(lines))
  end)

  -- Codex pass 1, finding 4: Catch is right to ignore a mob's loot, so its receipt with no verdict is fine.
  T.it("does not call a mob window that got no verdict a missed catch", function()
    local mobReady = { t = 100, e = "LOOT_READY", autoLoot = true, isFishing = false, n = 1,
      slots = { { itemID = JUNK, qty = 1, srcKind = "Creature", srcId = 990800 } } }
    local w = window("1.1", 100, { ev = { mobReady, closed(100.1, 0) }, receipts = { { t = 100.3, itemID = JUNK, count = 1 } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: ok (not fishing loot)"), showLines(lines))
    T.truthy(hasLine(lines, "pipeline: 1 ok, 0 missed"), showLines(lines))
  end)

  -- Codex pass 1, finding 5: a stack confirmed only in part is short.
  T.it("flags a stack that was received whole but confirmed only in part", function()
    local stack = { t = 100, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 1,
      slots = { { itemID = FISH, qty = 2, srcKind = "GameObject", srcId = 990900 } } }
    local w = window("1.1", 100, { ev = { stack, closed(100.1, 0) }, receipts = { { t = 100.3, itemID = FISH, count = 2 } },
      verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: SHORT 990001 (received 2, confirmed 1)"), showLines(lines))
  end)

  -- Two catches three seconds apart. Probe would have logged the second
  -- cast in the first window before taking the next snapshot.
  local function successiveCasts(first, second)
    local at = second.t0 - 1
    first.ev[#first.ev + 1] = { e = "UNIT_SPELLCAST_SENT", t = at, spellID = FISHING, name = "Fishing" }
    second.cast.t = at
    return { first, second }
  end

  T.it("scores back-to-back windows of the same fish ok when the second one's receipt lands in the first's tail", function()
    local function catchAt(id, t0, receipts, vt)
      return window(id, t0, { nextAt = id == "1.1" and 103 or nil,
        ev = { ready(t0, true, 1, FISH, "4E2A3B"), closed(t0 + 0.1, 0) }, receipts = receipts,
        verdicts = { { t = vt, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    end
    local shared = { t = 103.5, itemID = FISH, count = 1 } -- after the second READY, inside the first's tail
    local first = catchAt("1.1", 100, { { t = 100.3, itemID = FISH, count = 1 }, shared }, 100.3)
    local second = catchAt("1.2", 103, { shared }, 103.5)
    local lines = Report.lines({ schema = 1, capture = { windows = successiveCasts(first, second) } })
    T.truthy(hasLine(lines, "pipeline: 2 ok, 0 missed, 0 other problems"), showLines(lines))
  end)

  T.it("expects no more confirmations than the window listed, however many receipts its tail saw", function()
    local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 }, { t = 104, itemID = FISH, count = 1 } }, -- one from elsewhere
      verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "pipeline: 1 ok, 0 missed, 0 other problems"), showLines(lines))
  end)

  T.it("does not charge an earlier window with the next window's receipt for the same fish", function()
    local left = window("1.1", 100, { nextAt = 103, ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 103.5, itemID = FISH, count = 1 } }, -- the second window's fish, inside this one's tail
      verdicts = { { t = 103.15, confirmed = false, itemID = FISH, qty = 1, kind = "fish", how = "fifo", reason = "leftInWindow" } } })
    local taken = window("1.2", 103, { ev = { ready(103, true, 1, FISH, "4E2A3B"), closed(103.1, 0) },
      receipts = { { t = 103.5, itemID = FISH, count = 1 } },
      verdicts = { { t = 103.5, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local lines = Report.lines({ schema = 1, capture = { windows = successiveCasts(left, taken) } })
    T.truthy(hasLine(lines, "pipeline: 2 ok, 0 missed, 0 other problems"), showLines(lines))
  end)

  -- Codex pass 2, finding 2: a receipt that backs a confirmation in one window is not another's to miss.
  T.it("does not charge the next window with a receipt that backed the earlier window's confirmation", function()
    local late = { t = 103.5, itemID = FISH, count = 1 } -- the first window's own, after the second READY
    local first = window("1.1", 100, { nextAt = 103, ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { late }, verdicts = { { t = 103.5, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local second = window("1.2", 103, { ev = { ready(103, true, 1, FISH, "4E2A3B"), closed(103.1, 0) },
      receipts = { late }, verdicts = { { t = 106.15, confirmed = false, itemID = FISH, qty = 1, kind = "fish", how = "fifo",
        reason = "leftInWindow" } } })
    local lines = Report.lines({ schema = 1, capture = { windows = successiveCasts(first, second) } })
    T.truthy(hasLine(lines, "pipeline: 2 ok, 0 missed, 0 other problems"), showLines(lines))
  end)

  T.it("scores a receipt no confirmation used, held by two windows of its fish, for neither, and says so", function()
    local stray = { t = 103.5, itemID = FISH, count = 1 }
    local function unconfirmed(id, t0, vt)
      return window(id, t0, { nextAt = id == "1.1" and 103 or nil,
        ev = { ready(t0, true, 1, FISH, "4E2A3B"), closed(t0 + 0.1, 0) }, receipts = { stray },
        verdicts = { { t = vt, confirmed = false, itemID = FISH, qty = 1, kind = "fish", how = "fifo", reason = "noReceipt" } } })
    end
    local lines = Report.lines({ schema = 1, capture = { windows = successiveCasts(unconfirmed("1.1", 100, 103.15), unconfirmed("1.2", 103, 106.15)) } })
    T.truthy(hasLine(lines, "pipeline: 2 ok, 0 missed, 0 other problems"), showLines(lines))
    T.truthy(hasLine(lines, "ambiguous receipts 990001x1"), showLines(lines))
  end)

  -- Codex pass 2, finding 3: GetTime restarts with the client, so times compare only within one session.
  T.it("compares window times only within one session", function()
    local stack = { t = 500, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 1,
      slots = { { itemID = FISH, qty = 2, srcKind = "GameObject", srcId = 990900 } } }
    local short = window("1.1", 500, { ev = { stack, closed(500.1, 0) },
      receipts = { { t = 500.3, itemID = FISH, count = 1 }, { t = 501, itemID = FISH, count = 1 } },
      verdicts = { { t = 500.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local nextSession = window("2.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 } },
      verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { short, nextSession } } })
    T.truthy(hasLine(lines, "score: SHORT 990001 (received 2, confirmed 1)"), showLines(lines))
    T.truthy(hasLine(lines, "receipts after the next window's READY: 0"), showLines(lines))
  end)

  T.it("does not call a window whose slot also merged a creature's loot a missed catch", function()
    local mixed = { t = 100, e = "LOOT_READY", autoLoot = true, isFishing = false, n = 1,
      slots = { { itemID = FISH, qty = 2, srcKind = "GameObject", srcId = 990900, srcKinds = { "GameObject", "Creature" } } } }
    local w = window("1.1", 100, { ev = { mixed, closed(100.1, 0) }, receipts = { { t = 100.3, itemID = FISH, count = 2 } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: ok (not fishing loot)"), showLines(lines))
  end)

  -- Codex pass 2, finding 5.
  T.it("counts a zero-slot READY followed by another zero-slot READY as a repeat", function()
    local w = window("1.1", 100, { ev = { ready(100, true, 0), ready(100.2, true, 0), closed(100.3, 0) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "READY listing zero slots before a repeat: 1 window(s): 1.1"), showLines(lines))
  end)

  -- Codex pass 3, finding 3: one Fishing cast vouches for one window (Catch consumes it).
  T.it("does not infer a second GameObject window from a cast the first window already used", function()
    local first = window("1.1", 100, { nextAt = 103, ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 }, { t = 103.3, itemID = JUNK, count = 1 } },
      verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local object = { t = 103, e = "LOOT_READY", autoLoot = true, isFishing = false, n = 1,
      slots = { { itemID = JUNK, qty = 1, srcKind = "GameObject", srcId = 990950 } } }
    local second = window("1.2", 103, { ev = { object, closed(103.1, 0) },
      receipts = { { t = 103.3, itemID = JUNK, count = 1 } }, cast = first.cast }) -- no new cast
    local lines = Report.lines({ schema = 1, capture = { windows = { first, second } } })
    T.truthy(hasLine(lines, "score: ok (not fishing loot)"), showLines(lines))
    T.truthy(hasLine(lines, "pipeline: 2 ok, 0 missed, 0 other problems"), showLines(lines))
  end)

  -- Codex pass 3, finding 4.
  T.it("flags more confirmations than the window listed", function()
    local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 }, { t = 103.5, itemID = FISH, count = 1 } },
      verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" },
        { t = 103.5, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "item" } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "OVER 990001 (confirmed 2, listed 1)"), showLines(lines))
  end)

  -- Codex run 2, finding 2: a receipt backs no more confirmations than its count, however many windows hold it.
  local function fiveListed(t)
    local e = { t = t, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 5, slots = {} }
    for i = 1, 5 do e.slots[i] = { itemID = FISH, qty = 1, srcKind = "GameObject", srcId = 990900 } end
    return e
  end
  local function confirmedFish(t, qty) return { t = t, confirmed = true, itemID = FISH, qty = qty or 1, kind = "fish", how = "window" } end

  T.it("flags confirmations beyond the count of the receipts behind them", function()
    local verdicts = {}
    for i = 1, 5 do verdicts[i] = confirmedFish(100.3) end
    local w = window("1.1", 100, { ev = { fiveListed(100), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 } }, verdicts = verdicts })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: UNBACKED 990001 (confirmed x5, receipts back x1)"), showLines(lines))
  end)

  -- Closeout verifier, A1 and A10: a confirmation counts as many units as its quantity, so one verdict of a stack
  -- needs receipts for the whole stack (a report that counted each verdict as one unit scored both ok).
  T.it("backs a confirmation by its quantity: one verdict of five against a receipt of one", function()
    local w = window("1.1", 100, { ev = { fiveListed(100), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.3, 5) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: UNBACKED 990001 (confirmed x5, receipts back x1)"), showLines(lines))
  end)

  T.it("backs a confirmation by its quantity: a stack of two confirmed whole against a receipt of one", function()
    local stack = { t = 100, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 1,
      slots = { { itemID = FISH, qty = 2, srcKind = "GameObject", srcId = 990900 } } }
    local w = window("1.1", 100, { ev = { stack, closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.3, 2) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: UNBACKED 990001 (confirmed x2, receipts back x1)"), showLines(lines))
  end)

  T.it("counts a receipt that two windows hold once, so two confirmations cannot both use it", function()
    local shared = { t = 103.5, itemID = FISH, count = 1 } -- in the first window's tail and the second's own period
    local function confirmedAt(id, t0)
      return window(id, t0, { nextAt = id == "1.1" and 103 or nil,
        ev = { ready(t0, true, 1, FISH, "4E2A3B"), closed(t0 + 0.1, 0) }, receipts = { shared },
        verdicts = { confirmedFish(103.5) } })
    end
    local lines = Report.lines({ schema = 1, capture = { windows = successiveCasts(confirmedAt("1.1", 100), confirmedAt("1.2", 103)) } })
    T.truthy(hasLine(lines, "score: UNBACKED 990001 (confirmed x1, receipts back x0)"), showLines(lines))
    T.truthy(hasLine(lines, "pipeline: 1 ok, 0 missed, 1 other problems"), showLines(lines))
  end)

  T.it("lets one receipt of two back one confirmation in each of two windows", function()
    local shared = { t = 103.5, itemID = FISH, count = 2 } -- Catch's Confirm spends one receipt's count over windows
    local function confirmedAt(id, t0)
      return window(id, t0, { nextAt = id == "1.1" and 103 or nil,
        ev = { ready(t0, true, 1, FISH, "4E2A3B"), closed(t0 + 0.1, 0) }, receipts = { shared },
        verdicts = { confirmedFish(103.5) } })
    end
    local lines = Report.lines({ schema = 1, capture = { windows = successiveCasts(confirmedAt("1.1", 100), confirmedAt("1.2", 103)) } })
    T.truthy(hasLine(lines, "pipeline: 2 ok, 0 missed, 0 other problems"), showLines(lines))
  end)

  T.it("backs a confirmation made at a later read with the receipt Catch held for it", function()
    -- An empty first READY, the receipt, then a READY that lists the fish: Catch claims the held receipt there.
    local w = window("1.1", 100, { ev = { ready(100, true, 0), ready(100.25, true, 1, FISH, "4E2A3B"), closed(100.4, 0) },
      receipts = { { t = 100.18, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.25) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: ok (listed 990001x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
  end)

  T.it("lets a receipt Catch held back one confirmation at the later read, not two", function()
    local two = { t = 100.25, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 2, slots = {
      { itemID = FISH, qty = 1, srcKind = "GameObject", srcId = 990900 }, { itemID = FISH, qty = 1, srcKind = "GameObject", srcId = 990900 } } }
    local w = window("1.1", 100, { ev = { ready(100, true, 0), two, closed(100.4, 0) },
      receipts = { { t = 100.18, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.25), confirmedFish(100.25) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "UNBACKED 990001 (confirmed x2, receipts back x1)"), showLines(lines))
  end)

  T.it("does not back a confirmation with a receipt that came after it", function()
    local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.5, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.2) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "UNBACKED 990001 (confirmed x1, receipts back x0)"), showLines(lines))
  end)

  T.it("backs a confirmation with its receipt read a GetTime tick later by the probe's frame", function()
    local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.301, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.3) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: ok (listed 990001x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
  end)

  -- Codex run 2, finding 3: each slot index the window's reads list is one unit, the item the first read shows there,
  -- as Catch (AddPending) and the probe (List) count units; one read may not show them all.
  for _, mode in ipairs(MODES) do
    T.it("counts a slot a repeated READY reveals after slot 1 of the same fish was taken (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH) } }
      ctl.fire("LOOT_READY", false)
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.2)
      receipt(ctl, FISH)
      ctl.advance(0.3)
      ctl.loot = { isFishing = true, slots = { { slotType = 0 }, slot(FISH) } } -- slot 1 now empty: LootSlotType None
      ctl.fire("LOOT_READY", false)
      ctl.fire("LOOT_SLOT_CLEARED", 2)
      ctl.advance(0.2)
      receipt(ctl, FISH)
      ctl.advance(0.3)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(10)
      T.eq(#cap(env).windows, 1)
      T.eq(#cap(env).windows[1].verdicts, 2, "Catch confirmed both fish, one per slot")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x2; received 990001x2; confirmed 990001x2)"), showLines(lines))
      noErrors(env, ctl)
    end)

    T.it("adds no unit for another item a later read shows at a slot already listed (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH) } }
      ctl.fire("LOOT_READY", true)
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.14)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.2)
      receipt(ctl, FISH)
      ctl.advance(1)
      -- The same pool looted again with no cast, 1.34 s after the first READY: the probe and Catch both join it, and
      -- both skip its junk, listed at slot 1, which the fish already holds.
      ctl.loot = { isFishing = false, slots = { slot(JUNK), slot(FISH) } }
      ctl.fire("LOOT_READY", true)
      ctl.fire("LOOT_SLOT_CLEARED", 2)
      ctl.advance(0.14)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.2)
      receipt(ctl, FISH)
      ctl.advance(10)
      T.eq(#cap(env).windows, 1)
      T.eq(#cap(env).windows[1].verdicts, 2, "Catch confirmed the fish at slot 1, then the one at slot 2")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x2; received 990001x2; confirmed 990001x2)"), showLines(lines))
      noErrors(env, ctl)
    end)

    -- Codex review of the whole branch, pass 1, finding 4: a READY 3 s into an open window is in the probe's record
    -- (no LOOT_CLOSED, no cast between) but opens a new Catch window, whose slot 1 is a unit of its own. Counting slot 1
    -- once for the whole record dropped the second window's fish and called its confirmation OVER.
    T.it("counts a slot index once per Catch window, not once per record (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH) } }
      ctl.fire("LOOT_READY", false) -- at 1007: Catch's window 1
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      receipt(ctl, FISH)
      ctl.advance(2.9)
      ctl.loot = { isFishing = true, slots = { slot(FISH2) } }
      ctl.fire("LOOT_READY", false) -- at 1010, the window still open: Catch's window 2, the same record
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      receipt(ctl, FISH2)
      ctl.advance(0.1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(10)
      T.eq(#cap(env).windows, 1)
      T.eq(#cap(env).windows[1].verdicts, 2, "Catch confirmed the fish of each of its windows")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x1 990003x1; received 990001x1 990003x1; confirmed 990001x1 990003x1)"),
        showLines(lines))
      noErrors(env, ctl)
    end)
  end

  -- A later Catch window in the record counts its units only if IsFishingLoot vouches for it: with no cast since the
  -- first window took the record's cast, nothing else can (Adapters/Catch.lua OnLoot), and Catch judges none of them.
  T.it("lists nothing for a later Catch window in the record that IsFishingLoot never vouched for", function()
    local again = { t = 103, e = "LOOT_READY", autoLoot = true, isFishing = false, n = 1,
      slots = { { itemID = JUNK, qty = 1, srcKind = "GameObject", srcId = 990900, srcTag = "4E2A3B" } } }
    local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), again, closed(103.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 }, { t = 103.3, itemID = JUNK, count = 1 } },
      verdicts = { confirmedFish(100.3) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: ok (listed 990001x1; received 990001x1 990002x1; confirmed 990001x1)"), showLines(lines))
  end)

  -- A held receipt backs a claim only from a record its Catch window spans: an earlier unspent receipt of the same fish in
  -- another window's record backs nothing here.
  T.it("never backs a confirmation with an earlier receipt from another Catch window's record", function()
    local first = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 1) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 } } })
    local second = window("1.2", 110, { cast = { spell = FISHING, name = "Fishing", t = 106 },
      ev = { ready(110, true, 1, FISH, "C0FFEE"), closed(110.1, 0) },
      verdicts = { confirmedFish(110) } })
    local lines = Report.lines({ schema = 1, capture = { windows = { first, second } } })
    T.truthy(hasLine(lines, "score: UNBACKED 990001 (confirmed x1, receipts back x0)"), showLines(lines))
  end)

  -- Closeout verifier (a_unrelated): a confirmation at the very GetTime of a receipt that only a later record of another
  -- Catch window holds (another pool, 30 s on, whose own fish went unconfirmed). Catch confirms inside the receipt's own
  -- event, and every record whose receipt period covers a receipt holds it, so that receipt was never this window's.
  T.it("never backs a confirmation with a receipt at its time that only another Catch window's record holds", function()
    local first = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      verdicts = { confirmedFish(130.3) } })
    local second = window("1.2", 130, { ev = { ready(130, true, 1, FISH, "C0FFEE"), closed(130.1, 0) },
      receipts = { { t = 130.3, itemID = FISH, count = 1 } },
      verdicts = { { t = 133.15, confirmed = false, itemID = FISH, qty = 1, kind = "fish", how = "window", reason = "noReceipt" } } })
    local lines = Report.lines({ schema = 3, capture = { windows = { first, second } } })
    T.truthy(hasLine(lines, "score: UNBACKED 990001 (confirmed x1, receipts back x0)"), showLines(lines))
    T.truthy(hasLine(lines, "pipeline: 1 ok, 0 missed, 1 other problems"), showLines(lines))
  end)

  -- The record's first Catch window with loot counts without IsFishingLoot: the Fishing cast before it vouches for it.
  T.it("lists the loot of an inferred window, which IsFishingLoot never vouched for", function()
    local w = window("1.1", 100, { ev = { ready(100, false, 1, JUNK, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = JUNK, count = 1 } },
      verdicts = { { t = 100.3, confirmed = true, itemID = JUNK, qty = 1, kind = "junk", how = "window", inferred = true } } })
    local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
    T.truthy(hasLine(lines, "score: ok (listed 990002x1; received 990002x1; confirmed 990002x1)"), showLines(lines))
  end)

  -- A second read can change the listed stack. Take the larger of two
  -- known quantities. A secret read leaves the maximum unknown either way.
  for _, pair in ipairs({ { 2, 1 }, { 1, 2 }, { 2, "<secret>" }, { "<secret>", 2 } }) do
    T.it("reports repeat reads of a stack from " .. pair[1] .. " to " .. pair[2], function()
      local first, second = ready(100, true, 1, FISH), ready(100.25, true, 1, FISH)
      first.slots[1].qty, second.slots[1].qty = pair[1], pair[2]
      local w = window("1.1", 100, { ev = { first, second, closed(100.4, 0) },
        receipts = { { t = 100.5, itemID = FISH, count = 2 } }, verdicts = { confirmedFish(100.5, 2) } })
      local lines = Report.lines({ schema = 1, capture = { windows = { w } } })
      if pair[1] == "<secret>" or pair[2] == "<secret>" then
        T.falsy(hasLine(lines, "score:"), showLines(lines))
        T.truthy(hasLine(lines, "secret item quantity"))
      else
        T.truthy(hasLine(lines, "score: ok (listed 990001x2; received 990001x2; confirmed 990001x2)"), showLines(lines))
      end
    end)
  end

  -- Codex run 2, finding 4: once Catch's confirmation deadline has passed, every unit a window listed has a verdict.
  local function fishAndJunk(t)
    return { t = t, e = "LOOT_READY", autoLoot = false, isFishing = true, n = 2, slots = {
      { itemID = FISH, qty = 1, srcKind = "GameObject", srcId = 990900 }, { itemID = JUNK, qty = 1, srcKind = "GameObject", srcId = 990900 } } }
  end
  -- The fish was taken and confirmed; the junk, left in the window, got no verdict at all.
  local function junkUnjudged(t0, ended)
    local w = window("1.1", t0, { ev = { fishAndJunk(t0), closed(t0 + 1, 1) },
      receipts = { { t = t0 + 0.5, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(t0 + 0.5) } })
    w.ended = ended
    return w
  end
  -- The next window: a fish received and confirmed, a cast at `castAt` if given; open at the save unless `ended` says.
  local function nextOpen(t0, castAt, ended)
    local ev = { ready(t0, true, 1, FISH2, "C0FFEE"), closed(t0 + 0.1, 0) }
    if castAt then ev[#ev + 1] = { t = castAt, e = "UNIT_SPELLCAST_SENT", spellID = FISHING, name = "Fishing" } end
    local w = window("1.2", t0, { ev = ev, receipts = { { t = t0 + 0.3, itemID = FISH2, count = 1 } },
      verdicts = { { t = t0 + 0.3, confirmed = true, itemID = FISH2, qty = 1, kind = "fish", how = "window" } } })
    w.ended = ended
    return w
  end
  local function reportOf(...)
    local rows = { ... }
    if rows[1].ended == "next" then
      rows[2].cast = rows[1].cast
      for _, r in ipairs(rows[2].receipts) do table.insert(rows[1].receipts, r) end
    end
    return Report.lines({ schema = 1, capture = { windows = rows } })
  end

  T.it("flags a listed item with no verdict once Catch's deadline has passed, though another item was judged", function()
    local lines = reportOf(junkUnjudged(100, "tail"))
    T.truthy(hasLine(lines, "score: UNJUDGED 990002 (listed 1, judged 0)"), showLines(lines))
  end)

  -- Codex review of the whole branch, pass 1, finding 5: the probe times a record out 120 s after its last read when no
  -- LOOT_CLOSED came, but Catch keeps its window open while the client still shows the loot, so the timeout proves
  -- nothing. A later window's read (more than 2 s on) ends Catch's window, and the verdicts are due 3 s after that.
  T.it("reconciles a window that timed out once a later window's read ended Catch's window and 3 s went by", function()
    local function timedOut()
      return window("1.1", 100, { ev = { fishAndJunk(100) }, closes = 0, ended = "timeout",
        receipts = { { t = 100.5, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.5) } })
    end
    local ok = "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"
    local alone = reportOf(timedOut())
    T.truthy(hasLine(alone, ok), "no later window: the client may still show the junk" .. showLines(alone))
    local soon = reportOf(timedOut(), nextOpen(300, 303.2)) -- saved 3.2 s after the later window's read
    T.truthy(hasLine(soon, ok), "Catch's timer may not have run yet" .. showLines(soon))
    local later = reportOf(timedOut(), nextOpen(300, 303.5)) -- a cast 3.5 s after it
    T.truthy(hasLine(later, "score: UNJUDGED 990002 (listed 1, judged 0)"), showLines(later))
  end)

  -- The probe's tail runs from the record's last LOOT_CLOSED. A READY 3.5 s after the record's first one (the probe
  -- joins it: nothing closed the record since the READY before) opened a new Catch window, which nothing has closed.
  T.it("waits for a Catch window that opened after the record's last LOOT_CLOSED, though the probe's tail ran out", function()
    local w = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0),
      ready(101, true, 1, FISH, "4E2A3B"), fishAndJunk(103.5) },
      receipts = { { t = 100.05, itemID = FISH, count = 1 }, { t = 103.6, itemID = FISH, count = 1 } },
      verdicts = { confirmedFish(100.05), confirmedFish(103.6) } })
    local lines = reportOf(w)
    T.truthy(hasLine(lines, "score: ok (listed 990001x2 990002x1; received 990001x2; confirmed 990001x2)"), showLines(lines))
  end)

  T.it("flags the rest of a stack that got no verdict", function()
    local stack = { t = 100, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 1,
      slots = { { itemID = FISH, qty = 2, srcKind = "GameObject", srcId = 990900 } } }
    local w = window("1.1", 100, { ev = { stack, closed(100.1, 0) }, receipts = { { t = 100.3, itemID = FISH, count = 1 } },
      verdicts = { confirmedFish(100.3) } })
    local lines = reportOf(w)
    T.truthy(hasLine(lines, "score: UNJUDGED 990001 (listed 2, judged 1)"), showLines(lines))
  end)

  T.it("counts a stack confirmed in part and unconfirmed for the rest as judged", function()
    local stack = { t = 100, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 1,
      slots = { { itemID = FISH, qty = 2, srcKind = "GameObject", srcId = 990900 } } }
    local w = window("1.1", 100, { ev = { stack, closed(100.1, 0) }, receipts = { { t = 100.3, itemID = FISH, count = 1 } },
      verdicts = { confirmedFish(100.3), { t = 103.15, confirmed = false, itemID = FISH, qty = 1, kind = "fish", how = "window",
        reason = "noReceipt" } } })
    local lines = reportOf(w)
    T.truthy(hasLine(lines, "score: ok (listed 990001x2; received 990001x1; confirmed 990001x1)"), showLines(lines))
  end)

  T.it("waits for Catch's deadline: a window still open at the save may yet get its verdicts", function()
    local lines = reportOf(junkUnjudged(100, nil))
    T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
  end)

  T.it("waits for a window the next one ended until its session shows Catch's deadline after its LOOT_CLOSED passed", function()
    local lines = reportOf(junkUnjudged(100, "next"), nextOpen(101.5)) -- saved 0.3 s into the next window
    T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
    T.truthy(hasLine(lines, "score: ok (listed 990003x1; received 990003x1; confirmed 990003x1)"), showLines(lines))
  end)

  T.it("reconciles a window the next one ended once its session goes on past the deadline", function()
    local recast = reportOf(junkUnjudged(100, "next"), nextOpen(101.5, 104.5)) -- a cast 3 s after the next window began
    T.truthy(hasLine(recast, "score: UNJUDGED 990002 (listed 1, judged 0)"), showLines(recast))
    local tail = reportOf(junkUnjudged(100, "next"), nextOpen(101.5, nil, "tail")) -- the next window ran out its tail
    T.truthy(hasLine(tail, "score: UNJUDGED 990002 (listed 1, judged 0)"), showLines(tail))
  end)

  T.it("never takes another session's records as proof that the deadline passed", function()
    local nextSession = window("2.1", 5000, { ev = { ready(5000, true, 1, FISH2, "4E2A3B"), closed(5000.1, 0) },
      receipts = { { t = 5000.3, itemID = FISH2, count = 1 } },
      verdicts = { { t = 5000.3, confirmed = true, itemID = FISH2, qty = 1, kind = "fish", how = "window" } } })
    local lines = reportOf(junkUnjudged(100, "next"), nextOpen(101.5), nextSession) -- logged out 0.3 s into 1.2
    T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
  end)

  -- GetTime from another session is not on this session's clock: its first read never ends this session's window.
  T.it("never takes another session's first read as the end of a Catch window", function()
    local timedOut = window("1.1", 100, { ev = { fishAndJunk(100) }, closes = 0, ended = "timeout",
      receipts = { { t = 100.5, itemID = FISH, count = 1 } }, verdicts = { confirmedFish(100.5) } })
    local nextSession = window("2.1", 150, { ev = { ready(150, true, 1, FISH2, "4E2A3B"), closed(150.1, 0) } })
    local lines = reportOf(timedOut, nextSession)
    T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
  end)

  T.it("waits as long as Catch does, and a record ended by its tail has waited longer", function()
    local _, _, ns = setup()
    T.eq(Report.CONFIRM_SECONDS, ns.Catch.CONFIRM_SECONDS)
    T.truthy(ns.Probe.WINDOW_TAIL > ns.Catch.CONFIRM_SECONDS, "the probe's tail outlasts Catch's deadline")
  end)

  T.it("starts a new Catch window inside a record where Catch does", function()
    local _, _, ns = setup()
    T.eq(Report.SAME_WINDOW_SECONDS, ns.Catch.SAME_WINDOW_SECONDS)
  end)

  T.it("infers a fishing window from a Fishing cast as long after it as Catch does", function()
    local _, _, ns = setup()
    T.eq(Report.CAST_SECONDS, ns.Catch.CAST_SECONDS)
  end)

  T.it("knows how long the probe's tail and timeout ran when it ended a record so", function()
    local _, _, ns = setup()
    T.eq(Report.WINDOW_TAIL, ns.Probe.WINDOW_TAIL)
    T.eq(Report.RECEIPT_TAIL, ns.Probe.RECEIPT_TAIL)
    T.eq(Report.WINDOW_TIMEOUT, ns.Probe.WINDOW_TIMEOUT)
  end)

  -- A record the probe timed out shows that its session went on WINDOW_TIMEOUT past its last read, so an earlier
  -- record whose Catch window closed is past its deadline by then.
  T.it("takes a later record's timeout as proof that its session went past the deadline", function()
    local left = junkUnjudged(100, "next")
    local timedOut = window("1.2", 101.5, { ev = { ready(101.5, true, 1, FISH2, "C0FFEE") }, closes = 0, ended = "timeout" })
    local lines = reportOf(left, timedOut)
    T.truthy(hasLine(lines, "score: UNJUDGED 990002 (listed 1, judged 0)"), showLines(lines))
  end)

  for _, mode in ipairs(MODES) do
    T.it("reconciles the pipeline's own verdicts for a fish taken and a junk item left (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH), slot(JUNK) } }
      ctl.fire("LOOT_READY", false)
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.3)
      receipt(ctl, FISH)
      ctl.advance(1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(6) -- past Catch's deadline (the junk: unconfirmed) and the probe's tail
      cast(ctl, FISHING, "Cast-2") -- the next event ends the record by its tail
      local w = cap(env).windows[1]
      T.eq(w.ended, "tail")
      T.eq(#w.verdicts, 2, "the fish confirmed, the junk unconfirmed")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
      for i = #w.verdicts, 1, -1 do -- the trace a pipeline that drops the junk's verdict leaves
        if not w.verdicts[i].confirmed then table.remove(w.verdicts, i) end
      end
      lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: UNJUDGED 990002 (listed 1, judged 0)"), showLines(lines))
      noErrors(env, ctl)
    end)

    -- Finding 5 through Catch and the probe: the junk is left in a window that never closes, and the client still shows
    -- it 120 s on, when the probe times the record out. Catch's window is still open, so no verdict for the junk is due.
    T.it("expects no verdict for loot the client still shows when the probe times its record out (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH), slot(JUNK) } }
      ctl.fire("LOOT_READY", false) -- at 1007
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.2)
      receipt(ctl, FISH)
      ctl.advance(121) -- the junk still shows; no LOOT_CLOSED
      ctl.fire("ZONE_CHANGED") -- the probe's next event ends the record by timeout
      local w = cap(env).windows[1]
      T.eq(w.ended, "timeout")
      T.eq(#w.verdicts, 1, "the fish confirmed; the junk still in Catch's open window")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
      noErrors(env, ctl)
    end)

    -- Finding 5's second case: a cast, then a READY of the same pool 1 s after the first one. The probe starts a new
    -- record (a cast came between); Catch joins the read to its window (the same source within 2 s), which stays open
    -- while the junk shows. The next record's read did not end it, so the first record's junk is not yet due.
    T.it("expects no verdict yet for loot a later record's read leaves in Catch's open window (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH), slot(JUNK) } }
      ctl.fire("LOOT_READY", false) -- at 1007
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.2)
      receipt(ctl, FISH)
      ctl.advance(0.3)
      cast(ctl, FISHING, "Cast-2")
      ctl.advance(0.5)
      ctl.fire("LOOT_READY", false) -- at 1008: the same pool's loot, a new record
      ctl.advance(4)
      cast(ctl, FISHING, "Cast-3") -- at 1012: the session goes on
      local windows = cap(env).windows
      T.eq(#windows, 2)
      T.eq(windows[1].ended, "next")
      T.eq(#windows[1].verdicts, 1, "the fish confirmed; the junk still in Catch's open window")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
      T.falsy(hasLine(lines, "UNJUDGED 990002 (listed 1, judged 0)"), showLines(lines))
      noErrors(env, ctl)
    end)

    -- Codex review of the whole branch, pass 2, finding 4: Catch's window can begin in the record before. A mob window
    -- of money alone that missed LOOT_CLOSED names no item source for Catch, so Catch joins the bobber's read 1 s later
    -- to it, and a repeated READY 2.5 s after the mob's read opens a second Catch window inside the bobber's record.
    -- Each window's slot 1 is a unit of its own.
    T.it("counts slot units by Catch's windows across the probe's records (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(2)
      ctl.loot = { isFishing = false, slots = { { slotType = 2, name = "12 Copper", qty = 0, texture = 991004,
        sources = { MOB, 12 } } } }
      ctl.fire("LOOT_READY", true) -- at 1002: the mob, money only; its LOOT_CLOSED never arrives
      ctl.advance(1)
      ctl.loot = { isFishing = true, slots = { slot(FISH) } }
      ctl.fire("LOOT_READY", false) -- at 1003: the bobber, a second record; Catch joins it to the mob's window
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      receipt(ctl, FISH)
      ctl.advance(1.4)
      ctl.fire("LOOT_READY", false) -- at 1004.5, 2.5 s after the mob's read: Catch's second window, the same record
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      receipt(ctl, FISH)
      ctl.advance(0.1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(10)
      local windows = cap(env).windows
      T.eq(#windows, 2)
      T.eq(#windows[2].verdicts, 2, "Catch confirmed the fish of each of its windows")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x2; received 990001x2; confirmed 990001x2)"), showLines(lines))
      noErrors(env, ctl)
    end)

    -- The same with the mob's LOOT_CLOSED: Catch joins a read naming no shared source to its window only while that
    -- window is open or fishing, so the bobber's read opens a window of its own, and the READY 1.5 s later joins it.
    T.it("opens a new Catch window after a closed window that was no catch, as Catch does (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(2)
      ctl.loot = { isFishing = false, slots = { { slotType = 2, name = "12 Copper", qty = 0, texture = 991004,
        sources = { MOB, 12 } } } }
      ctl.fire("LOOT_READY", true) -- at 1002: the mob, money only
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.9)
      ctl.loot = { isFishing = true, slots = { slot(FISH) } }
      ctl.fire("LOOT_READY", false) -- at 1003: the bobber, a window of its own
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      receipt(ctl, FISH)
      ctl.advance(1.4)
      ctl.fire("LOOT_READY", false) -- at 1004.5, 1.5 s into the bobber's window: the same window, no new unit
      ctl.advance(0.2)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(10)
      ctl.fire("ZONE_CHANGED") -- ends the record by its tail
      local windows = cap(env).windows
      T.eq(#windows, 2)
      T.eq(#windows[2].verdicts, 1, "Catch listed the fish once")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
      noErrors(env, ctl)
    end)

    -- Codex review of the whole branch, pass 3, finding 2: the fish's receipt came while the money-only mob's record was
    -- open (the bobber's first READY listed nothing), so only that record lists it. Catch held it for its window and
    -- claimed it at the READY that listed the fish, which starts the probe's next record. The receipt backs that
    -- confirmation: one Catch window spans both records.
    for _, catchFirst in ipairs(ORDERS) do
      T.it(("backs a confirmation with the receipt its Catch window held in the record before (%s, %s)")
        :format(mode, orderName(catchFirst)), function()
        local env, ctl, ns = setupFor(mode)
        items(ctl)
        inOrder(ctl, ns, catchFirst)
        ctl.loot = { isFishing = false, slots = { { slotType = 2, name = "12 Copper", qty = 0, texture = 991004,
          sources = { MOB, 12 } } } }
        ctl.fire("LOOT_READY", true) -- at 1000: the mob, money only; its LOOT_CLOSED never arrives
        ctl.advance(1)
        ctl.loot = { isFishing = true, slots = {} }
        ctl.fire("LOOT_READY", true) -- at 1001: the bobber's first READY lists nothing (the mob's record)
        ctl.advance(0.1)
        receipt(ctl, FISH) -- Catch holds it
        ctl.advance(0.15)
        ctl.loot = { isFishing = true, slots = { slot(FISH) } }
        ctl.fire("LOOT_READY", true) -- at 1001.25: lists the fish, a new record; Catch claims the receipt inside it
        ctl.advance(0.1)
        ctl.loot = nil
        ctl.fire("LOOT_CLOSED")
        ctl.advance(6)
        ctl.fire("ZONE_CHANGED")
        local windows = cap(env).windows
        T.eq(#windows, 2)
        T.eq(#windows[2].verdicts, 1, "the fish's confirmation, in the record whose read listed it")
        local lines = Report.lines(env.AzerothAquariumDB)
        T.truthy(hasLine(lines, "score: ok (listed 990001x1; received none; confirmed 990001x1)"), showLines(lines))
        T.falsy(hasLine(lines, "UNBACKED"), showLines(lines))
        noErrors(env, ctl)
      end)
    end

    -- Codex review of the whole branch, pass 3, finding 3: an inferred catch (IsFishingLoot false, the cast vouches)
    -- closes, an empty READY follows, then a READY that IsFishingLoot vouches for repeats the fish, all within 2 s. Catch
    -- joins both to its window, which is fishing though no read said so, and lists the fish once.
    T.it("keeps an inferred window fishing when later reads join it, as Catch does (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(1)
      ctl.loot = { isFishing = false, slots = { slot(FISH) } }
      ctl.fire("LOOT_READY", true) -- at 1001: inferred from the cast
      ctl.advance(0.1)
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.05)
      receipt(ctl, FISH)
      ctl.advance(0.05)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.1)
      ctl.loot = { isFishing = false, slots = {} }
      ctl.fire("LOOT_READY", true) -- at 1001.3: empty
      ctl.advance(0.1)
      ctl.loot = { isFishing = true, slots = { slot(FISH) } }
      ctl.fire("LOOT_READY", true) -- at 1001.4: the fish again
      ctl.advance(0.1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(9)
      ctl.fire("ZONE_CHANGED") -- ends the record by its tail
      local windows = cap(env).windows
      T.eq(#windows, 1)
      T.eq(#windows[1].verdicts, 1, "Catch listed the fish once")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
      noErrors(env, ctl)
    end)

    -- Closeout verifier, T1 and T1b: a recast 0.5 s after a fish was taken (its LOOT_CLOSED never came), then a READY
    -- 1 s into Catch's fishing window that names no loot source and that IsFishingLoot denies. Catch joins that read to
    -- its window and ignores it (Adapters/Catch.lua OnLoot), so the recast still vouches for the next bobber, which it
    -- infers; that read also joins the new bobber's read in the probe's second record. The report spent the cast at the
    -- ignored read, so it never inferred the bobber, dropped its fish (OVER) and listed the ignored read's junk.
    for _, twoSlots in ipairs({ true, false }) do
      T.it(("lists nothing at a read Catch ignores, and leaves its cast for the next bobber: %s (%s)"):format(
        twoSlots and "a repeat READY reveals the bobber's second fish (T1)" or "one fish (T1b)", mode), function()
        for _, catchFirst in ipairs(ORDERS) do
          local env, ctl, ns = setupFor(mode)
          items(ctl)
          inOrder(ctl, ns, catchFirst)
          local function wait(dt)
            ctl.advance(dt)
            ctl.serverTime = 1795000000 + math.floor(ctl.clock - 1000) -- time() follows the clock, as in the client
          end
          local BOBBER2 = "GameObject-0-1-2-3-990903-0000000002"
          local unsourced = slot(JUNK)
          unsourced.sources = nil
          cast(ctl, FISHING, "Cast-1")
          wait(7)
          ctl.loot = { isFishing = true, slots = { slot(FISH) } }
          ctl.fire("LOOT_READY", true) -- at 1007: Catch's fishing window 1; its LOOT_CLOSED never comes
          ctl.fire("LOOT_SLOT_CLEARED", 1)
          wait(0.2)
          receipt(ctl, FISH)
          wait(0.3)
          cast(ctl, FISHING, "Cast-2") -- at 1007.5
          wait(0.5)
          ctl.loot = { isFishing = false, slots = { { slotType = 0 }, unsourced } }
          ctl.fire("LOOT_READY", true) -- at 1008: the probe's second record; Catch joins it to window 1 and ignores it
          wait(2.5)
          ctl.loot = { isFishing = false, slots = { slot(FISH2, 1, BOBBER2) } }
          ctl.fire("LOOT_READY", true) -- at 1010.5: the new bobber; Catch infers it from Cast-2
          ctl.fire("LOOT_SLOT_CLEARED", 1)
          wait(0.1)
          receipt(ctl, FISH2)
          if twoSlots then
            wait(0.15)
            ctl.loot = { isFishing = false, slots = { { slotType = 0 }, slot(FISH2, 1, BOBBER2) } }
            ctl.fire("LOOT_READY", true) -- at 1010.75: the repeat reveals slot 2, the same fish
            ctl.fire("LOOT_SLOT_CLEARED", 2)
            wait(0.1)
            receipt(ctl, FISH2)
            wait(0.2)
          else
            wait(0.3)
          end
          ctl.loot = nil
          ctl.fire("LOOT_CLOSED")
          wait(10)
          ctl.fire("ZONE_CHANGED") -- ends the second record by its tail
          local windows = cap(env).windows
          T.eq(#windows, 2, orderName(catchFirst))
          local confirmed = 0
          for _, v in ipairs(windows[2].verdicts) do
            if v.confirmed and v.itemID == FISH2 then confirmed = confirmed + 1 end
          end
          T.eq(confirmed, twoSlots and 2 or 1, orderName(catchFirst) .. ": Catch inferred the bobber and confirmed its fish")
          local lines = Report.lines(env.AzerothAquariumDB)
          local n = twoSlots and 2 or 1
          T.truthy(hasLine(lines, ("score: ok (listed 990003x%d; received 990003x%d; confirmed 990003x%d)"):format(n, n, n)),
            orderName(catchFirst) .. showLines(lines))
          T.falsy(hasLine(lines, "OVER"), showLines(lines))
          T.falsy(hasLine(lines, "UNJUDGED"), showLines(lines))
          noErrors(env, ctl)
        end
      end)
    end

    -- Codex review of the whole branch, pass 2, finding 5: a mob's loot from another source 1 s after the fishing loot
    -- ends Catch's window there (no shared source), so the junk left in it is due 3 s later, and the session went on.
    T.it("takes a read from another source as the end of Catch's window (" .. mode .. ")", function()
      local env, ctl = setupFor(mode)
      items(ctl)
      cast(ctl)
      ctl.advance(7)
      ctl.loot = { isFishing = true, slots = { slot(FISH), slot(JUNK) } }
      ctl.fire("LOOT_READY", false) -- at 1007
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.2)
      receipt(ctl, FISH)
      ctl.advance(0.8)
      ctl.loot = { isFishing = false, slots = { slot(JUNK, 1, MOB) } }
      ctl.fire("LOOT_READY", true) -- at 1008: a mob, another source: a new record, and a new Catch window
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.advance(0.1)
      receipt(ctl, JUNK) -- the mob's junk
      ctl.advance(0.1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(6)
      cast(ctl, FISHING, "Cast-2") -- ends the mob's record by its tail
      local w = cap(env).windows[1]
      T.eq(w.ended, "next")
      T.eq(#w.verdicts, 2, "the fish confirmed, the junk unconfirmed")
      local lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: ok (listed 990001x1 990002x1; received 990001x1; confirmed 990001x1)"), showLines(lines))
      for i = #w.verdicts, 1, -1 do -- the trace a pipeline that drops the junk's verdict leaves
        if not w.verdicts[i].confirmed then table.remove(w.verdicts, i) end
      end
      lines = Report.lines(env.AzerothAquariumDB)
      T.truthy(hasLine(lines, "score: UNJUDGED 990002 (listed 1, judged 0)"), showLines(lines))
      noErrors(env, ctl)
    end)
  end

  -- The report scores a verdict by what it says, never by how the probe filed it: under the record holding the read
  -- Catch names ("window", stamped with catchWindow, catchAt and catchUnitAt) or by inference ("fifo", unstamped).
  local function filedByInference(db)
    for _, w in ipairs(db.capture.windows) do
      for _, v in ipairs(w.verdicts) do v.how, v.catchWindow, v.catchAt, v.catchUnitAt = "fifo", nil, nil, nil end
    end
    return db
  end
  local function filedByWindow(db)
    for i, w in ipairs(db.capture.windows) do
      for _, v in ipairs(w.verdicts) do v.how, v.catchWindow, v.catchAt, v.catchUnitAt = "window", i, w.t0, w.t0 end
    end
    return db
  end
  local function withoutVerdictLines(lines) -- each verdict's own line prints how it was filed
    local out = {}
    for _, l in ipairs(lines) do
      if not l:find("^  verdict ") then out[#out + 1] = l end
    end
    return table.concat(out, "\n")
  end
  -- A fresh capture of windows whose scores name every problem the report scores.
  local function problemWindows()
    local missed = window("1.1", 100, { ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 } } })
    local partial = junkUnjudged(110, "tail")
    partial.id = "1.2"
    local stack = { t = 120, e = "LOOT_READY", autoLoot = true, isFishing = true, n = 1,
      slots = { { itemID = FISH, qty = 2, srcKind = "GameObject", srcId = 990900 } } }
    local short = window("1.3", 120, { ev = { stack, closed(120.1, 0) }, receipts = { { t = 120.3, itemID = FISH, count = 2 } },
      verdicts = { confirmedFish(120.3) } })
    local five = {}
    for i = 1, 5 do five[i] = confirmedFish(130.3) end
    local unbacked = window("1.4", 130, { ev = { ready(130, true, 1, FISH, "4E2A3B"), closed(130.1, 0) },
      receipts = { { t = 130.3, itemID = FISH, count = 1 } }, verdicts = five })
    -- Start each cast after the preceding five-second tail has expired.
    partial.cast.t, short.cast.t, unbacked.cast.t = 106, 116, 126
    return { schema = 3, capture = { windows = { missed, partial, short, unbacked } } }
  end

  T.it("scores verdicts filed by Catch's window, with their stamps, exactly as verdicts filed by inference", function()
    local paths = { "fixtures/replay/mismatch/stack-counted-as-one.lua" }
    local p = assert(io.popen("ls -1 fixtures/replay"))
    for name in p:lines() do
      if name:match("%.lua$") then paths[#paths + 1] = "fixtures/replay/" .. name end
    end
    p:close()
    T.truthy(#paths >= 10, "the replay fixtures, all recorded with stamped verdicts: " .. #paths)
    for _, path in ipairs(paths) do
      local stamped, n = Report.load(path), 0
      for _, w in ipairs(stamped.capture.windows) do
        for _, v in ipairs(w.verdicts) do
          n = n + 1
          T.eq(v.how, "window", path)
          T.truthy(v.catchWindow and v.catchAt and v.catchUnitAt, path .. ": a verdict without its stamps")
        end
      end
      T.truthy(n > 0, path .. " holds no verdict")
      T.eq(withoutVerdictLines(Report.lines(filedByInference(Report.load(path)))), withoutVerdictLines(Report.lines(stamped)),
        path)
    end
    local byWindow = Report.lines(filedByWindow(problemWindows()))
    local text = showLines(byWindow)
    for _, problem in ipairs({ "MISSED 990001", "UNJUDGED (fishing loot, no verdict)", "UNJUDGED 990002 (listed 1, judged 0)",
      "SHORT 990001", "UNBACKED 990001", "OVER 990001" }) do
      T.truthy(hasLine(byWindow, problem), problem .. text)
    end
    T.eq(withoutVerdictLines(Report.lines(filedByInference(problemWindows()))), withoutVerdictLines(byWindow))
  end)

  -- Codex pass 3, finding 5: the late-receipt tally counts only receipts that belong to the window.
  T.it("tallies as late only a window's own receipts, not the next window's copied into its tail", function()
    local first = window("1.1", 100, { nextAt = 103, ev = { ready(100, true, 1, FISH, "4E2A3B"), closed(100.1, 0) },
      receipts = { { t = 100.3, itemID = FISH, count = 1 }, { t = 103.4, itemID = JUNK, count = 1 } },
      verdicts = { { t = 100.3, confirmed = true, itemID = FISH, qty = 1, kind = "fish", how = "fifo" } } })
    local second = window("1.2", 103, { ev = { ready(103, true, 1, JUNK, "4E2A3B"), closed(103.1, 0) },
      receipts = { { t = 103.4, itemID = JUNK, count = 1 } },
      verdicts = { { t = 103.4, confirmed = true, itemID = JUNK, qty = 1, kind = "junk", how = "fifo" } } })
    local lines = Report.lines({ schema = 1, capture = { windows = successiveCasts(first, second) } })
    T.truthy(hasLine(lines, "receipts after the next window's READY: 0"), showLines(lines))
  end)

  T.it("tallies the open questions across all windows", function()
    local late = { t = 108, itemID = FISH, count = 1 }
    local windows = {
      window("1.1", 100, { ev = { ready(100, false, 0), ready(100.25, true, 1, FISH, "4E2A3B"), closed(103.5, 1),
        { e = "UNIT_SPELLCAST_SENT", t = 105, spellID = 7620, name = "Fishing" } },
        nextAt = 107, receipts = { late } }),
      window("1.2", 107, { ev = { ready(107, true, 1, FISH2, "4E2A3B"),
        { e = "CHAT_MSG_LOOT", mine = true, t = 108, itemID = FISH, count = 1 } },
        receipts = { late }, closes = 0, ended = "timeout", cast = { spell = 7620, name = "Fishing", t = 105 } }),
      window("1.3", 235, { ev = { ready(235, true, 0), closed(235.1, 0) } }), -- zero slots, never repeated
    }
    local lines = Report.lines({ schema = 1, capture = { windows = windows } })
    local text = showLines(lines)
    T.truthy(hasLine(lines, "READY listing zero slots before a repeat: 1 window(s): 1.1"), text)
    T.truthy(hasLine(lines, "windows that never saw LOOT_CLOSED: 1: 1.2 (timeout)"), text)
    T.truthy(hasLine(lines, "receipts after the next window's READY: 1: 1.1 990001 at +1.000"), text)
    T.truthy(hasLine(lines, "GetNumLootItems() at LOOT_CLOSED: 1 read 0, 1 read more"), text)
    T.truthy(hasLine(lines, "IsFishingLoot() false at the first READY of a fishing window: 1: 1.1"), text)
    T.truthy(hasLine(lines, "fishing loot sources: GameObject:990900 x2"), text)
    T.truthy(hasLine(lines, "source tags seen in more than one window: #4E2A3B in 1.1 1.2"), text)
    T.truthy(hasLine(lines, "SENT before fishing windows: 7620 Fishing x1, 990100 Fishing x2 (not in Data/FishingSpells.lua)"), text)
  end)

  T.it("prints errors, modules, the self-test and the bench with its screenshot times", function()
    local env, ctl, ns = setup()
    ns.Probe.RecordError("test:where", "a test error")
    ns.Probe.RecordError("test:where", "a test error")
    ctl.displayToFile[ns.BENCH_DISPLAY_ID] = 991245
    ctl.api("Screenshot", function() end)
    ns.Bench:Run(ns.capture)
    local frame = ns.Bench.frame
    while frame:GetScript("OnUpdate") do
      ctl.advance(0.1)
      frame:GetScript("OnUpdate")(frame, 0.1)
    end
    local lines = Report.lines(env.AzerothAquariumDB)
    local text = showLines(lines)
    T.truthy(hasLine(lines, "errors: 1 distinct"), text)
    T.truthy(hasLine(lines, "2x test:where: a test error"), text)
    T.truthy(hasLine(lines, "modules: boot savedData=ok probe=ok tank=ok"), text)
    T.truthy(hasLine(lines, "self-test (login, quick): 8/8 passed, skipped rolls.murmur3"), text)
    T.truthy(hasLine(lines, "bench display 245:"), text)
    T.truthy(hasLine(lines, "screenshot scene30 server 1795000000"), text)
    T.truthy(hasLine(lines, "screenshot tint server 1795000000"), text)
  end)
end)
