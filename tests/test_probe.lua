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

  local function from(ctl, guid)
    for _, slot in ipairs(ctl.loot.slots) do slot.sources[1] = guid end
  end

  -- Real windows start this way: the first read listed nothing in 15 of the 400 in
  -- fixtures/captures/capture-20261210-190730-1.lua, none of them with the fishing flag. In records 36.37 and 36.55 an
  -- empty LOOT_OPENED and the full LOOT_READY after it carry the same time. No fishing window has been captured yet.
  T.it("keeps the fish when the first read lists nothing and a repeat lists it, once", function()
    for _, order in ipairs({ { "LOOT_READY", 0.3, "LOOT_READY" }, { "LOOT_READY", 0.3, "LOOT_OPENED" },
      { "LOOT_OPENED", 0, "LOOT_READY" } }) do
      local first, wait, second = order[1], order[2], order[3]
      local env, ctl = setup()
      local catches = env.AzerothAquariumDB.capture.catches
      ctl.fire("UNIT_SPELLCAST_CHANNEL_START", "player", "Cast-1", SPELL)
      ctl.advance(8)
      ctl.loot = { isFishing = true, slots = {} }
      ctl.fire(first, true, false)
      T.eq(#catches, 0, "nothing was listed yet")
      if wait > 0 then ctl.advance(wait) end
      fishingLoot(ctl, true)
      ctl.fire(second, true, false)
      T.eq(#catches, 2, first .. " then " .. second)
      ctl.fire("LOOT_READY", true)
      ctl.fire("LOOT_OPENED", true, false)
      T.eq(#catches, 2, "a further repeat adds nothing")
      ctl.advance(0.1)
      ctl.fire("LOOT_CLOSED")
      ctl.advance(0.1)
      ctl.fire("LOOT_READY", true)
      T.eq(#catches, 2, "nor does auto-loot's second read after the close")
      ctl.fire("LOOT_CLOSED")
      T.eq(#ctl.errors, 0)
    end
  end)

  T.it("stores the next cast's fish even within 2 s of the last one and without a close between them", function()
    local env, ctl = setup()
    local catches = env.AzerothAquariumDB.capture.catches
    ctl.fire("UNIT_SPELLCAST_SENT", "player", nil, "Cast-1", SPELL)
    ctl.advance(8)
    ctl.loot = { isFishing = true, slots = {} }
    ctl.fire("LOOT_READY", true)
    ctl.advance(0.25)
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", nil, "Cast-2", SPELL)
    ctl.advance(1.9)
    fishingLoot(ctl, true)
    from(ctl, "GameObject-0-1-2-3-990900-0000CD")
    ctl.fire("LOOT_READY", true)
    T.eq(#catches, 4)
    ctl.fire("LOOT_READY", true)
    T.eq(#catches, 4, "once")
  end)

  -- Records 11.57 and 11.58 of fixtures/captures/capture-20261207-161832-1.lua: a spell between the READY and the OPENED
  -- of the same loot, 369 ms apart. The evidence splits them into two windows. The loot is still one.
  T.it("stores loot once when a spell comes between its LOOT_READY and its LOOT_OPENED", function()
    local env, ctl = setup()
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    ctl.fire("UNIT_SPELLCAST_SENT", "player", nil, "Cast-9", 990555)
    ctl.advance(0.369)
    ctl.fire("LOOT_OPENED", true, false)
    T.eq(#env.AzerothAquariumDB.capture.catches, 2)
  end)

  T.it("does not take another object's loot for a second catch of the same cast", function()
    local env, ctl = setup()
    ctl.fire("UNIT_SPELLCAST_SENT", "player", nil, "Cast-1", SPELL)
    ctl.advance(8)
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    ctl.advance(1.1)
    fishingLoot(ctl, false)
    from(ctl, "GameObject-0-1-2-3-990901-0000EF")
    ctl.fire("LOOT_READY", true)
    T.eq(#env.AzerothAquariumDB.capture.catches, 2)
  end)

  T.it("says CATCH once a slot while the capture is off, and stores the loot when it is on again", function()
    local env, ctl, ns = setup()
    local capture, heard = env.AzerothAquariumDB.capture, 0
    ns.bus:On("CATCH", function() heard = heard + 1 end)
    capture.enabled = false
    fishingLoot(ctl, true)
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_OPENED", true, false)
    T.eq(heard, 2)
    ctl.fire("LOOT_CLOSED")
    ctl.advance(1)
    fishingLoot(ctl, true)
    from(ctl, "GameObject-0-1-2-3-990900-0000CD")
    ctl.fire("LOOT_READY", true)
    T.eq(heard, 4, "the next window, a second later")
    T.eq(#capture.catches, 0)
    capture.enabled = true
    ctl.advance(0.5)
    ctl.fire("LOOT_READY", true)
    T.eq(#capture.catches, 2)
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
