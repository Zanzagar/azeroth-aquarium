-- The pieces every Living Barrel window shares, so that each looks, sounds and behaves like Blizzard's own.
-- Implements docs/design/brief.md#decided-blizzlike-ui-2026-12-01, by docs/design/ui-style.md sections 1 and 2: Blizzard's
-- templates, atlases, files, fonts and sounds only, each asked for first and with an older Blizzard one behind it.
-- Evidence: stub-verified only (tests/test_kit.lua). What Forever has and how it looks is for ui-style.md section 9's probes
-- 1 to 6. In citations UI/ is Blizzard's Forever source, as in ui-style.md's path keys.
--
-- ns.Kit (call with a dot; what a piece can do itself, with a colon):
--   HasTemplate(name), HasAtlas(name), HasFile(fileID)   whether the client has it; one that cannot say has it
--   Make(type, name, parent, template)                   -> CreateFrame's frame, or nil when the client lacks the template
--   Atlas(texture, name, fallbackFile, useSize)          -> whether it is the atlas, or else the file
--   Sound(kit)                                           plays it, unless the Sounds setting is off
--   QualityColor(q) -> r, g, b;  QualityWord(q)          q: 1 Common to 5 Legendary
--   Weight(w, plain) -> "1.24 lb (rolled)", or without the badge;  Ago(seconds) -> "12 min";  Number(n) -> "12,340"
--   Day(time) -> "11/14/26";  Zone(map) -> "Elwynn Forest"   nil for what nobody knows
--   Tooltip(owner, fill)                                 our tooltip while the mouse is over owner
--   Tip(owner, fill or nil)                              the same at once, for what no frame of its own stands for
--   FavorLines(tooltip, rows)                            Tide's Favor in a tooltip, the one place it shows
--   Refuse(why)                                          why something did not happen, on Blizzard's red error line
--   MayAsk() -> whether a question may come up now
--   Ask(which, ...) -> whether it came up               one of StaticPopupDialogs
--   Button(parent, text, onClick)                        :SetReason(text or nil)
--   CoinBox(parent)                                      :SetAmount(n)
--   Bar(parent, "Green" or "Blue")                       :Set(fraction, text), :Update(elapsed)
--   Icon(parent, size)                                   :Set(itemID, q)
--   Picture(file) -> file, or the TOC's fish
--   Mood(parent)                                         :Set(mood, seconds);  MoodWord(mood) -> "Making up"
--   ScrollBar(parent) -> Blizzard's bar for a list of ours, or nil when the client lacks it
--   Panel(name, title, w, h);  Window(name, title, portrait, w, h)
--   DragBand(frame, title, mayMove, moved)               the title band of a window made elsewhere
--   Dock(frame, "LEFT" or "RIGHT")                       beside the tank window. false: there is none to stand beside
local _, ns = ...

local Kit = {}
ns.Kit = Kit

local Env = ns.Env

-- Every text of this file.
local L = {
  POUNDS = "%.2f lb",
  ROLLED = "%s (rolled)",
  UNDER_A_MINUTE = "under 1 min",
  MINUTES = "%d min",
  HOURS = "%d h",
  DAYS = "%d d",
  FAVOR = "%s within %s more fish", -- fish, not catches: a find brings none of it nearer
  FAVOR_NEXT = "%s within 1 more fish",
  OF = "%s / %s",
  LEFT = "%s left",
  MOOD = { content = "Content", making = "Making up", peckish = "Peckish", sulking = "Sulking" }, -- gdd.md:317-320
  REFUSED = { fight = "Not in a fight", busy = "Answer the open question first", later = "Not now. Try again in a moment" },
}

-- TUNABLE: numbers and small rules that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  coinBoxWidth = 90, -- "1,234,567" and the icon fit; a window may set its own
  coinBoxInset = 5, -- the icon's distance from the box's right end, clear of its rounded edge
  makingUpFace = "peckish", -- a fish that makes up after a sulk makes half, as a peckish one does (gdd.md:318-320)
  daysFrom = 48, -- hours from which a time reads in days: a released fish's last 24 hours stay in hours
  dockGap = 8, -- between the tank window and one beside it: clear of a portrait, which hangs over its window's left edge
}
Kit.TUNABLE = TUNABLE

local MINUTE, HOUR, DAY = 60, 3600, 86400

-- What the client has -------------------------------------------------------------------------------------------------
-- ui-style.md Rule 7: ask once for each name, keep the answer, and fall back to older Blizzard art, never to our own. Only
-- the client's own "no" falls back. One that cannot say (no such probe, or one that fails) keeps the designed art, which
-- Forever's own windows use. The API: ForeverAPI d7ba56e, docs/systems/XMLUtil.md:14 and TextureUtils.md:64, 73.
local answers = {}
local function has(probe, name, isYes)
  local key = probe .. "|" .. tostring(name)
  if answers[key] == nil then
    local ask, ok, answer = Env.resolve(probe), nil, nil
    if type(ask) == "function" then ok, answer = pcall(ask, name) end
    answers[key] = not ok or isYes(answer)
  end
  return answers[key]
end

local function something(info) return info ~= nil end
local function named(file) return type(file) == "string" and file ~= "" end

function Kit.HasTemplate(name) return has("C_XMLUtil.GetTemplateInfo", name, something) end
function Kit.HasAtlas(name) return has("C_Texture.GetAtlasInfo", name, something) end
function Kit.HasFile(fileID) return has("C_Texture.GetFilenameFromFileDataID", fileID, named) end

