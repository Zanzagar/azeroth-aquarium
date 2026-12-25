-- Simulated fishing sessions through the capture probe. All IDs here are SYNTHETIC test values
-- (99xxxx), not client data; real-client fixtures will come from fixtures/captures/.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FISH, JUNK, SPELL = 990001, 990002, 990100

local function setup(savedVars)
  local env, ctl = W.new()
  ctl.spells[SPELL] = "Fishing"
  ctl.zone = { real = "Test Lake Zone", sub = "Test Cove", map = 9901 }
  ctl.professions = { indices = { nil, nil, nil, 4, nil },
    info = { [4] = { "Fishing", 991000, 120, 150, 1, 0, 356, 5, 0, 0, "Fishing" } } }
  ctl.equip[16] = 990500
  ctl.lure = { true, 600000, 0, 263 }
  ctl.items[FISH] = { instant = { FISH, "Trade Goods", "Cooking", "", 991001, 7, 8 },
    info = { "Test Smallfish", "|Hitem:990001|h", 1, 5, 0, "Trade Goods", "Cooking", 20, "", 991001, 1, 7, 8, 0, 0, nil, true } }
  ctl.items[JUNK] = { instant = { JUNK, "Miscellaneous", "Junk", "", 991002, 15, 0 },
    info = { "Test Boot", "|Hitem:990002|h", 0, 1, 0, "Miscellaneous", "Junk", 1, "", 991002, 3, 15, 0, 0, 0, nil, false } }
  local ns = W.boot(env, savedVars)
  -- The synthetic SPELL plays the Fishing spell: the probe keeps spellcast events in its general ring
  -- only for ns.FISHING_SPELLS or inside a fishing context (Capture/Probe.lua).
  ns.FISHING_SPELLS[SPELL] = true
  return env, ctl, ns
end

local function fishingLoot(ctl, isFishing)
  ctl.loot = { isFishing = isFishing, slots = {
    { link = "|cffffffff|Hitem:990001::::::::|h[Test Smallfish]|h|r", name = "Test Smallfish", qty = 2,
      quality = 1, texture = 991001, sources = { "GameObject-0-1-2-3-990900-0000AB", 2 } },
    { link = "|cff9d9d9d|Hitem:990002::::::::|h[Test Boot]|h|r", name = "Test Boot", qty = 1,
      quality = 0, texture = 991002, sources = { "GameObject-0-1-2-3-990900-0000AB", 1 } },
  } }
end

