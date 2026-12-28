-- The fishing row on the screen, UI/LineRow (ns.LineRow): what it draws of the rows that Adapters/Line.lua sends out as LINE_ROW, and
-- where. Implements docs/design/owner-forks.md#decided-line-home-2026-12-25, step 1 ("the words"), by docs/design/fishing-moment.md
-- sections 3 and 4 and docs/design/ui-style.md row 38. The rows come from the real Sim/Line.lua, told what happened at the water; the
-- last part drives the whole addon by the client's own events. Stub-verified only: how it looks is for ui-style.md section 9's probe 13.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- What the row uses of the addon, in the TOC's order. "A trip" at the end runs the whole.
local FILES = {}
for _, path in ipairs({ "Core/Init.lua", "Core/EventBus.lua", "Core/SavedData.lua", "Sim/Resident.lua", "Sim/Line.lua", "Data/Constants.lua", "Adapters/WoWEnv.lua",
  "UI/Kit.lua", "UI/Popups.lua", "UI/CatchToast.lua", "UI/LineRow.lua" }) do
  FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path))
end

-- The heights of the fonts (UI/Blizzard_Fonts_Shared/Shared/Fonts.xml:39, 275, 597; Mainline/GameFonts.xml:167). [I] A letter is half as wide.
local HEIGHT = { GameFontHighlightLarge = 16, GameFontNormal = 12, GameFontHighlight = 12, GameFontNormalSmall = 10, GameFontHighlightSmall = 10,
  Number16Font = 16 }

-- A value that the client keeps secret. An addon may hand it on, and nothing else.
local function never() error("a secret value was used", 2) end
local SECRET = setmetatable({}, { __index = never, __newindex = never, __call = never, __concat = never, __eq = never, __lt = never,
  __le = never, __add = never, __sub = never, __mul = never, __div = never, __mod = never, __unm = never, __tostring = never })

-- Another, a number: used all the same, it spoils what is worked out with it.
local SECRET_NUMBER = 0 / 0

-- An item's icon is this and its ID.
local ICONS = 5000000

