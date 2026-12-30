-- UI/Roster: every fish of the one tank (docs/design/owner-forks.md#decided-tank-scope-2026-12-01), the Reserve's and the released
-- ones included, which no other window shows. It is read as the player reads it, line by line from the top, on the real
-- ns.Living and ns.Game over a save written by hand (docs/design/living-barrel.md section 1). Stub-verified only: how it looks
-- is for ui-style.md section 9. In citations UI/ is Blizzard's Forever source, as in tests/stubs/wow_env.lua.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local SMALLFISH, MACKEREL = 6291, 6303 -- Raw Brilliant Smallfish and Raw Slitherskin Mackerel, both tier I
local SOUND, HEFTY, LUNKER = 3, 4, 7
local NOW, HOUR = 1795000000, 3600 -- the server's time

-- Where a region lies on the panel, worked out from its anchors as the client does: left, right, bottom and top, from the panel's top
-- left corner. The stub lays nothing out. [I] A letter's size is a rough guess for each font, and a W is twice as wide.
local PANEL = "AzerothAquariumRoster"
local LETTER = { GameFontNormal = { 6.5, 12 }, GameFontHighlight = { 6.5, 12 }, FriendsFont_Normal = { 6.5, 12 },
  FriendsFont_Small = { 5.5, 10 } }
local SIDES = { LEFT = { "left" }, RIGHT = { "right" }, TOP = { nil, "top" }, BOTTOM = { nil, "bottom" }, CENTER = {},
  TOPLEFT = { "left", "top" }, TOPRIGHT = { "right", "top" }, BOTTOMLEFT = { "left", "bottom" }, BOTTOMRIGHT = { "right", "bottom" } }
local function sizeOf(region)
  local w, h = region:GetWidth(), region:GetHeight()
  local letter = region:GetObjectType() == "FontString" and LETTER[rawget(region, "__font")]
  if not letter then return w, h end
  local words = region:GetText():gsub("[\128-\191]", "")
  local long = (#words + select(2, words:gsub("W", ""))) * letter[1]
  if w == 0 then return long, letter[2] end
  for _, call in ipairs(region.__calls) do
    if call[1] == "SetWordWrap" and call[2] == false then return w, letter[2] end -- the client cuts it off
  end
  return w, letter[2] * math.ceil(long / w)
end
local known -- while nothing moves (`read`): what was worked out already
local function lies(region)
  if rawget(region, "__name") == PANEL then return 0, region.__w, -region.__h, 0 end
  if known and known[region] then return unpack(known[region]) end
  local at, w, h = {}, sizeOf(region)
  T.truthy(#region.__points > 0, "it has a place")
  for _, p in ipairs(region.__points) do
    local point, to, toPoint, x, y = p[1], region:GetParent(), p[1], 0, 0
    if type(p[2]) == "table" then to, toPoint, x, y = p[2], p[3], p[4] or 0, p[5] or 0 elseif p[2] then x, y = p[2], p[3] end
    local left, right, bottom, top = lies(to)
    if point == "ALL" then return left, right, bottom, top end
    local mine, its = SIDES[point], SIDES[toPoint]
    at[mine[1] or "middle"] = x + (its[1] == "left" and left or its[1] == "right" and right or (left + right) / 2)
    at[mine[2] or "centre"] = y + (its[2] == "top" and top or its[2] == "bottom" and bottom or (bottom + top) / 2)
  end
  local left = at.left or at.right and at.right - w or at.middle - w / 2
  local bottom = at.bottom or at.top and at.top - h or at.centre - h / 2
  local right, top = at.right or left + w, at.top or bottom + h
  if known then known[region] = { left, right, bottom, top } end
  return left, right, bottom, top
end

-- Blizzard's list, as far as the roster uses it. What the client does and this does too (SCROLL's files, but for the pool):
--   it has frames only for the elements that can be seen, wholly or in part, and for none while it has no height (ScrollBoxStride.lua:
--   77-151). [I] Taken here as the worst case: a hidden list has none yet;
--   a frame that is let go is hidden, loses its place and is used again (UI/Blizzard_SharedXMLBase/Pools.lua:519-522);
--   a new data provider lets go of every frame, any other change only of those whose element is gone (ScrollBoxListView.lua:692-764);
--   a frame is filled when all have their places (:416-424);
--   told to, it keeps its offset, or its end when it gets shorter (ScrollBox.lua:154-198, 703-715);
--   a notch of the wheel is twice the first element's height (ScrollController.lua:78-81, 93-100; ScrollBoxListView.lua:646-671).
local SCROLL = "UI/Blizzard_SharedXML/Shared/Scroll/"
local function extents(box)
  local places, y = {}, 0
  for i, element in ipairs(box.__provider) do
    places[i] = { y = y, h = box.__view.extent(i, element) }
    y = y + places[i].h
  end
  return places, y
end
local function update(box, reassigned)
  local places, whole = extents(box)
  local _, _, bottom, top = lies(box)
  local height = box:IsVisible() and top - bottom or 0
  box.__offset = math.max(0, math.min(box.__offset, whole - height))
  local held, frames, new = {}, {}, {}
  for _, frame in ipairs(box.__frames) do
    local i
    for k, element in ipairs(box.__provider) do if element == frame.__element then i = k end end
    if not reassigned and i and places[i].y < box.__offset + height and places[i].y + places[i].h > box.__offset then
      held[i] = frame
    else
      frame:Hide()
      frame:ClearAllPoints()
      box.__pool[#box.__pool + 1] = frame
    end
  end
  for i, element in ipairs(box.__provider) do
    if places[i].y < box.__offset + height and places[i].y + places[i].h > box.__offset then
      local frame = held[i] or table.remove(box.__pool) or box.__create("Frame", nil, box.__target)
      if not held[i] then new[#new + 1] = frame end
      frame.__element = element
      frame:ClearAllPoints()
      frame:SetPoint("TOPLEFT", box.__target, "TOPLEFT", 0, -places[i].y)
      frame:SetPoint("TOPRIGHT", box.__target, "TOPRIGHT", 0, -places[i].y)
      frame:SetHeight(places[i].h)
      frame:Show()
      frames[#frames + 1] = frame
    end
  end
  box.__frames = frames
  box.__target:ClearAllPoints()
  box.__target:SetPoint("TOPLEFT", box, "TOPLEFT", 0, box.__offset)
  box.__target:SetPoint("TOPRIGHT", box, "TOPRIGHT", 0, box.__offset)
  local bar = box.__bar
  bar.Back.on, bar.Forward.on, bar.Track.Thumb.on = box.__offset > 0, box.__offset < whole - height, whole > height
  bar.Track.Thumb:SetShown(whole > height)
  for _, frame in ipairs(new) do box.__view.fill(frame, frame.__element) end
end
W.addTemplate("WowScrollBoxList", { source = SCROLL .. "ScrollTemplates.xml:4-10; ScrollBox.lua; ScrollBox.xml:29-65",
  methods = {
    SetDataProvider = function(self, provider, retain)
      self.__provider = provider
      update(self, true)
      if not retain then
        self.__offset = 0
        update(self)
      end
    end,
    ForEachFrame = function(self, func)
      for _, frame in ipairs(self.__frames) do
        if func(frame, frame.__element) then return end -- a true answer ends it (ScrollBoxListView.lua:150-159)
      end
    end,
  },
  children = function(frame, _, make)
    frame.__target, frame.__frames, frame.__pool, frame.__offset = make("Frame", nil, frame), {}, {}, 0
    frame:SetScript("OnMouseWheel", function(self, delta)
      self.__offset = self.__offset - delta * 2 * extents(self)[1].h
      update(self)
    end)
  end })
-- Its bar: two arrows and a thumb, which are EventButtons. An arrow at its end of the list is off, and the thumb is off and hidden
-- when there is nothing to scroll (ScrollBar.lua:225-265). Pressed, one that is on tells whoever asked, and then plays its own
-- sound, which knows nothing of our mute (UI/Blizzard_SharedXML/Shared/Frame/EventButton.lua:14-34). While one is held the bar
-- scrolls at each OnUpdate, until the left button is let go over it, or until UnregisterUpdate (ScrollBar.lua:35-40, 296-347,
-- 392-428). A hidden one never hears of that.
W.addTemplate("MinimalScrollBar", { source = SCROLL .. "MinimalScrollBar.xml:15-160",
  methods = { UnregisterUpdate = function(self) self:SetScript("OnUpdate", nil) end },
  children = function(frame, _, make, env)
    frame:SetSize(8, 560)
    local function button(parent, kit)
      local b, told = make("Button", nil, parent), { OnMouseDown = {}, OnMouseUp = {} }
      b.mouseDownSoundKitID = kit
      function b.RegisterCallback(_, event, func, owner) told[event][owner] = func end -- one for each owner
      function b.OnMouseDown_Intrinsic(_, mouse)
        if not b.on then return end
        for owner, func in pairs(told.OnMouseDown) do func(owner, mouse) end
        if rawget(b, "mouseDownSoundKitID") then env.PlaySound(b.mouseDownSoundKitID) end
      end
      function b.OnMouseUp_Intrinsic(_, mouse)
        for owner, func in pairs(told.OnMouseUp) do func(owner, mouse) end
      end
      b:RegisterCallback("OnMouseDown", function(_, mouse)
        if mouse ~= "LeftButton" and parent ~= frame then return end -- the thumb asks which button, the arrows do not
        frame:SetScript("OnUpdate", function() end)
      end, frame)
      b:RegisterCallback("OnMouseUp", function(_, mouse)
        if mouse == "LeftButton" then frame:UnregisterUpdate() end
      end, frame)
      return b
    end
    frame.Track = make("Frame", nil, frame)
    frame.Track.Thumb, frame.Back, frame.Forward = button(frame.Track, 1115), button(frame, 229883), button(frame, 229883)
  end })

-- What the roster uses of the addon, in the TOC's order. The whole addon takes 30 ms to load, and each test wants a client of its
-- own; "A login" at the end runs the whole.
local FILES = {}
for _, path in ipairs({ "Core/Init", "Core/Util", "Core/EventBus", "Core/Clock", "Core/Log", "Sim/Genetics", "Sim/Rolls",
  "Sim/Classify", "Sim/Pity", "Sim/Resident", "Sim/CatchRoll", "Sim/Codex", "Sim/KeepRule", "Sim/Aquarium", "Sim/Care",
  "Sim/Rested", "Sim/Production", "Sim/Motes", "Sim/Keeper", "Sim/Game",
  "Sim/Bank", "Sim/Offers", "Sim/Talents", "Sim/Orders", "Sim/Pantry", "Sim/Companions", "Sim/Collections", "Sim/Decor",
  "Sim/Stall", "Sim/Feats", "Sim/Path", "Data/Constants", "Data/Catalog", "Data/Genes",
  "Data/Species", "Data/Pages", "Data/KeeperPath", "Data/Talents", "Data/Decor", "Adapters/WoWEnv", "Adapters/Living", "UI/Kit", "UI/Roster" }) do
  FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path .. ".lua"))
end

-- A client that is logged in on a tank with these fish. Their ids are 1, 2, 3 ... in this order. Each is a saved record
-- (living-barrel.md section 1), a fed, Sound, Common smallfish on display unless it says otherwise. opts:
--   frame    Brookwater's level, 1 to 5, which holds 4, 6, 8, 10 or 12 fish (1)
--   slots    the Reserve's places (10)
--   lacks    names of templates and atlases that the client says it does not have
--   silent   the client cannot say which templates it has
--   tank     true: the tank window is open. "watch": it is the Watch view
-- c.errors lists the texts of Blizzard's red error line, c.sounds the sounds played, c.presence what was told to ns.Away,
-- c.opened the cards opened.
local function client(fish, opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, strings = {}, frames = {}, textures = {}, errors = {}, sounds = {}, presence = {}, opened = {} }
  ctl.serverTime = NOW
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if not lacks[name] then return {} end end)
  ctl.api("C_Texture.GetAtlasInfo", function(name) if not lacks[name] then return {} end end)
  env.UIErrorsFrame = { AddExternalErrorMessage = function(self, text)
    T.eq(self, env.UIErrorsFrame)
    T.eq(type(text), "string")
    c.errors[#c.errors + 1] = text
  end }
  local create, kids = env.CreateFrame, {}
  function env.CreateFrame(ftype, name, parent, template)
    if lacks[template] then error("CreateFrame: the client has no template " .. template, 2) end
    local frame = create(ftype, name, parent, template)
    c.frames[#c.frames + 1] = frame
    rawset(frame, "__template", template)
    if template == "WowScrollBoxList" then rawset(frame, "__create", env.CreateFrame) end
    -- The client hides with a frame all that is on it, OnHide and a half-done click included; the stub only the frame itself.
    kids[frame] = {}
    if kids[parent] then table.insert(kids[parent], frame) end
    local hide = frame.Hide
    rawset(frame, "Hide", function(self)
      local with = self:IsVisible() and { self } or {}
      for _, other in ipairs(with) do -- it grows on the way
        for _, kid in ipairs(kids[other]) do if kid:IsShown() then with[#with + 1] = kid end end
      end
      hide(self)
      for i = 2, #with do if with[i]:GetScript("OnHide") then with[i]:GetScript("OnHide")(with[i]) end end
      if c.pressed and not c.pressed:IsVisible() then c.pressed = nil end
    end)
    local makeString, makeTexture = frame.CreateFontString, frame.CreateTexture
    rawset(frame, "CreateFontString", function(self, sname, layer, font)
      local s = makeString(self, sname, layer, font)
      c.strings[#c.strings + 1] = s
      rawset(s, "__font", font)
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
  -- ScrollUtil.lua:137-139, ScrollBoxLinearView.lua:107-110, 246-248, ScrollBoxListView.lua:496-507, UI/Blizzard_SharedXML/
  -- DataProvider.lua:277-281.
  env.ScrollUtil = { InitScrollBoxListWithScrollBar = function(box, bar, view)
    T.eq(bar.__template, "MinimalScrollBar")
    box.__view, box.__bar = view, bar
  end }
  env.CreateScrollBoxListLinearView = function()
    return { SetElementInitializer = function(view, frameType, fill)
      T.eq(frameType, "Frame")
      view.fill = fill
    end, SetElementExtentCalculator = function(view, extent) view.extent = extent end }
  end
  env.CreateDataProvider = function(list) return { unpack(list) } end

  if opts.silent then env.C_XMLUtil = nil end

  local ns = {}
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", ns) end
  c.ns = ns
  ns.Away = { Presence = function(kind) c.presence[#c.presence + 1] = kind end }
  ns.ResidentCard = { Open = function(id) c.opened[#c.opened + 1] = id end }
  ns.TankWindow = { IsWatching = function() return opts.tank == "watch" end }
  ns.TankWindow.frame = create("Frame", "TestTank", env.UIParent)
  ns.TankWindow.frame:SetShown(opts.tank ~= nil)
  ns.tank = { Sync = function() end }
  ns.bus = ns.EventBus.new(function(err) error(err, 0) end)

  local db = ns.Game.newState()
  db.seed, db.settings = 1, { sound = true, popups = true, keep = { mode = "rule" } }
  db.keeper.level = 2 -- where naming begins
  db.aquarium.reserve.slots, db.aquarium.chambers.brook.level = opts.slots or 10, opts.frame or 1
  for id, over in ipairs(fish) do
    local r = { item = SMALLFISH, at = "brook", grade = SOUND, w = 88, q = 1, traits = ns.Genetics.serialize(ns.Genes.defs, {
      growth1 = { "0", "0" }, growth2 = { "0", "0" }, growth3 = { "0", "0" }, bounty1 = { "1", "1" }, bounty2 = { "0", "0" },
      hardiness = { "Delicate", "Delicate" }, temperament = { "Curious", "Curious" }, sheen = { "Plain", "Plain" },
      mark = { "none", "none" }, fertility = { "0", "0" }, tempo = { "0", "0" }, water = { "fresh", "fresh" } }), stage = 3,
      careSec = 0, fedUntil = 1200, makeUntil = 0, acc = 0, flags = 0, origin = { map = 1429, ts = NOW - 60, n = id, who = 8007 } }
    for key, value in pairs(over) do r[key] = value end
    db.aquarium.residents[id], db.aquarium.nextId = r, id + 1
  end
  c.db, ns.db, ns.dbReport, env.AzerothAquariumDB = db, db, {}, db
  ns.Living.Start()
  for _, name in ipairs(ns.moduleOrder) do
    local module = ns.modules[name]
    if module.OnAddonLoaded then module:OnAddonLoaded() end
  end
  c.roster = ns.Roster
  return c
end

local function panel(c) return rawget(c.env, PANEL) end

-- The list's own frame: the one that hears the wheel.
local function list(c)
  for _, frame in ipairs(c.frames) do if frame:IsVisible() and frame:GetScript("OnMouseWheel") then return frame end end
end

-- The line of the list that a region belongs to, or nil for one that is not on the list.
local function lineOf(c, region)
  local ground = list(c)
  ground = rawget(ground, "__target") or ground
  while region and rawget(region, "__parent") ~= ground do region = rawget(region, "__parent") end
  return region
end

-- What a texture wears now, an atlas or a file, or nil while it cannot be seen.
local function wears(t)
  if not t:IsVisible() then return nil end
  for i = #t.__calls, 1, -1 do if t.__calls[i][1] == "SetAtlas" then return t.__calls[i][2] end end
  return rawget(t, "__texture")
end

-- What the list says, line by line from the top: "Raw Brilliant Smallfish | Sound · 0.88 lb (rolled) | Common | (content)". In a
-- line, what is on its art comes first, from the top down, and then what is beside it. The face of a mood is in parentheses, and
-- the text of a button in brackets.
local FACES = { ["UI-PetHappiness"] = "(content)", ["UI-PetNeutral"] = "(peckish)", ["UI-PetMad"] = "(sulking)" }
local function read(c)
  local lines, byFrame = {}, {}
  known = {}
  local function add(region, text)
    local frame = lineOf(c, region)
    if not frame or not region:IsVisible() or not text or text == "" then return end
    if not byFrame[frame] then
      local _, _, _, top = lies(frame)
      byFrame[frame] = { top = top, says = {} }
      lines[#lines + 1] = byFrame[frame]
    end
    local left, _, _, top = lies(region)
    table.insert(byFrame[frame].says, { text = text, left = left, top = top, beside = left > 209 })
  end
  for _, s in ipairs(c.strings) do
    if s:GetParent():GetObjectType() ~= "Button" or not rawget(s:GetParent(), "__text") then add(s, rawget(s, "__text")) end
  end
  for _, frame in ipairs(c.frames) do
    local label = frame:GetObjectType() == "Button" and rawget(frame, "__text")
    if label and label ~= "" then add(frame, "[" .. label .. "]") end
  end
  for _, t in ipairs(c.textures) do add(t, FACES[wears(t)]) end
  table.sort(lines, function(a, b) return a.top > b.top end)
  for i, line in ipairs(lines) do
    table.sort(line.says, function(a, b)
      if a.beside ~= b.beside then return b.beside end
      if a.top ~= b.top then return a.top > b.top end
      return a.left < b.left
    end)
    for k, word in ipairs(line.says) do line.says[k] = word.text end
    lines[i] = table.concat(line.says, " | ")
  end
  known = nil
  return lines
end

-- The row of a fish as `client` makes it, in the Reserve and on display.
local PLAIN = "Raw Brilliant Smallfish | Sound · 0.88 lb (rolled) | Common"
local HAPPY = PLAIN .. " | (content)"

-- The frame that says this: the button of a row, by its name, or a head, by its label.
local function row(c, name)
  for _, s in ipairs(c.strings) do if rawget(s, "__text") == name and s:IsVisible() then return s:GetParent() end end
end

-- Turns the wheel over the list: down for a negative delta, as in the client. A frame of ours hears it only when told to.
local function wheel(c, delta)
  local ground = list(c)
  local hears = rawget(ground, "__template") ~= nil
  for _, call in ipairs(ground.__calls) do if call[1] == "EnableMouseWheel" then hears = call[2] end end
  T.eq(hears, true, "it hears the wheel")
  ground:GetScript("OnMouseWheel")(ground, delta)
end

-- The texture that wears this in the row of this name, or nil.
local function art(c, name, wanted)
  local line = lineOf(c, row(c, name))
  for _, t in ipairs(c.textures) do if lineOf(c, t) == line and wears(t) == wanted then return t end end
end

-- What our tooltip says with the mouse over a frame: { "title: text", "error: text", ... }, or nil when none comes up.
local KINDS = { GameTooltip_SetTitle = "title: ", GameTooltip_AddNormalLine = "normal: ", GameTooltip_AddErrorLine = "error: " }
local function says(c)
  local tooltip, words = rawget(c.env, "AzerothAquariumTooltip"), {}
  if not tooltip or not tooltip:IsShown() then return nil end
  for _, call in ipairs(tooltip.__calls) do
    if call[1] == "SetOwner" then words = {} elseif KINDS[call[1]] then words[#words + 1] = KINDS[call[1]] .. call[2]
    elseif call[1]:find("^GameTooltip_") or call[1]:find("^Add") or call[1] == "SetText" then
      error("the tooltip says more than this test reads: " .. call[1], 2)
    end
  end
  return words
end
local function tip(c, frame)
  frame:GetScript("OnEnter")(frame)
  return says(c)
end

-- The mouse on a frame. A click counts when the frame could be seen from the press to the release (`client` lets go of it else).
local function feels(frame)
  local mouse = true
  for _, call in ipairs(frame.__calls) do if call[1] == "EnableMouse" then mouse = call[2] end end
  return mouse and frame:IsVisible()
end
local function press(c, frame)
  T.eq(feels(frame), true, "it feels the mouse")
  c.pressed = frame
end
local function letGo(c)
  local frame = c.pressed
  c.pressed = nil
  if frame then frame:GetScript("OnClick")(frame, "LeftButton", false) end
end
local function click(c, frame)
  press(c, frame)
  letGo(c)
end

-- Draws frames for this many seconds, four a second.
local function pass(c, seconds)
  for _ = 1, seconds * 4 do
    for _, frame in ipairs(c.frames) do
      local step = frame:IsVisible() and frame:GetScript("OnUpdate")
      if step then step(frame, 0.25) end
    end
  end
end

-- Where the residents with these ids live: "brook reserve -".
local function places(c, ...)
  local words = {}
  for i, id in ipairs({ ... }) do
    local r = c.db.aquarium.residents[id]
    words[i] = r and r.at or "-"
  end
  return table.concat(words, " ")
end

-- 12 on display, 8 in the Reserve and 2 released: Fish 1 to Fish 12 and 13 to 20 by their ids, then two mackerels.
local function crowd(lacks)
  local fish = {}
  for i = 1, 22 do
    fish[i] = { name = "Fish " .. i, item = i > 20 and MACKEREL or SMALLFISH, at = i > 12 and "reserve" or "brook" }
  end
  local c = client(fish, { lacks = lacks, frame = 5 })
  c.ns.Living.Release(21)
  c.ns.Living.Release(22)
  c.roster.Show()
  return c
end

-- The two kinds of list: Blizzard's own, and the page of a client without it.
local LISTS = { ["Blizzard's list"] = {}, ["a page"] = { "WowScrollBoxList" } }
local function inEach(name, test)
  for which, lacks in pairs(LISTS) do T.it(name .. " (" .. which .. ")", function() test(lacks) end) end
end

T.describe("The list", function()
  inEach("shows the tank and the Reserve, each under its head with its count", function(lacks)
    local c = client({ {}, { item = MACKEREL, grade = HEFTY, w = 124 }, { at = "reserve" }, {}, { grade = LUNKER, name = "Bubbles" },
      { at = "reserve", name = "Finn" }, { at = "reserve" } }, { lacks = lacks })
    c.roster.Show()
    T.eq(panel(c):IsShown(), true)
    T.eq(rawget(list(c), "__template"), #lacks == 0 and "WowScrollBoxList" or nil, "Blizzard's own where the client has it")
    T.eq(panel(c):GetTitleText():GetText(), "Residents")
    T.deepEq(read(c), { "In the tank | 4/4", HAPPY, "Raw Slitherskin Mackerel | Hefty · 1.24 lb (rolled) | Common | (content)",
      HAPPY, "Bubbles | Lunker · 0.88 lb (rolled) | Epic | (content)", "Reserve | 3/10", PLAIN, "Finn | Sound · 0.88 lb (rolled) | Common", PLAIN })
  end)

  inEach("of an empty tank is its two heads", function(lacks)
    local c = client({}, { lacks = lacks })
    c.roster.Show()
    T.deepEq(read(c), { "In the tank | 0/4", "Reserve | 0/10" })
    wheel(c, -1)
    wheel(c, 1)
    T.deepEq(read(c), { "In the tank | 0/4", "Reserve | 0/10" })
  end)

  -- The bar is nothing without the list, nor the list without it.
  T.it("is a page as well on a client that lacks only the bar", function()
    local c = client({ {} }, { lacks = { "MinimalScrollBar" } })
    c.roster.Show()
    T.deepEq(read(c), { "In the tank | 1/4", HAPPY, "Reserve | 0/10" })
  end)

  T.it("is a page as well on a client that cannot say what it lacks", function()
    for _, lacks in ipairs({ "WowScrollBoxList", "MinimalScrollBar" }) do
      local c = client({ {} }, { lacks = { lacks }, silent = true })
      c.roster.Show()
      T.deepEq(read(c), { "In the tank | 1/4", HAPPY, "Reserve | 0/10" }, lacks)
    end
  end)

  -- 12 on display and 10 in the Reserve: Fish 1 to Fish 22, by their ids.
  inEach("scrolls to its last fish and back, and no further", function(lacks)
    local fish = {}
    for i = 1, 22 do fish[i] = { name = "Fish " .. i, at = i % 2 == 0 and i <= 20 and "reserve" or "brook" } end
    local c = client(fish, { lacks = lacks, frame = 5 })
    c.roster.Show()
    local seen, first = {}, table.concat(read(c), "\n")
    local last
    local _, _, floor, ceiling = lies(list(c))
    repeat -- until a notch changes nothing
      last = read(c)
      T.truthy(#last >= 8, "a full page")
      for _, line in ipairs(last) do
        local name = line:match("^Fish %d+")
        if name then
          seen[name] = true
          local _, _, bottom, top = lies(lineOf(c, row(c, name)))
          T.truthy(top > floor and bottom < ceiling, name .. " in the list")
        end
      end
      wheel(c, -1)
    until table.concat(read(c)) == table.concat(last)
    for i = 1, 22 do T.truthy(seen["Fish " .. i], "Fish " .. i .. " was seen") end
    T.eq(last[#last], "Fish 20 | Sound · 0.88 lb (rolled) | Common")
    local _, _, bottom = lies(lineOf(c, row(c, "Fish 20")))
    T.truthy(bottom >= floor, "the whole of the last one")
    for _ = 1, 30 do wheel(c, 1) end
    T.eq(table.concat(read(c), "\n"), first)
  end)
end)

T.describe("A row", function()
  T.it("has the fish's picture in the border of its quality, and its name in that colour", function()
    local c = client({ { item = MACKEREL, grade = LUNKER }, {} })
    c.roster.Show()
    T.truthy(art(c, "Raw Slitherskin Mackerel", 133910))
    T.truthy(art(c, "Raw Slitherskin Mackerel", "auctionhouse-itemicon-border-purple"))
    T.truthy(art(c, "Raw Brilliant Smallfish", 133894))
    T.truthy(art(c, "Raw Brilliant Smallfish", "auctionhouse-itemicon-border-white"))
    local colours = {}
    for _, s in ipairs(c.strings) do
      local call = s:IsVisible() and s.__calls[#s.__calls]
      if call and call[1] == "SetTextColor" then colours[s:GetText()] = { call[2], call[3], call[4] } end
    end
    T.deepEq(colours, { ["Raw Slitherskin Mackerel"] = { 163 / 255, 53 / 255, 238 / 255 }, ["Raw Brilliant Smallfish"] = { 1, 1, 1 } })
  end)

  T.it("wears the art of Blizzard's own lists, and an older one of its where the client lacks that", function()
    for _, lacks in ipairs({ {}, { "PetList-ButtonBackground", "PetList-ButtonHighlight" } }) do
      local c = client({ {} }, { lacks = lacks })
      c.roster.Show()
      local button = row(c, "Raw Brilliant Smallfish")
      T.eq(button:GetWidth(), 209)
      T.eq(button:GetHeight(), 46)
      local ground = art(c, "Raw Brilliant Smallfish", #lacks == 0 and "PetList-ButtonBackground" or "Interface\\FrameGeneral\\UI-Background-Marble")
      T.eq(ground.__layer, "BACKGROUND")
      T.deepEq({ lies(ground) }, { lies(button) })
      local highlight
      for _, call in ipairs(button.__calls) do if call[1]:find("^SetHighlight") then highlight = call end end
      T.deepEq(highlight, #lacks == 0 and { "SetHighlightAtlas", "PetList-ButtonHighlight" }
        or { "SetHighlightTexture", "Interface\\QUESTFRAME\\UI-QuestLogTitleHighlight", "ADD" })
    end
  end)

  -- gdd.md:317-320: a fish is Content for 120 played minutes after a meal, Peckish for the next 60, and then it sulks.
  T.it("of a fish on display has the face of its mood, and none in the Reserve", function()
    local c = client({ { name = "Fed" }, { name = "Hungry", fedUntil = 0 }, { name = "Dormant", at = "reserve" } })
    c.roster.Show()
    T.deepEq(tip(c, art(c, "Fed", "UI-PetHappiness"):GetParent()), { "title: Content", "normal: 20 min left" })
    T.deepEq(tip(c, art(c, "Hungry", "UI-PetNeutral"):GetParent()), { "title: Peckish", "normal: 1 h left" })
    for face in pairs(FACES) do T.eq(art(c, "Dormant", face), nil) end
  end)
end)

T.describe("A click on a row", function()
  inEach("opens the card of its fish, wherever it lives, and tells that the player is there", function(lacks)
    local c = client({ { name = "Ann" }, { name = "Bob", at = "reserve" }, { name = "Cid" } }, { lacks = lacks })
    c.roster.Show()
    c.sounds = {}
    click(c, row(c, "Cid"))
    T.deepEq(c.opened, { 3 })
    T.deepEq(c.sounds, { 1115 })
    T.deepEq(c.presence, { "click" })
    T.eq(panel(c):IsShown(), true, "the list stays")
    click(c, row(c, "Bob"))
    click(c, row(c, "Ann"))
    T.deepEq(c.opened, { 3, 2, 1 })
  end)
end)

T.describe("The released", function()
  -- K60 (gdd.md:239): a released fish can come back for 24 hours.
  inEach("have a group of their own while there are any, each with the time it has left", function(lacks)
    local c = client({ {}, { at = "reserve", grade = HEFTY, w = 124 }, {}, { at = "reserve" } }, { lacks = lacks })
    c.ns.Living.Release(3)
    c.ctl.serverTime = NOW + 90 * 60
    c.ns.Living.Release(2)
    c.ctl.serverTime = NOW + 2 * HOUR - 1
    c.roster.Show()
    T.deepEq(read(c), { "In the tank | 1/4", HAPPY, "Reserve | 1/10", PLAIN, "Released | 2",
      "Raw Brilliant Smallfish | Hefty · 1.24 lb (rolled) | Released: 23 h left | Common | [Bring back]",
      "Raw Brilliant Smallfish | Sound · 0.88 lb (rolled) | Released: 22 h left | Common | [Bring back]" })
  end)

  -- The question before a release calls the fish by that name, and says that this list can bring it back.
  T.it("keep the names the player gave them", function()
    local c = client({ { name = "Ann" }, {} })
    c.ns.Living.Release(1)
    c.ns.Living.Release(2)
    c.roster.Show()
    local lines = read(c)
    T.eq(lines[4], "Ann | Sound · 0.88 lb (rolled) | Released: 24 h left | Common | [Bring back]")
    T.eq(lines[5], "Raw Brilliant Smallfish | Sound · 0.88 lb (rolled) | Released: 24 h left | Common | [Bring back]")
  end)

  -- The button of the first released fish of this name.
  local function back(c, name)
    local found, highest
    for _, frame in ipairs(c.frames) do
      if frame:IsVisible() and rawget(frame, "__text") == "Bring back" then
        local line = lineOf(c, frame)
        local _, _, _, top = lies(line)
        for _, s in ipairs(c.strings) do
          if s:IsVisible() and rawget(s, "__text") == name and lineOf(c, s) == line and top > (highest or -999) then found, highest = frame, top end
        end
      end
    end
    return found
  end

  -- Two of a kind, so that the wrong one would show.
  inEach("come back at a click on the button, each at its own", function(lacks)
    local c = client({ { name = "Ann" }, { item = MACKEREL }, {}, { at = "reserve" } }, { lacks = lacks })
    for id = 2, 4 do c.ns.Living.Release(id) end
    c.roster.Show()
    c.sounds = {}
    click(c, back(c, "Raw Slitherskin Mackerel"))
    T.eq(places(c, 1, 2, 3, 4), "brook brook - -")
    T.deepEq(c.sounds, { 852 })
    T.deepEq(c.presence, { "click" })
    T.deepEq(c.errors, {})
    T.deepEq(c.opened, {})
    local lines = read(c)
    T.eq(lines[1], "In the tank | 2/4")
    T.eq(lines[3], "Raw Slitherskin Mackerel | Sound · 0.88 lb (rolled) | Common | (content)")
    T.eq(lines[5], "Released | 2")
    click(c, back(c, "Raw Brilliant Smallfish"))
    T.eq(places(c, 1, 2, 3, 4), "brook brook brook -", "the first of the two")
    click(c, back(c, "Raw Brilliant Smallfish"))
    T.eq(places(c, 1, 2, 3, 4), "brook brook brook reserve")
    T.deepEq(read(c), { "In the tank | 3/4", "Ann | Sound · 0.88 lb (rolled) | Common | (content)", lines[3], HAPPY, "Reserve | 1/10", PLAIN })
  end)

  -- No fish makes way for it (living-barrel.md section 4), and its 24 hours go on.
  inEach("without a free place anywhere stay, and the button says why until there is one", function(lacks)
    local c = client({ {}, {}, {}, {}, { at = "reserve" }, { at = "reserve", item = MACKEREL } }, { lacks = lacks, slots = 1 })
    c.db.aquarium.reserve.slots = 2
    c.ns.Living.Release(6)
    c.db.aquarium.reserve.slots = 1
    c.roster.Show()
    local button = back(c, "Raw Slitherskin Mackerel")
    T.eq(button:IsEnabled(), false)
    T.deepEq(tip(c, button), { "error: Make room first" })
    T.eq(places(c, 6), "-")
    c.ns.Living.Release(1)
    button = back(c, "Raw Slitherskin Mackerel")
    T.eq(button:IsEnabled(), true)
    T.eq(tip(c, button), nil)
    click(c, button)
    T.eq(places(c, 1, 6), "- brook")
    T.eq(back(c, "Raw Brilliant Smallfish"):IsEnabled(), false, "and now for the other")
  end)

  T.it("have room as soon as one of the two places has", function()
    for _, over in ipairs({ { frame = 1, slots = 1 }, { frame = 2, slots = 0 } }) do
      local c = client({ {}, {}, {}, {}, { item = MACKEREL } }, { frame = 2, slots = 10 })
      c.ns.Living.Release(5)
      c.db.aquarium.chambers.brook.level, c.db.aquarium.reserve.slots = over.frame, over.slots
      c.roster.Show()
      T.eq(back(c, "Raw Slitherskin Mackerel"):IsEnabled(), true)
      click(c, back(c, "Raw Slitherskin Mackerel"))
      T.eq(places(c, 5), over.slots == 0 and "brook" or "reserve")
    end
  end)

  -- K60's 24 hours are server time, which goes on without a LIVING_CHANGED while the tank is paused.
  inEach("count their time down, and are gone after 24 hours", function(lacks)
    local c = client({ {}, { item = MACKEREL } }, { lacks = lacks })
    c.ns.Living.Release(2)
    c.roster.Show()
    local function left() return read(c)[5] end
    local ROW = "Raw Slitherskin Mackerel | Sound · 0.88 lb (rolled) | Released: %s left | Common | [Bring back]"
    T.eq(left(), ROW:format("24 h"))
    c.ctl.serverTime = NOW + 24 * HOUR - 90
    pass(c, 1)
    T.eq(left(), ROW:format("1 min"))
    c.ctl.serverTime = NOW + 24 * HOUR
    pass(c, 1)
    T.deepEq(read(c), { "In the tank | 1/4", HAPPY, "Reserve | 0/10" })
    T.eq(places(c, 2), "-")
  end)

  -- The 24 hours can end, or the last place go, between two looks at the clock.
  T.it("that cannot come back any more at the click say why, and the list shows what is true", function()
    local c = client({ {}, { item = MACKEREL } })
    c.ns.Living.Release(2)
    c.roster.Show()
    c.ctl.serverTime = NOW + 24 * HOUR
    click(c, back(c, "Raw Slitherskin Mackerel"))
    T.deepEq(c.errors, { "Its 24 hours are over" })
    T.eq(places(c, 2), "-")
    T.deepEq(read(c), { "In the tank | 1/4", HAPPY, "Reserve | 0/10" })

    c = client({ {}, {}, {}, {}, { item = MACKEREL } }, { frame = 2, slots = 1 })
    c.ns.Living.Release(5)
    c.roster.Show()
    c.db.aquarium.chambers.brook.level, c.db.aquarium.reserve.slots = 1, 0
    local button = back(c, "Raw Slitherskin Mackerel")
    click(c, button)
    T.deepEq(c.errors, { "Make room first" })
    T.eq(back(c, "Raw Slitherskin Mackerel"):IsEnabled(), false, "the fish stays")

    c = client({ {}, { item = MACKEREL } })
    c.ns.Living.Release(2)
    c.roster.Show()
    c.db.aquarium.released = {}
    click(c, back(c, "Raw Slitherskin Mackerel"))
    T.deepEq(c.errors, { "That fish is not here any more" })
    T.deepEq(read(c), { "In the tank | 1/4", HAPPY, "Reserve | 0/10" })
  end)

  -- The card shows residents only.
  inEach("open no card, but a resident does on a line that had a released one", function(lacks)
    local fish = {}
    for i = 1, 12 do fish[i] = { name = "Fish " .. i, at = i > 4 and "reserve" or "brook" } end
    fish[13] = { item = MACKEREL }
    local c = client(fish, { lacks = lacks, frame = 2 })
    c.ns.Living.Release(13)
    c.roster.Show()
    for _ = 1, 9 do wheel(c, -1) end
    local line, again = lineOf(c, row(c, "Raw Slitherskin Mackerel")), false
    T.eq(feels(row(c, "Raw Slitherskin Mackerel")), false)
    for _ = 1, 9 do
      wheel(c, 1)
      for id = 1, 12 do
        local button = row(c, "Fish " .. id)
        if button and lineOf(c, button) == line then
          again = true
          click(c, button)
          T.eq(c.opened[#c.opened], id)
        end
      end
    end
    T.eq(again, true)
  end)
end)

T.describe("The head of the Reserve", function()
  inEach("tells what the Reserve is, and what to do when it is full", function(lacks)
    local c = client({ {}, { at = "reserve" }, { at = "reserve" } }, { lacks = lacks, slots = 3 })
    c.roster.Show()
    T.deepEq(tip(c, row(c, "Reserve")), { "title: Reserve", "normal: Fish here need nothing and make nothing. 3 places." })
    local left, right = lies(row(c, "Reserve"))
    T.truthy(right - left > 250, "on the whole of its line")
    c.ns.Living.Move(1, "reserve")
    local FULL = { "title: Reserve", "normal: Full. Move a fish to the tank to make room." }
    T.deepEq(tip(c, row(c, "Reserve")), FULL)
    pass(c, 1)
    T.deepEq(says(c), FULL)
    row(c, "Reserve"):GetScript("OnLeave")(row(c, "Reserve"))
    T.eq(says(c), nil)
  end)

  T.it("changes its words under the mouse", function()
    local c = client({ {}, { at = "reserve" } }, { slots = 2 })
    c.roster.Show()
    tip(c, row(c, "Reserve"))
    c.db.aquarium.reserve.slots = 1
    pass(c, 1)
    T.eq(says(c)[2], "normal: Full. Move a fish to the tank to make room.")
  end)

  T.it("sends nobody to a tank that is full too", function()
    local c = client({ {}, {}, {}, {}, { at = "reserve" } }, { slots = 1 })
    c.roster.Show()
    T.eq(tip(c, row(c, "Reserve"))[2], "normal: Full. Release a fish to make room.")
  end)

  T.it("alone has a tooltip", function()
    local c = client({ {}, {} })
    c.ns.Living.Release(2)
    c.roster.Show()
    T.eq(tip(c, row(c, "In the tank")), nil)
    T.eq(tip(c, row(c, "Released")), nil)
  end)
end)

T.describe("Following the tank", function()
  -- The names of the rows in view, from the top.
  local function names(c)
    local seen = {}
    for _, line in ipairs(read(c)) do seen[#seen + 1] = line:match("^Fish %d+") end
    return seen
  end

  inEach("shows at once what changed elsewhere", function(lacks)
    local c = client({ { name = "Ann", fedUntil = 0 }, { name = "Bob" } }, { lacks = lacks })
    c.roster.Show()
    c.ns.Living.FeedAll()
    c.ns.Living.Rename(2, "Finn")
    local ANN, FINN = "Ann | Sound · 0.88 lb (rolled) | Common | (content)", "Finn | Sound · 0.88 lb (rolled) | Common"
    T.deepEq(read(c), { "In the tank | 2/4", ANN, FINN .. " | (content)", "Reserve | 0/10" })
    c.ns.Living.Move(2, "reserve")
    T.deepEq(read(c), { "In the tank | 1/4", ANN, "Reserve | 1/10", FINN })
    c.ns.Living.Swap(2, 1)
    T.deepEq(read(c), { "In the tank | 1/4", FINN .. " | (content)", "Reserve | 1/10", "Ann | Sound · 0.88 lb (rolled) | Common" })
  end)

  inEach("keeps its place, whatever changes, and begins anew when it is opened again", function(lacks)
    local c = crowd(lacks)
    local top = names(c)
    for _ = 1, 9 do wheel(c, -1) end
    local before = names(c)
    T.truthy(before[1] ~= top[1])
    c.ns.Living.Rename(3, "Else")
    pass(c, 2)
    T.deepEq(names(c), before)
    c.ns.Living.Move(15, "brook") -- refused: the tank is full
    c.ns.Living.Undo(21)
    c.ns.Living.Release(20)
    T.deepEq(names(c), before)
    c.ns.Living.Rename(3, "Fish 3")
    c.roster.Hide()
    c.roster.Show()
    T.deepEq(names(c), top)
  end)

  -- The longest list there is shrinks to the shortest while its end is in view.
  inEach("shows its end, not nothing, when it gets shorter than its place", function(lacks)
    local c = crowd(lacks)
    for _ = 1, 30 do wheel(c, -1) end
    c.db.aquarium.released = {}
    for id = 3, 20 do c.db.aquarium.residents[id] = nil end
    c.ns.bus:Emit("LIVING_CHANGED")
    T.deepEq(read(c), { "In the tank | 2/12", "Fish 1 | Sound · 0.88 lb (rolled) | Common | (content)",
      "Fish 2 | Sound · 0.88 lb (rolled) | Common | (content)", "Reserve | 0/10" })
  end)

  -- Motes come down every few seconds, and each is a LIVING_CHANGED.
  inEach("spoils no click while only the fish go on living", function(lacks)
    local c = client({ { name = "Ann" }, { name = "Bob" }, { item = MACKEREL } }, { lacks = lacks })
    c.ns.Living.Release(3)
    c.roster.Show()
    press(c, row(c, "Bob"))
    c.ns.Living.Rename(1, "Else")
    pass(c, 2)
    letGo(c)
    T.deepEq(c.opened, { 2 })
    tip(c, art(c, "Bob", "UI-PetHappiness"):GetParent())
    c.ns.Living.Step(61)
    T.deepEq(says(c), { "title: Content", "normal: 20 min left" }, "no LIVING_CHANGED for the minutes alone")
    pass(c, 1)
    T.deepEq(says(c), { "title: Content", "normal: 18 min left" })
  end)

  -- The mouse is down on Bob when he is released elsewhere. Cid is on that line then.
  inEach("a fish that leaves under the mouse takes its click and its tooltip with it", function(lacks)
    local c = client({ { name = "Ann" }, { name = "Bob" }, { name = "Cid", fedUntil = 0 } }, { lacks = lacks })
    c.roster.Show()
    local bob = row(c, "Bob")
    tip(c, art(c, "Bob", "UI-PetHappiness"):GetParent())
    press(c, bob)
    c.ns.Living.Release(2)
    T.eq(says(c), nil)
    letGo(c)
    T.deepEq(c.opened, {})
    T.deepEq(read(c), { "In the tank | 2/4", "Ann | Sound · 0.88 lb (rolled) | Common | (content)",
      "Cid | Sound · 0.88 lb (rolled) | Common | (peckish)", "Reserve | 0/10", "Released | 1",
      "Bob | Sound · 0.88 lb (rolled) | Released: 24 h left | Common | [Bring back]" })
    click(c, row(c, "Cid"))
    T.deepEq(c.opened, { 3 })
  end)

  -- As many lines as before, but another fish on each.
  inEach("a trade of places spoils a click half done as well", function(lacks)
    local c = client({ { name = "Ann" }, { name = "Bob", at = "reserve" } }, { lacks = lacks })
    c.roster.Show()
    press(c, row(c, "Ann"))
    c.ns.Living.Swap(2, 1)
    letGo(c)
    T.deepEq(c.opened, {})
  end)

  T.it("asks for nothing while it is closed", function()
    local c = client({ {} })
    local real, asked = c.ns.Living.View, 0
    c.ns.Living.View = function()
      asked = asked + 1
      return real()
    end
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(asked, 0, "never opened")
    c.roster.Show()
    c.roster.Hide()
    asked = 0
    c.ns.bus:Emit("LIVING_CHANGED")
    pass(c, 3)
    T.eq(asked, 0)
    c.roster.Show()
    asked = 0
    pass(c, 3)
    T.eq(asked, 3, "and once a second while it is open")
  end)
end)

T.describe("Blizzard's bar", function()
  local function bar(c)
    for _, frame in ipairs(c.frames) do if rawget(frame, "__template") == "MinimalScrollBar" then return frame end end
  end

  -- A list with more above and below what it shows, so that all three can be pressed.
  local function middle()
    local c = crowd({})
    for _ = 1, 4 do wheel(c, -1) end
    return c, { bar(c).Back, bar(c).Forward, bar(c).Track.Thumb }
  end
  local function moves(c) return bar(c):GetScript("OnUpdate") ~= nil end

  -- ui-style.md Rule 5: every sound behind the one mute.
  T.it("sounds as Blizzard's does, and not at all with the Sounds setting off", function()
    local c, buttons = middle()
    c.sounds = {}
    for _, button in ipairs(buttons) do button:OnMouseDown_Intrinsic("LeftButton") end
    T.deepEq(c.sounds, { 229883, 229883, 1115 })
    c.db.settings.sound = false
    for _, button in ipairs(buttons) do button:OnMouseDown_Intrinsic("LeftButton") end
    T.eq(#c.sounds, 3)
  end)

  T.it("moves the list while one of them is held, whichever button of the mouse it is", function()
    local c, buttons = middle()
    for _, button in ipairs(buttons) do
      button:OnMouseDown_Intrinsic("LeftButton")
      T.eq(moves(c), true)
      c.ns.bus:Emit("LIVING_CHANGED")
      T.eq(moves(c), true, "and it goes on while the fish live on")
      button:OnMouseUp_Intrinsic("LeftButton")
      T.eq(moves(c), false)
      button:OnMouseDown_Intrinsic("RightButton")
      button:OnMouseUp_Intrinsic("RightButton")
      T.eq(moves(c), false)
    end
  end)

  -- Codex pass 1 (minor, reproduced red first). The thumb asks which button it is (ScrollBar.lua:392-395).
  T.it("goes on with a thumb that the left button holds while the right one clicks", function()
    local c, buttons = middle()
    buttons[3]:OnMouseDown_Intrinsic("LeftButton")
    buttons[3]:OnMouseDown_Intrinsic("RightButton")
    buttons[3]:OnMouseUp_Intrinsic("RightButton")
    T.eq(moves(c), true)
    buttons[3]:OnMouseUp_Intrinsic("LeftButton")
    T.eq(moves(c), false)
  end)

  -- Escape with one held: a hidden button never hears that the mouse let go.
  T.it("lets go of the list when the panel closes", function()
    for i = 1, 3 do
      local c, buttons = middle()
      buttons[i]:OnMouseDown_Intrinsic("LeftButton")
      panel(c):Hide()
      c.roster.Show()
      T.eq(moves(c), false)
    end
  end)

  T.it("lets go of the list when it gets so short that the thumb goes", function()
    local c, buttons = middle()
    buttons[3]:OnMouseDown_Intrinsic("LeftButton")
    local all = c.db.aquarium.residents
    c.db.aquarium.residents, c.db.aquarium.released = { all[1] }, {}
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(moves(c), false)
    c.db.aquarium.residents = all
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(moves(c), false)
  end)
end)

T.describe("Opening and closing", function()
  T.it("goes by the one button, and by Show and Hide", function()
    local c = client({ {} })
    c.roster.Hide()
    T.eq(panel(c), nil, "nothing to close yet")
    c.roster.Toggle()
    T.eq(panel(c):IsShown(), true)
    c.roster.Show()
    T.deepEq(c.sounds, { 850 }, "one panel, opened once")
    c.roster.Toggle()
    T.eq(panel(c):IsShown(), false)
    c.roster.Hide()
    c.roster.Toggle()
    c.roster.Hide()
    T.eq(panel(c):IsShown(), false)
    T.deepEq(c.sounds, { 850, 851, 850, 851 })
  end)

  -- The client hides every frame of UISpecialFrames itself at Escape.
  T.it("is closed by Escape and by the red X, and opens again at the first click after that", function()
    local c = client({ {} })
    c.roster.Toggle()
    T.deepEq(c.env.UISpecialFrames, { PANEL })
    panel(c):Hide()
    c.roster.Toggle()
    T.eq(panel(c):IsShown(), true)
    panel(c).CloseButton:GetScript("OnClick")(panel(c).CloseButton)
    T.eq(panel(c):IsShown(), false)
  end)

  -- The card opens at the tank's right edge, or in the middle without a tank, 384 wide (ui-style.md section 3).
  T.it("stands at the tank window's left edge, and leaves the middle to the card when there is no tank to stand beside", function()
    local function place(c)
      T.eq(#panel(c).__points, 1)
      local words = {}
      for i, v in ipairs(panel(c).__points[1]) do
        words[i] = v == c.ns.TankWindow.frame and "tank" or v == c.env.UIParent and "screen" or tostring(v)
      end
      return table.concat(words, " ")
    end
    local c = client({ {} }, { tank = true })
    c.roster.Show()
    T.eq(place(c), "TOPRIGHT tank TOPLEFT -8 0")
    c.ns.TankWindow.frame:Hide()
    c.roster.Show()
    T.eq(place(c), "TOPRIGHT tank TOPLEFT -8 0", "an open one stays where it is")
    c.roster.Hide()
    c.roster.Show()
    T.eq(place(c), "RIGHT screen CENTER -200 0")
    c = client({ {} }, { tank = "watch" })
    c.roster.Show()
    T.eq(place(c), "RIGHT screen CENTER -200 0")
    c.ns.TankWindow.frame = nil
    c.roster.Hide()
    c.roster.Show()
    T.eq(place(c), "RIGHT screen CENTER -200 0")
  end)
end)

T.describe("What it is made of (ui-style.md rows 2 and 9)", function()
  T.it("uses Blizzard's font objects, and gold for a head alone", function()
    local c = client({ { name = "Ann" }, { item = MACKEREL } })
    c.ns.Living.Release(2)
    c.roster.Show()
    local fonts = {}
    for _, s in ipairs(c.strings) do if s:IsVisible() and lineOf(c, s) then fonts[s:GetText()] = s.__font end end
    T.deepEq(fonts, { ["In the tank"] = "GameFontNormal", Reserve = "GameFontNormal", Released = "GameFontNormal",
      ["1/4"] = "GameFontHighlight", ["0/10"] = "GameFontHighlight", ["1"] = "GameFontHighlight", Ann = "FriendsFont_Normal",
      ["Raw Slitherskin Mackerel"] = "FriendsFont_Normal", ["Sound · 0.88 lb (rolled)"] = "FriendsFont_Small",
      Common = "FriendsFont_Small", ["Released: 24 h left"] = "FriendsFont_Small", [""] = "FriendsFont_Small" })
  end)

  -- The fullest rows there are: a name of 24 wide letters, the longest grade, quality and time, and a weight of five figures. The
  -- quality is the saved one where the traits cannot be read.
  inEach("has room for all it says: each piece on its own ground, and none on another", function(lacks)
    local c = client({ { grade = LUNKER, q = 5, traits = "x", w = 12345, name = ("W"):rep(24) }, { at = "reserve", grade = 6, w = 12345 }, { at = "reserve", grade = 6, w = 12345 } }, { lacks = lacks })
    c.ns.Living.Release(3)
    c.ctl.serverTime = NOW + 24 * HOUR - 50
    c.roster.Show()
    local box = { lies(list(c)) }
    T.truthy(box[4] <= -21 and box[3] >= -panel(c):GetHeight() + 4 and box[1] >= 4, "clear of the title and of the panel's edges")
    for _, frame in ipairs(c.frames) do
      if rawget(frame, "__template") == "MinimalScrollBar" then
        local bar = { lies(frame) }
        T.truthy(bar[1] >= box[2] and bar[2] <= 330 - 4 and bar[3] >= -424 + 4 and bar[4] <= -21, "and the bar beside it")
      end
    end
    local _, _, _, top = lies(lineOf(c, row(c, "In the tank")))
    T.eq(top, box[4], "it begins at the top")
    local pieces = {}
    local function piece(what, region)
      local line = lineOf(c, region)
      if not line or not region:IsVisible() then return end
      local mine, button = { lies(region) }, nil
      for _, frame in ipairs(c.frames) do
        if frame:GetObjectType() == "Button" and frame:GetWidth() == 209 and frame:IsVisible() and lineOf(c, frame) == line then button = frame end
      end
      for _, other in ipairs(pieces) do
        local its = other.at
        T.truthy(mine[2] <= its[1] or mine[1] >= its[2] or mine[4] <= its[3] or mine[3] >= its[4], what .. " lies on " .. other.what)
      end
      local ground = { lies(line) }
      T.truthy(mine[1] >= box[1] and mine[2] <= box[2] and mine[3] >= ground[3] and mine[4] <= ground[4], what .. " leaves its line")
      if button then
        local at = { lies(button) }
        T.truthy(mine[1] >= at[2] + 4 or mine[1] >= at[1] + 4 and mine[2] <= at[2], what .. " is half on the art")
      end
      pieces[#pieces + 1] = { what = what, at = mine }
    end
    for _, s in ipairs(c.strings) do
      local words = rawget(s, "__text")
      if words and words ~= "" and not rawget(s:GetParent(), "__text") then
        piece(words, s)
        local long = #words:gsub("[\128-\191]", "") * LETTER[s.__font][1]
        T.truthy(s:GetWidth() == 0 or long <= s:GetWidth(), words .. " fits") -- but the name, whose W's are wider: it is cut
        T.eq(select(2, sizeOf(s)), LETTER[s.__font][2], words .. " on one line")
        local justified
        for _, call in ipairs(s.__calls) do if call[1] == "SetJustifyH" then justified = call[2] end end
        T.eq(justified, s:GetWidth() > 0 and "LEFT" or nil, "the client centres what has a width")
      end
    end
    for _, t in ipairs(c.textures) do if FACES[wears(t)] then piece("the mood", t:GetParent()) end end
    for _, frame in ipairs(c.frames) do
      if rawget(frame, "__text") == "Bring back" then
        piece("the button", frame)
        T.truthy(frame:GetWidth() >= #"Bring back" * 6.5 + 12, "its text fits")
      elseif frame:GetObjectType() == "Frame" and frame:GetWidth() == 38 then
        piece("a picture", frame)
      end
    end
    T.eq(#pieces, 6 + 5 + 4 + 6, "all of it")
    T.truthy(read(c)[2]:find("Legendary"))
  end)

  T.it("still tells and does everything on a client that lacks Blizzard's newer art and frames", function()
    local c = client({ { name = "Ann" }, { item = MACKEREL } }, { lacks = { "DefaultPanelFlatTemplate", "UIPanelButtonTemplate",
      "WowScrollBoxList", "PetList-ButtonBackground", "PetList-ButtonHighlight" } })
    c.ns.Living.Release(2)
    c.roster.Show()
    click(c, row(c, "Ann"))
    T.deepEq(c.opened, { 1 })
    for _, frame in ipairs(c.frames) do
      if frame:IsVisible() and rawget(frame, "__text") == "Bring back" then click(c, frame) end
    end
    T.eq(#read(c), 4)
    T.eq(places(c, 2), "brook")
  end)
end)

T.describe("A login", function()
  -- The whole addon: two first catches, the list beside the real tank window, a click on a row, and the card at the other edge.
  T.it("the list shows the first catches, and a click on one opens the real card", function()
    local env, ctl = W.new()
    ctl.serverTime, ctl.zone.map = NOW, 1429
    ctl.api("IsInInstance", function() return false, "none" end)
    ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if name ~= "WowScrollBoxList" then return {} end end)
    local c = { strings = {}, frames = {} }
    local create = env.CreateFrame
    env.CreateFrame = function(...)
      local frame = create(...)
      c.frames[#c.frames + 1] = frame
      local make = frame.CreateFontString
      rawset(frame, "CreateFontString", function(...)
        c.strings[#c.strings + 1] = make(...)
        return c.strings[#c.strings]
      end)
      return frame
    end
    local ns = W.boot(env)
    ns.TankWindow:Show()
    for _, item in ipairs({ SMALLFISH, MACKEREL }) do
      ns.bus:Emit("CATCH_CONFIRMED", { itemID = item, qty = 1, name = "Raw fish", quality = 1, mapID = 1429 })
    end
    ns.Roster.Toggle()
    T.eq(env[PANEL].__points[1][2], ns.TankWindow.frame)
    local found
    for _, s in ipairs(c.strings) do
      local at = s:IsVisible() and rawget(s, "__text") == "Raw Slitherskin Mackerel" and s:GetParent()
      if at and at:GetWidth() == 209 then found = at end
    end
    found:GetScript("OnClick")(found, "LeftButton", false)
    T.eq(ns.ResidentCard.Shown(), 2)
    ns.Living.Release(2)
    T.eq(found:IsVisible(), false)
    T.deepEq(ctl.errors, {})
  end)
end)

T.describe("Buying ten Reserve places in Residents", function()
  local function buyButton(c)
    for _, button in ipairs(c.frames) do
      local text = rawget(button, "__text")
      if button:IsVisible() and text and text:find("^Buy 10") then return button end
    end
  end
  -- A bare fallback button only records its SetEnabled calls in the stub.
  local function enabled(button)
    for i = #button.__calls, 1, -1 do
      local call = button.__calls[i]
      if call[1] == "SetEnabled" then return call[2] end
    end
  end
  for _, opts in ipairs({ {}, { lacks = { "WowScrollBoxList", "UIPanelButtonTemplate" } } }) do
    T.it("shows the price at Keeper 5, waits for funds, and keeps a second press from buying the next ten", function()
      local c = client({}, opts)
      c.roster.Show()
      T.eq(buyButton(c), nil)
      c.db.keeper.level = 5
      pass(c, 1)
      local button = buyButton(c)
      T.truthy(button)
      T.truthy(button:GetText():find("1,400", 1, true))
      T.eq(enabled(button), false)
      c.db.wallet.glimmer = 5600
      pass(c, 1)
      T.eq(enabled(button), true)
      local queued = button:GetScript("OnClick")
      click(c, button)
      queued(button, "LeftButton", false) -- another press delivered before the player sees the new price
      T.eq(c.db.aquarium.reserve.slots, 20)
      T.eq(c.db.wallet.glimmer, 4200)
      T.truthy(button:GetText():find("4,200", 1, true))
      T.eq(enabled(button), false)
      c.ctl.advance(1)
      pass(c, 1)
      T.eq(enabled(button), true)
      click(c, button)
      T.eq(c.db.aquarium.reserve.slots, 30)
      T.eq(c.db.wallet.glimmer, 0)
    end)
  end
end)
