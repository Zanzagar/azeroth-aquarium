-- UI/ResidentCard: one fish at a glance, and every act on it (docs/design/owner-forks.md#decided-keep-rule-2026-12-01: a
-- release "needs a confirmation and can be undone for 24 h"; docs/design/ui-style.md, "Resident card", gives its look). The
-- card is read as the player reads it, by its texts, buttons and tooltips, on the real ns.Living and ns.Game over a save
-- written by hand (docs/design/living-barrel.md section 1). Stub-verified only: how it looks is for ui-style.md section 9.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local SMALLFISH, MACKEREL = 6291, 6303 -- Raw Brilliant Smallfish and Raw Slitherskin Mackerel, both tier I
local RUNT, SLIGHT, SOUND, HEFTY, PRIZE, LUNKER = 1, 2, 3, 4, 5, 7
local ELWYNN = 1429
local NOW = 1795000000 -- the server's time
local CAUGHT = os.time({ year = 2026, month = 11, day = 14, hour = 12 }) -- noon where the player is

-- What the card uses of the addon, in the TOC's order. The whole addon takes 30 ms to load, and each test wants a client of
-- its own; "A login" at the end runs the whole.
local FILES = {}
for _, path in ipairs({ "Core/Init", "Core/Util", "Core/EventBus", "Core/Clock", "Core/Log", "Sim/Genetics", "Sim/Rolls",
  "Sim/Classify", "Sim/Pity", "Sim/Resident", "Sim/CatchRoll", "Sim/Codex", "Sim/KeepRule", "Sim/Aquarium", "Sim/Care",
  "Sim/Rested", "Sim/Production", "Sim/Motes", "Sim/Keeper", "Sim/Game",
  "Sim/Bank", "Sim/Offers", "Sim/Talents", "Sim/Orders", "Sim/Pantry", "Sim/Companions", "Sim/Collections", "Sim/Decor",
  "Sim/Stall", "Sim/Feats", "Sim/Path", "Data/Constants", "Data/Catalog", "Data/Genes",
  "Data/Species", "Data/Pages", "Data/KeeperPath", "Data/Talents", "Data/Decor", "Adapters/WoWEnv", "Adapters/Living", "UI/Kit", "UI/ResidentCard" }) do
  FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path .. ".lua"))
end

-- A saved traits string: a plain Delicate, Curious fish, but for the whole pairs in `over`.
local function traits(ns, over)
  local g = { growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "1", "1" },
    bounty2 = { "0", "0" }, hardiness = { "Delicate", "Delicate" }, temperament = { "Curious", "Curious" },
    sheen = { "Plain", "Plain" }, mark = { "none", "none" }, fertility = { "0", "0" }, tempo = { "0", "0" },
    water = { "fresh", "fresh" } }
  for name, pair in pairs(over or {}) do g[name] = pair end
  return ns.Genetics.serialize(ns.Genes.defs, g)
end