-- A frame of one of Blizzard's templates, or nil when the client lacks it. A client that could not say may still refuse it.
function Kit.Make(ftype, name, parent, template)
  if not Kit.HasTemplate(template) then return nil end
  local ok, frame = pcall(CreateFrame, ftype, name, parent, template)
  return ok and frame or nil
end

-- The atlas (at its own size with useSize), or the older Blizzard file when the client lacks it. Returns whether it is the
-- atlas: a file that holds more than the one picture still needs its corners set. Both start whole, as Blizzard's own icons
-- do: "Both SetAtlas and SetTexture carry the previous tex coords forward" (UI/Blizzard_ItemButton/Mainline/
-- ItemButtonTemplate.lua:87-95).
function Kit.Atlas(texture, name, fallbackFile, useSize)
  if Kit.HasAtlas(name) then
    texture:SetAtlas(name, useSize or false, nil, true) -- resetTexCoords
    return true
  end
  texture:SetTexture(fallbackFile)
  texture:SetTexCoord(0, 1, 0, 1)
  return false
end

-- The account's settings ----------------------------------------------------------------------------------------------
-- nil under an account save of a newer addon: it "holds that addon's shape" (docs/design/living-barrel.md section 4).
local function ourSettings()
  if ns.dbReport and ns.dbReport.future then return nil end
  local settings = type(ns.db) == "table" and ns.db.settings
  return type(settings) == "table" and settings or nil
end

-- The one mute (ui-style.md Rule 5): settings.sound, read at each sound, so a change applies at once. Silent when the settings
-- are not ours, for then no setting could change it.
function Kit.Sound(kit)
  local settings = ourSettings()
  if settings and settings.sound == true then Env.call("PlaySound", kit) end
end

-- Quality and numbers ------------------------------------------------------------------------------------------------
-- Our tiers 1 to 5 are Enum.ItemQuality's Common to Legendary, so the client gives their colours, the player's own
-- included (UI/Blizzard_Colors/Mainline/ColorManager.lua:19-26, 52-60). Three values, for SetTextColor. 1, 1, 1 is no tint.
function Kit.QualityColor(q)
  local data = Env.call("ColorManager.GetColorDataForItemQuality", q) or (Env.resolve("ITEM_QUALITY_COLORS") or {})[q]
  if not data then return 1, 1, 1 end
  return data.r, data.g, data.b
end

-- A quality's colour can change while windows are open: one that the player picks, or all of them back to Blizzard's (both
-- events: ForeverAPI d7ba56e, docs/systems/ColorOverrides.md:71-82). A window that shows fish draws again with LIVING_CHANGED,
-- so that is all it takes. With the next frame, because the client sends the event before Blizzard's settings fill the
-- ColorManager's tables anew (UI/Blizzard_SettingsDefinitions_Frame/Mainline/ColorblindOverrides.lua:157-158).
local palette, stale = CreateFrame("Frame"), false
palette:Hide() -- it only listens, as the hidden LootFrame does (UI/Blizzard_UIPanels_Game/Mainline/LootFrame.lua:59)
palette:RegisterEvent("COLOR_OVERRIDE_UPDATED")
palette:RegisterEvent("COLOR_OVERRIDES_RESET")
palette:SetScript("OnEvent", function()
  if stale then return end
  stale = true
  C_Timer.After(0, function()
    stale = false
    ns.bus:Emit("LIVING_CHANGED")
  end)
end)

-- Colour is never the only sign (ui-style.md section 6): the word goes with it.
function Kit.QualityWord(q) return ns.K.K14.tiers[q] end

-- A whole number with the client's thousands separator, laid out as FormatLargeNumber does (UI/Blizzard_SharedXML/
-- FormattingUtil.lua:41-52). With %.0f: a wallet may pass 2^31, where a C integer behind %d could end.
local function grouped(n)
  local digits, separator = ("%.0f"):format(n), Env.resolve("LARGE_NUMBER_SEPERATOR") or ","
  local head = (#digits - 1) % 3 + 1
  return digits:sub(1, head) .. digits:sub(head + 1):gsub("%d%d%d", function(three) return separator .. three end)
end
Kit.Number = grouped

-- w: hundredths of a pound. A rolled weight carries its badge wherever it shows (gdd.md:470), but for a window that draws a
-- tag of its own (plain).
function Kit.Weight(w, plain)
  local text = L.POUNDS:format(w / 100)
  return plain and text or L.ROLLED:format(text)
end

-- A length of time in its largest whole unit: "12 min".
function Kit.Ago(seconds)
  if seconds < MINUTE then return L.UNDER_A_MINUTE end
  if seconds < HOUR then return L.MINUTES:format(math.floor(seconds / MINUTE)) end
  if seconds < TUNABLE.daysFrom * HOUR then return L.HOURS:format(math.floor(seconds / HOUR)) end
  return L.DAYS:format(math.floor(seconds / DAY))
end

-- The day of a server time in the player's own way of writing it, or nil: 0 is a time that nobody knew.
function Kit.Day(time)
  local t = time > 0 and Env.call("date", "*t", time)
  return t and Env.call("FormatShortDate", t.day, t.month, t.year % 100) or nil
end

-- A zone in the client's words, else in those of its page (Data/Pages.lua), or nil. 0 is a map that nobody knew.
function Kit.Zone(map)
  local info = map > 0 and Env.call("C_Map.GetMapInfo", map)
  if info and info.name and info.name ~= "" then return info.name end
  local page = ns.Pages.of(map)
  return page and page.name
end

-- Tooltips -----------------------------------------------------------------------------------------------------------
-- One tooltip of our own for every window, made at its first use: Blizzard's GameTooltipTemplate (ui-style.md row 13;
-- UI/Blizzard_GameTooltip/Mainline/GameTooltip.xml:4), or the game's GameTooltip on a client without the template.
local TOOLTIP = "AzerothAquariumTooltip" -- the template names its lines after it
local ours
local function ourTooltip()
  ours = ours or Kit.Make("GameTooltip", TOOLTIP, UIParent, "GameTooltipTemplate")
  return ours or Env.resolve("GameTooltip")