T.describe("Probe boot", function()
  local env, ctl, ns = setup()
  T.it("creates the saved data and records client meta on login", function()
    local cap = env.AzerothAquariumDB.capture
    T.eq(env.AzerothAquariumDB.schema, ns.SavedData.ACCOUNT_SCHEMA)
    T.eq(cap.sessions, 1)
    T.eq(cap.meta.build.toc, 16001)
    T.eq(cap.meta.fishingSkill.rank, 120)
    T.eq(cap.meta.fishingSkill.max, 150)
    T.eq(cap.apiPresence["IsFishingLoot"], "function")
    T.eq(cap.apiPresence["C_PetJournal.GetNumPets"], "nil", "not stubbed in tests")
    T.truthy(cap.meta.registeredEvents.LOOT_READY)
    T.truthy(cap.meta.registeredEvents.UNIT_SPELLCAST_CHANNEL_START)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("Probe fishing session", function()
  T.it("records one catch per loot slot even when LOOT_READY fires twice", function()
    local env, ctl = setup()
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", SPELL)
    ctl.advance(8)
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_OPENED", true, false)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.fire("LOOT_SLOT_CLEARED", 2)
    ctl.fire("LOOT_CLOSED")
    local catches = env.AzerothAquariumDB.capture.catches
    T.eq(#catches, 2)
    local c = catches[1]
    T.eq(c.itemID, FISH); T.eq(c.qty, 2); T.eq(c.quality, 1)
    T.eq(c.zone, "Test Lake Zone"); T.eq(c.sub, "Test Cove"); T.eq(c.map, 9901)
    T.eq(c.srcKind, "GameObject"); T.eq(c.srcId, 990900)
    T.eq(c.channelSpell, SPELL); T.eq(c.channelName, "Fishing"); T.near(c.channelAge, 8, 1e-6)
    T.eq(c.skill.rank, 120); T.eq(c.pole, 990500); T.eq(c.lure.enchantID, 263)
    T.eq(c.item.classID, 7); T.eq(c.item.subClassID, 8)
    T.eq(c.itemInfo.name, "Test Smallfish"); T.eq(c.itemInfo.sellPrice, 1)
    T.eq(catches[2].itemID, JUNK); T.eq(catches[2].quality, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("ignores loot that is not fishing loot", function()
    local env, ctl = setup()
    fishingLoot(ctl, false)
    ctl.fire("LOOT_READY", false)
    ctl.fire("LOOT_CLOSED")
    T.eq(#env.AzerothAquariumDB.capture.catches, 0)
    local events = env.AzerothAquariumDB.capture.events
    T.eq(events[#events - 1].e, "LOOT_READY")
    T.eq(events[#events - 1].isFishing, false)
  end)

  T.it("treats a new loot window after 2s of silence as a new catch even without LOOT_CLOSED", function()
    local env, ctl = setup()
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", SPELL) -- the next cast: no catch comes without one
    ctl.advance(3)
    ctl.fire("LOOT_READY", true)
    T.eq(#env.AzerothAquariumDB.capture.catches, 4)
  end)

  T.it("fills item info later when the client had not cached it", function()
    local env, ctl = setup()
    ctl.items[FISH].cached = false
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    local c = env.AzerothAquariumDB.capture.catches[1]
    T.truthy(c.itemInfoPending)
    T.truthy(ctl.items[FISH].requested, "RequestLoadItemDataByID called")
    ctl.items[FISH].cached = true
    ctl.fire("GET_ITEM_INFO_RECEIVED", FISH, true)
    T.eq(c.itemInfoPending, nil)
    T.eq(c.itemInfo.name, "Test Smallfish")
  end)

  T.it("stores only the player's own loot lines", function()
    local env, ctl = setup()
    local function loot(guid) ctl.fire("CHAT_MSG_LOOT", "loot text", "", "", "", "", "", 0, 0, "", 0, 1, guid) end
    loot(ctl.playerGUID)
    loot("Player-1-0000000B")
    local ev = env.AzerothAquariumDB.capture.events
    T.eq(ev[#ev - 1].mine, true); T.eq(ev[#ev - 1].text, "loot text")
    T.eq(ev[#ev].mine, false); T.eq(ev[#ev].text, nil)
  end)
end)

-- A catch record is one slot of one window's loot, however many reads list it. The stub plays what the client did in
-- fixtures/captures/capture-20261210-190730-1.lua (mob loot; no fishing window is captured yet): a first read that lists
-- nothing (15 windows), a slot read again 10 s into an open window (36.101), and slots renumbered when a closed window
-- opens again (36.100, 36.101).
T.describe("Probe catch records, one per slot", function()
  local POOL, COIN = "GameObject-0-1-2-3-990900-0000AB", 990003
  local function slot(id, source, qty)
    return { link = ("|cnIQ1:|Hitem:%d::::::::|h[Test %d]|h|r"):format(id, id), name = "Test " .. id, qty = qty or 1,
      quality = 1, texture = 991001, sources = { source or POOL, qty or 1 } }
  end
  local function read(ctl, event, isFishing, ...)
    ctl.loot = { isFishing = isFishing, slots = { ... } }
    ctl.fire(event, true)
  end
  -- The stored catches as "item via, item via".
  local function stored(env)
    local out = {}
    for i, c in ipairs(env.AzerothAquariumDB.capture.catches) do out[i] = ("%s %s"):format(tostring(c.itemID), c.via) end
    return table.concat(out, ", ")
  end

  T.it("a first read that lists nothing leaves the window to the read that lists the fish", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true)
    ctl.advance(0.25)
    read(ctl, "LOOT_READY", true, slot(FISH), slot(JUNK))
    read(ctl, "LOOT_OPENED", true, slot(FISH), slot(JUNK))
    T.eq(stored(env), "990001 LOOT_READY, 990002 LOOT_READY")
    T.eq(env.AzerothAquariumDB.capture.catches[1].inferred, nil, "IsFishingLoot() said so")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a read after LOOT_CLOSED records every slot when none was before", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.11)
    read(ctl, "LOOT_READY", true, slot(FISH), slot(FISH), { slotType = 1, sources = { POOL, 1 } })
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY, nil LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a later read adds the slots the first one did not list, and none twice", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.advance(0.25)
    read(ctl, "LOOT_READY", true, slot(FISH), slot(JUNK), slot(FISH))
    read(ctl, "LOOT_OPENED", true, slot(FISH), slot(JUNK), slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990002 LOOT_READY, 990001 LOOT_READY", "two slots can hold one kind of fish")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a repeat after LOOT_CLOSED records nothing again", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.advance(0.14)
    ctl.fire("LOOT_CLOSED")
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.11)
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.fire("LOOT_CLOSED")
    T.eq(stored(env), "990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a repeat after LOOT_CLOSED that renumbers the slots left records none of them again", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(JUNK), slot(FISH, POOL, 2))
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(1)
    read(ctl, "LOOT_READY", true, slot(FISH, POOL, 2))
    T.eq(stored(env), "990002 LOOT_READY, 990001 LOOT_READY")
    read(ctl, "LOOT_OPENED", true, slot(COIN), slot(FISH, POOL, 2), slot(JUNK))
    T.eq(stored(env), "990002 LOOT_READY, 990001 LOOT_READY, 990003 LOOT_OPENED", "only an item no slot was recorded with")
    read(ctl, "LOOT_OPENED", true, slot(FISH, POOL, 2), slot(JUNK), slot(FISH))
    T.eq(stored(env), "990002 LOOT_READY, 990001 LOOT_READY, 990003 LOOT_OPENED, 990001 LOOT_OPENED", "or one more of it")
    T.eq(#ctl.errors, 0)
  end)

  T.it("what a renumbered window still lists is counted, slot for slot", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH), slot(FISH))
    ctl.fire("LOOT_CLOSED")
    read(ctl, "LOOT_READY", true, slot(FISH), slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY")
    env, ctl = setup()
    read(ctl, "LOOT_READY", true, { slotType = 0 }, slot(FISH)) -- the first slot is empty: taken, say
    ctl.fire("LOOT_CLOSED")
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "nil LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a window that lists fewer slots than before has renumbered them, closed or not", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, { slotType = 0 }, slot(FISH))
    read(ctl, "LOOT_OPENED", true, slot(FISH))
    T.eq(stored(env), "nil LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a slot of a renumbered window whose quantity changed, or that is empty by then, is not recorded again", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(JUNK), slot(FISH))
    ctl.fire("LOOT_CLOSED")
    read(ctl, "LOOT_READY", true, { slotType = 0 }, slot(FISH, POOL, 2)) -- the client changed one so: record 35.96
    T.eq(stored(env), "990002 LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("of two slots of one fish in a renumbered window, the new one is the one with a quantity not recorded", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH, POOL, 2))
    ctl.fire("LOOT_CLOSED")
    read(ctl, "LOOT_READY", true, slot(FISH), slot(FISH, POOL, 2))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY")
    T.eq(env.AzerothAquariumDB.capture.catches[2].qty, 1)
    T.eq(#ctl.errors, 0)
  end)

  T.it("another currency in a renumbered window is recorded; the same one is not, nor one whose ID is then hidden", function()
    local env, ctl = setup()
    env.issecretvalue = function(v) return v == "hidden" end
    local function currency(id) return { slotType = 3, currencyID = id, name = "Test Token", qty = 1, sources = { POOL, 1 } } end
    read(ctl, "LOOT_READY", true, currency(990790))
    ctl.fire("LOOT_CLOSED")
    read(ctl, "LOOT_READY", true, currency(990791), currency(990790))
    local catches = env.AzerothAquariumDB.capture.catches
    T.eq(#catches, 2)
    T.eq(catches[2].currencyID, 990791)
    read(ctl, "LOOT_READY", true, currency("hidden"), currency("hidden"))
    T.eq(#catches, 2)
    T.eq(#ctl.errors, 0)
  end)

  -- A window read for 5 s and closed: what comes at once after that is no new catch.
  T.it("a repeat just after a late LOOT_CLOSED records nothing again, however often the window opens", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.advance(5)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.11)
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.advance(5)
    read(ctl, "LOOT_OPENED", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY")
    ctl.fire("LOOT_CLOSED")
    ctl.advance(2.1)
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY", "the next catch")
    T.eq(#ctl.errors, 0)
    env, ctl = setup()
    local unsourced = slot(FISH)
    unsourced.sources = nil
    read(ctl, "LOOT_READY", true, unsourced)
    ctl.advance(5)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.11)
    read(ctl, "LOOT_READY", true, unsourced)
    T.eq(stored(env), "990001 LOOT_READY", "a source the client did not name")
  end)

  T.it("slots found renumbered in an open window are not recorded again", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    read(ctl, "LOOT_READY", true, slot(COIN), slot(FISH))
    read(ctl, "LOOT_OPENED", true, slot(COIN), slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990003 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a slot whose item the client did not give yet is recorded once it does", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, { slotType = 1, sources = { POOL, 1 } }, slot(FISH))
    read(ctl, "LOOT_READY", true, { slotType = 1, sources = { POOL, 1 } }, slot(FISH))
    read(ctl, "LOOT_READY", true, slot(FISH), slot(FISH))
    read(ctl, "LOOT_OPENED", true, slot(FISH), slot(FISH))
    T.eq(stored(env), "nil LOOT_READY, 990001 LOOT_READY, 990001 LOOT_READY", "the first record says what that read saw")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a repeat long after the first read of a window still open records nothing again", function()
    for _, first in ipairs({ { slot(FISH) }, {} }) do
      local env, ctl = setup()
      read(ctl, "LOOT_READY", true, unpack(first))
      ctl.advance(10.26)
      read(ctl, "LOOT_OPENED", true, slot(FISH))
      ctl.advance(3)
      read(ctl, "LOOT_OPENED", true, slot(FISH))
      T.eq(stored(env), first[1] and "990001 LOOT_READY" or "990001 LOOT_OPENED")
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("every record of an item the client had not cached yet is filled in when it is", function()
    local env, ctl = setup()
    ctl.items[FISH].cached = false
    read(ctl, "LOOT_READY", true, slot(FISH))
    read(ctl, "LOOT_OPENED", true, slot(FISH), slot(FISH))
    ctl.items[FISH].cached = true
    ctl.fire("GET_ITEM_INFO_RECEIVED", FISH, true)
    local catches = env.AzerothAquariumDB.capture.catches
    T.eq(#catches, 2)
    for i, c in ipairs(catches) do
      T.eq(c.itemInfoPending, nil, "record " .. i)
      T.eq(c.itemInfo and c.itemInfo.name, "Test Smallfish", "record " .. i)
    end
    T.eq(#ctl.errors, 0)
  end)

  T.it("another spell cast at an open window is no new catch; one that may be Fishing is", function()
    local BOLT, UNNAMED, CALLED_FISHING, LISTED = 990300, 990301, 990302, 990303
    for spell, times in pairs({ [BOLT] = 1, [UNNAMED] = 2, [CALLED_FISHING] = 2, [LISTED] = 2 }) do
      for _, event in ipairs({ "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_CHANNEL_START" }) do
        local env, ctl, ns = setup()
        ns.FISHING_SPELLS[LISTED], ctl.spells[LISTED] = true, "Test Angling"
        ctl.spells[7620], ctl.spells[BOLT], ctl.spells[CALLED_FISHING] = "Fishing", "Test Bolt", "Fishing"
        ctl.fire("SKILL_LINES_CHANGED") -- the client gives the name of spell 7620 from here on
        read(ctl, "LOOT_READY", true, slot(FISH))
        if event == "UNIT_SPELLCAST_SENT" then ctl.fire(event, "player", "", "Cast-1", spell)
        else ctl.fire(event, "player", "Cast-1", spell) end
        ctl.advance(10)
        read(ctl, "LOOT_OPENED", true, slot(FISH))
        T.eq(#env.AzerothAquariumDB.capture.catches, times, event .. " " .. spell)
        T.eq(#ctl.errors, 0)
      end
    end
    -- The client hides a channel's spell ID (docs/research/forever-api.md); the cast's SENT said what it is.
    local env, ctl = setup()
    env.issecretvalue = function(v) return v == -1 end
    ctl.spells[7620], ctl.spells[BOLT] = "Fishing", "Test Bolt"
    ctl.fire("SKILL_LINES_CHANGED")
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", BOLT)
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", -1)
    ctl.advance(10)
    read(ctl, "LOOT_OPENED", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY")
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-2", SPELL) -- a Fishing channel it can read needs no SENT
    ctl.advance(10)
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  -- One pool, so both catches have the same source; LOOT_CLOSED went missing once in the 343 windows of
  -- capture-20261207-161832-1.lua.
  T.it("the same pool's next catch is recorded, whether its cast or the last window's LOOT_CLOSED was seen", function()
    for _, sign in ipairs({ { "UNIT_SPELLCAST_SENT", "player", "", "Cast-1", SPELL },
      { "UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", SPELL }, { "LOOT_CLOSED" } }) do
      local env, ctl = setup()
      read(ctl, "LOOT_READY", true, slot(FISH))
      ctl.advance(0.5)
      ctl.fire(unpack(sign))
      ctl.advance(3)
      read(ctl, "LOOT_READY", true, slot(FISH))
      T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY", sign[1])
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("a pool's next catch 3 s after a cast made in the last window is recorded, whatever that window's first read said", function()
    local unsourced = slot(FISH)
    unsourced.sources = nil
    for _, first in ipairs({ { true }, { false }, { false, unsourced } }) do
      local env, ctl = setup()
      read(ctl, "LOOT_READY", unpack(first))
      ctl.advance(0.1)
      ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", SPELL)
      ctl.advance(0.15)
      read(ctl, "LOOT_READY", true, slot(FISH))
      ctl.advance(1)
      ctl.fire("LOOT_CLOSED")
      ctl.advance(1.85)
      read(ctl, "LOOT_READY", true, slot(FISH))
      T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY", tostring(first[1]) .. " " .. #first - 1)
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("a recast just before a bite leaves the pool's next catch its own, also when no LOOT_CLOSED came", function()
    local env, ctl = setup()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", SPELL)
    ctl.advance(9)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", SPELL)
    ctl.advance(0.05)
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.advance(0.25)
    read(ctl, "LOOT_OPENED", true, slot(FISH))
    ctl.advance(9)
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a bite 1.5 s after its cast is that cast's: a repeat of it records nothing again", function()
    for _, bolt in ipairs({ false, true }) do -- another spell just before the bite is no next catch either
      local env, ctl = setup()
      ctl.spells[7620], ctl.spells[990300] = "Fishing", "Test Bolt"
      ctl.fire("SKILL_LINES_CHANGED")
      ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", SPELL)
      ctl.advance(1.5)
      if bolt then ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", 990300) end
      read(ctl, "LOOT_READY", true, slot(FISH))
      ctl.advance(3)
      read(ctl, "LOOT_OPENED", true, slot(FISH))
      T.eq(stored(env), "990001 LOOT_READY", tostring(bolt))
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("a second cast, just before the bite, does not make the pool's next catch the last one", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH)) -- its LOOT_CLOSED never comes
    ctl.advance(5)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", SPELL)
    ctl.advance(9)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3", SPELL)
    ctl.advance(0.1)
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("another window's LOOT_CLOSED does not keep the last catch open for the same pool's next one", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.fire("LOOT_CLOSED")
    ctl.advance(8)
    read(ctl, "LOOT_READY", false, slot(JUNK, "Creature-0-1-2-3-990800-00000BEEF1"))
    ctl.fire("LOOT_CLOSED")
    ctl.advance(1)
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a repeat just after the next cast is still the last catch, and leaves the cast its own", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.advance(10)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.05)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", SPELL)
    ctl.advance(0.1)
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY")
    ctl.advance(9)
    read(ctl, "LOOT_READY", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("two windows from different objects within 2 s are two catches, closed or not", function()
    for _, closed in ipairs({ true, false }) do
      local env, ctl = setup()
      read(ctl, "LOOT_READY", true, slot(FISH, "GameObject-0-1-2-3-990950-00000B0B01"))
      if closed then ctl.fire("LOOT_CLOSED") end
      ctl.advance(1.5)
      read(ctl, "LOOT_READY", true, slot(FISH, "GameObject-0-1-2-3-990950-00000B0B02"))
      read(ctl, "LOOT_OPENED", true, slot(FISH, "GameObject-0-1-2-3-990950-00000B0B02"))
      T.eq(stored(env), "990001 LOOT_READY, 990001 LOOT_READY", closed and "closed" or "never closed")
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("other loot read within 2 s of an open catch window is no catch, and ends nothing", function()
    local env, ctl = setup()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", SPELL)
    ctl.advance(9)
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.advance(1)
    read(ctl, "LOOT_READY", false, slot(JUNK, "GameObject-0-1-2-3-990960-0000C4E5A1")) -- a chest: IsFishingLoot() says no
    read(ctl, "LOOT_READY", false, slot(JUNK, "Creature-0-1-2-3-990800-00000BEEF1"))
    read(ctl, "LOOT_OPENED", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a chest's loot, read twice with no Fishing cast before it, is no catch", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", false, slot(FISH))
    read(ctl, "LOOT_OPENED", false, slot(FISH))
    T.eq(stored(env), "")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a mob looted after the next cast has one window record, however often it is read", function()
    local env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.fire("LOOT_CLOSED")
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", SPELL)
    ctl.advance(3)
    read(ctl, "LOOT_READY", false, slot(JUNK, "Creature-0-1-2-3-990800-00000BEEF1"))
    read(ctl, "LOOT_OPENED", false, slot(JUNK, "Creature-0-1-2-3-990800-00000BEEF1"))
    T.eq(#env.AzerothAquariumDB.capture.windows, 2)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3", SPELL)
    for _ = 1, 2 do
      ctl.advance(1.5)
      read(ctl, "LOOT_OPENED", false, slot(JUNK, "Creature-0-1-2-3-990800-00000BEEF1"))
    end
    T.eq(#env.AzerothAquariumDB.capture.windows, 3, "a cast starts another, as it always did, and only one")
    T.eq(#ctl.errors, 0)
  end)

  -- No cast the addon knows as Fishing here, so nothing else can vouch for the loot.
  T.it("a window IsFishingLoot() called fishing while it was empty stays one when the answer is then no, or hidden", function()
    local HIDDEN = "hidden"
    for _, answer in ipairs({ false, HIDDEN }) do
      local env, ctl = setup()
      env.issecretvalue = function(v) return v == HIDDEN end
      read(ctl, "LOOT_READY", true)
      ctl.advance(0.25)
      env.IsFishingLoot = function() return answer end
      read(ctl, "LOOT_READY", nil, slot(FISH), slot(JUNK))
      T.eq(stored(env), "990001 LOOT_READY, 990002 LOOT_READY", tostring(answer))
      T.eq(env.AzerothAquariumDB.capture.catches[1].inferred, true, "this read did not say so itself")
      ctl.advance(31)
      read(ctl, "LOOT_OPENED", nil, slot(FISH), slot(JUNK), slot(COIN))
      T.eq(stored(env), "990001 LOOT_READY, 990002 LOOT_READY, 990003 LOOT_OPENED", "nor this one, of the same loot")
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("a next Fishing cast right after the empty read does not cost the fish, though IsFishingLoot() then says no", function()
    for _, spell in ipairs({ SPELL, 990302 }) do -- 990302: an ID the addon does not list, by Fishing's name
      local env, ctl = setup()
      env.issecretvalue = function(v) return v == -1 end
      ctl.spells[7620], ctl.spells[990302] = "Fishing", "Fishing"
      ctl.fire("SKILL_LINES_CHANGED")
      ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", spell)
      ctl.advance(9)
      read(ctl, "LOOT_READY", true)
      ctl.advance(0.12)
      ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-2", spell)
      ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-2", -1)
      ctl.advance(0.13)
      read(ctl, "LOOT_READY", false, slot(FISH))
      read(ctl, "LOOT_OPENED", false, slot(FISH))
      T.eq(stored(env), "990001 LOOT_READY", tostring(spell))
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("that answer covers no creature's loot, and nothing from another window", function()
    local BOBBER = "GameObject-0-1-2-3-990950-00000B0B01"
    local function after(between, source, seconds)
      local env, ctl = setup()
      ctl.spells[7620], ctl.spells[990300] = "Fishing", "Test Opening" -- surely another spell
      ctl.fire("SKILL_LINES_CHANGED")
      read(ctl, "LOOT_READY", true)
      if between then ctl.fire(unpack(between)) end
      ctl.advance(seconds or 0.5)
      read(ctl, "LOOT_READY", false, slot(FISH, source))
      T.eq(#ctl.errors, 0)
      return stored(env)
    end
    T.eq(after(nil, BOBBER), "990001 LOOT_READY")
    T.eq(after(nil, BOBBER, 2), "990001 LOOT_READY")
    T.eq(after(nil, BOBBER, 2.1), "", "a chest opened later, when that window's LOOT_CLOSED went missing")
    T.eq(after(nil, "Creature-0-1-2-3-990800-00000BEEF1"), "")
    T.eq(after({ "LOOT_CLOSED" }, BOBBER), "")
    T.eq(after({ "UNIT_SPELLCAST_SENT", "player", "", "Cast-1", 990300 }, BOBBER), "")
    T.eq(after({ "UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", 990300 }, BOBBER), "")
    local env, ctl = setup()
    env.issecretvalue = function(v) return v == "hidden" end
    read(ctl, "LOOT_READY", true)
    local merged = slot(JUNK)
    merged.sources = { "hidden", 1, "Creature-0-1-2-3-990800-00000BEEF1", 1 }
    read(ctl, "LOOT_READY", false, slot(FISH, BOBBER), merged)
    T.eq(stored(env), "", "a creature behind a hidden source")
    merged.sources = { "hidden", 1 }
    read(ctl, "LOOT_READY", false, merged)
    T.eq(stored(env), "", "nothing but a hidden source")
    env, ctl = setup()
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.fire("LOOT_CLOSED")
    ctl.advance(0.25)
    read(ctl, "LOOT_READY", false, slot(FISH), slot(JUNK))
    T.eq(stored(env), "990001 LOOT_READY, 990002 LOOT_READY", "the same object's loot is the same catch, as in Adapters/Catch")
    T.eq(#ctl.errors, 0)
  end)

  T.it("a window open across capture off or clear is recorded once capture can", function()
    local env, ctl = setup()
    ctl.slash("capture off")
    read(ctl, "LOOT_READY", true, slot(FISH))
    ctl.slash("capture on")
    read(ctl, "LOOT_READY", true, slot(FISH))
    read(ctl, "LOOT_OPENED", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_READY")
    ctl.slash("capture clear")
    T.eq(stored(env), "")
    read(ctl, "LOOT_OPENED", true, slot(FISH))
    T.eq(stored(env), "990001 LOOT_OPENED")
    T.eq(#ctl.errors, 0)
  end)

  -- The whole way: the client's events in; the tank, the saved export line and the tank after a /reload out. The live tank
  -- hears of the fish from Adapters/Catch; the next login has only the catch records.
  T.it("a fish the first read did not list swims at once, is exported, and is there after a /reload", function()
    local function tank(ns)
      local ids = {}
      for i, s in ipairs(ns.tank.swimmers) do ids[i] = s.itemID end
      return table.concat(ids, " ")
    end
    -- The export line of a tank with one such fish.
    local function exported(env, ctl, ns)
      return ns.Codec.exportLine({ v = 1, seq = env.AzerothAquariumDB.export.seq, savedAt = ctl.serverTime, clockOffset = 0,
        addon = ns.VERSION, tank = { capacity = 12 }, residents = { { item = FISH, q = 1, style = "midwater" } } })
    end
    for _, autoLoot in ipairs({ true, false }) do
      local env, ctl, ns = setup()
      ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-1", SPELL)
      ctl.advance(9)
      ctl.loot = { isFishing = true, slots = {} }
      ctl.fire("LOOT_READY", autoLoot)
      ctl.advance(0.25)
      ctl.loot.slots[1] = slot(FISH)
      if autoLoot then ctl.fire("LOOT_READY", true) else ctl.fire("LOOT_OPENED", false, false) ctl.advance(5) end
      ctl.fire("LOOT_SLOT_CLEARED", 1)
      ctl.loot = nil
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.05)
      T.eq(tank(ns), "", "not before it is in the bags")
      ctl.fire("CHAT_MSG_LOOT", "You receive loot: " .. slot(FISH).link .. ".", "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
      T.eq(tank(ns), "990001", "at once")
      ctl.fire("PLAYER_LOGOUT")
      T.eq(env.AzerothAquariumExport, exported(env, ctl, ns))
      T.eq(#ctl.errors, 0)

      local env2, ctl2, ns2 = setup({ AzerothAquariumDB = ns.Util.deepCopy(env.AzerothAquariumDB),
        AzerothAquariumExport = env.AzerothAquariumExport })
      T.eq(tank(ns2), "990001", "after the /reload")
      ctl2.fire("PLAYER_LOGOUT")
      T.eq(env2.AzerothAquariumDB.export.seq, 2)
      T.eq(env2.AzerothAquariumExport, exported(env2, ctl2, ns2))
      T.eq(#ctl2.errors, 0)
      T.deepEq(env2.AzerothAquariumDB.capture.errors or {}, {})
    end
  end)
end)

T.describe("Probe spell events", function()
  T.it("records the plain spellID from UNIT_SPELLCAST_SENT and links it to the catch", function()
    local env, ctl = setup()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "a target", "Cast-2", SPELL)
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    local c = env.AzerothAquariumDB.capture.catches[1]
    T.eq(c.sentSpell, SPELL)
    T.eq(c.sentName, "Fishing")
    local found
    for _, e in ipairs(env.AzerothAquariumDB.capture.events) do
      if e.e == "UNIT_SPELLCAST_SENT" then found = e end
      T.eq(e.target, nil, "never stores the cast target")
    end
    T.eq(found.spellID, SPELL)
  end)

  T.it("never passes a secret spellID into an API", function()
    local env, ctl = setup()
    local SECRET = -424242
    env.issecretvalue = function(v) return v == SECRET end
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-3", SPELL) -- the cast whose channel this is
    ctl.spellNameCalls = {}
    ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-3", SECRET)
    for _, id in ipairs(ctl.spellNameCalls) do T.truthy(id ~= SECRET, "GetSpellName got a secret") end
    local ev = env.AzerothAquariumDB.capture.events
    T.eq(ev[#ev].spellID, "<secret>")
  end)

  T.it("parses the itemID and count from the player's own loot line", function()
    local env, ctl = setup()
    ctl.fire("CHAT_MSG_LOOT", "You receive loot: |cffffffff|Hitem:990001::::::::|h[Test Smallfish]|h|rx2.",
      "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    local ev = env.AzerothAquariumDB.capture.events
    T.eq(ev[#ev].itemID, FISH)
    T.eq(ev[#ev].count, 2)
  end)
end)

T.describe("Probe controls and safety", function()
  T.it("capture off stops recording and clear empties it", function()
    local env, ctl = setup()
    ctl.slash("capture off")
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    T.eq(#env.AzerothAquariumDB.capture.catches, 0)
    ctl.slash("capture on")
    ctl.fire("LOOT_CLOSED")
    ctl.fire("LOOT_READY", true)
    T.eq(#env.AzerothAquariumDB.capture.catches, 2)
    ctl.slash("capture clear")
    T.eq(#env.AzerothAquariumDB.capture.catches, 0)
    T.truthy(ctl.printed[#ctl.printed]:find("capture ON"))
  end)

  T.it("runs read-only on saved data from a newer version", function()
    local raw = { schema = 999, capture = { enabled = true, catches = {}, events = {} } }
    local _, ctl, ns = setup({ AzerothAquariumDB = raw })
    T.truthy(ns.readOnly)
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    T.eq(#raw.capture.catches, 0, "future data untouched")
    T.eq(raw.capture.sessions, nil)
    T.truthy(ctl.printed[#ctl.printed]:find("read%-only"))
  end)

  T.it("model test records which display IDs resolved to a model file", function()
    local env, ctl = setup()
    ctl.displayToFile[990700] = 991700
    ctl.slash("models 990700 990701")
    ctl.advance(2)
    local res = env.AzerothAquariumDB.capture.meta.modelTests
    T.eq(res["990700"], 991700)
    T.eq(res["990701"], false, "not loaded is recorded as false")
    T.truthy(ctl.printed[#ctl.printed]:find("1 of 2"))
  end)
end)
