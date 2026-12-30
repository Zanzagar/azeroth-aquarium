-- Headless stand-in for the WoW Forever client, for the "stub-verified" evidence tier.
-- It encodes our belief about the client, so passing here proves our logic against those
-- beliefs, never client behaviour. Beliefs are pinned to the client's own data where possible:
--   * every stubbed API must exist in the in-game dump (tools/forever_globals.lua);
--   * documented argument types are checked (tests/stubs/signatures.lua);
--   * widget mocks refuse methods the client's widgets lack (tests/stubs/widgets.lua);
--   * RegisterEvent refuses events the client does not know (tests/stubs/events.lua).
-- All four are generated from the ForeverAPI dump by tools/gen_api_tables.py.
local M = {}

local SIG = dofile("tests/stubs/signatures.lua")
local WIDGETS = dofile("tests/stubs/widgets.lua")
local EVENTS = dofile("tests/stubs/events.lua")
local DUMP = dofile("tools/forever_globals.lua")

-- Template sources below cite Blizzard's Forever UI source, UI/ = Gethe/wow-ui-source branch forever @ d9c22e3
-- "1.60.1 (71139)" (docs/design/ui-style.md, "Path keys"); SUPT = UI/Blizzard_SharedXML/Mainline/
-- SharedUIPanelTemplates.xml, which Forever loads for camelot (UI/Blizzard_SharedXML/Blizzard_SharedXML.toc:193).

-- Lua-side mixin methods (not C methods, so absent from widgets.lua) that FrameXML templates add.
-- Each needs a source; add entries only with one. `true` records the call; a function runs as the
-- mixin's source does.
local TEMPLATE_METHODS = {
  -- Blizzard_SharedXML BackdropTemplateMixin (dump: BackdropTemplateMixin is a table global).
  BackdropTemplate = { SetBackdrop = true, SetBackdropColor = true, SetBackdropBorderColor = true,
    ApplyBackdrop = true, ClearBackdrop = true, GetBackdrop = true },
  -- ButtonFrameTemplate (SUPT:711-719) inherits PortraitFrameBaseTemplate (SUPT:566), whose mixin is
  -- PortraitFrameMixin (UI/Blizzard_SharedXML/PortraitFrame.lua:32), made from TitledPanelMixin (:2).
  -- Dump: PortraitFrameMixin and TitledPanelMixin are table globals.
  ButtonFrameTemplate = {
    GetTitleText = function(self) return self.TitleContainer.TitleText end, -- PortraitFrame.lua:4-6
    SetTitle = function(self, title) self:GetTitleText():SetText(title) end, -- :12-14
    GetPortrait = function(self) return self.PortraitContainer.portrait end, -- :34-36
    SetPortraitToAsset = function(self, texture) self:GetPortrait():SetTexture(texture) end, -- :47-49
  },
  -- SquareIconButtonTemplate (UI/Blizzard_SharedXML/Shared/Button/IconButtonTemplate.xml:40-57, loaded for every game
  -- type: Blizzard_SharedXML.toc:75-76) inherits IconButtonTemplate (:4-38), whose mixin is IconButtonMixin
  -- (IconButtonTemplate.lua:2). Dump: IconButtonMixin and SquareIconButtonMixin are table globals.
  SquareIconButtonTemplate = {
    SetIcon = function(self, icon) self.Icon:SetTexture(icon) end, -- IconButtonMixin:SetIcon (IconButtonTemplate.lua:40-42)
  },
}

-- Child keys (parentKey) that FrameXML templates create, built as the template's XML builds them, each frame at the
-- level its XML gives (frameLevel="N", or useParentLevel="true" for the parent's own). Each needs a source; add
-- entries only with one. build(frame, name, make, env): make(type, name, parent, level) is CreateFrame's widget
-- maker, placing the frame at level when one is given.
local TEMPLATE_CHILDREN = {
  ButtonFrameTemplate = function(frame, name, make, env)
    -- PortraitFrameBaseTemplate (SUPT:566-622): the portrait container (frameLevel 400) and its 62 px portrait
    -- texture (:574-586), the title container (frameLevel 510) and its GameFontNormal title text (:597-610).
    frame.PortraitContainer = make("Frame", nil, frame, 400)
    frame.PortraitContainer.portrait = make("Texture", nil, frame.PortraitContainer)
    frame.TitleContainer = make("Frame", nil, frame, 510)
    frame.TitleContainer.TitleText = make("FontString", nil, frame.TitleContainer)
    -- ButtonFrameBaseTemplate (SUPT:687-709): "$parentCloseButton", inheriting UIPanelCloseButtonDefaultAnchors and
    -- UIPanelCloseButton (:148-157; frameLevel 510 from UIPanelCloseButtonNoScripts, :134), whose OnClick is
    -- UIPanelCloseButton_OnClick (UI/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:152-164): it hides the
    -- parent through HideUIPanel.
    local close = make("Button", name and name .. "CloseButton", frame, 510)
    close:SetScript("OnClick", function(self)
      local parent = self:GetParent()
      if parent then env.HideUIPanel(parent) end
    end)
    frame.CloseButton = close
    -- ButtonFrameTemplate (SUPT:711-719): "$parentInset" at the parent's level, an InsetFrameTemplate (:389-402)
    -- anchored (4, -60) and (-6, 26): its marble background (:396) and its border, a NineSlice at the Inset's level
    -- (:400; NineSlicePanelTemplate's own frameLevel 500, :381, is not modelled).
    local inset = make("Frame", name and name .. "Inset", frame, frame.__level)
    inset:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -60)
    inset:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -6, 26)
    inset.Bg = make("Texture", nil, inset)
    inset.NineSlice = make("Frame", nil, inset, inset.__level)
    frame.Inset = inset
  end,
  SquareIconButtonTemplate = function(frame, _, make, env)
    -- IconButtonTemplate's Icon: an OVERLAY texture at the button's centre (IconButtonTemplate.xml:24-29).
    frame.Icon = make("Texture", nil, frame)
    frame.Icon:SetPoint("CENTER")
    -- Its OnClick is UIButtonMixin:OnClick (IconButtonTemplate.xml:51; UI/Blizzard_SharedXML/Shared/Button/
    -- UIButtonTemplate.lua:12-18): it plays onClickSoundKit, else SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON (856:
    -- UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua:48), with no mute, then calls onClickHandler.
    frame:SetScript("OnClick", function(self, ...)
      if env.PlaySound then env.PlaySound(rawget(self, "onClickSoundKit") or 856) end
      if rawget(self, "onClickHandler") then rawget(self, "onClickHandler")(self, ...) end
    end)
  end,
}

-- What R1's windows use of Blizzard's interface ------------------------------------------------------------------------
-- THE RULE. These helpers exist so that the windows of R1 (docs/design/living-barrel.md) can be tested. They are no copy
-- of Blizzard's interface. They give what those windows are planned to use, and give it as the client does. Whatever else
-- the client's template, popup, menu or helper has is refused: calling or reading it raises an error that names it. So a
-- test may meet a refusal, never a wrong answer. A window that needs more adds it here, with its source and a test.
--
-- What is given: methods; then parts and fields.
--   ColoredProgressBarTemplate           SetText SetFillPercent SetFillTextureByColorType; FillArea Fill Text
--   PanelDragBarTemplate                 Init SetTarget SetDragSuspended SetOnDragStartCallback SetOnDragStopCallback;
--                                        the target's own onDragStartCallback and onDragStopCallback
--   PortraitFrameTemplate                SetTitle GetTitleText SetPortraitToAsset GetPortrait; TitleContainer
--                                        PortraitContainer NineSlice Bg CloseButton, the window's own onCloseCallback
--   DefaultPanelFlatTemplate             SetTitle GetTitleText; TitleContainer NineSlice Bg
--   UIPanelCloseButtonNoScripts, InsetFrameTemplate3, CollectionsBackgroundTemplate: a size, a level or anchors, no more
--   UIPanelButtonTemplate                SetDisabledTooltip SetDisabledState IsEnabled Click; Text tooltipText
--                                        tooltipAnchor tooltipDisabled
--   MaximizeMinimizeButtonFrameTemplate  Maximize Minimize IsMinimized SetOnMaximizedCallback SetOnMinimizedCallback;
--                                        MaximizeButton MinimizeButton
--   GameTooltipTemplate                  nothing beyond the widget's own; eight GameTooltip_ helpers are recorded
--   KeyBindingTemplate                   KeyIcon KeyBind
--   TalentFrameStarGridTemplate          SetStars Layout; stride childXPadding isHorizontal starPool
--   AnimatedShineTemplate                Start Stop; Shine1 to Shine4
--   Popups                               StaticPopupDialogs StaticPopup_Show StaticPopup_Hide StaticPopup_OnClick
--                                        StaticPopup_IsAnyDialogShown StaticPopup_StandardEditBoxOnEscapePressed: a text,
--                                        two buttons and an edit box, as the release and the rename popup have
--   MenuUtil.CreateContextMenu           CreateTitle CreateButton CreateDivider, one level deep
--   EventRegistry                        RegisterCallback(event, function, owner) TriggerEvent(event)
--   ColorManager.GetColorDataForItemQuality, ColoredProgressBarMixin.ColorType, six game windows as hidden frames
--
-- As everywhere in this stub, a widget's C method that has no code here is recorded in __calls and answers nothing, a
-- template that is not listed gives a bare frame, a global, or a function of a global table, that is not here is nil, and
-- nothing is laid out: a size or a place that the client works out from anchors, art or text is not known here. Scripts
-- that the client fires by itself (OnSizeChanged, OnUpdate, OnEnable, OnDisable, the mouse) a test runs through GetScript.
-- OnShow and OnHide run for a frame's own Show and Hide, not for its parent's.
-- A frame takes any field an addon sets on it, as in the client, so setting one that no template here acts on goes
-- unnoticed.
--
-- Sources are as above. Sizes and levels are the XML's. Of the anchors inside a template, those of the title and the
-- close button are here.

local function refuse(what, name, level) error("the stub client does not model " .. tostring(name) .. " of " .. what, level) end
-- An object that gives these methods, each to be called on the object itself, and refuses everything else.
local function refusing(what, methods)
  local object = {}
  for name, run in pairs(methods or {}) do
    object[name] = function(self, ...)
      if self ~= object then refuse(what, name .. " without its owner", 3) end
      return run(...)
    end
  end
  return setmetatable(object, { __index = function(_, key) refuse(what, key, 3) end })
end

-- The templates given in part, whose names a refusal gives (newWidget), each with the method that a widget must have to
-- carry it, or true. still: scripts of the client's template that change nothing a test can see here. They are there, and
-- do nothing.
local IN_PART = {}
local function inPart(name, methods, build, needs, still)
  TEMPLATE_METHODS[name], IN_PART[name] = methods, needs or true
  TEMPLATE_CHILDREN[name] = function(frame, ...)
    for script in (still or ""):gmatch("%S+") do frame:SetScript(script, function() end) end
    if build then build(frame, ...) end
  end
end

-- ColoredProgressBarMixin (UI/Blizzard_SharedXML/Camelot/ProgressBars/ColoredProgressBar.lua:1-48, for camelot:
-- Blizzard_SharedXML.toc:204-205) and its XML (ColoredProgressBar.xml:3-48).
inPart("ColoredProgressBarTemplate", {
  SetText = function(self, text) self.Text:SetText(text) end,
  SetFillPercent = function(self, percent)
    local p = math.min(1, math.max(0, percent))
    local width = p * self.FillArea:GetWidth()
    self.fillPercent = p
    self.Fill:SetShown(width > 0) -- a width of 0 would draw the whole atlas (:24-28)
    self.Fill:SetWidth(width)
    self.Fill:SetTexCoord(0, p, 1, 0)
  end,
  SetFillTextureByColorType = function(self, colorType)
    local atlas = ({ "red", "green", "blue", "white" })[colorType]
    if not atlas then return end
    self.Fill:SetAtlas("common-stat-bar-" .. atlas, true)
    self.Fill:SetSize(false, false) -- UseAtlasSize: the atlas's own size. The next fill sets the width again
  end,
}, function(frame, _, make)
  frame:SetSize(67, 29)
  -- Its two anchors, 6 px inside the bar, give FillArea this size. Every other part of a template here answers the size it
  -- was given, and 0 for one that its anchors give it.
  frame.FillArea = make("Frame", nil, frame)
  frame.FillArea.GetWidth = function(area) return math.max(0, area:GetParent():GetWidth() - 12) end
  frame.FillArea.GetHeight = function(area) return area:GetParent():GetHeight() end
  frame.Fill = make("Texture", nil, frame)
  frame.Fill:SetHeight(15)
  local function known(size)
    return size or error("the fill has its atlas's own size, which the stub client does not know: fill the bar again", 3)
  end
  frame.Fill.GetWidth = function(fill) return known(fill.__w) end
  frame.Fill.GetHeight = function(fill) return known(fill.__h) end
  for _, part in ipairs({ frame.FillArea, frame.Fill }) do
    part.GetSize = function(self) return self:GetWidth(), self:GetHeight() end
  end
  frame.Text = make("FontString", nil, frame)
  frame.Text:SetHeight(20)
  frame:SetFillPercent(0)
  frame.FillArea:SetScript("OnSizeChanged", function() frame:SetFillPercent(frame.fillPercent) end)
end)