end

local tips = {} -- owner -> { fill =, reason = }
local hovered -- the owner under the mouse

-- Whether the game's own tooltip has gone to another frame since, Blizzard's or another addon's.
local function taken(owner)
  local tooltip = ourTooltip()
  return tooltip ~= ours and tooltip:IsShown() and not tooltip:IsOwned(owner)
end

-- Beside the owner, as UIPanelButtonMixin puts its own (SharedUIPanelTemplates.lua:225-238). An owner with nothing to say
-- takes away what the last one said: the mouse can be here before that one hears that it left.
local function showTip(owner)
  local tooltip, tip, before = ourTooltip(), tips[owner], hovered
  hovered = owner
  if not tooltip then return end
  if not tip.fill and not tip.reason then
    if not taken(owner) or before and not taken(before) then tooltip:Hide() end
    return
  end
  tooltip:SetOwner(owner, "ANCHOR_RIGHT")
  local says = tip.fill and tip.fill(tooltip) ~= false
  if tip.reason then
    Env.call("GameTooltip_AddErrorLine", tooltip, tip.reason)
    says = true
  end
  if says then tooltip:Show() else tooltip:Hide() end
end

local function hideTip(owner)
  if hovered ~= owner then return end
  hovered = nil
  if ourTooltip() and not taken(owner) then ourTooltip():Hide() end
end

-- What the tooltip says has changed: at once when the mouse is over its owner.
local function refreshTip(owner)
  if hovered == owner and not taken(owner) then showTip(owner) end
end

-- While the mouse is over owner, fill(tooltip) writes its lines with Blizzard's GameTooltip_* helpers (the title with
-- GameTooltip_SetTitle, first: it clears the rest). It returns false when there is nothing to say. Called again, it
-- replaces the fill.
function Kit.Tooltip(owner, fill)
  if tips[owner] then
    tips[owner].fill = fill
    refreshTip(owner)
    return
  end
  tips[owner] = { fill = fill }
  owner:EnableMouse(true)
  owner:HookScript("OnEnter", showTip)
  owner:HookScript("OnLeave", hideTip)
  owner:HookScript("OnHide", hideTip)
end

-- For what the mouse can be over without a frame of its own under it, such as a fish: shows what fill writes beside owner, now,
-- or without a fill takes it away. The caller watches the mouse, and hides it with its window.
function Kit.Tip(owner, fill)
  if not fill then return hideTip(owner) end
  tips[owner] = { fill = fill }
  if hovered == owner then refreshTip(owner) else showTip(owner) end
end

-- Tide's Favor: the rows of ns.Pity.view in a tooltip, and nowhere else (docs/design/brief.md#decided-lean-ups-2026-12-01).
-- One row has its bar too (UI/Blizzard_GameTooltip/Mainline/GameTooltip.lua:553-569). The sentence is a line of its own,
-- because the bar is 215 wide with its text in GameFontHighlightMedium (GameTooltip.xml:175-226): too short for it. A
-- tooltip holds one bar, so several rows are lines alone. The game's own tooltip gets none: its bars are Blizzard's. The
-- heading is the caller's.
function Kit.FavorLines(tooltip, rows)
  for _, row in ipairs(rows) do
    local left = row.within - row.count
    Env.call("GameTooltip_AddHighlightLine", tooltip,
      left == 1 and L.FAVOR_NEXT:format(row.label) or L.FAVOR:format(row.label, grouped(left)))
  end
  if #rows == 1 and tooltip == ours and Kit.HasTemplate("TooltipProgressBarTemplate") then
    local count, within = rows[1].count, rows[1].within
    Env.call("GameTooltip_ShowProgressBar", tooltip, 0, within, count, L.OF:format(grouped(count), grouped(within)))
  end
end

-- Questions ----------------------------------------------------------------------------------------------------------
-- why: its words, or "fight", "busy" or "later" (UI/Blizzard_UIErrorsFrame/Mainline/UIErrorsFrame.lua:166-168).
function Kit.Refuse(why)
  Env.call("UIErrorsFrame.AddExternalErrorMessage", Env.resolve("UIErrorsFrame"), L.REFUSED[why] or why)
end

-- "Every popup waits out combat and game dialogs" (docs/design/gdd.md:698), so the player hears why not.
function Kit.MayAsk()
  local fighting = Env.call("InCombatLockdown")
  local why = (Env.isSecret(fighting) or fighting) and "fight" or StaticPopup_IsAnyDialogShown() and "busy"
  if why then Kit.Refuse(why) end
  return not why
