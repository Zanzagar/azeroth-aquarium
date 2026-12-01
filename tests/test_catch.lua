-- The catch pipeline (Adapters/Catch.lua), driven through simulated Forever client events. Every
-- item, spell, object and map ID here is SYNTHETIC (99xxxx), and so is the catalog the pipeline
-- reads: these tests pin the pipeline, not client data. Links use the client's real |cnIQ<q>: form
-- (fixtures/captures/capture-20261201-043743-1.lua), never |cffRRGGBB.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FISH, JUNK, COIN, CHEST, ODD = 990001, 990002, 990003, 990004, 990005
local FISHING_SPELL, OTHER_SPELL = 990100, 990101
local POOL_GUID = "GameObject-0-1-2-3-990900-0000AB"

local ITEMS = {
  [FISH] = { name = "Test Smallfish", quality = 1, class = 7, sub = 8, icon = 991001 },
  -- JUNK, COIN and CHEST carry client classes whose fallback kind differs from the catalog's (like
  -- the real Broken Wine Bottle 2/4, a Poor 15/0 coin and a 7/11 clam), so only the catalog decides.
  [JUNK] = { name = "Test Wine Bottle", quality = 1, class = 2, sub = 4, icon = 991002 },
  [COIN] = { name = "Test Copper Coin", quality = 0, class = 15, sub = 0, icon = 991003 },
  [CHEST] = { name = "Test Clam", quality = 1, class = 7, sub = 11, icon = 991004 },
  [ODD] = { name = "Test Oddfish", quality = 1, class = 7, sub = 11, icon = 991005 }, -- not in the catalog
}

local function catalog()
  local items = {
    { id = FISH, name = "Catalog Smallfish", quality = 1, classID = 7, subclassID = 8, icon = 991001, kind = "fish", src = "docs/research/test.md:1" },
    { id = JUNK, name = "Catalog Wine Bottle", quality = 1, classID = 2, subclassID = 4, icon = 991002, kind = "junk", src = "docs/research/test.md:2" },
    { id = COIN, name = "Catalog Copper Coin", quality = 0, classID = 15, subclassID = 0, icon = 991003, kind = "coin", src = "docs/research/test.md:3" },
    { id = CHEST, name = "Catalog Clam", quality = 1, classID = 7, subclassID = 11, icon = 991004, kind = "treasure", src = "docs/research/test.md:4" },
  }
  local byID = {}
  for _, r in ipairs(items) do byID[r.id] = r end
  return { items = items, byID = byID }
end

local function link(id)
  local it = ITEMS[id]
  return ("|cnIQ%d:|Hitem:%d::::::::39:1490:::::::::|h[%s]|h|r"):format(it.quality, id, it.name)
end