-- A client at 1000 with the row's files loaded, and a pole in the player's hand since then. opts:
--   lacks     names of atlases and templates that the client says it does not have
--   letter    how wide a letter is, as a share of its height
--   settings  the saved settings (a new save's, but for those that nothing here reads)
--   early     runs with env before the addon loads
-- c.world is what the client answers (combat, instance), c.line the real ns.Line, c.opened the windows asked for, c.frames and c.textures what was
-- made, c.isAsked whether anybody asked if a secret value is one.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, world = { combat = false }, opened = {}, presence = {}, frames = {}, textures = {}, sounds = {} }
  ctl.clock = 1000
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("InCombatLockdown", function() return c.world.combat end)
  ctl.api("IsInInstance", function() return c.world.instance == true, c.world.instance and "party" or "none" end)
  ctl.api("C_RestrictedActions.GetAddOnRestrictionState", function() return 0 end)
  ctl.api("C_Texture.GetAtlasInfo", function(name) if not lacks[name] then return {} end end)
  ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if not lacks[name] then return {} end end)
  ctl.api("C_Item.GetItemIconByID", function(id) return ICONS + id end)
  env.issecretvalue = function(value)
    local is = rawequal(value, SECRET) or value ~= value
    c.isAsked = c.isAsked or is
    return is
  end
  function ctl.stringWidth(text, font)
    local letters = select(2, text:gsub("[^\128-\191]", "")) -- "·" is one letter of two bytes
    return letters * assert(HEIGHT[font], font) * (opts.letter or 0.5)
  end
  local create = env.CreateFrame
  env.CreateFrame = function(...)
    local frame = create(...)
    c.frames[#c.frames + 1] = frame
    -- ForeverAPI docs/widgets/Frame.md:83: point, relativeTo, relativePoint, offsetX, offsetY.
    rawset(frame, "GetPoint", function(self, i)
      local p = self.__points[i]
      if p then return p[1], p[2], p[3], p[4], p[5] end
    end)
    local makeTexture = frame.CreateTexture
    rawset(frame, "CreateTexture", function(...)
      c.textures[#c.textures + 1] = makeTexture(...)
      return c.textures[#c.textures]
    end)
    return frame
  end
  local ns = { Catalog = { byID = {} }, Probe = { Guard = function(_, fn) return fn end }, TankWindow = { IsWatching = function() return false end },
    Away = { Presence = function(kind) c.presence[#c.presence + 1] = kind end, loading = false },
    TripSummary = { Show = function() c.opened[#c.opened + 1] = "trip" end }, LineEars = { IsLineOut = function() return false end } }
  env.UIParent:SetSize(1600, 900)
  if opts.early then opts.early(env) end
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", ns) end
  ns.db = { settings = opts.settings or { sound = true, popups = true, line = true, places = {} } }
  ns.bus = ns.EventBus.new(function(err) error(err, 0) end)
  for _, name in ipairs(ns.moduleOrder) do
    local module = ns.modules[name]
    if module.OnAddonLoaded then module:OnAddonLoaded() end
  end
  c.ns, c.line = ns, ns.Line.new()
  c.line:Tell("pole", 1000, true)
  return c
end

-- As Adapters/Line.lua: a row goes out when it says something new.
local function send(c)
  local row = c.line:Row(c.ctl.clock)
  if c.ns.Line.Same(row, c.row) then return end
  c.row = row
  c.ns.bus:Emit("LINE_ROW", row)
end

-- Tells the line what happens now: { fact, its values }, ...
local function tell(c, ...)
  for _, fact in ipairs({ ... }) do c.line:Tell(fact[1], c.ctl.clock, fact[2], fact[3], fact[4]) end
  send(c)
end

-- Draws frames for this many seconds, 20 a second.
local function pass(c, seconds)
  local start = c.ctl.clock
  for i = 1, math.floor(seconds * 20 + 0.5) do
    c.ctl.advance(start + i / 20 - c.ctl.clock)
    send(c)
    for _, frame in ipairs(c.frames) do
      local update = frame:IsVisible() and frame:GetScript("OnUpdate")
      if update then update(frame, 0.05) end
    end
  end
end

-- The values of the last call of a method that the stub only records, or nil.
local function lastCall(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return { unpack(widget.__calls[i], 2) } end
  end
end

local function rowOf(c) return c.env.AzerothAquariumLine end

-- Whether the row shows the example of Edit Mode.
local function isExample(c)
  local f = rowOf(c)
  return f ~= nil and f:IsShown() and f.First:IsShown() and rawget(f.First, "__text") == "Fishing row"
end

-- What must hold of the row whenever a test looks at it. No picture of it glows and nothing in it is animated. It and its parts take no click
-- but on the closing line and on the example in Edit Mode. Its words end inside the plate, 8 from the right edge, and none is cut, but for a fish's name, which the client ends in
-- dots at that edge, and a find's name, which it writes on two lines.
local function inspect(c)
  local f, parts = rowOf(c), {}
  local function add(part)
    parts[part] = true
    for _, inner in pairs(part) do
      if type(inner) == "table" and rawget(inner, "__type") and not parts[inner] and rawget(inner, "__parent") == part then add(inner) end
    end
  end
  add(f)
  for _, texture in ipairs(c.textures or {}) do if parts[rawget(texture, "__parent")] then parts[texture] = true end end
  for part in pairs(parts) do
    local takesClicks = false
    for _, call in ipairs(part.__calls) do
      if call[1] == "EnableMouse" or call[1] == "SetMouseClickEnabled" then takesClicks = call[2] end
      if call[1] == "SetBlendMode" or call[1] == "CreateAnimationGroup" or call[1] == "SetMaxLines" then error("the row calls " .. call[1], 0) end
    end
    if part == f then
      T.eq(takesClicks, isExample(c) or c.row ~= nil and c.row.closing == true, "whether the row takes a click")
    else
      T.eq(takesClicks, false, "a part of the row takes a click")
    end
  end
  local left = f.Icon:IsShown() and 80 or 48
  for name, s in pairs({ One = f.One, First = f.First, Name = f.Name, Second = f.Second }) do
    local width = s:IsShown() and c.ctl.stringWidth and c.ctl.stringWidth(s:GetText(), s.__font)
    if s:IsShown() and s:GetWidth() > 0 then
      T.eq(f.Icon:IsShown() and (name == "Name" or name == "One"), true, name .. " is no name of a catch")
      T.eq(s:GetWidth(), 160)
      if c.row then T.eq(lastCall(s, "SetWordWrap")[1], c.row.q == nil) end
    elseif width and width == width then
      local scale = (lastCall(s, "SetTextScale") or { 1 })[1]
      if left + width * scale > 240 + 1e-9 then error(s:GetText() .. " ends at " .. left + width * scale, 0) end
    end
  end
end

-- What a player reads: "[3] Cast", "(right) First line / Second line", with "{6291} " before the words for a picture; "-" for nothing.
local function says(c)
  local f = rowOf(c)
  if not f or not f:IsVisible() or f:GetAlpha() == 0 then return "-" end
  inspect(c)
  local lines = {}
  for _, s in ipairs({ f.One, f.First, f.Name, f.Second }) do
    local text = rawget(s, "__text") -- the stub raises for one that has none
    if s:IsShown() and text and text ~= "" then lines[#lines + 1] = text end
  end
  return (f.Icon:IsShown() and "{" .. f.Icon.Icon:GetTexture() - ICONS .. "} " or "") .. (f.Cap:IsShown() and "[" .. f.Cap.KeyBind:GetText() .. "] " or "") .. (f.Mouse:IsShown() and "(right) " or "") .. table.concat(lines, " / ")
end

T.describe("The fishing row before it is first needed", function()
  T.it("makes nothing", function()
    local c = client()
    c.ns.bus:Emit("LINE_ROW", nil)
    T.eq(#c.frames, 2, "UI/Kit.lua's and UI/Popups.lua's own")
    T.eq(rawget(c.env, "AzerothAquariumLine"), nil)
    tell(c, { "button", { key = "3" } })
    T.truthy(rowOf(c))
    pass(c, 0.2)
    T.eq(says(c), "[3] Cast")
  end)
end)

-- A catch as ns.Game gives it (living-barrel.md section 2): an ordinary Common of six pounds, unless changed.
local caught = 0
local function fish(changes)
  caught = caught + 1
  local result = { kind = "fish", n = caught, item = 6291, name = "Raw Brilliant Smallfish", map = 1429, grade = 3, w = 600, q = 1, lunker = false,
    action = "restock", reason = "score", firsts = {}, glimmer = 4 }
  for key, value in pairs(changes or {}) do result[key] = value end
  result.caught = result.caught or result.item
  return result
end

-- A player at the water with Fishing on key 3, who takes the bobber with the mouse, unless opts.reel is another way. opts: client's.
local function angler(opts)
  local c = client(opts)
  tell(c, { "button", { key = "3" } }, { "reel", opts and opts.reel or { mouse = true } })
  pass(c, 0.2)
  return c
end

-- Line n, out for as long as `seconds`, then reeled in, and its loot open.
local function fishes(c, n, seconds)
  tell(c, { "cast", n }, { "out", n })
  pass(c, seconds or 2)
  tell(c, { "gone", n }, { "loot", n })
end

T.describe("The fishing row says", function()
  T.it("what the next press does", function()
    local c = angler()
    T.eq(says(c), "[3] Cast")
    tell(c, { "wish", { stay = 1, text = "A fish you have not met lives here." } })
    T.eq(says(c), "[3] Cast / A fish you have not met lives here.")
    tell(c, { "button", nil })
    T.eq(says(c), "Cast / A fish you have not met lives here.", "nobody knows the key")
    tell(c, { "button", { none = true, book = "K" } })
    T.eq(says(c), "Fishing is in your Professions window / Press K and drag it to your bar")
  end)

  T.it("Casting, and then how to take the bobber", function()
    local c = angler()
    tell(c, { "cast", 1 }, { "out", 1 })
    T.eq(says(c), "Casting")
    pass(c, 1)
    T.eq(says(c), "(right) Right-click the bobber / at the splash")
    tell(c, { "sound", false })
    T.eq(says(c), "(right) Right-click the bobber / when the bobber dips")
    tell(c, { "sound", nil }, { "gone", 1 })
    T.eq(says(c), "Right-click the bobber / at the splash", "the words stay until the loot is there")

    c = angler({ reel = { key = "F" } })
    tell(c, { "cast", 1 }, { "out", 1 }, { "reach", true })
    pass(c, 1)
    T.eq(says(c), "[F] Reel in at the splash")
    tell(c, { "reach", false })
    T.eq(says(c), "Turn to the bobber")
    tell(c, { "reach", true }, { "gone", 1 })
    T.eq(says(c), "Reel in at the splash")
  end)

  T.it("what was caught and what became of it", function()
    local c = angler({ letter = 0.4 })
    fishes(c, 1)
    tell(c, { "catch", 1, fish(), "Raw Brilliant Smallfish" })
    T.eq(says(c), "{6291} Raw Brilliant Smallfish / Sound · Restocked, +4 Glimmer")
    tell(c, { "closed", 1 })
    fishes(c, 2)
    tell(c, { "catch", 2, fish({ item = 6317, q = 3, grade = 6, action = "display" }), "Raw Loch Frenzy" })
    T.eq(says(c), "{6317} Raw Loch Frenzy / Rare · Colossal · Joined the tank")
    tell(c, { "closed", 2 })
    fishes(c, 3)
    tell(c, { "catch", 3, { n = 999, caught = 5523, action = "log", glimmer = 1, firsts = {} }, "Small Barnacled Clam" })
    T.eq(says(c), "{5523} Small Barnacled Clam", "a find is no fish")
  end)

  T.it("why nothing was caught", function()
    local c = angler()
    tell(c, { "cast", 1 }, { "out", 1 })
    pass(c, 2)
    tell(c, { "miss", 1, "early" })
    T.eq(says(c), "That was early. / Wait for the splash.")
    tell(c, { "cast", 2 }, { "out", 2 })
    pass(c, 2)
    tell(c, { "miss", 2, "escaped" })
    T.eq(says(c), "It got away. / More fishing skill helps.")
    tell(c, { "cast", 3 }, { "out", 3 })
    pass(c, 2)
    tell(c, { "miss", 3, "escaped" })
    T.eq(says(c), "It got away.")
    fishes(c, 4)
    tell(c, { "full", 4, "Inventory is full." })
    T.eq(says(c), "Inventory is full. / Make room, then take the fish")
  end)

  T.it("what the trip brought", function()
    local c = angler()
    fishes(c, 1)
    tell(c, { "catch", 1, fish({ action = "display", glimmer = 60 }), "Raw Brilliant Smallfish" }, { "catch", 1, fish({ glimmer = 8 }), "Raw Brilliant Smallfish" },
      { "closed", 1 }, { "pole", false })
    T.eq(says(c), "This trip: 1 home, 1 restocked / +68 Glimmer")
  end)
end)

-- Where a part lies in its parent, which is w x h: { left, top, right, bottom } from the top left corner, by its one anchor.
local function boxOf(part, w, h)
  T.eq(#part.__points, 1)
  local anchor = part.__points[1]
  if type(anchor[2]) == "table" then T.eq(anchor[2], rawget(part, "__parent"), "what it hangs on") end
  local numbers = type(anchor[2]) == "number" and 2 or 4
  local x, y = anchor[numbers] or 0, anchor[numbers + 1] or 0
  local function share(point, near, far) return point:find(near) and 0 or point:find(far) and 1 or 0.5 end
  local at, of = anchor[1], type(anchor[3]) == "string" and anchor[3] or anchor[1]
  local left = share(of, "LEFT", "RIGHT") * w + x - share(at, "LEFT", "RIGHT") * part:GetWidth()
  local top = share(of, "TOP", "BOTTOM") * h - y - share(at, "TOP", "BOTTOM") * part:GetHeight()
  return { left, top, left + part:GetWidth(), top + part:GetHeight() }
end

T.describe("The fishing row wears", function()
  T.it("Blizzard's key cap, mouse and plate, at the places of fishing-moment.md section 3", function()
    local c = angler()
    local f = rowOf(c)
    T.deepEq({ f:GetSize() }, { 248, 32 })
    T.eq(f:GetFrameStrata(), "MEDIUM")
    T.eq(f:GetParent(), c.env.UIParent)
    T.deepEq(boxOf(f.Plate, 248, 32), { 40, 2, 248, 30 })
    T.deepEq(lastCall(f.Cap, "SetScale"), { 0.8 })
    T.deepEq(boxOf(f.Cap, 248 / 0.8, 32 / 0.8), { 0, 2.5, 40, 37.5 }, "32 x 28 on the row")
    T.deepEq(boxOf(f.Mouse, 248, 32), { 5.5, 2, 26.5, 30 })
    T.deepEq({ lastCall(f.Plate, "SetAtlas")[1], lastCall(f.Cap.KeyIcon, "SetAtlas")[1], lastCall(f.Mouse, "SetAtlas")[1] },
      { "ui-castingbar-textbox", "newplayertutorial-icon-key", "newplayertutorial-icon-mouse-rightbutton" })
  end)

  T.it("the words 8 from the plate's edges, one line in its middle or two that fill it", function()
    local c = angler()
    local f = rowOf(c)
    -- The font of a text and its first anchor.
    local function how(s) return { s.__font, unpack(s.__points[1]) } end
    T.deepEq(how(f.One), { "GameFontHighlightLarge", "LEFT", 48, 0 })
    tell(c, { "wish", { stay = 1, text = "A fish you have not met lives here." } })
    T.deepEq(how(f.First), { "GameFontNormal", "TOPLEFT", 48, -5 })
    T.deepEq(how(f.Second), { "GameFontHighlightSmall", "BOTTOMLEFT", 48, 5 })
    fishes(c, 1)
    tell(c, { "catch", 1, fish(), "Raw Brilliant Smallfish" })
    T.deepEq(how(f.Name), { "GameFontNormal", "TOPLEFT", 80, -5 })
    T.deepEq(how(f.Second), { "GameFontHighlightSmall", "BOTTOMLEFT", 80, 5 })
    for _, s in ipairs({ f.One, f.First, f.Name, f.Second }) do
      T.eq(#s.__points, 1)
      T.deepEq({ lastCall(s, "SetJustifyH")[1], lastCall(s, "SetWordWrap")[1] }, { "LEFT", false })
    end
  end)

  T.it("the fish in the border of its quality, and its name in that colour, the player's own too", function()
    local c = angler()
    local f = rowOf(c)
    fishes(c, 1)
    tell(c, { "catch", 1, fish({ q = 2 }), "Raw Brilliant Smallfish" })
    T.deepEq({ f.Icon:GetSize() }, { 28, 28 })
    T.deepEq(boxOf(f.Icon, 248, 32), { 44, 2, 72, 30 })
    T.eq(lastCall(f.Icon.IconBorder, "SetAtlas")[1], "auctionhouse-itemicon-border-green")
    T.deepEq(lastCall(f.Name, "SetTextColor"), { 0x1e / 255, 1, 0 })
    T.eq(f.Name.__calls[#f.Name.__calls][1], "SetTextColor", "a font brings a colour of its own, so this comes after it")
    tell(c, { "closed", 1 })
    c.ctl.api("ColorManager.GetColorDataForItemQuality", function(q) return q == 1 and { r = 0.1, g = 0.2, b = 0.3 } or nil end)
    fishes(c, 2)
    tell(c, { "catch", 2, fish(), "Raw Brilliant Smallfish" })
    T.deepEq(lastCall(f.Name, "SetTextColor"), { 0.1, 0.2, 0.3 })
    for _, s in ipairs({ f.One, f.First, f.Second }) do T.eq(lastCall(s, "SetTextColor"), nil, "all other words keep their font's") end
    tell(c, { "closed", 2 })
    pass(c, 3)
    T.eq(says(c), "[3] Cast")
    fishes(c, 3)
    tell(c, { "catch", 3, { n = 999, caught = 5523, action = "log", glimmer = 1, firsts = {} }, "Small Barnacled Clam" })
    T.eq(f.Icon.IconBorder:IsShown(), false, "a find has no quality of ours")
    T.eq(lastCall(f.One, "SetTextColor"), nil)
    tell(c, { "catch", 3, { n = 1000, caught = 5523, action = "log", glimmer = 1, firsts = {} }, "Small Barnacled Clam" })
    T.eq(says(c), "{5523} Small Barnacled Clam / and 1 more")
    T.deepEq(lastCall(f.Name, "SetTextColor"), { 1, 1, 1 }, "and so not the colour of an ordinary fish")
  end)

  T.it("a wider cap for a key with a long name, which grows away from the words", function()
    local c = client()
    for _, key in ipairs({ { "3", 0 }, { "F12", 0 }, { "Num Pad 5", 46 }, { "CTRL-SHIFT-3", 70 }, { "Q", 0 } }) do
      tell(c, { "button", { key = key[1] } })
      T.eq(rowOf(c).Cap.KeyBind:GetText(), key[1])
      T.deepEq(boxOf(rowOf(c).Cap, 248 / 0.8, 32 / 0.8), { -key[2], 2.5, 40, 37.5 }, key[1])
    end
  end)

  T.it("older art of Blizzard's where the client lacks the new", function()
    local TUTORIAL = "Interface\\TutorialFrame\\UI-TUTORIAL-FRAME"
    local ART = { "ui-castingbar-textbox", "newplayertutorial-icon-key", "newplayertutorial-icon-mouse-rightbutton" }
    for _, lacks in ipairs({ ART, { "KeyBindingTemplate", unpack(ART) } }) do
      local c = client({ lacks = lacks })
      c.env.BLACK_FONT_COLOR = c.env.CreateColor(0, 0, 0)
      tell(c, { "button", { key = "3" } })
      pass(c, 0.2)
      local f = rowOf(c)
      T.eq(says(c), "[3] Cast")
      T.eq(f.Plate:GetTexture(), "Interface\\DialogFrame\\UI-DialogBox-Background-Dark")
      T.eq(f.Cap.KeyIcon:GetTexture(), TUTORIAL)
      T.deepEq(lastCall(f.Cap.KeyIcon, "SetTexCoord"), { 0.1542969, 0.3007813, 0.8046875, 0.9433594 })
      T.deepEq(f.Cap.KeyBind.__points, { { "CENTER", 0, 5 } }, "where that key is flat")
      T.eq(f.Mouse:GetTexture(), TUTORIAL)
      T.deepEq(lastCall(f.Mouse, "SetTexCoord"), { 0.0019531, 0.1484375, 0.6269531, 0.8222656 })
      T.deepEq(boxOf(f.Cap, 248 / 0.8, 32 / 0.8), { 0, 2.5, 40, 37.5 })
      if lacks[4] then
        T.eq(f.Cap.KeyBind.__font, "Number16Font")
        T.deepEq(lastCall(f.Cap.KeyBind, "SetTextColor"), { 0, 0, 0 })
      end
    end
    local c = client({ lacks = { "KeyBindingTemplate" } })
    tell(c, { "button", { key = "3" } })
    local cap = rowOf(c).Cap
    T.eq(lastCall(cap.KeyIcon, "SetAtlas")[1], "newplayertutorial-icon-key", "the picture is not the template's alone")
    T.eq(cap.KeyIcon.__points[1][1], "ALL", "over the whole cap")
    T.eq(cap.KeyIcon.__points[1][2], cap)
    T.deepEq(cap.KeyBind.__points, { { "CENTER" } })
  end)
end)

-- Blizzard's cast bar, shown and in its own place, on a screen of 1600 x 900 at the scale 0.8: its middle 100.25 right of the screen's, its
-- top edge 199.75 high. The client gives both rects with the scale reckoned in (ForeverAPI d7ba56e, docs/widgets/Frame.md:94). Returns the bar.
local function castBar(c)
  local bar = c.env.CreateFrame("StatusBar", "PlayerCastingBarFrame", c.env.UIParent)
  -- UI/Blizzard_UIPanels_Game/Shared/CastingBarFrame.lua:1379-1381. Nil until it hangs there for the first time (PlayerFrame.lua:43, 58).
  bar.IsAttachedToPlayerFrame = function(self) return rawget(self, "attachedToPlayerFrame") end
  bar.GetScaledRect = function(self) return unpack(self.rect) end
  bar.rect = { 653, 159, 166.4, 8.8 }
  rawset(c.env.UIParent, "GetScaledRect", function() return 16, 8, 1280, 720 end)
  rawset(c.env.UIParent, "GetEffectiveScale", function(self) return self == c.env.UIParent and 0.8 or nil end)
  return bar
end

-- Where the row stands: from the middle of the screen's lower edge to the middle of its own.
local function placeOf(c)
  local f = rowOf(c)
  T.eq(#f.__points, 1)
  local point, of, relative, x, y = unpack(f.__points[1])
  T.deepEq({ point, relative }, { "BOTTOM", "BOTTOM" })
  T.eq(of, c.env.UIParent)
  return { x, y }
end

-- Line n goes out, and the row says for 0.1 s how to take the bobber. endsLine: the pole goes away, and the row with it.
local function endsLine(c)
  tell(c, { "pole", false })
  pass(c, 0.3)
  T.eq(says(c), "-")
end
local function waits(c, n)
  tell(c, { "pole", true }, { "cast", n }, { "out", n })
  pass(c, 1.1)
end

T.describe("A key with a long name beside the screen's left edge", function()
  T.it("makes the cap smaller, so that it stays on the screen, and the words where they are", function()
    local c = client()
    tell(c, { "button", { key = "Num Pad 5" } })
    local f = rowOf(c)
    -- The room on the left of the row, and the cap's scale then: its 86 take 68.8 at most, of which 32 lie on the row.
    for _, step in ipairs({ { 500, 0.8 }, { 36.8, 0.8 }, { 27.5, 59.5 / 86 }, { 0, 32 / 86 }, { -3, 32 / 86 }, { SECRET, 0.8 } }) do
      rawset(f, "GetLeft", function() return step[1] end)
      tell(c, { "button", { key = "3" } })
      T.deepEq(lastCall(f.Cap, "SetScale"), { 0.8 })
      tell(c, { "button", { key = "Num Pad 5" } })
      local scale = lastCall(f.Cap, "SetScale")[1]
      T.near(scale, step[2])
      local box = boxOf(f.Cap, 248 / scale, 32 / scale)
      T.near(box[3] * scale, 32, 1e-9, "its right edge")
      T.near(f.Cap:GetWidth(), 86)
    end
  end)

  T.it("is measured where the row comes to stand", function()
    local c = client()
    tell(c, { "button", { key = "Num Pad 5" } })
    pass(c, 0.2)
    local f = rowOf(c)
    rawset(f, "GetLeft", function(self) return self.__points[1][4] < 0 and 0 or 500 end)
    local bar = castBar(c)
    bar.rect = { 16, 159, 166.4, 8.8 }
    waits(c, 1)
    endsLine(c)
    T.deepEq(lastCall(f.Cap, "SetScale"), { 0.8 })
    tell(c, { "pole", true })
    T.near(lastCall(f.Cap, "SetScale")[1], 32 / 86)
  end)
end)

T.describe("Words that do not fit", function()
  -- What the row says of a catch when a letter is so wide, as a share of its font's height.
  local function caughtAt(letter, result, name, more)
    local c = angler({ letter = letter })
    fishes(c, 1)
    tell(c, { "catch", 1, result, name })
    for _ = 1, more or 0 do tell(c, { "catch", 1, fish(), "Raw Brilliant Smallfish" }) end
    return says(c), rowOf(c)
  end

  T.it("a catch loses whole parts, the least first, and never what became of it", function()
    local function best() return fish({ item = 6308, firstLive = true, grade = 6, reason = "full", glimmer = 12345 }) end
    local FIRST, FATE = "First for the Living Barrel", "No room: restocked"
    for _, step in ipairs({
      { 0.18, FIRST .. " · Colossal · " .. FATE .. ", +12345 Glimmer · and 2 more" },
      { 0.21, FIRST .. " · Colossal · " .. FATE .. ", +12345 Glimmer" },
      { 0.27, FIRST .. " · Colossal · " .. FATE },
      { 0.33, FIRST .. " · " .. FATE },
      { 0.34, FATE },
      { 1.2, FATE },
    }) do
      T.eq(caughtAt(step[1], best(), "Raw Catfish", 2), "{6308} Raw Catfish / " .. step[2], "at " .. step[1])
    end
    T.eq(caughtAt(0.5, fish({ q = 3, grade = 6, action = "display" }), "Raw Catfish"), "{6291} Raw Catfish / Rare · Joined the tank")
    T.eq(caughtAt(0.5, fish({ lunker = true, q = 5, grade = 7, action = "reserve" }), "Raw Catfish"), "{6291} Raw Catfish / Lunker · To the Reserve")
  end)

  T.it("a fish's name gets smaller, and then ends in dots; a find's name takes both lines", function()
    local NAME = "Raw Bristle Whisker Catfish"
    for _, step in ipairs({ { 0.49, "GameFontNormal", 0 }, { 0.5, "GameFontNormalSmall", 0 }, { 0.59, "GameFontNormalSmall", 0 },
      { 0.6, "GameFontNormalSmall", 160 } }) do
      local text, f = caughtAt(step[1], fish(), NAME)
      T.eq(text:sub(1, 34), "{6291} " .. NAME, "the client itself puts the dots")
      T.deepEq({ f.Name.__font, f.Name:GetWidth(), lastCall(f.Name, "SetWordWrap")[1] }, { step[2], step[3], false }, "at " .. step[1])
    end
    local find = { n = 999, caught = 5523, action = "log", glimmer = 1, firsts = {} }
    for _, step in ipairs({ { "Small Barnacled Clam", 0.5, "GameFontHighlightLarge", 0, false }, { "Small Barnacled Clam", 0.6, "GameFontHighlight", 0, false },
      { "Small Barnacled Clam", 0.7, "GameFontHighlightSmall", 0, false },
      { "Prince Magni Bronzebeard's Silver Coin", 0.5, "GameFontHighlightSmall", 160, true } }) do -- the longest one of Data/Catalog.lua
      local text, f = caughtAt(step[2], find, step[1])
      T.eq(text, "{5523} " .. step[1])
      T.deepEq({ f.One.__font, f.One:GetWidth(), lastCall(f.One, "SetWordWrap")[1] }, { step[3], step[4], step[5] }, step[1] .. " at " .. step[2])
      T.eq(#f.One.__points, 1, "from the middle, so that there is room for both lines")
      T.eq(f.One.__points[1][1], "LEFT")
    end
  end)

  T.it("a find with another one behind it loses that word too, and is one line then", function()
    local function find(n) return { n = n, caught = 5523, action = "log", glimmer = 1, firsts = {} } end
    local COIN = "Prince Magni Bronzebeard's Silver Coin"
    for _, step in ipairs({ { 1.6, "Clam", " / and 1 more", "Name", "GameFontNormal" }, { 1.61, "Clam", "", "One", "GameFontHighlightLarge" },
      { 0.42, COIN, " / and 1 more", "Name", "GameFontNormalSmall" }, { 0.43, COIN, "", "One", "GameFontHighlightSmall" } }) do
      local c = angler({ letter = step[1] })
      fishes(c, 1)
      tell(c, { "catch", 1, find(901), step[2] }, { "catch", 1, find(902), step[2] })
      T.eq(says(c), "{5523} " .. step[2] .. step[3], "at " .. step[1])
      T.eq(rowOf(c)[step[4]]:IsShown(), true)
      T.eq(rowOf(c)[step[4]].__font, step[5])
    end
  end)

  T.it("a name that was cut leaves the next one whole", function()
    local c = angler({ letter = 0.6 })
    fishes(c, 1)
    tell(c, { "catch", 1, fish(), "Raw Bristle Whisker Catfish" }, { "closed", 1 })
    T.eq(rowOf(c).Name:GetWidth(), 160)
    fishes(c, 2)
    tell(c, { "catch", 2, fish(), "Raw Catfish" })
    T.deepEq({ rowOf(c).Name.__font, rowOf(c).Name:GetWidth() }, { "GameFontNormal", 0 })
  end)

  T.it("a sentence stands in its two halves, and no other word is ever cut", function()
    for _, step in ipairs({ { 0.33, "(right) Right-click the bobber at the splash" }, { 0.34, "(right) Right-click the bobber / at the splash" },
      { 1, "(right) Right-click the bobber / at the splash" } }) do
      local c = angler({ letter = step[1] })
      tell(c, { "cast", 1 }, { "out", 1 })
      pass(c, 1)
      T.eq(says(c), step[2], "at " .. step[1])
      for _, s in ipairs({ rowOf(c).One, rowOf(c).First, rowOf(c).Second }) do T.eq(s:GetWidth(), 0) end
    end
  end)

  T.it("what must be said gets smaller still when the smallest font is too wide", function()
    -- [I] No font of the client's is so wide: a letter as wide as its font is high, and wider.
    local c = angler({ letter = 1 })
    tell(c, { "cast", 1 }, { "out", 1 })
    pass(c, 1)
    T.eq(says(c), "(right) Right-click the bobber / at the splash")
    T.deepEq(lastCall(rowOf(c).First, "SetTextScale"), { 192 / 220 })
    T.deepEq(lastCall(rowOf(c).Second, "SetTextScale"), { 1 })
    c = angler({ letter = 1.6 })
    tell(c, { "cast", 1 }, { "out", 1 })
    pass(c, 1)
    T.deepEq(lastCall(rowOf(c).Second, "SetTextScale"), { 192 / 208 })
    T.eq(says(c), "(right) Right-click the bobber / at the splash")
    tell(c, { "gone", 1 }, { "loot", 1 }, { "catch", 1, fish({ reason = "full" }), "Raw Catfish" })
    T.eq(says(c), "{6291} Raw Catfish / No room: restocked")
    T.deepEq(lastCall(rowOf(c).Second, "SetTextScale"), { 160 / 288 })
    c = angler({ letter = 2 })
    tell(c, { "cast", 1 }, { "out", 1 }, { "reel", { key = "F" } }, { "reach", false })
    pass(c, 1)
    T.eq(says(c), "Turn to the bobber")
    T.deepEq(lastCall(rowOf(c).One, "SetTextScale"), { 192 / 360 })
    tell(c, { "cast", 2 }, { "out", 2 })
    T.eq(says(c), "Casting")
    T.deepEq(lastCall(rowOf(c).One, "SetTextScale"), { 1 }, "and the next one is as large as ever")
  end)

  T.it("a width is asked for once a font, so that it cannot be another one, or secret, by the time it counts", function()
    local c = angler({ letter = 1 })
    local widthOf, told = c.ctl.stringWidth, {}
    c.ctl.stringWidth = function(text, font)
      if told[text .. font] then return SECRET_NUMBER end
      told[text .. font] = true
      return widthOf(text, font)
    end
    tell(c, { "cast", 1 }, { "out", 1 })
    pass(c, 1)
    T.deepEq(lastCall(rowOf(c).First, "SetTextScale"), { 192 / 220 })
    tell(c, { "gone", 1 }, { "loot", 1 }, { "catch", 1, fish({ reason = "full" }), "Raw Brilliant Smallfish" })
    T.eq(says(c), "{6291} Raw Brilliant Smallfish / No room: restocked")
    T.deepEq(lastCall(rowOf(c).Second, "SetTextScale"), { 160 / 180 })
  end)

  T.it("a second line that is too wide goes, and the first is one line then", function()
    local c = angler({ letter = 0.54 })
    tell(c, { "wish", { stay = 1, text = "A fish you have not met lives here." } })
    T.eq(says(c), "[3] Cast / A fish you have not met lives here.")
    c = angler({ letter = 0.55 })
    tell(c, { "wish", { stay = 1, text = "A fish you have not met lives here." } })
    T.eq(says(c), "[3] Cast")
    T.eq(rowOf(c).One.__points[1][1], "LEFT")
  end)

  T.it("the longest first lines get smaller", function()
    local c = angler()
    tell(c, { "button", { none = true, book = "K" } })
    T.eq(rowOf(c).First.__font, "GameFontNormalSmall")
    c = angler()
    for i = 1, 4 do tell(c, { "catch", nil, fish({ action = i < 3 and "display" or "restock", glimmer = 25000 }), "x" }) end
    tell(c, { "pole", false })
    T.eq(says(c), "This trip: 2 home, 2 restocked / +100000 Glimmer")
    T.eq(rowOf(c).First.__font, "GameFontNormal")
  end)

  T.it("a width that nobody can tell is taken for enough", function()
    for _, width in ipairs({ "none", "secret" }) do
      local c = client()
      c.ctl.stringWidth = function(_, font)
        if width == "secret" then return font == "Number16Font" and SECRET or SECRET_NUMBER end
      end
      tell(c, { "button", { key = "Num Pad 5" } }, { "reel", { mouse = true } })
      pass(c, 0.2)
      T.eq(says(c), "[Num Pad 5] Cast")
      fishes(c, 1)
      pass(c, 0.2)
      tell(c, { "catch", 1, fish({ firstLive = true }), "Raw Bristle Whisker Catfish" })
      T.eq(says(c), "{6291} Raw Bristle Whisker Catfish / First for the Living Barrel · Sound · Restocked, +4 Glimmer")
    end
  end)
end)

local WITHOUT, ABOVE = { 0, 240 }, { 100, 208 }

T.describe("The fishing row's place", function()
  T.it("is 240 above the screen's lower edge until a line is out, and 8 above the cast bar from the next time on", function()
    local c = angler()
    castBar(c)
    T.deepEq(placeOf(c), WITHOUT)
    waits(c, 1)
    T.deepEq(placeOf(c), WITHOUT, "it does not move while it can be seen")
    endsLine(c)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), ABOVE)
    T.deepEq(lastCall(rowOf(c), "SetClampedToScreen"), { true })
  end)

  T.it("is read a frame after the line is out, when the bar stands", function()
    local c = angler()
    local bar = castBar(c)
    bar:Hide()
    tell(c, { "cast", 1 }, { "out", 1 })
    c.ctl.advance(1)
    send(c)
    T.eq(says(c), "(right) Right-click the bobber / at the splash")
    bar:Show()
    c.ctl.advance(0) -- the next frame, however soon
    bar:Hide()
    endsLine(c)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), ABOVE)
  end)

  T.it("follows a bar that was moved, once the row was gone", function()
    local c = angler()
    local bar = castBar(c)
    waits(c, 1)
    endsLine(c)
    waits(c, 2)
    bar.rect = { 572.8, 399.2, 166.4, 8.8 }
    bar.attachedToPlayerFrame = false -- so the client leaves it once it hung on the portrait
    pass(c, 1)
    T.deepEq(placeOf(c), ABOVE)
    endsLine(c)
    waits(c, 3)
    T.deepEq(placeOf(c), ABOVE, "it was moved after it was read")
    endsLine(c)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), { 0, 508 })
  end)

  T.it("stays while the bar is away between two lines", function()
    local c = angler()
    local bar = castBar(c)
    waits(c, 1)
    endsLine(c)
    bar:Hide()
    tell(c, { "pole", true })
    pass(c, 0.3)
    tell(c, { "cast", 2 })
    pass(c, 0.3)
    endsLine(c)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), ABOVE)
  end)

  T.it("is read when he has to turn to the bobber first, too", function()
    local c = angler({ reel = { key = "F" } })
    castBar(c)
    tell(c, { "cast", 1 }, { "out", 1 }, { "reach", false })
    pass(c, 1.1)
    T.eq(says(c), "Turn to the bobber")
    endsLine(c)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), ABOVE)
  end)

  T.it("stays when the line is gone before it can be read, and the bar with it", function()
    local c = angler()
    local bar = castBar(c)
    waits(c, 1)
    endsLine(c)
    tell(c, { "pole", true }, { "cast", 2 }, { "out", 2 })
    c.ctl.advance(1)
    send(c)
    T.eq(c.row.state, "wait")
    tell(c, { "pole", false })
    bar:Hide()
    pass(c, 0.3)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), ABOVE)
  end)

  T.it("is read once a line", function()
    local c = angler({ reel = { key = "F" } })
    local bar = castBar(c)
    waits(c, 1)
    bar.rect = { 572.8, 399.2, 166.4, 8.8 }
    tell(c, { "reach", false })
    pass(c, 0.1)
    tell(c, { "reach", true })
    pass(c, 0.1)
    endsLine(c)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), ABOVE)
  end)

  T.it("is where a row that fades out still stands", function()
    local c = angler()
    castBar(c)
    waits(c, 1)
    tell(c, { "pole", false })
    pass(c, 0.1)
    tell(c, { "pole", true })
    T.deepEq(placeOf(c), WITHOUT)
    pass(c, 0.2)
    T.eq(says(c), "[3] Cast")
  end)

  T.it("is the first one again when the bar does not tell of its own", function()
    local WAYS = {
      hidden = function(_, bar) bar:Hide() end,
      ["its parent hidden"] = function(c, bar)
        bar.__parent = c.env.CreateFrame("Frame")
        bar.__parent:Hide()
      end,
      ["on the portrait"] = function(_, bar) bar.attachedToPlayerFrame = true end,
      ["without a rect"] = function(_, bar) bar.rect = {} end,
      ["with words for a rect"] = function(_, bar) bar.rect = { "left", "bottom", "width", "height" } end,
      ["secret: its left edge"] = function(_, bar) bar.rect[1] = SECRET_NUMBER end,
      ["secret: its lower edge"] = function(_, bar) bar.rect[2] = SECRET_NUMBER end,
      ["secret: its width"] = function(_, bar) bar.rect[3] = SECRET_NUMBER end,
      ["secret: its height"] = function(_, bar) bar.rect[4] = SECRET_NUMBER end,
      ["secret: whether it can be seen"] = function(_, bar) bar.IsVisible = function() return SECRET end end,
      ["secret: where it hangs"] = function(_, bar) bar.IsAttachedToPlayerFrame = function() return SECRET end end,
      ["it fails"] = function(_, bar) bar.GetScaledRect = function() error("no rect") end end,
      ["it fails to say where it hangs"] = function(_, bar) bar.IsAttachedToPlayerFrame = function() error() end end,
      ["another addon's"] = function(c) c.env.PlayerCastingBarFrame = { IsVisible = function() return true end, GetScaledRect = function() return 653, 159, 9, 9 end } end,
      none = function(c) c.env.PlayerCastingBarFrame = nil end,
      ["left of the screen"] = function(_, bar) bar.rect[1] = -9000 end,
      ["right of the screen"] = function(_, bar) bar.rect[1] = 9000 end,
      ["below the screen"] = function(_, bar) bar.rect[2] = -9000 end,
      ["above the screen"] = function(_, bar) bar.rect[2] = 9000 end,
      ["the screen without a rect"] = function(c) rawset(c.env.UIParent, "GetScaledRect", function() end) end,
      ["secret: the screen's scale"] = function(c) rawset(c.env.UIParent, "GetEffectiveScale", function() return SECRET_NUMBER end) end,
    }
    for what, change in pairs(WAYS) do
      local c = angler()
      local bar = castBar(c)
      waits(c, 1)
      endsLine(c)
      change(c, bar)
      waits(c, 2)
      T.eq(c.isAsked == true, what:find("^secret") ~= nil, what) -- the client raises for one that is used
      T.deepEq(placeOf(c), ABOVE, what)
      endsLine(c)
      tell(c, { "pole", true })
      T.deepEq(placeOf(c), WITHOUT, what)
      T.deepEq(c.ctl.errors, {}, what)
    end
  end)

end)

T.describe("The fishing row comes and goes", function()
  T.it("in 0.2 s, and only then has work for each frame", function()
    local c = client()
    local seen = {}
    local function watch(steps)
      for _ = 1, steps do
        seen[#seen + 1] = ("%.2f%s"):format(rowOf(c):GetAlpha(), rowOf(c):GetScript("OnUpdate") and "*" or "")
        pass(c, 0.05)
      end
    end
    tell(c, { "button", { key = "3" } })
    watch(6)
    T.eq(table.concat(seen, " "), "0.00* 0.25* 0.50* 0.75* 1.00 1.00")
    seen = {}
    tell(c, { "cast", 1 })
    T.eq(#c.ctl.timers, 0, "and nothing waits for a time")
    watch(1)
    T.eq(seen[1], "1.00", "another row between casts stands there at once")
    tell(c, { "pole", false })
    seen = {}
    watch(6)
    T.eq(table.concat(seen, " "), "1.00* 0.75* 0.50* 0.25* 0.00 0.00")
    T.eq(rowOf(c):IsShown(), false)
    seen = {}
    tell(c, { "pole", true })
    watch(3)
    tell(c, { "pole", false })
    watch(1)
    tell(c, { "pole", true })
    watch(3)
    T.eq(table.concat(seen, " "), "0.00* 0.25* 0.50* 0.75* 0.50* 0.75* 1.00", "it turns round where it is")
    T.eq(rowOf(c):IsShown(), true)
    T.deepEq(c.sounds, {})
  end)

  T.it("in 0.2 s beside a game window too, such as the loot's own", function()
    local c = client()
    c.env.MerchantFrame:Show()
    tell(c, { "button", { key = "3" } })
    pass(c, 0.05)
    T.near(rowOf(c):GetAlpha(), 0.25)
  end)

  T.it("in one frame when that frame is long", function()
    local c = client()
    tell(c, { "button", { key = "3" } })
    rowOf(c):GetScript("OnUpdate")(rowOf(c), 5)
    T.eq(rowOf(c):GetAlpha(), 1)
    tell(c, { "pole", false })
    rowOf(c):GetScript("OnUpdate")(rowOf(c), 5)
    T.deepEq({ rowOf(c):GetAlpha(), rowOf(c):IsShown() }, { 0, false })
  end)

  T.it("at once when a fight begins, or one frame later if the client does not know of it yet", function()
    local c = angler()
    c.world.combat = true
    tell(c, { "hidden", "fight" })
    T.deepEq({ says(c), rowOf(c):IsShown(), rowOf(c):GetScript("OnUpdate") }, { "-", false })
    c.world.combat = false
    tell(c, { "hidden", nil })
    pass(c, 0.2)
    T.eq(says(c), "[3] Cast")
    tell(c, { "hidden", "fight" })
    c.world.combat = true
    pass(c, 0.05)
    T.deepEq({ says(c), rowOf(c):IsShown(), rowOf(c):GetScript("OnUpdate") }, { "-", false })
  end)

  T.it("at once in an instance too", function()
    local c = angler()
    c.world.instance = true
    tell(c, { "hidden", "instance" })
    T.deepEq({ says(c), rowOf(c):IsShown(), rowOf(c):GetScript("OnUpdate") }, { "-", false })
  end)

  T.it("and nothing in it moves from the wait to the loot", function()
    for _, reel in ipairs({ { mouse = true }, { key = "F" } }) do
      local c = angler({ reel = reel })
      castBar(c)
      tell(c, { "cast", 1 }, { "out", 1 }, { "reach", true })
      pass(c, 1)
      local f = rowOf(c)
      local function look()
        local out = { says(c):gsub("^[%[%(].-[%]%)] ", ""), f:GetAlpha(), placeOf(c) }
        for _, s in ipairs({ f.One, f.First, f.Name, f.Second }) do out[#out + 1] = { s:IsShown(), s.__font, s.__points, s:GetWidth() } end
        return out
      end
      local before = look()
      for _ = 1, 20 do
        pass(c, 1)
        T.deepEq(look(), before)
        T.eq(f:GetScript("OnUpdate"), nil)
      end
      tell(c, { "gone", 1 })
      T.deepEq(look(), before, "the words stay")
      tell(c, { "loot", 1 })
      T.deepEq(look(), before)
      T.deepEq({ f.Cap:IsShown(), f.Mouse:IsShown() }, { false, false })
      tell(c, { "catch", 1, fish(), "Raw Brilliant Smallfish" })
      T.deepEq(placeOf(c), WITHOUT, "nor does the row for the catch, though it knows the bar's place by now")
    end
  end)
end)

T.describe("A click on the fishing row", function()
  T.it("goes through it, but on the trip's closing line opens the trip summary", function()
    local c = angler()
    local f = rowOf(c)
    local function click() f:GetScript("OnClick")(f, "LeftButton") end
    T.eq(f:GetObjectType(), "Button", "a plain frame of the client's knows no click")
    local mine = {} -- the row's frames: itself, the cap and the picture
    for _, frame in ipairs(c.frames) do if frame == f or rawget(frame, "__parent") == f then mine[#mine + 1] = frame end end
    T.eq(#mine, 3)
    local function takesMouse()
      for i = 2, 3 do T.eq((lastCall(mine[i], "EnableMouse") or { false })[1], false) end
      return lastCall(f, "EnableMouse")[1]
    end
    -- Every other state, one after the other: the facts, and how long the row needs to say it. A click on it does nothing.
    for _, step in ipairs({ { "cast", 0 }, { "hint", 0, { "button", { none = true } } }, { "casting", 0, { "cast", 1 }, { "out", 1 } }, { "wait", 1 },
      { "turn", 0, { "reel", { key = "F" } }, { "reach", false } }, { "wait", 0, { "reach", true } }, { "reeled", 0, { "gone", 1 } },
      { "full", 0, { "full", 1 } }, { "catch", 0, { "catch", 1, fish(), "Raw Brilliant Smallfish" }, { "closed", 1 } },
      { "early", 2, { "cast", 2 }, { "out", 2 }, { "miss", 2, "early" } }, { "escaped", 2, { "cast", 3 }, { "out", 3 }, { "miss", 3, "escaped" } } }) do
      tell(c, unpack(step, 3))
      pass(c, step[2])
      T.eq(c.row.state, step[1])
      T.eq(takesMouse(), false, step[1])
      for _, frame in ipairs(mine) do T.eq(frame:GetScript("OnUpdate"), nil, step[1]) end
      click() -- the client may still bring one that fell on the last row
      T.deepEq(c.opened, {}, step[1])
    end
    tell(c, { "pole", false })
    T.eq(says(c), "This trip: 1 restocked / +4 Glimmer")
    T.eq(takesMouse(), true)
    for _, frame in ipairs(mine) do T.eq(frame:GetScript("OnUpdate"), nil) end
    T.deepEq(lastCall(f, "SetHitRectInsets"), { 40, 0, 0, 0 }, "and beside the plate, where the key would be, it goes through still")
    click()
    T.deepEq(c.opened, { "trip" })
    T.deepEq(c.presence, { "click" })
    pass(c, 4)
    T.eq(takesMouse(), false, "not while it fades out")
    click()
    T.eq(#c.opened, 1)
    -- All of that in silence, and with four pictures of its own: the plate, the mouse, the fish and its border.
    T.deepEq(c.sounds, {})
    local pictures = 0
    for _, part in ipairs(c.textures) do
      for _, frame in ipairs(mine) do if rawget(part, "__parent") == frame then pictures = pictures + 1 end end
      T.eq(lastCall(part, "SetBlendMode"), nil, "no glow")
    end
    T.eq(pictures, 4)
  end)
end)

-- Edit Mode --------------------------------------------------------------------------------------------------------------

local EXAMPLE = "Fishing row / Drag to move, right-click to reset"
local NAME = "AzerothAquariumLine"

-- Blizzard says that Edit Mode opens, and a frame later that has been drawn, or that it closes.
local function editMode(c, isOpen, draw)
  c.env.EventRegistry:TriggerEvent(isOpen and "EditMode.Enter" or "EditMode.Exit")
  if isOpen then (draw or pass)(c, 0.05) end
end

-- The mouse on the row. The client brings a frame only what it is registered for, and nothing while it takes no mouse.
local function takes(c, method, button)
  local f = rowOf(c)
  T.eq(f:IsVisible() and lastCall(f, "EnableMouse")[1], true, "it takes the mouse")
  T.truthy((" " .. table.concat(lastCall(f, method) or {}, " ") .. " "):find(" " .. button .. " ", 1, true), method .. " " .. button)
end
local function clicks(c, button)
  takes(c, "RegisterForClicks", button .. "Up")
  rowOf(c):GetScript("OnClick")(rowOf(c), button)
end
local function dragStarts(c)
  takes(c, "RegisterForDrag", "LeftButton")
  T.deepEq(lastCall(rowOf(c), "SetMovable"), { true })
  rowOf(c):GetScript("OnDragStart")(rowOf(c), "LeftButton")
end
-- The client gives a frame that it has moved an anchor to the screen.
local function dragTo(c, point, relativePoint, x, y)
  rowOf(c):ClearAllPoints()
  rowOf(c):SetPoint(point, c.env.UIParent, relativePoint, x, y)
end
local function drops(c) rowOf(c):GetScript("OnDragStop")(rowOf(c)) end
local function drag(c, ...)
  dragStarts(c)
  dragTo(c, ...)
  drops(c)
end
-- Whether the row hangs on the mouse. After each move it must be out of the client's own layout cache.
local function hangs(c)
  local last, was
  for _, call in ipairs(rowOf(c).__calls) do
    if call[1] == "StartMoving" or call[1] == "StopMovingOrSizing" or call[1] == "SetUserPlaced" then last, was = call, last end
  end
  if not last or last[1] == "StartMoving" then return last ~= nil end
  T.deepEq({ was[1], last[1], last[2] }, { "StopMovingOrSizing", "SetUserPlaced", false })
  return false
end
local function anchor(c)
  local f = rowOf(c)
  T.eq(#f.__points, 1)
  local point, of, relativePoint, x, y = unpack(f.__points[1])
  T.eq(of, c.env.UIParent)
  return { point = point, relativePoint = relativePoint, x = x, y = y }
end
local function at(point, relativePoint, x, y) return { point = point, relativePoint = relativePoint, x = x, y = y } end

-- The row goes, and comes back from nothing.
local function comesAgain(c)
  endsLine(c)
  tell(c, { "pole", true })
  pass(c, 0.2)
end

T.describe("In Edit Mode the fishing row", function()
  T.it("shows an example, also to one who has never taken a pole, and nothing once it is closed", function()
    local c = client()
    tell(c, { "pole", false })
    editMode(c, true)
    pass(c, 0.2)
    T.eq(says(c), EXAMPLE)
    T.deepEq(placeOf(c), WITHOUT)
    T.eq(rowOf(c):GetScript("OnUpdate"), nil)
    editMode(c, false)
    T.eq(lastCall(rowOf(c), "EnableMouse")[1], false, "from the first moment on")
    pass(c, 0.2)
    T.deepEq({ says(c), rowOf(c):IsShown() }, { "-", false })
    for _, frame in ipairs(c.frames) do T.eq(frame:IsVisible() and frame:GetScript("OnUpdate") or nil, nil, "no work for each frame") end
  end)

  T.it("says nothing of what happens meanwhile, and what is true then as soon as it is closed", function()
    local c = angler()
    tell(c, { "cast", 1 }, { "out", 1 })
    editMode(c, true)
    T.eq(says(c), EXAMPLE)
    T.eq(rowOf(c):GetFrameStrata(), "HIGH", "above the frames of Edit Mode that take the mouse")
    pass(c, 2)
    tell(c, { "gone", 1 }, { "loot", 1 }, { "catch", 1, fish(), "Raw Brilliant Smallfish" }, { "closed", 1 })
    T.eq(c.row.state, "catch")
    T.eq(says(c), EXAMPLE)
    editMode(c, false)
    T.eq(says(c), "{6291} Raw Brilliant Smallfish / Sound · Restocked, +4 Glimmer")
    T.eq(rowOf(c):GetFrameStrata(), "MEDIUM")
    T.deepEq(placeOf(c), WITHOUT)
    editMode(c, true)
    tell(c, { "pole", false })
    T.eq(c.row.closing, true)
    clicks(c, "LeftButton")
    T.deepEq(c.opened, {}, "a click on the example opens nothing")
    drag(c, "TOPLEFT", "TOPLEFT", 40, -60)
    editMode(c, false)
    T.eq(says(c), "This trip: 1 restocked / +4 Glimmer")
    clicks(c, "RightButton")
    T.deepEq({ c.opened, anchor(c) }, { {}, at("TOPLEFT", "TOPLEFT", 40, -60) }, "it is no example any more")
    dragStarts(c)
    T.eq(hangs(c), false)
    clicks(c, "LeftButton")
    T.deepEq(c.opened, { "trip" })
    editMode(c, true)
    pass(c, 3.9)
    T.truthy(c.row)
    c.ctl.advance(0.5)
    send(c)
    T.deepEq({ c.row, says(c) }, { nil, EXAMPLE })
  end)

  -- Quick Keybind Mode, opened from an action bar, hides Blizzard's window and locks Edit Mode without a word: no "EditMode.Exit" (NOW/
  -- Blizzard_EditMode/Shared/EditModeSystemTemplates.lua:1204-1207, EditModeManager.lua:140-165).
  T.it("shows none while Blizzard has put its own window away for a while, and lets go of it", function()
    local c = angler()
    local window = c.env.CreateFrame("Frame", "EditModeManagerFrame", c.env.UIParent)
    editMode(c, true)
    T.eq(says(c), EXAMPLE)
    dragStarts(c)
    window:Hide()
    pass(c, 0.05)
    T.deepEq({ says(c), hangs(c) }, { "[3] Cast", false }, "and what is true meanwhile")
    window:Show()
    pass(c, 0.05)
    T.eq(says(c), EXAMPLE)
    for what, answer in pairs({ secret = function() return SECRET end, failing = function() error("no answer") end }) do
      rawset(window, "IsShown", answer)
      pass(c, 0.05)
      T.eq(says(c), EXAMPLE, what)
    end
  end)

  -- docs/design/ui-style.md Rule 6: "save the position on drop".
  T.it("can be dragged, and is there from then on, in later sessions too", function()
    local c = angler()
    castBar(c)
    editMode(c, true)
    dragStarts(c)
    T.eq(hangs(c), true)
    dragTo(c, "TOPLEFT", "TOPLEFT", 40.5, -60.5)
    T.deepEq(c.ns.db.settings.places, {}, "it is still under the mouse")
    drops(c)
    T.eq(hangs(c), false)
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("TOPLEFT", "TOPLEFT", 41, -60) }, "in whole numbers")
    editMode(c, false)
    T.eq(says(c), "[3] Cast")
    T.deepEq(anchor(c), at("TOPLEFT", "TOPLEFT", 40.5, -60.5), "it does not jump")
    waits(c, 1)
    comesAgain(c)
    T.deepEq(anchor(c), at("TOPLEFT", "TOPLEFT", 41, -60), "wherever the cast bar is")
    editMode(c, true)
    drag(c, "BOTTOM", "CENTER", -3.4, 7)
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("BOTTOM", "CENTER", -3, 7) })

    local later = client({ settings = c.env.CopyTable(c.ns.db.settings) })
    castBar(later)
    tell(later, { "button", { key = "3" } })
    T.deepEq(anchor(later), at("BOTTOM", "CENTER", -3, 7))
    comesAgain(later)
    editMode(later, true)
    T.deepEq(anchor(later), at("BOTTOM", "CENTER", -3, 7))
    T.deepEq(later.ns.db.settings, c.ns.db.settings)
  end)

  T.it("goes back above the cast bar with a right click, as that stands now", function()
    local c = angler()
    local bar = castBar(c)
    editMode(c, true)
    drag(c, "TOPLEFT", "TOPLEFT", 40, -60)
    clicks(c, "LeftButton")
    T.deepEq(anchor(c), at("TOPLEFT", "TOPLEFT", 40, -60))
    clicks(c, "RightButton")
    T.deepEq(placeOf(c), ABOVE)
    T.deepEq(c.ns.db.settings.places, {})
    bar.rect = { 572.8, 399.2, 166.4, 8.8 }
    clicks(c, "RightButton")
    T.deepEq(placeOf(c), { 0, 508 })
    editMode(c, false)
    comesAgain(c)
    T.deepEq(placeOf(c), { 0, 508 })
    editMode(c, true)
    dragStarts(c)
    dragTo(c, "TOPLEFT", "TOPLEFT", 40, -60)
    clicks(c, "RightButton")
    T.eq(hangs(c), false, "he takes it back while it hangs on the mouse")
    drops(c)
    T.deepEq(placeOf(c), { 0, 508 })
    T.deepEq(c.ns.db.settings.places, {})
  end)

  T.it("stands above the cast bar the first time already, for Edit Mode shows that too, at the latest a frame later", function()
    local c = client()
    tell(c, { "pole", false })
    local bar = castBar(c)
    bar:Hide()
    editMode(c, true, function()
      bar:Show()
      pass(c, 0.05)
    end)
    T.deepEq(placeOf(c), ABOVE)
  end)

  T.it("is dropped where it hangs when Edit Mode is closed first", function()
    local c = angler()
    editMode(c, true)
    dragStarts(c)
    dragTo(c, "LEFT", "LEFT", 30, 5)
    editMode(c, false)
    T.deepEq({ says(c), hangs(c) }, { "[3] Cast", false })
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("LEFT", "LEFT", 30, 5) })
  end)

  -- Blizzard's Edit Mode stays open through a fight: nothing in EditModeManager.lua hears of one.
  T.it("goes in the next frame when a fight begins, lets go of the mouse, and is an example again after it", function()
    local c = client()
    tell(c, { "pole", false })
    editMode(c, true)
    pass(c, 0.2)
    dragStarts(c)
    dragTo(c, "LEFT", "LEFT", 30, 5)
    c.world.combat = true
    pass(c, 0.05)
    T.deepEq({ says(c), rowOf(c):IsShown(), hangs(c), lastCall(rowOf(c), "EnableMouse")[1] }, { "-", false, false, false })
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("LEFT", "LEFT", 30, 5) })
    drops(c) -- the mouse button comes up later
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("LEFT", "LEFT", 30, 5) })
    pass(c, 5)
    T.eq(says(c), "-")
    c.world.combat = false
    pass(c, 0.3)
    T.eq(says(c), EXAMPLE)
    c.world.combat = true
    pass(c, 0.05)
    editMode(c, false)
    c.world.combat = false
    pass(c, 1)
    T.eq(says(c), "-")
  end)

  T.it("is not there when it opens in a fight or in an instance, and gives way to what hides a popup", function()
    for what, set in pairs({ combat = function(c, on) c.world.combat = on end, instance = function(c, on) c.world.instance = on end,
      loading = function(c, on) c.ns.Away.loading = on end, watch = function(c, on) c.ns.TankWindow.IsWatching = function() return on end end,
      window = function(c, on) c.env.MerchantFrame:SetShown(on) end }) do
      local c = client()
      tell(c, { "pole", false })
      set(c, true)
      editMode(c, true)
      T.eq(c.ns.Popups.Blocked(), what)
      pass(c, 0.3)
      T.eq(rowOf(c) and says(c) or "-", "-", what)
      set(c, false)
      pass(c, 0.3)
      T.eq(says(c), EXAMPLE, what)
      set(c, true)
      pass(c, 0.05)
      T.eq(says(c), "-", what)
    end
  end)

  T.it("lets go of the mouse when the whole interface is hidden", function()
    local c = client()
    editMode(c, true)
    dragStarts(c)
    dragTo(c, "LEFT", "LEFT", 30, 5)
    rowOf(c):GetScript("OnHide")(rowOf(c)) -- the client runs it for a frame whose parent is hidden, and this stub does not
    T.eq(hangs(c), false)
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("LEFT", "LEFT", 30, 5) })
  end)

  T.it("shows no example while the row is switched off", function()
    local c = client()
    tell(c, { "pole", false })
    c.ns.db.settings.line = false
    editMode(c, true)
    pass(c, 0.3)
    T.eq(rowOf(c), nil)
    c.ns.db.settings.line = true
    pass(c, 0.3)
    T.eq(says(c), EXAMPLE)
    c.ns.db.settings.line = false
    pass(c, 0.3)
    T.eq(says(c), "-")
  end)

  -- ns.readOnly: a newer addon wrote the save (Main.lua).
  T.it("keeps its place for the session alone beside a newer addon's save, and writes nothing into that", function()
    local saved = at("TOP", "TOP", 7, -8)
    local c = client({ settings = { sound = true, popups = true, line = true, places = { [NAME] = saved } } })
    c.ns.readOnly = true
    editMode(c, true)
    T.deepEq(anchor(c), saved)
    drag(c, "LEFT", "LEFT", 90, 15)
    editMode(c, false)
    comesAgain(c)
    T.deepEq(anchor(c), at("LEFT", "LEFT", 90, 15))
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("TOP", "TOP", 7, -8) })
    editMode(c, true)
    clicks(c, "RightButton")
    editMode(c, false)
    comesAgain(c)
    T.deepEq(placeOf(c), WITHOUT)
    T.deepEq(c.ns.db.settings.places, { [NAME] = at("TOP", "TOP", 7, -8) })
  end)

  T.it("keeps its own place when what is saved, or what the client says of a move, is no place", function()
    for what, places in pairs({ ["a word"] = { [NAME] = "TOP" }, ["half a place"] = { [NAME] = { point = "TOP", x = 1, y = 2 } },
      ["a fraction"] = { [NAME] = at("TOP", "TOP", 7.5, -8) }, ["no table"] = 5 }) do
      local c = client({ settings = { line = true, places = places } })
      editMode(c, true)
      T.deepEq(placeOf(c), WITHOUT, what)
    end
    for what, answer in pairs({ nothing = function() end, secret = function() return "TOP", nil, "TOP", SECRET, SECRET end,
      ["a point nobody knows"] = function() return "MIDDLE", nil, "TOP", 1, 2 end }) do
      local c = client()
      editMode(c, true)
      dragStarts(c)
      rawset(rowOf(c), "GetPoint", answer)
      drops(c)
      T.deepEq(c.ns.db.settings.places, {}, what)
      editMode(c, false)
      comesAgain(c)
      T.deepEq(placeOf(c), WITHOUT, what)
    end
  end)

  T.it("cannot be moved on a client that does not tell of Edit Mode, and is there all the same", function()
    local c = client({ early = function(env) env.EventRegistry = nil end })
    tell(c, { "button", { key = "3" } })
    pass(c, 0.2)
    T.eq(says(c), "[3] Cast")
    T.deepEq(c.ctl.errors, {})
  end)