end

-- Asks in one of Blizzard's own dialogs (ui-style.md row 3): StaticPopup_Show's arguments.
function Kit.Ask(which, ...)
  if not Kit.MayAsk() then return false end
  local up = StaticPopup_Show(which, ...) ~= nil
  if not up then Kit.Refuse("later") end
  return up
end

-- Buttons ------------------------------------------------------------------------------------------------------------
-- UIPanelButtonTemplate for a client without it: rebuilt from its own files, corners, size, fonts and scripts (UI/
-- Blizzard_SharedXML/SecureUIPanelTemplates.xml:39-86, SecureUIPanelTemplates.lua:36-79). Its two ends stay 12 wide, and the
-- middle stretches.
local PANEL_BUTTON = "Interface\\Buttons\\UI-Panel-Button-"
local function plainButton(parent)
  local button, pieces = CreateFrame("Button", nil, parent), {}
  button:SetSize(40, 22)
  local function piece(left, right)
    local texture = button:CreateTexture(nil, "BACKGROUND")
    texture:SetTexCoord(left, right, 0, 0.6875)
    pieces[#pieces + 1] = texture
    return texture
  end
  button.Left, button.Right, button.Middle = piece(0, 0.09375), piece(0.53125, 0.625), piece(0.09375, 0.53125)
  button.Left:SetSize(12, 22)
  button.Left:SetPoint("TOPLEFT")
  button.Left:SetPoint("BOTTOMLEFT")
  button.Right:SetSize(12, 22)
  button.Right:SetPoint("TOPRIGHT")
  button.Right:SetPoint("BOTTOMRIGHT")
  button.Middle:SetPoint("TOPLEFT", button.Left, "TOPRIGHT")
  button.Middle:SetPoint("BOTTOMRIGHT", button.Right, "BOTTOMLEFT")
  local function wear(state)
    for _, texture in ipairs(pieces) do texture:SetTexture(PANEL_BUTTON .. state) end
  end
  local function whileEnabled(state)
    return function(self) if self:IsEnabled() then wear(state) end end
  end
  wear("Up")
  button:SetScript("OnMouseDown", whileEnabled("Down"))
  button:SetScript("OnMouseUp", whileEnabled("Up"))
  button:SetScript("OnShow", whileEnabled("Up")) -- it may have been hidden before the mouse let go
  button:SetScript("OnEnable", function() wear("Up") end)
  button:SetScript("OnDisable", function() wear("Disabled") end)
  button:SetHighlightTexture(PANEL_BUTTON .. "Highlight", "ADD")
  local highlight = button:GetHighlightTexture()
  if highlight then highlight:SetTexCoord(0, 0.625, 0, 0.6875) end
  button:SetNormalFontObject("GameFontNormal")
  button:SetHighlightFontObject("GameFontHighlight")
  button:SetDisabledFontObject("GameFontDisable")
  return button
end

local CLICK = 852 -- SOUNDKIT.IG_MAINMENU_OPTION (SoundKitConstants.lua:44)

-- Blizzard's panel button (ui-style.md row 8). It comes 40 wide, as the template does; its width is the caller's. A click on
-- it is presence, like one on the tank (docs/design/idle-progression.md section 2.1).
--   button:SetReason(text or nil)   disables it while there is a reason, which its tooltip then says, in red, below what
--       Kit.Tooltip(button, fill) has it say
function Kit.Button(parent, text, onClick)
  local button = Kit.Make("Button", nil, parent, "UIPanelButtonTemplate") or plainButton(parent)
  button:SetText(text)
  button:SetScript("OnClick", function(...)
    Kit.Sound(CLICK)
    ns.Away.Presence("click")
    onClick(...)
  end)
  button:SetMotionScriptsWhileDisabled(true) -- a disabled button feels no mouse without it (UI/Blizzard_SharedXML/UI.xsd:935)
  -- Ours in place of the template's own tooltip, which is the game's GameTooltip (SharedUIPanelTemplates.lua:223-238).
  button:SetScript("OnEnter", nil)
  button:SetScript("OnLeave", nil)
  Kit.Tooltip(button)
  function button:SetReason(reason)
    self:SetEnabled(reason == nil)
    tips[self].reason = reason
    refreshTip(self)
  end
  return button
end

-- The coin box -------------------------------------------------------------------------------------------------------
-- Glimmer in the bag's coin box (ui-style.md row 17), rebuilt from ContainerFrameCurrencyBorderTemplate and its mixin
-- (UI/Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml:171-210, ContainerFrame.lua:3617-3628). A client without the
-- atlases gets the older gold money frame, cut as ThinGoldEdgeTemplate cuts it (UI/Blizzard_UIPanelTemplates/Mainline/
-- UIPanelTemplates.xml:1314-1344).
local GLIMMER = 132877 -- INV_Enchant_ShardGlimmeringSmall: docs/design/owner-forks.md#decided-glimmer-icon-2026-12-07
local MONEY_FRAME = 525911 -- Interface/Common/MoneyFrame.blp in the client's file manifest (ui-style.md Sources [S3])

local function coinPiece(box, atlas, left, right, top, bottom)
  local piece = box:CreateTexture(nil, "BACKGROUND")
  piece:SetTexelSnappingBias(0)
  if not Kit.Atlas(piece, atlas, MONEY_FRAME) then piece:SetTexCoord(left, right, top, bottom) end
  return piece
end

--   box:SetAmount(n)   the count. Its parts: box.Icon, box.Count (the font string: a price nobody can pay turns red)
function Kit.CoinBox(parent)
  local box = CreateFrame("Frame", nil, parent)
  box:SetSize(TUNABLE.coinBoxWidth, 17)
  box.Left = coinPiece(box, "common-coinbox-left", 0.953125, 0.9921875, 0, 0.296875)
  box.Left:SetSize(8, 17)
  box.Left:SetPoint("LEFT")
  box.Right = coinPiece(box, "common-coinbox-right", 0, 0.0546875, 0, 0.296875)
  box.Right:SetSize(8, 17)
  box.Right:SetPoint("RIGHT")
  box.Middle = coinPiece(box, "_common-coinbox-center", 0, 0.9921875, 0.3125, 0.609375)
  box.Middle:SetPoint("TOPLEFT", box.Left, "TOPRIGHT")
  box.Middle:SetPoint("BOTTOMRIGHT", box.Right, "BOTTOMLEFT")
  box.Icon = box:CreateTexture(nil, "ARTWORK")
  box.Icon:SetSize(16, 16)
  box.Icon:SetPoint("RIGHT", -TUNABLE.coinBoxInset, 0)
  box.Icon:SetTexture(GLIMMER)
  -- 2 px between count and icon, as Blizzard's own currency row leaves (UIPanelTemplates.xml:1441-1452).
  box.Count = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
  box.Count:SetPoint("RIGHT", box.Icon, "LEFT", -2, 0)
  box.Count:SetJustifyH("RIGHT")
  function box:SetAmount(n) self.Count:SetText(grouped(n)) end
  return box
end

-- Bars ---------------------------------------------------------------------------------------------------------------
-- Forever's own coloured bar (ui-style.md rows 14 and 16: Green for progress, Blue for rested hours). A client without the
-- template or its pictures gets Blizzard's plain status bar, in the client's own green and blue: the player's colours are for
-- quality alone.
local EASE = 0.3 -- seconds (ui-style.md section 5, "XP gain")
local PLAIN = { Green = "UNCOMMON_GREEN_COLOR", Blue = "RARE_BLUE_COLOR" } -- UI/Blizzard_Colors/Mainline/ColorConstants.lua:23-24

-- Returns the bar and what draws a share, 0 to 1, on it.
local function makeBar(parent, color)
  local drawn = Kit.HasAtlas("common-stat-bar-" .. color:lower()) and Kit.HasAtlas("common-stat-bar-BG")
    and Kit.HasAtlas("common-stat-bar-Mask")
  local bar = drawn and Kit.Make("Frame", nil, parent, "ColoredProgressBarTemplate")
  if bar then
    -- Before the first fill: it gives the fill its atlas's own size (UI/Blizzard_SharedXML/Camelot/ProgressBars/
    -- ColoredProgressBar.lua:38-47).
    bar:SetFillTextureByColorType(ColoredProgressBarMixin.ColorType[color])
    return bar, bar.SetFillPercent
  end
  bar = CreateFrame("StatusBar", nil, parent)
  bar:SetSize(67, 29)
  bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  local plain = Env.resolve(PLAIN[color])
  if plain then bar:SetStatusBarColor(plain:GetRGB()) end
  bar:SetMinMaxValues(0, 1)
  bar.Text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  bar.Text:SetPoint("LEFT") -- as the template's: a text too long for the bar ends in dots
  bar.Text:SetPoint("RIGHT")
  bar.Text:SetWordWrap(false)
  return bar, bar.SetValue