local function setup()
  local env, ctl = W.new()
  ctl.zone = { real = "Test Lake Zone", sub = "Test Cove", map = 9901 }
  ctl.gameTime = { 21, 15 }
  for id, it in pairs(ITEMS) do
    ctl.items[id] = { instant = { id, "Type", "SubType", "", it.icon, it.class, it.sub } }
  end
  local ns = W.boot(env)
  ns.Catalog = catalog()
  ns.FISHING_SPELLS[FISHING_SPELL] = true
  local got = { confirmed = {}, unconfirmed = {} }
  ns.bus:On("CATCH_CONFIRMED", function(c) got.confirmed[#got.confirmed + 1] = c end)
  ns.bus:On("CATCH_UNCONFIRMED", function(c) got.unconfirmed[#got.unconfirmed + 1] = c end)
  return env, ctl, ns, got
end

-- A loot-window slot as the client reports it.
local function slot(id, qty, source)
  local it = ITEMS[id]
  return { link = link(id), name = it.name, qty = qty or 1, quality = it.quality, texture = it.icon,
    sources = { source or POOL_GUID, qty or 1 } }
end

local function openWindow(ctl, isFishing, slots) ctl.loot = { isFishing = isFishing, slots = slots } end
local function closeWindow(ctl, times)
  ctl.loot = nil
  for _ = 1, times or 1 do ctl.fire("LOOT_CLOSED") end
end

-- The player's own loot line; `tail` is what follows the link (".", "x2." or "x20").
local function receipt(ctl, id, tail, guid)
  ctl.fire("CHAT_MSG_LOOT", "You receive loot: " .. link(id) .. (tail or "."), "", "", "", "", "", 0, 0, "", 0, 1,
    guid or ctl.playerGUID)
end

T.describe("a fishing window with auto-loot on", function()
  T.it("becomes one confirmed catch carrying every field (no LOOT_OPENED, LOOT_CLOSED twice)", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl, 2)
    ctl.advance(0.04)
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    local c = got.confirmed[1]
    T.eq(c.itemID, FISH); T.eq(c.name, "Test Smallfish"); T.eq(c.qty, 1); T.eq(c.quality, 1)
    T.eq(c.kind, "fish"); T.eq(c.classID, 7); T.eq(c.subclassID, 8); T.eq(c.icon, 991001)
    T.eq(c.zone, "Test Lake Zone"); T.eq(c.subzone, "Test Cove"); T.eq(c.mapID, 9901)
    T.eq(c.hour, 21); T.eq(c.minute, 15); T.eq(c.ts, 1795000000)
    T.eq(c.sourceKind, "GameObject"); T.eq(c.sourceID, 990900)
    T.eq(c.inferred, false); T.eq(c.confirmed, true)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("a fishing window with auto-loot off", function()
  T.it("confirms a catch the player clicks 10 s after the window opened, and nothing goes unconfirmed", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(10)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(got.confirmed[1].qty, 1)
    T.eq(#ctl.errors, 0)
  end)
end)

-- Each verdict names the loot window Catch judged it in, so Capture/Probe.lua files it under that window's record
-- and tools/replay.lua compares it with that window alone: the window's number, counting up within a session, and
-- the GetTime of the read that opened it.
T.describe("the loot window each verdict judged", function()
  T.it("carries the window's number, counting up, and its opening GetTime, however often its reads repeat", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false) -- at 1000: the first window opens
    ctl.advance(0.25)
    ctl.fire("LOOT_READY", false) -- the same window, read again
    ctl.fire("LOOT_OPENED", false, false)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    closeWindow(ctl)
    ctl.advance(4.75) -- at 1005: the second window
    openWindow(ctl, true, { slot(JUNK, 1) })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl) -- the junk is left: unconfirmed 3 s later
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 1)
    T.eq(got.confirmed[1].windowID, 1)
    T.eq(got.confirmed[1].windowAt, 1000, "when the window opened, not when the receipt came")
    T.eq(got.unconfirmed[1].windowID, 2)
    T.eq(got.unconfirmed[1].windowAt, 1005)
    T.eq(#ctl.errors, 0)
  end)

  -- Capture/Probe.lua files a verdict under the record holding the read that listed its unit. That is not always the
  -- read that opened the window: a later read Catch joins to the window lists the slots it adds there.
  T.it("carries the GetTime of the read that listed each unit: the opening read, or a later read of the window", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false) -- at 1000: the window opens, listing the fish
    ctl.advance(0.25)
    openWindow(ctl, true, { slot(FISH, 1), slot(JUNK, 1) })
    ctl.fire("LOOT_OPENED", false, false) -- at 1000.25: the same window, now listing the junk too
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    closeWindow(ctl) -- the junk is left: unconfirmed 3 s later
    ctl.advance(4)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 1)
    T.eq(got.confirmed[1].unitAt, 1000, "the fish: listed by the opening read")
    T.eq(got.unconfirmed[1].unitAt, 1000.25, "the junk: listed by the later read")
    T.eq(got.unconfirmed[1].windowID, 1, "in the same window")
    T.eq(got.unconfirmed[1].windowAt, 1000)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("items that never reach the bags", function()
  T.it("bags full: no receipt within 3 s of the window closing makes one unconfirmed catch", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("UI_ERROR_MESSAGE", 3, "Inventory is full.")
    ctl.advance(20) -- the full window stays open while the player looks at it
    closeWindow(ctl)
    ctl.advance(2.9)
    T.eq(#got.unconfirmed, 0, "nothing before 3 s")
    ctl.advance(0.3)
    T.eq(#got.unconfirmed, 1)
    T.eq(#got.confirmed, 0)
    local c = got.unconfirmed[1]
    T.eq(c.itemID, FISH); T.eq(c.name, "Test Smallfish"); T.eq(c.qty, 1); T.eq(c.quality, 1)
    T.eq(c.kind, "fish"); T.eq(c.classID, 7); T.eq(c.subclassID, 8); T.eq(c.icon, 991001)
    T.eq(c.zone, "Test Lake Zone"); T.eq(c.subzone, "Test Cove"); T.eq(c.mapID, 9901)
    T.eq(c.hour, 21); T.eq(c.minute, 15); T.eq(c.ts, 1795000000)
    T.eq(c.sourceKind, "GameObject"); T.eq(c.sourceID, 990900)
    T.eq(c.inferred, false); T.eq(c.confirmed, false)
    T.eq(c.reason, "bagsFull")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("the 3-second receipt rule", function()
  local function lootAndClose(ctl, cleared)
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    if cleared then ctl.fire("LOOT_SLOT_CLEARED", 1) end
    closeWindow(ctl)
  end

  T.it("a receipt 2.9 s after the window closed confirms, and nothing goes unconfirmed later", function()
    local _, ctl, _, got = setup()
    lootAndClose(ctl, true)
    ctl.advance(2.9)
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a receipt 3.02 s after the window closed is too late: one unconfirmed catch, and the line adds nothing", function()
    local _, ctl, _, got = setup()
    lootAndClose(ctl, true)
    ctl.advance(3.02)
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 0)
    T.eq(#got.unconfirmed, 1)
    T.eq(got.unconfirmed[1].reason, "noReceipt", "the slot was looted but no receipt came")
    T.eq(#ctl.errors, 0)
  end)

  T.it("an item nobody took from the window is unconfirmed as leftInWindow", function()
    local _, ctl, _, got = setup()
    lootAndClose(ctl, false)
    ctl.advance(3.2)
    T.eq(#got.unconfirmed, 1)
    T.eq(got.unconfirmed[1].reason, "leftInWindow")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("one loot window, however its events repeat", function()
  T.it("LOOT_READY twice (0.25 s apart) and then LOOT_OPENED: one catch", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.advance(0.25)
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("LOOT_READY, LOOT_CLOSED twice, then a late second LOOT_READY that still lists the items: one catch", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.fire("LOOT_CLOSED"); ctl.fire("LOOT_CLOSED") -- the auto-loot trace closes before the second READY
    ctl.advance(0.04)
    receipt(ctl, FISH)
    ctl.advance(0.07)
    ctl.fire("LOOT_READY", true) -- ctl.loot still holds the slot: the worst case for dedupe
    closeWindow(ctl) -- and then ends, so a duplicate unit would surface as unconfirmed
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a second fishing window more than 2 s later counts again, even without LOOT_CLOSED in between", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.advance(2.5) -- no LOOT_CLOSED arrives for the first window
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    receipt(ctl, FISH)
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 1, "one receipt confirms one unit")
    T.eq(#got.unconfirmed, 1, "the other unit's clock started when the next window opened")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("stacks and receipt counts", function()
  local function fishWindow(ctl, slots)
    openWindow(ctl, true, slots)
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl, 2)
  end

  T.it("a Luremaster stack of 2 in one slot with one 'x2.' receipt: one confirmed catch of 2", function()
    local _, ctl, _, got = setup()
    fishWindow(ctl, { slot(FISH, 2) })
    receipt(ctl, FISH, "x2.")
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].qty, 2)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("the same stack received as two single lines: two confirmed catches of 1", function()
    local _, ctl, _, got = setup()
    fishWindow(ctl, { slot(FISH, 2) })
    receipt(ctl, FISH)
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 2)
    T.eq(got.confirmed[1].qty, 1); T.eq(got.confirmed[2].qty, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("reads the count from the client's period-less form ('|h|rx20', as in the 2026-12-01 capture)", function()
    local _, ctl, _, got = setup()
    fishWindow(ctl, { slot(FISH, 20) })
    receipt(ctl, FISH, "x20")
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].qty, 20)
    T.eq(#got.unconfirmed, 0)
  end)

  T.it("a receipt for part of a stack: the rest is reported unconfirmed", function()
    local _, ctl, _, got = setup()
    fishWindow(ctl, { slot(FISH, 2) })
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 1); T.eq(got.confirmed[1].qty, 1)
    T.eq(#got.unconfirmed, 1); T.eq(got.unconfirmed[1].qty, 1)
    T.eq(#ctl.errors, 0)
  end)

  T.it("one 'x2.' receipt covers two one-fish slots of the same item", function()
    local _, ctl, _, got = setup()
    fishWindow(ctl, { slot(FISH, 1), slot(FISH, 1) })
    receipt(ctl, FISH, "x2.")
    ctl.advance(5)
    local total = 0
    for _, c in ipairs(got.confirmed) do total = total + c.qty end
    T.eq(total, 2)
    T.eq(#got.unconfirmed, 0)
  end)
end)

-- Loot one fishing window with the given slots, receive `receipts`, and let every clock run out.
local function fishAndReceive(ctl, slots, receipts)
  openWindow(ctl, true, slots)
  ctl.fire("LOOT_READY", true)
  ctl.fire("LOOT_SLOT_CLEARED", 1)
  closeWindow(ctl)
  for _, id in ipairs(receipts or {}) do receipt(ctl, id) end
  ctl.advance(5)
end

T.describe("what each catch is", function()
  for _, c in ipairs({ { JUNK, "junk", 1 }, { COIN, "coin", 0 }, { CHEST, "treasure", 1 } }) do
    T.it(("a %s window is a %s catch (the catalog's kind)"):format(ITEMS[c[1]].name, c[2]), function()
      local _, ctl, _, got = setup()
      fishAndReceive(ctl, { slot(c[1], 1) }, { c[1] })
      T.eq(#got.confirmed, 1)
      T.eq(got.confirmed[1].itemID, c[1])
      T.eq(got.confirmed[1].kind, c[2])
      T.eq(got.confirmed[1].quality, c[3])
      T.eq(#ctl.errors, 0)
    end)
  end

  T.it("an item the catalog lacks is classified from its client class (7/11: fish)", function()
    local _, ctl, _, got = setup()
    fishAndReceive(ctl, { slot(ODD, 1) }, { ODD })
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].kind, "fish")
    T.eq(got.confirmed[1].classID, 7); T.eq(got.confirmed[1].subclassID, 11)
  end)

  T.it("uses the client's own item name, and the catalog's when the client gives none", function()
    local _, ctl, _, got = setup()
    local nameless = slot(FISH, 1)
    nameless.name = nil
    fishAndReceive(ctl, { nameless }, { FISH })
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].name, "Catalog Smallfish")
  end)

  T.it("ignores money in the window", function()
    local _, ctl, _, got = setup()
    local money = { slotType = 2, name = "12 Copper", qty = 0, quality = 0, texture = 133784 }
    local typedMoney = { slotType = 2, link = link(JUNK), name = "Test Boot", qty = 1, quality = 0 }
    fishAndReceive(ctl, { money, typedMoney, slot(FISH, 1) }, { FISH })
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#got.unconfirmed, 0, "no catch was made from a money slot")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("whose loot line confirms a catch", function()
  T.it("another player's line for the same item confirms nothing", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl)
    receipt(ctl, FISH, ".", "Player-1-0000000B")
    ctl.advance(5)
    T.eq(#got.confirmed, 0)
    T.eq(#got.unconfirmed, 1)
    T.eq(#ctl.errors, 0)
  end)

  T.it("the player's line for an item no fishing window held (e.g. a craft) confirms nothing", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl)
    ctl.fire("CHAT_MSG_LOOT", "You create: " .. link(CHEST) .. ".", "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    T.eq(#got.confirmed, 0, "the craft line confirmed the pending fish")
    receipt(ctl, FISH) -- positive control: the fish's own line
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

local MOB_GUID = "Creature-0-1-2-3-990800-0000CD"
local CHEST_GUID = "GameObject-0-1-2-3-990901-0000EF"
local BAG_ITEM_GUID = "Item-1-0-40000000ABCDEF"

local function cast(ctl, spellID) ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", spellID) end

-- A loot window IsFishingLoot() does not vouch for; returns once its clocks have run out.
local function unvouchedWindow(ctl, id, source)
  openWindow(ctl, false, { slot(id, 1, source) })
  ctl.fire("LOOT_READY", true)
  ctl.fire("LOOT_SLOT_CLEARED", 1)
  closeWindow(ctl)
  receipt(ctl, id)
  ctl.advance(5)
end

T.describe("windows IsFishingLoot() does not vouch for", function()
  T.it("a GameObject window within 30 s of a Fishing cast is an inferred catch", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(12)
    unvouchedWindow(ctl, FISH, POOL_GUID)
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].inferred, true)
    T.eq(got.confirmed[1].sourceKind, "GameObject"); T.eq(got.confirmed[1].sourceID, 990900)
    T.eq(#ctl.errors, 0)
  end)

  T.it("LOOT_READY says not fishing, LOOT_OPENED says fishing: one catch, not inferred", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(12)
    openWindow(ctl, false, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.loot.isFishing = true
    ctl.advance(0.25)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].inferred, false)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("one Fishing cast feeds one window: a GameObject loot right after the catch is not a second catch", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(12)
    unvouchedWindow(ctl, FISH, POOL_GUID) -- the catch (positive control)
    unvouchedWindow(ctl, CHEST, CHEST_GUID) -- a cast-less object looted 5 s later
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#got.unconfirmed, 0)
  end)

  T.it("ignores a chest opened after another cast, until the next Fishing cast", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(3)
    cast(ctl, OTHER_SPELL) -- e.g. Opening
    ctl.advance(2)
    unvouchedWindow(ctl, CHEST, CHEST_GUID)
    T.eq(#got.confirmed, 0, "the chest is not a catch")
    cast(ctl, FISHING_SPELL)
    ctl.advance(12)
    unvouchedWindow(ctl, FISH, POOL_GUID)
    T.eq(#got.confirmed, 1, "positive control")
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#ctl.errors, 0)
  end)

  T.it("ignores mob loot after a Fishing cast", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(3)
    unvouchedWindow(ctl, JUNK, MOB_GUID)
    T.eq(#got.confirmed, 0, "the mob's loot is not a catch")
    unvouchedWindow(ctl, FISH, POOL_GUID)
    T.eq(#got.confirmed, 1, "positive control: the cast still feeds the real catch")
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#ctl.errors, 0)
  end)

  T.it("ignores an item opened from the bags right after a Fishing cast", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(3)
    openWindow(ctl, false, { slot(CHEST, 1, BAG_ITEM_GUID) })
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, CHEST)
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 0, "the opened item's contents are not a catch")
    unvouchedWindow(ctl, FISH, POOL_GUID)
    T.eq(#got.confirmed, 1, "positive control")
    T.eq(#ctl.errors, 0)
  end)

  T.it("ignores a GameObject window more than 30 s after the Fishing cast", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(31)
    unvouchedWindow(ctl, CHEST, CHEST_GUID)
    T.eq(#got.confirmed, 0)
    cast(ctl, FISHING_SPELL)
    ctl.advance(29)
    unvouchedWindow(ctl, FISH, POOL_GUID)
    T.eq(#got.confirmed, 1, "positive control at 29 s")
    T.eq(#ctl.errors, 0)
  end)
end)

-- Secret values: `secret` is the set the client would mark secret. Every stubbed API function (but
-- issecretvalue itself) is wrapped to record any secret argument it receives.
local function withSecrets(env, ctl)
  local secret, leaks = {}, {}
  env.issecretvalue = function(v) return v ~= nil and secret[v] == true end
  local function wrap(holder, key, path)
    local f = holder[key]
    holder[key] = function(...)
      for i = 1, select("#", ...) do
        local v = select(i, ...)
        if v ~= nil and secret[v] then leaks[#leaks + 1] = path end
      end
      return f(...)
    end
  end
  for k, v in pairs(env) do
    if type(v) == "function" and k ~= "issecretvalue" then wrap(env, k, k)
    elseif type(v) == "table" and type(k) == "string" and k:match("^C_") then
      for f, fn in pairs(v) do if type(fn) == "function" then wrap(v, f, k .. "." .. f) end end
    end
  end
  local function noLeaks()
    T.eq(#leaks, 0, "secret passed into: " .. table.concat(leaks, ", "))
    T.eq(#ctl.errors, 0)
  end
  return secret, noLeaks
end

local function noSecretFields(events, secret)
  for _, e in ipairs(events) do
    for k, v in pairs(e) do T.falsy(secret[v], "secret in field " .. tostring(k)) end
  end
end

T.describe("secret values", function()
  T.it("a secret IsFishingLoot() vouches for nothing", function()
    local env, ctl, _, got = setup()
    local secret, noLeaks = withSecrets(env, ctl)
    secret[true] = true -- IsFishingLoot() answers true, but as a secret
    fishAndReceive(ctl, { slot(FISH, 1) }, { FISH })
    T.eq(#got.confirmed, 0)
    secret[true] = nil
    fishAndReceive(ctl, { slot(FISH, 1) }, { FISH })
    T.eq(#got.confirmed, 1, "positive control")
    noLeaks()
  end)

  T.it("a secret Fishing spellID on UNIT_SPELLCAST_SENT vouches for no cast", function()
    local env, ctl, _, got = setup()
    local secret, noLeaks = withSecrets(env, ctl)
    secret[FISHING_SPELL] = true
    cast(ctl, FISHING_SPELL)
    ctl.advance(10)
    unvouchedWindow(ctl, FISH, POOL_GUID)
    T.eq(#got.confirmed, 0)
    secret[FISHING_SPELL] = nil
    cast(ctl, FISHING_SPELL)
    ctl.advance(10)
    unvouchedWindow(ctl, FISH, POOL_GUID)
    T.eq(#got.confirmed, 1, "positive control")
    noLeaks()
  end)

  T.it("a secret loot line confirms nothing", function()
    local env, ctl, _, got = setup()
    local secret, noLeaks = withSecrets(env, ctl)
    local text = "You receive loot: " .. link(FISH) .. "."
    secret[text] = true
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl)
    ctl.fire("CHAT_MSG_LOOT", text, "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    ctl.advance(5)
    T.eq(#got.confirmed, 0)
    T.eq(#got.unconfirmed, 1)
    secret[text] = nil
    fishAndReceive(ctl, { slot(FISH, 1) }, { FISH })
    T.eq(#got.confirmed, 1, "positive control")
    noLeaks()
  end)

  T.it("a loot line whose GUID is secret confirms nothing, even when it is the player's", function()
    local env, ctl, _, got = setup()
    local secret, noLeaks = withSecrets(env, ctl)
    secret[ctl.playerGUID] = true
    fishAndReceive(ctl, { slot(FISH, 1) }, { FISH })
    T.eq(#got.confirmed, 0)
    T.eq(#got.unconfirmed, 1)
    secret[ctl.playerGUID] = nil
    fishAndReceive(ctl, { slot(FISH, 1) }, { FISH })
    T.eq(#got.confirmed, 1, "positive control")
    noLeaks()
  end)

  T.it("secret slot fields never reach a catch or an API", function()
    local env, ctl, _, got = setup()
    local secret, noLeaks = withSecrets(env, ctl)
    local s = slot(FISH, 1)
    s.name, s.qty, s.quality, s.texture = "SECRET-NAME", 990777, 990778, 990779
    s.sources = { "GameObject-0-1-2-3-990900-5EC2E7", 1 }
    for _, v in ipairs({ s.name, s.qty, s.quality, s.texture, s.sources[1] }) do secret[v] = true end
    local hidden = slot(JUNK, 1)
    secret[hidden.link] = true -- a slot whose link is secret is skipped
    fishAndReceive(ctl, { s, hidden }, { FISH, JUNK })
    T.eq(#got.confirmed, 1)
    local c = got.confirmed[1]
    T.eq(c.itemID, FISH)
    T.eq(c.name, "Catalog Smallfish"); T.eq(c.qty, 1); T.eq(c.quality, 1)
    T.eq(c.sourceKind, nil); T.eq(c.sourceID, nil)
    T.eq(#got.unconfirmed, 0, "a secret stack size became a stack of 1, wholly confirmed")
    noSecretFields(got.confirmed, secret)
    noSecretFields(got.unconfirmed, secret)
    noLeaks()
  end)

  T.it("a secret error type is not read as 'Inventory is full.'", function()
    local env, ctl, _, got = setup()
    local secret, noLeaks = withSecrets(env, ctl)
    secret[3] = true
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("UI_ERROR_MESSAGE", 3, "Inventory is full.")
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.unconfirmed, 1)
    T.eq(got.unconfirmed[1].reason, "leftInWindow")
    secret[3] = nil
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("UI_ERROR_MESSAGE", 3, "Inventory is full.")
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(got.unconfirmed[2].reason, "bagsFull", "positive control")
    noLeaks()
  end)
end)

T.describe("loot right after a catch", function()
  T.it("a mob looted 1 s after an auto-looted catch adds nothing, even with more slots", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl, 2)
    receipt(ctl, FISH)
    ctl.advance(1)
    openWindow(ctl, false, { slot(JUNK, 1, MOB_GUID), slot(CHEST, 1, MOB_GUID) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1); ctl.fire("LOOT_SLOT_CLEARED", 2)
    closeWindow(ctl, 2)
    receipt(ctl, JUNK); receipt(ctl, CHEST)
    ctl.advance(5)
    T.eq(#got.confirmed, 1, "only the fish")
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("every caught unit ends in exactly one event", function()
  T.it("a slot first listed by a vouched LOOT_READY after the window closed still resolves", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, {}) -- the first LOOT_READY lists nothing yet
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    ctl.advance(0.2)
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.loot = nil
    ctl.advance(5)
    T.eq(#got.confirmed + #got.unconfirmed, 1)
    T.eq(#got.unconfirmed, 1, "no receipt came")
    T.eq(#ctl.errors, 0)
  end)
end)

-- Regression tests from the slice's first adversarial (Codex) review: each reproduced a claim before its fix.
T.describe("window identity when the client's events go missing or repeat", function()
  T.it("a mob window 1 s after a fishing window that never got LOOT_CLOSED adds nothing", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    ctl.advance(1) -- no LOOT_CLOSED for the fishing window
    openWindow(ctl, false, { slot(JUNK, 1, MOB_GUID), slot(CHEST, 1, MOB_GUID) })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    receipt(ctl, JUNK); receipt(ctl, CHEST)
    ctl.advance(5)
    T.eq(#got.confirmed, 1, "only the fish")
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a slot a repeated LOOT_READY lists after LOOT_CLOSED keeps the window's own 3 s deadline", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, {})
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    ctl.advance(0.2)
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.loot = nil
    ctl.advance(2.9) -- 3.1 s after the window closed
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 0)
    T.eq(#got.unconfirmed, 1)
    T.eq(#ctl.errors, 0)
  end)

  T.it("an inferred catch first listed after an empty window closed still ends in one event", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(5)
    openWindow(ctl, false, {})
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    ctl.advance(0.2)
    openWindow(ctl, false, { slot(FISH, 1, POOL_GUID) })
    ctl.fire("LOOT_READY", true)
    ctl.loot = nil -- the client shows no loot window any more, and no LOOT_CLOSED follows
    ctl.advance(20)
    T.eq(#got.confirmed + #got.unconfirmed, 1)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a repeated LOOT_READY after LOOT_CLOSED that lists another slot from the same object catches it", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(5)
    openWindow(ctl, false, { slot(FISH, 1, POOL_GUID) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl)
    ctl.advance(0.2)
    openWindow(ctl, false, { slot(FISH, 1, POOL_GUID), slot(JUNK, 1, POOL_GUID) })
    ctl.fire("LOOT_READY", true)
    ctl.loot = nil
    receipt(ctl, FISH); receipt(ctl, JUNK)
    ctl.advance(5)
    T.eq(#got.confirmed, 2)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("window identity without a LOOT_CLOSED", function()
  T.it("a read that names no loot source, 1 s into a fishing window, adds nothing it does not vouch for", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    ctl.advance(1) -- no LOOT_CLOSED; the next read names no source at all
    local a, b = slot(JUNK, 1), slot(CHEST, 1)
    a.sources, b.sources = nil, nil
    openWindow(ctl, false, { a, b })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    receipt(ctl, JUNK); receipt(ctl, CHEST)
    ctl.advance(5)
    T.eq(#got.confirmed, 1, "only the fish")
    T.eq(got.confirmed[1].itemID, FISH)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("loot from another source within 2 s ends the fishing window: its untaken fish is due 3 s later", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.advance(1) -- no LOOT_CLOSED; a mob window opens and stays open
    openWindow(ctl, false, { slot(JUNK, 1, MOB_GUID) })
    ctl.fire("LOOT_READY", false)
    ctl.advance(3.2)
    T.eq(#got.unconfirmed, 1, "the fish was due 3 s after the mob window replaced its window")
    T.eq(got.unconfirmed[1].itemID, FISH)
    T.eq(got.unconfirmed[1].reason, "leftInWindow")
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.unconfirmed, 1)
    T.eq(#got.confirmed, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

-- Regression tests from the slice's second adversarial (Codex) review.
T.describe("receipts that belong to another window", function()
  T.it("a receipt that arrives before a repeated LOOT_READY lists its slot still confirms that slot", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, {}) -- the first LOOT_READY lists nothing
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.14)
    closeWindow(ctl, 2)
    ctl.advance(0.04)
    receipt(ctl, FISH) -- before any read listed the fish
    ctl.advance(0.07)
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.loot = nil
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("an earlier receipt for the same item (bought, crafted) never confirms a later window's fish", function()
    local _, ctl, _, got = setup()
    receipt(ctl, FISH) -- e.g. bought from a vendor: no fishing window holds it
    ctl.advance(1)
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl) -- the fish was never taken
    ctl.advance(5)
    T.eq(#got.confirmed, 0)
    T.eq(#got.unconfirmed, 1)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("loot from several sources", function()
  T.it("a repeated read listing the same sources in another order is the same window", function()
    local _, ctl, _, got = setup()
    local other = "GameObject-0-1-2-3-990902-0000AC"
    local first, again = slot(FISH, 1), slot(FISH, 1)
    first.sources = { POOL_GUID, 1, other, 1 }
    again.sources = { other, 1, POOL_GUID, 1 }
    openWindow(ctl, true, { first })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    ctl.advance(0.25)
    openWindow(ctl, true, { again })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0, "one unit, one event")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a slot that names a mob among its sources is never inferred as fishing loot", function()
    local _, ctl, _, got = setup()
    cast(ctl, FISHING_SPELL)
    ctl.advance(3)
    local mixed = slot(JUNK, 1)
    mixed.sources = { POOL_GUID, 1, MOB_GUID, 1 }
    unvouchedWindow(ctl, JUNK, nil)
    T.eq(#got.confirmed, 1, "positive control: a plain GameObject window infers")
    cast(ctl, FISHING_SPELL)
    ctl.advance(3)
    openWindow(ctl, false, { mixed })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl)
    receipt(ctl, JUNK)
    ctl.advance(5)
    T.eq(#got.confirmed, 1, "the mixed-source slot was not a catch")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("a window that opens right after a coin-only window", function()
  -- A read that follows a closed window with no item slots is not that window repeating: inheriting
  -- the closed window's deadline (a fix the second review proposed) would report this slow manual
  -- catch unconfirmed.
  T.it("keeps its own clock: a fish looted 5 s after opening the bobber is confirmed", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, false, { { slotType = 2, name = "3 Copper", qty = 0, quality = 0, sources = { MOB_GUID, 3 } } })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl, 2) -- the coins were auto-looted
    ctl.advance(0.5)
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(5) -- the player reads the window before clicking
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

-- Regression tests from the slice's third adversarial (Codex) review: a received fish reported unconfirmed.
T.describe("a fish that reached the bags is never reported unconfirmed", function()
  T.it("a manual catch opened 0.5 s after a coin-only window, whose LOOT_CLOSED never comes", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, false, { { slotType = 2, name = "3 Copper", qty = 0, quality = 0, sources = { MOB_GUID, 3 } } })
    ctl.fire("LOOT_READY", true)
    closeWindow(ctl, 2)
    ctl.advance(0.5)
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(4.9)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.loot = nil -- the player took the fish; no LOOT_CLOSED arrives
    ctl.advance(0.2) -- the liveness check ran at 5.5 s
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a receipt that arrives before a repeated LOOT_READY vouches for the window", function()
    local _, ctl, _, got = setup()
    local s = slot(FISH, 1)
    s.sources = nil
    openWindow(ctl, false, { s }) -- not vouched, no source, no cast: not counted yet
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH)
    ctl.advance(0.1)
    ctl.loot.isFishing = true
    ctl.fire("LOOT_READY", true) -- the repeated LOOT_READY vouches for the same window
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a catch's receipt that arrives after a mob window holding the same item opened", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl)
    openWindow(ctl, false, { slot(FISH, 1, MOB_GUID) })
    ctl.fire("LOOT_READY", false)
    receipt(ctl, FISH) -- the catch's own receipt, late
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

-- Verifier catch-1 (N07, X02): a receipt confirmed the oldest pending unit of its item from ANY
-- window, so a fish left in a closed window could be confirmed by another window's receipt for the
-- same item. A receipt may confirm a unit of an earlier window only if something was taken from it.
T.describe("receipts never confirm a unit left in an earlier window (verifier catch-1)", function()
  local POOL2_GUID = "GameObject-0-1-2-3-990900-0000AC"

  T.it("a mob's drop of the same item after a fishing window closed untaken confirms nothing (N07)", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(2)
    closeWindow(ctl) -- closed with the fish still in it
    ctl.advance(1.5)
    openWindow(ctl, false, { slot(FISH, 1, "Creature-0-1-2-3-990800-0000CD") })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl, 2)
    receipt(ctl, FISH) -- the mob's fish reached the bags
    ctl.advance(5)
    T.eq(#got.confirmed, 0, "the mob's loot is no catch")
    T.eq(#got.unconfirmed, 1)
    T.eq(got.unconfirmed[1].reason, "leftInWindow")
    T.eq(#ctl.errors, 0)
  end)

  T.it("the next cast's catch of the same fish confirms its own window, not the untaken one (X02)", function()
    local _, ctl, _, got = setup()
    ctl.serverTime = 1795000000
    openWindow(ctl, true, { slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(0.6)
    closeWindow(ctl) -- closed with the fish still in it
    ctl.advance(2.4)
    ctl.serverTime = 1795000003
    openWindow(ctl, true, { slot(FISH, 1, POOL2_GUID) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl, 2)
    ctl.advance(0.18)
    receipt(ctl, FISH)
    ctl.advance(5)
    T.eq(#got.confirmed, 1)
    T.eq(got.confirmed[1].ts, 1795000003, "the confirmed catch is the second window's")
    T.eq(#got.unconfirmed, 1)
    T.eq(got.unconfirmed[1].ts, 1795000000, "the untaken fish is the first window's")
    T.eq(got.unconfirmed[1].reason, "leftInWindow")
    T.eq(#ctl.errors, 0)
  end)
end)

-- Codex integration pass 1: "something was taken from the window" is per window, so taking and
-- confirming the junk let a mob's receipt for the same fish confirm the fish left beside it. A
-- cleared slot now accounts for one confirmed slot; only a clear no confirmation explains yet lets
-- another window's receipt confirm a unit of that window.
T.describe("a window's clears vouch for its own taken slots only (Codex integration pass 1)", function()
  T.it("junk taken and confirmed, fish left: a mob's drop of the same fish confirms nothing", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(JUNK, 1), slot(FISH, 1) })
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.fire("LOOT_SLOT_CLEARED", 1) -- the player takes the junk
    receipt(ctl, JUNK)
    ctl.advance(1)
    closeWindow(ctl) -- and leaves the fish
    ctl.advance(1.5)
    openWindow(ctl, false, { slot(FISH, 1, MOB_GUID) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl, 2)
    receipt(ctl, FISH) -- the mob's fish reached the bags
    ctl.advance(5)
    T.eq(#got.confirmed, 1, "only the junk is confirmed")
    T.eq(got.confirmed[1].itemID, JUNK)
    T.eq(#got.unconfirmed, 1)
    T.eq(got.unconfirmed[1].itemID, FISH)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a taken stack whose second receipt comes after the next window opened is still confirmed in full", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, true, { slot(FISH, 2) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    closeWindow(ctl, 2)
    receipt(ctl, FISH) -- one of the two fish
    ctl.advance(1)
    openWindow(ctl, false, { slot(JUNK, 1, MOB_GUID) }) -- the next window, a mob
    ctl.fire("LOOT_READY", false)
    receipt(ctl, FISH) -- the stack's second receipt, late
    closeWindow(ctl)
    ctl.advance(5)
    T.eq(#got.confirmed, 2)
    T.eq(got.confirmed[1].qty + got.confirmed[2].qty, 2)
    T.eq(#got.unconfirmed, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

-- Codex integration pass 2: a non-fishing window kept no loot sources, so when its LOOT_CLOSED went
-- missing, a fishing window within SAME_WINDOW_SECONDS was taken for it and claimed its held receipt.
T.describe("a non-fishing window remembers its loot sources (Codex integration pass 2)", function()
  T.it("a mob's fish whose LOOT_CLOSED went missing does not confirm a fishing window's fish 1 s later", function()
    local _, ctl, _, got = setup()
    openWindow(ctl, false, { slot(FISH, 1, MOB_GUID) })
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    receipt(ctl, FISH) -- the mob's fish reached the bags; no fishing unit claims it, so it is held
    ctl.loot = nil -- the mob window's LOOT_CLOSED never arrives
    ctl.advance(1)
    openWindow(ctl, true, { slot(FISH, 1) }) -- a fishing window with the same fish, from the pool
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_OPENED", false, false)
    ctl.advance(1)
    closeWindow(ctl) -- the player leaves the fish
    ctl.advance(5)
    T.eq(#got.confirmed, 0, "the mob's receipt confirmed the untaken fish")
    T.eq(#got.unconfirmed, 1)
    T.eq(got.unconfirmed[1].reason, "leftInWindow")
    T.eq(#ctl.errors, 0)
  end)
end)