end)

-- How high the lower edge of the toast is: the one Button on the screen that is 276 wide.
local function toastOf(c)
  local toast
  for _, frame in ipairs(c.frames) do
    if frame:GetObjectType() == "Button" and frame:GetWidth() == 276 and frame:IsVisible() then toast = frame end
  end
  T.eq(#toast.__points, 1)
  T.deepEq({ toast.__points[1][1], toast.__points[1][2] }, { "BOTTOM", 0 })
  return toast.__points[1][3]
end
-- A new species is caught, and its toast goes again.
local function toastOfCatch(c)
  c.ns.bus:Emit("LIVING_CATCH", fish({ firsts = { species = true }, w = 600 }))
  local height = toastOf(c)
  pass(c, 6)
  return height
end

-- docs/design/fishing-moment.md section 3, "The toast": "its lower edge 12 above the row", which is 32 high.
T.describe("The toast above the fishing row", function()
  T.it("stands 12 above the place where the row is, and where it comes next", function()
    local c = client()
    tell(c, { "pole", false })
    T.eq(toastOfCatch(c), 240 + 44, "there has been no row yet")
    c = angler()
    local bar = castBar(c)
    T.eq(toastOfCatch(c), 240 + 44)
    waits(c, 1)
    T.eq(toastOfCatch(c), 240 + 44, "the row will come at 208, but it stands at 240 still")
    endsLine(c)
    T.eq(toastOfCatch(c), 208 + 44, "and now it is gone")
    comesAgain(c)
    T.eq(toastOfCatch(c), 208 + 44)
    bar.rect = { 572.8, 399.2, 166.4, 8.8 }
    waits(c, 2)
    T.deepEq(placeOf(c), ABOVE)
    T.eq(toastOfCatch(c), 508 + 44, "with the next line the row may come there, under the toast")
    bar.rect = { 572.8, 700, 166.4, 8.8 }
    waits(c, 3)
    T.deepEq(placeOf(c), ABOVE)
    T.eq(toastOfCatch(c), 208 + 44, "no toast fits above where it comes next, but one does above where it is")
    bar.rect = { 572.8, 79.2, 166.4, 8.8 }
    waits(c, 4)
    comesAgain(c)
    T.deepEq(placeOf(c), { 0, 108 })
    T.eq(toastOfCatch(c), 250, "its own place, which is higher")
  end)

  T.it("stands at its own place, 250, when the player has moved the row or switched it off", function()
    local c = angler()
    editMode(c, true)
    drag(c, "TOPLEFT", "TOPLEFT", 40, -60)
    editMode(c, false)
    T.eq(toastOfCatch(c), 250)
    editMode(c, true)
    clicks(c, "RightButton")
    editMode(c, false)
    T.eq(toastOfCatch(c), 284)
    c.ns.db.settings.line = false
    T.eq(toastOfCatch(c), 250)
  end)
end)

-- The whole addon ------------------------------------------------------------------------------------------------------

local POLE, FISHING, SMALLFISH, ELWYNN = 6256, 7620, 6291, 1429
local BOBBER = "GameObject-0-1-2-3-35591-00000B0B01"

-- A login at 1000 with a pole in the hand and Fishing on key 3, on this save of the account's (none: a new install).
local function login(account)
  local env, ctl = W.new()
  local c = { env = env, ctl = ctl, frames = {}, world = {}, sounds = {} }
  ctl.clock, ctl.zone.map = 1000, ELWYNN
  env.UIParent:SetSize(1600, 900)
  ctl.items[POLE], ctl.equip[16] = { instant = { POLE, "", "", "", 0, 2, 20 } }, POLE
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("InCombatLockdown", function() return c.world.combat == true end)
  ctl.api("IsInInstance", function() return false, "none" end)
  ctl.api("C_RestrictedActions.GetAddOnRestrictionState", function() return 0 end)
  ctl.api("C_Item.GetItemIconByID", function(id) return ICONS + id end)
  ctl.bars()
  ctl.known[FISHING], ctl.slots[3], ctl.keys = true, { "spell", FISHING }, { { "3", "ACTIONBUTTON3" } }
  local create = env.CreateFrame
  env.CreateFrame = function(...)
    c.frames[#c.frames + 1] = create(...)
    return c.frames[#c.frames]
  end
  c.ns, c.fire = W.loadAddon(env, nil, { AzerothAquariumDB = account }), ctl.fire
  c.fire("ADDON_LOADED", "AzerothAquarium")
  c.ns.bus:On("LINE_ROW", function(row) c.row = row end)
  c.fire("PLAYER_LOGIN")
  return c
end

-- The time goes on, and 20 times a second the frames on the screen hear of it.
local function goes(c, seconds)
  local start = c.ctl.clock
  for i = 1, math.floor(seconds * 20 + 0.5) do
    c.ctl.advance(start + i / 20 - c.ctl.clock)
    for _, f in ipairs(c.frames) do
      local update = f:IsVisible() and f:GetScript("OnUpdate")
      if update then update(f, 0.05) end
    end
  end
end

local function casts(c, guid)
  local now = c.ctl.clock
  c.fire("UNIT_SPELLCAST_SENT", "player", "", guid, FISHING)
  c.ctl.channel = { "Fishing", now * 1000, (now + 30) * 1000, FISHING }
  c.fire("UNIT_SPELLCAST_CHANNEL_START", "player", nil, FISHING)
end

T.describe("A trip in the client", function()
  T.it("from the first word to the trip summary", function()
    local c = login()
    goes(c, 0.2)
    T.eq(says(c), "[3] Cast / A fish you have not met lives here.")
    casts(c, "Cast-1")
    T.eq(says(c), "Casting")
    goes(c, 2)
    T.eq(says(c), "(right) Right-click the bobber at the splash")
    c.ctl.channel = nil
    c.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, FISHING)
    T.eq(says(c), "Right-click the bobber at the splash")
    c.ctl.loot = { isFishing = true, slots = { { link = "|cffffffff|Hitem:" .. SMALLFISH .. "|h[Raw Brilliant Smallfish]|h|r", sources = { BOBBER, 1 } } } }
    c.fire("LOOT_READY", false)
    c.ctl.loot = nil
    c.fire("LOOT_CLOSED")
    c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = SMALLFISH, qty = 1, mapID = ELWYNN, windowAt = c.ctl.clock, windowID = 1 })
    T.eq(says(c):match("^{6291} Raw Brilliant Smallfish / New species · .*Joined the tank$") ~= nil, true, says(c))
    goes(c, 1)
    c.ctl.equip[16] = nil
    c.fire("PLAYER_EQUIPMENT_CHANGED", 16, true)
    T.eq(says(c):match("^This trip: 1 home / %+%d+ Glimmer$") ~= nil, true, says(c))
    local opened = 0
    c.ns.TripSummary.Show = function() opened = opened + 1 end -- the panel has its own tests
    rowOf(c):GetScript("OnClick")(rowOf(c), "LeftButton")
    T.eq(opened, 1)
    goes(c, 4.2)
    T.eq(says(c), "-")
    T.deepEq(c.ctl.errors, {})
    T.deepEq(c.ns.db.capture.errors, {})
  end)

  T.it("is without the row from the moment it is switched off, also over a line that is out", function()
    local c = login()
    casts(c, "Cast-1")
    goes(c, 2)
    c.ns.db.settings.line = false
    c.ns.LineEars.Refresh()
    goes(c, 0.2)
    T.eq(says(c), "-")
    T.eq(rowOf(c):IsShown(), false)
    goes(c, 5)
    T.eq(rowOf(c):IsShown(), false)
    c.ns.db.settings.line = true
    c.ns.LineEars.Refresh()
    goes(c, 0.2)
    T.eq(says(c), "(right) Right-click the bobber at the splash")
    T.deepEq(c.ctl.errors, {})
  end)

  -- docs/design/fishing-moment.md section 4: "None of ours from cast to loot".
  T.it("has no sound of ours while a line is out, though nobody told that it went out", function()
    local c = login()
    c.env.MerchantFrame:Show()
    c.ns.bus:Emit("LIVING_CATCH", fish({ firsts = { species = true }, w = 600, xp = 3, levels = {} }))
    goes(c, 0.5)
    c.ctl.channel = { "Fishing", c.ctl.clock * 1000, (c.ctl.clock + 30) * 1000, FISHING }
    c.env.MerchantFrame:Hide()
    goes(c, 0.4)
    T.eq(toastOf(c), 284, "the toast is there")
    T.deepEq({ c.sounds, c.ctl.errors, c.ns.db.capture.errors }, { {}, {}, {} })
  end)

  T.it("is dragged in Edit Mode, also with a line out, gives way to a fight, and is there after a /reload", function()
    local c = login()
    casts(c, "Cast-1")
    goes(c, 2)
    editMode(c, true, goes)
    T.eq(says(c), EXAMPLE)
    dragStarts(c)
    dragTo(c, "TOP", "TOP", 12.5, -30.25)
    rawset(rowOf(c), "GetPoint", function() return "TOP", nil, "TOP", 12.5, -30.25 end)
    c.world.combat = true
    c.fire("PLAYER_REGEN_DISABLED")
    goes(c, 0.05)
    T.deepEq({ says(c), hangs(c), rowOf(c):IsShown() }, { "-", false, false })
    c.world.combat, c.ctl.channel = false, nil
    c.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, FISHING)
    c.fire("PLAYER_REGEN_ENABLED")
    goes(c, 0.3)
    T.eq(says(c), EXAMPLE)
    editMode(c, false)
    goes(c, 5) -- the fight hid what came of the line
    T.eq(says(c):match("^%[3%] Cast"), "[3] Cast", says(c))
    T.deepEq(anchor(c), at("TOP", "TOP", 13, -30))
    c.fire("PLAYER_LOGOUT")
    T.deepEq({ c.ctl.errors, c.ns.db.capture.errors }, { {}, {} })
    local saved = c.env.CopyTable(c.env.AzerothAquariumDB)
    T.deepEq(saved.settings.places, { [NAME] = at("TOP", "TOP", 13, -30) })
    local again = login(saved)
    goes(again, 0.2)
    T.eq(says(again):match("^%[3%] Cast"), "[3] Cast")
    T.deepEq(anchor(again), at("TOP", "TOP", 13, -30))
  end)

  T.it("takes its key away at once as he jumps, and not with the fade", function()
    local c = login()
    casts(c, "Cast-1")
    goes(c, 2)
    T.eq(says(c), "(right) Right-click the bobber at the splash")
    c.ctl.falling, c.ctl.channel = true, nil
    c.fire("UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, FISHING)
    T.eq(says(c), "Right-click the bobber at the splash")
    goes(c, 0.2)
    T.eq(says(c), "-")
    c.ctl.falling = nil
    goes(c, 1)
    T.eq(says(c):match("^[^/]*"), "[3] Cast ")
    c.fire("PLAYER_DEAD")
    T.eq(says(c):match("^[^/]*"), "Cast ")
  end)

  T.it("sends nobody to a window that does not open any more, not even while it fades", function()
    local c = angler()
    tell(c, { "button", { none = true, book = "K" } })
    T.eq(says(c), "Fishing is in your Professions window / Press K and drag it to your bar")
    tell(c, { "hidden", "dead" })
    T.eq(says(c), "Fishing is in your Professions window")
    pass(c, 0.2)
    T.eq(says(c), "-")
  end)

  T.it("names no key that Quick Keybind has, when that was opened from Edit Mode", function()
    local c = login()
    local window = c.env.CreateFrame("Frame", "EditModeManagerFrame", c.env.UIParent)
    editMode(c, true, goes)
    T.eq(says(c), EXAMPLE)
    window:Hide()
    c.env.CreateFrame("Frame", "QuickKeybindFrame", c.env.UIParent)
    c.env.EventRegistry:TriggerEvent("QuickKeybindFrame.QuickKeybindModeEnabled")
    goes(c, 0.05)
    T.eq(says(c):match("^[^/]*"), "Cast ")
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("makes no row for one who never takes a pole", function()
    local c = login()
    T.truthy(rowOf(c))
    local env, ctl = W.new()
    ctl.api("InCombatLockdown", function() return false end)
    ctl.api("IsInInstance", function() return false, "none" end)
    W.boot(env)
    ctl.advance(60)
    T.eq(rawget(env, "AzerothAquariumLine"), nil)
  end)
end)