end

-- color: "Green" or "Blue". The bar's size is the caller's; it comes 67 x 29, as the template does.
--   bar:Set(fraction, text)   the text at once, the fill by and by
--   bar:Update(elapsed)       from the window's OnUpdate: the fill reaches its share 0.3 s after Set, and stays there
function Kit.Bar(parent, color)
  local bar, draw = makeBar(parent, color)
  local shown, from, target, spent = 0, 0, 0, EASE
  draw(bar, 0)
  function bar:Set(fraction, text)
    self.Text:SetText(text)
    local share = math.max(0, math.min(1, fraction))
    if share ~= target then from, target, spent = shown, share, 0 end -- told the same again, it goes on as it was
  end
  function bar:Update(elapsed)
    if spent >= EASE then return end
    spent = spent + elapsed
    if spent > EASE - 1e-6 then -- frames of 0.1 s add up to a little less than 0.3
      spent, shown = EASE, target
    else
      shown = from + (target - from) * spent / EASE
    end
    draw(self, shown)
  end
  return bar
end

-- Icons --------------------------------------------------------------------------------------------------------------
local FISH_ICON = 133888 -- INV_Misc_Fish_02, the TOC's icon

-- The picture, or the TOC's fish for none and for one that the client lacks.
function Kit.Picture(file) return Kit.HasFile(file) and file or FISH_ICON end

-- Quality 0 Poor to 5 Legendary on an item icon (ui-style.md row 32), in the borders of Blizzard's round item button,
-- CircularGiantItemButtonTemplate (UI/Blizzard_ItemButton/Mainline/ItemButtonTemplate.xml:21-49; their names: UI/
-- Blizzard_Colors/Mainline/ColorConstants.lua:32-42), and "color" for one the player coloured himself.
local BORDER = "auctionhouse-itemicon-border-"
local BORDERS = { [0] = "gray", "white", "green", "blue", "purple", "orange" }

