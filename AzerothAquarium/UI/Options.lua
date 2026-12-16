-- Our Blizzlike Settings category (docs/design/ui-style.md row 27; docs/design/asap-plan.md section 2.2): one vertical
-- layout, "Azeroth Aquarium", holding "When AFK" (docs/design/owner-forks.md#decided-afk-choice-2026-12-07: pause the
-- tank, or keep watch; Pause is the default: #decided-round3-defaults-2026-12-07) and "Sounds" (ui-style.md Rule 5's one
-- mute). Both are account-wide, AzerothAquariumDB.settings.afk and .sound (account schema 4, Core/SavedData.lua), and the
-- client's Settings system reads and writes them there itself (AddOnSettingMixin:
-- UI/Blizzard_Settings_Shared/Blizzard_Setting.lua:388-445). Nothing pops up to offer the choice: the lantern's tooltip
-- names it and says where it lives (UI/TankWindow.lua).
-- Evidence: stub-verified only (tests/test_watch.lua). That Forever shows the category is ui-style.md section 9, probe 8.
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

-- A setting's variable must not clash with another addon's, so it carries the addon's name (Blizzard_Setting.lua:391-392).
local AFK_VARIABLE, SOUND_VARIABLE = "AzerothAquarium_WhenAFK", "AzerothAquarium_Sounds"

-- What registering uses (Blizzard_Settings.lua:11-16, 134-138, 154-156, 174-176, 257-261, 388-390, 410-414): all of it,
-- or the category is not registered at all.
local NEEDED = { "Settings.RegisterVerticalLayoutCategory", "Settings.RegisterAddOnSetting",
  "Settings.CreateControlTextContainer", "Settings.CreateDropdown", "Settings.CreateCheckbox",
  "Settings.RegisterAddOnCategory" }

local function settingsPresent()
  for _, path in ipairs(NEEDED) do
    if type(Env.resolve(path)) ~= "function" then return false end
  end
  return type(Env.resolve("Settings.VarType")) == "table"
end

-- The dropdown's options, built as Blizzard's own dropdowns build theirs (Blizzard_ImplementationReadme.lua:177-183).
local function afkOptions()
  local container = Settings.CreateControlTextContainer()
  for _, choice in ipairs(Options.AFK_CHOICES) do container:Add(choice.value, choice.label, choice.tooltip) end
  return container:GetData()
end

-- After saved data loads (Main.lua runs every module's OnAddonLoaded then). Not while the save is a newer version's
-- (read-only): registering writes a missing default into the table, and the panel would write the rest.
function Options:OnAddonLoaded()
  if ns.readOnly or not settingsPresent() then return end
  local saved = type(ns.db) == "table" and ns.db.settings
  if type(saved) ~= "table" then return end
  local VarType = Settings.VarType
  local category = Settings.RegisterVerticalLayoutCategory(Options.CATEGORY)
  local afk = Settings.RegisterAddOnSetting(category, AFK_VARIABLE, "afk", saved, VarType.String, "When AFK",
    PAUSE.value)
  -- The panel writes the table itself; Sim/Away takes the new choice from here (Blizzard_Setting.lua:265-269).
  afk:SetValueChangedCallback(function(_, value) ns.Away.SetChoice(value) end)
  Settings.CreateDropdown(category, afk, afkOptions, "What the tank does while you are away from the keyboard.")
  local sound = Settings.RegisterAddOnSetting(category, SOUND_VARIABLE, "sound", saved, VarType.Boolean, "Sounds", true)
  Settings.CreateCheckbox(category, sound, "Play the tank window's open and close sounds.")
  Settings.RegisterAddOnCategory(category)
  self.category = category
end