-- A client that is logged in on a tank with these fish. Their ids are 1, 2, 3 ... in this order. Each is a saved record
-- (living-barrel.md section 1), a fed, Sound, Common smallfish on display unless it says otherwise; genes are whole pairs of
-- its genome. opts:
--   keeper   the Keeper's level (2, where naming begins)
--   slots    the Reserve's places (10)
--   lacks    names of templates and atlases that the client says it does not have
--   tank     false: the tank window is closed. "watch": it is the Watch view
--   blocked  the Watch view does not open
-- c.errors lists the texts of Blizzard's red error line, c.sounds the sounds played, c.presence what was told to ns.Away.
local function client(fish, opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, strings = {}, frames = {}, textures = {}, errors = {}, sounds = {}, presence = {} }
  ctl.serverTime = NOW
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if not lacks[name] then return {} end end)
  ctl.api("C_Texture.GetAtlasInfo", function(name) if not lacks[name] then return {} end end)
  ctl.api("C_Map.GetMapInfo", function(map) if map == ELWYNN then return { mapID = map, name = "Elwynn Forest" } end end)
  -- As the client's own for enUS (UI/Blizzard_SharedXML/TimeUtil.lua:485-499).
  ctl.api("FormatShortDate", function(day, month, year) return ("%d/%d/%02d"):format(month, day, year) end)
  env.UIErrorsFrame = { AddExternalErrorMessage = function(self, text)
    T.eq(self, env.UIErrorsFrame)
    T.eq(type(text), "string")
    c.errors[#c.errors + 1] = text
  end }
  -- The popups' edit box, which the client makes before any addon loads. The stub does not give its limits (ForeverAPI d7ba56e,
  -- docs/widgets/EditBox.md: GetMaxBytes, GetMaxLetters and their setters). 77 and 66 are only numbers that nobody else would set.
  env.StaticPopupDialogs.TEST_EARLIER = { text = "Earlier", button1 = "OK" }
  c.box, c.maxBytes, c.maxLetters = env.StaticPopup_Show("TEST_EARLIER").EditBox, 77, 66
  env.StaticPopup_Hide("TEST_EARLIER")
  c.sounds = {}
  rawset(c.box, "GetMaxBytes", function() return c.maxBytes end)
  rawset(c.box, "SetMaxBytes", function(_, bytes) c.maxBytes = bytes end)
  rawset(c.box, "GetMaxLetters", function() return c.maxLetters end)
  rawset(c.box, "SetMaxLetters", function(_, letters) c.maxLetters = letters end)
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, name, parent, template)
    if lacks[template] then error("CreateFrame: the client has no template " .. template, 2) end
    local frame = create(ftype, name, parent, template)
    c.frames[#c.frames + 1] = frame
    rawset(frame, "__template", template)
    local makeString, makeTexture = frame.CreateFontString, frame.CreateTexture
    rawset(frame, "CreateFontString", function(self, sname, layer, font)
      local s = makeString(self, sname, layer, font)
      c.strings[#c.strings + 1] = s
      rawset(s, "__font", font)
      rawset(s, "__layer", layer)
      rawset(s, "SetFontObject", function(text, object) text.__font = object end)
      return s
    end)
    rawset(frame, "CreateTexture", function(self, tname, layer)
      local t = makeTexture(self, tname, layer)
      rawset(t, "__layer", layer)
      c.textures[#c.textures + 1] = t
      return t
    end)
    return frame
  end

  local ns = {}
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", ns) end
  c.ns = ns
  ns.Away = { Presence = function(kind) c.presence[#c.presence + 1] = kind end }
  ns.TankWindow = { IsWatching = function() return opts.tank == "watch" end,
    EnterWatch = function() -- as UI/TankWindow.lua answers, whoever opens it
      if opts.blocked then return false end
      opts.tank = "watch"
      return true
    end }
  ns.TankWindow.frame = create("Frame", "TestTank", env.UIParent)
  ns.TankWindow.frame:SetShown(opts.tank ~= false)
  ns.tank = { Sync = function() end }
  ns.bus = ns.EventBus.new(function(err) error(err, 0) end)

  local db = ns.Game.newState()
  db.seed, db.settings = 1, { sound = true, popups = true, keep = { mode = "rule" } }
  db.keeper.level = opts.keeper or 2
  db.aquarium.reserve.slots = opts.slots or 10
  for id, over in ipairs(fish) do
    local r = { item = SMALLFISH, at = "brook", grade = SOUND, w = 88, q = 1, traits = traits(ns, over.genes), stage = 3,
      careSec = 0, fedUntil = 1200, makeUntil = 0, acc = 0, flags = 0,
      origin = { map = ELWYNN, ts = CAUGHT, n = id, who = 8007 } }
    for key, value in pairs(over) do if key ~= "genes" then r[key] = value end end
    db.aquarium.residents[id], db.aquarium.nextId = r, id + 1
  end
  c.db, ns.db, ns.dbReport, env.AzerothAquariumDB = db, db, {}, db
  ns.Living.Start()
  for _, name in ipairs(ns.moduleOrder) do
    local module = ns.modules[name]
    if module.OnAddonLoaded then module:OnAddonLoaded() end
  end
  c.card, c.fish = ns.ResidentCard, db.aquarium.residents
  return c
end

local function frameOf(c) return rawget(c.env, "AzerothAquariumResidentCard") end

-- Every text that can be seen on the card, its buttons' apart, in the order the card was built.
local function texts(c)
  local seen = {}
  for _, s in ipairs(c.strings) do
    local text = rawget(s, "__text")
    if text and text ~= "" and s:IsVisible() and s:GetParent():GetObjectType() ~= "Button" then seen[#seen + 1] = text end
  end
  return seen
end

-- The one text on the card that is exactly this, or nil.
local function text(c, wanted)
  local found
  for _, s in ipairs(c.strings) do
    if rawget(s, "__text") == wanted and s:IsVisible() then
      T.eq(found, nil, "twice on the card: " .. wanted)
      found = s
    end
  end
  return found
end
local function shows(c, wanted, msg)
  T.truthy(text(c, wanted), (msg or "the card") .. ": no text " .. wanted .. " among: " .. table.concat(texts(c), " | "))
end

-- What the card says of each trait, "Hardiness: Hardy", in the order it lists them, and the fonts of each: { name, value }.
local TRAITS = { "Hardiness", "Temperament", "Sheen", "Mark", "Growth I", "Growth II", "Growth III", "Bounty I", "Bounty II",
  "Fertility", "Tempo", "Water affinity" }
local function traitRows(c)
  local isTrait, rows, fonts = {}, {}, {}
  for _, name in ipairs(TRAITS) do isTrait[name] = true end
  for i, s in ipairs(c.strings) do
    local name = rawget(s, "__text")
    if isTrait[name] and s:IsVisible() then
      local value = c.strings[i + 1]
      T.eq(value:IsVisible(), true, name)
      rows[#rows + 1], fonts[name] = name .. ": " .. value:GetText(), { s.__font, value.__font }
    end
  end
  return rows, fonts
end

-- What our tooltip says with the mouse over a frame: { "title: text", "error: text", ... }, or nil when none comes up.
local KINDS = { GameTooltip_SetTitle = "title: ", GameTooltip_AddNormalLine = "normal: ", GameTooltip_AddErrorLine = "error: " }
local function tip(c, frame)
  frame:GetScript("OnEnter")(frame)
  local tooltip, says = rawget(c.env, "AzerothAquariumTooltip"), {}
  if not tooltip or not tooltip:IsShown() then return nil end
  for _, call in ipairs(tooltip.__calls) do
    if call[1] == "SetOwner" then says = {} elseif KINDS[call[1]] then says[#says + 1] = KINDS[call[1]] .. call[2]
    elseif call[1]:find("^GameTooltip_") or call[1]:find("^Add") or call[1] == "SetText" then
      error("the tooltip says more than this test reads: " .. call[1], 2)
    end
  end
  return says
end

-- The mood's face: the one frame of the card that wears a pet's face and can be seen, or nil.
local FACES = { ["UI-PetHappiness"] = true, ["UI-PetNeutral"] = true, ["UI-PetMad"] = true }
local function face(c)
  for _, t in ipairs(c.textures) do
    local call = t:IsVisible() and t.__calls[#t.__calls]
    if call and call[1] == "SetAtlas" and FACES[call[2]] then return t:GetParent(), call[2] end
  end
end

-- The frame of the large picture of this file, or nil.
local function picture(c, file)
  for _, t in ipairs(c.textures) do
    if t:IsVisible() and rawget(t, "__texture") == file and t:GetWidth() > 60 then return t:GetParent() end
  end
end

-- Draws frames for this many seconds, four a second.
local function pass(c, seconds)
  for _ = 1, seconds * 4 do
    for _, frame in ipairs(c.frames) do
      local update = frame:IsVisible() and frame:GetScript("OnUpdate")
      if update then update(frame, 0.25) end
    end
  end
end

T.describe("The card of a fish", function()
  T.it("tells its name, its grade, its rolled weight and its quality as a sum (gdd.md:300, gdd.md:470)", function()
    local c = client({ { grade = HEFTY, w = 124, genes = { hardiness = { "Hardy", "Hardy" }, sheen = { "Gleam", "Gleam" } } } })
    c.card.Open(1)
    shows(c, "Raw Brilliant Smallfish")
    shows(c, "Hefty · 1.24 lb")
    shows(c, "rolled")
    shows(c, "Rare 8 = Hefty 3 + Hardy 1 + Gleam 4")
  end)

  T.it("says no more than this", function()
    local c = client({ {} })
    c.card.Open(1)
    T.deepEq(texts(c), { "Raw Brilliant Smallfish", "Sound · 0.88 lb", "rolled", "Common 2 = Sound 2", "Hardiness", "Delicate",
      "Temperament", "Curious", "Sheen", "? Hidden", "Mark", "? Hidden", "Growth I", "? Hidden", "Growth II", "? Hidden",
      "Growth III", "? Hidden", "Bounty I", "? Hidden", "Bounty II", "? Hidden", "Fertility", "? Hidden", "Tempo", "? Hidden",
      "Water affinity", "? Hidden", "Glimmer an hour", "30", "Caught in Elwynn Forest, 11/14/26" })
    T.eq(frameOf(c):GetTitleText():GetText(), "Resident")
  end)

  T.it("wears the name in the colour of its quality, and the player's own name before the item's", function()
    local c = client({ { grade = LUNKER }, { name = "Bubbles" } })
    c.card.Open(1)
    local name = text(c, "Raw Brilliant Smallfish")
    T.eq(name.__font, "GameFontNormalLarge")
    T.deepEq(name.__calls[#name.__calls], { "SetTextColor", 163 / 255, 53 / 255, 238 / 255 }, "Epic, a335ee")
    c.card.Open(2)
    T.eq(name:GetText(), "Bubbles")
    T.deepEq(name.__calls[#name.__calls], { "SetTextColor", 1, 1, 1 })
    shows(c, "Raw Brilliant Smallfish", "what kind of fish Bubbles is")
    c.card.Open(1)
    shows(c, "Raw Brilliant Smallfish", "and only once for a fish without a name")
  end)

  T.it("has the item's picture large in its middle, in the border of its quality", function()
    local c = client({ { item = MACKEREL, grade = LUNKER } })
    c.card.Open(1)
    T.truthy(picture(c, 133910))
    local borders = 0
    for _, t in ipairs(c.textures) do
      for _, call in ipairs(t.__calls) do
        if call[1] == "SetAtlas" and call[2] == "auctionhouse-itemicon-border-purple" then borders = borders + 1 end
      end
    end
    T.eq(borders, 1)
  end)

  -- gdd.md:185 and :318-320: 30 Glimmer an hour for a Common of tier I, half while it is peckish, none while it sulks.
  T.it("on display tells its mood, the time left of it, and its Glimmer an hour", function()
    local c = client({ {}, { fedUntil = 0 } })
    c.card.Open(1)
    local happy, art = face(c)
    T.eq(art, "UI-PetHappiness")
    T.deepEq(tip(c, happy), { "title: Content", "normal: 20 min left" })
    shows(c, "Glimmer an hour")
    shows(c, "30")
    c.card.Open(2)
    happy, art = face(c)
    T.eq(art, "UI-PetNeutral")
    T.deepEq(tip(c, happy), { "title: Peckish", "normal: 1 h left" })
    shows(c, "15")
    c.db.clock.played = 3600
    c.card.Open(2)
    happy, art = face(c)
    T.eq(art, "UI-PetMad")
    T.deepEq(tip(c, happy), { "title: Sulking" })
    shows(c, "0")
  end)

  -- The seconds left of a mood run down without a LIVING_CHANGED.
  T.it("counts the time left down while it is open", function()
    local c = client({ {} })
    c.card.Open(1)
    tip(c, (face(c)))
    c.ns.Living.Step(61)
    pass(c, 1)
    T.deepEq(tip(c, (face(c))), { "title: Content", "normal: 18 min left" })
  end)

  T.it("in the Reserve has no mood and rests", function()
    local c = client({ {}, { at = "reserve" } })
    c.card.Open(1)
    c.card.Open(2)
    T.eq(face(c), nil)
    shows(c, "Resting: needs nothing, makes nothing")
    T.eq(text(c, "Glimmer an hour"), nil)
    T.eq(text(c, "30"), nil)
    T.eq(text(c, "0"), nil)
    c.card.Open(1)
    T.eq(text(c, "Resting: needs nothing, makes nothing"), nil)
    shows(c, "30")
  end)

  T.it("tells where and when it was caught, as far as that is known", function()
    local c = client({ {}, { origin = { map = 0, ts = CAUGHT, n = 5, who = 0 } }, { origin = { map = ELWYNN, ts = 0, n = 5, who = 0 } },
      { origin = { map = 5, ts = 0, n = 5, who = 0 } }, { origin = { map = 0, ts = 0, n = 0, who = 0 } },
      { origin = { map = 1426, ts = CAUGHT, n = 5, who = 0 } } }) -- which this client has no name for, and the Codex's page has
    for id, says in ipairs({ "Caught in Elwynn Forest, 11/14/26", "Caught on 11/14/26", "Caught in Elwynn Forest",
      "Caught in unknown waters", "Caught in unknown waters", "Caught in Dun Morogh, 11/14/26" }) do
      c.card.Open(id)
      shows(c, says)
    end
  end)

  -- The first four fish of an old account (gdd.md:249, K70), whatever their old captures still knew. Flag 2 marks them. Without it
  -- a catch number of 0 is only a damaged one (living-barrel.md sections 1 and 7).
  T.it("says of a seeded fish, and of no other, that it is from before the Living Barrel", function()
    local c = client({ { flags = 2, origin = { map = ELWYNN, ts = CAUGHT, n = 0, who = 0, slot = 1 } },
      { flags = 2, origin = { map = 0, ts = 0, n = 0, who = 0, slot = 1 } },
      { origin = { map = ELWYNN, ts = CAUGHT, n = 0, who = 0 } } })
    for id, says in ipairs({ "From before the Living Barrel", "From before the Living Barrel", "Caught in Elwynn Forest, 11/14/26" }) do
      c.card.Open(id)
      shows(c, says)
    end
  end)

  T.it("names a Bloated fish by its species, and shows the Bloated part of its sum (gdd.md:271)", function()
    local c = client({ { grade = SLIGHT, flags = 1, q = 2 } })
    c.card.Open(1)
    shows(c, "Raw Brilliant Smallfish")
    shows(c, "Uncommon 1 = Slight 1 + Bloated 0")
  end)

  -- Its saved quality stays, and what gave it is lost (ns.Resident.facts). "Rare 3 = Hefty 3" would be a wrong sum, and "Common
  -- 1 = Slight 1" may be one: a Hardy fish would be Common 2.
  T.it("does not add up a fish whose traits cannot be read, and still shows it", function()
    local c = client({ { grade = HEFTY, q = 3, traits = "not a bloodline" }, { grade = LUNKER, q = 5, flags = 1, traits = "" },
      { grade = SLIGHT, q = 1, traits = "x" }, { grade = SLIGHT, q = 2, flags = 1, traits = "x" } })
    for id, quality in ipairs({ "Rare", "Legendary", "Common", "Uncommon" }) do
      c.card.Open(id)
      shows(c, quality .. ": some of its traits are lost")
      T.eq(traitRows(c)[1], "Hardiness: Delicate")
    end
  end)
end)

-- The one anchor of a widget, as words.
local function anchor(c, widget)
  T.eq(#widget.__points, 1)
  local words = {}
  for i, v in ipairs(widget.__points[1]) do words[i] = v == c.ns.TankWindow.frame and "tank" or tostring(v) end
  return table.concat(words, " ")
end

T.describe("Opening and closing", function()
  T.it("shows the fish asked for, wherever it lives, and tells which one", function()
    local c = client({ { grade = HEFTY }, { at = "reserve", item = MACKEREL, grade = PRIZE } })
    T.eq(c.card.Shown(), nil)
    c.card.Open(1)
    T.eq(c.card.Shown(), 1)
    c.card.Open(2)
    T.eq(c.card.Shown(), 2)
    shows(c, "Raw Slitherskin Mackerel")
    shows(c, "Prize · 0.88 lb")
    c.card.Close()
    T.eq(c.card.Shown(), nil)
    T.eq(frameOf(c):IsShown(), false)
    c.card.Close()
    T.deepEq(c.sounds, { 839, 840 }, "one window, opened and closed once")
  end)

  T.it("before it was ever open, closes in silence", function()
    local c = client({ {} })
    c.card.Close()
    T.eq(frameOf(c), nil)
  end)

  -- The client hides every frame of UISpecialFrames itself at Escape.
  T.it("is closed by Escape and by the red X", function()
    local c = client({ {} })
    c.card.Open(1)
    T.deepEq(c.env.UISpecialFrames, { "AzerothAquariumResidentCard" })
    frameOf(c):Hide()
    T.eq(c.card.Shown(), nil)
    c.card.Open(1)
    frameOf(c).CloseButton:GetScript("OnClick")(frameOf(c).CloseButton)
    T.eq(c.card.Shown(), nil)
  end)

  -- A toast can wait for a long time, and its fish may be gone by the time it is clicked.
  T.it("does nothing for a fish that is gone, and leaves the card that is open", function()
    local c = client({ {}, {} })
    T.eq(c.card.Open(9), false)
    T.eq(c.card.Shown(), nil)
    T.eq(c.card.Open(2), true)
    T.eq(c.card.Open(9), false)
    T.eq(c.card.Open(nil), false)
    T.eq(c.card.Shown(), 2)
    T.deepEq(c.sounds, { 839 })
  end)

  T.it("is Blizzard's portrait window, 384 x 522, with the fish's own icon", function()
    local c = client({ {}, { item = MACKEREL } })
    c.card.Open(1)
    local f = frameOf(c)
    T.eq(f:GetWidth(), 384)
    T.eq(f:GetHeight(), 522)
    T.eq(f:GetPortrait():GetTexture(), 133894)
    c.card.Open(2)
    T.eq(f:GetPortrait():GetTexture(), 133910)
  end)

  T.it("wears the addon's own fish where the client lacks the item's picture", function()
    local c = client({ {} })
    c.ctl.api("C_Texture.GetFilenameFromFileDataID", function(file) return file ~= 133894 and "Interface/File.blp" or nil end)
    c.card.Open(1)
    T.eq(frameOf(c):GetPortrait():GetTexture(), 133888)
  end)

  T.it("stands at the tank window's right edge, or in the middle when the tank is closed or fills the screen", function()
    local c = client({ {} })
    c.card.Open(1)
    T.eq(anchor(c, frameOf(c)), "TOPLEFT tank TOPRIGHT 8 0")
    for _, tank in ipairs({ false, "watch" }) do
      c = client({ {} }, { tank = tank })
      c.card.Open(1)
      T.eq(anchor(c, frameOf(c)), "CENTER")
    end
    c = client({ {} })
    c.ns.TankWindow.frame = nil -- before the tank window was ever made
    c.card.Open(1)
    T.eq(anchor(c, frameOf(c)), "CENTER")
  end)

  T.it("stays where the player dragged it while it is open, and docks again the next time", function()
    local c = client({ {}, {} })
    c.card.Open(1)
    local f = frameOf(c)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", 40, -40)
    c.card.Open(2)
    T.eq(anchor(c, f), "TOPLEFT 40 -40")
    c.card.Close()
    c.card.Open(2)
    T.eq(anchor(c, f), "TOPLEFT tank TOPRIGHT 8 0")
  end)
end)

T.describe("The traits (gdd.md:413-421, ui-style.md:221)", function()
  local HIDDEN = { "Growth I: ? Hidden", "Growth II: ? Hidden", "Growth III: ? Hidden", "Bounty I: ? Hidden",
    "Bounty II: ? Hidden", "Fertility: ? Hidden", "Tempo: ? Hidden", "Water affinity: ? Hidden" }
  local function seen(four)
    local all = {}
    for _, list in ipairs({ four, HIDDEN }) do for _, row in ipairs(list) do all[#all + 1] = row end end
    return all
  end

  T.it("a plain fish shows its Hardiness and its Temperament, and hides the rest", function()
    local c = client({ {} })
    c.card.Open(1)
    local rows, fonts = traitRows(c)
    T.deepEq(rows, seen({ "Hardiness: Delicate", "Temperament: Curious", "Sheen: ? Hidden", "Mark: ? Hidden" }))
    T.deepEq(fonts.Hardiness, { "GameFontNormalSmall", "GameFontHighlightSmall" })
    T.deepEq(fonts.Temperament, { "GameFontNormalSmall", "GameFontHighlightSmall" })
    for _, name in ipairs({ "Sheen", "Mark", "Growth I", "Water affinity" }) do
      T.deepEq(fonts[name], { "GameFontDisableSmall", "GameFontDisableSmall" }, name)
    end
  end)

  T.it("a sheen that shows is named, and a carrier of a mark only glints at night", function()
    local c = client({ { genes = { hardiness = { "Hardy", "Delicate" }, temperament = { "Placid", "Ornery" },
      sheen = { "Gleam", "Ghost" }, mark = { "none", "Starlit" } } }, {} })
    c.card.Open(1)
    local rows, fonts = traitRows(c)
    T.deepEq(rows, seen({ "Hardiness: Hardy", "Temperament: Placid", "Sheen: Opaline", "Mark: A glint at night" }))
    T.deepEq(fonts.Sheen, { "GameFontNormalSmall", "GameFontHighlightSmall" })
    T.deepEq(fonts.Mark, { "GameFontNormalSmall", "GameFontHighlightSmall" })
    c.card.Open(2)
    rows, fonts = traitRows(c)
    T.eq(rows[4], "Mark: ? Hidden", "nothing stays of the last fish")
    T.deepEq(fonts.Mark, { "GameFontDisableSmall", "GameFontDisableSmall" })
  end)

  T.it("a matched pair shows its mark", function()
    local c = client({ { grade = RUNT, genes = { hardiness = { "Hardy", "Hardy" }, mark = { "Starlit", "Starlit" } } } })
    c.card.Open(1)
    T.eq(traitRows(c)[4], "Mark: Starlit")
    shows(c, "Legendary 13 = Hardy 1 + Matched pair 12")
  end)
end)

-- The card's button that reads exactly this, or nil when none can be seen.
local function button(c, label)
  for _, frame in ipairs(c.frames) do
    if frame:GetObjectType() == "Button" and frame:IsVisible() and rawget(frame, "__text") == label then return frame end
  end
end
local function press(c, label)
  local found = button(c, label)
  if not found then error("no button " .. label, 2) end
  T.eq(found:IsEnabled(), true, label)
  found:Click()
end

-- Where each fish lives: "brook reserve ...", in ascending id.
local function places(c)
  local out = {}
  for id = 1, c.db.aquarium.nextId - 1 do out[id] = c.fish[id] and c.fish[id].at or "-" end
  return table.concat(out, " ")
end

T.describe("Moving a fish", function()
  T.it("puts one on display in the Reserve and one in the Reserve on display, and the card follows", function()
    local c = client({ {}, {} })
    c.card.Open(1)
    press(c, "To the Reserve")
    T.eq(places(c), "reserve brook")
    shows(c, "Resting: needs nothing, makes nothing")
    T.eq(button(c, "To the Reserve"), nil)
    press(c, "To the tank")
    T.eq(places(c), "brook brook")
    shows(c, "Glimmer an hour")
    T.eq(c.card.Shown(), 1)
    T.deepEq(c.sounds, { 839, 852, 852 }, "Blizzard's button")
    T.deepEq(c.presence, { "click", "click" })
    T.deepEq(c.errors, {})
  end)

  T.it("is no choice while the Reserve is full, and the button says so", function()
    local c = client({ {}, { at = "reserve" }, { at = "reserve" } }, { slots = 2 })
    c.card.Open(1)
    local move = button(c, "To the Reserve")
    T.eq(move:IsEnabled(), false)
    T.deepEq(tip(c, move), { "error: The Reserve is full" })
    c.ns.Living.Release(3)
    T.eq(move:IsEnabled(), true)
    T.eq(tip(c, move), nil)
  end)

  -- The Glass Barrel holds four (gdd.md:205). A swap needs no room anywhere.
  T.it("into a full tank is a swap, and the player picks who steps back", function()
    local c = client({ { name = "Finn", item = MACKEREL }, { grade = LUNKER, w = 310 }, {}, { w = 91 }, { at = "reserve" } }, { slots = 1 })
    c.card.Open(5)
    T.eq(button(c, "To the tank"), nil)
    press(c, "Swap in?")
    T.eq(places(c), "brook brook brook brook reserve", "nothing yet")
    local menu, says = c.ctl.menu(), {}
    for i, entry in ipairs(menu.entries) do says[i] = entry.kind .. " " .. entry.text end
    T.deepEq(says, { "title Who steps back to the Reserve?", "button Finn (Raw Slitherskin Mackerel) · Common · Sound · 0.88 lb (rolled)",
      "button Raw Brilliant Smallfish · Epic · Lunker · 3.10 lb (rolled)",
      "button Raw Brilliant Smallfish · Common · Sound · 0.88 lb (rolled)",
      "button Raw Brilliant Smallfish · Common · Sound · 0.91 lb (rolled)" }, "as the tank lists them")
    T.eq(menu.owner, button(c, "Swap in?"))
    c.ctl.pick(4)
    T.eq(places(c), "brook brook reserve brook brook")
    T.eq(c.card.Shown(), 5)
    T.eq(button(c, "Swap in?"), nil)
    T.truthy(button(c, "To the Reserve"))
    T.deepEq(c.errors, {})
  end)

  -- Two of one kind can weigh the same to a hundredth of a pound. Then the card tells them apart by their traits and their Glimmer.
  T.it("tells two that look alike by what else their cards show", function()
    local c = client({ {}, { genes = { bounty1 = { "2", "2" }, bounty2 = { "2", "2" } } }, { w = 91 },
      { genes = { hardiness = { "Hardy", "Hardy" }, temperament = { "Placid", "Placid" }, mark = { "none", "Starlit" } } },
      { at = "reserve" } })
    c.card.Open(5)
    press(c, "Swap in?")
    local says = {}
    for i, entry in ipairs(c.ctl.menu().entries) do says[i] = entry.text:gsub("^Raw Brilliant Smallfish · Common · Sound · ", "") end
    T.deepEq(says, { "Who steps back to the Reserve?", "0.88 lb (rolled) · Delicate, Curious · 30 an hour",
      "0.88 lb (rolled) · Delicate, Curious · 39 an hour", "0.91 lb (rolled)",
      "0.88 lb (rolled) · Hardy, Placid, A glint at night · 30 an hour" })
  end)

  -- What a menu says is as old as the menu. The first two have 30 and 39 Glimmer an hour, and the second turns peckish.
  T.it("asks again, with what is true now, when the words of the fish that was picked are no longer true", function()
    local c = client({ {}, { genes = { bounty1 = { "2", "2" }, bounty2 = { "2", "2" } } }, { w = 91 }, { w = 92 }, { at = "reserve" } })
    local function says(place) return (c.ctl.menu().entries[place].text:gsub("^Raw Brilliant Smallfish · Common · Sound · ", "")) end
    c.card.Open(5)
    press(c, "Swap in?")
    T.eq(says(3), "0.88 lb (rolled) · Delicate, Curious · 39 an hour")
    c.fish[2].fedUntil = 0
    c.ctl.pick(3)
    T.eq(places(c), "brook brook brook brook reserve")
    T.eq(says(1), "Who steps back to the Reserve?")
    T.eq(says(3), "0.88 lb (rolled) · Delicate, Curious · 20 an hour")
    T.eq(c.ctl.menu().owner, button(c, "Swap in?"))
    c.ctl.pick(3)
    T.eq(places(c), "brook reserve brook brook brook")
    T.eq(c.ctl.menu(), nil)
    T.deepEq(c.errors, {})
  end)

  -- docs/design/gdd.md:189 (K10): while the player fishes, a catch adds 3% for half an hour. 15.45 still reads 15.
  T.it("swaps at once as long as the picked fish's own words are true, whatever changes behind them or beside them", function()
    for how, change in pairs({
      ["a hair more"] = function(c) c.db.clock.fishedAt, c.db.kinship[1] = 0, { at = 0, item = 0 } end,
      ["another fish is fed"] = function(c) c.fish[2].fedUntil = 1200 end,
      ["the only one like it is gone"] = function(c) c.fish[2] = nil end,
    }) do
      local c = client({ { fedUntil = 0 }, { fedUntil = 0 }, { w = 91 }, { w = 92 }, { at = "reserve" } })
      c.db.rested.centiHours = 0
      c.card.Open(5)
      press(c, "Swap in?")
      T.truthy(c.ctl.menu().entries[2].text:find("15 an hour", 1, true))
      local before = c.ns.Living.View().display[1].perHour
      change(c)
      T.eq(c.ns.Living.View().display[1].perHour > before, how == "a hair more", how)
      c.ctl.pick(2)
      T.eq(c.fish[1].at, "reserve", how)
      T.eq(c.fish[5].at, "brook", how)
      T.eq(c.ctl.menu(), nil, how)
      T.deepEq(c.errors, {}, how)
    end
  end)

  -- The list a player looks at can be older than the tank.
  T.it("says why when it is refused, and changes nothing", function()
    local c = client({ {}, {}, {}, {}, { at = "reserve" }, {} }, { slots = 2 })
    c.fish[6] = nil
    c.card.Open(5)
    press(c, "Swap in?")
    c.fish[2] = nil
    c.ctl.pick(3)
    T.eq(places(c), "brook - brook brook reserve -")
    T.deepEq(c.errors, { "That fish is not here any more" })
    c.card.Open(5)
    c.fish[5].at = "brook"
    press(c, "To the tank")
    T.eq(c.errors[2], "It is there already")
    T.truthy(button(c, "To the Reserve"), "the card shows what is true now")
    c.card.Open(1)
    c.fish[3].at, c.fish[4].at = "reserve", "reserve"
    press(c, "To the Reserve")
    T.eq(places(c), "brook - reserve reserve brook -")
    T.eq(c.errors[3], "There is no room for it")
  end)
end)

T.describe("Pairing", function()
  T.it("waits for R5, and the button says so", function()
    local c = client({ {} })
    c.card.Open(1)
    local pair = button(c, "Pair")
    T.eq(pair:IsEnabled(), false)
    T.deepEq(tip(c, pair), { "error: Spawning arrives with R5" })
  end)
end)

local function popup(c) return rawget(c.env, "StaticPopup1") end

T.describe("Releasing a fish (owner-forks.md#decided-keep-rule-2026-12-01: a confirmation, and 24 h to undo)", function()
  T.it("asks first, by the name the player knows it by, and a No changes nothing", function()
    local c = client({ {}, { name = "Finn", at = "reserve" } })
    for id, name in ipairs({ "Raw Brilliant Smallfish", "Finn" }) do
      c.card.Open(id)
      press(c, "Release")
      local dialog = popup(c)
      T.eq(dialog.which, "AZEROTHAQUARIUM_RELEASE")
      T.eq(dialog.Text:GetText(), "Release " .. name .. "? For 24 hours you can bring it back, from the list of residents.")
      T.eq(dialog:GetButton1():GetText(), "Release")
      T.eq(dialog:GetButton2():GetText(), "Cancel")
      T.eq(places(c), "brook reserve")
      c.ctl.popup(2)
      T.eq(c.env.StaticPopup_IsAnyDialogShown(), false)
      T.eq(places(c), "brook reserve")
      T.eq(c.card.Shown(), id)
    end
    T.deepEq(c.db.aquarium.released, {})
  end)

  T.it("a Yes releases it once, keeps it to bring back, and closes the card", function()
    local c = client({ {}, {} })
    local release, asked = c.ns.Living.Release, {}
    c.ns.Living.Release = function(...)
      asked[#asked + 1] = { ... }
      return release(...)
    end
    c.card.Open(1)
    press(c, "Release")
    c.ctl.popup(1)
    T.deepEq(asked, { { 1 } }, "one call")
    T.deepEq(c.errors, {})
    T.eq(places(c), "- brook")
    T.eq(#c.db.aquarium.released, 1)
    T.eq(c.db.aquarium.released[1].id, 1)
    T.eq(c.db.aquarium.released[1].at, NOW)
    T.eq(c.card.Shown(), nil)
    T.eq(c.env.StaticPopup_IsAnyDialogShown(), false)
    T.eq(c.ns.Living.Undo(1), true)
    T.eq(places(c), "brook brook")
    T.eq(c.card.Shown(), nil, "it opens only when the player asks for it")
  end)

  -- One wrong key must not cost a fish. Blizzard's popup presses its first button at Enter only when it is told to
  -- (UI/Blizzard_StaticPopup/StaticPopup.lua:411, 833). The player may be a ghost while he looks at his tank.
  T.it("has no answer on Enter, goes at Escape, and also asks a dead player, as naming does", function()
    local c = client({ {} })
    T.eq(c.env.StaticPopupDialogs.AZEROTHAQUARIUM_RELEASE.enterClicksFirstButton, nil)
    c.env.UnitIsDeadOrGhost = function() return true end
    c.card.Open(1)
    for label, which in pairs({ Release = "AZEROTHAQUARIUM_RELEASE", Name = "AZEROTHAQUARIUM_RENAME" }) do
      T.eq(c.env.StaticPopupDialogs[which].hideOnEscape, true, label)
      T.eq(c.env.StaticPopupDialogs[which].timeout, 0, "it waits for the player")
      press(c, label)
      T.eq(popup(c):IsShown(), true, label)
      c.ctl.popup(2)
    end
  end)

  T.it("of a fish that is gone by the time of the Yes does nothing, and says why", function()
    local c = client({ {}, {} })
    c.card.Open(1)
    press(c, "Release")
    c.fish[1] = nil -- without a LIVING_CHANGED: with one, the question goes too
    c.ctl.popup(1)
    T.eq(places(c), "- brook")
    T.eq(#c.db.aquarium.released, 0)
    T.deepEq(c.errors, { "That fish is not here any more" })
    T.eq(c.card.Shown(), nil)
    T.eq(c.env.StaticPopup_IsAnyDialogShown(), false)
  end)
end)

-- docs/design/gdd.md:698: "Every popup waits out combat and game dialogs".
T.describe("A question of the card", function()
  local ASKS = { Release = "AZEROTHAQUARIUM_RELEASE", Name = "AZEROTHAQUARIUM_RENAME" }

  T.it("is not asked in a fight, where it would lie in the way, and the player hears why", function()
    local c = client({ {} })
    local fighting = true
    c.ctl.api("InCombatLockdown", function() return fighting end)
    c.card.Open(1)
    for label in pairs(ASKS) do
      press(c, label)
      T.eq(c.env.StaticPopup_IsAnyDialogShown(), false, label)
    end
    T.deepEq(c.errors, { "Not in a fight", "Not in a fight" })
    fighting = false
    c.env.issecretvalue = function(v) return v == false end
    press(c, "Name")
    T.eq(#c.errors, 3, "nor while the client keeps the answer to itself")
    c.env.issecretvalue = function() return false end
    press(c, "Name")
    T.eq(c.env.StaticPopup_IsAnyDialogShown(), true)
  end)

  T.it("waits for a question of the game, and the player hears why", function()
    local c = client({ {} })
    c.env.StaticPopup_Show("TEST_EARLIER")
    c.card.Open(1)
    for _, label in ipairs({ "Release", "Name" }) do
      press(c, label)
      T.eq(popup(c).which, "TEST_EARLIER")
      T.eq(rawget(c.env, "StaticPopup2"), nil, "no second one")
    end
    T.deepEq(c.errors, { "Answer the open question first", "Answer the open question first" })
  end)

  T.it("that the client does not show is told as well", function()
    local c = client({ {} })
    c.env.InCinematic = function() return true end
    c.card.Open(1)
    press(c, "Release")
    T.deepEq(c.errors, { "Not now. Try again in a moment" })
    T.eq(places(c), "brook")
  end)

  T.it("takes the place of the last one", function()
    local c = client({ { name = "Finn" } })
    c.card.Open(1)
    for _, order in ipairs({ { "Release", "Name" }, { "Name", "Release" }, { "Release", "Release" }, { "Name", "Name" } }) do
      press(c, order[1])
      press(c, order[2])
      T.eq(popup(c):IsShown(), true)
      T.eq(popup(c).which, ASKS[order[2]])
      c.ctl.popup(2) -- which raises when there are two
    end
    T.deepEq(c.errors, {})
  end)

  -- So the fish it asks about is always the one on the card beside it, of two with one name as well.
  T.it("goes with its fish: when the card shows another, or closes", function()
    local c = client({ { name = "Finn" }, { name = "Finn" } })
    for label in pairs(ASKS) do
      for how, leave in pairs({ another = function() c.card.Open(2) end, closed = c.card.Close }) do
        c.card.Open(1)
        press(c, label)
        c.card.Open(1)
        T.eq(popup(c):IsShown(), true, "the same fish again")
        c.ns.bus:Emit("LIVING_CHANGED")
        T.eq(popup(c):IsShown(), true, "the tank goes on")
        leave()
        T.eq(popup(c):IsShown(), false, label .. " " .. how)
      end
    end
    T.eq(places(c), "brook brook")
  end)

  -- A box that keeps the keyboard would keep the player from fighting.
  T.it("goes when a fight begins", function()
    local c = client({ {} })
    for label in pairs(ASKS) do
      c.card.Open(1)
      press(c, label)
      c.ctl.fire("PLAYER_REGEN_DISABLED")
      T.eq(popup(c):IsShown(), false, label)
      T.eq(c.card.Shown(), 1, "the card itself may stay")
    end
    T.eq(places(c), "brook")
  end)

  -- The Watch view only displays the tank, and a Yes over it would release a fish that the player no longer looks at.
  T.it("goes when the Watch view opens, and stays when that is refused", function()
    for label in pairs(ASKS) do
      local opts = { blocked = true }
      local c = client({ {} }, opts)
      c.card.Open(1)
      press(c, label)
      c.ns.TankWindow:EnterWatch("slash")
      T.eq(popup(c):IsShown(), true, label .. ", refused")
      opts.blocked = false
      c.ns.TankWindow:EnterWatch("afk")
      T.eq(popup(c):IsShown(), false, label)
      T.eq(c.card.Shown(), 1, "the card itself may stay")
      T.eq(places(c), "brook")
    end
  end)

  -- The client closes a menu only when its owner is gone or the player clicks elsewhere (UI/Blizzard_Menu/Menu.lua:2547-2554).
  T.it("who steps back gets no late answer either", function()
    local c = client({ {}, {}, {}, {}, { at = "reserve" }, { at = "reserve" } })
    for i, leave in ipairs({ function() c.ctl.fire("PLAYER_REGEN_DISABLED") end, function() c.card.Open(6) end,
      function() c.card.Close() c.card.Open(5) end, function() c.ns.TankWindow:EnterWatch("lantern") end }) do
      c.card.Open(5)
      press(c, "Swap in?")
      local pick = c.ctl.menu().entries[2].callback
      leave()
      pick()
      T.eq(places(c), "brook brook brook brook reserve reserve")
      T.eq(c.errors[i], "Not now. Try again in a moment")
    end
    c.card.Open(5)
    press(c, "Swap in?")
    c.ctl.pick(2)
    T.eq(places(c), "reserve brook brook brook brook reserve")
  end)

  T.it("who steps back is one too, and waits like the others", function()
    local c = client({ {}, {}, {}, {}, { at = "reserve" } })
    local fighting = true
    c.ctl.api("InCombatLockdown", function() return fighting end)
    c.card.Open(5)
    press(c, "Swap in?")
    fighting = false
    c.env.StaticPopup_Show("TEST_EARLIER")
    press(c, "Swap in?")
    T.eq(c.ctl.menu(), nil)
    T.deepEq(c.errors, { "Not in a fight", "Answer the open question first" })
    c.env.StaticPopup_Hide("TEST_EARLIER")
    press(c, "Release")
    press(c, "Swap in?")
    T.eq(popup(c):IsShown(), false)
    T.truthy(c.ctl.menu())
    T.eq(#c.errors, 2)
  end)
end)

T.describe("Naming a fish (gdd.md:236, K57)", function()
  T.it("begins at Keeper level 2, and the button says so before that", function()
    local c = client({ {} }, { keeper = 1 })
    c.card.Open(1)
    local name = button(c, "Name")
    T.eq(name:IsEnabled(), false)
    T.deepEq(tip(c, name), { "error: Naming begins at Keeper level 2" })
    c.db.keeper.level = 2
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(name:IsEnabled(), true)
    T.eq(tip(c, name), nil)
  end)

  T.it("asks with an edit box of 24 bytes that holds the present name, ready to type over", function()
    local c = client({ { name = "Finn" }, {} })
    c.card.Open(1)
    press(c, "Name")
    local dialog = popup(c)
    local box = dialog.EditBox
    T.eq(dialog.which, "AZEROTHAQUARIUM_RENAME")
    T.eq(dialog.Text:GetText(), "Name your Raw Brilliant Smallfish. Leave this empty for no name.")
    T.eq(dialog:GetButton1():GetText(), "Accept")
    T.eq(dialog:GetButton2():GetText(), "Cancel")
    T.eq(box:GetText(), "Finn")
    T.eq(c.maxLetters, 24)
    T.eq(c.maxBytes, 25, "the client counts the end of the text too")
    local focus, marked = 0, 0
    for _, call in ipairs(box.__calls) do
      if call[1] == "SetFocus" then focus = focus + 1 elseif call[1] == "HighlightText" then marked = marked + 1 end
    end
    T.eq(focus, 1)
    T.eq(marked, 1)
    c.ctl.popup(2)
    T.eq(c.fish[1].name, "Finn")
    T.eq(c.maxBytes, 77, "as it was: Blizzard's own popups use this box as well")
    T.eq(c.maxLetters, 66)
    c.card.Open(2)
    press(c, "Name")
    T.eq(box:GetText(), "")
  end)

  T.it("gives the name, and an empty one takes it away", function()
    local c = client({ {} })
    local rename, asked = c.ns.Living.Rename, {}
    c.ns.Living.Rename = function(...)
      asked[#asked + 1] = { ... }
      return rename(...)
    end
    c.card.Open(1)
    press(c, "Name")
    c.ctl.popup(1, "Bubbles")
    T.eq(c.fish[1].name, "Bubbles")
    T.deepEq(asked, { { 1, "Bubbles" } }, "one call")
    shows(c, "Bubbles")
    T.eq(c.env.StaticPopup_IsAnyDialogShown(), false)
    press(c, "Release")
    T.truthy(popup(c).Text:GetText():find("Release Bubbles?", 1, true), "by its new name")
    c.ctl.popup(2)
    press(c, "Name")
    c.ctl.popup(1, "")
    T.eq(c.fish[1].name, nil)
    T.eq(text(c, "Bubbles"), nil)
    shows(c, "Raw Brilliant Smallfish")
    T.deepEq(c.errors, {})
  end)

  T.it("takes Enter for a Yes and Escape for a No, because the player is typing", function()
    local c = client({ {} })
    c.card.Open(1)
    local function key(script, typed)
      press(c, "Name")
      local box = popup(c).EditBox
      box:SetText(typed)
      box:GetScript(script)(box)
      T.eq(c.env.StaticPopup_IsAnyDialogShown(), false, script)
    end
    key("OnEscapePressed", "Finn")
    T.eq(c.fish[1].name, nil)
    key("OnEnterPressed", "Finn")
    T.eq(c.fish[1].name, "Finn")
  end)

  -- 24 bytes are 12 letters of Cyrillic. The box stops a longer name in the client; here it takes what it is given.
  T.it("refuses a name that is too long or only blank, says why, and lets the player go on typing", function()
    local c = client({ { name = "Finn" } })
    c.card.Open(1)
    press(c, "Name")
    for i, wrong in ipairs({ ("x"):rep(25), ("\208\175"):rep(13), "   " }) do
      c.box.__calls = {}
      c.ctl.popup(1, wrong)
      T.deepEq(c.box.__calls, { { "SetFocus" } }, "the click took the keyboard away from the box")
      T.eq(popup(c):IsShown(), true, wrong)
      T.eq(popup(c).EditBox:GetText(), wrong)
      T.eq(c.fish[1].name, "Finn", wrong)
      T.eq(#c.errors, i)
      T.eq(c.errors[i], "That name is empty or too long")
    end
    c.ctl.popup(1, ("\208\175"):rep(12))
    T.eq(c.fish[1].name, ("\208\175"):rep(12))
    T.eq(popup(c):IsShown(), false)
  end)

  T.it("of a fish that is gone by then does nothing, says why and closes", function()
    local c = client({ {} })
    c.card.Open(1)
    press(c, "Name")
    c.fish[1] = nil
    c.ctl.popup(1, "Finn")
    T.eq(c.fish[1], nil)
    T.deepEq(c.errors, { "That fish is not here any more" })
    T.eq(c.env.StaticPopup_IsAnyDialogShown(), false)
    T.eq(c.card.Shown(), nil)
  end)
end)

-- Where a region lies on the card, worked out from its anchors as the client does: left, right, bottom and top, from the card's top
-- left corner. The stub lays nothing out. [I] A letter's size is a rough guess for each font, a W's for the name.
local LETTER = { GameFontNormalLarge = { 15, 16 }, GameFontHighlight = { 6.5, 12 }, GameFontNormal = { 6.5, 12 },
  GameFontHighlightSmall = { 5.5, 10 }, GameFontNormalSmall = { 5.5, 10 }, GameFontDisableSmall = { 5.5, 10 } }
local function sizeOf(region)
  local w, h = region:GetWidth(), region:GetHeight()
  local letter = region:GetObjectType() == "FontString" and LETTER[region.__font]
  if not letter then return w, h end
  local long = #region:GetText():gsub("[\128-\191]", "") * letter[1]
  if w == 0 then return long, letter[2] end
  for _, call in ipairs(region.__calls) do
    if call[1] == "SetWordWrap" and call[2] == false then return w, letter[2] end -- the client cuts it off
  end
  return w, letter[2] * math.ceil(long / w)
end
local SIDES = { LEFT = { "left" }, RIGHT = { "right" }, TOP = { nil, "top" }, BOTTOM = { nil, "bottom" }, CENTER = {},
  TOPLEFT = { "left", "top" }, TOPRIGHT = { "right", "top" }, BOTTOMLEFT = { "left", "bottom" }, BOTTOMRIGHT = { "right", "bottom" } }
local function lies(c, region)
  if region == frameOf(c) then return 0, 384, -522, 0 end
  local at, w, h = {}, sizeOf(region)
  local function side(name, value)
    T.truthy(at[name] == nil or at[name] == value, "no two places at once")
    at[name] = value
  end
  T.truthy(#region.__points > 0, "it has a place")
  for _, p in ipairs(region.__points) do
    local point, to, toPoint, x, y = p[1], region:GetParent(), p[1], 0, 0
    if type(p[2]) == "table" then to, toPoint, x, y = p[2], p[3], p[4] or 0, p[5] or 0 elseif p[2] then x, y = p[2], p[3] end
    local left, right, bottom, top = lies(c, to)
    if point == "ALL" then return left, right, bottom, top end
    local mine, its = SIDES[point], SIDES[toPoint]
    local atX = x + (its[1] == "left" and left or its[1] == "right" and right or (left + right) / 2)
    local atY = y + (its[2] == "top" and top or its[2] == "bottom" and bottom or (bottom + top) / 2)
    side(mine[1] or "middle", atX)
    side(mine[2] or "centre", atY)
  end
  local left = at.left or at.right and not at.left and at.right - w or at.middle - w / 2
  local bottom = at.bottom or at.top and at.top - h or at.centre - h / 2
  return left, at.right or left + w, bottom, at.top or bottom + h
end

T.describe("What it is made of (ui-style.md, Resident card, and rows 1 and 34)", function()
  local ART = { "ui-stables-subheader-bg", "ui-stables-footer-bg", "ui-stables-pet-model-bg", "common-insideframe" }
  -- The art of the card's own textures that can be seen: { [atlas or file] = how often }.
  local function art(c)
    local seen = {}
    for _, t in ipairs(c.textures) do
      local call = t:IsVisible() and t.__calls[#t.__calls]
      local wears = call and call[1] == "SetAtlas" and call[2] or t:IsVisible() and rawget(t, "__texture")
      if wears then seen[wears] = (seen[wears] or 0) + 1 end
    end
    return seen
  end

  local function wearing(c, name)
    for _, t in ipairs(c.textures) do
      local call = t.__calls[1]
      if call and call[1] == "SetAtlas" and call[2] == name then return t end
    end
  end
  local function madeOf(c, template)
    for _, frame in ipairs(c.frames) do if rawget(frame, "__template") == template then return frame end end
  end

  T.it("wears the art of Forever's stable, under everything else", function()
    local c = client({ {} })
    c.card.Open(1)
    local seen = art(c)
    for _, name in ipairs(ART) do
      T.eq(seen[name], 1, name)
      T.eq(wearing(c, name).__layer, name == "common-insideframe" and "BORDER" or "BACKGROUND", name)
    end
    local well, shadow = madeOf(c, "InsetFrameTemplate"), madeOf(c, "ShadowOverlayTemplate")
    T.eq(wearing(c, "ui-stables-pet-model-bg"):GetParent(), well)
    T.deepEq({ lies(c, shadow) }, { lies(c, well) })
    T.truthy(shadow:GetFrameLevel() < face(c):GetFrameLevel(), "the shadow falls on the well, not on the mood")
    for _, s in ipairs(c.strings) do T.truthy(s.__layer == "ARTWORK" or s.__layer == "OVERLAY", "a text over the art") end
  end)

  T.it("uses Blizzard's font objects", function()
    local c = client({ { name = "Finn" } })
    c.card.Open(1)
    for says, font in pairs({ Finn = "GameFontNormalLarge", ["Sound · 0.88 lb"] = "GameFontHighlight", rolled = "GameFontNormalSmall",
      ["Raw Brilliant Smallfish"] = "GameFontHighlightSmall", ["Common 2 = Sound 2"] = "GameFontHighlight",
      ["Glimmer an hour"] = "GameFontNormal", ["Caught in Elwynn Forest, 11/14/26"] = "GameFontHighlightSmall" }) do
      T.eq(text(c, says).__font, font, says)
    end
  end)

  T.it("lists the traits from the top down, in two columns", function()
    local c = client({ {} })
    c.card.Open(1)
    for i, name in ipairs(TRAITS) do
      local left, _, _, top = lies(c, text(c, name))
      local before = i % 6 ~= 1 and { lies(c, text(c, TRAITS[i - 1])) }
      if before then
        T.eq(left, before[1], name)
        T.truthy(top < before[4], name .. " below " .. TRAITS[i - 1])
      end
    end
    T.truthy(lies(c, text(c, "Growth III")) > 192, "the second one in the right half")
  end)

  -- The fullest card there is: a name of 24 wide letters, and a sum with all five parts.
  T.it("has room for all it says: each piece on its own ground, and none on another", function()
    local c = client({ { name = ("W"):rep(24), grade = LUNKER, w = 12345, flags = 1, genes = { hardiness = { "Hardy", "Hardy" },
      temperament = { "Shoaling", "Shoaling" }, sheen = { "Gleam", "Ghost" }, mark = { "Starlit", "Starlit" } } },
      { genes = { mark = { "none", "Starlit" } } } })
    for id = 1, 2 do
      c.card.Open(id)
      local pieces = {}
      local function piece(ground, what, region)
        local left, right, bottom, top = lies(c, region)
        for _, other in ipairs(pieces) do
          local apart = right <= other.left or left >= other.right or top <= other.bottom or bottom >= other.top
          T.truthy(apart, what .. " lies on " .. other.what)
        end
        local g = { lies(c, wearing(c, ground)) }
        T.truthy(left >= g[1] + 4 and right <= g[2] - 4 and bottom >= g[3] and top <= g[4], what .. " leaves its ground")
        T.truthy(ground ~= ART[1] or left >= 57, what .. " lies on the portrait") -- 62 wide, from -5 (SUPT:581-584)
        pieces[#pieces + 1] = { what = what, left = left, right = right, bottom = bottom, top = top }
      end
      for _, s in ipairs(c.strings) do
        local parent, says = s:GetParent(), rawget(s, "__text")
        if says and says ~= "" and s:IsVisible() and parent:GetObjectType() ~= "Button" then
          local ground = parent == madeOf(c, "InsetFrameTemplate") and ART[3] or #pieces < 3 and ART[1] or ART[2]
          piece(ground, says, s)
        end
      end
      piece(ART[3], "the mood", (face(c)))
      piece(ART[3], "the picture", picture(c, 133894))
      local count = 0
      for _, frame in ipairs(c.frames) do
        local label = frame:GetObjectType() == "Button" and frame:IsVisible() and rawget(frame, "__text")
        if label and label ~= "" then
          piece(ART[2], "the button " .. label, frame)
          T.truthy(frame:GetWidth() >= #label * 6.5 + 12, label .. " fits its button")
          count = count + 1
        end
      end
      T.eq(count, 4)
      -- The three grounds lie one below the other, without a gap or an overlap to see, inside the window.
      local header, well, footer = { lies(c, wearing(c, ART[1])) }, { lies(c, wearing(c, ART[3])) }, { lies(c, wearing(c, ART[2])) }
      T.near(header[3], well[4], 2)
      T.near(well[3], footer[4], 2)
      T.truthy(header[4] <= -20 and footer[3] >= -522 + 4, "clear of the title and of the window's edge")
      local edge = { lies(c, wearing(c, ART[4])) }
      for side = 1, 4 do T.near(edge[side], footer[side], 4) end
    end
  end)

  T.it("wears older Blizzard art on a client without it, and still tells and does everything", function()
    local c = client({ {}, {} }, { lacks = { "InsetFrameTemplate", "ShadowOverlayTemplate", "PortraitFrameTemplate",
      "UIPanelButtonTemplate", unpack(ART) } })
    c.card.Open(1)
    local seen = art(c)
    T.eq(seen["Interface\\FrameGeneral\\UI-Background-Marble"], 3)
    T.eq(seen["common-insideframe"], nil)
    shows(c, "Raw Brilliant Smallfish")
    shows(c, "Common 2 = Sound 2")
    T.eq(#traitRows(c), 12)
    local move
    for _, frame in ipairs(c.frames) do
      if frame:GetObjectType() == "Button" and rawget(frame, "__text") == "To the Reserve" then move = frame end
    end
    move:GetScript("OnClick")(move, "LeftButton", false)
    T.eq(places(c), "reserve brook")
  end)
end)

T.describe("Following the tank", function()
  T.it("shows at once what changed elsewhere, and closes when its fish is released", function()
    local c = client({ { fedUntil = 0 }, {} })
    c.card.Open(1)
    shows(c, "15")
    c.ns.Living.FeedAll()
    shows(c, "30")
    c.ns.Living.Rename(1, "Finn")
    shows(c, "Finn")
    c.ns.Living.Release(2)
    T.eq(c.card.Shown(), 1)
    c.ns.Living.Release(1)
    T.eq(c.card.Shown(), nil)
    T.deepEq(c.errors, {})
  end)

  T.it("asks for nothing while it is closed", function()
    local c = client({ {} })
    local real, asked = c.ns.Living.View, 0
    c.card.Open(1)
    c.card.Close()
    c.ns.Living.View = function()
      asked = asked + 1
      return real()
    end
    c.ns.bus:Emit("LIVING_CHANGED")
    pass(c, 3)
    T.eq(asked, 0)
    c.card.Open(1)
    asked = 0
    pass(c, 3)
    T.eq(asked, 3, "and once a second while it is open")
  end)
end)

-- Every text of the card, the words of its buttons, and the tooltip of each of its frames.
local function reads(c)
  local all = texts(c)
  for _, frame in ipairs(c.frames) do
    if frame:GetObjectType() == "Button" and frame:IsVisible() and rawget(frame, "__text") then all[#all + 1] = frame:GetText() end
    if frame:IsVisible() and frame:GetScript("OnEnter") then all[#all + 1] = table.concat(tip(c, frame) or {}, " ") end
  end
  return all
end

T.describe("Hidden traits", function()
  -- Two fish that look alike, but for what is hidden (gdd.md:300: "Hidden traits, carriers included, never count toward
  -- quality"). Only Glimmer an hour may tell of Bounty. In the Reserve there is none, so the two cards must read the same to
  -- the last letter.
  T.it("change no text, no tooltip and no menu of the card", function()
    local dull = { mark = { "none", "Starlit" } }
    local rich = { growth1 = { "3", "3" }, growth2 = { "2", "3" }, growth3 = { "3", "1" }, bounty1 = { "2", "2" }, bounty2 = { "2", "2" },
      hardiness = { "Delicate", "Delicate" }, temperament = { "Curious", "Ornery" }, sheen = { "Plain", "Ghost" },
      mark = { "m2", "Starlit" }, fertility = { "2", "2" }, tempo = { "2", "2" }, water = { "salt", "twilight" } }
    local read = {}
    for i, genes in ipairs({ dull, rich }) do
      local c = client({ { w = 81, genes = genes }, { w = 82, genes = genes }, { w = 83, genes = genes }, { w = 84, genes = genes },
        { at = "reserve", genes = genes } })
      c.card.Open(5)
      read[i] = reads(c)
      press(c, "Swap in?")
      for _, entry in ipairs(c.ctl.menu().entries) do read[i][#read[i] + 1] = entry.text end
    end
    T.truthy(#read[1] > 30, "all of the card")
    T.deepEq(read[2], read[1])
  end)

  -- The gdd's own rule, as living-barrel.md section 3 has it. gdd.md:300: they "change only production (Bounty) and breeding,
  -- which the card shows in Glimmer per hour". gdd.md:418: "carriers glint at night". K8: a yield of 0.9 to 1.3, here on 30 an hour.
  T.it("are told on the card of a fish on display by two things alone: its Glimmer an hour, and a carrier's glint at night", function()
    local plain, hardy, glint = {}, { hardiness = { "Hardy", "Hardy" } }, "? Hidden > A glint at night"
    local pairsOf = { { plain, { growth1 = { "3", "3" } } }, { plain, { growth2 = { "0", "3" } } }, { plain, { growth3 = { "3", "3" } } },
      { plain, { bounty1 = { "2", "2" } }, "30 > 33" }, { plain, { bounty2 = { "2", "2" } }, "30 > 36" },
      { hardy, { hardiness = { "Hardy", "Delicate" } } }, { plain, { temperament = { "Curious", "Ornery" } } },
      { plain, { sheen = { "Plain", "Ghost" } } }, { plain, { mark = { "none", "Starlit" } }, glint },
      { plain, { mark = { "m2", "Starlit" } }, glint }, { plain, { fertility = { "2", "2" } } }, { plain, { tempo = { "2", "2" } } },
      { plain, { water = { "salt", "twilight" } } } }
    local fish = {}
    for i, two in ipairs(pairsOf) do fish[2 * i - 1], fish[2 * i] = { genes = two[1] }, { genes = two[2] } end
    local c = client(fish)
    local function card(id)
      c.card.Open(id)
      return reads(c)
    end
    for i, two in ipairs(pairsOf) do
      local one, other, differs = card(2 * i - 1), card(2 * i), {}
      T.eq(#other, #one)
      for line, says in ipairs(other) do
        if says ~= one[line] then differs[#differs + 1] = one[line] .. " > " .. says end
      end
      T.deepEq(differs, { two[3] }, "the hidden " .. next(two[2]))
    end
  end)
end)

T.describe("A login", function()
  -- The whole addon: a first catch, its toast, a click on it, and the card beside the real tank window.
  T.it("a click on the toast of a new species opens its card, and a release from there is in the save", function()
    local env, ctl = W.new()
    ctl.serverTime, ctl.zone.map = NOW, ELWYNN
    ctl.api("IsInInstance", function() return false, "none" end)
    local frames, create = {}, env.CreateFrame
    env.CreateFrame = function(...)
      frames[#frames + 1] = create(...)
      return frames[#frames]
    end
    local ns = W.boot(env)
    ns.TankWindow:Show()
    ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 1, name = "Raw Brilliant Smallfish", quality = 1, mapID = ELWYNN })
    local toast
    for _, frame in ipairs(frames) do
      if frame:GetObjectType() == "Button" and frame:IsVisible() and rawget(frame, "__strata") == "HIGH" then toast = frame end
    end
    toast:GetScript("OnClick")(toast, "LeftButton")
    T.eq(ns.ResidentCard.Shown(), 1)
    T.eq(anchor({ ns = ns }, env.AzerothAquariumResidentCard), "TOPLEFT tank TOPRIGHT 8 0")
    for _, frame in ipairs(frames) do
      if frame:IsVisible() and rawget(frame, "__text") == "Release" then frame:Click() end
    end
    ctl.popup(1)
    T.eq(ns.ResidentCard.Shown(), nil)
    T.eq(env.AzerothAquariumDB.aquarium.residents[1], nil)
    T.eq(env.AzerothAquariumDB.aquarium.released[1].id, 1)
    T.deepEq(ctl.errors, {})
  end)
end)