local ROUND_MASK = 130924 -- TempPortraitAlphaMask, below (ui-style.md row 32)

-- Whether the client has them all: a row of icons is round, or it is square.
local function isRound()
  for _, name in pairs(BORDERS) do
    if not Kit.HasAtlas(BORDER .. name) then return false end
  end
  return Kit.HasAtlas(BORDER .. "color") and Kit.HasFile(ROUND_MASK)
end

-- That button is 54 wide, its picture 46, its border 68, and the round mask lies 2 inside the picture, which is drawn without
-- the edge that every icon file has.
local function drawRound(icon, size)
  local unit = size / 54
  icon.Icon:SetPoint("CENTER")
  icon.Icon:SetSize(46 * unit, 46 * unit)
  icon.Icon:SetTexCoord(0.078125, 0.921875, 0.078125, 0.921875)
  icon.IconBorder:SetPoint("CENTER")
  icon.IconBorder:SetSize(68 * unit, 68 * unit)
  local mask = icon:CreateMaskTexture(nil, "BORDER")
  mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  mask:SetPoint("TOPLEFT", icon.Icon, "TOPLEFT", 2 * unit, -2 * unit)
  mask:SetPoint("BOTTOMRIGHT", icon.Icon, "BOTTOMRIGHT", -2 * unit, 2 * unit)
  icon.Icon:AddMaskTexture(mask)
end

-- As CircularGiantItemButtonMixin does (ItemButtonTemplate.lua:425-446).
local function roundBorder(border, q)
  local data = Env.call("ColorManager.GetAtlasDataForAuctionHouseItemQuality", q)
  local atlas, color = data and data.atlas or BORDER .. BORDERS[q], data and data.overrideColor
  Kit.Atlas(border, atlas, nil)
  if color then border:SetVertexColor(color.r, color.g, color.b) else border:SetVertexColor(1, 1, 1) end
end

-- Else the tintable frame of Blizzard's square item buttons (fileID 651080; ItemButtonTemplate.lua:229-240).
local function squareBorder(border, q)
  border:SetTexture("Interface\\Common\\WhiteIconFrame")
  border:SetVertexColor(Kit.QualityColor(q))
end

--   icon:Set(itemID, q)   the item's picture and the border of quality q, 0 to 5, or none. Its parts: icon.Icon, icon.IconBorder
function Kit.Icon(parent, size)
  local icon, round = CreateFrame("Frame", nil, parent), isRound()
  icon:SetSize(size, size)
  icon.Icon = icon:CreateTexture(nil, "BORDER")
  icon.IconBorder = icon:CreateTexture(nil, "OVERLAY")
  if round then
    drawRound(icon, size)
  else
    icon.Icon:SetAllPoints(icon)
    icon.IconBorder:SetAllPoints(icon)
  end
  function icon:Set(itemID, q)
    self.Icon:SetTexture(Kit.Picture(Env.itemIcon(itemID)))
    self.IconBorder:SetShown(BORDERS[q] ~= nil)
    if BORDERS[q] then (round and roundBorder or squareBorder)(self.IconBorder, q) end
  end
  return icon
end

-- Moods --------------------------------------------------------------------------------------------------------------
-- Forever's pet face (ui-style.md row 30; UI/Blizzard_FrameXML/PetHappiness.lua:8-25, PetHappiness.xml:3-4), and the
-- older sheet of the three, fileID 136584, with the left edge of each (classic_era's Blizzard_UnitFrame/Classic/
-- PetFrame.lua:177-183; each is 0.1875 wide and 0.359375 high).
local PET_FACES = "Interface\\PetPaperDollFrame\\UI-PetHappiness"
local FACES = {
  content = { atlas = "UI-PetHappiness", left = 0 },
  peckish = { atlas = "UI-PetNeutral", left = 0.1875 },
  sulking = { atlas = "UI-PetMad", left = 0.375 },
}
FACES.making = FACES[TUNABLE.makingUpFace]

function Kit.MoodWord(mood) return L.MOOD[mood] end

--   face:Set(mood, seconds or nil)   a mood of ns.Care, and how long it lasts, for the tooltip. nil hides the face: a fish in
--       the Reserve has none
function Kit.Mood(parent)
  local face = CreateFrame("Frame", nil, parent)
  face:SetSize(24, 23)
  face:Hide()
  face.Face = face:CreateTexture(nil, "BACKGROUND")
  face.Face:SetAllPoints(face)
  local word, left
  Kit.Tooltip(face, function(tooltip)
    Env.call("GameTooltip_SetTitle", tooltip, word)
    if left then Env.call("GameTooltip_AddNormalLine", tooltip, L.LEFT:format(Kit.Ago(left))) end
  end)
  function face:Set(mood, seconds)
    local look = FACES[mood]
    word, left = L.MOOD[mood], seconds
    self:SetShown(look ~= nil)
    if not look then return end
    if not Kit.Atlas(self.Face, look.atlas, PET_FACES) then
      self.Face:SetTexCoord(look.left, look.left + 0.1875, 0, 0.359375)
    end
    refreshTip(self)
  end
  return face
end