-- PanelDragBarMixin (UI/Blizzard_SharedXML/Mainline/SharedUIPanelTemplates.lua:1538-1633; SUPT:1628-1640). A callback
-- stops the move, or its end, unless it returns something true, and the bar's own has the last word over the target's.
-- Two things a test cannot see here: the cursor, and whether the target is movable. No source read here says what the
-- client does with one that is not, so a window's test should look for its SetMovable.
local function dragBar(which, move)
  return function(self)
    if rawget(self, "suspendDrag") then return end
    local target, go = self.target, true
    if rawget(target, which) then go = rawget(target, which)(self) end
    if rawget(self, which) then go = rawget(self, which)(self) end
    if go then target[move](target) end
  end
end
local function setTarget(self, target) self.target = target end
inPart("PanelDragBarTemplate", {
  Init = setTarget,
  SetTarget = setTarget,
  SetDragSuspended = function(self, suspend) self.suspendDrag = suspend end,
  SetOnDragStartCallback = function(self, callback) self.onDragStartCallback = callback end,
  SetOnDragStopCallback = function(self, callback) self.onDragStopCallback = callback end,
}, function(frame)
  frame:RegisterForDrag("LeftButton")
  frame:SetTarget(rawget(frame, "__parent"))
  frame:SetScript("OnDragStart", dragBar("onDragStartCallback", "StartMoving"))
  frame:SetScript("OnDragStop", dragBar("onDragStopCallback", "StopMovingOrSizing"))
end, nil, "OnEnter OnLeave")

-- What PortraitFrameBaseTemplate (SUPT:566-622) and DefaultPanelBaseTemplate (SUPT:478-508) share. The NineSlice is a bare
-- frame at the level of NineSlicePanelTemplate (SUPT:381).
local function titledPanel(frame, name, make, titleLeft)
  frame:SetSize(338, 424)
  frame.NineSlice = make("Frame", nil, frame, 500)
  frame.TitleContainer = make("Frame", nil, frame, 510)
  frame.TitleContainer:SetHeight(20)
  frame.TitleContainer:SetPoint("TOPLEFT", titleLeft, -1)
  frame.TitleContainer:SetPoint("TOPRIGHT", -24, -1)
  frame.TitleContainer.TitleText = make("FontString", name and name .. "TitleText", frame.TitleContainer)
end
local function getTitleText(self) return self.TitleContainer.TitleText end -- PortraitFrame.lua:4-6
local function setTitle(self, title) self:GetTitleText():SetText(title) end -- :12-14

inPart("PortraitFrameTemplate", { -- SUPT:658-662, from :656 and :624-643
  GetTitleText = getTitleText,
  SetTitle = setTitle,
  GetPortrait = function(self) return self.PortraitContainer.portrait end, -- :34-36
  SetPortraitToAsset = function(self, texture) self:GetPortrait():SetTexture(texture) end, -- :47-49
}, function(frame, name, make, env)
  titledPanel(frame, name, make, 58)
  frame.PortraitContainer = make("Frame", nil, frame, 400)
  frame.PortraitContainer:SetSize(1, 1)
  frame.PortraitContainer.portrait = make("Texture", name and name .. "Portrait", frame.PortraitContainer)
  frame.PortraitContainer.portrait:SetSize(62, 62)
  frame.Bg = make("Texture", name and name .. "Bg", frame)
  -- UIPanelCloseButtonDefaultAnchors (SUPT:153-157) as Forever loads it (UI/Blizzard_SharedXML/Camelot/
  -- SharedUIPanelTemplates.lua:1-5), with UIPanelCloseButton_OnClick (Mainline/SharedUIPanelTemplates.lua:152-164).
  local close = make("Button", name and name .. "CloseButton", frame, 510)
  close:SetSize(28, 28)
  close:SetPoint("TOPRIGHT", 0, 3)
  close:SetScript("OnClick", function(self)
    local parent = rawget(self, "__parent")
    local ask = parent and rawget(parent, "onCloseCallback")
    if parent and (not ask or ask(self)) then env.HideUIPanel(parent) end
  end)
  frame.CloseButton = close
end)

inPart("DefaultPanelFlatTemplate", { GetTitleText = getTitleText, SetTitle = setTitle }, function(frame, name, make)
  titledPanel(frame, name, make, 30) -- SUPT:549-558
  frame.Bg = make("Frame", name and name .. "Bg", frame, 0) -- FlatPanelBackgroundTemplate (SUPT:404-435)
end)

inPart("UIPanelCloseButtonNoScripts", {}, function(frame) -- SUPT:134-140
  frame:SetFrameLevel(510)
  frame:SetSize(24, 24)
end, "Click")

inPart("InsetFrameTemplate3", {}) -- UI/Blizzard_UIPanelTemplates/Mainline/UIPanelTemplates.xml:724-799: a border and its fill

-- CollectionsBackgroundTemplate (UI/Blizzard_SharedXML/Mainline/SharedCollectionTemplates.xml:56-202), at its parent's level
-- (useParentLevel, InsetFrameTemplate, SUPT:389). It brings two anchors, which a window that wants others must clear.
inPart("CollectionsBackgroundTemplate", {}, function(frame)
  local parent = rawget(frame, "__parent")
  if parent then frame:SetFrameLevel(parent.__level) end
  frame:SetPoint("TOPLEFT", 4, -60)
  frame:SetPoint("BOTTOMRIGHT", -6, 5)
end)

-- MaximizeMinimizeButtonFrameMixin (SharedUIPanelTemplates.lua:672-749; OnLoad as Forever has it, Camelot/
-- SharedUIPanelTemplates.lua:7-9; SUPT:1070-1101). The first argument, isAutomaticAction, matters only to a frame with a
-- CVar, and SetMinimizedCVar is refused. The template also names itself parent.MaxMinButtonFrame (parentKey). No source
-- read here says whether CreateFrame does that, so here it does not. Both buttons play
-- SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON, 856, with no mute.
local function resize(minimized, callback)
  return function(self, _, skipCallback)
    if rawget(self, callback) and not skipCallback then rawget(self, callback)(self) end
    self.isMinimized = minimized
    self.MaximizeButton:SetShown(minimized) -- SetMinimizedLook and SetMaximizedLook: this one first (:741-749)
    self.MinimizeButton:SetShown(not minimized)
  end
end
inPart("MaximizeMinimizeButtonFrameTemplate", {
  IsMinimized = function(self) return rawget(self, "isMinimized") end,
  SetOnMaximizedCallback = function(self, callback) self.maximizedCallback = callback end,
  SetOnMinimizedCallback = function(self, callback) self.minimizedCallback = callback end,
  Maximize = resize(false, "maximizedCallback"),
  Minimize = resize(true, "minimizedCallback"),
}, function(frame, _, make, env)
  frame:SetFrameLevel(510)
  frame:SetSize(28, 28)
  for key, method in pairs({ MaximizeButton = "Maximize", MinimizeButton = "Minimize" }) do
    frame[key] = make("Button", nil, frame)
    frame[key]:SetScript("OnClick", function(self)
      local parent = self:GetParent()
      parent[method](parent)
      if env.PlaySound then env.PlaySound(856) end
    end)
  end
  frame.MaximizeButton:Hide()
end, nil, "OnShow")

-- GameTooltipTemplate (UI/Blizzard_GameTooltip/Mainline/GameTooltip.xml:4-37; strata and hidden: UI/Blizzard_SharedXML/
-- SharedTooltipTemplates.xml:10, 95). None of the methods its Lua adds is given.
inPart("GameTooltipTemplate", {}, function(frame)
  frame:SetFrameStrata("TOOLTIP")
  frame:RegisterEvent("TOOLTIP_DATA_UPDATE") -- UI/Blizzard_GameTooltip/Mainline/GameTooltip.lua:306-312
  frame:Hide()
end, "AddLine", "OnHide OnEvent OnTooltipCleared OnTooltipSetDefaultAnchor")

