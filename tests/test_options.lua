-- UI/Options.lua, the settings that Living Barrel adds to the Azeroth Aquarium category: the Keep rule, the toasts and
-- banners, the hunger reminder, the tank's look, its most 3D models, and a dev build's fast care clock (docs/design/
-- ui-style.md section 3, Options, and row 27; docs/design/gdd.md:714); and the Line Home's one, the fishing row (docs/design/
-- fishing-moment.md section 6). When AFK and Sounds are in tests/test_watch.lua.
-- Driven as a player does it, by the controls of the panel, and seen where he sees it: in what he catches, reads and looks at.
-- Stub-verified only: that Forever shows the category is ui-style.md section 9, probe 8.
-- A login takes 25 ms here, so tests share a client where they can.
local T = ...
local W = dofile("tests/stubs/wow_env.lua")

local SMALLFISH, MACKEREL = 6291, 6303 -- Data/Catalog.lua
local TOAST = 51402 -- the lesser loot toast's sound (docs/design/ui-style.md row 18)

-- A fake of the client's Settings API, from its own source (UI/Blizzard_Settings_Shared/, Forever @ d9c22e3; S = Blizzard_
-- Setting.lua, B = Blizzard_Settings.lua). ctl.api cannot check these names, since the dump lists Settings as an open table. So
-- the fake takes each function's own argument order and types, and acts as the client's code does. lacks[name]: this client
-- has no such function. A control reads its setting as the player opens the panel, and after that shows what it is told.
local function fakeSettings(env, ctl, lacks)
  local RADIO = 1 -- Settings.ControlType.Radio (B:27)
  local panel = { categories = {}, addOns = {}, settings = {}, calls = 0, RADIO = RADIO }
  local function api(name, fn)
    if lacks[name] then return end
    ctl.api("Settings." .. name, function(...)
      panel.calls = panel.calls + 1
      return fn(...)
    end)
  end
  local function category(value) assert(type(value) == "table" and value.controls, "a category is needed") end
  -- SettingMixin (S:66-269) over the getter and setter of either kind of setting.
  local function register(owner, variable, varType, name, default, get, set)
    category(owner)
    assert(type(variable) == "string" and type(name) == "string", "variable and name are strings (S:31-41)")
    assert(varType == "string" or varType == "boolean" or varType == "number", "a Settings.VarType (B:11-16)")
    assert(type(default) == varType, "the default is of the setting's type (S:46-51)")
    assert(not panel.settings[variable], "previously registered (Blizzard_SettingsPanel.lua:754-758)")
    local setting, locked, heard = { category = owner }, false, {}
    panel.settings[variable] = setting
    local function trigger(value) for _, callback in ipairs(heard) do callback(setting, value) end end
    function setting.GetName() return name end
    function setting.GetVariableType() return varType end
    function setting.GetValue() return get() end
    function setting.SetValue(_, value) -- S:100-137
      if locked then return end
      if get() ~= value then
        assert(type(value) == varType, "SetValue requires the setting's type (S:53-57)")
        locked = true
        set(value)
        locked = false
      end
      trigger(value)
    end
    function setting.NotifyUpdate() trigger(get()) end -- S:185-188
    function setting.SetValueToDefault() setting:SetValue(default) end -- S:139-148
    function setting.SetValueChangedCallback(_, callback) heard[#heard + 1] = callback end -- S:265-269
    return setting
  end
  api("RegisterVerticalLayoutCategory", function() -- B:154-156
    local new = { controls = {} }
    panel.categories[#panel.categories + 1] = new
    return new, {}
  end)
  api("RegisterAddOnCategory", function(own) -- B:134-138
    category(own)
    panel.addOns[#panel.addOns + 1] = own
  end)
  api("NotifyUpdate", function(variable) -- B:206-211
    if panel.settings[variable] then panel.settings[variable]:NotifyUpdate() end
  end)
  api("RegisterAddOnSetting", function(owner, variable, key, tbl, varType, name, default) -- B:174-176; S:388-445
    assert(type(tbl) == "table", "'variableTbl' argument must be a table.")
    if tbl[key] == nil then tbl[key] = default end
    return register(owner, variable, varType, name, default, function() return tbl[key] end, function(v) tbl[key] = v end)
  end)
  api("RegisterProxySetting", function(owner, variable, varType, name, default, get, set) -- B:178-180; S:326-362
    return register(owner, variable, varType, name, default, get, set)
  end)
  api("CreateControlTextContainer", function() -- B:236-265
    local data = {}
    return { GetData = function() return data end, Add = function(_, value, label, tooltip)
      data[#data + 1] = { text = label, label = label, tooltip = tooltip, value = value, controlType = RADIO }
    end }
  end)
  local function control(kind, owner, setting, tooltip, options)
    category(owner)
    assert(setting.category == owner, "a setting of this category")
    assert(type(tooltip) == "string" and tooltip ~= "", "ours all say what they are for")
    local one = { kind = kind, name = setting:GetName(), setting = setting, tooltip = tooltip, options = options }
    owner.controls[#owner.controls + 1] = one
    setting:SetValueChangedCallback(function(_, value) one.shown = value end) -- Blizzard_SettingControls.lua:524
  end
  api("CreateCheckbox", function(owner, setting, tooltip) -- B:388-390, 365
    assert(setting:GetVariableType() == "boolean", "a checkbox needs a boolean")
    control("checkbox", owner, setting, tooltip)
  end)
  api("CreateDropdown", function(owner, setting, options, tooltip) -- B:410-414; each menu asks for its options anew: B:524-526
    control("dropdown", owner, setting, tooltip, assert(options, "options are needed"))
  end)
  api("CreateSliderOptions", function(min, max, rate) -- B:309-315; SetLabelFormatter: B:302-307
    local options = { min = min or 0, max = max or 1, steps = rate and (max - min) / rate or 100, labels = {} }
    function options.SetLabelFormatter(_, label, format) options.labels[label] = format or function(n) return n end end
    if lacks.SetLabelFormatter then options.SetLabelFormatter = nil end
    return options
  end)
  api("CreateSlider", function(owner, setting, options, tooltip) -- B:404-408, 370
    assert(setting:GetVariableType() == "number" and options, "a slider needs a number and options")
    control("slider", owner, setting, tooltip, options)
  end)
  rawget(env, "Settings").VarType = { Boolean = "boolean", String = "string", Number = "number" } -- B:11-16
  -- UI/Blizzard_SharedXML/Shared/Slider/MinimalSlider.lua:43
  if not lacks.MinimalSliderWithSteppersMixin then env.MinimalSliderWithSteppersMixin = { Label = { Left = 1, Right = 2 } } end
  return panel
end

-- A client that logs in, out of combat and outside instances. opts:
--   account, char   the saved variables (a first login when left out)
--   version         the release tag that the packager writes (a dev build when left out: Core/Init.lua)
--   lacks           names of Settings functions that the client does not have
--   early(c)        runs when the addon has loaded, and the character has not logged in yet
local function client(opts)
  opts = opts or {}
  local env, ctl = W.new()
  local lacks = {}
  for _, name in ipairs(opts.lacks or {}) do lacks[name] = true end
  local c = { env = env, ctl = ctl, sounds = {}, caught = {} }
  ctl.api("PlaySound", function(kit) c.sounds[#c.sounds + 1] = kit end)
  ctl.api("InCombatLockdown", function() return false end)
  ctl.api("IsInInstance", function() return false, "none" end)
  c.panel = fakeSettings(env, ctl, lacks)
  c.ns = W.loadAddon(env, nil, { AzerothAquariumDB = opts.account, AzerothAquariumCharDB = opts.char })
  if opts.version then c.ns.VERSION = opts.version end
  ctl.fire("ADDON_LOADED", "AzerothAquarium")
  if opts.early then opts.early(c) end
  ctl.fire("PLAYER_LOGIN")
  c.ns.bus:On("LIVING_CATCH", function(result) c.caught[#c.caught + 1] = result end)
  return c
end

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = copy(v) end
  return out
end

-- He opens the panel at our category, the only one we have. Returns its controls, from the top. No setting is without one.
local function open(c)
  local panel, settings = c.panel, 0
  T.deepEq({ #panel.categories, #panel.addOns }, { 1, 1 })
  T.eq(panel.addOns[1], panel.categories[1])
  local controls = panel.addOns[1].controls
  for _, one in ipairs(controls) do one.shown = one.setting:GetValue() end
  for _ in pairs(panel.settings) do settings = settings + 1 end
  T.eq(settings, #controls)
  return controls
end

local function control(c, name)
  for _, one in ipairs(open(c)) do if one.name == name then return one end end
  error("the panel has no control " .. name, 2)
end

-- What a control shows as the panel opens.
local function shows(c, name) return control(c, name).shown end

-- The player's hand: he picks an entry of a dropdown by its label, or clicks a checkbox.
local function pick(c, name, label)
  local one = control(c, name)
  for _, option in ipairs(one.options()) do
    if option.label == label then
      T.eq(option.controlType, c.panel.RADIO, "else the client refuses it (Blizzard_Settings.lua:527-552)")
      return one.setting:SetValue(option.value)
    end
  end
  error(name .. " offers no " .. label, 2)
end

local function tick(c, name, on)
  local one = control(c, name)
  T.eq(one.kind, "checkbox")
  one.setting:SetValue(on)
end

-- The label that a dropdown shows for its value: the client looks it up among the entries (Blizzard_Settings.lua:524-545).
local function label(c, name)
  for _, option in ipairs(control(c, name).options()) do
    if option.value == shows(c, name) then return option.label end
  end
end

-- He drags a slider, which stops only at its steps (UI/Blizzard_SharedXML/Shared/Slider/MinimalSlider.xml:6).
local function slide(c, name, n)
  local one = control(c, name)
  local options = one.options
  T.eq(one.kind, "slider")
  local step = (options.max - options.min) / options.steps
  assert(n >= options.min and n <= options.max and (n - options.min) % step == 0, "the slider has no such place")
  one.setting:SetValue(n)
end

-- One confirmed fish, as Adapters/Catch.lua brings it. Returns what became of it.
local function catch(c, itemID)
  c.ns.bus:Emit("CATCH_CONFIRMED", { itemID = itemID, qty = 1, quality = 1 })
  return c.caught[#c.caught]
end

T.describe("The Keep rule", function()
  local c = client()
  local settings = c.env.AzerothAquariumDB.settings

  -- "Ask me" was dropped for good (docs/design/owner-forks.md#decided-small-answers-2026-12-25).
  T.it("has two choices, and each says what it does", function()
    local said = {}
    for i, option in ipairs(control(c, "Keep rule").options()) do said[i] = { option.value, option.label, option.tooltip } end
    T.deepEq(said, {
      { "rule", "Keep the notable",
        "Keep any fish while the tank has room. Reserve places go to the first live catch of each species, first sheens, "
          .. "first grades from Hefty up, Rare or better fish and Lunkers. The rest go back for 1 extra Glimmer and 1 XP." },
      { "all", "Keep everything", "Every fish, while there is room." },
    })
  end)

  T.it("decides from the next catch on", function()
    T.eq(shows(c, "Keep rule"), "rule")
    local n = 0
    repeat n = n + 1 until catch(c, SMALLFISH).reason == "repeat" or n == 20 -- the tank's four places are taken first
    T.deepEq({ c.caught[n].action, c.caught[n].reason }, { "restock", "repeat" })
    pick(c, "Keep rule", "Keep everything")
    T.eq(settings.keep.mode, "all")
    for _ = 1, 3 do
      local result = catch(c, SMALLFISH)
      T.deepEq({ result.action, result.reason }, { "reserve", "all" })
    end
    pick(c, "Keep rule", "Keep the notable")
    T.eq(settings.keep.mode, "rule")
    for _ = 1, 3 do T.truthy(catch(c, SMALLFISH).reason ~= "all") end
    T.deepEq(c.ctl.errors, {})
  end)

  -- docs/design/living-barrel.md section 8: such a word "reads as "rule" and is left as it is".
  T.it("shows the rule for a saved word that it does not know, and leaves that word alone", function()
    local odd = client({ account = { schema = 5, settings = { keep = { mode = "ask" } } } })
    local keep = odd.env.AzerothAquariumDB.settings.keep
    T.eq(shows(odd, "Keep rule"), "rule")
    T.eq(keep.mode, "ask")
    pick(odd, "Keep rule", "Keep everything")
    T.eq(keep.mode, "all")
  end)
end)

T.describe("Toasts and banners, and the hunger reminder", function()
  local c = client()
  local settings = c.env.AzerothAquariumDB.settings

  T.it("no toast comes with the next catch once they are off, and one comes again once they are on", function()
    local function toasts(itemID)
      c.sounds = {}
      T.eq(catch(c, itemID).firsts.species, true)
      local n = 0
      for _, kit in ipairs(c.sounds) do if kit == TOAST then n = n + 1 end end
      return n
    end
    T.eq(shows(c, "Toasts and banners"), true)
    tick(c, "Toasts and banners", false)
    T.eq(settings.popups, false)
    T.eq(toasts(SMALLFISH), 0)
    tick(c, "Toasts and banners", true)
    T.eq(settings.popups, true)
    T.eq(toasts(MACKEREL), 1)
    T.deepEq(c.ctl.errors, {})
  end)

  -- docs/design/gdd.md:326: one reminder, "governed by a verbosity setting".
  T.it("the line in the chat goes with the hunger reminder, and is saved as the verbosity 0 or 1", function()
    local function lines()
      local before = #c.ctl.printed
      c.ns.bus:Emit("LIVING_REMINDER")
      return #c.ctl.printed - before
    end
    T.eq(shows(c, "Hunger reminder"), true)
    T.eq(lines(), 1)
    tick(c, "Hunger reminder", false)
    T.eq(settings.verbosity, 0)
    T.eq(shows(c, "Hunger reminder"), false)
    T.eq(lines(), 0)
    tick(c, "Hunger reminder", true)
    T.eq(settings.verbosity, 1)
    T.eq(lines(), 1)
  end)
end)

-- docs/design/owner-forks.md#decided-line-home-2026-12-25, 3 B: "The words can be switched off."
T.describe("The fishing row", function()
  local POLE = 6256 -- a Fishing Pole: a weapon of the kind that Fishing asks for (tests/test_linerow.lua)
  local c = client({ early = function(c)
    c.ctl.items[POLE], c.ctl.equip[16] = { instant = { POLE, "", "", "", 0, 2, 20 } }, POLE
  end })

  -- Whether the row can be seen, once the 0.2 s are over in which it comes and goes.
  local function isThere()
    local row = c.env.AzerothAquariumLine
    for _ = 1, 5 do
      local update = row:IsVisible() and row:GetScript("OnUpdate")
      if update then update(row, 0.05) end
    end
    return row:IsVisible()
  end

  T.it("goes at once when he switches it off, and is back at once when he switches it on", function()
    local settings = c.env.AzerothAquariumDB.settings
    T.eq(shows(c, "Fishing row"), true)
    T.eq(isThere(), true, "he has a pole in his hand")
    tick(c, "Fishing row", false)
    T.eq(settings.line, false)
    T.eq(isThere(), false)
    tick(c, "Fishing row", true)
    T.eq(settings.line, true)
    T.eq(isThere(), true)
    T.deepEq(c.ctl.errors, {})
  end)

  -- docs/design/fishing-moment.md section 6 has the last two sentences.
  T.it("says what it is, how to move it, and that nobody can tell a bite", function()
    T.eq(control(c, "Fishing row").tooltip, "A small row of words that says what your next press does, then what you caught. "
      .. "Move it in Edit Mode. No addon can tell when a fish bites. This one does not either.")
  end)
end)

T.describe("The tank's look and its most 3D models", function()
  local c = client()
  local win = c.ns.TankWindow

  T.it("offers the three looks, drawn at once and saved for this character alone", function()
    local labels = {}
    for i, option in ipairs(control(c, "Tank look").options()) do labels[i] = option.label end
    T.deepEq(labels, { "2D icons", "3D scene", "3D models" })
    T.eq(label(c, "Tank look"), "2D icons")
    T.eq(c.env.AzerothAquariumCharDB.ui.renderMode, nil, "looking at it saves nothing")
    for _, look in ipairs({ { "3D scene", "scene" }, { "3D models", "models" }, { "2D icons", "2d" } }) do
      local name, mode = unpack(look)
      pick(c, "Tank look", name)
      T.eq(win:GetRenderMode(), mode)
      T.eq(c.env.AzerothAquariumCharDB.ui.renderMode, mode)
      T.eq(label(c, "Tank look"), name)
    end
    T.eq(c.env.AzerothAquariumDB.settings.renderMode, nil)
    local look = control(c, "Tank look")
    c.ctl.slash("render models")
    T.eq(look.shown, "models", "the panel is open while he types the command")
  end)

  T.it("draws from 0 to 30 models, one by one, and shows the number beside the slider", function()
    local options = control(c, "Most 3D models").options
    T.eq(shows(c, "Most 3D models"), 12)
    T.eq(c.env.AzerothAquariumCharDB.ui.modelCap, nil, "looking at it saves nothing")
    T.deepEq({ options.min, options.max, options.steps }, { 0, 30, 30 })
    T.eq(options.labels[2](7), 7, "to its right")
    for _, n in ipairs({ 30, 0, 5 }) do
      slide(c, "Most 3D models", n)
      T.eq(win:GetModelCap(), n)
      T.eq(c.env.AzerothAquariumCharDB.ui.modelCap, n)
      T.eq(shows(c, "Most 3D models"), n)
    end
    T.deepEq(c.ctl.errors, {})
  end)

  -- No command of ours saves more than 30. The number says what the tank does; Blizzard's slider then stands at its end.
  T.it("shows a larger number, saved by hand, as it is", function()
    c.env.AzerothAquariumCharDB.ui.modelCap, win.modelCap = 42, nil
    T.eq(shows(c, "Most 3D models"), 42)
    T.eq(win:GetModelCap(), 42)
    slide(c, "Most 3D models", 30)
    T.eq(c.env.AzerothAquariumCharDB.ui.modelCap, 30)
  end)

  -- docs/design/gdd.md:213, K34: the bench says whether the player's PC can afford 3D.
  T.it("sends the player to the bench first", function()
    for _, name in ipairs({ "Tank look", "Most 3D models" }) do
      T.truthy(control(c, name).tooltip:find("Try /aquarium bench first.", 1, true), name)
    end
  end)
end)

T.describe("The fast care clock (docs/design/gdd.md:714: debug time controls, dev builds)", function()
  T.it("speeds the care clock up and back in a dev build, as /aquarium fast does, and is never saved", function()
    local early
    local c = client({ early = function(c) early = shows(c, "Fast care clock") end })
    local name, view = "Fast care clock", c.ns.Living.View
    T.eq(early, false, "the client may ask before the character is in the world")
    catch(c, SMALLFISH)
    local account, character = copy(c.env.AzerothAquariumDB), copy(c.env.AzerothAquariumCharDB)
    T.eq(shows(c, name), false)
    tick(c, name, true)
    T.eq(view().fast, true)
    T.eq(shows(c, name), true)
    T.deepEq(c.env.AzerothAquariumDB, account)
    T.deepEq(c.env.AzerothAquariumCharDB, character)
    local box = control(c, name)
    c.ctl.slash("fast")
    T.eq(box.shown, false, "the panel is open while he types the command")
    c.ctl.slash("fast")
    T.eq(box.shown, true)
    tick(c, name, false)
    T.eq(view().fast, false)
    T.deepEq(c.env.AzerothAquariumDB, account)
    T.deepEq(c.ctl.errors, {})
  end)

  T.it("is not in a release", function()
    local c, names = client({ version = "v0.2.0" }), {}
    for i, one in ipairs(open(c)) do names[i] = one.name end
    T.deepEq(names, { "When AFK", "Sounds", "Toasts and banners", "Fishing row", "Hunger reminder", "Keep rule", "Tank look", "Most 3D models" })
  end)
end)

-- Every control, from the top, with the value it shows.
local function values(c)
  local out = {}
  for i, one in ipairs(open(c)) do out[i] = { one.kind, one.name, one.shown } end
  return out
end

local DEFAULTS = { { "dropdown", "When AFK", "pause" }, { "checkbox", "Sounds", true }, { "checkbox", "Toasts and banners", true },
  { "checkbox", "Fishing row", true }, { "checkbox", "Hunger reminder", true }, { "dropdown", "Keep rule", "rule" }, { "dropdown", "Tank look", "2d" },
  { "slider", "Most 3D models", 12 }, { "checkbox", "Fast care clock", false } }

T.describe("The panel from login to login", function()
  local account, character

  T.it("starts with the defaults, and keeps what the player changed, but for the fast clock", function()
    local c = client()
    T.deepEq(values(c), DEFAULTS)
    for variable in pairs(c.panel.settings) do -- one name for all addons (Blizzard_Setting.lua:390-392)
      T.truthy(variable:find("^AzerothAquarium_%a"), variable)
    end
    pick(c, "Keep rule", "Keep everything")
    tick(c, "Toasts and banners", false)
    tick(c, "Fishing row", false)
    tick(c, "Hunger reminder", false)
    pick(c, "Tank look", "3D scene")
    slide(c, "Most 3D models", 30)
    tick(c, "Fast care clock", true)
    account, character = copy(c.env.AzerothAquariumDB), copy(c.env.AzerothAquariumCharDB)
    T.deepEq(values(client({ account = account, char = character })), {
      { "dropdown", "When AFK", "pause" }, { "checkbox", "Sounds", true }, { "checkbox", "Toasts and banners", false },
      { "checkbox", "Fishing row", false }, { "checkbox", "Hunger reminder", false }, { "dropdown", "Keep rule", "all" }, { "dropdown", "Tank look", "scene" },
      { "slider", "Most 3D models", 30 }, { "checkbox", "Fast care clock", false } })
  end)

  -- Core/SavedData.lua mends the account's values; ns.TankWindow reads the character's with a check.
  T.it("shows the default for a damaged value at the next login, and Blizzard's Defaults button brings back every other", function()
    account.settings.keep, account.settings.popups, account.settings.verbosity, account.settings.line = 7, "no", 2, 0
    character.ui.renderMode, character.ui.modelCap = "hologram", 2.5
    local c = client({ account = account, char = character })
    T.deepEq(values(c), DEFAULTS)
    T.deepEq(c.env.AzerothAquariumDB.settings,
      { afk = "pause", sound = true, verbosity = 1, popups = true, line = true, feats = "all", goals = false, keep = { mode = "rule" }, places = {} })
    pick(c, "When AFK", "Keep watch")
    pick(c, "Keep rule", "Keep everything")
    pick(c, "Tank look", "3D models")
    slide(c, "Most 3D models", 0)
    for _, name in ipairs({ "Sounds", "Toasts and banners", "Fishing row", "Hunger reminder" }) do tick(c, name, false) end
    tick(c, "Fast care clock", true)
    for _, one in ipairs(open(c)) do one.setting:SetValueToDefault() end
    T.deepEq(values(c), DEFAULTS)
    T.eq(c.ns.Living.View().fast, false)
    T.deepEq(c.ctl.errors, {})
  end)
end)

T.describe("A client or a save that cannot take them all", function()
  T.it("gets the rest without a slider, whatever part of it is missing", function()
    for _, name in ipairs({ "CreateSlider", "CreateSliderOptions", "SetLabelFormatter", "MinimalSliderWithSteppersMixin" }) do
      local c, names = client({ lacks = { name } }), {}
      for i, one in ipairs(open(c)) do names[i] = one.name end
      T.deepEq(names, { "When AFK", "Sounds", "Toasts and banners", "Fishing row", "Hunger reminder", "Keep rule", "Tank look",
        "Fast care clock" }, name)
      T.deepEq(c.ctl.errors, {})
    end
  end)

  T.it("registers nothing beside a newer addon's save, of the account or of the character, and leaves both as they are", function()
    for _, schemas in ipairs({ { 99, 2 }, { 5, 99 } }) do
      local account = { schema = schemas[1], settings = { keep = { mode = "all" }, verbosity = 3 } }
      local character = { schema = schemas[2], ui = { renderMode = "scene" } }
      local before = { copy(account), copy(character) }
      local c = client({ account = account, char = character })
      T.eq(c.ns.readOnly, true)
      T.eq(c.panel.calls, 0)
      T.deepEq({ c.env.AzerothAquariumDB, c.env.AzerothAquariumCharDB }, before)
      T.deepEq(c.ctl.errors, {})
    end
  end)
end)
