-- UI/TripSummary: the fishing trip in one small panel (docs/design/brief.md#decided-lean-ups-2026-12-01: bad-luck protection
-- shows on hover alone; docs/design/ui-style.md section 3, "The trip summary"; docs/design/gdd.md:227 and :259;
-- docs/design/keepers-path.md section 5.3). Driven as the game drives it: by the bus events of docs/design/living-barrel.md
-- section 5 with results made by hand, by ns.TripSummary's three calls and by the mouse. The trip's own arithmetic is
-- tests/test_trip.lua's. Stub-verified only: how it looks is for ui-style.md section 9's probes.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

-- What the panel uses of the addon, in the TOC's order. "A login" at the end runs the whole.
local FILES = {}
for _, path in ipairs({ "Core/Init", "Core/Util", "Core/EventBus", "Sim/Rolls", "Sim/Pity", "Sim/Resident", "Sim/Keeper",
  "Sim/Trip", "Data/Constants", "Data/KeeperPath", "Adapters/WoWEnv", "UI/Kit", "UI/TripSummary" }) do
  FILES[#FILES + 1] = assert(loadfile("AzerothAquarium/" .. path .. ".lua"))
end

-- Blizzard's list and its scroll bar, as far as the panel uses them. Sources: UI/Blizzard_SharedXML/Shared/Scroll/ (UI/ as in
-- ui-style.md's path keys). The two tell each other how far the list is scrolled, as a share from 0 to 1.
local EPSILON = 1e-6
local function share(v)
  if v ~= v then error("the list was told no number", 3) end -- 0 / 0
  return math.max(0, math.min(1, v))
end
local function stepOf(view) return view.extent + view.spacing end

W.addTemplate("WowScrollBoxList", {
  source = "UI/Blizzard_SharedXML/Shared/Scroll/ScrollTemplates.xml:4-9, ScrollBox.xml:20-50, ScrollBox.lua, "
    .. "ScrollBoxListView.lua:692-768, ScrollBoxStride.lua:77-152",
  methods = {
    GetDerivedScrollRange = function(self) return math.max(0, self.extent - self:GetHeight()) end, -- ScrollBox.lua:389-397
    GetDerivedScrollOffset = function(self) return self:GetDerivedScrollRange() * self.scrolled end,
    SetScrollPercentage = function(self, percentage)
      if math.abs(percentage - self.scrolled) < EPSILON then return end
      self.scrolled = share(percentage)
      self:Update()
    end,
    ScrollToOffset = function(self, offset) -- ScrollBox.lua:421-427
      local range = self:GetDerivedScrollRange()
      if range > 0 then self:SetScrollPercentage(offset / range) end
    end,
    -- The offset stays as it was (ScrollBox.lua:154-194), or the list goes to its top. Every row is dressed again.
    SetDataProvider = function(self, provider, retainScrollPosition)
      if not (self.view and self.view.initializer) then error("the list has no view, or nothing to dress its rows with", 2) end
      local before, n = self:GetDerivedScrollOffset(), #provider.collection
      self.data, self.extent = provider.collection, math.max(0, n * stepOf(self.view) - self.view.spacing)
      local range = self:GetDerivedScrollRange()
      self.scrolled, self.first = range > 0 and share(before / range) or 0, false
      self:Update()
      if not retainScrollPosition then self:SetScrollPercentage(0) end
    end,
    ForEachFrame = function(self, func) -- a true answer ends it (ScrollBoxListView.lua:150-159)
      for i, row in ipairs(self.shown) do
        if func(row, self.data[self.first + i - 1]) then return end
      end
    end,
    Update = function(self) -- ScrollBox.lua:762-798: a frame for each row in sight, even in part
      local offset, step, n = self:GetDerivedScrollOffset(), stepOf(self.view), #self.data
      local at = math.floor(offset + 0.5)
      local first = 1 + math.floor(at / step)
      if first * step - self.view.spacing < at then first = first + 1 end
      local last = math.min(n, first)
      while last < n and last * step < at + self:GetHeight() do last = last + 1 end
      if first ~= self.first or last ~= self.last then
        self.first, self.last = first, last
        for i = #self.shown, 1, -1 do
          self.shown[i]:Hide()
          self.pool[#self.pool + 1] = table.remove(self.shown)
        end
        for i = first, last do
          local row = table.remove(self.pool) or self.env.CreateFrame("Frame", nil, self.ScrollTarget)
          self.shown[#self.shown + 1] = row
          row:SetHeight(self.view.extent)
          row:ClearAllPoints()
          row:SetPoint("TOPLEFT", self.ScrollTarget, "TOPLEFT", 0, -(i - first) * step)
          row:SetPoint("TOPRIGHT", self.ScrollTarget, "TOPRIGHT", 0, -(i - first) * step)
          row:Show()
        end
        for i, row in ipairs(self.shown) do self.view.initializer(row, self.data[first + i - 1]) end
      end
      self.ScrollTarget:ClearAllPoints()
      self.ScrollTarget:SetPoint("TOPLEFT", self, "TOPLEFT", 0, offset - (first - 1) * step)
      self.ScrollTarget:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, offset - (first - 1) * step)
      local range = self:GetDerivedScrollRange()
      self.bar:SetScrollPercentage(self.scrolled)
      self.bar:SetVisibleExtentPercentage(self.extent > 0 and self:GetHeight() / self.extent or 0)
      self.bar:SetPanExtentPercentage(range > 0 and step / range or 0)
    end,
  },
  children = function(list, _, make, env)
    list.env, list.view, list.data, list.extent, list.scrolled, list.shown, list.pool = env, false, {}, 0, 0, {}, {}
    list.first, list.last = false, false
    list.ScrollTarget = make("Frame", nil, list)
    list.ScrollTarget:SetHeight(1)
    list:EnableMouseWheel(true) -- by its XML
    list:SetScript("OnMouseWheel", function(self, notch) -- ScrollController.lua:93-154: two steps
      self:SetScrollPercentage(share(self.scrolled - notch * share(self.bar.panExtentPercentage * 2)))
    end)
  end,
})

W.addTemplate("MinimalScrollBar", {
  source = "UI/Blizzard_SharedXML/Shared/Scroll/MinimalScrollBar.xml:15-140, ScrollBar.lua",
  methods = {
    GetScrollPercentage = function(self) return self.scrollPercentage end,
    SetScrollPercentage = function(self, percentage)
      self.scrollPercentage = share(percentage)
      self.list:SetScrollPercentage(self.scrollPercentage)
    end,
    SetVisibleExtentPercentage = function(self, percentage)
      self.visibleExtentPercentage = share(percentage)
      if self.hideIfUnscrollable then self:SetShown(self:HasScrollableExtent()) end -- ScrollBar.lua:261-265
    end,
    SetPanExtentPercentage = function(self, percentage) self.panExtentPercentage = share(percentage) end,
    SetHideIfUnscrollable = function(self, hide)
      self.hideIfUnscrollable = hide
      if hide then self:SetShown(self:HasScrollableExtent()) end
    end,
    HasScrollableExtent = function(self)
      return self.visibleExtentPercentage > EPSILON and self.visibleExtentPercentage < 1 - EPSILON
    end,
    UnregisterUpdate = function(self) self:SetScript("OnUpdate", nil) end, -- ScrollBar.lua:296-299
  },
  children = function(bar, _, make)
    bar:SetSize(8, 560)
    bar.scrollPercentage, bar.visibleExtentPercentage, bar.panExtentPercentage, bar.hideIfUnscrollable = 0, 0, 0.1, false
    -- An EventButton (Frame/EventButton.lua). While it is held the bar scrolls at each OnUpdate, until the left button is let go over
    -- it (ScrollBar.lua:35-40, 306-347, 392-428).
    local function part(kit, enabled)
      local button, told = make("Button", nil, bar), { OnMouseDown = {}, OnMouseUp = {} }
      button.mouseDownSoundKitID, button.IsEnabled = kit, function() return bar:HasScrollableExtent() and enabled() end
      function button.RegisterCallback(_, event, func, owner) told[event][owner] = func end -- one for each owner
      function button.Tell(_, event, mouse) for owner, func in pairs(told[event]) do func(owner, mouse) end end
      button:RegisterCallback("OnMouseDown", function(_, mouse)
        if mouse ~= "LeftButton" and button == bar.Track.Thumb then return end -- the thumb asks which button, the arrows do not
        bar:SetScript("OnUpdate", function() end)
      end, bar)
      button:RegisterCallback("OnMouseUp", function(_, mouse) if mouse == "LeftButton" then bar:UnregisterUpdate() end end, bar)
      return button
    end
    bar.Back = part(229883, function() return bar.scrollPercentage > EPSILON end) -- SOUNDKIT.SCROLLBAR_STEP
    bar.Forward = part(229883, function() return bar.scrollPercentage < 1 - EPSILON end)
    bar.Track = make("Frame", nil, bar)
    bar.Track.Thumb = part(1115, function() return true end) -- SOUNDKIT.U_CHAT_SCROLL_BUTTON
  end,
})

-- The functions that go with them: ScrollBoxLinearView.lua:246-248, DataProvider.lua:277-281, ScrollUtil.lua:130-139.
local function giveLists(ctl)
  ctl.api("CreateScrollBoxListLinearView", function(top, bottom, left, right, spacing)
    T.deepEq({ top or 0, bottom or 0, left or 0, right or 0 }, { 0, 0, 0, 0 }, "this stub knows no padding")
    local view = { spacing = spacing or 0, extent = false, initializer = false }
    function view.SetElementExtent(self, extent) self.extent = extent end
    function view.SetElementInitializer(self, frameType, initializer)
      T.eq(frameType, "Frame", "this stub makes plain frames")
      self.initializer = initializer
    end
    return setmetatable(view, { __index = function(_, key) error("this stub's view has no " .. tostring(key), 2) end })
  end)
  ctl.api("CreateDataProvider", function(rows)
    local provider = { collection = {} }
    for i, row in ipairs(rows) do provider.collection[i] = row end
    return provider
  end)
  ctl.api("ScrollUtil.InitScrollBoxListWithScrollBar", function(list, bar, view)
    if not view.extent then error("a plain frame has no height of its own: set the view's element extent", 2) end
    list.view, list.bar, bar.list = view, bar, list
  end)
end

-- A mouse press on a part of the bar: its own scripts first, then what every EventButton does (Frame/EventButton.xml:7,
-- EventButton.lua:15-35): it tells whoever asked, and plays mouseDownSoundKitID by itself. The client runs the scripts of a
-- disabled one too.
local function press(c, part, mouse)
  mouse = mouse or "LeftButton"
  local bar, script = c.made.MinimalScrollBar, part:GetScript("OnMouseDown")
  if script then script(part, mouse) end
  if not part:IsEnabled() then return end
  part:Tell("OnMouseDown", mouse)
  if part ~= bar.Track.Thumb then
    bar:SetScrollPercentage(bar.scrollPercentage + bar.panExtentPercentage * (part == bar.Back and -1 or 1))
  end
  local kit = rawget(part, "mouseDownSoundKitID")
  if kit then c.env.PlaySound(kit) end
end

-- The templates that a panel of ours asks for. The client answers for no other name, so a misspelt one shows.
local TEMPLATES = {}
for _, name in ipairs({ "DefaultPanelFlatTemplate", "UIPanelCloseButtonNoScripts", "PanelDragBarTemplate", "WowScrollBoxList",
  "MinimalScrollBar", "GameTooltipTemplate" }) do
  TEMPLATES[name] = true
end

-- A logged-in client. opts:
--   lacks   names of templates and atlases that the client says it does not have. CreateFrame refuses such a template
--   sound   the Sounds setting, on unless false
--   mute    true: the client has no way to say what it has
-- c.keeper and c.pity are the save's tables that ns.Living answers from, c.live its live catches, c.fishing whether the player
-- fishes now.
-- c.managed is true once Blizzard's panel manager was called. c.sounds lists the sounds played, c.views counts how often the
-- view was asked for, c.made holds the last frame made with each template, c.drawn counts the rows drawn: each says its number once.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, sounds = {}, frames = {}, keeper = { level = 3, xp = 10, total = 0 }, pity = {}, live = 40,
    fishing = true, views = 0, drawn = 0, made = {} }
  for _, name in ipairs({ "ShowUIPanel", "HideUIPanel", "RegisterUIPanel" }) do -- ui-style.md Rule 6: it refuses addons in combat
    ctl.api(name, function() c.managed = true end)
  end
  giveLists(ctl)
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  if not opts.mute then
    ctl.api("C_XMLUtil.GetTemplateInfo", function(name) if TEMPLATES[name] and not lacks[name] then return {} end end)
    ctl.api("C_Texture.GetAtlasInfo", function(name) if not lacks[name] then return {} end end)
  end
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, fname, parent, template)
    if lacks[template] then error("CreateFrame: the client has no template " .. template, 2) end
    local frame = create(ftype, fname, parent, template)
    if template then c.made[template] = frame end
    if ftype == "Slider" then -- the stub records SetThumbTexture and answers nothing (SimpleSliderAPIDocumentation.lua:79)
      rawset(frame, "knob", W.newWidget("Texture", nil, frame))
      rawset(frame, "GetThumbTexture", function() return frame.knob end)
    end
    c.frames[#c.frames + 1], frame.__strings, frame.__textures = frame, {}, {}
    local makeString, makeTexture = frame.CreateFontString, frame.CreateTexture
    rawset(frame, "CreateFontString", function(self, name, layer, font)
      local s = makeString(self, name, layer, font)
      frame.__strings[#frame.__strings + 1], s.__font = s, font
      if font == "NumberFontNormal" then
        local setText = s.SetText
        rawset(s, "SetText", function(...)
          c.drawn = c.drawn + 1
          return setText(...)
        end)
      end
      return s
    end)
    rawset(frame, "CreateTexture", function(self, name, layer, _, sublevel)
      local t = makeTexture(self, name, layer)
      frame.__textures[#frame.__textures + 1], t.__layer = t, layer .. ((sublevel or 0) ~= 0 and " " .. sublevel or "")
      return t
    end)
    return frame
  end
  local ns = { Catalog = { byID = {} }, Away = { Presence = function() end }, TankWindow = {} } -- no tank to stand beside
  for _, chunk in ipairs(FILES) do setfenv(chunk, env)("AzerothAquarium", ns) end
  ns.db = { settings = { sound = opts.sound ~= false } }
  ns.bus = ns.EventBus.new(function(err) error(err, 0) end)
  ns.Living = {
    View = function()
      c.views = c.views + 1
      return { keeper = ns.Keeper.view(c.keeper), fishing = c.fishing }
    end,
    Favor = function(speciesID) return ns.Pity.view(c.pity, speciesID, c.live) end,
  }
  for _, name in ipairs(ns.moduleOrder) do ns.modules[name]:OnAddonLoaded() end
  c.ns, c.Trip = ns, ns.TripSummary
  return c
end

local NONE = {} -- a field that the result does not have
-- One confirmed unit, as ns.Game gives it (living-barrel.md section 2): an ordinary Common, put back, unless changed.
-- units: how many came in one stack, which is told one by one, and then once that the view has changed.
local function catch(c, changes, times, units)
  for i = 1, (times or 1) * (units or 1) do
    local result = { kind = "fish", item = 990001, name = "Test Snapper", bloated = false, grade = 3, w = 124, q = 1,
      lunker = false, action = "restock", reason = "repeat", firsts = {}, paidSpecies = false, glimmer = 4, xp = 3, levels = {} }
    for key, v in pairs(changes or {}) do
      if v == NONE then result[key] = nil else result[key] = v end
    end
    result.caught = result.caught or result.item
    c.ns.bus:Emit("LIVING_CATCH", result)
    if i % (units or 1) == 0 then c.ns.bus:Emit("LIVING_CHANGED") end -- as ns.Living tells it
  end
end

-- A catch without its receipt, as Adapters/Catch.lua tells it: reason is "bagsFull", "leftInWindow" or "noReceipt".
local function lose(c, reason, qty)
  c.ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = 990001, name = "Test Snapper", qty = qty or 1, confirmed = false, reason = reason })
end

-- The visible rows, from the top. A row is the one kind of frame with four texts, and its first anchor ends with its height.
local function rowFrames(c)
  local list = {}
  for _, frame in ipairs(c.frames) do
    if #frame.__strings == 4 and frame:IsVisible() then list[#list + 1] = frame end
  end
  local function y(frame) return frame.__points[1][#frame.__points[1]] end
  table.sort(list, function(a, b) return y(a) > y(b) end)
  return list
end

-- What the player reads, frame by frame, the rows first: "Test Snapper / x25 / Restocked". Without the title and empty texts.
local function reads(c)
  local texts, frames = {}, rowFrames(c)
  for _, frame in ipairs(c.frames) do
    if #frame.__strings ~= 4 then frames[#frames + 1] = frame end
  end
  for _, frame in ipairs(frames) do
    local words = {}
    for _, s in ipairs(frame.__strings) do
      local text = rawget(s, "__text") -- the stub raises for one that has none
      if s:IsVisible() and text and text ~= "" then words[#words + 1] = text end
    end
    if #words > 0 then texts[#texts + 1] = table.concat(words, " / ") end
  end
  return texts
end

T.describe("The trip panel, hidden", function()
  T.it("counts the trip all the same, and shows it merged once it is opened", function()
    local c = client()
    catch(c, nil, 25)
    T.deepEq(reads(c), {}, "it never opens itself")
    c.Trip.Show()
    T.deepEq(reads(c), { "Test Snapper / x25 / Restocked / Common", "Keeper +75 XP · 10 / 128 to level 4", "100" })
  end)

  T.it("does no work until then", function()
    local c = client()
    catch(c, nil, 25)
    lose(c, "bagsFull")
    c.ns.bus:Emit("LIVING_LEVELS", { { level = 4 } })
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.eq(c.views, 0)
    T.deepEq(reads(c), {})
  end)
end)

-- The panel's rows and its XP line, each as reads gives them.
local function rows(c)
  local texts = reads(c)
  return { unpack(texts, 1, #texts - 2) }
end
local function xpLine(c)
  local texts = reads(c)
  return texts[#texts - 1]
end

T.describe("The trip panel, open", function()
  -- K48's one line every ten catches is for a text that comes by itself. This is a window that the player looks at.
  T.it("tells of every catch as it comes", function()
    local c = client()
    c.Trip.Show()
    T.eq(rows(c)[1], "Nothing caught yet")
    catch(c)
    T.deepEq(reads(c), { "Test Snapper / Restocked / Common", "Keeper +3 XP · 10 / 128 to level 4", "4" })
    for n = 2, 11 do
      catch(c)
      T.deepEq(reads(c), { "Test Snapper / x" .. n .. " / Restocked / Common", "Keeper +" .. 3 * n .. " XP · 10 / 128 to level 4", tostring(4 * n) })
    end
  end)

  -- A catch can hold a hundred units (living-barrel.md section 6), and each is told by itself.
  T.it("draws its rows once for a catch, and once for a stack of a hundred", function()
    for _, lacks in ipairs({ {}, { "WowScrollBoxList" } }) do
      local c = client({ lacks = lacks })
      catch(c, { item = 990002, name = "Test Perch" })
      c.Trip.Show()
      c.drawn = 0
      catch(c)
      T.eq(c.drawn, 2, "two rows")
      c.drawn = 0
      catch(c, nil, 1, 100)
      T.eq(c.drawn, 2)
      T.deepEq(rows(c), { "Test Snapper / x101 / Restocked / Common", "Test Perch / Restocked / Common" })
      T.eq(xpLine(c), "Keeper +306 XP · 10 / 128 to level 4")
    end
  end)

  T.it("says the Keeper's XP as it is after a meal too, which is no catch", function()
    local c = client()
    catch(c)
    c.Trip.Show()
    c.keeper = { level = 3, xp = 11, total = 0 }
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(xpLine(c), "Keeper +3 XP · 11 / 128 to level 4")
  end)

  T.it("draws itself again when fishing stops, and names the next level's reward", function()
    local c = client()
    catch(c, nil, 4)
    c.Trip.Show()
    c.ns.bus:Emit("LIVING_FISHING", true)
    T.eq(xpLine(c), "Keeper +12 XP · 10 / 128 to level 4", "fishing goes on")
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.deepEq(reads(c), { "Test Snapper / x4 / Restocked / Common",
      "Keeper +12 XP · next: level 4 brings the Glass Tank on sale", "16" })
  end)

  T.it("draws itself again when a level comes", function()
    local c = client()
    c.Trip.Show()
    local gained = { { level = 4, purse = 40, reward = "the Glass Tank on sale" } }
    c.keeper = { level = 4, xp = 2, total = 0 }
    catch(c, { levels = gained, glimmer = 44 })
    T.deepEq(reads(c), { "Test Snapper / Restocked / Common", "Keeper +3 XP, level 4 · 2 / 170 to level 5", "44" })
  end)

  T.it("says at once that the bags are full: no tenth catch would come", function()
    local c = client()
    catch(c)
    c.Trip.Show()
    lose(c, "bagsFull", 2)
    T.deepEq(rows(c), { "Unconfirmed catch / x2 / Bags full", "Test Snapper / Restocked / Common" })
    T.eq(xpLine(c), "Keeper +3 XP · 10 / 128 to level 4", "it pays nothing")
  end)

  -- A loot window can close a moment before fishing lapses, and its receipt is waited for after that.
  T.it("keeps the trip that is over when the loss of its last catch is told late, and begins a new one with a loss while fishing", function()
    local c = client()
    catch(c)
    c.Trip.Show()
    c.fishing = false
    c.ns.bus:Emit("LIVING_FISHING", false)
    local footer = xpLine(c)
    lose(c, "leftInWindow", 2)
    T.deepEq(rows(c), { "Unconfirmed catch / x2 / Not picked up", "Test Snapper / Restocked / Common" })
    T.eq(xpLine(c), footer)
    c.fishing = true
    lose(c, "bagsFull", 2)
    T.deepEq(rows(c), { "Unconfirmed catch / x2 / Bags full" })
    c.fishing = false -- the clock has it a second before the trip is told
    lose(c, "bagsFull")
    T.deepEq(rows(c), { "Unconfirmed catch / x3 / Bags full" })
  end)

  -- After 3 s without a receipt nobody knows where the fish is: it may be in the bags (Adapters/Catch.lua). Only a window
  -- from which nothing at all was taken still had it.
  T.it("says of a catch without a receipt no more than is known", function()
    for reason, note in pairs({ noReceipt = "No loot message seen", leftInWindow = "Not picked up" }) do
      local c = client()
      c.Trip.Show()
      lose(c, reason)
      T.deepEq(rows(c), { "Unconfirmed catch / " .. note }, reason)
    end
  end)

  T.it("stays closed once the player closed it", function()
    local c = client()
    c.Trip.Show()
    c.Trip.Hide()
    catch(c, nil, 20)
    lose(c, "bagsFull")
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.deepEq(reads(c), {})
  end)
end)

-- So many groups, "Fish 1" first.
local function groups(c, from, to)
  for i = from, to do catch(c, { item = 990000 + i, name = "Fish " .. i }) end
end
-- The numbers of the fish in the rows, from the top: "12 11 10 9 8 7". "-" for a row that is no such fish.
local function fishes(c)
  local list = {}
  for i, text in ipairs(rows(c)) do list[i] = text:match("^Fish (%d+)") or "-" end
  return table.concat(list, " ")
end
-- The arguments of the last recorded call of a method the stub only records, or nil.
local function last(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return { select(2, unpack(widget.__calls[i])) } end
  end
end
-- The mouse wheel over the rows: 1 is a notch up, -1 one down.
local function wheel(c, notch)
  local turned = 0
  for _, frame in ipairs(c.frames) do
    local script = frame:GetObjectType() == "Frame" and frame:IsVisible() and frame:GetScript("OnMouseWheel")
    if script then
      T.deepEq(last(frame, "EnableMouseWheel"), { true })
      script(frame, notch)
      turned = turned + 1
    end
  end
  T.eq(turned, 1, "one frame takes the wheel")
end

T.describe("The trip panel's list", function()
  T.it("shows the six groups that began last, and the wheel moves through the rest", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    T.eq(fishes(c), "12 11 10 9 8 7")
    wheel(c, 1)
    T.eq(fishes(c), "12 11 10 9 8 7", "nothing above the first")
    wheel(c, -1)
    T.eq(fishes(c), "10 9 8 7 6 5", "two rows a notch, as in the loot window")
    for _ = 1, 3 do wheel(c, -1) end
    T.eq(fishes(c), "6 5 4 3 2 1", "nothing below the last")
    wheel(c, 1)
    T.eq(fishes(c), "8 7 6 5 4 3")
  end)

  T.it("is moved by the scroll bar too, row by row", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    local bar = c.made.MinimalScrollBar
    T.eq(bar:IsVisible(), true)
    press(c, bar.Back)
    T.eq(fishes(c), "12 11 10 9 8 7")
    local seen = {}
    for i = 1, 7 do
      press(c, bar.Forward)
      seen[i] = fishes(c):match("^%d+")
    end
    T.eq(table.concat(seen, " "), "11 10 9 8 7 6 6", "a row a step, and no further than the last")
    press(c, bar.Back)
    T.eq(fishes(c), "7 6 5 4 3 2")
  end)

  T.it("shows on the bar how much there is and where it stands", function()
    local c = client()
    groups(c, 1, 8)
    c.Trip.Show()
    local bar = c.made.MinimalScrollBar
    T.near(bar.visibleExtentPercentage, 286 / 382) -- six rows of 46 and the 2 between them, of eight
    T.near(bar:GetScrollPercentage(), 0)
    wheel(c, -1)
    T.near(bar:GetScrollPercentage(), 1)
    wheel(c, 1)
    T.near(bar:GetScrollPercentage(), 0)
  end)

  T.it("has no bar while every group is in sight", function()
    local c = client()
    groups(c, 1, 6)
    c.Trip.Show()
    T.eq(c.made.MinimalScrollBar:IsVisible(), false)
    wheel(c, -1)
    T.eq(fishes(c), "6 5 4 3 2 1")
    groups(c, 7, 7)
    c.Trip.Show()
    T.eq(c.made.MinimalScrollBar:IsVisible(), true, "one more than the panel holds")
  end)

  T.it("keeps the rows that the player reads in sight as new groups come above them", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    press(c, c.made.MinimalScrollBar.Forward)
    T.eq(fishes(c), "11 10 9 8 7 6")
    groups(c, 13, 16)
    catch(c, { item = 990001, name = "Fish 1" }, 4) -- the twentieth
    T.eq(fishes(c), "11 10 9 8 7 6")
    T.near(c.made.MinimalScrollBar:GetScrollPercentage(), 5 / 10)
    lose(c, "bagsFull")
    T.eq(fishes(c), "11 10 9 8 7 6")
  end)

  T.it("keeps them in sight past the fiftieth group too, where the list grows no longer", function()
    local c = client()
    groups(c, 1, 50)
    c.Trip.Show()
    wheel(c, -1)
    T.eq(fishes(c), "48 47 46 45 44 43")
    groups(c, 51, 60)
    T.eq(fishes(c), "48 47 46 45 44 43", "ten more groups, one more row")
    groups(c, 61, 70)
    T.eq(fishes(c), "48 47 46 45 44 43", "ten more, and not one more row")
  end)

  T.it("stays at the top when it stands there", function()
    local c = client()
    groups(c, 1, 9)
    c.Trip.Show()
    groups(c, 10, 10)
    T.eq(fishes(c), "10 9 8 7 6 5")
  end)

  T.it("stays at the top after the wheel went down and came back up", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    for _ = 1, 3 do wheel(c, -1) end
    for _ = 1, 3 do wheel(c, 1) end
    T.eq(fishes(c), "12 11 10 9 8 7")
    T.truthy(c.made.WowScrollBoxList:GetDerivedScrollOffset() > 0, "the shares of the steps leave a remainder")
    groups(c, 13, 20)
    T.eq(fishes(c), "20 19 18 17 16 15")
  end)

  T.it("counts less than half a row as the top when the bar was dragged, and keeps the place from there on", function()
    for pixels, want in pairs({ [23] = 0, [25] = 25 + 10 * 48 }) do -- a row and its gap are 48 high
      local c = client()
      groups(c, 1, 20)
      c.Trip.Show()
      local list = c.made.WowScrollBoxList
      c.made.MinimalScrollBar:SetScrollPercentage(pixels / list:GetDerivedScrollRange())
      groups(c, 21, 30)
      T.near(list:GetDerivedScrollOffset(), want)
    end
  end)

  T.it("begins at the top when it is opened, and with a new trip", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    wheel(c, -1)
    c.Trip.Hide()
    c.Trip.Show()
    T.eq(fishes(c), "12 11 10 9 8 7", "opened again")
    T.near(c.made.MinimalScrollBar:GetScrollPercentage(), 0)
    wheel(c, -1)
    c.Trip.Show()
    T.eq(fishes(c), "12 11 10 9 8 7", "a toast's click while it is open")
    wheel(c, -1)
    wheel(c, -1)
    c.ns.bus:Emit("LIVING_FISHING", false)
    T.eq(fishes(c), "8 7 6 5 4 3", "the stop leaves it where it was")
    groups(c, 21, 30)
    T.eq(fishes(c), "30 29 28 27 26 25", "the next trip")
  end)

  T.it("shows no more rows than there are", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    wheel(c, -1)
    c.ns.bus:Emit("LIVING_FISHING", false)
    lose(c, "bagsFull") -- a trip of its own
    T.deepEq(rows(c), { "Unconfirmed catch / Bags full" })
    T.eq(#rowFrames(c), 1, "the art of the others is gone too")
    T.eq(c.made.MinimalScrollBar:IsVisible(), false)
  end)
end)

-- A colour as whole hundredths: "64 21 93".
local function color(widget, method)
  local rgb = last(widget, method)
  return ("%.0f %.0f %.0f"):format(rgb[1] * 100, rgb[2] * 100, rgb[3] * 100)
end
-- Row i from the top: its frame, its strings by font and place, its art by atlas, and its icon.
local function row(c, i)
  local frame = rowFrames(c)[i] or error("no such row", 2)
  local r = { frame = frame, name = frame.__strings[1], art = {} }
  for _, t in ipairs(frame.__textures) do
    local atlas = last(t, "SetAtlas")
    if atlas then r.art[atlas[1]] = t end
  end
  for _, icon in ipairs(c.frames) do
    if rawget(icon, "__parent") == frame and rawget(icon, "IconBorder") then r.icon = icon end
  end
  return r
end
-- The panel's foot: the frame that holds the XP line.
local function footerOf(c)
  for _, frame in ipairs(c.frames) do
    local line = frame.__strings[1]
    if line and frame:IsVisible() and (rawget(line, "__text") or ""):find("^Keeper") then return frame end
  end
end
local WHITE, FISH_ICON = "100 100 100", 133888

T.describe("A row of the trip panel", function()
  T.it("has the client's name and picture for a catch that brings no name", function()
    local c = client()
    c.ctl.items[990008] = { info = { "Client Snapper", nil, 1 }, instant = { 990008, nil, nil, nil, 134000 } }
    catch(c, { item = 990008, name = NONE })
    c.Trip.Show()
    T.eq(rows(c)[1], "Client Snapper / Restocked / Common")
    T.eq(row(c, 1).icon.Icon:GetTexture(), 134000)
    catch(c, { item = 990008, name = "", q = 2 }) -- an empty text is no name, as Env.itemName has it
    c.Trip.Show()
    T.eq(rows(c)[1], "Client Snapper / Restocked / Uncommon")
  end)

  T.it("has a Bloated fish's own picture and name, not its parent's", function()
    local c = client()
    c.ctl.items[990008] = { info = { "Client Snapper", nil, 1 }, instant = { 990008, nil, nil, nil, 134000 } }
    c.ctl.items[990018] = { info = { "Bloated Snapper", nil, 1 }, instant = { 990018, nil, nil, nil, 134001 } }
    catch(c, { item = 990008, caught = 990018, bloated = true, name = NONE })
    c.Trip.Show()
    T.eq(row(c, 1).icon.Icon:GetTexture(), 134001)
    T.eq(rows(c)[1], "Bloated Snapper / Restocked / Common")
  end)

  T.it("makes do with the ID and a plain fish when the client knows neither", function()
    local c = client()
    catch(c, { item = 990009, name = NONE })
    c.Trip.Show()
    T.eq(rows(c)[1], "Item 990009 / Restocked / Common")
    T.eq(row(c, 1).icon.Icon:GetTexture(), FISH_ICON)
  end)

  T.it("wears our quality for a fish: name, card, border and word", function()
    local c = client()
    for q = 1, 5 do catch(c, { item = 990000 + q, name = "Fish " .. q, q = q }) end
    c.Trip.Show()
    local expected = { -- the client's own five colours (docs/research/wow-progression-systems.md:10)
      { "100 50 0", "orange", "Legendary" }, { "64 21 93", "purple", "Epic" }, { "0 44 87", "blue", "Rare" },
      { "12 100 0", "green", "Uncommon" }, { WHITE, "white", "Common" } }
    for i, want in ipairs(expected) do
      local r = row(c, i)
      T.eq(color(r.name, "SetTextColor"), want[1])
      T.eq(color(r.art.Looting_ItemCard_BG, "SetVertexColor"), want[1])
      T.eq(last(r.icon.IconBorder, "SetAtlas")[1], "auctionhouse-itemicon-border-" .. want[2])
      T.truthy(rows(c)[i]:find(want[3] .. "$"), want[3])
      T.eq(r.art.Looting_RarityTag_Frame:IsShown(), true)
    end
  end)

  -- UI/Kit.lua tells of another colour by LIVING_CHANGED, which also comes after each catch and with the motes. So it repaints the
  -- rows as they stand: the trip itself is told every tenth catch (gdd.md:227), and the player goes on scrolling.
  T.it("wears a new colour of its quality at once, in both lists, and nothing else changes", function()
    for _, lacks in ipairs({ {}, { "WowScrollBoxList" } }) do
      local c = client({ lacks = lacks })
      groups(c, 1, 12)
      c.Trip.Show()
      wheel(c, -1)
      local bar = c.made.MinimalScrollBar
      if bar then bar:SetScrollPercentage((2 * 48 + 10) / (12 * 48 - 2 - 286)) end -- 10 pixels into a row
      local before, place = reads(c), bar and bar:GetScrollPercentage()
      c.ctl.api("ColorManager.GetColorDataForItemQuality", function() return { r = 0.25, g = 0.5, b = 0.75 } end)
      c.ns.bus:Emit("LIVING_CHANGED") -- as UI/Kit.lua does then
      T.deepEq(reads(c), before)
      T.eq(#rowFrames(c), bar and 7 or 6)
      for i = 1, #rowFrames(c) do
        T.eq(color(row(c, i).name, "SetTextColor"), "25 50 75")
        T.eq(color(row(c, i).art.Looting_ItemCard_BG, "SetVertexColor"), "25 50 75")
      end
      if bar then T.eq(bar:GetScrollPercentage(), place) end
    end
  end)

  T.it("stays at the top, a little scrolled as it is, while the colours change", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    local bar = c.made.MinimalScrollBar
    bar:SetScrollPercentage(0.05)
    c.ns.bus:Emit("LIVING_CHANGED")
    T.eq(bar:GetScrollPercentage(), 0.05)
  end)

  T.it("wears the item's own quality for a find, in the client's words", function()
    local c = client()
    c.env.ITEM_QUALITY0_DESC = "Schlecht"
    c.ctl.items[990020] = { info = { "Old Boot", nil, 0 } }
    catch(c, { kind = "junk", item = 990020, name = "Old Boot", q = NONE, action = "log", reason = NONE })
    c.Trip.Show()
    T.eq(rows(c)[1], "Old Boot / Schlecht", "a find has no news")
    local r = row(c, 1)
    T.eq(color(r.name, "SetTextColor"), "62 62 62")
    T.eq(last(r.icon.IconBorder, "SetAtlas")[1], "auctionhouse-itemicon-border-gray")
  end)

  T.it("wears no quality for a catch without a receipt", function()
    local c = client()
    catch(c, { q = 4 })
    c.Trip.Show()
    lose(c, "bagsFull")
    local r = row(c, 1)
    T.eq(rows(c)[1], "Unconfirmed catch / Bags full")
    T.eq(color(r.name, "SetTextColor"), WHITE)
    T.eq(color(r.art.Looting_ItemCard_BG, "SetVertexColor"), WHITE)
    T.eq(r.icon:IsShown(), true)
    T.eq(r.icon.Icon:GetTexture(), FISH_ICON)
    T.eq(r.icon.IconBorder:IsShown(), false)
    T.eq(r.art.Looting_RarityTag_Frame:IsShown(), false)
  end)

  T.it("stands for all groups past the fiftieth, without a number or a picture", function()
    local c = client()
    groups(c, 1, 53)
    catch(c, { item = 990001, name = "Fish 1" })
    c.Trip.Show()
    for _ = 1, 30 do wheel(c, -1) end
    local list = rows(c)
    T.eq(list[6], "and 3 more")
    T.eq(list[5], "Fish 4 / Restocked / Common")
    T.eq(row(c, 6).icon:IsShown(), false)
    T.eq(color(row(c, 6).name, "SetTextColor"), WHITE)
    wheel(c, 1)
    T.eq(row(c, 6).icon:IsShown(), true, "the same row, a fish again")
  end)
end)

-- Where a widget stands, from its own anchors and size: { left, top, right, bottom }, down and to the right of the panel's
-- corner. The stub lays nothing out, so a string without a width or a height of its own counts as wide and high as
-- sizes[string] says, also where another widget hangs on it.
local PLACE = { LEFT = { 0, 0.5 }, RIGHT = { 1, 0.5 }, TOP = { 0.5, 0 }, BOTTOM = { 0.5, 1 }, CENTER = { 0.5, 0.5 },
  TOPLEFT = { 0, 0 }, TOPRIGHT = { 1, 0 }, BOTTOMLEFT = { 0, 1 }, BOTTOMRIGHT = { 1, 1 } }
local function box(panel, widget, sizes)
  if widget == panel then return { 0, 0, panel:GetWidth(), panel:GetHeight() } end
  local parent = widget:GetParent()
  if #widget.__points == 0 then error("a " .. widget:GetObjectType() .. " without a place: the client does not draw it", 2) end
  if widget.__points[1][1] == "ALL" then return box(panel, widget.__points[1][2] or parent, sizes) end
  local w, h = widget:GetWidth(), widget:GetHeight()
  local size = sizes and sizes[widget]
  if w == 0 and size then w = size[1] end
  if h == 0 and size then h = size[2] end
  local at = { {}, {} } -- for each axis, the anchors: the place in the widget, and where it stands
  for _, point in ipairs(widget.__points) do
    local mine, rel, theirs, x, y = unpack(point)
    if type(rel) ~= "table" then rel, theirs, x, y = parent, mine, rel, theirs end
    local b, from, to = box(panel, rel, sizes), PLACE[mine], PLACE[theirs or mine]
    at[1][#at[1] + 1] = { from[1], b[1] + (b[3] - b[1]) * to[1] + (x or 0) }
    at[2][#at[2] + 1] = { from[2], b[2] + (b[4] - b[2]) * to[2] - (y or 0) }
  end
  local out = {}
  for axis, length in ipairs({ w, h }) do
    local a, z = at[axis][1], at[axis][2]
    if z and a[1] ~= z[1] then length = (z[2] - a[2]) / (z[1] - a[1]) elseif z then T.eq(z[2], a[2], "one edge") end
    out[axis] = a[2] - a[1] * length
    out[axis + 2] = out[axis] + length
  end
  return out
end
local function inside(a, b) return a[1] >= b[1] and a[2] >= b[2] and a[3] <= b[3] and a[4] <= b[4] end
local function apart(a, b) return a[3] <= b[1] or b[3] <= a[1] or a[4] <= b[2] or b[4] <= a[2] end

T.describe("The trip panel's layout", function()
  T.it("is 330 wide, with rows of 298 in the loot window's art", function()
    local c = client()
    groups(c, 1, 12)
    c.Trip.Show()
    local panel, whole = c.env.AzerothAquariumTripFrame, { 0, 24, 330, 0 } -- below the title band
    T.eq(panel:GetWidth(), 330)
    T.eq(panel:GetTitleText():GetText(), "Trip Summary")
    whole[4] = panel:GetHeight()
    local bar, footer, above = box(panel, c.made.MinimalScrollBar), box(panel, footerOf(c)), nil
    T.eq(box(panel, row(c, 1).frame)[2], 28, "22 and 6 below the top, as the loot window's (ScrollingFlatPanel.xml:21, LootFrame.lua:2)")
    for i = 1, 6 do
      local r = row(c, i)
      local frame = box(panel, r.frame)
      T.deepEq({ frame[1], frame[3] }, { 8, 306 })
      T.eq(frame[4] - frame[2], 46, "as high as the loot window's (LootFrame.lua:1)")
      T.truthy(inside(frame, whole) and apart(frame, bar) and apart(frame, footer), "row " .. i)
      if above then T.eq(frame[2] - above[4], 2, "and as far apart (LootFrame.lua:3)") end
      above = frame
      T.deepEq(box(panel, r.art.Looting_ItemCard_BG), frame)
      T.deepEq(box(panel, r.art.Looting_ItemCard_Stroke_Normal), frame)
      T.eq(last(r.art.Looting_ItemCard_BG, "SetTexCoord"), nil, "an atlas has its own corners")
      T.eq(r.art.Looting_ItemCard_BG.__layer, "BACKGROUND")
      T.eq(r.art.Looting_ItemCard_Stroke_Normal.__layer, "BORDER")
      T.eq(r.art.Looting_RarityTag_Frame.__layer, "BACKGROUND 1", "over the card")
      local tag = box(panel, r.art.Looting_RarityTag_Frame)
      T.deepEq({ tag[3] - tag[1], tag[4] - tag[2] }, { 208, 15 })
      T.deepEq({ tag[2], tag[3] }, { frame[2], frame[3] }, "in the corner, as the loot window's")
      -- [I] Rough sizes: a name 12 high, "x120" 32 x 14, a note 10 high, the word 60 x 10.
      local name, count, note, word = unpack(r.frame.__strings)
      T.deepEq({ name.__font, count.__font, note.__font, word.__font },
        { "GameFontNormal", "NumberFontNormal", "GameFontHighlightSmall", "GameFontHighlightSmall" })
      local sizes = { [name] = { 0, 12 }, [count] = { 32, 14 }, [note] = { 0, 10 }, [word] = { 60, 10 } }
      local parts = { box(panel, name, sizes), box(panel, count, sizes), box(panel, note, sizes), box(panel, word, sizes),
        box(panel, r.icon) }
      for a, one in ipairs(parts) do
        T.truthy(inside(one, frame), "part " .. a .. " in its row")
        for b = a + 1, #parts do T.truthy(apart(one, parts[b]), "parts " .. a .. " and " .. b) end
      end
      T.truthy(inside(parts[4], tag), "the word on its tag")
      T.truthy(parts[1][3] - parts[1][1] >= 180, "room for \"Raw Bristle Whisker Catfish\"")
      T.deepEq({ parts[5][1] - frame[1], parts[5][2] - frame[2], parts[5][3] - parts[5][1] }, { 5, 4, 37 }, "LootFrame.xml:10-12")
      T.deepEq({ frame[3] - parts[4][3], parts[4][2] - frame[2] }, { 4, 2 }, "LootFrame.xml:87")
      T.eq(parts[1][1] - parts[5][3], 8, "LootFrame.xml:93")
      T.eq(parts[3][1], parts[1][1], "the note under the name")
    end
    T.deepEq({ bar[1], bar[3] }, { 314, 322 }, "16 from the edge, 8 wide, as the loot window's (ScrollingFlatPanel.xml:25-30)")
    T.eq(bar[2], box(panel, row(c, 1).frame)[2])
    T.eq(bar[4], above[4])
  end)

  T.it("has the XP line and the coin box at its foot", function()
    local c = client()
    c.Trip.Show()
    local panel, footer = c.env.AzerothAquariumTripFrame, footerOf(c)
    local foot, line = box(panel, footer), footer.__strings[1]
    T.truthy(inside(foot, { 0, 0, 330, panel:GetHeight() }))
    local coins
    for _, frame in ipairs(c.frames) do if rawget(frame, "__parent") == footer then coins = frame end end
    -- [I] The longest line R1 has takes three rows of 11.
    local text, box17 = box(panel, line, { [line] = { 0, 33 } }), box(panel, coins)
    T.truthy(inside(text, foot) and inside(box17, foot) and apart(text, box17))
    T.eq(text[3] - text[1], 298)
    T.eq(line.__font, "GameFontHighlightSmall")
    T.deepEq(last(line, "SetJustifyH"), { "LEFT" })
  end)

  T.it("cuts a text that is too long for its place", function()
    local c = client()
    catch(c)
    c.Trip.Show()
    local name, _, note = unpack(row(c, 1).frame.__strings)
    for _, text in ipairs({ name, note }) do
      T.deepEq(last(text, "SetMaxLines"), { 1 })
      T.deepEq(last(text, "SetJustifyH"), { "LEFT" })
    end
    T.deepEq(last(footerOf(c).__strings[1], "SetMaxLines"), { 3 })
  end)
end)

T.describe("The trip panel on a client without", function()
  T.it("the loot window's atlases: the older name frame, and no tag", function()
    local c = client({ lacks = { "Looting_ItemCard_BG", "Looting_ItemCard_Stroke_Normal", "Looting_RarityTag_Frame" } })
    catch(c)
    c.Trip.Show()
    local drawn = {}
    for _, t in ipairs(row(c, 1).frame.__textures) do
      if t:IsShown() and rawget(t, "__texture") then drawn[#drawn + 1] = t end
    end
    T.eq(#drawn, 1)
    T.eq(drawn[1]:GetTexture(), "Interface\\QuestFrame\\UI-QuestItemNameFrame")
    T.deepEq(last(drawn[1], "SetTexCoord"), { 0.078125, 0.9140625, 0.15625, 0.828125 }) -- QuestInfo.xml:547-567
    T.eq(rows(c)[1], "Test Snapper / Restocked / Common")
  end)

  T.it("the new list or its scroll bar: six rows of our own and the older slider", function()
    for i = 1, 4 do -- the client says that it lacks one of the two, or refuses it when asked for it
      local c = client({ lacks = { i % 2 == 0 and "MinimalScrollBar" or "WowScrollBoxList" }, mute = i > 2 })
      groups(c, 1, 6)
      c.Trip.Show()
      local slider
      for _, frame in ipairs(c.frames) do if frame:GetObjectType() == "Slider" then slider = frame end end
      T.eq(slider:IsVisible(), false, "all in sight")
      groups(c, 7, 12)
      c.Trip.Show()
      T.eq(slider:IsVisible(), true)
      T.deepEq(last(slider, "SetMinMaxValues"), { 0, 6 })
      T.deepEq(last(slider, "SetValue"), { 0 })
      T.deepEq(last(slider, "SetThumbTexture"), { "Interface\\Buttons\\UI-ScrollBar-Knob" })
      T.deepEq({ slider.knob:GetSize() }, { 18, 24 }) -- as the older scroll bar cuts it (SecureScrollTemplates.xml:30-33)
      T.deepEq(last(slider.knob, "SetTexCoord"), { 0.2, 0.8, 0.125, 0.875 })
      T.deepEq(last(slider, "SetOrientation"), { "VERTICAL" })
      wheel(c, -1)
      T.eq(fishes(c), "10 9 8 7 6 5")
      T.deepEq(last(slider, "SetValue"), { 2 })
      slider:GetScript("OnValueChanged")(slider, 5, true)
      T.eq(fishes(c), "7 6 5 4 3 2")
      local panel = c.env.AzerothAquariumTripFrame
      local groove = box(panel, slider)
      T.deepEq({ groove[1], groove[3] }, { 314, 322 })
      T.deepEq(last(slider, "EnableMouse"), { true })
      local middle = (groove[1] + groove[3]) / 2 -- the knob is wider than the groove
      T.truthy(middle - 9 >= box(panel, row(c, 1).frame)[3] and middle + 9 <= 330)
    end
  end)

  T.it("the new list: the older one scrolls and keeps its place as that does", function()
    local c = client({ lacks = { "WowScrollBoxList" } })
    groups(c, 1, 3)
    c.Trip.Show()
    local panel, slider = c.env.AzerothAquariumTripFrame, nil
    for _, frame in ipairs(c.frames) do if frame:GetObjectType() == "Slider" then slider = frame end end
    T.eq(fishes(c), "3 2 1")
    T.eq(#rowFrames(c), 3, "the art of the others is hidden")
    T.deepEq(last(slider, "SetMinMaxValues"), { 0, 0 })
    groups(c, 4, 10)
    T.eq(fishes(c), "10 9 8 7 6 5", "at the top it stays there")
    for i, frame in ipairs(rowFrames(c)) do -- where the newer list has them
      T.deepEq(box(panel, frame), { 8, 28 + (i - 1) * 48, 306, 28 + (i - 1) * 48 + 46 }, "row " .. i)
    end
    for _ = 1, 4 do wheel(c, -1) end
    T.eq(fishes(c), "6 5 4 3 2 1", "nothing below the last")
    wheel(c, 1)
    T.eq(fishes(c), "8 7 6 5 4 3")
    slider:GetScript("OnValueChanged")(slider, 1, true)
    T.eq(fishes(c), "9 8 7 6 5 4")
    groups(c, 11, 20)
    T.eq(fishes(c), "9 8 7 6 5 4", "the rows he reads")
    T.deepEq(last(slider, "SetMinMaxValues"), { 0, 14 })
    T.deepEq(last(slider, "SetValue"), { 11 })
    c.Trip.Show()
    T.eq(fishes(c), "20 19 18 17 16 15")
    c.ns.bus:Emit("LIVING_FISHING", false)
    lose(c, "bagsFull")
    T.deepEq(rows(c), { "Unconfirmed catch / Bags full" })
    T.eq(#rowFrames(c), 1)
  end)

  T.it("any way to say what it has: the art it is designed on", function()
    local c = client({ mute = true })
    groups(c, 1, 12)
    c.Trip.Show()
    T.truthy(c.made.MinimalScrollBar:IsVisible())
    T.truthy(row(c, 1).art.Looting_ItemCard_BG)
  end)
end)

T.describe("The trip panel before the first catch", function()
  T.it("says so", function()
    local c = client()
    c.Trip.Show()
    T.deepEq(reads(c), { "Nothing caught yet", "Keeper +0 XP · next: level 4 brings the Glass Tank on sale", "0" })
    local panel, says = c.env.AzerothAquariumTripFrame, nil
    for _, frame in ipairs(c.frames) do if rawget(frame.__strings[1] or {}, "__text") == "Nothing caught yet" then says = frame.__strings[1] end end
    T.eq(says.__font, "GameFontDisable")
    local list = box(panel, says:GetParent())
    T.deepEq(box(panel, says, { [says] = { 100, 12 } }), { list[1] + 99, (list[2] + list[4]) / 2 - 6, list[1] + 199,
      (list[2] + list[4]) / 2 + 6 }, "in the middle of the rows' place")
    catch(c, nil, 10)
    T.eq(#reads(c), 3)
    T.eq(rows(c)[1], "Test Snapper / x10 / Restocked / Common")
  end)
end)

-- What a player does with the panel: opens it, reads through it, rests the mouse on its footer and closes it.
local function tour(c)
  c.keeper = { level = 3, xp = 100, total = 0 }
  groups(c, 1, 12)
  c.Trip.Show()
  local bar = c.made.MinimalScrollBar
  wheel(c, -1)
  press(c, bar.Forward)
  press(c, bar.Back)
  press(c, bar.Track.Thumb)
  local footer = footerOf(c)
  footer:GetScript("OnEnter")(footer)
  groups(c, 13, 20)
  lose(c, "bagsFull")
  c.ns.bus:Emit("LIVING_LEVELS", { { level = 4 } })
  c.ns.bus:Emit("LIVING_FISHING", false)
  footer:GetScript("OnLeave")(footer)
  c.Trip.Toggle()
end

T.describe("Tide's Favor on the trip panel", function()
  -- What the tooltip says since it got its owner, title first.
  local function tip(c)
    local says = {}
    for _, call in ipairs(c.made.GameTooltipTemplate.__calls) do
      if call[1] == "SetOwner" then says = {} elseif call[1]:find("^GameTooltip_") then says[#says + 1] = call[2] end
    end
    return says
  end

  T.it("shows for the whole account while the mouse is on the footer, and there alone", function()
    local c = client()
    c.pity = { sheen = 12 * 8, lunker = 249 * 8, legendary = 100 * 8, firstSheen = 1, ["prize:990001"] = 5 * 8 }
    catch(c)
    c.Trip.Show()
    local footer = footerOf(c)
    footer:GetScript("OnEnter")(footer)
    T.eq(c.made.GameTooltipTemplate:IsShown(), true)
    T.deepEq(tip(c), { "Tide's Favor", "Sheen within 288 more fish", "Lunker in home waters within 1 more fish",
      "Legendary within 4,900 more fish" })
    c.pity.sheen = 13 * 8
    lose(c, "bagsFull")
    T.eq(tip(c)[2], "Sheen within 287 more fish", "up to date with the panel")
    footer:GetScript("OnLeave")(footer)
    T.eq(c.made.GameTooltipTemplate:IsShown(), false)
    for _, text in ipairs(reads(c)) do T.falsy(text:find("Favor") or text:find("within"), text) end
    for _, frame in ipairs(c.frames) do
      T.truthy(frame:GetObjectType() ~= "StatusBar", "no bar on the panel")
    end
    for _, template in ipairs({ "ColoredProgressBarTemplate", "TooltipProgressBarTemplate" }) do T.eq(c.made[template], nil) end
  end)
end)

T.describe("The trip panel's manners", function()
  T.it("sound like Blizzard's panels, and like its scroll bar", function()
    local c = client()
    tour(c)
    T.deepEq(c.sounds, { 850, 229883, 229883, 1115, 851 })
    c.sounds = {}
    groups(c, 1, 12)
    c.Trip.Show()
    local back = c.made.MinimalScrollBar.Back
    T.eq(back:IsEnabled(), false)
    press(c, back)
    T.deepEq(c.sounds, { 850 }, "a button that can do nothing is silent")
  end)

  T.it("are silent with Sounds off, the scroll bar's own sounds too", function()
    local c = client({ sound = false })
    tour(c)
    T.deepEq(c.sounds, {})
  end)

  T.it("print nothing, and leave the keyboard to the character and Blizzard's panel manager alone", function()
    local c = client()
    tour(c)
    T.deepEq(c.ctl.printed, {})
    T.eq(c.managed, nil)
    for _, frame in ipairs(c.frames) do
      for _, method in ipairs({ "EnableKeyboard", "SetPropagateKeyboardInput", "SetAttribute", "SetFocus" }) do
        T.eq(last(frame, method), nil, method)
      end
      T.eq(frame.__scripts.OnKeyDown, nil)
    end
  end)

  T.it("let Escape close it", function()
    local c = client()
    c.Trip.Show()
    c.Trip.Show()
    T.deepEq(c.env.UISpecialFrames, { "AzerothAquariumTripFrame" })
    c.env.AzerothAquariumTripFrame:Hide()
    T.deepEq(reads(c), {})
  end)

  T.it("bring it in front of the other windows when it is asked for, and at no other time", function()
    local c = client()
    c.Trip.Show()
    local calls = c.env.AzerothAquariumTripFrame.__calls
    local function raised()
      local n = 0
      for _, call in ipairs(calls) do if call[1] == "Raise" then n = n + 1 end end
      return n
    end
    T.eq(raised(), 1)
    catch(c, nil, 10)
    T.eq(raised(), 1, "a refresh")
    c.Trip.Show()
    T.eq(raised(), 2, "a toast's click")
  end)
end)

-- A hidden button never hears that the mouse let go, and a right button that lets go is not heard by Blizzard's bar.
T.describe("The trip panel's scroll bar", function()
  local function middle()
    local c = client()
    groups(c, 1, 18)
    c.Trip.Show()
    wheel(c, -1)
    local bar = c.made.MinimalScrollBar
    return c, bar, { bar.Back, bar.Forward, bar.Track.Thumb }
  end

  T.it("moves the rows while one of its parts is held, whichever button of the mouse it is", function()
    local c, bar, parts = middle()
    for i, part in ipairs(parts) do
      for _, mouse in ipairs({ "LeftButton", "RightButton" }) do
        press(c, part, mouse)
        T.eq(bar:GetScript("OnUpdate") ~= nil, i < 3 or mouse == "LeftButton", "part " .. i .. " " .. mouse)
        part:Tell("OnMouseUp", mouse)
        T.eq(bar:GetScript("OnUpdate"), nil, mouse)
      end
    end
  end)

  T.it("lets go of them when the panel closes", function()
    for i = 1, 3 do
      local c, bar, parts = middle()
      press(c, parts[i])
      c.Trip.Hide()
      if bar:GetScript("OnHide") then bar:GetScript("OnHide")(bar) end -- the client hides it with the panel, the stub does not
      c.Trip.Show()
      T.eq(bar:GetScript("OnUpdate"), nil, "part " .. i)
    end
  end)
end)

T.describe("The trip panel's three calls", function()
  T.it("open it, close it, and turn the one into the other", function()
    local c = client()
    local function open() return #reads(c) > 0 end
    c.Trip.Hide()
    T.eq(open(), false, "nothing to close yet")
    c.Trip.Toggle()
    T.eq(open(), true, "Toggle opens")
    c.Trip.Toggle()
    T.eq(open(), false, "Toggle closes")
    c.Trip.Show()
    T.eq(open(), true)
    c.Trip.Toggle()
    T.eq(open(), false)
    c.Trip.Toggle()
    c.Trip.Hide()
    T.eq(open(), false)
  end)

  T.it("bring an open panel up to date", function()
    local c = client()
    catch(c)
    c.Trip.Show()
    catch(c)
    c.Trip.Show()
    T.eq(rows(c)[1], "Test Snapper / x2 / Restocked / Common")
  end)
end)

T.describe("A login", function()
  T.it("starts the trip with the addon, and leaves the panel closed", function()
    local env, ctl = W.new()
    giveLists(ctl)
    local ns = W.boot(env)
    ns.Living.View = function() return { keeper = ns.Keeper.view({ level = 1, xp = 0, total = 0 }) } end
    ns.Living.Favor = function() return ns.Pity.view({}, nil, 0) end
    T.eq(env.AzerothAquariumTripFrame, nil)
    ns.bus:Emit("CATCH_UNCONFIRMED", { itemID = 6291, qty = 1, confirmed = false, reason = "bagsFull" })
    T.eq(env.AzerothAquariumTripFrame, nil)
    ns.TripSummary.Toggle()
    T.eq(env.AzerothAquariumTripFrame:IsShown(), true)
    T.deepEq(ctl.errors, {})
    T.eq(ns.db.trip, nil, "the trip is not saved")
  end)
end)
