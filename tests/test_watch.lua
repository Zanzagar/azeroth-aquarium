-- W1 slice 3, "watchview" (docs/design/owner-forks.md#decided-afk-choice-2026-12-07; docs/design/asap-plan.md sections
-- 2.2, 2.4 and 2.5; docs/design/ui-style.md row 36; docs/design/idle-progression.md section 2.1): the Settings category
-- with "When AFK" and "Sounds", the Watch view opened by hand, its lantern, and the "Paused while away" line, driven
-- through the stub client. Stub-verified only: how the view looks and layers in the client (GDD probe P35) is
-- client-verified only by the owner.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local FRAME = "AzerothAquariumTankFrame"
-- ui-style.md row 1 and row 36: SOUNDKIT.IG_CHARACTER_INFO_OPEN and _CLOSE
-- (UI/Blizzard_SharedXML/Mainline/SoundKitConstants.lua:36-37), behind the one Sounds setting (Rule 5).
local OPEN, CLOSE = 839, 840
-- SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON (SoundKitConstants.lua:48): UIButtonMixin:OnClick plays it on every click,
-- with no mute (UI/Blizzard_SharedXML/Shared/Button/UIButtonTemplate.lua:12-18).
local TEMPLATE_CLICK = 856
local LANTERN_ICON = 134249 -- INV_Misc_Lantern_01 (ui-style.md row 36; docs/research/wow-assets.md:340)