-- TalentFrameStarGridTemplate (UI/Blizzard_SharedTalentUI/Blizzard_SharedTalentFrameTemplates.xml:231-241; its mixin:
-- .lua:271-298) is a GridLayoutFrame (UI/Blizzard_SharedXML/LayoutFrame.xml:132; LayoutFrame.lua:539-625, 488-533, 12-16).
-- Layout here places the stars and takes their size. The grid is not isHorizontal, so stride is the number of stars in a
-- column: 1, as it comes, makes a row, and 3 makes a column of three (LayoutFrame.lua:553-559; GridLayoutUtil.lua:104-108).
-- CreateTexturePool (UI/Blizzard_SharedXMLBase/Pools.lua:41-70): a new star is hidden, and one put away is hidden and loses
-- its place (:519-522).
local function starPool(grid)
  local free, active = {}, {}
  return refusing("the star pool", {
    ReleaseAll = function()
      for star in pairs(active) do
        star:Hide()
        star:ClearAllPoints()
        active[star], free[#free + 1] = nil, star
      end
    end,
    Acquire = function()
      local star, isNew = table.remove(free), false
      if not star then
        star, isNew = grid:CreateTexture(nil, "ARTWORK"), true
        star:Hide()
      end
      active[star] = true
      return star, isNew
    end,
    EnumerateActive = function() -- UI/Blizzard_SharedXMLBase/SecureTypes.lua:64-71
      return function(_, star) return next(active, star) end
    end,
  })
end
inPart("TalentFrameStarGridTemplate", {
  SetStars = function(self, filled, total)
    self.starPool:ReleaseAll()
    for i = 1, total do
      local star, isNew = self.starPool:Acquire()
      if isNew then star:SetSize(20, 18) end
      star.layoutIndex = i
      star:SetAtlas(i <= filled and "auctionhouse-icon-favorite" or "auctionhouse-icon-favorite-off", false)
      star:Show()
    end
    self:Layout()
  end,
  Layout = function(self)
    for key in ([[childYPadding layoutFramesGoingRight layoutFramesGoingUp paddingToLast skipLayoutOnShow fixedWidth
      fixedHeight minimumWidth maximumWidth minimumHeight maximumHeight widthPadding heightPadding]]):gmatch("%S+") do
      if rawget(self, key) ~= nil then error("the stub client does not lay a star grid out by " .. key, 2) end
    end
    if self.stride < 1 or self.stride % 1 ~= 0 then
      error("the stub client does not lay a star grid out by a stride of " .. self.stride, 2)
    end
    if not self:IsShown() then return end -- it waits for OnShow (LayoutFrame.lua:12-16, 591-594)
    local width, height = 1, 1
    for star in self.starPool:EnumerateActive() do
      if not star:IsShown() then error("the stub client does not lay a star grid out by a hidden star", 2) end
      if star:GetWidth() ~= 20 or star:GetHeight() ~= 18 then
        error("the stub client does not lay a star grid out by a star of another size", 2)
      end
      local line, place = math.floor((star.layoutIndex - 1) / self.stride), (star.layoutIndex - 1) % self.stride
      local column, row = line, place
      if rawget(self, "isHorizontal") then column, row = place, line end
      local x, y = column * (20 + self.childXPadding), row * 18
      star:ClearAllPoints()
      star:SetPoint("TOPLEFT", self, "TOPLEFT", x, 0 - y)
      width, height = math.max(width, x + 20), math.max(height, y + 18)
    end
    self:SetSize(width, height)
  end,
}, function(frame)
  frame.stride, frame.childXPadding = 1, 2
  frame.starPool = starPool(frame)
  frame:SetScript("OnShow", function(self) self:Layout() end)
  frame:Layout()
end)

-- AnimatedShineTemplate (UI/Blizzard_AnimatedShine/Shared/AnimatedShine.xml:3-37, AnimatedShine.lua:17-39, loaded for every
-- game type). Start runs until Stop. The sparks' way round the frame is not modelled.
inPart("AnimatedShineTemplate", {
  Start = function(self, r, g, b)
    for i = 1, 4 do
      self["Shine" .. i]:Show()
      if r then self["Shine" .. i]:SetVertexColor(r, g, b) end
    end
  end,
  Stop = function(self) for i = 1, 4 do self["Shine" .. i]:Hide() end end,
}, function(frame, _, make)
  frame:SetSize(37, 37)
  for i = 1, 4 do
    frame["Shine" .. i] = make("Texture", nil, frame)
    frame["Shine" .. i]:SetSize(13, 13)
    frame["Shine" .. i]:Hide()
  end
end)

-- KeyBindingTemplate (SUPT:2292-2310): a key's picture over the whole frame, and its name in Number16Font, black, in the middle.
inPart("KeyBindingTemplate", {}, function(frame, _, make)
  frame:SetSize(40, 35)
  frame.KeyIcon = make("Texture", nil, frame)
  frame.KeyIcon:SetPoint("TOPLEFT")
  frame.KeyIcon:SetPoint("BOTTOMRIGHT")
  frame.KeyIcon:SetAtlas("newplayertutorial-icon-key")
  frame.KeyBind = make("FontString", nil, frame)
  frame.KeyBind.__font = "Number16Font"
  frame.KeyBind:SetPoint("CENTER", frame.KeyIcon)
end)

-- Whether a button is enabled, for the buttons that say so here: an ordinary button of this stub answers nothing. Click is
-- the left button's, released, and runs OnClick alone, or nothing on a disabled button. The calls are recorded as on any
-- button. A test that is the mouse itself reads a script with GetScript, so that is where a script the client would not
-- run on a disabled button is refused, a window's own too: OnClick, and OnEnter and OnLeave before
-- SetMotionScriptsWhileDisabled(true). That is false by default (UI/Blizzard_SharedXML/UI.xsd:935), and Blizzard sets it
-- wherever a disabled button has a tooltip (UI/Blizzard_StaticPopup_Game/Mainline/GameDialogDefs.lua:209).
local function mouse(self, script)
  if self.__enabled then return end
  if script == "OnClick" then error("the client runs no OnClick on a disabled button", 3) end
  if (script == "OnEnter" or script == "OnLeave") and not rawget(self, "__hoversDisabled") then
    error("the client runs no " .. script .. " on a disabled button before SetMotionScriptsWhileDisabled(true)", 3)
  end
end
local function switch(name, enabled)
  return function(self, on)
    self.__calls[#self.__calls + 1] = { name, on }
    if enabled == nil then self.__enabled = on and true or false else self.__enabled = enabled end
  end
end
local BUTTON = {
  Enable = switch("Enable", true),
  Disable = switch("Disable", false),
  SetEnabled = switch("SetEnabled"),
  IsEnabled = function(self) return self.__enabled end,
  GetScript = function(self, script)
    mouse(self, script)
    return self.__scripts[script]
  end,
  Click = function(self, button, down)
    if (button or "LeftButton") ~= "LeftButton" or down then refuse("a button", "such a click", 3) end
    self.__calls[#self.__calls + 1] = { "Click", button, down }
    local run = self.__enabled and self:GetScript("OnClick")
    if run then run(self, "LeftButton", false) end
  end,
}
-- StaticPopupButtonTemplate (UI/Blizzard_StaticPopup_Game/GameDialog.xml:3-49), for the popups below.
inPart("StaticPopupButtonTemplate", BUTTON, function(frame) frame.__enabled, frame.__text = true, "" end, "Click")

-- UIPanelButtonTemplate (SUPT:315-320) = UIPanelButtonNoTooltipTemplate (UI/Blizzard_SharedXML/SecureUIPanelTemplates.
-- xml:39-86) with UIPanelButtonMixin (SharedUIPanelTemplates.lua:223-238), made from DisabledTooltipButtonMixin (UI/
-- Blizzard_SharedXML/SharedTooltipTemplates.lua:320-348). The scripts that only swap its art do nothing here. Its tooltip
-- is GameTooltip (GetAppropriateTooltip, UI/Blizzard_SharedXMLBase/FrameUtil.lua:318-320), which a test must make.
local PANEL_BUTTON = {
  SetText = function(self, text) -- a cstring, "" by default (SimpleButtonAPIDocumentation.lua:476-485)
    if text ~= nil and type(text) ~= "string" and type(text) ~= "number" then
      refuse("a button", "a text that is no string", 3)
    end
    self.__text = tostring(text or "")
  end,
  SetDisabledTooltip = function(self, reason, anchor) self.disabledTooltip, self.disabledTooltipAnchor = reason, anchor end,
  SetDisabledState = function(self, disabled, reason, anchor)
    self:SetEnabled(not disabled)
    self:SetDisabledTooltip(reason, anchor)
  end,
  SetMotionScriptsWhileDisabled = function(self, on)
    self.__calls[#self.__calls + 1] = { "SetMotionScriptsWhileDisabled", on }
    self.__hoversDisabled = on
  end,
}
for name, how in pairs(BUTTON) do PANEL_BUTTON[name] = how end
inPart("UIPanelButtonTemplate", PANEL_BUTTON, function(frame, name, make, env)
  frame.__enabled, frame.__hoversDisabled, frame.__text = true, false, ""
  frame:SetSize(40, 22)
  -- ButtonText (:81): the font string that the button's own SetText and GetText mean.
  frame.Text = make("FontString", name and name .. "Text", frame)
  frame.Text.SetText = function(self, text) self:GetParent():SetText(text) end
  frame.Text.GetText = function(self) return self:GetParent():GetText() end
  local function tooltip() return env.GameTooltip or error("the stub client has no GameTooltip until the test makes one", 0) end
  frame:SetScript("OnEnter", function(self)
    mouse(self, "OnEnter")
    if rawget(self, "tooltipDisabled") then return end
    local text, reason = rawget(self, "tooltipText"), rawget(self, "disabledTooltip")
    if text then
      tooltip():SetOwner(self, rawget(self, "tooltipAnchor") or "ANCHOR_RIGHT")
      env.GameTooltip_SetTitle(tooltip(), text)
      tooltip():Show()
    elseif not self.__enabled and reason ~= nil then -- GameTooltip_ShowDisabledTooltip (SharedTooltipTemplates.lua:133-140)
      tooltip():SetOwner(self, rawget(self, "disabledTooltipAnchor"))
      env.GameTooltip_SetTitle(tooltip(), reason, env.CreateColor(1, 32 / 255, 32 / 255), true) -- RED_FONT_COLOR, #FF2020
      tooltip():Show()
    end
  end)
  frame:SetScript("OnLeave", function() if env.GameTooltip then env.GameTooltip:Hide() end end)
end, "Click", "OnMouseDown OnMouseUp OnShow OnEnable OnDisable")

-- Keeper's Path. As above, model only the parts the windows use. No atlas metrics or font metrics of our own.
-- SUPT:1008-1068, Mainline/SharedUIPanelTemplates.lua:309-434 and Camelot/SharedUIPanelTemplates.lua:12-14.
local function sideIcon(tab, pressed)
  tab.Icon:ClearAllPoints()
  tab.Icon:SetPoint("CENTER", pressed and -3 or -4, pressed and -1 or 0)
end
local function fillIcon(tab)
  if rawget(tab, "fillToInterior") then
    local extent = rawget(tab, "interiorExtent") or 50
    tab.Icon:SetTexCoord(0.03125, 0.96875, 0.03125, 0.96875)
    tab.Icon:SetSize(extent, extent)
  end
end
inPart("LargeSideTabButtonTemplate", {
  SetCustomOnMouseUpHandler = function(self, handler) self.customMouseUpHandler = handler end,
  SetFillToInterior = function(self, fill, extent)
    self.fillToInterior, self.interiorExtent = fill, extent
    fillIcon(self)
  end,
  SetChecked = function(self, checked)
    local atlas = rawget(self, checked and "activeAtlas" or "inactiveAtlas")
    if atlas then self.Icon:SetAtlas(atlas, true) end
    self.SelectedTexture:SetShown(checked)
    fillIcon(self)
  end,
}, function(tab, _, make, env)
  for key in ("Background Icon SelectedTexture TabGlow HighlightTexture"):gmatch("%S+") do
    tab[key] = make("Texture", nil, tab)
  end
  tab.Mask, tab.TabGlowAnimation = make("MaskTexture", nil, tab), tab:CreateAnimationGroup()
  tab.TabGlow:SetAlpha(0)
  local info = env.C_Texture and env.C_Texture.GetAtlasInfo and env.C_Texture.GetAtlasInfo("common-sidetab")
  if info and info.width and info.height then tab:SetSize(info.width, info.height - 5) end
  sideIcon(tab, false)
  tab:SetScript("OnMouseDown", function(self, button)
    if button == "LeftButton" then sideIcon(self, true) end
  end)
  tab:SetScript("OnMouseUp", function(self, button, inside)
    if button == "LeftButton" then
      sideIcon(self, false)
      if env.PlaySound then env.PlaySound(841) end -- Mainline/SoundKitConstants.lua:38
    end
    local handler = rawget(self, "customMouseUpHandler")
    if handler then handler(self, button, inside) end
  end)
  tab:SetScript("OnEnter", function(self)
    if not rawget(self, "tooltipText") then return end
    env.GameTooltip:SetOwner(self, "ANCHOR_RIGHT", -4, -4)
    env.GameTooltip:SetText(self.tooltipText)
    env.GameTooltip:Show()
  end)
  tab:SetScript("OnLeave", function() if env.GameTooltip then env.GameTooltip:Hide() end end)
end)

-- SUPT:932-1004, Mainline/SharedUIPanelTemplates.lua:251-281,437-468,542-585,611-670.
inPart("PanelTabButtonTemplate", BUTTON, function(tab, _, make)
  tab.__enabled, tab.__hoversDisabled, tab.__text = true, true, ""
  tab:SetSize(10, 32)
  tab:SetFrameLevel(tab:GetFrameLevel() + 4)
  tab:RegisterEvent("DISPLAY_SIZE_CHANGED")
  tab.Text = make("FontString", nil, tab)
  tab.Text.SetText = function(_, text) tab:SetText(text) end
  tab.Text.GetText = function() return tab:GetText() end
  tab.TabTextures = {}
  for key in ("LeftActive RightActive MiddleActive Left Right Middle LeftHighlight MiddleHighlight RightHighlight"):gmatch("%S+") do
    tab[key] = make("Texture", nil, tab)
    table.insert(tab.TabTextures, tab[key])
  end
  local parent = tab:GetParent()
  parent.Tabs = rawget(parent, "Tabs") or {}
  table.insert(parent.Tabs, tab)
end, "Click", "OnShow OnEnter OnLeave OnEvent")

local function panelTemplates(api, env)
  local function get(frame, i)
    return rawget(frame, "Tabs") and frame.Tabs[i] or env[frame:GetName() .. "Tab" .. i]
  end
  local function update(frame)
    if not rawget(frame, "selectedTab") then return end
    for i = 1, frame.numTabs do
      local tab = get(frame, i)
      local disabled = rawget(tab, "isDisabled")
      local active = not disabled and frame.selectedTab == i
      tab:SetEnabled(not disabled and not active)
      for _, name in ipairs({ "Left", "Right", "Middle" }) do
        tab[name]:SetShown(not active)
        tab[name .. "Active"]:SetShown(active)
      end
      tab.Text:ClearAllPoints()
      tab.Text:SetPoint("CENTER", tab, "CENTER", 0, active and -3 or 2)
    end
  end
  api("PanelTemplates_SetNumTabs", function(frame, n)
    frame.numTabs = n
    for i = 2, n do get(frame, i):SetPoint("TOPLEFT", get(frame, i - 1), "TOPRIGHT", 3, 0) end
  end)
  api("PanelTemplates_SetTab", function(frame, i) frame.selectedTab = i update(frame) end)
  api("PanelTemplates_DisableTab", function(frame, i) get(frame, i).isDisabled = 1 update(frame) end)
  api("PanelTemplates_EnableTab", function(frame, i) get(frame, i).isDisabled = nil update(frame) end)
end

-- SUPT:141-147 and UI/Blizzard_ObjectiveTracker/Blizzard_ObjectiveTrackerModule.xml:4-12.
inPart("UIPanelHideButtonNoScripts", BUTTON, function(button)
  button.__enabled = true
  button:SetSize(24, 24)
  button:SetFrameLevel(510)
end, "Click")
inPart("ObjectiveTrackerModuleMinimizeButtonTemplate", BUTTON, function(button)
  button.__enabled, button.smartNavigationIgnored = true, true
  button:SetSize(16, 16)
end, "Click")

-- UI/Blizzard_ItemButton/Mainline/ItemButtonTemplate.xml:165-225. No ItemButtonMixin here.
inPart("LargeItemButtonTemplate", BUTTON, function(button, _, make)
  button.__enabled, button.largeItemButton = true, true
  button:SetSize(147, 41)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  function button:Click(key, down)
    if key ~= "RightButton" then return BUTTON.Click(self, key, down) end
    if down then refuse("an item", "a press before release", 3) end
    self.__calls[#self.__calls + 1] = { "Click", key, down }
    local run = self.__enabled and self:GetScript("OnClick")
    if run then run(self, key, false) end
  end
  button.Name, button.Count = make("FontString", nil, button), make("FontString", nil, button)
  for key in ("Icon NameFrame IconBorder IconOverlay IconOverlay2"):gmatch("%S+") do
    button[key] = make("Texture", nil, button)
  end
  button.IconBorder:Hide()
  button.IconOverlay:Hide()
  button.IconOverlay2:Hide()
end, "Click")

local function childButton(make, parent, size, name)
  local button = make("Button", name, parent)
  for method, how in pairs(BUTTON) do button[method] = how end
  button.__enabled = true
  button:SetSize(size, size)
  return button
end

-- UI/Blizzard_PagedContent/Blizzard_PagingControls.xml:4-80, .lua:8-143. Default single-step navigation.
inPart("PagingControlsHorizontalTemplate", {
  GetMaxPages = function(self) return self.maxPages end,
  GetCurrentPage = function(self) return self.currentPage end,
  SetOverridePagedContentFrame = function(self, frame) self.overridePagedContentFrame = frame end,
  SetMaxPages = function(self, n)
    n = math.max(n, 1)
    if n == self.maxPages then return end
    self.maxPages = n
    if n < self.currentPage then self:SetCurrentPage(n) else self:UpdateControls() end
  end,
  SetCurrentPage = function(self, page)
    page = math.max(1, math.min(page, self.maxPages))
    if page == self.currentPage then return false end
    self.currentPage = page
    self:UpdateControls()
    local target = rawget(self, "overridePagedContentFrame") or self:GetParent()
    -- A bare stub frame raises on an absent field. A mixin may supply it through __index.
    local ok, callback = pcall(function() return target and target.OnPageChanged end)
    if ok and callback then callback(target) end
    return true
  end,
}, function(pager, _, make, env)
  pager:SetSize(100, 32)
  pager.PrevPageButton = childButton(make, pager, 32)
  pager.NextPageButton = childButton(make, pager, 32)
  pager.PageText = make("FontString", nil, pager)
  pager.currentPage, pager.maxPages = 1, 1
  pager.hideWhenSinglePage, pager.displayMaxPages = false, true
  pager.currentPageOnlyText, pager.currentPageWithMaxText = env.PAGE_NUMBER, env.PAGE_NUMBER_WITH_MAX
  function pager:UpdateControls()
    self.PrevPageButton:SetEnabled(self.currentPage > 1)
    self.NextPageButton:SetEnabled(self.currentPage < self.maxPages)
    local hide = self.hideWhenSinglePage and self.maxPages <= 1
    self:SetAlpha(hide and 0 or 1)
    local format = rawget(self, self.displayMaxPages and "currentPageWithMaxText" or "currentPageOnlyText")
    if not hide and format then self.PageText:SetText(format:format(self.currentPage, self.maxPages)) end
  end
  function pager:PreviousPage()
    if self:SetCurrentPage(self.currentPage - 1) and rawget(self, "prevPageSound") and env.PlaySound then env.PlaySound(self.prevPageSound) end
  end
  function pager:NextPage()
    if self:SetCurrentPage(self.currentPage + 1) and rawget(self, "nextPageSound") and env.PlaySound then env.PlaySound(self.nextPageSound) end
  end
  pager:UpdateControls()
  pager.PrevPageButton:SetScript("OnClick", function() pager:PreviousPage() end)
  pager.NextPageButton:SetScript("OnClick", function() pager:NextPage() end)
  pager:SetScript("OnMouseWheel", function(self, delta)
    if delta > 0 then self:PreviousPage() else self:NextPage() end
  end)
end)

-- UI/Blizzard_SharedXML/Shared/InputBox/InputBoxTemplates.xml:43-70,180-257, .lua:131-132,175-235.
-- Run OnTextChanged immediately for a programmatic change. The client can defer it to its next update.
inPart("SearchBoxTemplate", {}, function(box, name, make, env)
  local ctl = env.__ctl
  box.__text, box.__auto = "", false
  box.Instructions = make("FontString", nil, box)
  box.Instructions:SetText(env.SEARCH)
  for _, key in ipairs({ "Left", "Right", "Middle" }) do box[key] = make("Texture", nil, box) end
  box.searchIcon = make("Texture", name and name .. "SearchIcon", box)
  box.searchIcon:SetSize(10, 10)
  local clear = childButton(make, box, 17, name and name .. "ClearButton")
  box.clearButton = clear
  clear.Icon = make("Texture", nil, clear)
  clear.Icon:SetSize(10, 10)
  clear.Icon:SetAlpha(0.5)
  clear:SetScript("OnEnter", function(self) self.Icon:SetAlpha(1) end)
  clear:SetScript("OnLeave", function(self) self.Icon:SetAlpha(0.5) end)
  clear:SetScript("OnMouseDown", function(self)
    if self:IsEnabled() then self.Icon:SetPoint("TOPLEFT", self, "TOPLEFT", 4, -4) end
  end)
  clear:SetScript("OnMouseUp", function(self) self.Icon:SetPoint("TOPLEFT", self, "TOPLEFT", 3, -3) end)
  clear:SetScript("OnClick", function()
    if env.PlaySound then env.PlaySound(856) end -- Mainline/SoundKitConstants.lua:48
    box:SetText("")
    box:ClearFocus()
  end)
  local function fire(script, ...)
    local run = box:GetScript(script)
    if run then run(box, ...) end
  end
  function box:IsAutoFocus() return self.__auto end
  function box:SetAutoFocus(on) self.__auto = on or false end
  function box:HasFocus() return ctl.focus == self end
  function box:SetFocus()
    if self:HasFocus() then return end
    if ctl.focus then ctl.focus:ClearFocus() end
    ctl.focus = self
    fire("OnEditFocusGained")
  end
  function box:ClearFocus()
    if not self:HasFocus() then return end
    ctl.focus = nil
    fire("OnEditFocusLost")
  end
  function box:SetText(text)
    if self.__text == text then return end
    self.__text = text
    fire("OnTextChanged", false)
  end
  local function refresh(self)
    local show = self:HasFocus() or self:GetText() ~= ""
    local v = show and 1 or 0.6
    self.searchIcon:SetVertexColor(v, v, v)
    clear:SetShown(show)
  end
  box:SetScript("OnEditFocusGained", refresh)
  box:SetScript("OnEditFocusLost", refresh)
  box:SetScript("OnEscapePressed", box.ClearFocus)
  box:SetScript("OnEnterPressed", box.ClearFocus)
  box:SetScript("OnTextChanged", function(self)
    refresh(self)
    self.Instructions:SetShown(self:GetText() == "")
  end)
  refresh(box)
end, "SetAutoFocus")

-- A template that one test file alone needs: W.addTemplate(name, { methods =, children =, source = }), before the frames
-- that use it. methods and children are as in the two tables above, and either may be left out. source says where the
-- template is defined, as every entry above does. Each test file loads its own copy of this stub, so it stays there. A
-- template the stub already has is refused: what a frame answers must not depend on the test file.
function M.addTemplate(name, def)
  if type(def.source) ~= "string" or def.source == "" then
    error(name .. " needs a source: the file and line that define the template", 2)
  end
  if TEMPLATE_METHODS[name] or TEMPLATE_CHILDREN[name] then error(name .. " is already in the stub client", 2) end
  TEMPLATE_METHODS[name], TEMPLATE_CHILDREN[name] = def.methods or {}, def.children
end

-- Index the dump once for fast lookups.
local DUMP_INDEX = {}
for k, v in pairs(DUMP) do
  if type(k) == "number" then DUMP_INDEX[v] = true else DUMP_INDEX[k] = v end
end
local function present(path)
  local top, field = path:match("^([^.]+)%.?(.*)$")
  local entry = DUMP_INDEX[top]
  if entry == nil then return false end
  if field == "" then return true end
  if entry == true then return false end
  if entry.other_fields then return true end
  for _, f in ipairs(entry.fields or {}) do if f == field then return true end end
  return false
end
M.present = present

local TYPEMAP = {
  number = "number", luaIndex = "number", fileID = "number", time_t = "number", uiMapID = "number",
  WOWMONEY = "number", BigInteger = "number", BigUInteger = "number", size = "number", float = "number",
  cstring = "string", string = "string", WOWGUID = "string", UnitToken = "string",
  bool = "boolean", boolean = "boolean",
  TimerCallback = "function", LuaFunction = "function",
  ItemInfo = { number = true, string = true },
}

local function checkArgs(name, ...)
  local sig = SIG[name]
  if not sig or not sig.args then return end
  local n = select("#", ...)
  if n > #sig.args then
    error(("%s called with %d args; the client documents %d"):format(name, n, #sig.args), 3)
  end
  for i, a in ipairs(sig.args) do
    local v = select(i, ...)
    if v == nil then
      if not a.nilable then error(("%s: argument %d (%s) is required"):format(name, i, a.name), 3) end
    else
      local want = TYPEMAP[a.type]
      local ok = want == nil or (type(want) == "string" and type(v) == want) or (type(want) == "table" and want[type(v)])
      if not ok then
        error(("%s: argument %d (%s) should be %s, got %s"):format(name, i, a.name, a.type, type(v)), 3)
      end
    end
  end
end

function M.new()
  local ctl = {
    clock = 1000.0, timers = {}, tickers = {}, eventFrames = {}, printed = {}, errors = {},
    loot = nil, items = {}, spells = {}, displayToFile = {},
    untilWeek = 0, resting = false,
    titles = setmetatable({}, { __index = function() return false end }),
    professions = { indices = {} , info = {} },
    zone = { real = "Elwynn Forest", sub = "", map = nil },
    gameTime = { 12, 0 }, equip = {}, lure = { false }, playerGUID = "Player-1-0000000A",
    buildInfo = { "1.60.1", "70862", "Nov  6 2026", 16001 },
    serverTime = 1795000000,
  }
  local env = setmetatable({}, { __index = _G })
  env._G = env
  env.__ctl = ctl

  local function api(path, impl)
    assert(present(path), "stub for " .. path .. " but the Forever dump has no such API")
    local wrapped = function(...)
      checkArgs(path, ...)
      return impl(...)
    end
    local top, field = path:match("^([^.]+)%.?(.*)$")
    if field == "" then env[top] = wrapped
    else
      env[top] = rawget(env, top) or {}
      env[top][field] = wrapped
    end
  end

  -- Tests may add more stubs locally: ctl.api("C_Foo.Bar", impl). Each must exist in the dump.
  ctl.api = api

  -- WoW Lua extras -----------------------------------------------------------------------
  env.strsplit = function(delims, s)
    local set, out, cur = {}, {}, {}
    for i = 1, #delims do set[delims:sub(i, i)] = true end
    for i = 1, #s do
      local ch = s:sub(i, i)
      if set[ch] then out[#out + 1] = table.concat(cur); cur = {} else cur[#cur + 1] = ch end
    end
    out[#out + 1] = table.concat(cur)
    return unpack(out)
  end
  env.strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
  env.wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
  env.tinsert, env.tremove, env.format = table.insert, table.remove, string.format
  env.time, env.date = function(...) if select("#", ...) == 0 then return ctl.serverTime end return os.time(...) end, os.date
  env.tContains = function(t, v) for _, x in pairs(t) do if x == v then return true end end return false end
  env.CopyTable = function(t)
    local function cp(x) if type(x) ~= "table" then return x end local o = {} for k, v in pairs(x) do o[k] = cp(v) end return o end
    return cp(t)
  end
  env.Mixin = function(obj, ...) for i = 1, select("#", ...) do for k, v in pairs((select(i, ...))) do obj[k] = v end end return obj end
  env.CreateFromMixins = function(...) return env.Mixin({}, ...) end
  env.issecretvalue = function() return false end
  env.geterrorhandler = function() return function(err) ctl.errors[#ctl.errors + 1] = err end end
  env.hooksecurefunc = function(a, b, c)
    local t, name, fn = env, a, b
    if type(a) == "table" then t, name, fn = a, b, c end
    local orig = t[name]
    t[name] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end
  end
  env.print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
    ctl.printed[#ctl.printed + 1] = table.concat(parts, " ")
  end
  env.WOW_PROJECT_ID = 18
  env.SlashCmdList = {}
  env.UISpecialFrames = {}
  -- ColorMixin's methods (UI/Blizzard_SharedXMLBase/Color.lua:23-70), as far as R1's windows may need them. The fields are
  -- what the caller gave, as they always were here: a colour made without an alpha has no a, where the client stores 1.
  local COLOR = { __index = {
    GetRGB = function(self) return self.r, self.g, self.b end,
    GetRGBA = function(self) return self.r, self.g, self.b, self.a or 1 end,
    GenerateHexColorMarkup = function(self)
      return ("|cff%02x%02x%02x"):format(self.r * 255 + 0.5, self.g * 255 + 0.5, self.b * 255 + 0.5)
    end,
    WrapTextInColorCode = function(self, text) return self:GenerateHexColorMarkup() .. text .. "|r" end,
  } }
  env.CreateColor = function(r, g, b, a) return setmetatable({ r = r, g = g, b = b, a = a }, COLOR) end
  env.CreateVector3D = function(x, y, z) return { x = x, y = y, z = z } end
  env.Enum = { AddOnProfilerMetric = { RecentAverageTime = 1 }, SendAddonMessageResult = { Success = 0 } }

  -- Widgets ----------------------------------------------------------------------------------
  local newWidget, makeChild
  local impl = {}
  function impl.GetObjectType(self) return self.__type end
  function impl.GetName(self) return self.__name end
  function impl.SetScript(self, s, fn) self.__scripts[s] = fn end
  function impl.GetScript(self, s) return self.__scripts[s] end
  function impl.HookScript(self, s, fn)
    local old = self.__scripts[s]
    self.__scripts[s] = function(...) if old then old(...) end return fn(...) end
  end
  function impl.RegisterEvent(self, e)
    if not EVENTS[e] then error("Attempt to register unknown event \"" .. tostring(e) .. "\"", 2) end
    self.__events[e] = true
    ctl.eventFrames[self] = true
  end
  function impl.RegisterUnitEvent(self, e, ...)
    if not EVENTS[e] then error("Attempt to register unknown event \"" .. tostring(e) .. "\"", 2) end
    self.__events[e] = { ... }
    ctl.eventFrames[self] = true
  end
  function impl.UnregisterEvent(self, e) self.__events[e] = nil end
  function impl.UnregisterAllEvents(self) self.__events = {} end
  function impl.IsEventRegistered(self, e) return self.__events[e] ~= nil end
  function impl.Show(self)
    local was = self.__shown
    self.__shown = true
    if not was and self.__scripts.OnShow then self.__scripts.OnShow(self) end
  end
  function impl.Hide(self)
    local was = self.__shown
    self.__shown = false
    if was and self.__scripts.OnHide then self.__scripts.OnHide(self) end
  end
  function impl.SetShown(self, v) if v then self:Show() else self:Hide() end end
  function impl.IsShown(self) return self.__shown end
  function impl.IsVisible(self)
    local w = self
    while w do if not w.__shown then return false end w = rawget(w, "__parent") end
    return true
  end
  function impl.SetSize(self, w, h) self.__w, self.__h = w, h end
  function impl.GetSize(self) return self.__w, self.__h end
  function impl.SetWidth(self, w) self.__w = w end
  function impl.SetHeight(self, h) self.__h = h end
  function impl.GetWidth(self) return self.__w end
  function impl.GetHeight(self) return self.__h end
  function impl.SetPoint(self, ...) self.__points[#self.__points + 1] = { ... } end
  function impl.ClearAllPoints(self) self.__points = {} end
  function impl.GetNumPoints(self) return #self.__points end
  function impl.SetAllPoints(self, rel) self.__points = { { "ALL", rel } } end
  function impl.SetParent(self, p) self.__parent = p end
  function impl.GetParent(self) return self.__parent end
  function impl.SetAlpha(self, a) self.__alpha = a end
  function impl.GetAlpha(self) return self.__alpha end
  function impl.SetText(self, t) self.__text = t end
  function impl.GetText(self) return self.__text end
  function impl.SetTexture(self, t) self.__texture = t; return true end
  function impl.GetTexture(self) return self.__texture end
  function impl.SetFrameStrata(self, s) self.__strata = s end
  function impl.GetFrameStrata(self) return self.__strata or "MEDIUM" end
  -- Frame levels (ForeverAPI docs/widgets/Frame.md: GetFrameLevel, SetFrameLevel). [I] A new frame sits one level above
  -- its parent: inferred, no source read here says so. Blizzard's code fits it: an overlay lifted to its target's level
  -- + 2, clear of the target's children (UI/Blizzard_SharedXML/Shared/Scroll/ScrollBox.lua:46), and an XML attribute,
  -- useParentLevel (SUPT:389), that opts out of it. SetFrameLevel here moves only the frame itself, not its children.
  function impl.GetFrameLevel(self) return self.__level end
  function impl.SetFrameLevel(self, level) self.__level = level end
  function impl.CreateTexture(self, name) return newWidget("Texture", name, self) end
  function impl.CreateMaskTexture(self, name) return newWidget("MaskTexture", name, self) end
  function impl.CreateFontString(self, name, _, font)
    local s = newWidget("FontString", name, self)
    s.__font = font
    return s
  end
  function impl.SetFontObject(self, font)
    self.__calls[#self.__calls + 1] = { "SetFontObject", font }
    self.__font = font
  end
  -- The stub knows no letters. A test that lays text out gives ctl.stringWidth(text, font) -> its width; without it nobody knows.
  function impl.GetStringWidth(self) return ctl.stringWidth and ctl.stringWidth(rawget(self, "__text") or "", rawget(self, "__font")) end
  function impl.CreateLine(self, name) return newWidget("Line", name, self) end
  function impl.CreateAnimationGroup(self, name)
    self.__calls[#self.__calls + 1] = { "CreateAnimationGroup", name }
    return newWidget("AnimationGroup", name, self)
  end
  function impl.CreateAnimation(self, atype, name) return newWidget(atype or "Animation", name, self) end
  function impl.CreateActor(self) local a = newWidget("ModelSceneActor", nil, self); return a end
  function impl.SetDisplayInfo(self, id) self.__displayID = id; self.__modelFileID = ctl.displayToFile[id] end
  function impl.SetModelByCreatureDisplayID(self, id) impl.SetDisplayInfo(self, id); return self.__modelFileID ~= nil end
  function impl.GetModelFileID(self) return self.__modelFileID end
  function impl.IsLoaded(self) return self.__modelFileID ~= nil end
  function impl.GetDisplayInfo(self) return self.__displayID end

  newWidget = function(wtype, name, parent, template)
    local allowed = WIDGETS[wtype]
    assert(allowed, "CreateFrame: the Forever client has no widget type " .. tostring(wtype))
    local extras = {}
    for t in tostring(template or ""):gmatch("[^,%s]+") do
      local needs = IN_PART[t]
      if needs and needs ~= true and not allowed[needs] then
        error(("the stub client gives %s only to a widget that has %s, not to a %s"):format(t, needs, wtype), 3)
      end
      for m, how in pairs(TEMPLATE_METHODS[t] or {}) do extras[m] = how end
    end
    local w = { __type = wtype, __name = name, __parent = parent, __scripts = {}, __events = {},
      __shown = true, __points = {}, __calls = {}, __alpha = 1, __w = 0, __h = 0,
      __level = parent and (parent.__level or 0) + 1 or 0 }
    setmetatable(w, { __index = function(_, k)
      if type(extras[k]) == "function" then return extras[k] end
      if allowed[k] or extras[k] then
        return impl[k] or function(self, ...) self.__calls[#self.__calls + 1] = { k, ... } end
      end
      local refused = ""
      for t in tostring(template or ""):gmatch("[^,%s]+") do
        if IN_PART[t] then refused = refused .. "; the stub client gives no " .. tostring(k) .. " from " .. t end
      end
      error(("%s:%s is not a method the Forever client's %s widget has%s"):format(wtype, tostring(k), wtype, refused), 2)
    end })
    if type(name) == "string" then env[name] = w end
    for t in tostring(template or ""):gmatch("[^,%s]+") do
      local build = TEMPLATE_CHILDREN[t]
      if build then build(w, name, makeChild, env) end
    end
    return w
  end
  M.newWidget = newWidget
  makeChild = function(wtype, name, parent, level)
    local w = newWidget(wtype, name, parent)
    if level then w.__level = level end
    return w
  end

  env.CreateFrame = function(ftype, name, parent, template)
    return newWidget(ftype, name, parent, template)
  end
  env.UIParent = newWidget("Frame", "UIParent")
  env.ColoredProgressBarMixin = { ColorType = { Red = 1, Green = 2, Blue = 3, White = 4 } } -- ColoredProgressBar.lua:3-9
  env.DEFAULT_CHAT_FRAME = newWidget("ScrollingMessageFrame", "DEFAULT_CHAT_FRAME", env.UIParent)
  rawset(env.DEFAULT_CHAT_FRAME, "AddMessage", function(_, msg) ctl.printed[#ctl.printed + 1] = msg end)

  -- APIs (each must exist in the dump) -------------------------------------------------------
  api("GetTime", function() return ctl.clock end)
  api("GetServerTime", function() return ctl.serverTime end)
  api("GetBuildInfo", function() return unpack(ctl.buildInfo) end)
  api("GetLocale", function() return "enUS" end)
  api("GetGameTime", function() return ctl.gameTime[1], ctl.gameTime[2] end)
  api("GetRealZoneText", function() return ctl.zone.real end)
  api("GetSubZoneText", function() return ctl.zone.sub end)
  api("GetZoneText", function() return ctl.zone.real end)
  api("C_Map.GetBestMapForUnit", function() return ctl.zone.map end)
  api("UnitGUID", function(unit)
    if unit == "player" then return ctl.playerGUID end
    if unit == "softinteract" then return ctl.softInteract end -- what the game finds in front of him, or nil: Adapters/LineKeys.lua
    -- What the interact key acts on (NOW/Blizzard_FrameXML/Bindings_Camelot.xml:1140-1142). [I] His target before the other: no source read here
    -- says which. Blizzard's own comment, that this one can start an auto-attack and "softinteract" cannot, fits it
    -- (NOW/Blizzard_GamepadTargeting/Bindings.xml:7). P53. ctl.target.
    if unit == "anyinteract" then return ctl.target or ctl.softInteract end
  end)
  api("IsSwimming", function() return ctl.swimming == true end)
  -- What the fishing row asks (Adapters/Line.lua). ForeverAPI d7ba56e docs/systems/PlayerScript.md:1447-1453, 1501-1507: one
  -- boolean each. [I] IsPlayerMoving: whether it counts turning on the spot, no source read here says.
  api("IsMounted", function() return ctl.mounted == true end)
  api("IsPlayerMoving", function() return ctl.moving == true end)
  -- FA/systems/Unit.md:468-478: one boolean. ctl.falling. [I] It is true through a jump too, which has no event of its own: no source read here
  -- says so.
  api("IsFalling", function() return ctl.falling == true end)
  -- ForeverAPI d7ba56e docs/systems/Unit.md:758-767: name, displayName, textureID, startTimeMs, endTimeMs, isTradeskill,
  -- notInterruptible, spellID, isEmpowered, numEmpowerStages, castBarID; no values at all without a channel. No Fishing channel
  -- has been seen yet (P52). ctl.channel = { name, startMs, endMs, spellID }, handed on as it is, or nil.
  api("UnitChannelInfo", function(unit)
    local channel = ctl.channel
    if unit == "player" and channel then
      return channel[1], channel[1], 136245, channel[2], channel[3], false, false, channel[4], false, 0
    end
  end)
  -- The client's own words, enUS: docs/research/fishing-ui-addons.md section 4, and a client capture for the full bags
  -- (Adapters/Catch.lua's ERR_INVENTORY_FULL). Whether UI_ERROR_MESSAGE brings the first two is P14.
  env.ERR_FISH_NOT_HOOKED, env.ERR_FISH_ESCAPED = "No fish are hooked.", "Your fish got away!"
  env.ERR_INV_FULL = "Inventory is full."
  -- What the fishing row asks of bars, keys and settings (Adapters/LineKeys.lua). NOW/ = Blizzard's Forever source of build
  -- 1.60.1.71619 (docs/research/fishing-ui-addons.md, "Paths"), FA/ = ForeverAPI d7ba56e docs/. A test fills the tables.
  --   ctl.slots      action slot -> { kind, id }: GetActionInfo (FA/globals-undocumented.md:409; "spell", then the ID:
  --                  NOW/Blizzard_ActionBar/Shared/ActionButton.lua:524-527; "macro": NOW/Blizzard_GamepadActionBars/ActionBarEditFrame.lua:767)
  --   ctl.keys       { { key, command }, ... }: the bindings, in the order in which GetBindingKey names them (:441-443)
  --   ctl.overrides  key -> command: an override binding, which GetBindingAction tells only when it is asked for
  --   ctl.shortKeys  key -> the short form that GetBindingText gives when it is asked for one (ActionButton.lua:501)
  --   ctl.focus      the edit box that he types in, or nil: GetCurrentKeyBoardFocus (:479)
  --   ctl.known      spell -> true, ctl.addons folder -> true, ctl.cvars name -> text (FA/cvars.md:1544-1611 are the defaults)
  ctl.slots, ctl.keys, ctl.overrides, ctl.shortKeys, ctl.known, ctl.addons = {}, {}, {}, {}, {}, {}
  ctl.cvars = { SoftTargetInteract = "1", Sound_EnableAllSound = "1", Sound_EnableSFX = "1", Sound_MasterVolume = "1.0", Sound_SFXVolume = "1.0" }
  env.Enum.ActionBarSet = { None = 0, Mkb = 1, Gamepad = 2, All = 3 } -- NOW/Blizzard_APIDocumentationGenerated/ActionBarFrameDocumentation.lua:1146-1157
  api("GetActionInfo", function(slot)
    local action = ctl.slots[slot]
    if action then return action[1], action[2] end
  end)
  -- FA/systems/ActionBar.md:122-124: a list of slots, or no value at all. [I] It is none that finds nothing. A gamepad's slots lie behind the
  -- 180 of the bars (MULTIBAR_7_ACTIONBAR_PAGE is 15: NOW/Blizzard_ActionBar/Shared/MultiActionBars.lua:8).
  api("C_ActionBar.FindSpellActionButtons", function(spell, set)
    local found = {}
    for slot, action in pairs(ctl.slots) do
      if action[1] == "spell" and action[2] == spell and (set ~= 1 or slot <= 180) then found[#found + 1] = slot end
    end
    if found[1] then return found end
  end)
  -- FA/systems/ActionBar.md:733-735. ctl.unusable: slot -> true. [I] Fishing is usable wherever nothing speaks against it.
  ctl.unusable = {}
  api("C_ActionBar.IsUsableAction", function(slot) return ctl.slots[slot] ~= nil and not ctl.unusable[slot], false end)
  api("GetBindingKey", function(command)
    local found = {}
    for _, binding in ipairs(ctl.keys) do if binding[2] == command then found[#found + 1] = binding[1] end end
    return unpack(found)
  end)
  api("GetBindingAction", function(key, checkOverride)
    if checkOverride and ctl.overrides[key] then return ctl.overrides[key] end
    for _, binding in ipairs(ctl.keys) do if binding[1] == key then return binding[2] end end
    return ""
  end)
  api("GetBindingText", function(key, short) return key and (short == 1 and ctl.shortKeys[key] or key) or "" end)
  api("IsBindingForGamePad", function(key) return ("-" .. key):find("-PAD", 1, true) ~= nil end) -- NOW/Blizzard_SharedXML/Shared/GamepadConstants.lua:1-30
  env.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 } -- NOW/Blizzard_APIDocumentationGenerated/SpellBookConstantsDocumentation.lua
  panelTemplates(api, env)
  api("GetCurrentKeyBoardFocus", function() return ctl.focus end)
  -- NOW/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:211-222, 1058-1076: no panel opens for the dead, nor beside a window
  -- that wants the screen for itself. ctl.dead, ctl.noPanels.
  api("UnitIsDead", function(unit) return unit == "player" and ctl.dead == true end)
  api("UnitIsDeadOrGhost", function(unit) return unit == "player" and ctl.dead == true end) -- FA/systems/Unit.md:1448-1450
  api("CanOpenPanels", function() return not ctl.noPanels end)
  api("C_SpellBook.IsSpellKnown", function(spell, bank) return bank == 0 and ctl.known[spell] == true end) -- FA/systems/SpellBook.md:557-559
  api("C_CVar.GetCVar", function(name) return ctl.cvars[name] end) -- FA/systems/CVarScripts.md:31-37
  api("C_AddOns.IsAddOnLoaded", function(name) return ctl.addons[name] == true, ctl.addons[name] == true end) -- FA/systems/AddOns.md:248-250
  -- Blizzard's eight bars of twelve buttons, made when a test asks for them: each with its own .action and .bindingAction, on a bar that
  -- is hidden or shown (NOW/Blizzard_ActionBar/Shared/ActionBar.lua:3-37, ActionButton.lua:480-496, MultiActionBars.xml:46-224 and
  -- MultiActionBars.lua:1-8, ActionButtonUtil.lua:34-43). Only the main bar is shown from the start. ctl.page(n) turns it to page n.
  function ctl.bars()
    local names = {}
    for i, bar in ipairs({ { "MainActionBar", 1, "ACTION", "ActionButton" }, { "MultiBarBottomLeft", 6, "MULTIACTIONBAR1" },
      { "MultiBarBottomRight", 5, "MULTIACTIONBAR2" }, { "MultiBarLeft", 4, "MULTIACTIONBAR4" }, { "MultiBarRight", 3, "MULTIACTIONBAR3" },
      { "MultiBar5", 13, "MULTIACTIONBAR5" }, { "MultiBar6", 14, "MULTIACTIONBAR6" }, { "MultiBar7", 15, "MULTIACTIONBAR7" } }) do
      local name, page, command, prefix = unpack(bar)
      local frame = newWidget("Frame", name, env.UIParent)
      if i > 1 then frame:Hide() end
      names[i] = prefix or name .. "Button"
      for n = 1, 12 do
        local button = newWidget("CheckButton", names[i] .. n, frame)
        button.action, button.bindingAction = (page - 1) * 12 + n, command .. "BUTTON" .. n
      end
    end
    env.ActionButtonUtil = { ActionBarButtonNames = names }
  end
  function ctl.page(page) for n = 1, 12 do env["ActionButton" .. n].action = (page - 1) * 12 + n end end
  -- The same without a channel's stages: name, displayName, textureID, startTimeMs, endTimeMs, ... (FA/systems/Unit.md), and no values at
  -- all while he casts nothing. ctl.casting = the name of the spell.
  api("UnitCastingInfo", function(unit) if unit == "player" and ctl.casting then return ctl.casting, ctl.casting, 136245, 0, 0 end end)
  api("GetInventoryItemID", function(_, slot) return ctl.equip[slot] end)
  api("GetWeaponEnchantInfo", function() return unpack(ctl.lure) end)
  ctl.spellNameCalls = {}
  api("C_Spell.GetSpellName", function(id) ctl.spellNameCalls[#ctl.spellNameCalls + 1] = id; return ctl.spells[id] end)
  -- ForeverAPI d7ba56e docs/systems/DateAndTime.md:71-73. Twelve hours is only a number to start from; like ctl.serverTime
  -- it stands still until a test sets it.
  ctl.untilReset = 43200
  -- ForeverAPI d7ba56e, docs/systems/DateAndTime.md:80, PlayerScript.md:1519 and Title.md:39.
  -- PLAYER_UPDATE_RESTING and SKILL_LINES_CHANGED are in events.lua and fire through ctl.fire.
  api("C_DateAndTime.GetSecondsUntilWeeklyReset", function() return ctl.untilWeek end)
  api("IsResting", function() return ctl.resting end)
  api("IsTitleKnown", function(maskID) return ctl.titles[maskID] end)
  api("C_DateAndTime.GetSecondsUntilDailyReset", function() return ctl.untilReset end)
  api("C_SkillInfo.GetSkillLineInfoByID", function(id) return ctl.skillLines and ctl.skillLines[id] end)
  api("C_Timer.After", function(sec, fn) ctl.timers[#ctl.timers + 1] = { due = ctl.clock + sec, fn = fn } end)
  -- NewTicker(seconds, callback, iterations or nil) -> a ticker, which the callback gets too (ForeverAPI d7ba56e docs/
  -- systems/UITimer.md:22-24; UI/Blizzard_APIDocumentationGenerated/UITimerDocumentation.lua:79-87). Its Cancel and
  -- IsCancelled: UI/Blizzard_ShakeUtil/Blizzard_ShakeUtil.lua:16, 29. [I] A ticker that ran out was not cancelled.
  -- ctl.tickers holds the live ones, apart from ctl.timers, which tests count.
  local function dropTicker(ticker)
    for i, t in ipairs(ctl.tickers) do if t == ticker then table.remove(ctl.tickers, i) return end end
  end
  api("C_Timer.NewTicker", function(sec, fn, iterations)
    -- [I] The client runs a ticker of 0 s once a frame. Here ctl.advance would never get past it.
    if sec <= 0 then error("C_Timer.NewTicker: the stub client has no frames to run a ticker of " .. sec .. " s on", 3) end
    local ticker = { due = ctl.clock + sec, every = sec, fn = fn, left = iterations or math.huge }
    local cancelled = false
    function ticker:Cancel() cancelled = true; dropTicker(self) end
    function ticker:IsCancelled() return cancelled end
    ctl.tickers[#ctl.tickers + 1] = ticker
    return ticker
  end)
  api("GetProfessions", function() local i = ctl.professions.indices return i[1], i[2], i[3], i[4], i[5] end)
  api("GetProfessionInfo", function(index) local info = ctl.professions.info[index]; if info then return unpack(info) end end)
  api("IsFishingLoot", function() return ctl.loot ~= nil and ctl.loot.isFishing == true end)
  api("GetNumLootItems", function() return ctl.loot and #ctl.loot.slots or 0 end)
  local function slot(i) return ctl.loot and ctl.loot.slots[i] end
  api("GetLootSlotType", function(i) local s = slot(i) return s and (s.slotType or 1) end)
  api("GetLootSlotLink", function(i) local s = slot(i) return s and s.link end)
  api("GetLootSlotInfo", function(i)
    local s = slot(i)
    if s then return s.texture, s.name, s.qty or 1, s.currencyID, s.quality or 1, false, s.isQuest or false, s.questID, false end
  end)
  api("GetLootSourceInfo", function(i) local s = slot(i) if s and s.sources then return unpack(s.sources) end end)
  api("C_Item.GetItemInfoInstant", function(item)
    local it = ctl.items[tonumber(item)]
    if it and it.instant then return unpack(it.instant) end
  end)
  -- ForeverAPI d7ba56e docs/systems/Item.md:537-539: the icon alone, or nil. [I] Taken to be GetItemInfoInstant's (:558-560).
  api("C_Item.GetItemIconByID", function(item)
    local it = ctl.items[tonumber(item)]
    return it and it.instant and it.instant[5]
  end)
  api("C_Item.GetItemInfo", function(item)
    local it = ctl.items[tonumber(item)]
    if it and it.info and it.cached ~= false then return unpack(it.info, 1, 18) end
  end)
  ctl.framerate = 60
  api("GetFramerate", function() return ctl.framerate end)
  api("C_AddOnProfiler.GetAddOnMetric", function() return 0.05 end)
  ctl.guild, ctl.group, ctl.raid, ctl.playerName = false, false, false, "Tester"
  api("IsInGuild", function() return ctl.guild end)
  api("IsInGroup", function() return ctl.group end)
  api("IsInRaid", function() return ctl.raid end)
  api("UnitName", function(unit) if unit == "player" then return ctl.playerName end end)
  ctl.prefixes, ctl.addonSends = {}, {}
  -- Returns Enum.RegisterAddonMessagePrefixResult: 0 Success, 1 DuplicatePrefix, 2 InvalidPrefix (client docs).
  api("C_ChatInfo.RegisterAddonMessagePrefix", function(prefix)
    if #prefix == 0 or #prefix > 16 then return 2 end
    if ctl.prefixes[prefix] then return 1 end
    ctl.prefixes[prefix] = true
    return 0
  end)
  api("C_ChatInfo.SendAddonMessage", function(prefix, msg, chatType, target)
    ctl.addonSends[#ctl.addonSends + 1] = { prefix = prefix, msg = msg, chatType = chatType, target = target }
    return ctl.sendResult or 0
  end)
  ctl.reloadCalls = 0
  api("ReloadUI", function() ctl.reloadCalls = ctl.reloadCalls + 1 end)
  api("C_Item.RequestLoadItemDataByID", function(item)
    local it = ctl.items[tonumber(item)]
    if it then it.requested = true end
  end)

  -- What R1's windows call of Blizzard's interface: the rule and the list stand above, at the templates.

  -- The tooltip helpers of docs/design/ui-style.md, row 13 (UI/Blizzard_SharedXML/SharedTooltipTemplates.lua:128-166;
  -- GameTooltip_ShowProgressBar: UI/Blizzard_GameTooltip/Mainline/GameTooltip.lua:553-560). Each call lands in the tooltip's
  -- own __calls as { its name, its arguments }, among the widget calls, in order. As in the client, the recipient must be a
  -- tooltip and a colour must be a colour object. There is no GameTooltip until a test makes one. What the
  -- client takes away stays in __calls: a SetTitle clears the lines before it, and a ShowProgressBar the bar before it.
  for name in ([[SetTitle AddNormalLine AddHighlightLine AddInstructionLine AddErrorLine AddDisabledLine AddColoredLine
    ShowProgressBar]]):gmatch("%S+") do
    name = "GameTooltip_" .. name
    api(name, function(tooltip, ...)
      local _ = tooltip.AddLine -- raises on a widget that is no tooltip
      local text, color = ...
      if name == "GameTooltip_ShowProgressBar" then
        for i = 1, 3 do if type((select(i, ...))) ~= "number" then refuse(name, "a value that is no number", 4) end end
      elseif type(text) ~= "string" and type(text) ~= "number" then refuse(name, "a line without a text", 4) end
      if name == "GameTooltip_AddColoredLine" or (name == "GameTooltip_SetTitle" and color) then color:GetRGB() end
      tooltip.__calls[#tooltip.__calls + 1] = { name, ... }
    end)
  end

  -- ColorManager.GetColorDataForItemQuality (UI/Blizzard_Colors/Mainline/ColorManager.lua:52-60; each row: :19-26). The
  -- client asks C_ColorOverrides for the colours, so the player may have changed them. These are the wiki's defaults
  -- (docs/research/wow-progression-systems.md:10), for Enum.ItemQuality 0 to 8. ITEM_QUALITY_COLORS itself
  -- stays absent.
  local qualityColors = {}
  for i, hex in ipairs({ "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "00ccff", "00ccff" }) do
    local r, g, b = hex:match("(..)(..)(..)")
    local color = env.CreateColor(tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255, 1)
    qualityColors[i - 1] = { r = color.r, g = color.g, b = color.b, hex = color:GenerateHexColorMarkup(), color = color }
  end
  api("ColorManager.GetColorDataForItemQuality", function(quality) return qualityColors[quality] end)

  -- The windows a player talks and trades in, as plain hidden frames: UI/Blizzard_UIPanels_Game/Mainline/QuestFrame.xml:42,
  -- GossipFrame.xml:34, MerchantFrame.xml:94, TradeFrame.xml:179, Camelot/BankFrame.xml:59; UI/Blizzard_MailFrame/
  -- MailFrame.xml:277.
  for _, name in ipairs({ "QuestFrame", "GossipFrame", "MerchantFrame", "MailFrame", "BankFrame", "TradeFrame" }) do
    assert(present(name), name .. " is not in the Forever dump")
    newWidget("Frame", name, env.UIParent):Hide()
  end

  local function playSound(kit) if env.PlaySound then env.PlaySound(kit) end end

  -- Blizzard's popups, as far as R1's release and rename need them (UI/Blizzard_StaticPopup/StaticPopup.lua; what a dialog
  -- shows: UI/Blizzard_StaticPopup_Game/GameDialog.lua and .xml). They play 850 as they open and 851 as they close
  -- (GameDialog.lua:755-774), and no addon can mute them. A test presses their buttons with ctl.popup, below. How a dialog
  -- looks and where it stands is not modelled, nor is Escape outside the edit box. SetMaxLetters and SetMaxBytes are only
  -- recorded: the edit box takes what it is given. Only typing runs OnTextChanged here. In the client a SetText from code
  -- does too (its userInput says which), at a moment no source read here gives, so a test of a prefilled box must run that
  -- script itself.
  local POPUP_FIELDS = {}
  for key in ([[text button1 button2 OnAccept OnCancel OnShow OnHide timeout whileDead hideOnEscape hasEditBox maxLetters
    EditBoxOnEnterPressed EditBoxOnEscapePressed EditBoxOnTextChanged]]):gmatch("%S+") do POPUP_FIELDS[key] = true end

  -- Leaves a widget these methods alone, and its own fields. Reading the field empty is no mistake when it holds nothing.
  local function only(widget, what, methods, empty)
    local meta, given = getmetatable(widget), {}
    for name in methods:gmatch("%S+") do given[name] = true end
    local index = meta.__index
    meta.__index = function(self, key)
      if key == "GetScript" and given[key] then
        local get = index(self, key)
        return function(w, script) return get(w, script) or refuse(what, "the script " .. tostring(script), 3) end
      end
      if given[key] then return index(self, key) end
      if key ~= empty then refuse(what, key, 3) end
    end
    return widget
  end

  env.StaticPopupDialogs = {}
  local popupFrames, shownPopups, popupShows = {}, {}, 0 -- every dialog, those on screen, and how many were ever shown
  -- The client closes a popup with UIParent, handlers, sound and all. A frame of this stub does not hide with its parent.
  function env.UIParent.Hide(self)
    if #shownPopups > 0 then refuse("the client", "a popup under a hidden UIParent", 3) end
    impl.Hide(self)
  end
  -- A popup's definition, looked up and checked at each use, as an addon may change it at any time.
  local function popupInfo(which)
    local info, what = env.StaticPopupDialogs[which], "a popup (" .. tostring(which) .. ")"
    if not info then error("Dialog " .. tostring(which) .. " does not exist.", 4) end
    if getmetatable(info) then refuse(what, "a metatable", 5) end
    for key, v in pairs(info) do
      if not POPUP_FIELDS[key] or (key == "timeout" and v ~= 0) then refuse(what, key, 5) end
    end
    if info.text == "" then refuse(what, "an empty text", 5) end
    if not info.button1 then refuse(what, "a missing button1", 5) end
    return info
  end

  local function clickPopup(dialog, index) -- StaticPopup_OnClick, :695-759
    if index ~= 1 and index ~= 2 then refuse("a popup", "button " .. tostring(index), 3) end
    if not dialog:IsShown() then return end
    local which, info, keep = dialog.which, popupInfo(dialog.which), nil
    if index == 1 and info.OnAccept then keep = info.OnAccept(dialog, dialog.data, rawget(dialog, "data2"))
    elseif index == 2 and info.OnCancel then keep = info.OnCancel(dialog, dialog.data, "clicked") end
    if not keep and which == dialog.which then dialog:Hide() end
  end

  -- The client has StaticPopup1 to StaticPopup4 from the start (GameDialog.xml:348-367); here each is made at first use.
  local function popupFrame(i)
    if popupFrames[i] then return popupFrames[i] end
    local dialog = newWidget("Frame", "StaticPopup" .. i, env.UIParent)
    local text, box = newWidget("FontString", nil, dialog), newWidget("EditBox", nil, dialog)
    dialog.Text, dialog.EditBox, dialog.__buttons = text, box, {}
    for n = 1, 2 do
      local button = newWidget("Button", nil, dialog, "StaticPopupButtonTemplate")
      button:SetScript("OnClick", function(self, mouse, down) -- GameDialog.lua:54-57
        if self ~= button or mouse ~= "LeftButton" or down ~= false then refuse("a popup's button", "such a click", 3) end
        clickPopup(dialog, n)
      end)
      dialog.__buttons[n] = only(button, "a popup's button", [[GetText IsShown IsVisible Enable Disable SetEnabled IsEnabled Click
        GetScript]])
    end
    function dialog.GetTextFontString(self) return self.Text end -- the getters: GameDialog.lua:574-617
    function dialog.GetEditBox(self) return self.EditBox end
    function dialog.GetEditBoxText(self) return self:GetEditBox():GetText() end
    function dialog.GetButton(self, n) return self.__buttons[n] or refuse("a popup", "button " .. tostring(n), 3) end
    function dialog.GetButton1(self) return self:GetButton(1) end
    function dialog.GetButton2(self) return self:GetButton(2) end
    function box.SetText(self, value) -- a cstring, not nilable (SimpleEditBoxAPIDocumentation.lua:891-900)
      if type(value) ~= "string" then refuse("a popup's edit box", "a text that is no string", 3) end
      impl.SetText(self, value)
    end
    box:SetText("")
    for script, handler in pairs({ OnEnterPressed = "EditBoxOnEnterPressed", OnEscapePressed = "EditBoxOnEscapePressed",
      OnTextChanged = "EditBoxOnTextChanged" }) do -- StaticPopupEditBoxMixin (Blizzard_StaticPopup/SharedTemplates.lua:44-80)
      box:SetScript(script, function(self)
        local run = popupInfo(dialog.which)[handler]
        if run then run(self, dialog.data) end
      end)
    end
    dialog:SetScript("OnShow", function(self)
      local info = popupInfo(self.which)
      if info.OnShow then info.OnShow(self, self.data) end
      playSound(850)
    end)
    dialog:SetScript("OnHide", function(self) -- StaticPopup_OnHide, :630-664
      local info = popupInfo(self.which)
      if info.OnHide then info.OnHide(self, self.data) end
      box:SetText("")
      for n = #shownPopups, 1, -1 do if not shownPopups[n]:IsShown() then table.remove(shownPopups, n) end end
      playSound(851)
    end)
    dialog.__shown = false
    only(text, "a popup's text", "GetText IsShown IsVisible")
    only(box, "a popup's edit box", [[GetText SetText GetParent IsShown IsVisible SetFocus ClearFocus HighlightText
      SetMaxLetters SetMaxBytes GetScript]])
    popupFrames[i] = only(dialog, "a popup", "IsShown IsVisible Hide", "data")
    return dialog
  end

  api("StaticPopup_Show", function(which, arg1, arg2, data, insertedFrame, customOnHideScript) -- :309-431
    local info, what = popupInfo(which), "a popup (" .. which .. ")"
    if not env.UIParent:IsShown() then refuse("the client", "a popup under a hidden UIParent", 4) end
    if insertedFrame then refuse(what, "insertedFrame", 4) end
    if customOnHideScript then refuse(what, "customOnHideScript", 4) end
    -- The client's two show conditions (:1055-1060; GameDialog.lua:907-912), when the test supplies what they ask.
    if (env.InCinematic and env.InCinematic())
      or (not info.whileDead and env.UnitIsDeadOrGhost and env.UnitIsDeadOrGhost("player")) then
      if info.OnCancel then info.OnCancel(nil, data) end
      return nil
    end

    local dialog
    for _, shown in ipairs(shownPopups) do if shown.which == which then dialog = shown break end end
    if dialog then -- CancelAndHideDialog, :293-307
      dialog:Hide()
      local held = popupInfo(dialog.which) -- another popup, if hiding this one opened it in the same frame
      if held.OnCancel then held.OnCancel(dialog, dialog.data, "override") end
    else
      for i = 1, 4 do if not popupFrame(i):IsShown() then dialog = popupFrame(i) break end end
      if not dialog then refuse("the client", "a fifth popup", 4) end
    end

    dialog.which, dialog.data = which, data
    impl.SetText(dialog.Text, info.text:format(arg1, arg2))
    local box = dialog.EditBox
    box.__shown = info.hasEditBox and true or false
    if info.hasEditBox and info.maxLetters then box:SetMaxLetters(info.maxLetters) end
    for n = 1, 2 do -- SetupButtons (GameDialog.lua:319-343)
      local button, label = dialog:GetButton(n), info["button" .. n]
      button.__shown = label and true or false
      if label then
        impl.SetText(button, label)
        button:Enable()
      end
    end
    if not env.tContains(shownPopups, dialog) then shownPopups[#shownPopups + 1] = dialog end
    popupShows = popupShows + 1
    impl.Show(dialog)
    return dialog
  end)
  api("StaticPopup_Hide", function(which, data) -- :450-462
    for i = #shownPopups, 1, -1 do
      local dialog = shownPopups[i]
      if dialog and dialog.which == which and (not data or data == dialog.data) then dialog:Hide() end
    end
  end)
  api("StaticPopup_OnClick", clickPopup)
  api("StaticPopup_StandardEditBoxOnEscapePressed", function(box) box:GetParent():Hide() end) -- :152-154
  api("StaticPopup_IsAnyDialogShown", function() return #shownPopups > 0 end) -- :1051-1053

  -- MenuUtil.CreateContextMenu(owner or nil, generator, ...) (UI/Blizzard_Menu/MenuUtil.lua:151-167), one level deep: the
  -- generator fills the root description, and what it asked for is kept while the menu is open. A test reads it through
  -- ctl.menu() and presses an entry with ctl.pick, below. The menu plays 856 as it opens, and as an entry is pressed
  -- (MenuTemplates.lua:131-140), and no addon can mute them. What the addon gets back (the menu, an entry, the input) can
  -- be passed on and tested for nil, and refuses everything else.
  local openMenu, menuHandle = nil, refusing("an open menu") -- the client's menus take turns with one frame
  api("MenuUtil.CreateContextMenu", function(owner, generator, ...)
    owner = owner or env.UIParent
    local entries, drawn = {}, false
    local function add(kind, text, callback, data)
      if drawn then refuse("a context menu", "an entry made after the menu opened", 5) end
      if callback ~= nil and type(callback) ~= "function" then refuse("a menu's button", "a callback that is no function", 5) end
      entries[#entries + 1] = { kind = kind, text = text, callback = callback, data = data }
      return refusing("a menu's entry")
    end
    generator(owner, refusing("a context menu", {
      CreateTitle = function(text, color)
        if color then refuse("a menu's title", "a colour", 4) end
        return add("title", text)
      end,
      CreateButton = function(text, callback, data) return add("button", text, callback, data) end,
      -- MenuUtil.lua:224-230, MenuTemplates.lua:384-395, Menu.lua:699,892, MenuVariants.lua:60-62.
      CreateRadio = function(text, isSelected, callback, data)
        local result = add("radio", text, callback, data)
        entries[#entries].isSelected = isSelected
        return result
      end,
      CreateDivider = function() return add("divider") end,
    }), ...)
    drawn = true
    for _, entry in ipairs(entries) do
      if entry.kind == "radio" then
        entry.selected = entry.isSelected(entry.data)
        entry.isSelected = nil
      end
    end
    openMenu = nil -- every menu closes first (MenuManagerMixin:OpenMenuInternal, Menu.lua:2596-2607)
    if #entries == 0 then return nil end -- :2461-2467
    openMenu = { owner = owner, entries = entries }
    playSound(856)
    return menuHandle
  end)

  -- EventRegistry, by which Blizzard's Edit Mode says that it opens and closes (UI/Blizzard_SharedXMLBase/GlobalCallbackRegistry.lua:1;
  -- CallbackRegistry.lua:112-143, 184-223; UI/Blizzard_EditMode/Shared/EditModeManager.lua:105, 124). An owner has one callback for an
  -- event, which is given the owner. An error in one goes to the error handler, and the others still run (securecallfunction).
  assert(present("EventRegistry"))
  local callbacks = {}
  env.EventRegistry = refusing("EventRegistry", {
    RegisterCallback = function(event, func, owner, ...)
      if type(event) ~= "string" or type(func) ~= "function" then error("RegisterCallback requires a string and a function", 3) end
      if type(owner) ~= "table" or select("#", ...) > 0 then refuse("EventRegistry", "a callback without an owner, or with more", 4) end
      callbacks[event] = callbacks[event] or {}
      callbacks[event][owner] = func
      return owner
    end,
    TriggerEvent = function(event)
      for owner, func in pairs(callbacks[event] or {}) do
        local ok, err = pcall(func, owner)
        if not ok then env.geterrorhandler()(err) end
      end
    end,
  })

  -- Controller helpers ---------------------------------------------------------------------
  function ctl.fire(event, ...)
    local fired = 0
    for frame in pairs(ctl.eventFrames) do
      local reg = frame.__events[event]
      if reg then
        local units = type(reg) == "table" and reg or nil
        local unitOk = true
        if units and #units > 0 then
          unitOk = false
          for _, u in ipairs(units) do if u == (...) then unitOk = true end end
        end
        local handler = frame.__scripts.OnEvent
        if unitOk and handler then handler(frame, event, ...); fired = fired + 1 end
      end
    end
    return fired
  end
  -- Everything due within dt seconds runs in the order it is due, with ctl.clock at that moment. What is due at the same
  -- moment runs timers first, then in the order it was made: a choice of this stub, not something the client promises.
  local function nextDue(list, target)
    local best
    for i, t in ipairs(list) do if t.due <= target and (not best or t.due < list[best].due) then best = i end end
    return best
  end
  function ctl.advance(dt)
    local target = ctl.clock + dt
    while true do
      ctl.menu() -- each frame, the client looks whether the owner of the open menu can still be seen
      local i, j = nextDue(ctl.timers, target), nextDue(ctl.tickers, target)
      if not i and not j then break end
      if i and (not j or ctl.timers[i].due <= ctl.tickers[j].due) then
        local t = table.remove(ctl.timers, i)
        ctl.clock = math.max(ctl.clock, t.due)
        t.fn()
      else
        local t = ctl.tickers[j]
        ctl.clock = math.max(ctl.clock, t.due)
        t.due, t.left = t.due + t.every, t.left - 1
        if t.left <= 0 then dropTicker(t) end
        t.fn(t)
      end
    end
    ctl.clock = target
  end
  -- Press a button of the popup on screen, 1 to accept and 2 to cancel, after typing text into its edit box when text is
  -- given. Returns the dialog. It raises when a player could not do it, and when several popups are on screen, where a test
  -- must say which: dialog:GetButton(n):Click().
  function ctl.popup(index, text)
    if #shownPopups == 0 then error("no popup is on screen", 2) end
    if #shownPopups > 1 then error(#shownPopups .. " popups are on screen: click the one you mean", 2) end
    local dialog = shownPopups[1]
    if text then
      if not dialog.EditBox:IsShown() then error(dialog.which .. " has no edit box", 2) end
      local which, shows = dialog.which, popupShows
      dialog.EditBox:SetText(text)
      dialog.EditBox:GetScript("OnTextChanged")(dialog.EditBox)
      if not dialog:IsShown() or popupShows ~= shows then error("typing closed " .. which .. " or opened another", 2) end
    end
    local button = dialog:GetButton(index)
    if not button:IsVisible() then error(dialog.which .. " shows no button " .. index, 2) end
    if not button:IsEnabled() then error("button " .. index .. " of " .. dialog.which .. " is disabled", 2) end
    button:Click()
    return dialog
  end
  -- The context menu that is open, or nil: { owner =, entries = { { kind = "title", "button" or "divider", text =,
  -- callback =, data = }, ... } }. The client closes a menu whose owner can no longer be seen (Menu.lua:2547-2554).
  function ctl.menu()
    if openMenu and not openMenu.owner:IsVisible() then openMenu = nil end
    return openMenu
  end
  -- Press the entry with this text, or at this place among its entries, in the open context menu. It raises when a player
  -- could not press it. The callback's answer closes the menu when it is nil or false (Menu.lua:903-947, 2325-2350); any
  -- other is refused.
  function ctl.pick(which)
    local menu = ctl.menu()
    if not menu then error("no context menu is open", 2) end
    local name, found, buttons = tostring(which), menu.entries[which], 0
    if type(which) == "number" then name = "entry " .. which
    elseif which ~= nil then
      for _, entry in ipairs(menu.entries) do
        if entry.text == which then
          local pressable = entry.kind == "button" or entry.kind == "radio"
          if pressable then buttons = buttons + 1 end
          if not found or pressable then found = entry end
        end
      end
    end
    if not found then error("the menu has no entry " .. tostring(which), 2) end
    if buttons > 1 then
      error(buttons .. " entries read " .. name .. ": say which by its place in ctl.menu().entries", 2)
    end
    if found.kind ~= "button" and found.kind ~= "radio" then error(name .. " cannot be pressed: it is a " .. found.kind, 2) end
    playSound(856)
    if not found.callback then return end -- it closes nothing
    if found.callback(found.data, refusing("the input a menu's callback is given"), menuHandle) then
      refuse("a menu's callback", "an answer", 2)
    end
    if openMenu == menu then openMenu = nil end
  end
  function ctl.slash(msg) return env.SlashCmdList.AZEROTHAQUARIUM(msg) end

  return env, ctl
end

-- Load the addon the way the client does: TOC order, each file called with (addonName, ns).
function M.loadAddon(env, addonDir, savedVars)
  addonDir = addonDir or "AzerothAquarium"
  local name = addonDir:match("([^/]+)$")
  local toc = assert(io.open(addonDir .. "/" .. name .. ".toc", "r"))
  local files, meta = {}, {}
  for line in toc:lines() do
    line = line:gsub("\r$", "")
    local k, v = line:match("^##%s*([%w%-_]+):%s*(.-)%s*$")
    if k then meta[k] = v
    elseif line:match("%S") and not line:match("^#") then
      files[#files + 1] = (line:gsub("\\", "/"):gsub("^%s+", ""):gsub("%s+$", ""))
    end
  end
  toc:close()
  for k, v in pairs(savedVars or {}) do env[k] = v end
  local ns = {}
  for _, f in ipairs(files) do
    local chunk = assert(loadfile(addonDir .. "/" .. f))
    setfenv(chunk, env)
    chunk(name, ns)
  end
  env.__ctl.toc = meta
  env.__ctl.files = files
  return ns, meta
end

-- Boot sequence the client runs for an addon at login.
function M.boot(env, savedVars)
  local ns, meta = M.loadAddon(env, "AzerothAquarium", savedVars)
  env.__ctl.fire("ADDON_LOADED", "AzerothAquarium")
  env.__ctl.fire("PLAYER_LOGIN")
  return ns, meta
end

return M
