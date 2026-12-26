-- Main.lua's wiring of the integrated modules, driven through the stub client (stub-verified only):
--   (a) the tank takes residents from Catch's CATCH_CONFIRMED, classified by Sim/Classify with the
--       real Data/Catalog; only fish swim, every other catch is kept as an in-memory find, and login
--       shows the saved residents, never the capture records
--       (docs/design/owner-forks.md#decided-catch-types-2026-12-01);
--   (b) /aquarium render picks the tank's look (#decided-fish-look-2026-12-01);
--   (c) Comm registers its prefix and receives, but sends nothing by itself (#decided-social-2026-12-01).
-- Catalog IDs below are real rows of the generated Data/Catalog.lua; 99xxxx IDs are synthetic.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function boot(catches, charDB)
  local env, ctl = W.new()
  local ns = W.boot(env, { AzerothAquariumCharDB = charDB, AzerothAquariumDB = { schema = 1, capture = { enabled = true,
    catches = catches or {}, events = {}, meta = {}, apiPresence = {} } } })
  return ns, ctl, env
end

-- A CATCH_CONFIRMED event as Adapters/Catch.lua emits it, for a catalog item.
local function confirmed(ns, id, extra)
  local e = ns.Catalog.byID[id]
  local out = { itemID = id, name = e.name, qty = 1, quality = e.quality, kind = e.kind, classID = e.classID,
    subclassID = e.subclassID, icon = e.icon, ts = 1795000000, confirmed = true }
  for k, v in pairs(extra or {}) do out[k] = v end
  return out
end

-- A capture record as Capture/Probe.lua stores one: item.classID and item.subClassID (capital C).
local function record(id, quality, classID, subClassID)
  return { itemID = id, name = "Item " .. id, qty = 1, quality = quality,
    item = { icon = 990000 + id % 1000, classID = classID, subClassID = subClassID } }
end

local SMALLFISH, SKULL, COIN, CLAM, TROPHY, SUNFISH = 6291, 6301, 286263, 5523, 6292, 1467

T.describe("Wiring (a): confirmed catches and the tank", function()
  T.it("a confirmed fish becomes a resident, and swims", function()
    local ns = boot()
    ns.bus:Emit("CATCH_CONFIRMED", confirmed(ns, SMALLFISH))
    T.eq(ns.tank:Count(), 1)
    local s = ns.tank.swimmers[1]
    T.eq(s.itemID, SMALLFISH)
    T.eq(s.icon, 133894, "the catalogue's icon")
    T.eq(s.id, 1)
    T.eq(ns.db.aquarium.residents[1].item, SMALLFISH, "the resident it is a picture of")
    T.eq(#ns.tank.finds, 0)
  end)

  T.it("junk, coins, treasure, trophies and quest fish never swim; each is kept as a find with its kind", function()
    local ns, ctl, env = boot()
    for _, id in ipairs({ SKULL, COIN, CLAM, TROPHY, SUNFISH }) do ns.bus:Emit("CATCH_CONFIRMED", confirmed(ns, id)) end
    T.eq(ns.tank:Count(), 0)
    local kinds = {}
    for i, f in ipairs(ns.tank.finds) do kinds[i] = f.kind end
    T.deepEq(kinds, { "junk", "coin", "treasure", "trophy", "quest" })
    T.deepEq(ns.tank.finds[4].details.destinations, { "trophyWall" }, "the classifier sends trophies to the wall")
    -- The tank window draws swimmers only.
    local win = ns.TankWindow
    win.layer:SetSize(400, 300)
    win.frame:Show()
    win.frame:GetScript("OnUpdate")(win.frame, 1 / 30)
    T.eq(ns.TankBar.well.Count:GetText(), "0/4")
    T.eq(next(win.sprites), nil, "no sprite for a find")
    T.eq(env.AzerothAquariumDB.finds, nil, "finds are not saved")
    T.eq(#ctl.errors, 0)
  end)

  T.it("the kind comes from Classify with the catalog, not from the event (the clam is 7/11, a fallback fish)", function()
    local ns = boot()
    ns.bus:Emit("CATCH_CONFIRMED", confirmed(ns, CLAM, { kind = "fish" }))
    T.eq(ns.tank:Count(), 0)
    T.eq(ns.tank.finds[1].kind, "treasure")
  end)

  T.it("a confirmed stack of two fish is two swimmers", function()
    local ns = boot()
    ns.bus:Emit("CATCH_CONFIRMED", confirmed(ns, SMALLFISH, { qty = 2 }))
    T.eq(ns.tank:Count(), 2)
  end)

  T.it("an unconfirmed catch and the Probe's CATCH add nothing", function()
    local ns, ctl = boot()
    ns.bus:Emit("CATCH_UNCONFIRMED", confirmed(ns, SMALLFISH, { confirmed = false, reason = "bagsFull" }))
    ns.bus:Emit("CATCH", record(990001, 1, 7, 8))
    T.eq(ns.tank:Count(), 0)
    T.eq(#ns.tank.finds, 0)
    T.eq(#ctl.errors, 0)
  end)

  T.it("a fishing window's junk reaches the finds through the real pipeline, and its fish the tank", function()
    local ns, ctl = boot()
    local function lootLine(id) return ("You receive loot: |cnIQ1:|Hitem:%d::::::::|h[x]|h|r."):format(id) end
    ctl.loot = { isFishing = true, slots = {
      { link = "|cnIQ0:|Hitem:" .. SKULL .. "::|h[Skull]|h|r", name = "Skull", qty = 1, quality = 0, texture = 1 },
      { link = "|cnIQ1:|Hitem:" .. SMALLFISH .. "::|h[Smallfish]|h|r", name = "Smallfish", qty = 1, quality = 1, texture = 2 },
    } }
    ctl.fire("LOOT_READY", true)
    ctl.fire("LOOT_SLOT_CLEARED", 1)
    ctl.fire("LOOT_SLOT_CLEARED", 2)
    ctl.loot = nil
    ctl.fire("LOOT_CLOSED")
    T.eq(ns.tank:Count(), 0, "nothing swims before the receipts")
    for _, id in ipairs({ SKULL, SMALLFISH }) do
      ctl.fire("CHAT_MSG_LOOT", lootLine(id), "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID)
    end
    T.eq(ns.tank:Count(), 1)
    T.eq(ns.tank.swimmers[1].itemID, SMALLFISH)
    T.eq(#ns.tank.finds, 1)
    T.eq(ns.tank.finds[1].itemID, SKULL)
    T.eq(ns.tank.finds[1].kind, "junk")
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("Wiring (a): the tank at login", function()
  -- docs/design/milestone-readiness.md:26: "the first four eligible fish in recorded order".
  T.it("shows the residents that the old catches started: the four oldest fish, and no junk", function()
    local catches = { record(SKULL, 0, 15, 0), record(COIN, 0, 15, 0), record(TROPHY, 1, 15, 0), record(CLAM, 1, 7, 11) }
    catches[#catches + 1] = { itemID = 990300, name = "Early Fish", quality = 1, -- class known only from itemInfo
      itemInfo = { classID = 7, subclassID = 8, quality = 1 } }
    for i = 1, 14 do
      catches[#catches + 1] = record(990100 + i, 1, 7, 8)          -- an uncatalogued raw fish (7/8)
      catches[#catches + 1] = record(990200 + i, 0, 7, 8)          -- Poor quality: junk by the fallback
    end
    local ns, ctl = boot(catches)
    local ids = {}
    for i, s in ipairs(ns.tank.swimmers) do ids[i] = s.itemID end
    T.deepEq(ids, { 990300, 990101, 990102, 990103 }, "oldest first")
    T.eq(#ns.tank.finds, 0, "finds come from live confirmed catches only")
    T.eq(#ns.db.capture.catches, #catches, "the capture records are untouched")
    T.eq(#ctl.errors, 0)
  end)

  -- The capture goes on recording what is fished. What swims comes from the saved aquarium alone.
  T.it("never fills the tank from the capture records again", function()
    local env = W.new()
    local db = W.boot(env, { AzerothAquariumDB = { schema = 4, capture = { enabled = true, catches = { record(SMALLFISH, 1, 7, 8) } } } }).db
    db.capture.catches[2] = record(990101, 1, 7, 8)
    local ns = W.boot(W.new(), { AzerothAquariumDB = db })
    T.eq(ns.tank:Count(), 1)
    T.eq(ns.tank.swimmers[1].itemID, SMALLFISH)
    ns.db.capture.catches = {}
    T.eq(W.boot(W.new(), { AzerothAquariumDB = ns.db }).tank:Count(), 1)
  end)
end)

T.describe("Wiring (b): /aquarium render", function()
  T.it("sets the tank's look, saved per character, and refuses anything else", function()
    local ns, ctl, env = boot(nil, { schema = 1 })
    local win = ns.TankWindow
    ctl.slash("render scene")
    T.eq(win:GetRenderMode(), "scene")
    T.eq(env.AzerothAquariumCharDB.ui.renderMode, "scene")
    T.truthy(win.renderer, "a 3D back end is in use")
    ctl.slash("render MODELS")
    T.eq(win:GetRenderMode(), "models")
    ctl.slash("render 2d")
    T.eq(win:GetRenderMode(), "2d")
    T.eq(win.renderer, nil)
    ctl.slash("render hologram")
    T.eq(win:GetRenderMode(), "2d", "unchanged")
    T.truthy(ctl.printed[#ctl.printed]:find("2d, scene or models", 1, true), ctl.printed[#ctl.printed])
    ctl.slash("render")
    T.truthy(ctl.printed[#ctl.printed]:find("render mode: 2d", 1, true), ctl.printed[#ctl.printed])
    T.eq(#ctl.errors, 0)
  end)

  T.it("is listed in /aquarium help", function()
    local _, ctl = boot()
    ctl.slash("help")
    T.truthy(ctl.printed[#ctl.printed]:find("render [2d|scene|models]", 1, true), ctl.printed[#ctl.printed])
  end)
end)

T.describe("Wiring (c): Comm at login", function()
  T.it("registers its prefix and receives, and sends nothing by itself", function()
    local ns, ctl = boot()
    local got = {}
    ns.bus:On("COMM_MESSAGE", function(mtype, payload, info) got[#got + 1] = { mtype, payload, info } end)
    T.eq(ctl.prefixes.AzAq, true)
    T.eq(ns.Comm:Status().prefix, 0, "registered")
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 2)
    ctl.advance(30)
    ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", 0, 0)
    ctl.advance(600)
    -- A guildmate's hello that asks for an answer: received and recorded, never answered before R3.
    ctl.fire("CHAT_MSG_ADDON", "AzAq", "1:hello:a:1:1:{Saddon;Sx;Sask;TSmin;I1Sproto;I1}", "GUILD", "Ann Lee",
      "Tester", 0, 0, "", 0)
    ctl.advance(120)
    T.eq(#got, 1)
    T.eq(got[1][1], "hello")
    T.eq(got[1][3].name, "Ann Lee")
    T.truthy(ns.Comm:Peer("Ann Lee"), "the peer is recorded")
    T.eq(#ctl.addonSends, 0, "an addon message was sent")
    T.eq(ns.Comm:Stats().sent, 0)
    T.eq(#ctl.errors, 0)
  end)
end)

T.describe("Wiring (a): secret values in capture history", function()
  -- Capture stores a secret value as the string "<secret>" (Core/Capture.lua). On reload, that string
  -- must not mask the real quality the client loaded later (itemInfo), or a Poor item would be
  -- classified by class alone and swim. Found by the integration verifier, 2026-12-01.
  T.it("a record whose quality was secret uses itemInfo's quality, so a Poor item never swims", function()
    local W2 = dofile("tests/stubs/wow_env.lua")
    local env = W2.new()
    local saved = { AzerothAquariumDB = { schema = 1, capture = { enabled = true, events = {}, meta = {}, apiPresence = {},
      catches = { { itemID = 990777, name = "Secret Poor Thing", quality = "<secret>",
        item = { icon = 1, classID = 7, subClassID = 8 },
        itemInfo = { name = "Secret Poor Thing", quality = 0, classID = 7, subclassID = 8 } } } } } }
    local ns = W2.boot(env, saved)
    T.eq(ns.tank:Count(), 0, "the Poor item does not swim")
  end)
end)
