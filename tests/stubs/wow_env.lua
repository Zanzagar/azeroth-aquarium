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
  env.CreateColor = function(r, g, b, a) return { r = r, g = g, b = b, a = a } end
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
    while w do if not w.__shown then return false end w = w.__parent end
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
  function impl.CreateFontString(self, name) return newWidget("FontString", name, self) end
  function impl.CreateLine(self, name) return newWidget("Line", name, self) end
  function impl.CreateAnimationGroup(self, name) return newWidget("AnimationGroup", name, self) end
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
      error(("%s:%s is not a method the Forever client's %s widget has"):format(wtype, tostring(k), wtype), 2)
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
  api("UnitGUID", function(unit) if unit == "player" then return ctl.playerGUID end end)
  api("IsSwimming", function() return false end)
  api("GetInventoryItemID", function(_, slot) return ctl.equip[slot] end)
  api("GetWeaponEnchantInfo", function() return unpack(ctl.lure) end)
  ctl.spellNameCalls = {}
  api("C_Spell.GetSpellName", function(id) ctl.spellNameCalls[#ctl.spellNameCalls + 1] = id; return ctl.spells[id] end)
  -- ForeverAPI d7ba56e docs/systems/DateAndTime.md:71-73. Twelve hours is only a number to start from; like ctl.serverTime
  -- it stands still until a test sets it.
  ctl.untilReset = 43200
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
    if it and it.info and it.cached ~= false then return unpack(it.info, 1, 17) end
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
