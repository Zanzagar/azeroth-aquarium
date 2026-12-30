-- What the stub client gives R1's windows of Blizzard's interface (tests/stubs/wow_env.lua, "What R1's windows use"), and
-- that it refuses the rest by name. Expected values here are read off Blizzard's Forever UI source, UI/ = Gethe/
-- wow-ui-source branch forever @ d9c22e3, not off the stub. Stub-verified only: what the real client does is not proved.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local function words(s)
  local list = {}
  for word in (s or ""):gmatch("%S+") do list[#list + 1] = word end
  return list
end

-- A client whose sounds a test can read: every PlaySound call lands in ctl.sounds.
local function client()
  local env, ctl = W.new()
  ctl.sounds = {}
  ctl.api("PlaySound", function(kit) ctl.sounds[#ctl.sounds + 1] = kit end)
  return env, ctl
end

local function make(env, template, wtype, name, parent)
  return env.CreateFrame(wtype or "Frame", name, parent or env.UIParent, template)
end

-- The last recorded call of a method the stub only records.
local function lastCall(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return widget.__calls[i] end
  end
end

-- Each template's name for its widget, what the stub gives of it, and some of what the client's has besides. The second
-- list is not whole: it holds what a window might reach for.
local TEMPLATES = {
  ColoredProgressBarTemplate = { gives = "SetText SetFillPercent SetFillTextureByColorType FillArea Fill Text",
    refuses = "SetFillWidth OnLoad Mask" },
  PanelDragBarTemplate = { type = "Button",
    gives = "Init SetTarget SetDragSuspended SetOnDragStartCallback SetOnDragStopCallback",
    refuses = "OnLoad OnDragStart OnDragStop UpdateCursor showCursorOnHover isMovingTarget" },
  PortraitFrameTemplate = {
    gives = "SetTitle GetTitleText SetPortraitToAsset GetPortrait TitleContainer PortraitContainer NineSlice Bg CloseButton",
    refuses = [[SetTitleColor SetTitleFormatted SetTitleOffsets SetBorder SetPortraitShown SetPortraitToUnit
      SetPortraitAtlasRaw SetPortraitTextureSizeAndOffset SetFrameLevelsFromBaseLevel HasPortraitTexture StartFocus
      FrameGlow LeftJumpHint TopTileStreaks layoutType]] },
  DefaultPanelFlatTemplate = { gives = "SetTitle GetTitleText TitleContainer NineSlice Bg",
    refuses = "SetTitleColor SetTitleFormatted SetTitleOffsets StartFocus FrameGlow layoutType CloseButton" },
  UIPanelCloseButtonNoScripts = { type = "Button", gives = "", refuses = "NarrationGetName" },
  UIPanelButtonTemplate = { type = "Button", gives = "SetDisabledTooltip SetDisabledState IsEnabled Click Text",
    refuses = "SetTextToFit FitToText GetDisabledTooltip OnEnter OnLeave Left Middle Right" },
  InsetFrameTemplate3 = { gives = "", refuses = "Bg BorderTopLeft BorderRightMiddle" },
  MaximizeMinimizeButtonFrameTemplate = {
    gives = "Maximize Minimize IsMinimized SetOnMaximizedCallback SetOnMinimizedCallback MaximizeButton MinimizeButton",
    refuses = "SetMinimizedCVar SkipResetOnShow SetMinimizedLook SetMaximizedLook OnLoad OnShow" },
  GameTooltipTemplate = { type = "GameTooltip", gives = "",
    refuses = "SetItemByID SetHyperlink SetUnit GetTooltipData RefreshData StatusBar NineSlice TextLeft1 layoutType" },
  CollectionsBackgroundTemplate = { gives = "", refuses = "NineSlice Bg BackgroundTile ShadowCornerTopLeft layoutType" },
  TalentFrameStarGridTemplate = { gives = "SetStars Layout starPool stride childXPadding",
    refuses = "OnLoad OnShow MarkDirty SetFixedWidth SetMinimumWidth GetLayoutChildren layoutFramesGoingRight" },
  AnimatedShineTemplate = { gives = "Start Stop Shine1 Shine2 Shine3 Shine4", refuses = "Update timer Shine5" },
  KeyBindingTemplate = { gives = "KeyIcon KeyBind", refuses = "UnboundText" }, -- that one is KeybindReminder.xml's
}

T.describe("The stub client gives a part of each template and refuses the rest by name", function()
  for template, lists in pairs(TEMPLATES) do
    T.it(template, function()
      local env = client()
      local wtype = lists.type or "Frame"
      local with, without = make(env, template, wtype), env.CreateFrame(wtype)
      for _, name in ipairs(words(lists.gives)) do T.truthy(with[name], name) end
      for _, name in ipairs(words(lists.refuses)) do
        T.raises(function() return with[name] end, "stub client gives no " .. name .. " from " .. template)
      end
      for _, name in ipairs(words(lists.gives .. " " .. lists.refuses)) do
        if not (wtype == "Button" and (name == "IsEnabled" or name == "Click")) then -- every button has these two
          local err = T.raises(function() return without[name] end, name .. " is not a method")
          T.falsy(err:find("stub client gives no"), "a frame without the template is refused as before")
        end
      end
    end)
  end

  T.it("a button's or a tooltip's template is given to such a widget alone, any other to every frame", function()
    local env = client()
    for template, needs in pairs({ UIPanelButtonTemplate = "Click", UIPanelCloseButtonNoScripts = "Click",
      GameTooltipTemplate = "AddLine" }) do
      for _, wtype in ipairs(words("Frame EditBox Slider")) do
        T.raises(function() make(env, template, wtype, "AaqTestWrong") end,
          "gives " .. template .. " only to a widget that has " .. needs .. ", not to a " .. wtype)
      end
      T.eq(env.AaqTestWrong, nil)
    end
    T.eq(make(env, "UIPanelButtonTemplate", "CheckButton"):IsEnabled(), true)
    T.eq(make(env, "InsetFrameTemplate3", "Button"):GetObjectType(), "Button", "the count well can be clicked")
    T.truthy(make(env, "PanelDragBarTemplate", "Frame").SetTarget) -- SUPT:1627 allows it
  end)

  T.it("a script of the client's template that changes nothing here is there, and does nothing", function()
    local env = client()
    for template, scripts in pairs({ PanelDragBarTemplate = "OnEnter OnLeave", MaximizeMinimizeButtonFrameTemplate = "OnShow",
      UIPanelButtonTemplate = "OnMouseDown OnMouseUp OnShow OnEnable OnDisable",
      GameTooltipTemplate = "OnHide OnEvent OnTooltipCleared OnTooltipSetDefaultAnchor" }) do
      local frame = make(env, template, TEMPLATES[template].type)
      local calls = #frame.__calls
      for _, name in ipairs(words(scripts)) do frame:GetScript(name)(frame) end
      T.eq(#frame.__calls, calls, template)
    end
  end)

  T.it("a frame of several templates has the parts of each, and a refusal names those that are given in part", function()
    local env = client()
    local f = make(env, "DefaultPanelFlatTemplate, AnimatedShineTemplate")
    f:SetTitle("Both")
    f:Start()
    T.eq(f.Shine4:IsShown(), true)
    T.eq(f.TitleContainer.TitleText:GetText(), "Both")
    T.raises(function() f:SetTitleColor() end, "from DefaultPanelFlatTemplate.*from AnimatedShineTemplate")
  end)
end)

T.describe("ColoredProgressBarTemplate", function()
  T.it("fills the track between its two 6 px ends", function()
    local env = client()
    local bar = make(env, "ColoredProgressBarTemplate")
    T.eq(bar:GetWidth(), 67)
    T.eq(bar:GetHeight(), 29)
    T.eq(bar.Fill:IsShown(), false, "empty at first")
    bar:SetSize(212, 29)
    bar:SetFillPercent(0.25)
    T.eq(bar.Fill:IsShown(), true)
    T.eq(bar.Fill:GetWidth(), 50, "a quarter of 200")
    T.deepEq(lastCall(bar.Fill, "SetTexCoord"), { "SetTexCoord", 0, 0.25, 1, 0 })
    bar:SetWidth(112)
    bar.FillArea:GetScript("OnSizeChanged")(bar.FillArea) -- the client fires it; the stub lays nothing out
    T.eq(bar.Fill:GetWidth(), 25, "the same quarter of a shorter bar")
    bar:SetWidth(212)
    bar:SetFillPercent(3)
    T.eq(bar.Fill:GetWidth(), 200, "never past the end")
    bar:SetFillPercent(-1)
    T.eq(bar.Fill:IsShown(), false, "a width of 0 would draw the whole texture, so it hides")
    bar:SetFillPercent(0.005)
    T.eq(bar.Fill:IsShown(), true, "one pixel shows")
    bar:SetWidth(10)
    bar:SetFillPercent(1)
    T.eq(bar.Fill:IsShown(), false, "a bar shorter than its ends has no track")
    bar:SetText("Rested")
    T.eq(bar.Text:GetText(), "Rested")
  end)

  T.it("takes its colour from ColoredProgressBarMixin.ColorType, and must be filled again after it", function()
    local env = client()
    local bar = make(env, "ColoredProgressBarTemplate")
    bar:SetWidth(212)
    for colour, atlas in pairs({ Red = "red", Green = "green", Blue = "blue", White = "white" }) do
      bar:SetFillPercent(0.5)
      bar:SetFillTextureByColorType(env.ColoredProgressBarMixin.ColorType[colour])
      T.deepEq(lastCall(bar.Fill, "SetAtlas"), { "SetAtlas", "common-stat-bar-" .. atlas, true })
      T.raises(function() bar.Fill:GetWidth() end, "the fill has its atlas's own size")
      bar:SetFillPercent(0.5)
      T.eq(bar.Fill:GetWidth(), 100)
    end
    local calls = #bar.Fill.__calls
    bar:SetFillTextureByColorType("Green") -- its name is no colour type
    T.eq(#bar.Fill.__calls, calls)
    T.eq(bar.Fill:GetWidth(), 100)
  end)
end)

T.describe("The parts of a template", function()
  T.it("have the sizes their XML gives, and answer them alike however they are asked", function()
    local env = client()
    local function size(part)
      local w, h = part:GetSize()
      T.eq(w, part:GetWidth())
      T.eq(h, part:GetHeight())
      return w .. "x" .. h
    end
    local bar = make(env, "ColoredProgressBarTemplate")
    T.eq(size(bar.FillArea), "55x29", "its two anchors give it these")
    T.eq(size(bar.Fill), "0x15")
    T.eq(size(bar.Text), "0x20")
    T.eq(size(make(env, "PortraitFrameTemplate").PortraitContainer), "1x1")
    local shine = make(env, "AnimatedShineTemplate")
    for i = 1, 4 do T.eq(size(shine["Shine" .. i]), "13x13") end
    bar:SetFillTextureByColorType(2)
    for _, ask in ipairs({ "GetWidth", "GetHeight", "GetSize" }) do
      T.falsy(pcall(bar.FillArea[ask]), ask .. " of nothing")
      T.raises(function() bar.Fill[ask](bar.Fill) end, "fill has its atlas's own size")
    end
  end)
end)

T.describe("KeyBindingTemplate", function()
  T.it("is a key's picture with its name in the middle", function()
    local cap = make(client(), "KeyBindingTemplate")
    T.deepEq({ cap:GetSize() }, { 40, 35 })
    T.deepEq(cap.KeyIcon.__points, { { "TOPLEFT" }, { "BOTTOMRIGHT" } })
    T.deepEq(lastCall(cap.KeyIcon, "SetAtlas"), { "SetAtlas", "newplayertutorial-icon-key" })
    T.eq(cap.KeyBind.__points[1][1], "CENTER")
    T.eq(cap.KeyBind.__points[1][2], cap.KeyIcon)
  end)
end)

T.describe("The width of a text", function()
  T.it("is what the test says of the text and its font, and nothing without a test's word", function()
    local env, ctl = client()
    local text = env.CreateFrame("Frame"):CreateFontString(nil, "ARTWORK", "GameFontNormal")
    text:SetText("Cast")
    T.eq(text:GetStringWidth(), nil)
    ctl.stringWidth = function(said, font) return said .. " in " .. font end
    T.eq(text:GetStringWidth(), "Cast in GameFontNormal")
    text:SetFontObject("GameFontNormalSmall")
    T.eq(text:GetStringWidth(), "Cast in GameFontNormalSmall")
    T.eq(make(env, "KeyBindingTemplate").KeyBind:GetStringWidth(), " in Number16Font")
  end)
end)

T.describe("EventRegistry", function()
  T.it("tells every owner's last callback for an event, whatever another one does, and refuses the rest", function()
    local env, ctl = client()
    local registry, heard = env.EventRegistry, {}
    local function hear(name) return function(...) heard[#heard + 1] = { name, ... } end end
    local first, second = {}, {}
    registry:RegisterCallback("EditMode.Enter", hear("never"), first)
    registry:RegisterCallback("EditMode.Enter", hear("enter"), first)
    registry:RegisterCallback("EditMode.Enter", function() error("boom", 0) end, second)
    registry:RegisterCallback("EditMode.Exit", hear("exit"), second)
    registry:TriggerEvent("EditMode.Enter")
    T.deepEq(heard, { { "enter", first } })
    T.deepEq(ctl.errors, { "boom" })
    registry:TriggerEvent("EditMode.Exit")
    T.deepEq(heard[2], { "exit", second })
    registry:TriggerEvent("EditMode.Other")
    T.eq(#heard, 2)
    T.raises(function() registry:RegisterCallback("EditMode.Enter", nil, first) end, "a string and a function")
    T.raises(function() registry:RegisterCallback("EditMode.Enter", print) end, "does not model a callback without an owner")
    T.raises(function() registry:UnregisterCallback("EditMode.Enter", first) end, "does not model UnregisterCallback")
  end)
end)

T.describe("PanelDragBarTemplate", function()
  local function drag(bar, script) bar:GetScript(script)(bar, "LeftButton") end
  local function moves(target)
    local n = { StartMoving = 0, StopMovingOrSizing = 0 }
    for _, call in ipairs(target.__calls) do if n[call[1]] then n[call[1]] = n[call[1]] + 1 end end
    return n.StartMoving .. " " .. n.StopMovingOrSizing
  end

  T.it("moves the frame it is on, or the target it is given", function()
    local env = client()
    local window, other = env.CreateFrame("Frame"), env.CreateFrame("Frame")
    local bar = make(env, "PanelDragBarTemplate", "Button", nil, window)
    T.deepEq(lastCall(bar, "RegisterForDrag"), { "RegisterForDrag", "LeftButton" })
    drag(bar, "OnDragStart")
    T.eq(moves(window), "1 0")
    drag(bar, "OnDragStop")
    T.eq(moves(window), "1 1")
    for _, method in ipairs({ "Init", "SetTarget" }) do
      bar[method](bar, other)
      drag(bar, "OnDragStart")
      drag(bar, "OnDragStop")
    end
    T.eq(moves(other), "2 2")
    T.eq(moves(window), "1 1", "and the first one stays")
  end)

  T.it("does not start when a drag-start callback returns false, nor stop when a drag-stop callback returns nothing", function()
    local env = client()
    local window = env.CreateFrame("Frame")
    local bar = make(env, "PanelDragBarTemplate", "Button", nil, window)
    local seen, start, stop = {}, false, nil
    bar:SetOnDragStartCallback(function(self) seen[#seen + 1] = self; return start end)
    bar:SetOnDragStopCallback(function(self) seen[#seen + 1] = self; return stop end)
    drag(bar, "OnDragStart")
    T.eq(moves(window), "0 0")
    start = true
    drag(bar, "OnDragStart")
    T.eq(moves(window), "1 0")
    drag(bar, "OnDragStop")
    T.eq(moves(window), "1 0", "a callback must return true, or the window sticks to the mouse")
    stop = true
    drag(bar, "OnDragStop")
    T.eq(moves(window), "1 1")
    T.eq(#seen, 4)
    T.eq(seen[1], bar)
  end)

  T.it("asks the target's own callbacks too, and its own have the last word", function()
    local env = client()
    local window = env.CreateFrame("Frame")
    local bar = make(env, "PanelDragBarTemplate", "Button", nil, window)
    local asked = {}
    window.onDragStartCallback = function(self) asked[#asked + 1] = self; return false end
    window.onDragStopCallback = function(self) asked[#asked + 1] = self; return false end
    drag(bar, "OnDragStart")
    drag(bar, "OnDragStop")
    T.eq(moves(window), "0 0")
    T.eq(asked[1], bar, "they get the bar, not the window")
    T.eq(asked[2], bar)
    bar:SetOnDragStartCallback(function() return true end)
    bar:SetOnDragStopCallback(function() return true end)
    drag(bar, "OnDragStart")
    drag(bar, "OnDragStop")
    T.eq(moves(window), "1 1")
  end)

  T.it("does nothing while it is suspended", function()
    local env = client()
    local window = env.CreateFrame("Frame")
    local bar = make(env, "PanelDragBarTemplate", "Button", nil, window)
    bar:SetDragSuspended(true)
    drag(bar, "OnDragStart")
    drag(bar, "OnDragStop")
    T.eq(moves(window), "0 0")
    for i, off in ipairs({ false, "nothing" }) do
      bar:SetDragSuspended(true)
      if off == false then bar:SetDragSuspended(false) else bar:SetDragSuspended() end
      drag(bar, "OnDragStart")
      T.eq(moves(window), i .. " 0")
    end
  end)
end)

T.describe("The window templates", function()
  T.it("PortraitFrameTemplate: a title, a 62 px portrait and the parts at Blizzard's levels", function()
    local env = client()
    local f = make(env, "PortraitFrameTemplate", nil, "AaqTestWindow")
    f:SetTitle("Codex")
    f:SetPortraitToAsset(133888)
    T.eq(f.TitleContainer.TitleText:GetText(), "Codex")
    T.eq(f:GetTitleText(), env.AaqTestWindowTitleText)
    T.eq(f:GetPortrait():GetTexture(), 133888)
    T.eq(f:GetPortrait(), env.AaqTestWindowPortrait)
    T.eq(f:GetPortrait():GetWidth(), 62)
    T.eq(f:GetPortrait():GetHeight(), 62)
    T.eq(f.Bg, env.AaqTestWindowBg)
    T.eq(f:GetWidth(), 338)
    T.eq(f:GetHeight(), 424)
    local levels = { PortraitContainer = 400, NineSlice = 500, TitleContainer = 510, CloseButton = 510 }
    for key, level in pairs(levels) do T.eq(f[key]:GetFrameLevel(), level, key) end
    T.deepEq(f.TitleContainer.__points, { { "TOPLEFT", 58, -1 }, { "TOPRIGHT", -24, -1 } }, "clear of the portrait")
    T.eq(f.TitleContainer:GetHeight(), 20, "the band a drag bar covers")
  end)

  -- ui-style.md Rule 1: HideUIPanel refuses addon code in combat, so a window that keeps this script must be caught.
  T.it("PortraitFrameTemplate's close button calls HideUIPanel, unless the window's own callback says no", function()
    local env, ctl = client()
    local f = make(env, "PortraitFrameTemplate", nil, "AaqTestWindow")
    local close, hides = f.CloseButton, {}
    ctl.api("HideUIPanel", function(frame) hides[#hides + 1] = frame or "nothing" end)
    T.eq(env.AaqTestWindowCloseButton, close)
    T.eq(close:GetWidth(), 28, "Forever's own size")
    T.eq(close:GetHeight(), 28)
    T.deepEq(close.__points, { { "TOPRIGHT", 0, 3 } }, "and place")
    close:GetScript("OnClick")(close, "LeftButton", false)
    T.eq(#hides, 1)
    T.eq(hides[1], f)
    f.onCloseCallback = function(button) return button ~= close end
    close:GetScript("OnClick")(close, "LeftButton", false)
    T.eq(#hides, 1)
    local other = env.CreateFrame("Frame")
    close:SetParent(other)
    close:GetScript("OnClick")(close, "LeftButton", false)
    T.eq(hides[2], other, "the frame it is on by then")
    close:SetParent(nil)
    close:GetScript("OnClick")(close, "LeftButton", false)
    T.eq(#hides, 2)
  end)

  T.it("DefaultPanelFlatTemplate: a title and a flat background, without a portrait or a close button", function()
    local env = client()
    local f = make(env, "DefaultPanelFlatTemplate", nil, "AaqTestPanel")
    f:SetTitle("This trip")
    T.eq(env.AaqTestPanelTitleText:GetText(), "This trip")
    T.eq(f.Bg, env.AaqTestPanelBg)
    T.eq(f.Bg:GetFrameLevel(), 0)
    T.eq(f.NineSlice:GetFrameLevel(), 500)
    T.eq(f.TitleContainer:GetFrameLevel(), 510)
    T.deepEq(f.TitleContainer.__points, { { "TOPLEFT", 30, -1 }, { "TOPRIGHT", -24, -1 } })
    T.eq(f.TitleContainer:GetHeight(), 20)
    T.eq(f:GetWidth(), 338)
  end)

  T.it("UIPanelCloseButtonNoScripts: a 24 px button at level 510 that does nothing by itself", function()
    local env = client()
    local close = make(env, "UIPanelCloseButtonNoScripts", "Button")
    T.eq(close:GetFrameLevel(), 510)
    T.eq(close:GetWidth(), 24)
    T.eq(close:GetHeight(), 24)
    T.eq(close:GetScript("OnClick"), nil)
  end)

  T.it("CollectionsBackgroundTemplate comes with its own two anchors, at its parent's level", function()
    local env = client()
    local window = env.CreateFrame("Frame")
    local page = make(env, "CollectionsBackgroundTemplate", nil, nil, window)
    T.deepEq(page.__points, { { "TOPLEFT", 4, -60 }, { "BOTTOMRIGHT", -6, 5 } })
    T.eq(page:GetFrameLevel(), window:GetFrameLevel())
  end)
end)

T.describe("MaximizeMinimizeButtonFrameTemplate", function()
  local function click(button) button:GetScript("OnClick")(button, "LeftButton", false) end

  T.it("shows one button at a time and calls the window's callbacks", function()
    local env = client()
    local f = make(env, "MaximizeMinimizeButtonFrameTemplate")
    local calls = {}
    f:SetOnMaximizedCallback(function(self) calls[#calls + 1] = self == f and "max" end)
    f:SetOnMinimizedCallback(function(self) calls[#calls + 1] = self == f and "min" end)
    T.eq(f:GetFrameLevel(), 510)
    T.eq(f:GetWidth(), 28, "Forever's own size")
    T.eq(f:GetHeight(), 28)
    T.eq(f.MinimizeButton:IsShown(), true)
    T.eq(f.MaximizeButton:IsShown(), false)
    T.falsy(f:IsMinimized())
    click(f.MinimizeButton)
    T.eq(f:IsMinimized(), true)
    T.eq(f.MinimizeButton:IsShown(), false)
    T.eq(f.MaximizeButton:IsShown(), true)
    click(f.MaximizeButton)
    T.eq(f:IsMinimized(), false)
    T.eq(f.MinimizeButton:IsShown(), true)
    T.eq(f.MaximizeButton:IsShown(), false)
    T.deepEq(calls, { "min", "max" })
    f:Minimize(true, true)
    T.eq(f:IsMinimized(), true)
    f:Maximize(true, true)
    T.eq(#calls, 2, "skipCallback")
  end)

  -- SharedUIPanelTemplates.lua:741-749: the maximize button changes first, both ways.
  T.it("changes the two buttons in the client's order", function()
    local f = make(client(), "MaximizeMinimizeButtonFrameTemplate")
    local order = {}
    for key, name in pairs({ MaximizeButton = "max", MinimizeButton = "min" }) do
      f[key]:SetScript("OnShow", function() order[#order + 1] = name .. " shown" end)
      f[key]:SetScript("OnHide", function() order[#order + 1] = name .. " hidden" end)
    end
    f:Minimize()
    f:Maximize()
    T.deepEq(order, { "max shown", "min hidden", "max hidden", "min shown" })
  end)

  -- SharedUIPanelTemplates.xml:1070-1095: PlaySound stands in both OnClick scripts, with nothing to mute it.
  T.it("plays 856 on either button whatever the addon's sound setting, until a window replaces the scripts", function()
    local env, ctl = client()
    local f = make(env, "MaximizeMinimizeButtonFrameTemplate")
    click(f.MinimizeButton)
    T.deepEq(ctl.sounds, { 856 })
    click(f.MaximizeButton)
    T.deepEq(ctl.sounds, { 856, 856 })
    f:Minimize()
    f:Maximize()
    T.eq(#ctl.sounds, 2, "the methods themselves are silent")
    f.MinimizeButton:SetScript("OnClick", function() f:Minimize() end)
    click(f.MinimizeButton)
    T.eq(#ctl.sounds, 2)
    local other = make(env, "MaximizeMinimizeButtonFrameTemplate")
    f.MaximizeButton:SetParent(other)
    other:Minimize()
    click(f.MaximizeButton)
    T.eq(other:IsMinimized(), false, "a button works on the frame it is on")
    T.eq(f:IsMinimized(), true)
  end)
end)

T.describe("The stars and the shine", function()
  T.it("TalentFrameStarGridTemplate:SetStars shows filled stars, then outlines, and uses them again", function()
    local env = client()
    local grid = make(env, "TalentFrameStarGridTemplate")
    local function stars()
      local shown = {}
      for star in grid.starPool:EnumerateActive() do
        T.eq(star:GetWidth(), 20)
        T.eq(star:GetHeight(), 18)
        shown[star.layoutIndex] = lastCall(star, "SetAtlas")[2]:gsub("auctionhouse%-icon%-favorite", "star")
        T.eq(lastCall(star, "SetAtlas")[3], false, "at 20x18, not at the atlas's size")
      end
      return table.concat(shown, " ")
    end
    grid:SetStars(2, 3)
    T.eq(stars(), "star star star-off")
    local first = {}
    for star in grid.starPool:EnumerateActive() do first[star] = true end
    grid:SetStars(0, 1)
    T.eq(stars(), "star-off")
    local hiddenStars = 0
    for star in pairs(first) do if not star:IsShown() then hiddenStars = hiddenStars + 1 end end
    T.eq(hiddenStars, 2, "the third is used again")
    grid:SetStars(3, 3)
    T.eq(stars(), "star star star")
  end)

  -- Blizzard's own GridLayoutUtil.lua, run on three 20x18 stars, gives these offsets: (0, 0) (22, 0) (44, 0) with the
  -- template's stride of 1, and (0, 0) (0, -18) (0, -36) with a stride of 3, because the grid is not isHorizontal.
  T.it("puts the stars in a row as it comes, and in a column when its stride is 3", function()
    local env = client()
    local grid = make(env, "TalentFrameStarGridTemplate")
    local function places()
      local at = {}
      for star in grid.starPool:EnumerateActive() do
        local p = star.__points[#star.__points]
        T.eq(#star.__points, 1)
        T.eq(p[1], "TOPLEFT")
        T.eq(p[2], grid)
        T.eq(p[3], "TOPLEFT")
        at[star.layoutIndex] = p[4] .. "," .. p[5]
      end
      return table.concat(at, " ")
    end
    local function size() return grid:GetWidth() .. "x" .. grid:GetHeight() end
    T.eq(size(), "1x1", "before any star")
    grid:SetStars(1, 3)
    T.eq(places(), "0,0 22,0 44,0")
    T.eq(size(), "64x18")
    local gone = {}
    for star in grid.starPool:EnumerateActive() do gone[star] = true end
    grid:SetStars(0, 0)
    T.eq(size(), "1x1", "without a star")
    for star in pairs(gone) do T.eq(#star.__points, 0, "a star put away has no place") end
    grid.stride = 3
    grid:SetStars(1, 3)
    T.eq(places(), "0,0 0,-18 0,-36")
    T.eq(size(), "20x54")
    grid.isHorizontal = true
    grid:SetStars(1, 3)
    T.eq(places(), "0,0 22,0 44,0")
  end)

  T.it("a hidden star grid places its stars when it is shown, each at one point", function()
    local env = client()
    local grid = make(env, "TalentFrameStarGridTemplate")
    grid:Hide()
    grid:SetStars(1, 3)
    T.eq(grid:GetWidth(), 1, "not laid out yet")
    grid:Show()
    T.eq(grid:GetWidth(), 64)
    grid:Layout()
    for star in grid.starPool:EnumerateActive() do T.eq(#star.__points, 1) end
  end)

  T.it("a layout key that the stub does not lay out by is refused when it lays out", function()
    for _, key in ipairs(words([[childYPadding layoutFramesGoingRight layoutFramesGoingUp paddingToLast skipLayoutOnShow
      fixedWidth fixedHeight minimumWidth maximumWidth minimumHeight maximumHeight widthPadding heightPadding]])) do
      local grid = make(client(), "TalentFrameStarGridTemplate")
      grid[key] = 4
      T.raises(function() grid:SetStars(1, 3) end, "does not lay a star grid out by " .. key)
    end
  end)

  T.it("its pool hands out a new star hidden, and says that it is new", function()
    local grid = make(client(), "TalentFrameStarGridTemplate")
    local star, isNew = grid.starPool:Acquire()
    T.eq(star:IsShown(), false)
    T.eq(isNew, true)
    grid.starPool:ReleaseAll()
    local again, stillNew = grid.starPool:Acquire()
    T.eq(again, star)
    T.eq(stillNew, false)
    local each = grid.starPool:EnumerateActive()
    T.eq(each(), star, "it needs nothing to begin with")
    T.eq(each(nil, star), nil)
    grid.starPool:ReleaseAll()
    T.eq(each(), nil, "an iteration kept from before finds no star that was put away")
    for _, name in ipairs(words("Acquire ReleaseAll EnumerateActive")) do
      T.raises(function() grid.starPool[name]() end, "does not model " .. name .. " without its owner of the star pool")
    end
    for _, name in ipairs(words("Release GetNumActive IsActive")) do
      T.raises(function() return grid.starPool[name] end, "does not model " .. name .. " of the star pool")
    end
  end)

  -- The client leaves a hidden star out of the row, and divides by the stride.
  T.it("a hidden star and a stride that is no whole number from 1 are refused when it lays out", function()
    local grid = make(client(), "TalentFrameStarGridTemplate")
    for _, stride in ipairs({ 0, 1.5 }) do
      grid.stride = stride
      T.raises(function() grid:SetStars(1, 3) end, "does not lay a star grid out by a stride of " .. stride)
    end
    grid.stride = 1
    grid:SetStars(1, 3)
    for star in grid.starPool:EnumerateActive() do if star.layoutIndex == 2 then star:Hide() end end
    T.raises(function() grid:Layout() end, "does not lay a star grid out by a hidden star")
  end)

  -- Blizzard_SharedTalentFrameTemplates.lua:281-284: only a new star is given its size, so a window's own size would stay.
  T.it("a star of another size than Blizzard's is refused when it lays out", function()
    for _, method in ipairs({ "SetWidth", "SetHeight" }) do
      local grid = make(client(), "TalentFrameStarGridTemplate")
      grid:SetStars(1, 1)
      for star in grid.starPool:EnumerateActive() do star[method](star, 30) end
      T.raises(function() grid:SetStars(1, 1) end, "does not lay a star grid out by a star of another size")
    end
  end)

  T.it("AnimatedShineTemplate: four sparks that show from Start to Stop", function()
    local env = client()
    local shine = make(env, "AnimatedShineTemplate")
    local function shown()
      local n = 0
      for i = 1, 4 do if shine["Shine" .. i]:IsShown() then n = n + 1 end end
      return n
    end
    T.eq(shine:GetWidth(), 37)
    T.eq(shine:GetHeight(), 37)
    T.eq(shown(), 0)
    shine:Start()
    T.eq(shown(), 4)
    T.eq(lastCall(shine.Shine1, "SetVertexColor"), nil, "its own colour")
    shine:Start(1, 0.5, 0)
    for i = 1, 4 do T.deepEq(lastCall(shine["Shine" .. i], "SetVertexColor"), { "SetVertexColor", 1, 0.5, 0 }) end
    shine:Stop()
    T.eq(shown(), 0)
  end)
end)

T.describe("UIPanelButtonTemplate", function()
  local function tooltip(env) return make(env, "GameTooltipTemplate", "GameTooltip", "GameTooltip") end

  T.it("has the client's size, and its Text says what the button says", function()
    local env = client()
    local button = make(env, "UIPanelButtonTemplate", "Button", "AaqTestButton")
    T.eq(button:GetWidth(), 40)
    T.eq(button:GetHeight(), 22)
    T.eq(button:GetText(), "")
    button:SetText("Feed all")
    T.eq(button.Text:GetText(), "Feed all")
    T.eq(env.AaqTestButtonText, button.Text)
    T.falsy(pcall(button.Text.GetText), "the text of nothing")
    T.falsy(pcall(button.Text.SetText, nil, "Trip"))
    button.Text:SetText("Sweep")
    T.eq(button:GetText(), "Sweep")
    button:SetText(12)
    T.eq(button:GetText(), "12")
    button:SetText()
    T.eq(button:GetText(), "")
    T.raises(function() button:SetText(false) end, "does not model a text that is no string of a button")
  end)

  T.it("says whether it is enabled, and a click on it runs OnClick only then", function()
    local button = make(client(), "UIPanelButtonTemplate", "Button")
    local clicks = {}
    button:Click() -- without a script, nothing
    button:SetScript("OnClick", function(self, mouse, down) clicks[#clicks + 1] = { self == button, mouse, down } end)
    T.eq(button:IsEnabled(), true, "at first")
    button:Click()
    button:Click("LeftButton", false)
    T.deepEq(clicks, { { true, "LeftButton", false }, { true, "LeftButton", false } })
    T.raises(function() button:Click("RightButton") end, "does not model such a click of a button")
    T.raises(function() button:Click("LeftButton", true) end, "does not model such a click of a button")
    for _, off in ipairs({ function() button:Disable() end, function() button:SetEnabled(false) end,
      function() button:SetEnabled(nil) end, function() button:SetDisabledState(true) end }) do
      off()
      T.eq(button:IsEnabled(), false)
      button:Click()
      T.eq(#clicks, 2)
      button:Enable()
      T.eq(button:IsEnabled(), true)
    end
    button:Disable()
    button:SetEnabled(true)
    T.eq(button:IsEnabled(), true)
    T.deepEq(lastCall(button, "SetEnabled"), { "SetEnabled", true }, "recorded, as on any button")
    T.deepEq(lastCall(button, "Disable"), { "Disable" })
    T.deepEq(lastCall(button, "Enable"), { "Enable" })
    button:Disable()
    button.__calls = {}
    button:Click()
    button:Click("LeftButton", false)
    T.deepEq(button.__calls, { { "Click" }, { "Click", "LeftButton", false } }, "one that did nothing too")
  end)

  T.it("shows its tooltipText on hover, and hides the tooltip on leave", function()
    local env = client()
    local button = make(env, "UIPanelButtonTemplate", "Button")
    button:GetScript("OnLeave")(button) -- no tooltip was made yet, and none is needed
    local tip = tooltip(env)
    button:GetScript("OnEnter")(button)
    T.eq(tip:IsShown(), false, "nothing to say")
    button.tooltipText = "Feeds every hungry fish"
    button:GetScript("OnEnter")(button)
    T.eq(tip:IsShown(), true)
    T.deepEq(lastCall(tip, "GameTooltip_SetTitle"), { "GameTooltip_SetTitle", "Feeds every hungry fish" })
    T.eq(lastCall(tip, "SetOwner")[2], button)
    T.eq(lastCall(tip, "SetOwner")[3], "ANCHOR_RIGHT")
    button:GetScript("OnLeave")(button)
    T.eq(tip:IsShown(), false)
    button.tooltipAnchor = "ANCHOR_TOP"
    button:GetScript("OnEnter")(button)
    T.eq(lastCall(tip, "SetOwner")[3], "ANCHOR_TOP")
    tip:Hide()
    button.tooltipDisabled = true
    button:GetScript("OnEnter")(button)
    T.eq(tip:IsShown(), false)
  end)

  T.it("gives the reason it is disabled, and only while it is", function()
    local env = client()
    local tip = tooltip(env)
    local button = make(env, "UIPanelButtonTemplate", "Button")
    button:SetMotionScriptsWhileDisabled(true)
    local function hover()
      tip:Hide()
      button:GetScript("OnEnter")(button)
      return tip:IsShown()
    end
    button:SetDisabledTooltip("Not enough Glimmer", "ANCHOR_TOP")
    T.eq(hover(), false, "enabled at first")
    button:Disable()
    T.eq(hover(), true)
    local title = lastCall(tip, "GameTooltip_SetTitle")
    T.eq(title[2], "Not enough Glimmer")
    T.deepEq({ title[3]:GetRGB() }, { 1, 32 / 255, 32 / 255 }, "in RED_FONT_COLOR, #FF2020")
    T.eq(title[4], true, "wrapped")
    T.eq(lastCall(tip, "SetOwner")[2], button)
    T.eq(lastCall(tip, "SetOwner")[3], "ANCHOR_TOP")
    button:Enable()
    T.eq(hover(), false)
    button:SetDisabledState(false, "Not enough Glimmer")
    T.eq(hover(), false)
    button:SetDisabledState(true, "The tank is full")
    T.eq(hover(), true)
    T.eq(lastCall(tip, "GameTooltip_SetTitle")[2], "The tank is full")
    button:SetDisabledState(true)
    T.eq(hover(), false, "disabled, without a reason")
  end)

  -- UI.xsd:935: motionScriptsWhileDisabled is false by default, and Blizzard sets it where a disabled button has a tooltip.
  T.it("raises when a test hovers over it disabled, unless its motion scripts run while it is", function()
    local env = client()
    tooltip(env)
    local button = make(env, "UIPanelButtonTemplate", "Button")
    button:SetDisabledState(true, "Not enough Glimmer")
    local function hover() button:GetScript("OnEnter")(button) end
    T.raises(hover, "no OnEnter on a disabled button before SetMotionScriptsWhileDisabled%(true%)")
    button:SetMotionScriptsWhileDisabled(true)
    T.deepEq(lastCall(button, "SetMotionScriptsWhileDisabled"), { "SetMotionScriptsWhileDisabled", true })
    hover()
    button:SetMotionScriptsWhileDisabled(false)
    T.raises(hover, "no OnEnter on a disabled button")
    button:Enable()
    local kept, hovers = button:GetScript("OnEnter"), 0
    button:SetScript("OnEnter", function() hovers = hovers + 1 end)
    hover()
    button:Disable()
    T.raises(hover, "no OnEnter on a disabled button")
    T.eq(hovers, 1, "a window's own script does not run either")
    T.raises(function() kept(button) end, "no OnEnter on a disabled button")
    T.raises(function() button:GetScript("OnLeave") end, "no OnLeave on a disabled button")
    T.eq(button:GetScript("OnUpdate"), nil)
    button:SetMotionScriptsWhileDisabled(true)
    hover()
    T.eq(hovers, 2)
    T.raises(function() button:GetScript("OnClick") end, "the client runs no OnClick on a disabled button")
    button:Enable()
    T.eq(button:GetScript("OnClick"), nil)
  end)

  T.it("says what a test must make when it hovers without a tooltip", function()
    local env = client()
    local button = make(env, "UIPanelButtonTemplate", "Button")
    button.tooltipText = "Feeds every hungry fish"
    T.raises(function() button:GetScript("OnEnter")(button) end, "no GameTooltip")
  end)
end)

T.describe("GameTooltipTemplate and Blizzard's tooltip helpers", function()
  T.it("is hidden at first, on the TOOLTIP strata, and has the widget's own methods", function()
    local tip = make(client(), "GameTooltipTemplate", "GameTooltip")
    T.eq(tip:IsShown(), false)
    T.eq(tip:GetFrameStrata(), "TOOLTIP")
    T.eq(tip:IsEventRegistered("TOOLTIP_DATA_UPDATE"), true) -- GameTooltip.lua:306-312
    tip:AddDoubleLine("Caught", "12")
    T.deepEq(tip.__calls, { { "AddDoubleLine", "Caught", "12" } })
  end)

  T.it("records every helper's line on the tooltip it is given, in order, with its arguments", function()
    local env = client()
    local tip = make(env, "GameTooltipTemplate", "GameTooltip")
    local gold = env.CreateColor(1, 0.82, 0)
    local calls = {
      { "GameTooltip_SetTitle", "Pity", gold, true },
      { "GameTooltip_AddNormalLine", "a", true, 4 },
      { "GameTooltip_AddHighlightLine", "c" },
      { "GameTooltip_AddInstructionLine", "d" },
      { "GameTooltip_AddErrorLine", "e" },
      { "GameTooltip_AddDisabledLine", "f" },
      { "GameTooltip_AddColoredLine", "g", gold },
      { "GameTooltip_ShowProgressBar", 0, 40, 12, "12 / 40" },
    }
    for _, call in ipairs(calls) do env[call[1]](tip, unpack(call, 2)) end
    T.deepEq(tip.__calls, calls)
  end)

  -- A row of ColorManager's holds r, g and b beside its colour object, so it looks like one.
  T.it("a colour must be a colour object: a quality's row is refused, its color is not", function()
    local env = client()
    local tip = make(env, "GameTooltipTemplate", "GameTooltip")
    local row = env.ColorManager.GetColorDataForItemQuality(4)
    env.GameTooltip_SetTitle(tip, "Finn", row.color)
    env.GameTooltip_AddColoredLine(tip, "Epic", row.color)
    local bad = {
      function() env.GameTooltip_SetTitle(tip, "Finn", row) end,
      function() env.GameTooltip_AddColoredLine(tip, "Epic", row) end,
      function() env.GameTooltip_AddColoredLine(tip, "Epic") end,
    }
    for i, call in ipairs(bad) do T.falsy(pcall(call), "call " .. i) end
    T.eq(#tip.__calls, 2, "nothing was recorded")
  end)

  T.it("a line must have a text, and a progress bar three numbers", function()
    local env = client()
    local tip = make(env, "GameTooltipTemplate", "GameTooltip")
    T.raises(function() env.GameTooltip_SetTitle(tip) end, "a line without a text of GameTooltip_SetTitle")
    T.raises(function() env.GameTooltip_AddNormalLine(tip, false) end, "a line without a text of GameTooltip_AddNormalLine")
    env.GameTooltip_AddNormalLine(tip, 12)
    for i = 1, 3 do
      local args = { 0, 40, 12 }
      args[i] = "12 / 40"
      T.raises(function() env.GameTooltip_ShowProgressBar(tip, unpack(args)) end, "a value that is no number")
    end
    T.deepEq(tip.__calls, { { "GameTooltip_AddNormalLine", 12 } })
  end)

  T.it("a frame that is no tooltip is refused, as the client's helpers do", function()
    local env = client()
    local plain = env.CreateFrame("Frame")
    T.raises(function() env.GameTooltip_SetTitle(plain, "Codex") end, "is not a method")
    T.raises(function() env.GameTooltip_ShowProgressBar(plain, 0, 1, 0, "") end, "is not a method")
  end)

  -- tests/test_watch.lua makes its own, and UI/TankWindow.lua looks for one: a default here would change what they see.
  T.it("makes no GameTooltip of its own, and has no helper that R1 does not use", function()
    local env = client()
    for _, name in ipairs(words([[GameTooltip GameTooltip_AddBodyLine GameTooltip_AddLineWithInputIcon
      GameTooltip_AddColoredDoubleLine GameTooltip_ShowSimpleTooltip GameTooltip_ShowDisabledTooltip
      GameTooltip_ShowStatusBar]])) do T.eq(env[name], nil, name) end
  end)
end)

T.describe("Colours", function()
  T.it("CreateColor's objects answer their channels", function()
    local colour = client().CreateColor(1, 0.5, 0)
    T.deepEq({ colour:GetRGB() }, { 1, 0.5, 0 })
    T.deepEq({ colour:GetRGBA() }, { 1, 0.5, 0, 1 })
    T.deepEq({ client().CreateColor(1, 0.5, 0, 0.25):GetRGBA() }, { 1, 0.5, 0, 0.25 })
    T.eq(colour:GenerateHexColorMarkup(), "|cffff8000")
    T.eq(colour:WrapTextInColorCode("Rare"), "|cffff8000Rare|r")
  end)

  -- The colours: docs/research/wow-progression-systems.md:10. Their order: Enum.ItemQuality, Poor 0 to WoW Token 8.
  T.it("ColorManager gives r, g, b, the colour object and its markup for the client's nine qualities, and nothing else", function()
    local env = client()
    local get = env.ColorManager.GetColorDataForItemQuality
    local hex = { [0] = "9d9d9d", "ffffff", "1eff00", "0070dd", "a335ee", "ff8000", "e6cc80", "00ccff", "00ccff" }
    for quality = 0, 8 do
      local data = get(quality)
      T.eq(("%02x%02x%02x"):format(data.r * 255 + 0.5, data.g * 255 + 0.5, data.b * 255 + 0.5), hex[quality])
      T.eq(data.hex, "|cff" .. hex[quality])
      T.deepEq({ data.color:GetRGB() }, { data.r, data.g, data.b })
      T.deepEq({ data.color:GetRGBA() }, { data.r, data.g, data.b, 1 })
    end
    T.eq(get(9), nil)
    T.eq(get(-1), nil)
    T.eq(get(nil), nil)
  end)
end)

T.describe("Blizzard's interaction windows", function()
  T.it("exist, hidden, and a test can show them", function()
    local env = client()
    for _, name in ipairs({ "QuestFrame", "GossipFrame", "MerchantFrame", "MailFrame", "BankFrame", "TradeFrame" }) do
      local frame = env[name]
      T.eq(frame:GetName(), name)
      T.eq(frame:IsShown(), false, name)
      T.eq(frame:GetParent(), env.UIParent)
      frame:Show()
      T.eq(frame:IsVisible(), true)
      env.UIParent:Hide()
      T.eq(frame:IsVisible(), false)
      env.UIParent:Show()
    end
  end)
end)

T.describe("The stub client's popups", function()
  -- R1's two popups (windows:card): the release has a text and two buttons, the rename an edit box besides, as Blizzard's
  -- own RENAME_PET (UI/Blizzard_StaticPopup_Game/Mainline/GameDialogDefs.lua:1057-1099).
  local function define(env, log, extra)
    local info = { text = "Release %s?", button1 = "Release", button2 = "Cancel", timeout = 0, hideOnEscape = true,
      OnAccept = function(dialog, data) log[#log + 1] = { "accept", data, dialog:GetEditBoxText() } end,
      OnCancel = function(_, data, reason) log[#log + 1] = { "cancel", data, reason } end }
    for key, v in pairs(extra or {}) do info[key] = v end
    env.StaticPopupDialogs.AAQ_TEST = info
    return info
  end

  T.it("show the text and the buttons of the definition; accept runs with the data and closes", function()
    local env, ctl = client()
    local log = {}
    define(env, log)
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
    local dialog = env.StaticPopup_Show("AAQ_TEST", "Bubbles", nil, 17)
    T.eq(env.StaticPopup_IsAnyDialogShown(), true)
    T.eq(dialog, env.StaticPopup1)
    T.eq(dialog:IsShown(), true)
    T.eq(dialog.data, 17)
    T.eq(dialog:GetTextFontString(), dialog.Text)
    T.eq(dialog:GetTextFontString():GetText(), "Release Bubbles?")
    T.eq(dialog:GetButton1():GetText(), "Release")
    T.eq(dialog:GetButton2():GetText(), "Cancel")
    T.eq(dialog:GetEditBox():IsShown(), false)
    T.eq(ctl.popup(1), dialog)
    T.deepEq(log, { { "accept", 17, "" } })
    T.eq(dialog:IsShown(), false)
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
  end)

  T.it("cancel runs with the data and the reason, and closes", function()
    local env, ctl = client()
    local log = {}
    define(env, log)
    env.StaticPopup_Show("AAQ_TEST", "Bubbles", nil, 17)
    ctl.popup(2)
    T.deepEq(log, { { "cancel", 17, "clicked" } })
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
  end)

  T.it("a button without a handler only closes, and one without a text is not shown", function()
    local env, ctl = client()
    env.StaticPopupDialogs.AAQ_BARE = { text = "%s and %s", button1 = "OK" }
    for _, handler in ipairs({ "OnAccept", "OnCancel" }) do
      env.StaticPopupDialogs.AAQ_BARE.button2 = handler == "OnCancel" and "No"
      local dialog = env.StaticPopup_Show("AAQ_BARE", "Finn", "Bubbles")
      T.eq(dialog.Text:GetText(), "Finn and Bubbles")
      T.eq(dialog:GetButton2():IsShown(), handler == "OnCancel")
      ctl.popup(handler == "OnCancel" and 2 or 1)
      T.eq(env.StaticPopup_IsAnyDialogShown(), false)
    end
  end)

  T.it("one with an edit box returns the text typed into it, and starts empty the next time", function()
    local env, ctl = client()
    local log, typed = {}, {}
    define(env, log, { text = "Name", hasEditBox = 1, maxLetters = 24,
      EditBoxOnTextChanged = function(box, data) typed[#typed + 1] = { box:GetText(), data } end })
    local dialog = env.StaticPopup_Show("AAQ_TEST", nil, nil, 17)
    local box = dialog:GetEditBox()
    T.eq(box:IsShown(), true)
    T.eq(box:GetParent(), dialog)
    T.eq(box:GetText(), "")
    T.deepEq(lastCall(box, "SetMaxLetters"), { "SetMaxLetters", 24 })
    ctl.popup(1, "Bubbles")
    T.deepEq(typed, { { "Bubbles", 17 } })
    T.deepEq(log, { { "accept", 17, "Bubbles" } })
    env.StaticPopup_Show("AAQ_TEST", nil, nil, 18)
    T.eq(box:GetText(), "")
    ctl.popup(1)
    T.deepEq(log[2], { "accept", 18, "" })
  end)

  T.it("its edit box takes the calls of a rename, and gives a handler the dialog and its data", function()
    local env, ctl = client()
    local log = {}
    define(env, log, { hasEditBox = 1, OnShow = function(dialog)
      local box = dialog:GetEditBox()
      box:SetMaxBytes(25)
      box:SetText("Finn")
      box:HighlightText()
      box:SetFocus()
      box:ClearFocus()
    end })
    local dialog = env.StaticPopup_Show("AAQ_TEST", "x", nil, 17)
    T.deepEq(dialog.EditBox.__calls, { { "SetMaxBytes", 25 }, { "HighlightText" }, { "SetFocus" }, { "ClearFocus" } })
    ctl.popup(1)
    T.deepEq(log, { { "accept", 17, "Finn" } })
  end)

  T.it("Enter and Escape in the edit box run the definition's own handlers, and nothing without them", function()
    local env = client()
    local log = {}
    define(env, log, { hasEditBox = 1 })
    local box = env.StaticPopup_Show("AAQ_TEST", "x", nil, 17):GetEditBox()
    local function press(key) box:GetScript(key)(box) end
    press("OnEnterPressed")
    press("OnEscapePressed")
    T.eq(#log, 0)
    T.eq(env.StaticPopup_IsAnyDialogShown(), true)
    local info = env.StaticPopupDialogs.AAQ_TEST
    -- Blizzard's own way to accept on Enter (UI/Blizzard_StaticPopup_Game/GameDialogDefs.lua:3125-3140).
    info.EditBoxOnEnterPressed = function(b, data)
      T.eq(data, 17)
      if b:GetParent():GetButton1():IsEnabled() then env.StaticPopup_OnClick(b:GetParent(), 1) end
    end
    info.EditBoxOnEscapePressed = env.StaticPopup_StandardEditBoxOnEscapePressed
    press("OnEscapePressed")
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
    T.eq(#log, 0, "it hides the popup and cancels nothing")
    env.StaticPopup_Show("AAQ_TEST", "x", nil, 17)
    box:SetText("Bubbles")
    press("OnEnterPressed")
    T.deepEq(log, { { "accept", 17, "Bubbles" } })
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
    env.StaticPopup_OnClick(env.StaticPopup1, 1)
    T.eq(#log, 1, "a popup that is not shown is not answered")
  end)

  T.it("a handler that returns true keeps the popup open", function()
    local env, ctl = client()
    local keep = true
    define(env, {}, { OnAccept = function() return keep end, OnCancel = function() return keep end })
    env.StaticPopup_Show("AAQ_TEST", "x")
    ctl.popup(1)
    T.eq(env.StaticPopup_IsAnyDialogShown(), true)
    ctl.popup(2)
    T.eq(env.StaticPopup_IsAnyDialogShown(), true)
    keep = nil
    ctl.popup(1)
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
  end)

  T.it("a handler may close its popup and open another, as RENAME_PET does", function()
    local env, ctl = client()
    local log = {}
    env.StaticPopupDialogs.AAQ_SECOND = { text = "Call it %s?", button1 = "Yes",
      OnAccept = function(_, data) log[#log + 1] = data end }
    define(env, log, { hasEditBox = 1, OnAccept = function(dialog)
      local name = dialog:GetEditBox():GetText()
      dialog:Hide()
      env.StaticPopup_Show("AAQ_SECOND", name, nil, name)
    end })
    env.StaticPopup_Show("AAQ_TEST", "x")
    ctl.popup(1, "Bubbles")
    T.eq(env.StaticPopup1.which, "AAQ_SECOND", "the same frame, used again and still open")
    T.eq(env.StaticPopup1:GetTextFontString():GetText(), "Call it Bubbles?")
    ctl.popup(1)
    T.deepEq(log, { "Bubbles" })
  end)

  T.it("OnShow and OnHide run once each, and Blizzard's own 850 and 851 play whatever our mute says", function()
    local env, ctl = client()
    local log = {}
    define(env, {}, { hasEditBox = 1,
      OnShow = function(dialog, data)
        log[#log + 1] = { "show", data, #ctl.sounds }
        dialog:GetEditBox():SetText("Bubbles")
      end,
      OnHide = function(dialog, data) log[#log + 1] = { "hide", data, #ctl.sounds, dialog:GetEditBoxText() } end })
    env.StaticPopup_Show("AAQ_TEST", "x", nil, 17)
    T.deepEq(ctl.sounds, { 850 })
    env.StaticPopup_Hide("AAQ_OTHER")
    env.StaticPopup_Hide("AAQ_TEST", 18)
    T.eq(env.StaticPopup_IsAnyDialogShown(), true, "another popup, and another fish's")
    env.StaticPopup_Hide("AAQ_TEST", 17)
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
    T.deepEq(log, { { "show", 17, 0 }, { "hide", 17, 1, "Bubbles" } }, "each before the sound")
    T.deepEq(ctl.sounds, { 850, 851 })
    env.StaticPopup_Show("AAQ_TEST", "x", nil, 18)
    env.StaticPopup_Hide("AAQ_TEST")
    T.eq(env.StaticPopup_IsAnyDialogShown(), false, "without data, whoever's it is")
  end)

  T.it("the same popup shown again cancels the first; another opens beside it", function()
    local env = client()
    local log = {}
    define(env, log)
    local first = env.StaticPopup_Show("AAQ_TEST", "a", nil, 1)
    T.eq(env.StaticPopup_Show("AAQ_TEST", "b", nil, 2), first)
    T.deepEq(log, { { "cancel", 1, "override" } })
    T.eq(first.data, 2)
    env.StaticPopupDialogs.AAQ_TEST.OnCancel = function(dialog) log[#log + 1] = dialog:IsShown() end
    env.StaticPopup_Show("AAQ_TEST", "b", nil, 2)
    T.eq(table.remove(log), false, "it was hidden before it was cancelled")
    T.eq(first.Text:GetText(), "Release b?")
    env.StaticPopupDialogs.AAQ_SECOND = { text = "c", button1 = "OK" }
    local second = env.StaticPopup_Show("AAQ_SECOND")
    T.eq(second, env.StaticPopup2)
    T.eq(first:IsShown(), true)
    second:GetButton1():Click()
    T.eq(second:IsShown(), false)
    T.eq(env.StaticPopup_IsAnyDialogShown(), true)
    env.StaticPopup_Show("AAQ_SECOND")
    env.StaticPopup_Hide("AAQ_TEST")
    T.eq(second:IsShown(), true, "each is closed by its own name")
  end)

  -- StaticPopup.lua:293-307: the client looks up whom to cancel after it hid the dialog.
  T.it("shown again, it cancels whichever popup its frame holds once it was hidden", function()
    local env = client()
    local log = {}
    local function cancels(name) return function(_, data, reason) log[#log + 1] = { name, data, reason } end end
    env.StaticPopupDialogs.AAQ_SECOND = { text = "Second", button1 = "OK", OnCancel = cancels("second") }
    define(env, {}, { OnCancel = cancels("first"), OnHide = function()
      env.StaticPopupDialogs.AAQ_TEST.OnHide = nil
      env.StaticPopup_Show("AAQ_SECOND", nil, nil, 42)
    end })
    env.StaticPopup_Show("AAQ_TEST", "x", nil, 1)
    env.StaticPopup_Show("AAQ_TEST", "x", nil, 2)
    T.deepEq(log, { { "second", 42, "override" } })
    T.eq(env.StaticPopup1.which, "AAQ_TEST")
  end)

  -- GameDialog.lua:319-343 sets the text of the buttons it shows, and enables those alone.
  T.it("a button that a popup does not show stays as the popup before left it", function()
    local env = client()
    define(env, {})
    local dialog = env.StaticPopup_Show("AAQ_TEST", "x")
    dialog:GetButton2():Disable()
    dialog:Hide()
    env.StaticPopupDialogs.AAQ_BARE = { text = "Bare", button1 = "OK" }
    T.eq(env.StaticPopup_Show("AAQ_BARE"), dialog)
    T.eq(dialog:GetButton2():IsShown(), false)
    T.eq(dialog:GetButton2():IsEnabled(), false)
    T.eq(dialog:GetButton2():GetText(), "Cancel")
    local other = client()
    other.StaticPopupDialogs.AAQ_BARE = env.StaticPopupDialogs.AAQ_BARE
    local unused = other.StaticPopup_Show("AAQ_BARE"):GetButton2()
    T.eq(unused:IsEnabled(), true, "enabled from the start")
    T.eq(unused:GetText(), "", "SimpleButtonAPIDocumentation.lua:217-229")
  end)

  T.it("a popup shown from another's OnHide, in the same frame, is one popup", function()
    local env, ctl = client()
    env.StaticPopupDialogs.AAQ_SECOND = { text = "Second", button1 = "OK" }
    define(env, {}, { OnHide = function()
      T.eq(env.StaticPopup_IsAnyDialogShown(), true, "the list is cleared after OnHide")
      env.StaticPopup_Show("AAQ_SECOND")
    end })
    env.StaticPopup_Show("AAQ_TEST", "x")
    ctl.popup(1)
    T.eq(env.StaticPopup1.which, "AAQ_SECOND")
    T.eq(env.StaticPopup_IsAnyDialogShown(), true)
    ctl.popup(1)
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
  end)

  T.it("is refused, as cancelled, to a dead player unless the definition allows it, and in a cinematic", function()
    for api, allows in pairs({ UnitIsDeadOrGhost = "whileDead", InCinematic = false }) do
      local env, ctl = client()
      local log, now = {}, true
      ctl.api(api, function(unit) return now and (api == "InCinematic" or unit == "player") end)
      env.StaticPopupDialogs.AAQ_PLAIN = { text = "Plain", button1 = "OK" }
      define(env, log, { OnCancel = function(dialog, data, reason) log[#log + 1] = { tostring(dialog), data, reason } end })
      T.eq(env.StaticPopup_Show("AAQ_PLAIN"), nil, api)
      T.eq(env.StaticPopup_Show("AAQ_TEST", "x", nil, 7), nil, api)
      T.deepEq(log, { { "nil", 7 } }, "without a dialog")
      T.eq(env.StaticPopup_IsAnyDialogShown(), false)
      if allows then
        env.StaticPopupDialogs.AAQ_TEST[allows] = true
        T.truthy(env.StaticPopup_Show("AAQ_TEST", "x"), allows)
      end
      now = false
      T.truthy(env.StaticPopup_Show("AAQ_PLAIN"), api)
    end
  end)

  T.it("a disabled button cannot be pressed, and every show enables it again", function()
    local env, ctl = client()
    local log = {}
    define(env, log, { hasEditBox = 1,
      OnShow = function(dialog) dialog:GetButton1():Disable() end,
      EditBoxOnTextChanged = function(box) box:GetParent():GetButton1():SetEnabled(box:GetText() ~= "") end })
    local dialog = env.StaticPopup_Show("AAQ_TEST", "x")
    T.eq(dialog:GetButton1():IsEnabled(), false)
    T.raises(function() ctl.popup(1) end, "button 1 of AAQ_TEST is disabled")
    dialog:GetButton1():Click()
    T.eq(#log, 0)
    T.raises(function() dialog:GetButton1():GetScript("OnClick") end, "the client runs no OnClick on a disabled button")
    ctl.popup(1, "Bubbles")
    T.eq(log[1][3], "Bubbles")
    env.StaticPopupDialogs.AAQ_TEST.OnShow = nil
    dialog:GetButton1():Disable()
    env.StaticPopup_Show("AAQ_TEST", "x")
    T.eq(dialog:GetButton1():IsEnabled(), true)
  end)

  T.it("the dialog's getters answer for the dialog they are called on, and for none without one", function()
    local env = client()
    define(env, {})
    env.StaticPopupDialogs.AAQ_SECOND = { text = "Second", button1 = "OK" }
    local first, second = env.StaticPopup_Show("AAQ_TEST", "x"), env.StaticPopup_Show("AAQ_SECOND")
    for _, name in ipairs(words("GetTextFontString GetEditBox GetEditBoxText GetButton1 GetButton2")) do
      T.falsy(pcall(first[name]), name .. " without a dialog")
      T.eq(first[name](second), second[name](second), name)
    end
    T.falsy(pcall(first.GetButton, 1))
    T.eq(first.GetButton(second, 1), second:GetButton1())
  end)

  -- StaticPopup.lua:730-732: data2 is a field that an addon may set on the dialog.
  T.it("OnAccept gets three arguments, the third being dialog.data2", function()
    local env, ctl = client()
    local got
    define(env, {}, { OnAccept = function(...) got = { select("#", ...), (select(3, ...)) } end })
    env.StaticPopup_Show("AAQ_TEST", "x")
    ctl.popup(1)
    T.deepEq(got, { 3 })
    env.StaticPopup_Show("AAQ_TEST", "x").data2 = "more"
    ctl.popup(1)
    T.deepEq(got, { 3, "more" })
  end)

  T.it("a handler may read dialog.data when no data was given", function()
    local env, ctl = client()
    local seen
    define(env, {}, { OnAccept = function(dialog) seen = tostring(dialog.data) end })
    env.StaticPopup_Show("AAQ_TEST", "x")
    ctl.popup(1)
    T.eq(seen, "nil")
  end)

  T.it("ctl.popup presses nothing when typing closed the popup or put another in its place", function()
    local env, ctl = client()
    local log = {}
    env.StaticPopupDialogs.AAQ_SECOND = { text = "Second", button1 = "OK",
      OnAccept = function() log[#log + 1] = "second" end }
    define(env, log, { hasEditBox = 1, EditBoxOnTextChanged = function(box) box:GetParent():Hide() end })
    env.StaticPopup_Show("AAQ_TEST", "x")
    T.raises(function() ctl.popup(1, "Bubbles") end, "typing closed AAQ_TEST")
    for _, next in ipairs({ "AAQ_SECOND", "AAQ_TEST" }) do
      env.StaticPopupDialogs.AAQ_TEST.EditBoxOnTextChanged = function(box)
        box:GetParent():Hide()
        env.StaticPopup_Show(next, "x")
      end
      env.StaticPopup_Show("AAQ_TEST", "x")
      T.raises(function() ctl.popup(1, "Bubbles") end, "typing closed AAQ_TEST")
      env.StaticPopup1:Hide()
    end
    T.eq(#log, 0)
  end)

  T.it("ctl.popup says why it cannot press", function()
    local env, ctl = client()
    T.raises(function() ctl.popup(1) end, "no popup is on screen")
    define(env, {})
    env.StaticPopup_Show("AAQ_TEST", "x")
    T.raises(function() ctl.popup(1, "Bubbles") end, "AAQ_TEST has no edit box")
    env.StaticPopupDialogs.AAQ_SECOND = { text = "y", button1 = "OK" }
    env.StaticPopup_Show("AAQ_SECOND")
    T.raises(function() ctl.popup(1) end, "2 popups are on screen")
    env.StaticPopup_Hide("AAQ_TEST")
    T.raises(function() ctl.popup(2) end, "AAQ_SECOND shows no button 2")
  end)

  T.it("a definition may hold only what R1's two popups use, and no fifth popup opens", function()
    local env = client()
    T.raises(function() env.StaticPopup_Show("AAQ_NONE") end, "Dialog AAQ_NONE does not exist")
    for key, v in pairs({ OnButton1 = print, OnButton2 = print, button3 = "c", OnAlt = print, extraButton = "e",
      selectCallbackByIndex = true, DisplayButton1 = print, enterClicksFirstButton = true, exclusive = 1, multiple = 1,
      cancels = "AAQ_OTHER", noCancelOnReuse = true, interruptCinematic = true, sound = 5274, subText = "s",
      editBoxInstructions = "A name", editBoxWidth = 260, editBoxSecureText = true, showAlert = 1, OnUpdate = print,
      acceptDelay = 0, hasItemFrame = true, timeout = 30 }) do
      define(env, {}, { [key] = v })
      T.raises(function() env.StaticPopup_Show("AAQ_TEST", "x") end, "does not model " .. key .. " of a popup %(AAQ_TEST%)")
    end
    define(env, {}, { text = "" }) -- the client shows the first argument alone
    T.raises(function() env.StaticPopup_Show("AAQ_TEST", "x") end, "does not model an empty text of a popup")
    setmetatable(define(env, {}), { __index = { enterClicksFirstButton = true } })
    T.raises(function() env.StaticPopup_Show("AAQ_TEST", "x") end, "does not model a metatable of a popup")
    local log = {}
    define(env, log, { OnShow = function() env.StaticPopupDialogs.AAQ_TEST.selectCallbackByIndex = true end })
    local changed = env.StaticPopup_Show("AAQ_TEST", "x")
    T.raises(function() env.StaticPopup_OnClick(changed, 1) end, "does not model selectCallbackByIndex of a popup")
    T.eq(#log, 0, "refused before its handler ran")
    define(env, {})
    changed:Hide()
    define(env, {}, { button1 = false }) -- the client enables button 1 all the same (GameDialog.lua:364-377)
    T.raises(function() env.StaticPopup_Show("AAQ_TEST", "x") end, "does not model a missing button1 of a popup")
    define(env, {})
    T.raises(function() env.StaticPopup_Show("AAQ_TEST", "x", nil, nil, env.CreateFrame("Frame")) end, "insertedFrame")
    T.raises(function() env.StaticPopup_Show("AAQ_TEST", "x", nil, nil, nil, print) end, "customOnHideScript")
    T.eq(env.StaticPopup_IsAnyDialogShown(), false)
    for i = 1, 5 do env.StaticPopupDialogs["AAQ_" .. i] = { text = "t", button1 = "OK" } end
    for i = 1, 4 do env.StaticPopup_Show("AAQ_" .. i) end
    T.raises(function() env.StaticPopup_Show("AAQ_5") end, "a fifth popup")
  end)

  -- The client would close it without a click, run OnHide and play 851 (StaticPopup.lua:630-664).
  T.it("neither opens nor stays under a hidden UIParent", function()
    local env = client()
    define(env, {})
    env.UIParent:Hide()
    T.raises(function() env.StaticPopup_Show("AAQ_TEST", "x") end, "does not model a popup under a hidden UIParent")
    env.UIParent:Show()
    env.StaticPopup_Show("AAQ_TEST", "x")
    for _, method in ipairs({ "Hide", "SetShown" }) do
      T.raises(function() env.UIParent[method](env.UIParent, false) end, "does not model a popup under a hidden UIParent")
    end
    T.eq(env.UIParent:IsShown(), true)
    env.StaticPopup_Hide("AAQ_TEST")
    env.UIParent:Hide()
    T.eq(env.UIParent:IsShown(), false)
  end)

  T.it("a dialog and its parts give only what R1's two popups use", function()
    local env, ctl = client()
    define(env, {}, { hasEditBox = 1 })
    local dialog = env.StaticPopup_Show("AAQ_TEST", "x")
    local parts = {
      ["a popup"] = { dialog, "SubText ExtraButton ButtonContainer AlertIcon GetButton3 SetText GetWidth SetParent Show data2" },
      ["a popup's text"] = { dialog.Text, "SetText GetWidth SetTextColor" },
      ["a popup's edit box"] = { dialog.EditBox, "Disable IsEnabled GetNumLetters GetWidth Instructions SetScript" },
      ["a popup's button"] = { dialog:GetButton1(), "SetText GetWidth GetParent SetScript GetID" },
    }
    for what, part in pairs(parts) do
      for _, name in ipairs(words(part[2])) do
        T.raises(function() return part[1][name] end, "does not model " .. name .. " of " .. what .. "$")
      end
    end
    T.raises(function() dialog:GetButton(3) end, "does not model button 3 of a popup")
    local button = dialog:GetButton1()
    for _, how in ipairs({ { "RightButton", false }, { "LeftButton", true }, {} }) do -- GameDialog.lua:54-56
      T.raises(function() button:GetScript("OnClick")(button, unpack(how)) end, "does not model such a click of a popup's button")
    end
    T.raises(function() button:GetScript("OnClick")(dialog:GetButton2(), "LeftButton", false) end, "such a click of a popup")
    T.eq(dialog:IsShown(), true)
    T.raises(function() button:GetScript("OnEnter") end, "does not model the script OnEnter of a popup's button")
    T.raises(function() dialog.EditBox:GetScript("OnEditFocusLost") end, "the script OnEditFocusLost of a popup's edit box")
    T.raises(function() dialog.EditBox:SetText(nil) end, "a text that is no string of a popup's edit box")
    T.raises(function() ctl.popup(3) end, "does not model button 3 of a popup")
    for n = 3, 5 do
      T.raises(function() env.StaticPopup_OnClick(dialog, n) end, "does not model button " .. n .. " of a popup")
    end
    for _, name in ipairs(words("StaticPopup_Visible StaticPopup_FindVisible StaticPopup_Queue StaticPopup_HideAll")) do
      T.eq(env[name], nil, name)
    end
  end)
end)

-- windows:card's "Swap in?": the fish on display, each with its quality word, and the player picks who steps back.
T.describe("The stub client's context menu", function()
  T.it("records its entries, and pressing one runs its callback with its data and closes the menu", function()
    local env, ctl = client()
    local owner, picked = env.CreateFrame("Button"), {}
    T.eq(ctl.menu(), nil)
    local handle = env.MenuUtil.CreateContextMenu(owner, function(from, root, extra)
      T.eq(from, owner)
      T.eq(extra, "more")
      root:CreateTitle("Who steps back?")
      for _, name in ipairs({ "Bubbles", "Finn" }) do
        root:CreateButton(name, function(data)
          picked[#picked + 1] = data
          T.truthy(ctl.menu(), "it is still open while its callback runs")
        end, name:upper())
      end
      root:CreateDivider()
      root:CreateButton("Cancel", function() end)
      T.eq(ctl.menu(), nil, "not open while it is only described")
    end, "more")
    T.truthy(handle)
    local menu, seen = ctl.menu(), {}
    T.eq(menu.owner, owner)
    client()
    T.eq(ctl.menu(), menu, "another client does not touch it")
    for i, entry in ipairs(menu.entries) do seen[i] = { entry.kind, entry.text, entry.data } end
    T.deepEq(seen, { { "title", "Who steps back?" }, { "button", "Bubbles", "BUBBLES" }, { "button", "Finn", "FINN" },
      { "divider" }, { "button", "Cancel" } })
    ctl.pick("Finn")
    T.deepEq(picked, { "FINN" })
    T.eq(ctl.menu(), nil)
  end)

  T.it("plays Blizzard's own 856 as it opens and as an entry is pressed, whatever our mute says", function()
    local env, ctl = client()
    local heard
    env.MenuUtil.CreateContextMenu(nil, function(from, root)
      T.eq(from, env.UIParent, "without an owner")
      T.eq(#ctl.sounds, 0)
      root:CreateButton("Finn", function() heard = #ctl.sounds end)
    end)
    T.deepEq(ctl.sounds, { 856 })
    ctl.pick("Finn")
    T.deepEq(ctl.sounds, { 856, 856 })
    T.eq(heard, 2, "before the callback")
  end)

  T.it("an empty menu does not open, and a second menu closes the first", function()
    local env, ctl = client()
    local function empty() return env.MenuUtil.CreateContextMenu(nil, function() end) end
    T.eq(empty(), nil)
    T.eq(#ctl.sounds, 0)
    for _, name in ipairs({ "first", "second" }) do
      env.MenuUtil.CreateContextMenu(nil, function(_, root) root:CreateButton(name, function() end) end)
    end
    T.raises(function() ctl.pick("first") end, "no entry first")
    empty()
    T.eq(ctl.menu(), nil, "an empty one still closes what was open")
  end)

  T.it("a menu that a callback opens stays open", function()
    local env, ctl = client()
    env.MenuUtil.CreateContextMenu(nil, function(_, root)
      root:CreateButton("First", function()
        env.MenuUtil.CreateContextMenu(nil, function(_, again) again:CreateButton("Second", function() end) end)
      end)
    end)
    ctl.pick("First")
    T.eq(ctl.menu().entries[1].text, "Second")
  end)

  T.it("a button without a callback closes nothing, so a Cancel entry needs one", function()
    local env, ctl = client()
    env.MenuUtil.CreateContextMenu(nil, function(_, root) root:CreateButton("Cancel") end)
    ctl.pick("Cancel")
    T.truthy(ctl.menu())
  end)

  -- Menu.lua:2547-2554: the client looks every frame whether the owner can still be seen.
  T.it("closes when its owner can no longer be seen", function()
    local env, ctl = client()
    local card = env.CreateFrame("Frame", nil, env.UIParent)
    local button = env.CreateFrame("Button", nil, card)
    env.MenuUtil.CreateContextMenu(button, function(_, root) root:CreateButton("Finn", function() end) end)
    card:Hide()
    T.raises(function() ctl.pick("Finn") end, "no context menu is open")
    T.eq(ctl.menu(), nil)
    card:Show()
    T.eq(ctl.menu(), nil, "and it does not come back")
  end)

  T.it("closes when its owner was out of sight for a while, though it is back", function()
    for _, late in ipairs({ false, true }) do
      local env, ctl = client()
      local card = env.CreateFrame("Frame", nil, env.UIParent)
      env.MenuUtil.CreateContextMenu(card, function(_, root) root:CreateButton("Finn", function() end) end)
      if late then
        env.C_Timer.After(1, function() card:Hide() end)
        env.C_Timer.After(2, function() card:Show() end)
      else
        card:Hide()
        env.C_Timer.After(1, function() card:Show() end)
      end
      ctl.advance(3)
      T.eq(card:IsVisible(), true)
      T.eq(ctl.menu(), nil)
    end
  end)

  -- A one-species page fills the barrel with fish that read alike.
  T.it("of entries that read alike, a test must say which by its place", function()
    local env, ctl = client()
    local picked
    env.MenuUtil.CreateContextMenu(nil, function(_, root)
      root:CreateTitle("Finn")
      for i = 1, 2 do root:CreateButton("Finn", function(data) picked = data end, i) end
      root:CreateDivider()
      root:CreateButton("Bubbles", function(data) picked = data end, 3)
    end)
    T.raises(function() ctl.pick("Finn") end, "2 entries read Finn: say which by its place in ctl.menu%(%).entries")
    T.raises(function() ctl.pick(1) end, "entry 1 cannot be pressed: it is a title")
    T.raises(function() ctl.pick(4) end, "entry 4 cannot be pressed: it is a divider")
    T.raises(function() ctl.pick(6) end, "no entry 6")
    ctl.pick(3)
    T.eq(picked, 2)
    env.MenuUtil.CreateContextMenu(nil, function(_, root)
      root:CreateButton("Bubbles", function(data) picked = data end, 4)
      root:CreateTitle("Bubbles")
    end)
    ctl.pick("Bubbles")
    T.eq(picked, 4, "a title that reads the same is not in the way")
    env.MenuUtil.CreateContextMenu(nil, function(_, root)
      root:CreateTitle("Bubbles")
      root:CreateButton("Bubbles", function(data) picked = data end, 5)
    end)
    ctl.pick("Bubbles")
    T.eq(picked, 5)
  end)

  T.it("ctl.pick says why it cannot press", function()
    local env, ctl = client()
    T.raises(function() ctl.pick("Finn") end, "no context menu is open")
    env.MenuUtil.CreateContextMenu(nil, function(_, root)
      root:CreateTitle("Title")
      root:CreateDivider()
      root:CreateButton("Finn", function() end)
    end)
    T.raises(function() ctl.pick("Bubbles") end, "no entry Bubbles")
    T.raises(function() ctl.pick() end, "no entry nil")
    T.raises(function() ctl.pick("Title") end, "Title cannot be pressed: it is a title")
    T.truthy(ctl.menu(), "it is still open")
  end)

  T.it("takes no entry once it is open", function()
    local env, ctl = client()
    local kept
    env.MenuUtil.CreateContextMenu(nil, function(_, root)
      kept = root
      root:CreateButton("Finn", function() end)
    end)
    for _, name in ipairs(words("CreateTitle CreateButton CreateDivider")) do
      T.raises(function() kept[name](kept, "Late") end, "does not model an entry made after the menu opened")
    end
    T.eq(#ctl.menu().entries, 1)
  end)

  T.it("refuses submenus, switches, tooltips, colours and what a callback is given or answers", function()
    local env, ctl = client()
    local input, own, answer
    local handle = env.MenuUtil.CreateContextMenu(nil, function(_, root)
      for _, name in ipairs(words("CreateCheckbox CreateSpacer SetTag SetScrollMode SetTooltip AddInitializer")) do
        T.raises(function() root[name](root, "x") end, "does not model " .. name .. " of a context menu$")
      end
      T.raises(function() root:CreateTitle("Finn", env.CreateColor(1, 1, 1)) end, "does not model a colour of a menu's title")
      local entry = root:CreateButton("Finn", function(_, a, b) input, own = a, b; return answer end)
      for _, name in ipairs(words("CreateTitle CreateButton CreateDivider")) do
        T.raises(function() root[name](entry, "x") end, "does not model " .. name .. " without its owner of a context menu$")
      end
      for _, wrong in ipairs({ false, "swap" }) do -- the client would call it (Menu.lua:920-934)
        T.raises(function() root:CreateButton("Finn", wrong, 1) end, "a callback that is no function of a menu's button$")
      end
      for _, name in ipairs(words("CreateButton SetEnabled SetTooltip SetTitleAndTextTooltip AddInitializer SetResponder")) do
        T.raises(function() entry[name](entry, "x") end, "does not model " .. name .. " of a menu's entry$")
      end
      T.raises(function() root:CreateDivider():SetEnabled(false) end, "SetEnabled of a menu's entry")
      T.raises(function() root:CreateTitle("Title"):SetTooltip(print) end, "SetTooltip of a menu's entry")
    end)
    answer = 2
    T.raises(function() ctl.pick("Finn") end, "does not model an answer of a menu's callback")
    answer = false -- no answer (Menu.lua:932-935)
    ctl.pick("Finn")
    T.eq(ctl.menu(), nil)
    T.raises(function() return input.buttonName end, "buttonName of the input a menu's callback is given")
    T.eq(own, handle, "the callback is given the menu that the addon got")
    T.raises(function() own:Close() end, "does not model Close of an open menu")
    T.eq(env.MenuResponse, nil)
    T.eq(env.MenuUtil.CreateButton, nil)
  end)
end)

-- Forever d9c22e3. Exercise the template's own behaviour before an addon window attaches its scripts.
T.describe("Keeper's Path templates", function()
  T.it("gives a side tab its selected texture, pressed icon, callback and one native sound", function()
    local env, ctl = client()
    local tab = make(env, "LargeSideTabButtonTemplate")
    for _, name in ipairs(words("Background Icon Mask SelectedTexture TabGlow HighlightTexture TabGlowAnimation")) do
      T.truthy(tab[name], name)
    end
    tab:SetChecked(true)
    T.eq(tab.SelectedTexture:IsShown(), true)
    tab:SetChecked(false)
    T.eq(tab.SelectedTexture:IsShown(), false)
    tab:SetChecked(true)
    T.eq(tab.SelectedTexture:IsShown(), true)
    tab:SetFillToInterior(true, 36)
    T.eq(tab.Icon:GetWidth(), 36)
    local got
    tab:SetCustomOnMouseUpHandler(function(self, button, inside) got = { self == tab, button, inside } end)
    tab:GetScript("OnMouseDown")(tab, "LeftButton")
    T.deepEq(tab.Icon.__points[1], { "CENTER", -3, -1 })
    tab:GetScript("OnMouseUp")(tab, "LeftButton", false)
    T.deepEq(tab.Icon.__points[1], { "CENTER", -4, 0 })
    T.deepEq(got, { true, "LeftButton", false })
    T.deepEq(ctl.sounds, { 841 })
  end)

  T.it("blocks a selected or disabled panel tab and lets the caller own the click", function()
    local env, ctl = client()
    local parent, clicks = env.CreateFrame("Frame"), 0
    local a = make(env, "PanelTabButtonTemplate", "Button", nil, parent)
    local b = make(env, "PanelTabButtonTemplate", "Button", nil, parent)
    T.eq(parent.Tabs[2], b)
    T.eq(a:IsEventRegistered("DISPLAY_SIZE_CHANGED"), true)
    T.eq(#a.TabTextures, 9)
    a:SetText("Orders")
    T.eq(a.Text:GetText(), "Orders")
    b:SetScript("OnClick", function() clicks = clicks + 1 end)
    env.PanelTemplates_SetNumTabs(parent, 2)
    env.PanelTemplates_SetTab(parent, 1)
    T.eq(a.LeftActive:IsShown(), true)
    T.eq(a:IsEnabled(), false)
    env.PanelTemplates_DisableTab(parent, 2)
    b:Click()
    T.eq(clicks, 0)
    env.PanelTemplates_EnableTab(parent, 2)
    b:Click()
    T.eq(clicks, 1)
    env.PanelTemplates_SetTab(parent, 2)
    b:Click()
    T.eq(clicks, 1)
    T.eq(a:IsEnabled(), true)
    T.deepEq(ctl.sounds, {})
  end)

  T.it("leaves hide, minimize and item clicks to their owner", function()
    local env = client()
    local item = make(env, "LargeItemButtonTemplate", "Button")
    for _, name in ipairs(words("Icon NameFrame Name IconBorder IconOverlay IconOverlay2 Count")) do T.truthy(item[name], name) end
    T.eq(item.IconBorder:IsShown(), false)
    local pressed
    item:SetScript("OnClick", function(_, key) pressed = key end)
    item:Click("RightButton")
    T.eq(pressed, "RightButton")
    item:SetScript("OnClick", nil)
    local hide = make(env, "UIPanelHideButtonNoScripts", "Button")
    local mini = make(env, "ObjectiveTrackerModuleMinimizeButtonTemplate", "Button")
    T.eq(hide:GetFrameLevel(), 510)
    T.eq(mini:GetWidth(), 16)
    for _, button in ipairs({ hide, mini, item }) do
      T.eq(button:GetScript("OnClick"), nil)
      local n = 0
      button:SetScript("OnClick", function() n = n + 1 end)
      button:Click()
      T.eq(n, 1)
    end
  end)

  T.it("turns pages only inside the limits, updating the parent exactly when the page changes", function()
    local env, ctl = client()
    local parent, calls = env.CreateFrame("Frame"), 0
    function parent:OnPageChanged() calls = calls + 1 end
    env.PAGE_NUMBER_WITH_MAX = "%d of %d"
    local pager = make(env, "PagingControlsHorizontalTemplate", "Frame", nil, parent)
    T.truthy(pager.PageText)
    T.eq(pager:GetCurrentPage(), 1)
    pager:SetMaxPages(3)
    T.eq(pager:GetMaxPages(), 3)
    T.eq(pager.PageText:GetText(), "1 of 3")
    pager.PrevPageButton:Click()
    T.eq(calls, 0)
    pager.NextPageButton:Click()
    T.eq(pager:GetCurrentPage(), 2)
    pager:GetScript("OnMouseWheel")(pager, -1)
    T.eq(pager.NextPageButton:IsEnabled(), false)
    T.eq(pager:SetCurrentPage(8), false)
    pager:SetMaxPages(2)
    T.eq(calls, 3)
    T.deepEq(ctl.sounds, {})
    pager.prevPageSound = 856
    pager:PreviousPage()
    T.deepEq(ctl.sounds, { 856 })
  end)

  T.it("never steals focus, keeps search on Escape and sounds once when cleared", function()
    local env, ctl = client()
    local box = make(env, "SearchBoxTemplate", "EditBox")
    for _, key in ipairs(words("Left Middle Right searchIcon Instructions clearButton")) do T.truthy(box[key]) end
    T.truthy(box.clearButton.Icon)
    T.eq(box:HasFocus(), false)
    T.eq(box:IsAutoFocus(), false)
    T.eq(box.Instructions:IsShown(), true)
    T.eq(box.clearButton:IsShown(), false)
    box:SetFocus()
    T.eq(env.GetCurrentKeyBoardFocus(), box)
    box:SetText("Eel")
    box:GetScript("OnEscapePressed")(box)
    T.eq(env.GetCurrentKeyBoardFocus(), nil)
    T.eq(box:GetText(), "Eel")
    T.eq(box.Instructions:IsShown(), false)
    T.eq(box.clearButton:IsShown(), true)
    box:SetFocus()
    box.clearButton:Click()
    T.eq(box:GetText(), "")
    T.eq(box:HasFocus(), false)
    T.deepEq(ctl.sounds, { 856 })
  end)

  T.it("offers selectable radios with data and the usual menu sounds", function()
    local env, ctl = client()
    local chosen = 2
    env.MenuUtil.CreateContextMenu(nil, function(_, root)
      for id, title in ipairs({ "A", "B" }) do
        root:CreateRadio(title, function(data) return data == chosen end, function(data) chosen = data end, id)
      end
      chosen = 1
    end)
    T.eq(ctl.menu().entries[1].selected, true)
    T.eq(ctl.menu().entries[2].selected, false)
    ctl.pick("B")
    T.eq(chosen, 2)
    T.eq(ctl.menu(), nil)
    T.deepEq(ctl.sounds, { 856, 856 })
  end)

  T.it("lets Kit decline a missing template", function()
    local env, ctl = client()
    ctl.api("C_XMLUtil.GetTemplateInfo", function() return nil end)
    local ns = W.loadAddon(env)
    T.eq(ns.Kit.Make("EditBox", nil, env.UIParent, "SearchBoxTemplate"), nil)
  end)
end)

T.describe("Options carried by a Keeper's Path template", function()
  T.it("allows default autofocus to be restored", function()
    local box = make(client(), "SearchBoxTemplate", "EditBox")
    box:SetAutoFocus(true)
    T.eq(box:IsAutoFocus(), true)
    box:SetAutoFocus()
    T.eq(box:IsAutoFocus(), false)
  end)
  T.it("honours an inherited page callback without a sound recorder", function()
    local env = W.new()
    local calls = 0
    local content = setmetatable({}, { __index = { OnPageChanged = function() calls = calls + 1 end } })
    local pager = make(env, "PagingControlsHorizontalTemplate")
    pager:SetOverridePagedContentFrame(content)
    pager:SetMaxPages(3)
    pager:NextPage()
    T.eq(calls, 1)
    pager.prevPageSound = 856 -- Mainline/SoundKitConstants.lua:48
    pager:PreviousPage()
    T.eq(calls, 2)
  end)
  T.it("uses the pager's own formats", function()
    local pager = make(client(), "PagingControlsHorizontalTemplate")
    pager.currentPageWithMaxText = "%d/%d"
    pager:SetMaxPages(3)
    T.eq(pager.PageText:GetText(), "1/3")
    pager.displayMaxPages, pager.currentPageOnlyText = false, "[%d]"
    pager:NextPage()
    T.eq(pager.PageText:GetText(), "[2]")
  end)
end)
