-- Our Blizzlike Settings category (docs/design/ui-style.md row 27; docs/design/asap-plan.md section 2.2): one vertical
-- layout, "Azeroth Aquarium".
-- "When AFK" (docs/design/owner-forks.md#decided-afk-choice-2026-12-07: pause the tank, or keep watch; Pause is the default:
-- #decided-round3-defaults-2026-12-07), "Sounds" (ui-style.md Rule 5's one mute), "Toasts and banners" and "Fishing row"
-- (docs/design/owner-forks.md#decided-line-home-2026-12-25: its words can be switched off) are account-wide,
-- AzerothAquariumDB.settings.afk, .sound, .popups and .line (Core/SavedData.lua), and the client's Settings system reads and
-- writes them there itself (AddOnSettingMixin: UI/Blizzard_Settings_Shared/Blizzard_Setting.lua:388-445). Nothing pops up to
-- offer the choice of "When AFK": the lantern's tooltip names it and says where it lives (UI/TankWindow.lua).
-- The others of Living Barrel (docs/design/ui-style.md section 3, Options; docs/design/gdd.md:714) are read and written by
-- functions of ours: the Keep rule and the hunger reminder for the account, the tank's look and its most 3D models for the
-- character, and in a dev build the fast care clock for nobody.
-- Evidence: stub-verified only (tests/test_watch.lua, tests/test_options.lua). That Forever shows the category is ui-style.md
-- section 9, probe 8.
local _, ns = ...
local Env = ns.Env

local Options = {}
ns.Options = Options
ns.RegisterModule("Options", Options)

Options.CATEGORY = "Azeroth Aquarium"

-- The "When AFK" choices, in the dropdown's order, each with the line its tooltip shows (Blizzard_Settings.lua:420-467).
local PAUSE = { value = "pause", label = "Pause the tank",
  tooltip = "While you are AFK the tank pauses, as when you log out. Nothing opens." }
local WATCH = { value = "watch", label = "Keep watch",
  tooltip = "When you go AFK, the tank opens full screen in its night Watch view. Moving, casting or Escape closes it." }
Options.AFK_CHOICES = { PAUSE, WATCH }

-- The label of a "When AFK" value: Keep watch only when it says so, as Adapters/Away.lua reads the saved choice.
function Options.AfkLabel(value)
  return (value == "watch" and WATCH or PAUSE).label
end

-- The "Keep rule" choices (docs/design/gdd.md:277-281). "Ask me" was dropped:
-- docs/design/owner-forks.md#decided-small-answers-2026-12-25.
local KEEP_CHOICES = {
  { value = "rule", label = "Keep the notable",
    tooltip = "Keep any fish while the tank has room. Reserve places go to the first live catch of each species, first sheens, "
      .. "first grades from Hefty up, Rare or better fish and Lunkers. The rest go back for 1 extra Glimmer and 1 XP." }, -- room: a free place on display (K43)
  { value = "all", label = "Keep everything", tooltip = "Every fish, while there is room." },
}

-- The "Tank look" choices: the names that a player reads for ns.TankWindow.RENDER_MODES.
local LOOK_CHOICES = {
  { value = "2d", label = "2D icons", tooltip = "Each fish is its item's icon." },
  { value = "scene", label = "3D scene", tooltip = "The fish are 3D models in one scene." },
  { value = "models", label = "3D models", tooltip = "Each fish is a 3D model of its own." },
}

-- TUNABLE: a number that no document gives. Provisional default.
local TUNABLE = {
  provisional = true,
  mostModels = 30, -- where the slider ends: at the most that /aquarium bench tries (Capture/Bench.lua)
}
Options.TUNABLE = TUNABLE

-- A setting's variable must not clash with another addon's, so it carries the addon's name (Blizzard_Setting.lua:391-392).
local VARIABLE = "AzerothAquarium_"

-- What registering uses (Blizzard_Settings.lua:11-16, 134-138, 154-156, 174-176, 257-261, 388-390, 410-414): all of it,
-- or the category is not registered at all.
local NEEDED = { "RegisterVerticalLayoutCategory", "RegisterAddOnSetting", "CreateControlTextContainer", "CreateDropdown",
  "CreateCheckbox", "RegisterAddOnCategory" }

-- Whether the client's Settings has all these functions.
local function has(names)
  for _, name in ipairs(names) do
    if type(Env.resolve("Settings." .. name)) ~= "function" then return false end
  end
  return true
end

-- A dropdown's options, built as Blizzard's own dropdowns build theirs (Blizzard_ImplementationReadme.lua:177-183).
local function options(choices)
  return function()
    local container = Settings.CreateControlTextContainer()
    for _, choice in ipairs(choices) do container:Add(choice.value, choice.label, choice.tooltip) end
    return container:GetData()
  end
end

-- The slider's places, or nil when the client cannot make it. It stops only at its steps, so the cap stays a whole number
-- (UI/Blizzard_SharedXML/Shared/Slider/MinimalSlider.xml:6). The number stands to its right, as beside Blizzard's own.
local function modelRange()
  local right = Env.resolve("MinimalSliderWithSteppersMixin.Label.Right")
  if not right or not has({ "CreateSlider", "CreateSliderOptions" }) then return nil end
  local range = Settings.CreateSliderOptions(0, TUNABLE.mostModels, 1)
  if type(range.SetLabelFormatter) ~= "function" then return nil end
  range:SetLabelFormatter(right)
  return range
end

-- The settings that are no plain value of the account's table. The client calls get whenever it shows the control, and set
-- when the player changes it (ProxySettingMixin: Blizzard_Setting.lua:326-362). Each takes effect at once.
local function addProxies(category, saved)
  local VarType, window = Settings.VarType, ns.TankWindow
  local function proxy(variable, varType, name, default, get, set)
    return Settings.RegisterProxySetting(category, VARIABLE .. variable, varType, name, default, get, set)
  end
  -- A slash command changes some of them too, perhaps while the panel is open. Then its control reads the value again
  -- (Blizzard_Settings.lua:206-211).
  local function follow(owner, method, variable)
    hooksecurefunc(owner, method, function() Env.call("Settings.NotifyUpdate", VARIABLE .. variable) end)
  end

  -- A number, 0 or 1, and a checkbox takes only a boolean (Blizzard_Settings.lua:365).
  Settings.CreateCheckbox(category, proxy("HungerReminder", VarType.Boolean, "Hunger reminder", true,
    function() return saved.verbosity ~= 0 end, function(on) saved.verbosity = on and 1 or 0 end),
    "Say in the chat when a fish is getting hungry.")

  -- A saved word that is neither reads as "rule" and is left as it is (docs/design/living-barrel.md section 8). Read by the
  -- client itself, as "afk" is, it would show as "Custom" (Blizzard_Settings.lua:572).
  Settings.CreateDropdown(category, proxy("KeepRule", VarType.String, "Keep rule", "rule",
    function() return saved.keep.mode == "all" and "all" or "rule" end, function(mode) saved.keep.mode = mode end),
    options(KEEP_CHOICES), "Which of the fish you catch stay with you.")

  Settings.CreateDropdown(category, proxy("TankLook", VarType.String, "Tank look", "2d",
    function() return window:GetRenderMode() end, function(mode) window:SetRenderMode(mode) end),
    options(LOOK_CHOICES), "How the tank draws its fish, for this character. Try /aquarium bench first.")
  follow(window, "SetRenderMode", "TankLook")

  local range = modelRange()
  if range then
    Settings.CreateSlider(category, proxy("MostModels", VarType.Number, "Most 3D models", ns.Renderer3D.DEFAULT_CAP,
      function() return window:GetModelCap() end, function(n) window:SetModelCap(n) end), range,
      "How many fish are 3D models at once, for this character. The others stay icons. Try /aquarium bench first.")
  end

  -- /aquarium fast as a checkbox (Main.lua). There is no game yet when the client asks before the character's login.
  if ns.VERSION == "dev" then
    Settings.CreateCheckbox(category, proxy("FastClock", VarType.Boolean, "Fast care clock", false,
      function() return ns.game ~= nil and ns.Living.View().fast end, ns.Living.SetFast),
      "Hunger and care run 20 times as fast until the interface loads again. For testing, in dev builds only.")
    follow(ns.Living, "SetFast", "FastClock")
  end
end

-- After saved data loads (Main.lua runs every module's OnAddonLoaded then). Not while the save is a newer version's
-- (read-only): registering writes a missing default into the table, and the panel would write the rest.
function Options:OnAddonLoaded()
  if ns.readOnly or not has(NEEDED) or type(Env.resolve("Settings.VarType")) ~= "table" then return end
  local saved = type(ns.db) == "table" and ns.db.settings
  if type(saved) ~= "table" then return end
  local VarType = Settings.VarType
  local category = Settings.RegisterVerticalLayoutCategory(Options.CATEGORY)
  local afk = Settings.RegisterAddOnSetting(category, VARIABLE .. "WhenAFK", "afk", saved, VarType.String, "When AFK",
    PAUSE.value)
  -- The panel writes the table itself; Sim/Away takes the new choice from here (Blizzard_Setting.lua:265-269).
  afk:SetValueChangedCallback(function(_, value) ns.Away.SetChoice(value) end)
  Settings.CreateDropdown(category, afk, options(Options.AFK_CHOICES), "What the tank does while you are away from the keyboard.")
  local sound = Settings.RegisterAddOnSetting(category, VARIABLE .. "Sounds", "sound", saved, VarType.Boolean, "Sounds", true)
  Settings.CreateCheckbox(category, sound, "Play the sounds of the tank, its toasts and its banners.")
  -- UI/Popups.lua reads it at each popup.
  local popups = Settings.RegisterAddOnSetting(category, VARIABLE .. "Popups", "popups", saved, VarType.Boolean,
    "Toasts and banners", true)
  Settings.CreateCheckbox(category, popups, "Show a toast for a notable catch, and a banner for a new Keeper level.")
  local line = Settings.RegisterAddOnSetting(category, VARIABLE .. "FishingRow", "line", saved, VarType.Boolean, "Fishing row",
    true)
  -- It is written by then (Blizzard_Setting.lua:124-137).
  line:SetValueChangedCallback(function() ns.LineEars.Refresh() end)
  Settings.CreateCheckbox(category, line, "A small row of words that says what your next press does, then what you caught. "
    .. "Move it in Edit Mode. No addon can tell when a fish bites. This one does not either.")
  if has({ "RegisterProxySetting" }) then addProxies(category, saved) end
  Settings.RegisterAddOnCategory(category)
  self.category = category
end