-- Lists --------------------------------------------------------------------------------------------------------------
-- Blizzard's bar for its scroll lists (ui-style.md row 9). Two things about it are ours:
--   its arrows and its thumb play their sounds past our mute (UI/Blizzard_SharedXML/Shared/Frame/EventButton.lua:14-34), so we play
--     them instead (ui-style.md Rule 5);
--   while one is held it scrolls by itself until the left button is let go over it (UI/Blizzard_SharedXML/Shared/Scroll/
--     ScrollBar.lua:35-40, 296-428). That never comes for a right click on an arrow, or when the panel closes or the list gets too
--     short for a thumb in the meantime, so it stops then as well. The thumb takes no right click, so one ends no drag of the left.
function Kit.ScrollBar(parent)
  local bar = Kit.Make("EventFrame", nil, parent, "MinimalScrollBar")
  if not bar then return nil end
  local function stop() bar:UnregisterUpdate() end
  for _, button in ipairs({ bar.Back, bar.Forward, bar.Track.Thumb }) do
    local kit = button.mouseDownSoundKitID
    button.mouseDownSoundKitID = nil
    button:RegisterCallback("OnMouseDown", function() Kit.Sound(kit) end, Kit)
  end
  for _, arrow in ipairs({ bar.Back, bar.Forward }) do arrow:RegisterCallback("OnMouseUp", stop, Kit) end
  bar:HookScript("OnHide", stop)
  bar.Track.Thumb:HookScript("OnHide", stop)
  return bar
end

-- Windows ------------------------------------------------------------------------------------------------------------
-- Blizzard's frames, without its panel manager, which refuses addons in combat (ui-style.md Rules 1 and 6): a plain Show and
-- Hide, Escape through UISpecialFrames, and the title band alone to drag them by.
-- For a client without a frame's template: the classic dialog box (its files as in TankWindow's makeWindow), with what our
-- windows use of the two templates.
local DIALOG_FILL = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark"
local function classicFrame(name)
  local f = Kit.Make("Frame", name, UIParent, "BackdropTemplate")
  if f then
    f:SetBackdrop({ bgFile = DIALOG_FILL, edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
      tile = true, tileSize = 32, edgeSize = 24, insets = { left = 6, right = 6, top = 6, bottom = 6 } })
  else
    f = CreateFrame("Frame", name, UIParent)
    f.Fill = f:CreateTexture(nil, "BACKGROUND")
    f.Fill:SetAllPoints(f)
    f.Fill:SetTexture(DIALOG_FILL)
  end
  -- The title's band, as far down as TankWindow's own classic box has its title.
  f.TitleContainer = CreateFrame("Frame", nil, f)
  f.TitleContainer:SetHeight(20)
  f.TitleContainer:SetPoint("TOPLEFT", 30, -7)
  f.TitleContainer:SetPoint("TOPRIGHT", -30, -7)
  local text = f.TitleContainer:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  text:SetPoint("CENTER")
  function f:GetTitleText() return text end
  function f:SetTitle(title) text:SetText(title) end
  function f:SetPortraitToAsset() end -- the box has no place for one
  return f
end

-- The red X (SharedUIPanelTemplates.xml:134-140) at the size and place Forever gives its own (Camelot/
-- SharedUIPanelTemplates.lua:1-5), or the older one's files.
local MINIMIZE = "Interface\\Buttons\\UI-Panel-MinimizeButton-"
local function closeButton(f)
  local close = Kit.Make("Button", nil, f, "UIPanelCloseButtonNoScripts")
  if not close then
    close = CreateFrame("Button", nil, f)
    close:SetNormalTexture(MINIMIZE .. "Up")
    close:SetPushedTexture(MINIMIZE .. "Down")
    close:SetHighlightTexture(MINIMIZE .. "Highlight", "ADD")
    close:SetFrameLevel(f.TitleContainer:GetFrameLevel()) -- 510 in both templates, as the red X's own: over the border's 500
  end
  close:SetSize(28, 28)
  close:SetPoint("TOPRIGHT", 0, 3)
  return close
end

-- After each move the frame is told to stay out of the client's layout cache, as TankWindow's is.
local function letGo(f)
  f:StopMovingOrSizing()
  f:SetUserPlaced(false)
end