-- A fake of the client's Settings API, written from its own source (UI/Blizzard_Settings_Shared/, Forever @ d9c22e3).
-- ctl.api cannot check these names (the dump lists Settings as an open table), so this fake is the only check: it takes
-- each function's own argument order and types, and acts as the client's code does.
--   Settings.RegisterVerticalLayoutCategory(name) -> category, layout (Blizzard_Settings.lua:154-156)
--   Settings.RegisterAddOnSetting(category, variable, variableKey, variableTbl, variableType, name, defaultValue)
--     -> setting (:174-176). AddOnSettingMixin:Init (Blizzard_Setting.lua:413-445) asserts the table and writes the
--     default into variableTbl[variableKey] when that is nil (:399-403), before it returns.
--   setting:SetValue(v) writes the table, then calls each callback (SettingMixin:SetValue and ApplyValue,
--     Blizzard_Setting.lua:100-137; it refuses a value of another type, :55-59); setting:SetValueChangedCallback(cb)
--     calls cb(setting, value) (:265-269).
--   Settings.CreateControlTextContainer() and container:Add(value, label, tooltip) (Blizzard_Settings.lua:236-261).
--   Settings.CreateDropdown(category, setting, options, tooltip) and Settings.CreateCheckbox(category, setting, tooltip)
--     add a control to the category's list, in order (:381-384, 388-390, 410-414; a checkbox needs a boolean setting,
--     :365-366).
--   Settings.RegisterAddOnCategory(category) (:134-138). Settings.VarType (:11-16).
local function fakeSettings(ctl)
  local S = { categories = {}, addOnCategories = {}, byKey = {}, calls = 0 }
  ctl.settings = S
  local function api(name, fn)
    ctl.api("Settings." .. name, function(...)
      S.calls = S.calls + 1
      return fn(...)
    end)
  end
  local function isCategory(c) return type(c) == "table" and c.isCategory == true end
  api("RegisterVerticalLayoutCategory", function(name)
    assert(type(name) == "string", "RegisterVerticalLayoutCategory: name must be a string")
    local category = { isCategory = true, name = name, controls = {} }
    S.categories[#S.categories + 1] = category
    return category, { layoutOf = category }
  end)
  api("RegisterAddOnSetting", function(category, variable, variableKey, variableTbl, variableType, name, defaultValue)
    assert(isCategory(category), "RegisterAddOnSetting: argument 1 must be a category")
    assert(type(variable) == "string", "RegisterAddOnSetting: variable must be a string")
    assert(variableKey ~= nil, "RegisterAddOnSetting: variableKey is required")
    assert(type(variableTbl) == "table", "'variableTbl' argument must be a table.")
    assert(variableType == "string" or variableType == "boolean" or variableType == "number",
      "RegisterAddOnSetting: variableType must be one of Settings.VarType")
    assert(type(name) == "string", "RegisterAddOnSetting: name must be a string")
    assert(type(defaultValue) == variableType, "RegisterAddOnSetting: defaultValue must be of variableType")
    if variableTbl[variableKey] == nil then variableTbl[variableKey] = defaultValue end
    local setting = { category = category, variable = variable, key = variableKey, tbl = variableTbl,
      type = variableType, name = name, default = defaultValue, callbacks = {} }
    function setting.GetValue(self) return self.tbl[self.key] end
    function setting.GetVariableType(self) return self.type end
    function setting.GetDefaultValue(self) return self.default end
    function setting.SetValue(self, v)
      if self.tbl[self.key] ~= v then
        assert(type(v) == self.type, ("SetValue '%s' requires '%s' type"):format(self.name, self.type))
        self.tbl[self.key] = v
      end
      for _, cb in ipairs(self.callbacks) do cb(self, v) end
    end
    function setting.SetValueChangedCallback(self, cb) self.callbacks[#self.callbacks + 1] = cb end
    S.byKey[variableKey] = setting
    return setting
  end)
  api("CreateControlTextContainer", function()
    local data = {}
    return {
      Add = function(_, value, label, tooltip)
        local entry = { text = label, label = label, tooltip = tooltip, value = value }
        data[#data + 1] = entry
        return entry
      end,
      GetData = function() return data end,
    }
  end)
  local function control(kind, category, setting, extra)
    assert(isCategory(category), kind .. ": argument 1 must be a category")
    assert(type(setting) == "table" and setting.category == category, kind .. ": a setting of this category")
    extra.kind, extra.setting = kind, setting
    category.controls[#category.controls + 1] = extra
    setting.control = extra
    return extra
  end
  api("CreateDropdown", function(category, setting, options, tooltip)
    assert(options ~= nil, "CreateDropdown: options are required")
    return control("dropdown", category, setting, { options = options, tooltip = tooltip })
  end)
  api("CreateCheckbox", function(category, setting, tooltip)
    assert(type(setting) == "table" and setting.type == "boolean", "CreateCheckbox: a boolean setting")
    return control("checkbox", category, setting, { tooltip = tooltip })
  end)
  api("RegisterAddOnCategory", function(category)
    assert(isCategory(category), "RegisterAddOnCategory: argument 1 must be a category")
    S.addOnCategories[#S.addOnCategories + 1] = category
  end)
  rawget(ctl.env, "Settings").VarType = { Boolean = "boolean", String = "string", Number = "number" }
end

-- The stub records each anchor as SetPoint got it (tests/stubs/wow_env.lua, impl.SetPoint) but answers GetPoint with
-- nothing. The client's GetPoint(anchorIndex) returns point, relativeTo, relativePoint, offsetX, offsetY (ForeverAPI
-- docs/widgets/Frame.md:83), so this model, installed on the tank window only, reads back what SetPoint recorded.
local function modelGetPoint(frame)
  rawset(frame, "GetPoint", function(self, i)
    local p = self.__points[i]
    if p then return unpack(p, 1, 5) end
  end)
end

-- CloseSpecialWindows: the client's CloseAllWindows ends by hiding every shown frame named in UISpecialFrames
-- (UI/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:1106-1116,1168,1175-1183).
local function closeSpecialWindows(env)
  for _, name in pairs(env.UISpecialFrames) do
    local frame = env[name]
    if frame and frame:IsShown() then frame:Hide() end
  end
end

-- The client runs a frame's OnShow and OnHide as the frame's visibility changes, through its own Show and Hide or its
-- parent's: "If the top-level parent is hidden (Alt-Z), OnHide is called, but self:IsShown() is still true"
-- (UI/Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.lua:119). [I] So a frame hidden while it is already invisible
-- gets no OnHide. The stub runs them on the frame's own Show and Hide, visible or not (tests/stubs/wow_env.lua, impl.Show
-- and impl.Hide). This model gives the tank window f and UIParent, its only ancestor, the client's rule, beneath
-- whatever the addon hooks on f.
-- As UIParent shows again, its own OnShow closes every window (UI/Blizzard_UIParent/UIParent.lua:5-7;
-- UI/Blizzard_Game/Shared/Game.lua:91-93). Whether f is visible again by then is not known here, so order says.
local ORDERS = { "the window is visible again first", "UIParent's OnShow runs first" }
local function modelVisibility(env, f, order)
  local ui = env.UIParent
  local uiVisible, visible = true, true -- a new frame is shown, and so is UIParent
  local function settle()
    local now = uiVisible and rawget(f, "__shown")
    if now == visible then return end
    visible = now
    local script = f:GetScript(now and "OnShow" or "OnHide")
    if script then script(f) end
  end
  local function set(shown) rawset(f, "__shown", shown); settle() end
  rawset(f, "IsVisible", function() return visible end)
  rawset(f, "Show", function() set(true) end)
  rawset(f, "Hide", function() set(false) end)
  rawset(f, "SetShown", function(_, shown) set(shown == true) end)
  rawset(ui, "Hide", function() rawset(ui, "__shown", false); uiVisible = false; settle() end)
  rawset(ui, "Show", function()
    if rawget(ui, "__shown") then return end
    rawset(ui, "__shown", true)
    if order == ORDERS[2] then closeSpecialWindows(env) end
    uiVisible = true
    settle()
    if order ~= ORDERS[2] then closeSpecialWindows(env) end
  end)
end

-- A logged-in client. opts.account and opts.char are the saved variables (by default a schema-4 account save with Pause
-- and Sounds on); opts.settings = false leaves the Settings API out; opts.stubs(ctl, st) adds stubs before the addon
-- loads; opts.account = false is a first login; opts.visibility, one of ORDERS, gives the tank window the client's
-- visibility rules (modelVisibility). st holds what the client reports: the AFK flag, combat, instances, and whether the
-- player controls his character or rides a flight path. Every PlaySound call lands in ctl.sounds, every CreateFrame call
-- in `made`, and every font string made on the window itself in `fonts`.
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  ctl.env = env
  local made, fonts = {}, {}
  local create = env.CreateFrame
  env.CreateFrame = function(ftype, name, parent, template, ...)
    for t in tostring(template or ""):gmatch("[^,%s]+") do
      if ctl.lacks and ctl.lacks[t] then error(("CreateFrame: the client has no template %q"):format(t), 2) end
    end
    local frame = create(ftype, name, parent, template, ...)
    made[#made + 1] = { ftype = ftype, name = name, parent = parent, template = template, frame = frame }
    if name == FRAME then
      local makeFont = frame.CreateFontString
      rawset(frame, "CreateFontString", function(self, fname, layer, ftemplate, ...)
        local region = makeFont(self, fname, layer, ftemplate, ...)
        fonts[#fonts + 1] = { layer = layer, template = ftemplate, region = region }
        return region
      end)
      if opts.visibility then modelVisibility(env, frame, opts.visibility) end
    end
    return frame
  end
  local st = { afk = false, combat = false, instance = false, control = true, taxi = false }
  ctl.sounds = {}
  ctl.api("PlaySound", function(kit) ctl.sounds[#ctl.sounds + 1] = kit; return true end)
  ctl.api("UnitIsAFK", function(unit) if unit == "player" then return st.afk end return false end)
  -- InCombatLockdown is undocumented (ForeverAPI docs/globals-undocumented.md:962); IsInInstance() -> bool, string
  -- (docs/systems/Instance.md:135-142).
  ctl.api("InCombatLockdown", function() return st.combat end)
  ctl.api("IsInInstance", function() return st.instance, st.instance and "party" or "none" end)
  -- HasFullControl() -> bool (docs/systems/PlayerScript.md:1259-1266); UnitOnTaxi(unit) -> bool, as the client's own
  -- GameEvent.HandlePlayerControlLost reads it (UI/Blizzard_Game/Shared/EventImplementation.lua:169).
  ctl.api("HasFullControl", function() return st.control end)
  -- UnitIsDead(unit) -> bool (ForeverAPI d7ba56e docs/systems/Unit.md:1440).
  ctl.api("UnitIsDead", function(unit) return unit == "player" and st.dead == true end)
  -- Model the movie's UIParent hide/show inside its own scripts (UI/Blizzard_FrameXML/MovieFrame.lua:59-75).
  env.MovieFrame = env.CreateFrame("Frame")
  env.MovieFrame:Hide()
  env.MovieFrame:SetScript("OnShow", function(f)
    f.topLevelParentShown = env.UIParent:IsShown()
    env.UIParent:Hide()
  end)
  env.MovieFrame:SetScript("OnHide", function(f) if f.topLevelParentShown then env.UIParent:Show() end end)
  ctl.api("UnitOnTaxi", function(unit) return unit == "player" and st.taxi end)
  -- EventRegistry callbacks (ForeverAPI dump EventRegistry, Blizzard_RuneforgeFrame.lua:70-71).
  local callbacks = {}
  env.EventRegistry = {
    RegisterCallback = function(_, event, fn, owner) callbacks[event] = function() fn(owner) end end,
    TriggerEvent = function(_, event) if callbacks[event] then callbacks[event]() end end,
  }
  if opts.settings ~= false then fakeSettings(ctl) end
  if opts.stubs then opts.stubs(ctl, st) end
  local account = opts.account
  if account == nil then account = { schema = 4, settings = { afk = "pause", sound = true } } end
  if account == false then account = nil end -- a first login: no save yet
  local ns = W.boot(env, { AzerothAquariumDB = account, AzerothAquariumCharDB = opts.char })
  local frame = env[FRAME]
  if frame then modelGetPoint(frame) end
  return { env = env, ctl = ctl, ns = ns, st = st, made = made, fonts = fonts, win = ns.TankWindow, frame = frame }
end

-- A client that lacks these templates: C_XMLUtil.GetTemplateInfo answers nothing for them (it "may return nothing":
-- ForeverAPI docs/systems/XMLUtil.md:14-17) and CreateFrame refuses them. It answers for every other name, and counts
-- the questions in ctl.templateAsks.
local function lacking(...)
  local names = { ... }
  return function(ctl)
    ctl.lacks, ctl.templateAsks = {}, {}
    for _, n in ipairs(names) do ctl.lacks[n] = true end
    ctl.api("C_XMLUtil.GetTemplateInfo", function(name)
      ctl.templateAsks[name] = (ctl.templateAsks[name] or 0) + 1
      if not ctl.lacks[name] then return { type = "Frame", width = 0, height = 0, keyValues = {}, sourceLocation = "" } end
    end)
  end
end

-- How many times the stub recorded a call of method on widget.
local function calls(widget, method)
  local n = 0
  for _, call in ipairs(widget.__calls) do if call[1] == method then n = n + 1 end end
  return n
end

-- The resize grip: the window's own button made with no template (the title band is a PanelDragBarTemplate, the lantern a
-- SquareIconButtonTemplate).
local function grip(c)
  for _, m in ipairs(c.made) do
    if m.ftype == "Button" and m.parent == c.frame and m.template == nil then return m.frame end
  end
end

-- The arguments of the last recorded call of method on widget.
local function lastCall(widget, method)
  for i = #widget.__calls, 1, -1 do
    if widget.__calls[i][1] == method then return { select(2, unpack(widget.__calls[i])) } end
  end
end

-- Whether region's anchors make its rect exactly target's: SetAllPoints(target), or its TOPLEFT and BOTTOMRIGHT on
-- target's own corners with no offset. (The stub records anchors and computes no layout.)
local function fills(region, target)
  local points = region.__points
  if #points == 1 then return points[1][1] == "ALL" and points[1][2] == target end
  if #points ~= 2 then return false end
  local corners = {}
  for _, p in ipairs(points) do
    local point, rel, relPoint, x, y = p[1], p[2], p[3], p[4], p[5]
    if rel ~= target or (relPoint or point) ~= point or (x or 0) ~= 0 or (y or 0) ~= 0 then return false end
    corners[point] = true
  end
  return corners.TOPLEFT == true and corners.BOTTOMRIGHT == true
end

-- What leaving the view must give back (asap-plan.md section 2.4): the window's anchors, size, strata and shown state.
local function placement(frame)
  local points = {}
  for i, p in ipairs(frame.__points) do
    local copy = {}
    for k, v in pairs(p) do copy[k] = v end
    points[i] = copy
  end
  return { points = points, w = frame:GetWidth(), h = frame:GetHeight(), strata = frame:GetFrameStrata(),
    shown = frame:IsShown() }
end

T.describe("Options: the Azeroth Aquarium settings category (ui-style.md row 27; asap-plan.md section 2.2)", function()
  T.it("registers one vertical-layout category with a When AFK dropdown and a Sounds checkbox on the account's settings", function()
    local c = client()
    local S = c.ctl.settings
    T.eq(#S.categories, 1, "one category")
    local category = S.categories[1]
    T.eq(category.name, "Azeroth Aquarium")
    T.eq(#S.addOnCategories, 1, "registered once as an AddOns category")
    T.eq(S.addOnCategories[1], category)
    local afk, sound = S.byKey.afk, S.byKey.sound
    T.truthy(afk and sound, "both settings registered")
    local saved = c.env.AzerothAquariumDB.settings
    T.eq(afk.tbl, saved, "When AFK lives in the account's own settings table")
    T.eq(afk.category, category)
    T.eq(afk.type, "string")
    T.eq(afk.name, "When AFK")
    T.eq(afk.default, "pause")
    T.eq(sound.tbl, saved, "Sounds lives there too")
    T.eq(sound.type, "boolean")
    T.eq(sound.name, "Sounds")
    T.eq(sound.default, true)
    T.truthy(afk.variable ~= sound.variable, "each setting has its own variable")
    T.truthy(afk.variable:find("^AzerothAquarium") and sound.variable:find("^AzerothAquarium"),
      "variables carry the addon's name (Blizzard_Setting.lua:391-392)")
    T.eq(#category.controls, 4, "with Toasts and banners and Fishing row: this fake has no RegisterProxySetting (tests/test_options.lua)")
    T.eq(category.controls[1], afk.control, "When AFK first")
    T.eq(afk.control.kind, "dropdown")
    T.eq(category.controls[2], sound.control, "then Sounds")
    T.eq(sound.control.kind, "checkbox")
    T.eq(#c.ctl.errors, 0)
  end)
end)

T.describe("Options: When AFK and Sounds write the account's settings", function()
  T.it("offers Pause the tank and Keep watch, each with a tooltip saying what it does", function()
    local c = client()
    local dropdown = c.ctl.settings.byKey.afk.control
    T.truthy(type(dropdown.tooltip) == "string" and dropdown.tooltip ~= "", "the setting's own tooltip")
    local options = dropdown.options()
    T.eq(#options, 2)
    T.eq(options[1].value, "pause")
    T.eq(options[1].label, "Pause the tank")
    T.eq(options[2].value, "watch")
    T.eq(options[2].label, "Keep watch")
    T.truthy(options[1].tooltip:find("pauses"), "Pause says the tank pauses: " .. tostring(options[1].tooltip))
    T.truthy(options[2].tooltip:find("Watch view"), "Keep watch names the view it opens: " .. tostring(options[2].tooltip))
  end)

  T.it("choosing Keep watch saves it account-wide and Sim/Away takes it; choosing Pause takes it back", function()
    local c = client()
    local afk = c.ctl.settings.byKey.afk
    T.eq(c.ns.Away.Choice(), "pause")
    afk:SetValue("watch") -- the player picks Keep watch in the panel
    T.eq(c.env.AzerothAquariumDB.settings.afk, "watch")
    -- After login ns.Away.Choice() is the running machine's choice, which only ns.Away.SetChoice changes.
    T.eq(c.ns.Away.Choice(), "watch", "Sim/Away's choice, not only the save")
    afk:SetValue("pause")
    T.eq(c.env.AzerothAquariumDB.settings.afk, "pause")
    T.eq(c.ns.Away.Choice(), "pause")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("unticking Sounds saves it and silences the window; ticking it brings the sounds back", function()
    local c = client()
    local sound = c.ctl.settings.byKey.sound
    sound:SetValue(false)
    T.eq(c.env.AzerothAquariumDB.settings.sound, false)
    c.ctl.slash("")
    c.ctl.slash("")
    T.deepEq(c.ctl.sounds, {}, "Sounds off")
    sound:SetValue(true)
    c.ctl.slash("")
    T.deepEq(c.ctl.sounds, { OPEN }, "Sounds on again")
  end)

  T.it("registers the defaults, Pause and Sounds on, for a first login", function()
    local c = client({ account = false })
    local saved = c.env.AzerothAquariumDB.settings
    T.eq(saved.afk, "pause")
    T.eq(saved.sound, true)
    T.eq(c.ctl.settings.byKey.afk.tbl, saved, "on the new save's own table")
    T.eq(c.ns.Away.Choice(), "pause")
  end)

  -- Running repair only during migration loses the category on a damaged current save.
  T.it("restores both controls on a schema-5 account whose settings are not a table", function()
    for _, bad in ipairs({ false, true, "broken", 1 }) do
      local c = client({ account = { schema = 5, settings = bad } })
      local panel = c.ctl.settings
      T.eq(#panel.addOnCategories, 1)
      T.eq(panel.byKey.afk:GetValue(), "pause")
      T.eq(panel.byKey.sound:GetValue(), true)
      panel.byKey.afk:SetValue("watch")
      panel.byKey.sound:SetValue(false)
      T.deepEq(c.env.AzerothAquariumDB.settings,
        { afk = "watch", sound = false, verbosity = 1, popups = true, line = true, feats = "all", goals = false, keep = { mode = "rule" }, places = {} })
    end
  end)

  -- Replacing the entire table to fix one field would reset preferences and drop other keys.
  T.it("repairs only invalid settings before registering the controls of a schema-5 account", function()
    for _, case in ipairs({
      { { afk = "bad", sound = false, extra = 7 }, "pause", false },
      { { afk = "watch", sound = 1, extra = 7 }, "watch", true },
    }) do
      local c = client({ account = { schema = 5, settings = case[1] } })
      T.eq(c.ctl.settings.byKey.afk:GetValue(), case[2])
      T.eq(c.ctl.settings.byKey.sound:GetValue(), case[3])
      T.eq(c.env.AzerothAquariumDB.settings.extra, 7)
    end
  end)

  T.it("keeps a saved Keep watch and Sounds off", function()
    local c = client({ account = { schema = 4, settings = { afk = "watch", sound = false } } })
    T.eq(c.ctl.settings.byKey.afk:GetValue(), "watch")
    T.eq(c.ctl.settings.byKey.sound:GetValue(), false)
    T.eq(c.ns.Away.Choice(), "watch")
  end)
end)

T.describe("Options: when nothing is registered", function()
  T.it("makes no Settings call while the save is a newer version's (read-only)", function()
    local future = { schema = 99, settings = { afk = "watch" } }
    local c = client({ account = future })
    T.truthy(c.ns.readOnly)
    T.eq(c.ctl.settings.calls, 0, "not one call: registering would write a default into the newer save")
    T.eq(c.env.AzerothAquariumDB.settings.sound, nil, "no default written")
    T.eq(#c.ctl.errors, 0)
  end)

  -- Repairing either original save before checking both schemas breaks read-only mode.
  T.it("leaves damaged settings untouched if either save is newer", function()
    for _, versions in ipairs({ { 4, 99 }, { 99, 1 } }) do
      local c = client({ account = { schema = versions[1], settings = false }, char = { schema = versions[2] } })
      T.eq(c.ctl.settings.calls, 0)
      T.deepEq(c.env.AzerothAquariumDB, { schema = versions[1], settings = false })
      T.deepEq(c.env.AzerothAquariumCharDB, { schema = versions[2] })
    end
  end)

  T.it("boots without the Settings API, as older test boots do", function()
    local c = client({ settings = false })
    T.eq(c.ns.db.capture.meta.modules.OnAddonLoaded.Options, "ok")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("registers nothing at all unless every part of the Settings API is there", function()
    for _, missing in ipairs({ "RegisterVerticalLayoutCategory", "RegisterAddOnSetting", "CreateControlTextContainer",
      "CreateDropdown", "CreateCheckbox", "RegisterAddOnCategory", "VarType" }) do
      local c = client({ stubs = function(ctl) rawget(ctl.env, "Settings")[missing] = nil end })
      T.eq(c.ctl.settings.calls, 0, "without Settings." .. missing)
      T.eq(c.ns.db.capture.meta.modules.OnAddonLoaded.Options, "ok", "without Settings." .. missing)
    end
  end)
end)

-- The client's Escape key, with the UI shown: CloseAllWindows (UIParentPanelManager.lua:1190).
local pressEscape = closeSpecialWindows

-- The client runs a button's OnClick script when it is clicked.
local function click(button) button:GetScript("OnClick")(button, "LeftButton", false) end

-- The window open at a place, size and strata of its own (as a drag, or another addon, might leave it). Returns its
-- placement then.
local function openElsewhere(c)
  c.frame:ClearAllPoints()
  c.frame:SetPoint("TOPLEFT", c.env.UIParent, "TOPLEFT", 120, -80)
  c.frame:SetSize(700, 450)
  c.frame:SetFrameStrata("LOW")
  c.ctl.slash("")
  return placement(c.frame)
end

T.describe("The Watch view (ui-style.md row 36; asap-plan.md section 2.4)", function()
  T.it("/aquarium watch opens it: the window fills UIParent at strata HIGH, never takes the keyboard, Escape still reaches it", function()
    local c = client()
    T.eq(c.frame:IsShown(), false)
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), true)
    T.eq(c.frame:IsShown(), true)
    T.truthy(fills(c.frame, c.env.UIParent), "the window fills UIParent, inside its own chrome")
    -- Blizzard's popups take the DIALOG strata (UI/Blizzard_StaticPopup/StaticPopup.lua:908-910), above HIGH.
    T.eq(c.frame:GetFrameStrata(), "HIGH")
    T.eq(calls(c.frame, "EnableKeyboard"), 0, "EnableKeyboard is never called")
    T.falsy(c.frame:IsKeyboardEnabled())
    T.eq(c.frame:GetScript("OnKeyDown"), nil)
    T.truthy(c.env.tContains(c.env.UISpecialFrames, FRAME), "still in UISpecialFrames")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("/aquarium watch again closes it and gives back exactly the window's anchors, size, strata and shown state", function()
    local c = client({ char = { schema = 2, ui = { tank = { w = 600, h = 400, x = 10, y = -20 } } } })
    local hidden = placement(c.frame)
    T.deepEq(hidden, { points = { { "CENTER", c.env.UIParent, "CENTER", 10, -20 } }, w = 600, h = 400,
      strata = "MEDIUM", shown = false }, "the saved layout, hidden")
    c.ctl.slash("watch")
    c.frame:SetSize(1920, 1080) -- the size the client gives a window that fills UIParent (the stub computes none)
    c.ctl.slash("watch")
    T.eq(c.win:IsWatching(), false)
    T.deepEq(placement(c.frame), hidden, "a window that was hidden")
    -- Open, somewhere else (where a drag would leave it), at another size.
    c.frame:ClearAllPoints()
    c.frame:SetPoint("TOPLEFT", c.env.UIParent, "TOPLEFT", 120, -80)
    c.frame:SetSize(700, 450)
    c.ctl.slash("")
    local open = placement(c.frame)
    T.eq(open.shown, true)
    c.ctl.slash("watch")
    T.truthy(fills(c.frame, c.env.UIParent))
    c.frame:SetSize(1920, 1080)
    c.ctl.slash("watch")
    T.deepEq(placement(c.frame), open, "a window that was open")
    T.eq(#c.ctl.errors, 0)
  end)
end)

-- The Alt-Z key, TOGGLEUI (UI/Blizzard_FrameXML/Bindings_Camelot.xml:1310-1317): CloseAllWindows first, then the UI hides;
-- pressed again, the UI shows.
local function altZ(c)
  if c.env.UIParent:IsShown() then
    closeSpecialWindows(c.env)
    c.env.UIParent:Hide()
  else
    c.env.UIParent:Show()
  end
end

-- The Escape key, whatever the UI's state (ToggleGameMenu: UI/Blizzard_GameMenuEsc/Blizzard_GameMenuEsc.lua:109-113)
-- tries handlers by priority (:6-61). With the UI hidden, a Framework handler (priority 6) shows it and takes the key
-- (UI/Blizzard_Game/Shared/Game.lua:29-37), before CloseAllWindows (priority 9: UIParentPanelManager.lua:1190).
local function escapeKey(c)
  if not c.env.UIParent:IsShown() then c.env.UIParent:Show(); return end
  pressEscape(c.env)
end

T.describe("The Watch view and UIParent's visibility", function()
  -- Without a deferred restore the second close sweep hides the tank again and plays 840 twice.
  for _, order in ipairs(ORDERS) do
    T.it("restores the original tank once, after the cinematic (" .. order .. ")", function()
      for _, wasOpen in ipairs({ true, false }) do
        local c = client({ visibility = order })
        local before = wasOpen and openElsewhere(c) or placement(c.frame)
        c.ctl.sounds = {}
        c.ctl.slash("watch")
        c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStarting")
        closeSpecialWindows(c.env)
        c.env.UIParent:Hide()
        c.env.UIParent:Show()
        c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStopped")
        T.deepEq(placement(c.frame), before)
        T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
      end
    end)
  end

  -- A silent restore is still a show, so retry a grip that failed during the close.
  T.it("retries a failed grip when the cinematic returns the tank", function()
    local c = client({ visibility = ORDERS[1] })
    local before = openElsewhere(c)
    c.ctl.sounds = {}
    c.ctl.slash("watch")
    c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStarting")
    local g = grip(c)
    local show = g.Show
    g.Show = function() error("grip failed", 0) end
    T.eq(T.raises(function() closeSpecialWindows(c.env) end), "grip failed")
    g.Show = show
    c.env.UIParent:Hide()
    c.env.UIParent:Show()
    c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStopped")
    T.eq(g:IsShown(), true)
    T.deepEq(placement(c.frame), before)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)

  -- Without the movie check the first stop restores too soon. Without the movie stop hook
  -- the second stop loses the tank. Restoring on both sweeps plays an extra close sound.
  T.it("restores the tank once after a movie overlaps the cinematic", function()
    local c = client({ visibility = ORDERS[1] })
    local before = openElsewhere(c)
    c.ctl.sounds = {}
    c.ctl.slash("watch")
    c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStarting")
    closeSpecialWindows(c.env)
    c.env.UIParent:Hide()
    c.env.MovieFrame:Show()
    c.env.UIParent:Show()
    -- MovieFrame:OnCinematicStopped runs first (MovieFrame.lua:77-83, Shared/CinematicFrame.lua:106).
    c.env.MovieFrame.topLevelParentShown = true
    c.env.UIParent:Hide()
    c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStopped")
    T.eq(c.frame:IsShown(), false)
    c.env.MovieFrame:Hide()
    T.deepEq(placement(c.frame), before)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)

  -- Always showing UIParent on movie exit would close the view through the client's OnShow sweep.
  T.it("a movie that began with the UI hidden leaves it hidden", function()
    local c = client({ visibility = ORDERS[1] })
    c.env.UIParent:Hide()
    c.ctl.slash("watch")
    c.env.MovieFrame:Show()
    c.env.MovieFrame:Hide()
    T.eq(c.env.UIParent:IsShown(), false)
    T.eq(c.win:IsWatching(), true)
  end)

  -- Omitting the movie guard restores on loss of control. UIParent:Show then closes the tank a second time.
  T.it("restores the pre-Watch tank once after loss of control during a movie", function()
    local c = client({ visibility = ORDERS[1] })
    local before = openElsewhere(c)
    c.ctl.sounds = {}
    c.ctl.slash("watch")
    c.env.MovieFrame:Show()
    c.st.control = false
    closeSpecialWindows(c.env) -- GameEvent.HandlePlayerControlLost, as in loseControl below
    c.ctl.fire("PLAYER_CONTROL_LOST")
    c.env.MovieFrame:Hide()
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
    T.deepEq(placement(c.frame), before)
  end)

  -- Checking IsShown before movie deferral leaves the ordinary window shown under the movie.
  -- The final UIParent sweep then hides it and plays the close sound twice.
  T.it("waits for movie exit after a flag clear closes Watch", function()
    local c = client({ visibility = ORDERS[1] })
    local before = openElsewhere(c)
    c.st.afk = true
    c.ctl.fire("PLAYER_FLAGS_CHANGED", "player")
    c.ctl.sounds = {}
    c.ctl.slash("watch")
    c.env.MovieFrame:Show()
    c.st.afk = false
    c.ctl.fire("PLAYER_FLAGS_CHANGED", "player")
    T.eq(c.frame:IsShown(), false)
    c.env.MovieFrame:Hide()
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
    T.deepEq(placement(c.frame), before)
  end)

  -- A game movie hides UIParent, closing nothing, and shows it again (UI/Blizzard_FrameXML/MovieFrame.lua:59-75).
  T.it("stays open, with no sound, while a game movie hides the UI", function()
    local c = client({ visibility = ORDERS[1] })
    c.ctl.slash("watch")
    c.env.MovieFrame:Show()
    T.eq(c.win:IsWatching(), true)
    T.truthy(fills(c.frame, c.env.UIParent))
    T.eq(c.ns.Away.IsIdle(), true, "still up, as far as ns.Away knows")
    T.deepEq(c.ctl.sounds, { OPEN }, "only the view's own open sound")
    c.env.MovieFrame:Hide()
    T.eq(c.win:IsWatching(), false, "the client closes it on movie exit")
  end)

  for _, order in ipairs(ORDERS) do
    T.it("closes as the UI comes back, for the client closes every window then, and the window is back as it was (" .. order .. ")", function()
      for _, wasOpen in ipairs({ false, true }) do
        local c = client({ visibility = order })
        local before = wasOpen and openElsewhere(c) or placement(c.frame)
        c.ctl.slash("watch")
        c.env.UIParent:Hide()
        c.ctl.sounds = {}
        c.env.UIParent:Show()
        local case = wasOpen and "over an open window" or "over a hidden window"
        T.eq(c.win:IsWatching(), false, case)
        T.eq(c.ns.Away.IsIdle(), false, case)
        T.deepEq(placement(c.frame), before, case)
        T.deepEq(c.ctl.sounds, { CLOSE }, case)
        T.eq(#c.ctl.errors, 0)
      end
    end)

    -- Codex pass 1 of slice 3 (minor, reproduced red first): the UI hiding and showing played 840 and 839 again.
    T.it("the window itself plays one open and one close sound while the UI hides and comes back (" .. order .. ")", function()
      local c = client({ visibility = order })
      c.ctl.slash("")
      c.env.UIParent:Hide()
      T.deepEq(c.ctl.sounds, { OPEN }, "nothing as the UI hides")
      c.env.UIParent:Show()
      T.eq(c.frame:IsShown(), false, "the client closed it")
      T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
    end)
  end

  -- Codex pass 3 of slice 3 (minor, accepted): Alt-Z closes windows before it hides the UI, so it closes the view.
  T.it("closes on Alt-Z, as Alt-Z closes windows first: one close sound, and the window back as it was", function()
    local c = client({ visibility = ORDERS[1] })
    local open = openElsewhere(c)
    c.ctl.slash("watch")
    altZ(c)
    T.eq(c.win:IsWatching(), false, "the view closed")
    T.eq(c.ns.Away.IsIdle(), false)
    T.deepEq(placement(c.frame), open, "the window at its own place, under the hidden UI")
    T.deepEq(c.ctl.sounds, { OPEN, OPEN, CLOSE })
    -- Owner, 2026-12-13. Re-showing the restored window in OnClosed would defeat Blizzard's second close.
    altZ(c)
    T.eq(c.frame:IsShown(), false, "the second Alt-Z closes the ordinary window")
    T.deepEq(c.ctl.sounds, { OPEN, OPEN, CLOSE, CLOSE })
  end)

  -- Codex pass 2 of slice 3 (minor, reproduced red first): a close while the UI was hidden played no 840.
  T.it("opens and closes with its sounds while the UI is hidden (key-bound commands after Alt-Z)", function()
    local c = client({ visibility = ORDERS[1] })
    altZ(c)
    c.ctl.slash("watch")
    c.ctl.slash("watch")
    T.eq(c.frame:IsShown(), false)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, "the view over a hidden window")
    c.ctl.sounds = {}
    c.ctl.slash("")
    c.ctl.slash("")
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, "the window itself")
    altZ(c)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, "nothing more when the UI comes back")
  end)

  -- Codex pass 3 of slice 3 read Escape under a hidden UI as hiding an invisible window. Escape shows the UI instead, and
  -- the client closes the view as it comes back.
  T.it("Escape while the UI is hidden shows the UI, and the view closes as it comes back", function()
    for _, order in ipairs(ORDERS) do
      local c = client({ visibility = order })
      altZ(c)
      c.ctl.slash("watch") -- a key-bound /aquarium watch while the UI is hidden
      escapeKey(c)
      T.eq(c.env.UIParent:IsShown(), true, "the UI is back")
      T.eq(c.win:IsWatching(), false, "the view closed: " .. order)
      T.eq(c.ns.Away.IsIdle(), false, order)
      T.eq(c.frame:IsShown(), false, "the window hidden, as it was")
      T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, order)
    end
  end)
end)

-- The player loses control of his character: a fear, a charm or a flight path. The client then closes every window, unless
-- he is on a flight path (GameEvent.HandlePlayerControlLost: UI/Blizzard_Game/Shared/EventImplementation.lua:168-174;
-- UIParentPanelManager.lua:1186-1188), whether or not the UI is hidden. [I] HasFullControl answers false by then.
local function loseControl(c)
  c.st.control = false
  if not c.st.taxi then closeSpecialWindows(c.env) end
  c.ctl.fire("PLAYER_CONTROL_LOST")
end

-- A loading screen, into an instance or out to the world: as it ends the client closes every window
-- (GameEvent.HandlePlayerEnteringWorld: UI/Blizzard_Game/Shared/EventImplementation.lua:306-307). Whether its own frame
-- hears that event before the addon's frames or after them is not known here, so first says.
local FIRSTS = { "the client hears it end first", "the addon hears it end first" }
local function leaveWorld(c) c.ctl.fire("PLAYER_LEAVING_WORLD") end
local function enterWorld(c, instance, first)
  c.st.instance = instance
  if first == FIRSTS[1] then closeSpecialWindows(c.env) end
  c.ctl.fire("PLAYER_ENTERING_WORLD", false, false)
  if first == FIRSTS[2] then closeSpecialWindows(c.env) end
end
local function nextFrame(c) c.ctl.advance(0) end -- the timers due by then run
local function loadingScreen(c, instance, first)
  leaveWorld(c)
  enterWorld(c, instance, first)
  nextFrame(c)
end

T.describe("The Watch view: the client closes every window by itself", function()
  -- Codex pass 3 of slice 3 (major, reproduced red first): hidden while the whole UI is, the window gets no OnHide, so the
  -- view stayed open as far as the addon knew: no window given back, no close sound, and the player idle.
  for _, ui in ipairs({ "hidden", "shown" }) do
    T.it("as the player loses control with the UI " .. ui .. ": the view closes, and the window is back as it was", function()
      for _, wasOpen in ipairs({ false, true }) do
        local c = client({ visibility = ORDERS[1] })
        local before = wasOpen and openElsewhere(c) or placement(c.frame)
        if ui == "hidden" then c.env.UIParent:Hide() end
        c.ctl.sounds = {}
        c.ctl.slash("watch") -- key-bound, while the UI is hidden
        T.eq(c.win:IsWatching(), true)
        c.frame:SetSize(1920, 1080) -- a missing SetSize on client close must leave the wrong size
        loseControl(c)
        local case = wasOpen and "over an open window" or "over a hidden window"
        T.eq(c.win:IsWatching(), false, case)
        T.eq(c.ns.Away.IsIdle(), false, case)
        T.deepEq(placement(c.frame), before, case)
        T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, case)
        T.eq(#c.ctl.errors, 0)
      end
    end)
  end

  -- Codex pass 2 of this fix (major, reproduced red first): closing the view as the loading screen began gave an open
  -- window back too early, so the client closed that too, with a second 840.
  for _, first in ipairs(FIRSTS) do
    T.it("at a loading screen: the view closes, once, and the window is back as it was (" .. first .. ")", function()
      for _, wasOpen in ipairs({ false, true }) do
        local c = client({ visibility = ORDERS[1] })
        local before = wasOpen and openElsewhere(c) or placement(c.frame)
        c.ctl.sounds = {}
        c.ctl.slash("watch")
        c.frame:SetSize(1920, 1080)
        loadingScreen(c, false, first)
        local case = wasOpen and "over an open window" or "over a hidden window"
        T.eq(c.win:IsWatching(), false, case)
        T.eq(c.ns.Away.IsIdle(), false, case)
        T.deepEq(placement(c.frame), before, case)
        T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, case)
        T.eq(#c.ctl.errors, 0)
      end
    end)
  end

  -- A frame's shown state also goes with SetShown(false), which in the client never calls the frame's Hide.
  T.it("closes by SetShown(false) too, while the UI is hidden", function()
    local c = client({ visibility = ORDERS[1] })
    c.env.UIParent:Hide()
    c.ctl.slash("watch")
    c.frame:SetShown(false)
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)

  T.it("the window itself plays its close sound then too, though the UI is hidden (ui-style.md row 1)", function()
    local c = client({ visibility = ORDERS[1] })
    c.env.UIParent:Hide()
    c.ctl.slash("") -- a key-bound /aquarium while the UI is hidden
    loseControl(c)
    T.eq(c.frame:IsShown(), false, "the client closed it")
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)
end)

T.describe("The Watch view: a drag under way when it opens", function()
  -- [I] While a frame moves with the mouse (StartMoving), the client anchors it to the cursor at every mouse move, until
  -- StopMovingOrSizing. This model of that is installed on the tank window only; the returned function is a mouse move.
  local function modelDrag(frame)
    local moving = false
    rawset(frame, "StartMoving", function() moving = true end)
    rawset(frame, "StopMovingOrSizing", function() moving = false end)
    return function(x, y)
      if moving then
        frame:ClearAllPoints()
        frame:SetPoint("BOTTOMLEFT", frame:GetParent(), "BOTTOMLEFT", x, y)
      end
    end
  end

  -- Codex pass 2 (minor, reproduced red first): a resize the view ended was given back on leaving but never saved, so
  -- the next login lost it.
  T.it("saves the window's layout as it ends a resize, as a resize's own end does", function()
    local c = client({ char = { schema = 2, ui = { tank = { w = 600, h = 400, x = 10, y = -20 } } } })
    local g = grip(c)
    c.ctl.slash("")
    g:GetScript("OnMouseDown")(g, "LeftButton") -- the player starts resizing
    c.frame:SetSize(720, 480) -- the mouse has pulled the corner out (the client sizes the window as it goes)
    c.ctl.slash("watch") -- a key-bound /aquarium watch, mid-resize
    g:GetScript("OnMouseUp")(g, "LeftButton") -- the button comes up, while watching
    c.ctl.slash("watch")
    T.deepEq({ c.frame:GetSize() }, { 720, 480 }, "the window as it was when the view opened")
    T.eq(c.env.AzerothAquariumCharDB.ui.tank.w, 720, "and its saved layout says so, for the next login")
    T.eq(c.env.AzerothAquariumCharDB.ui.tank.h, 480)
  end)

  -- Codex pass 1 (major, reproduced red first): a key-bound /aquarium watch during a drag left the drag running.
  T.it("ends it first: the mouse cannot carry the view off, and leaving gives back the window's own place", function()
    local c = client()
    local mouseMove = modelDrag(c.frame)
    c.ctl.slash("")
    local before = placement(c.frame)
    c.win.titleBand:GetScript("OnDragStart")(c.win.titleBand) -- the player starts dragging the window
    local placed = calls(c.frame, "SetUserPlaced")
    c.ctl.slash("watch") -- a key-bound /aquarium watch, mid-drag
    mouseMove(300, 200)
    T.truthy(fills(c.frame, c.env.UIParent), "the view still fills UIParent")
    T.eq(calls(c.frame, "SetUserPlaced"), placed + 1, "and stays out of the client's layout cache")
    T.deepEq(lastCall(c.frame, "SetUserPlaced"), { false })
    c.win.titleBand:GetScript("OnDragStop")(c.win.titleBand) -- the button comes up
    c.ctl.slash("watch")
    T.deepEq(placement(c.frame), before)
  end)
end)

T.describe("The Watch view: Escape, the close button and /aquarium close the view, not the window", function()
  local ways = {
    { "Escape", function(c) pressEscape(c.env) end },
    { "the close button", function(c) click(c.frame.CloseButton) end },
    { "/aquarium", function(c) c.ctl.slash("") end },
  }
  for _, way in ipairs(ways) do
    T.it(way[1] .. ": a window that was hidden is hidden again, one that was open is back where it was", function()
      local c = client()
      local hidden = placement(c.frame)
      c.ctl.slash("watch")
      way[2](c)
      T.eq(c.win:IsWatching(), false, "the view closed")
      T.deepEq(placement(c.frame), hidden, "hidden, as before")
      local open = openElsewhere(c)
      c.ctl.slash("watch")
      way[2](c)
      T.eq(c.win:IsWatching(), false)
      T.deepEq(placement(c.frame), open, "open again, at its own place, size and strata")
      T.eq(#c.ctl.errors, 0)
    end)
  end
end)

T.describe("The Watch view: 839 as it opens and 840 as it closes, behind Sounds, however it happens (ui-style.md row 36)", function()
  local ways = {
    { "/aquarium watch", function(c) c.ctl.slash("watch") end },
    { "Escape", function(c) pressEscape(c.env) end },
    { "the close button", function(c) click(c.frame.CloseButton) end },
    { "/aquarium", function(c) c.ctl.slash("") end },
  }
  for _, way in ipairs(ways) do
    T.it(way[1] .. ": one open sound and one close sound, whether the window was hidden or open", function()
      local c = client()
      c.ctl.slash("watch")
      T.deepEq(c.ctl.sounds, { OPEN }, "the view opens over a hidden window")
      way[2](c)
      T.deepEq(c.ctl.sounds, { OPEN, CLOSE }, "and closes")
      c.ctl.sounds = {}
      c.ctl.slash("") -- the window opens
      c.ctl.slash("watch")
      T.deepEq(c.ctl.sounds, { OPEN, OPEN }, "the window's open sound, then the view's over the open window")
      way[2](c)
      T.deepEq(c.ctl.sounds, { OPEN, OPEN, CLOSE }, "the view closes and the window stays: no second open sound")
      T.eq(c.frame:IsShown(), true)
    end)

    T.it(way[1] .. ": nothing at all while Sounds is off", function()
      local c = client({ account = { schema = 4, settings = { afk = "pause", sound = false } } })
      c.ctl.slash("watch")
      way[2](c)
      c.ctl.slash("")
      c.ctl.slash("watch")
      way[2](c)
      T.deepEq(c.ctl.sounds, {})
    end)
  end
end)

T.describe("The Watch view opens only out of combat and outside instances (ui-style.md row 36)", function()
  local blocks = {
    { "in combat (InCombatLockdown)", "combat", "combat" },
    { "in an instance (IsInInstance)", "instance", "instance" },
  }
  for _, b in ipairs(blocks) do
    T.it("refuses " .. b[1] .. ", printing one line that says why, and changes nothing", function()
      local c = client()
      c.st[b[2]] = true
      local before, printed = placement(c.frame), #c.ctl.printed
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), false)
      T.deepEq(placement(c.frame), before, "the window as it was")
      T.eq(#c.ctl.printed, printed + 1, "one line")
      local line = c.ctl.printed[#c.ctl.printed]
      T.truthy(line:find(b[3]) and line:find("Watch view"), "it says why: " .. line)
      T.deepEq(c.ctl.sounds, {}, "no sound")
      T.eq(c.win:EnterWatch("lantern"), false, "EnterWatch says it refused")
      local open = openElsewhere(c)
      c.ctl.slash("watch")
      T.deepEq(placement(c.frame), open, "an open window stays as it was")
      c.st[b[2]] = false
      c.ctl.slash("watch")
      T.eq(c.win:IsWatching(), true, "it opens once the player is out")
      T.eq(#c.ctl.errors, 0)
    end)
  end

  T.it("prints nothing when an open that is not the player's is refused (asap-plan.md section 2.4: a manual open prints)", function()
    local c = client()
    c.st.combat = true
    local printed = #c.ctl.printed
    T.eq(c.win:EnterWatch("afk"), false)
    T.eq(#c.ctl.printed, printed)
    T.eq(c.win:IsWatching(), false)
  end)

  T.it("closes in combat: Escape and the close button still work there", function()
    local c = client()
    c.ctl.slash("watch")
    c.st.combat = true
    pressEscape(c.env)
    T.eq(c.win:IsWatching(), false)
    c.st.combat = false
    c.ctl.slash("watch")
    c.st.combat = true
    click(c.frame.CloseButton)
    T.eq(c.win:IsWatching(), false)
    T.eq(#c.ctl.errors, 0)
  end)
end)

local function copy(t)
  local out = {}
  for k, v in pairs(t) do out[k] = type(v) == "table" and copy(v) or v end
  return out
end

T.describe("The Watch view: no dragging, resizing or layout saving while it is open", function()
  T.it("neither drags, resizes nor saves a layout while open, and does all three again after it closes", function()
    local c = client({ char = { schema = 2, ui = { tank = { w = 600, h = 400, x = 10, y = -20 } } } })
    local before = copy(c.env.AzerothAquariumCharDB.ui.tank)
    c.ctl.slash("watch")
    c.frame:SetSize(1920, 1080) -- the size the client gives a window that fills UIParent (the stub computes none)
    local f, g, band = c.frame, grip(c), c.win.titleBand
    T.eq(g:IsShown(), false, "no resize grip while watching")
    band:GetScript("OnDragStart")(band)
    band:GetScript("OnDragStop")(band)
    g:GetScript("OnMouseDown")(g, "LeftButton")
    g:GetScript("OnMouseUp")(g, "LeftButton")
    T.eq(calls(f, "StartMoving"), 0, "no drag")
    T.eq(calls(f, "StartSizing"), 0, "no resize")
    T.deepEq(c.env.AzerothAquariumCharDB.ui.tank, before, "no layout saved")
    c.ctl.slash("watch")
    T.eq(g:IsShown(), true, "the grip is back")
    band:GetScript("OnDragStart")(band)
    T.eq(calls(f, "StartMoving"), 1, "it drags again")
    f:SetSize(640, 420)
    band:GetScript("OnDragStop")(band)
    T.eq(c.env.AzerothAquariumCharDB.ui.tank.w, 640, "and saves its layout again")
    g:GetScript("OnMouseDown")(g, "LeftButton")
    T.eq(calls(f, "StartSizing"), 1, "it resizes again")
    T.eq(#c.ctl.errors, 0)
  end)
end)

T.describe("The Watch view: the title band of a client without PanelDragBarTemplate", function()
  T.it("moves nothing either while the view is open, and the window again after it", function()
    local c = client({ stubs = lacking("PanelDragBarTemplate") })
    local band = c.win.titleBand
    c.ctl.slash("watch")
    band:GetScript("OnDragStart")(band)
    T.eq(calls(c.frame, "StartMoving"), 0)
    c.ctl.slash("watch")
    band:GetScript("OnDragStart")(band)
    T.eq(calls(c.frame, "StartMoving"), 1)
  end)
end)

T.describe("The Watch view: the window's size cap", function()
  -- The window's resize bounds cap it at 1600 x 1000 (UI/TankWindow.lua). Whether the client applies a frame's resize
  -- bounds to the size its anchors give it is not known here [I], and a screen can be larger in UI units, so the cap
  -- reaches at least the screen while the view fills it.
  T.it("lifts the size cap to at least UIParent's size while open, and puts it back after", function()
    local c = client()
    T.deepEq(lastCall(c.frame, "SetResizeBounds"), { 320, 220, 1600, 1000 }, "the window's own bounds")
    c.env.UIParent:SetSize(2560, 1440) -- a large screen, in UI units
    c.ctl.slash("watch")
    T.deepEq(lastCall(c.frame, "SetResizeBounds"), { 320, 220, 2560, 1440 })
    c.ctl.slash("watch")
    T.deepEq(lastCall(c.frame, "SetResizeBounds"), { 320, 220, 1600, 1000 }, "back to the window's own")
    c.env.UIParent:SetSize(1280, 720) -- a small one keeps the cap as it is
    c.ctl.slash("watch")
    T.deepEq(lastCall(c.frame, "SetResizeBounds"), { 320, 220, 1600, 1000 })
  end)
end)

T.describe("The Watch view: opened twice, and closed when it is not open", function()
  T.it("opening it again while it is open changes nothing: closing gives back the window as it was before", function()
    local c = client()
    local open = openElsewhere(c)
    c.ctl.slash("watch")
    T.eq(c.win:EnterWatch("lantern"), false, "already open")
    c.ctl.slash("watch")
    T.deepEq(placement(c.frame), open)
    T.deepEq(c.ctl.sounds, { OPEN, OPEN, CLOSE }, "one open sound for the view")
  end)

  T.it("closing it when it is not open changes nothing", function()
    local c = client()
    local open = openElsewhere(c)
    T.eq(c.win:ExitWatch("lantern"), false)
    T.deepEq(placement(c.frame), open)
    T.deepEq(c.ctl.sounds, { OPEN })
  end)
end)

-- docs/design/milestone-readiness.md:16: the view "only displays the tank". Its played clock stands still too, so a Sweep or a
-- Buy there would act on a paused tank.
T.describe("The Watch view: the tank alone, without the subheader and the button bar", function()
  -- How far the well lies from the window's left, top, right and bottom.
  local function wellInsets(c)
    local well, at = c.win.layer.__points[1][2], {}
    for _, p in ipairs(well.__points) do -- a later anchor takes the place of an earlier one at the same corner
      T.truthy(p[2] == c.frame and p[1] == p[3], "corner on corner")
      at[p[1]] = { p[4], p[5] }
    end
    return { at.TOPLEFT[1], -at.TOPLEFT[2], -at.BOTTOMRIGHT[1], at.BOTTOMRIGHT[2] }
  end
  local windows = {
    { "Blizzard's window", {}, 4, 6 }, -- as its template lays the Inset (SharedUIPanelTemplates.xml:714-718)
    { "the classic dialog box", { stubs = lacking("ButtonFrameTemplate") }, 7, 7 },
  }
  for _, window in ipairs(windows) do
    T.it("in " .. window[1] .. ": the well reaches as high as the template has it, and leaving gives the bands back", function()
      local c = client(window[2])
      local win, left, right = c.win, window[3], window[4]
      local lantern = win.lantern.__points[1]
      for _ = 1, 2 do
        T.deepEq({ win.subheader:IsShown(), win.buttonBar:IsShown() }, { true, true })
        T.deepEq(wellInsets(c), { left, 78, right, 26 })
        c.ctl.slash("watch")
        T.eq(win:IsWatching(), true)
        T.deepEq({ win.subheader:IsShown(), win.buttonBar:IsShown() }, { false, false })
        T.deepEq(wellInsets(c), { left, 60, right, 26 })
        T.eq(win.lantern:IsVisible(), true, "the lantern closes the view")
        T.eq(win.lantern.__points[1], lantern, "and has not moved")
        click(win.lantern)
        T.eq(win:IsWatching(), false)
      end
      T.deepEq({ win.subheader:IsShown(), win.buttonBar:IsShown() }, { true, true })
      T.deepEq(wellInsets(c), { left, 78, right, 26 })
      T.eq(#c.ctl.errors, 0)
    end)
  end
end)

T.describe("The Watch view: the water at night (idle-progression.md section 2.1: night is a state)", function()
  T.it("darkens the water on every channel while open, and gives back the day's water after", function()
    local c = client()
    local function gradient()
      local g = lastCall(c.win.water, "SetGradient")
      return { g[1], { g[2].r, g[2].g, g[2].b, g[2].a }, { g[3].r, g[3].g, g[3].b, g[3].a } }
    end
    -- The day's water: today's gradient, deep at the bottom to shallow at the top (ui-style.md section 4, item 5.2).
    local day = { "VERTICAL", { 0.02, 0.10, 0.20, 1 }, { 0.10, 0.38, 0.55, 1 } }
    T.deepEq(gradient(), day)
    c.ctl.slash("watch")
    local night = gradient()
    T.eq(night[1], "VERTICAL")
    for i = 2, 3 do
      for ch = 1, 3 do
        T.truthy(night[i][ch] < day[i][ch], ("night is darker: color %d channel %d: %s"):format(i - 1, ch, night[i][ch]))
        T.truthy(night[i][ch] > 0, "but not black")
      end
      T.eq(night[i][4], 1, "still opaque")
    end
    c.ctl.slash("watch")
    T.deepEq(gradient(), day, "day again")
  end)
end)

-- The CreateFrame record of a frame.
local function madeRecord(c, frame)
  for _, m in ipairs(c.made) do if m.frame == frame then return m end end
end

T.describe("The lantern (ui-style.md row 36)", function()
  T.it("is Blizzard's SquareIconButtonTemplate on the window, wearing INV_Misc_Lantern_01", function()
    local c = client()
    local lantern = c.win.lantern
    T.truthy(lantern, "the window has a lantern")
    local rec = madeRecord(c, lantern)
    T.eq(rec.ftype, "Button")
    T.eq(rec.template, "SquareIconButtonTemplate")
    T.eq(rec.parent, c.frame)
    T.eq(lantern.Icon:GetTexture(), LANTERN_ICON)
  end)

  T.it("a click opens the view and a second click closes it, each a tank click that keeps the player present", function()
    local c = client()
    c.st.afk = true
    c.ctl.fire("PLAYER_FLAGS_CHANGED", "player") -- /afk at login (1000): away would begin at 1300
    c.ctl.advance(200)
    click(c.win.lantern)
    T.eq(c.win:IsWatching(), true, "opened")
    c.ctl.advance(100)
    T.eq(c.ns.Away.IsAway(), false, "present at 1300: the click at 1200 counts")
    c.ctl.advance(199)
    T.eq(c.ns.Away.IsAway(), false, "present until 1500")
    click(c.win.lantern)
    T.eq(c.win:IsWatching(), false, "closed")
    c.ctl.advance(299)
    T.eq(c.ns.Away.IsAway(), false, "the second click counts too")
    c.ctl.advance(1)
    T.eq(c.ns.Away.IsAway(), true, "away 300 s after the last click")
    T.eq(#c.ctl.errors, 0)
  end)

  -- ui-style.md Rule 5: every sound behind the one mute. The template's own OnClick plays 856 with no mute
  -- (UIButtonTemplate.lua:12-18), so the lantern replaces it.
  T.it("plays only the view's sounds, behind Sounds: never the template's own click sound", function()
    local c = client()
    click(c.win.lantern)
    click(c.win.lantern)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
    local quiet = client({ account = { schema = 4, settings = { afk = "pause", sound = false } } })
    click(quiet.win.lantern)
    click(quiet.win.lantern)
    T.deepEq(quiet.ctl.sounds, {}, "nothing with Sounds off")
    for _, kit in ipairs(c.ctl.sounds) do T.truthy(kit ~= TEMPLATE_CLICK, "no 856") end
  end)

  -- So the test above can fail: a button that keeps the template's own OnClick, UIButtonMixin's, does play 856, or its
  -- onClickSoundKit, and then calls its onClickHandler (UIButtonTemplate.lua:12-18).
  T.it("(in the stub, the template's own OnClick plays its sound, then calls its handler, as UIButtonMixin's does)", function()
    local c = client()
    local button = c.env.CreateFrame("Button", nil, c.env.UIParent, "SquareIconButtonTemplate")
    click(button)
    T.deepEq(c.ctl.sounds, { TEMPLATE_CLICK }, "the default sound, and no handler needed")
    local got
    button.onClickSoundKit = OPEN
    button.onClickHandler = function(...) got = { n = #c.ctl.sounds, ... } end
    click(button)
    T.deepEq(c.ctl.sounds, { TEMPLATE_CLICK, OPEN }, "its own kit")
    T.truthy(got, "the handler ran")
    T.eq(got.n, 2, "after the sound")
    T.eq(got[1], button)
    T.eq(got[2], "LeftButton")
    T.eq(got[3], false)
  end)
end)

-- Blizzard's tooltip helpers (ui-style.md row 13: UI/Blizzard_SharedXML/SharedTooltipTemplates.lua:128-166), recorded
-- as (kind, text, tooltip); GameTooltip_SetTitle starts the tooltip afresh (:128-131). GameTooltip_Hide is the XML
-- OnLeave helper (UI/Blizzard_GameTooltip/Mainline/GameTooltip.lua:618-622). The tooltip is a GameTooltip widget.
local function tooltipStubs(ctl)
  ctl.lines, ctl.tooltipHides = {}, 0
  ctl.env.CreateFrame("GameTooltip", "GameTooltip", ctl.env.UIParent)
  ctl.api("GameTooltip_SetTitle", function(tooltip, text) ctl.lines = { { "title", text, tooltip } } end)
  local helpers = { normal = "GameTooltip_AddNormalLine", highlight = "GameTooltip_AddHighlightLine",
    instruction = "GameTooltip_AddInstructionLine", disabled = "GameTooltip_AddDisabledLine",
    error = "GameTooltip_AddErrorLine" }
  for kind, name in pairs(helpers) do
    ctl.api(name, function(tooltip, text) ctl.lines[#ctl.lines + 1] = { kind, text, tooltip } end)
  end
  ctl.api("GameTooltip_Hide", function() ctl.tooltipHides = ctl.tooltipHides + 1 end)
end

T.describe("The lantern's tooltip (ui-style.md rows 13 and 36; idle-progression.md section 2.1, The setting)", function()
  T.it("names the view and the When AFK choice, says where to change it, and in grey that finds come later", function()
    local c = client({ stubs = tooltipStubs })
    local lantern, tooltip = c.win.lantern, c.env.GameTooltip
    tooltip:Hide()
    lantern:GetScript("OnEnter")(lantern)
    T.eq(lastCall(tooltip, "SetOwner")[1], lantern, "the lantern's own tooltip")
    T.eq(tooltip:IsShown(), true)
    local lines = {}
    for i, l in ipairs(c.ctl.lines) do
      lines[i] = { l[1], l[2] }
      T.eq(l[3], tooltip, "line " .. i .. " goes to GameTooltip")
    end
    T.deepEq(lines, {
      { "title", "Watch view" },
      { "normal", "When AFK: Pause the tank" },
      { "instruction", "Change it in Options > AddOns > Azeroth Aquarium" },
      { "disabled", "Night Watch finds arrive in a later update" },
    })
    c.ns.Away.SetChoice("watch")
    lantern:GetScript("OnEnter")(lantern)
    T.eq(c.ctl.lines[2][2], "When AFK: Keep watch", "the choice as it is now")
    lantern:GetScript("OnLeave")(lantern)
    T.eq(c.ctl.tooltipHides, 1, "it hides on leave")
    T.eq(#c.ctl.errors, 0)
  end)
end)

T.describe("The lantern (ui-style.md Rule 7): probe the template, then fall back to older Blizzard art", function()
  T.it("is rebuilt from the template's own files when the client lacks SquareIconButtonTemplate, and still works", function()
    local c = client({ stubs = lacking("SquareIconButtonTemplate") })
    T.eq(c.ns.db.capture.meta.modules.boot.tank, "ok")
    T.eq(#c.ctl.errors, 0)
    T.eq(c.ctl.templateAsks.SquareIconButtonTemplate, 1, "asked once")
    local lantern = c.win.lantern
    T.eq(madeRecord(c, lantern).template, nil, "a plain button")
    -- Rule 2: the files the template's XML names (IconButtonTemplate.xml:53-56), at its sizes (:42, :44).
    T.eq(lastCall(lantern, "SetNormalTexture")[1], "Interface\\Buttons\\UI-SquareButton-Up")
    T.eq(lastCall(lantern, "SetPushedTexture")[1], "Interface\\Buttons\\UI-SquareButton-Down")
    T.deepEq(lastCall(lantern, "SetHighlightTexture"), { "Interface\\Buttons\\UI-Common-MouseHilight", "ADD" })
    T.deepEq({ lantern:GetSize() }, { 32, 32 })
    T.eq(lantern.Icon:GetTexture(), LANTERN_ICON)
    T.deepEq({ lantern.Icon:GetSize() }, { 16, 16 })
    T.eq(lantern.Icon:GetParent(), lantern)
    click(lantern)
    T.eq(c.win:IsWatching(), true)
    click(lantern)
    T.eq(c.win:IsWatching(), false)
    T.deepEq(c.ctl.sounds, { OPEN, CLOSE })
  end)
end)

-- n frames of the window's OnUpdate (the client runs it every frame while the window is shown).
local function step(c, n)
  for _ = 1, n or 1 do c.frame:GetScript("OnUpdate")(c.frame, 1 / 30) end
end

-- The player types /afk now and stays still: ns.Away says away 300 s later (Sim/Away's PRESENCE_WINDOW).
local function goAway(c)
  c.st.afk = true
  c.ctl.fire("PLAYER_FLAGS_CHANGED", "player")
  c.ctl.advance(300)
  assert(c.ns.Away.IsAway(), "away")
end

-- Whether the view is open once combat ends with the player still away: a moment it opens again, unless he closed it in
-- that AFK spell (Sim/Away.lua, Machine:block and Machine:canOpen).
local function opensAfterCombat(c)
  c.ctl.fire("PLAYER_REGEN_DISABLED")
  c.ctl.fire("PLAYER_REGEN_ENABLED")
  assert(c.ns.Away.IsAway(), "still away")
  return c.win:IsWatching()
end

-- An account save holding three fish catches, as Capture/Probe.lua records them (class 7/8, Trade Goods: Cooking;
-- synthetic IDs), which the tank shows at login.
local function withFish()
  local catches = {}
  for i = 1, 3 do
    catches[i] = { itemID = i, name = "Fish " .. i, quality = 1, item = { icon = 990000 + i, classID = 7, subClassID = 8 } }
  end
  return { schema = 4, settings = { afk = "pause", sound = true },
    capture = { enabled = true, catches = catches, events = {}, meta = {}, apiPresence = {} } }
end

T.describe("The paused line (asap-plan.md section 2.5; idle-progression.md section 2.1, Pause the tank)", function()
  T.it("reads Paused while away, in GameFontDisableSmall, while ns.Away says away, and hides otherwise", function()
    local c = client()
    local paused = c.win.pausedText
    local rec
    for _, f in ipairs(c.fonts) do if f.region == paused then rec = f end end
    T.truthy(rec, "a font string on the window")
    T.eq(rec.template, "GameFontDisableSmall", "Blizzard's font object (ui-style.md Rule 4)")
    T.eq(paused:GetText(), "Paused while away")
    T.eq(paused:IsShown(), false, "hidden from the start, before any frame runs")
    c.ctl.slash("")
    step(c)
    T.eq(paused:IsShown(), false, "present")
    goAway(c)
    step(c)
    T.eq(paused:IsShown(), true, "away")
    c.ctl.fire("PLAYER_STARTED_MOVING")
    step(c)
    T.eq(paused:IsShown(), false, "back: movement is presence")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("hides while the Watch view is open, and shows again when it closes with the player still away", function()
    local c = client()
    c.ctl.slash("")
    goAway(c)
    step(c)
    T.eq(c.win.pausedText:IsShown(), true)
    c.ctl.slash("watch") -- a slash command is not presence: still away
    step(c)
    T.eq(c.ns.Away.IsAway(), true)
    T.eq(c.win.pausedText:IsShown(), false, "the view is open")
    c.ctl.slash("watch")
    step(c)
    T.eq(c.win.pausedText:IsShown(), true, "closed, still away")
  end)

  T.it("leaves the fish swimming while it shows", function()
    local c = client({ account = withFish() })
    c.ctl.slash("")
    goAway(c)
    step(c)
    T.eq(c.win.pausedText:IsShown(), true)
    local fish = c.ns.tank.swimmers[1]
    T.truthy(fish, "a fish in the tank")
    local x, y = fish.x, fish.y
    step(c, 30)
    T.truthy(fish.x ~= x or fish.y ~= y, "it moved")
  end)

  -- docs/design/gdd.md:323: an instance pauses the tank. A dungeon keeps a restriction of its own on until the player leaves
  -- (docs/research/instance-signals.md section 1.1), so the reason that Ticker gives there is "restricted", as in a fight.
  T.it("reads Paused in an instance in one, whatever else holds the tank there, and says nothing of a fight outside", function()
    local c = client()
    local COMBAT, MAP = 0, 4 -- Enum.AddOnRestrictionType: docs/research/instance-signals.md section 1.1
    local function restrict(kind, on) c.ctl.fire("ADDON_RESTRICTION_STATE_CHANGED", kind, on and 2 or 0) end
    local function line() -- after the tank's next second
      c.ctl.advance(1)
      step(c)
      return c.win.pausedText:IsShown() and c.win.pausedText:GetText() or nil
    end
    c.ctl.slash("")
    T.eq(line(), nil)
    restrict(COMBAT, true)
    T.eq(line(), nil, "a fight")
    T.eq(c.ns.Ticker.Reason(), "restricted", "though the tank stands still")
    restrict(COMBAT, false)
    c.st.instance = true
    T.eq(line(), "Paused in an instance", "a client without that restriction")
    restrict(MAP, true)
    T.eq(line(), "Paused in an instance", "a dungeon")
    restrict(COMBAT, true)
    T.eq(line(), "Paused in an instance", "a fight in it")
    restrict(COMBAT, false)
    restrict(MAP, false)
    c.st.instance = false
    T.eq(line(), nil, "outside again")
    goAway(c)
    T.eq(line(), "Paused while away")
    c.st.instance = true
    T.eq(line(), "Paused while away", "as before for a player who is away, wherever he is")
    T.eq(#c.ctl.errors, 0)
  end)

  T.it("runs in the subheader from the lantern to its right end; the lantern sits clear of the portrait", function()
    local c = client()
    local lantern, paused = c.win.lantern, c.win.pausedText
    T.eq(#lantern.__points, 1, "one anchor")
    local point, rel, relPoint, x, y = unpack(lantern.__points[1])
    T.truthy(rel == c.frame and point == "TOPLEFT" and relPoint == "TOPLEFT", "by its top left, to the window's")
    T.truthy(x >= 57, "right of the portrait, which ends at x 57 (SharedUIPanelTemplates.xml:581-584): " .. x)
    local height = 32 -- SquareIconButtonTemplate's own size (IconButtonTemplate.xml:44)
    T.truthy(y <= -21 and y - height >= -60, "between the title bar (to y -21) and the Watch view's well (from y -60): " .. y)
    -- Element by element: a widget's child keys point back at it, so deepEq would never end. Its two ends are level: 7 below the
    -- lantern's middle, which leaves the row above it to the water's name (tests/test_tankbar.lua has both).
    local want = { { "LEFT", lantern, "RIGHT", 6, -7 }, { "RIGHT", c.frame, "TOPRIGHT", -10, y - height / 2 - 7 } }
    T.eq(#paused.__points, #want, "two anchors")
    for i, w in ipairs(want) do
      for k = 1, 5 do T.truthy(paused.__points[i][k] == w[k], ("anchor %d, value %d"):format(i, k)) end
    end
    T.deepEq(lastCall(paused, "SetJustifyH"), { "LEFT" }, "from the lantern")
    T.deepEq(lastCall(paused, "SetWordWrap"), { false }, "one line")
  end)
end)

T.describe("The Watch view tells ns.Away of every open and close (Adapters/Away.lua)", function()
  local closes = {
    { "/aquarium watch", function(c) c.ctl.slash("watch") end },
    { "the lantern", function(c) click(c.win.lantern) end },
    { "Escape", function(c) pressEscape(c.env) end },
    { "the close button", function(c) click(c.frame.CloseButton) end },
    { "/aquarium", function(c) c.ctl.slash("") end },
  }
  for _, way in ipairs(closes) do
    T.it("the player is idle while a view he opened is up, and not after he closes it with " .. way[1], function()
      local c = client()
      T.eq(c.ns.Away.IsIdle(), false)
      c.ctl.slash("watch")
      T.eq(c.ns.Away.IsIdle(), true, "idle while the view is up (idle-progression.md section 2.1)")
      way[2](c)
      T.eq(c.win:IsWatching(), false)
      T.eq(c.ns.Away.IsIdle(), false)
      click(c.win.lantern)
      T.eq(c.ns.Away.IsIdle(), true, "opened by the lantern")
    end)
  end

  -- WatchOpened and WatchClosed (Sim/Away.lua, Adapters/Away.lua): the window reports every open and close of the view,
  -- however it happened, the machine's own reasons too: the AFK flag opens it as "afk", and the machine closes it with
  -- its reasons, such as "move" (tests/test_keepwatch.lua).
  T.it("reports an open and a close that are not the player's too", function()
    local c = client()
    T.eq(c.win:EnterWatch("afk"), true)
    T.eq(c.ns.Away.IsIdle(), true, "idle while the view is up")
    T.eq(c.win:ExitWatch("move"), true)
    T.eq(c.ns.Away.IsIdle(), false)
  end)

  -- Observe the messages the window sends before combat itself can reset the open state.
  local function reports(c)
    local away, seen = c.ns.Away, {}
    local opened, closed = away.WatchOpened, away.WatchClosed
    away.WatchOpened = function(how) seen[#seen + 1] = "open " .. tostring(how); opened(how) end
    away.WatchClosed = function(how) seen[#seen + 1] = "close " .. tostring(how); closed(how) end
    return seen
  end

  -- Dropping a manual open during AFK, or reporting a slash close as Escape, loses this sequence.
  T.it("reports both slash transitions during an AFK spell", function()
    local c = client()
    goAway(c) -- the default choice is Pause
    local seen = reports(c)
    c.ctl.slash("watch")
    c.ctl.slash("")
    T.deepEq(seen, { "open slash", "close slash" })
  end)

  -- Every close of the player's own in an AFK spell stops the view reopening until the spell ends (Sim/Away.lua's
  -- PLAYER_CLOSE; idle-progression.md section 2.1: not "again in an AFK spell in which you closed it"). The lantern's
  -- close during an AFK spell is covered in tests/test_keepwatch.lua.
  local initial = "open afk"
  local reopened = { initial, "close client", "open slash", "close escape" }
  local byPlayer = {
    -- A stale movie marker suppresses the player's Escape after the UI returns.
    { "Escape after a movie ends", function(c)
      c.env.MovieFrame:Show()
      c.env.MovieFrame:Hide()
      c.ctl.slash("watch")
      pressEscape(c.env)
    end, nil, reopened },
    -- Dropping CinematicStopped would label the player's next Escape a client close.
    { "Escape after a cinematic ends", function(c)
      c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStarting")
      closeSpecialWindows(c.env)
      c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStopped")
      c.ctl.slash("watch")
      pressEscape(c.env)
    end, nil, reopened },
    -- Leaving the loading marker active after its close misidentifies a second, manual close.
    { "Escape after the loading close in the same frame", function(c)
      leaveWorld(c)
      enterWorld(c, false, FIRSTS[1])
      c.ctl.slash("watch")
      pressEscape(c.env)
      nextFrame(c)
    end, nil, reopened },
    -- Ignoring the state at open mistakes the second close for a second loss of control or death.
    { "Escape after reopening while control is lost", function(c)
      loseControl(c)
      c.ctl.slash("watch")
      pressEscape(c.env)
    end, nil, reopened },
    { "Escape after reopening while dead", function(c)
      c.st.dead = true
      closeSpecialWindows(c.env)
      c.ctl.slash("watch")
      pressEscape(c.env)
    end, nil, reopened },
    { "Escape", function(c) pressEscape(c.env) end },
    { "the close button", function(c) click(c.frame.CloseButton) end, nil, { initial, "close close" } },
    { "/aquarium watch", function(c) c.ctl.slash("watch") end, nil, { initial, "close slash" } },
    { "/aquarium", function(c) c.ctl.slash("") end, nil, { initial, "close slash" } },
    { "Escape on a flight path", function(c)
      c.st.taxi = true
      loseControl(c)
      T.eq(c.win:IsWatching(), true, "the client closes nothing on a flight path")
      pressEscape(c.env)
    end },
    -- Without a plain answer the window cannot tell whose close it was, and takes it as the player's.
    { "Escape while the client's answers are secret", function(c)
      c.st.control = false
      c.env.issecretvalue = function(v) return v == false end
      pressEscape(c.env)
      c.env.issecretvalue = function() return false end
    end },
    { "Escape on a client without HasFullControl or UnitOnTaxi", function(c)
      c.env.HasFullControl, c.env.UnitOnTaxi = nil, nil
      pressEscape(c.env)
    end },
  }
  for _, first in ipairs(FIRSTS) do
    for _, timing in ipairs({ "before", "after" }) do
      -- A stale marker from a crossing without a view must not consume a subsequent Escape.
      byPlayer[#byPlayer + 1] = { "Escape " .. timing .. " the next frame (" .. first .. ")", function(c)
        loadingScreen(c, false, first) -- the client closes the view
        leaveWorld(c)
        enterWorld(c, false, first) -- this time there was no view to close
        if timing == "after" then nextFrame(c) end
        c.ctl.slash("watch")
        pressEscape(c.env)
        nextFrame(c)
      end, nil, reopened }
    end
  end
  for _, order in ipairs(ORDERS) do
    byPlayer[#byPlayer + 1] = { "Escape while the UI is hidden (" .. order .. ")", function(c)
      c.env.UIParent:Hide()
      escapeKey(c)
    end, order }
  end
  local function keepWatch(order)
    return client({ account = { schema = 4, settings = { afk = "watch", sound = true } }, visibility = order or ORDERS[1] })
  end
  for _, way in ipairs(byPlayer) do
    T.it("under Keep watch, a close with " .. way[1] .. " keeps it shut for the rest of the AFK spell", function()
      local c = keepWatch(way[3])
      local seen = reports(c)
      goAway(c)
      T.eq(c.win:IsWatching(), true, "opened by the AFK flag")
      way[2](c)
      T.eq(c.win:IsWatching(), false, "the view closed")
      T.deepEq(seen, way[4] or { initial, "close escape" })
      T.eq(opensAfterCombat(c), false)
    end)
  end

  -- The player did not close it, so the view may open again in that AFK spell: the client closed every window by itself.
  local byClient = {
    -- CINEMATIC_START opens the full-screen CinematicFrame, which closes all windows first
    -- (Blizzard_FrameXML/Shared/CinematicFrame.lua:89, UIParentPanelManager.lua:282).
    -- Ignoring CinematicStarting misidentifies this as Escape even before InCinematic is readable.
    { "at the start of a cinematic", function(c)
      c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStarting")
      closeSpecialWindows(c.env)
      c.env.EventRegistry:TriggerEvent("CinematicFrame.CinematicStopped")
    end },
    -- Omitting either recovery event would mask the next death or loss of control.
    { "on a second loss of control", function(c)
      loseControl(c)
      c.ctl.slash("watch")
      c.st.control = true
      c.ctl.fire("PLAYER_CONTROL_GAINED")
      loseControl(c)
    end, { initial, "close client", "open slash", "close client" } },
    { "on a second death", function(c)
      c.st.dead = true
      closeSpecialWindows(c.env)
      c.ctl.slash("watch")
      c.st.dead = false
      c.ctl.fire("PLAYER_ALIVE")
      c.st.dead = true
      closeSpecialWindows(c.env)
    end, { initial, "close client", "open slash", "close client" } },
    -- Removing the movie marker or death check falsely suppresses the next automatic open.
    { "when a movie ends", function(c)
      c.env.MovieFrame:Show()
      c.env.MovieFrame:Hide()
    end },
    { "as the player dies with the UI shown", function(c)
      c.st.dead = true
      closeSpecialWindows(c.env)
      c.ctl.fire("PLAYER_DEAD")
    end },
    { "as the player loses control", loseControl },
    { "as the player loses control while the UI is hidden", function(c)
      c.env.UIParent:Hide()
      loseControl(c)
    end },
    -- The client closes every window at his death too (GameEvent.HandlePlayerDead: UI/Blizzard_Game/Hardcore/
    -- EventImplementation.lua:33-36, loaded after Camelot's: Blizzard_Game.toc:18,26). Control stays his here, so only the
    -- hidden UI tells whose close it was.
    { "as the player dies while the UI is hidden", function(c)
      c.env.UIParent:Hide()
      closeSpecialWindows(c.env)
      c.ctl.fire("PLAYER_DEAD")
    end },
  }
  for _, first in ipairs(FIRSTS) do
    byClient[#byClient + 1] = { "at a loading screen (" .. first .. ")", function(c) loadingScreen(c, false, first) end }
    -- Codex pass 3 of this fix (minor, reproduced red first): the timer that ends one loading screen ended the next too.
    byClient[#byClient + 1] = { "at a loading screen that began before the frame after another (" .. first .. ")", function(c)
      leaveWorld(c)
      enterWorld(c, false, first)
      c.ctl.slash("watch") -- the view opens again at once
      leaveWorld(c)
      nextFrame(c)
      enterWorld(c, false, first)
      nextFrame(c)
    end, { initial, "close client", "open slash", "close client" } }
  end
  -- Skipping WatchClosed("client") during AFK used to survive because combat clears the open state itself.
  for _, way in ipairs(byClient) do
    T.it("under Keep watch, a close by the client " .. way[1] .. " does not keep it shut", function()
      local c = keepWatch()
      local seen = reports(c)
      goAway(c)
      T.eq(c.win:IsWatching(), true, "opened by the AFK flag")
      way[2](c)
      T.eq(c.win:IsWatching(), false, "the view closed")
      T.deepEq(seen, way[3] or { initial, "close client" }, "every close reported before combat")
      T.eq(opensAfterCombat(c), true)
    end)
  end

  -- idle-progression.md section 2.1: the view opens "again after combat or an instance if you are still AFK". Going into
  -- one, the client closes the view itself.
  for _, first in ipairs(FIRSTS) do
    T.it("under Keep watch, the view opens again after an instance the player went into with it open (" .. first .. ")", function()
      local c = keepWatch()
      -- Omitting the instance-close report loses the second entry even though combat could reset the machine.
      local seen = reports(c)
      goAway(c)
      T.eq(c.win:IsWatching(), true, "opened by the AFK flag")
      loadingScreen(c, true, first)
      T.eq(c.win:IsWatching(), false, "closed")
      T.deepEq(seen, { initial, "close client" })
      loadingScreen(c, false, first)
      T.eq(c.win:IsWatching(), true)
    end)
  end
end)

T.describe("/aquarium help", function()
  T.it("names /aquarium watch beside the tank's own toggle", function()
    local c = client()
    c.ctl.slash("help")
    local line = c.ctl.printed[#c.ctl.printed]
    T.truthy(line:find("/aquarium (toggle the tank) | watch (the Watch view) |", 1, true), line)
  end)
end)

T.describe("The window stays out of the client's own layout cache, so a logout from the Watch view stores nothing", function()
  -- A frame moved or sized with StartMoving or StartSizing becomes user-placed, and the client then keeps its position
  -- in its own layout cache; Blizzard's frames that keep their own position say SetUserPlaced(false) after
  -- StopMovingOrSizing (UI/Blizzard_DamageMeter/DamageMeterSourceWindow.lua:142-146) or at logout
  -- (UI/Blizzard_TimeManager/Mainline/Blizzard_TimeManager.lua:613-620). The window keeps its own layout
  -- (charDB.ui.tank), so a logout with the view open (GDD probe P35's /camp step) must leave nothing in that cache.
  T.it("is not user-placed after a drag's end or a resize's end", function()
    local c = client()
    local f, g, band = c.frame, grip(c), c.win.titleBand
    local n = calls(f, "SetUserPlaced")
    band:GetScript("OnDragStart")(band)
    band:GetScript("OnDragStop")(band)
    T.eq(calls(f, "SetUserPlaced"), n + 1, "after a drag")
    T.deepEq(lastCall(f, "SetUserPlaced"), { false })
    n = calls(f, "SetUserPlaced")
    g:GetScript("OnMouseDown")(g, "LeftButton")
    g:GetScript("OnMouseUp")(g, "LeftButton")
    T.eq(calls(f, "SetUserPlaced"), n + 1, "after a resize")
    T.deepEq(lastCall(f, "SetUserPlaced"), { false })
  end)

  -- [I] The client may refuse SetUserPlaced for a frame that is neither movable nor resizable; every Blizzard call cited
  -- above is on a frame that already is one. So the window is made both first.
  T.it("is movable and resizable before it says it is not user-placed", function()
    local c = client()
    local first = {}
    for i, call in ipairs(c.frame.__calls) do
      if not first[call[1]] then first[call[1]] = i end
    end
    T.truthy(first.SetUserPlaced, "it says so at creation")
    T.truthy(first.SetMovable and first.SetMovable < first.SetUserPlaced, "movable first")
    T.truthy(first.SetResizable and first.SetResizable < first.SetUserPlaced, "resizable first")
  end)

  -- [I] The client puts a user-placed frame back where its cache says when the frame is made. The window then takes only
  -- its own saved place, and leaves the cache.
  T.it("takes only its own saved place when it is made, and leaves the cache", function()
    local c = client({ char = { schema = 2, ui = { tank = { w = 600, h = 400, x = 10, y = -20 } } },
      stubs = function(ctl)
        local create = ctl.env.CreateFrame
        ctl.env.CreateFrame = function(ftype, name, parent, template, ...)
          local frame = create(ftype, name, parent, template, ...)
          if name == FRAME then frame:SetPoint("TOPLEFT", ctl.env.UIParent, "TOPLEFT", 0, 0) end -- the cache's place
          return frame
        end
      end })
    T.eq(#c.frame.__points, 1, "one anchor")
    for k, v in ipairs({ "CENTER", c.env.UIParent, "CENTER", 10, -20 }) do
      T.truthy(c.frame.__points[1][k] == v, "the saved place, value " .. k)
    end
    T.deepEq(lastCall(c.frame, "SetUserPlaced"), { false }, "out of the cache")
  end)
end)

T.describe("The Watch view and a read-only save (a newer version's)", function()
  T.it("writes nothing into it, whatever the view does", function()
    local function future() return { schema = 99, ui = { renderMode = "models", tank = { w = 600, h = 400 } } } end
    local c = client({ char = future() })
    T.truthy(c.ns.readOnly)
    local g = grip(c)
    c.ctl.slash("")
    g:GetScript("OnMouseDown")(g, "LeftButton") -- a resize under way
    c.ctl.slash("watch") -- ends it, which saves a layout in a writable save
    click(c.win.lantern)
    click(c.win.lantern)
    pressEscape(c.env)
    T.deepEq(c.env.AzerothAquariumCharDB, future(), "the character save")
    T.eq(#c.ctl.errors, 0)
  end)
end)