-- Runs fn(shown) when f is opened or closed, by us or by the client (Escape). Its OnShow and OnHide follow visibility instead:
-- they also run when a movie or Alt-Z hides the whole interface, and f stays open (TankWindow.lua's Create has the sources).
local function onOpenOrClose(f, fn)
  local shown = f:IsShown()
  local function check()
    if f:IsShown() == shown then return end
    shown = not shown
    fn(shown)
  end
  for _, method in ipairs({ "Show", "Hide", "SetShown" }) do hooksecurefunc(f, method, check) end
end

-- The title band (ui-style.md section 8, M4): the button over `title`, the frame that holds f's title, that alone moves f.
-- Before a move it asks mayMove(), if there is one, and once after it calls moved(f). A move also ends when f is hidden, or f
-- would hang on the mouse when it opens again: no source says whether a hidden band still hears OnDragStop. For a script of
-- f's own on OnHide, use HookScript. Returns the band.
function Kit.DragBand(f, title, mayMove, moved)
  local moving = false
  local function start()
    moving = not mayMove or mayMove() == true
    return moving
  end
  local function stop()
    local wasMoving = moving
    moving = false
    letGo(f)
    if wasMoving and moved then moved(f) end -- the mouse button may come up long after f was hidden
  end
  local band = Kit.Make("Button", nil, f, "PanelDragBarTemplate") -- it moves its parent (SharedUIPanelTemplates.lua:1538-1610)
  if band then
    band:SetOnDragStartCallback(start) -- a move begins only when it returns something true (:1559-1581)
  else
    band = CreateFrame("Button", nil, f)
    band:RegisterForDrag("LeftButton")
    band:SetScript("OnDragStart", function() if start() then f:StartMoving() end end)
  end
  band:SetAllPoints(title)
  band:HookScript("OnDragStop", stop)
  f:HookScript("OnHide", function() if moving then stop() end end)
  return band
end

-- Where the player left each window by its title band (docs/design/ui-style.md Rule 6), as settings.places keeps it (Core/
-- SavedData.lua): the anchor to the screen that the client gives a frame it has moved (Edit Mode reads it so too: UI/
-- Blizzard_EditMode/Shared/EditModeManager.lua:321-325), in whole numbers. The session keeps it as well, for beside a newer
-- addon's save nothing is written.
local left = {} -- window name -> place

local function savedPlaces()
  local settings = ourSettings()
  return settings and settings.places
end

local function remember(f, name)
  local point, _, relativePoint, x, y = f:GetPoint(1)
  if not point then return end -- it "may return nothing" (ForeverAPI d7ba56e, docs/widgets/Frame.md:83)
  local place = { point = point, relativePoint = relativePoint, x = math.floor(x + 0.5), y = math.floor(y + 0.5) }
  local places = savedPlaces()
  left[name] = place
  if places and not ns.readOnly and ns.SavedData.IsPlace(name, place) then places[name] = place end
end

-- At each opening, in place of any that the window has just taken by itself, such as the one beside the tank. A window that the
-- player never moved stays as it is. A place that is off the screen since the resolution changed is the client's to mend, for
-- every window here is clamped to the screen. The saved one stays as it was, for when the old resolution comes back.
local function putBack(f, name)
  local places = savedPlaces()
  local place = left[name] or places and places[name]
  if not place then return end
  f:ClearAllPoints()
  f:SetPoint(place.point, UIParent, place.relativePoint, place.x, place.y)
end

-- Where a window that goes with the tank opens, and moves with it: at that edge of the tank window, or beyond the one that stands
-- there, so that neither hides the other. Two share the left edge, the list of residents and the trip panel. Where the screen has no
-- room for both, the client pushes the second back over a part of the first, whose other part still shows. Returns false, and
-- leaves f without a place, while the tank is closed or is the Watch view.
local docked = {} -- window -> the edge of the tank it was given
function Kit.Dock(f, side)
  local tank, away = ns.TankWindow.frame, TUNABLE.dockGap
  f:ClearAllPoints()
  docked[f] = nil
  if not tank or not tank:IsShown() or ns.TankWindow:IsWatching() then return false end
  for other, edge in pairs(docked) do
    -- Not one that the player has dragged away: its anchor is to the screen then (remember, above).
    if edge == side and other:IsShown() and select(2, other:GetPoint(1)) == tank then
      away = away + other:GetWidth() + TUNABLE.dockGap
    end
  end
  if away == TUNABLE.dockGap then docked[f] = side end
  if side == "LEFT" then
    f:SetPoint("TOPRIGHT", tank, "TOPLEFT", -away, 0)
  else
    f:SetPoint("TOPLEFT", tank, "TOPRIGHT", away, 0)
  end
  return true
end

local function makeWindow(template, hasClose, opens, closes, name, title, w, h)
  local f = Kit.Make("Frame", name, UIParent, template)
  if not f then f, hasClose = classicFrame(name), false end
  if not hasClose then f.CloseButton = closeButton(f) end
  f.CloseButton:SetScript("OnClick", function() f:Hide() end)
  f:SetTitle(title)
  f:SetSize(w, h)
  f:ClearAllPoints()
  f:SetPoint("CENTER")
  f:SetToplevel(true)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:EnableMouse(true)
  Kit.DragBand(f, f.TitleContainer, nil, function() remember(f, name) end)
  f:Hide()
  onOpenOrClose(f, function(shown)
    if shown then putBack(f, name) end
    Kit.Sound(shown and opens or closes)
  end)
  table.insert(UISpecialFrames, name) -- Escape closes it (UIParentPanelManager.lua:21-27)
  return f
end

-- A flat panel (ui-style.md row 2) and a window with a portrait, a fileID (row 1). name is the frame's global name, so each
-- is made once, and Core/SavedData.lua has to know it to save the window's place. Both come hidden, in the middle of the screen;
-- Show and Hide open and close them. A place that you give one holds until the player drags it: from then on it opens where he
-- left it. f:SetTitle(text), f:SetPortraitToAsset(fileID) on a window, f.CloseButton, f.TitleContainer. For a script of your own
-- on OnHide, use HookScript: the title band has one there.
function Kit.Panel(name, title, w, h)
  return makeWindow("DefaultPanelFlatTemplate", false, 850, 851, name, title, w, h)
end

function Kit.Window(name, title, portrait, w, h)
  local f = makeWindow("PortraitFrameTemplate", true, 839, 840, name, title, w, h)
  f:SetPortraitToAsset(Kit.Picture(portrait))
  return f
end
