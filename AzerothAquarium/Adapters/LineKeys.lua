-- WoW glue: the fishing row's keys. This file reads which key casts, how this player reels, and whether the game can be heard. Adapters/
-- Line.lua asks it for them through ns.LineEars.keys and tells the one ns.Line, whose header (Sim/Line.lua) says what each of them means.
-- Implements docs/design/owner-forks.md#decided-line-home-2026-12-25, step 1 ("the words"), by docs/design/fishing-moment.md section 4.
-- It only reads. It sets no key, no binding and no setting, and has no secure frame.
-- A wrong key is the worst that this row can say. So in doubt no key is named, and the row says what is true for everybody: "Cast", or
-- that the mouse can reel. Evidence: stub-verified only (tests/test_line_keys.lua). What nobody has seen yet names its probe
-- (fishing-moment.md section 11): P53 the interact key, P58 a gamepad, P63 other bars and macros.
-- How much may go wrong: everything is read again at each look of Adapters/Line.lua, so an event that is missing, told twice, late or
-- secret leaves a wrong key for a second at most, and so does what has no event at all: that he begins to swim or to type, say. The events
-- are there to be quicker than that. The short cooldown that all spells share is not asked for: right behind another spell the key works only
-- once that has run out. And a window can take a key for itself while it is open. isTaken() asks for those that are known, and nobody can
-- list them all: beside another one the row names the key that works again as that window closes.
-- In citations NOW/ is Blizzard's Forever source of build 1.60.1.71619 (docs/research/fishing-ui-addons.md, "Paths"), and FA/ is
-- ForeverAPI d7ba56e, docs/.
local _, ns = ...
local Env = ns.Env

local LineKeys = {}
ns.LineKeys = LineKeys
ns.RegisterModule("LineKeys", LineKeys)

local BUTTONS = 12 -- of a bar: NUM_ACTIONBAR_BUTTONS (NOW/Blizzard_ActionBar/Shared/ActionButtonUtil.lua:3)
local SLOTS = 15 * BUTTONS -- the last bar shows page 15 (NOW/Blizzard_ActionBar/Shared/MultiActionBars.lua:8)
local BOBBER = 35591 -- the object that the four casts summon (Data/FishingSpells.lua)

-- The folders of the addons that give a key to the cast or to the reel, or say what it does: every one of the archives read for
-- docs/research/fishing-ui-addons.md that does. Fishing Ace! was not unpacked, so its folder is not known.
local OTHERS = { "BetterFishing", "Angleur", "FishingMode", "FishingBuddy", "ForeverFishing", "FishFry", "OneCast", "SchmendrickFishingForever",
  "FishingForever", "ImprovedForever_Fishing", "WoWFishCounter", "Hooked", "FishingCompanion", "FishingAlert", "SuperRod", "SplashFish",
  "OneKeyFishing", "TresenFischer", "BayzUI-Fishing", "DaylightFishing", "FischSurvivors", "FishMate", "FishingJournal", "FishyWashy",
  "ForeverAngler", "LetsGoFish", "TheFishingLog", "TightLines" }

-- Blizzard's small windows that take keys for themselves: a number to type, or a key to bind (NOW/Blizzard_FrameXML/Mainline/
-- StackSplitFrame.lua:226, CoinPickupFrame.lua:153, NOW/Blizzard_QuickKeybind/QuickKeybind.lua:197).
local TAKERS = { "StackSplitFrame", "CoinPickupFrame", "QuickKeybindFrame" }

local taken -- whether a key may do nothing for him now, as of this read: isTaken()
local isAlone -- whether none of OTHERS is loaded, once that was asked
local heard -- { at, reaches = whether the key reaches the bobber, or nil: secret } by the last event, or nil: none came

-- Asking the client ------------------------------------------------------------------------------------------------------

-- Whether the client answers, and what. It does not when it lacks the function, when that fails, or when the answer is secret.
local function ask(path, ...)
  local failures = Env.failures[path]
  local value = Env.call(path, ...)
  if type(Env.resolve(path)) ~= "function" or Env.failures[path] ~= failures or Env.isSecret(value) then return false end
  return true, value
end

-- The answer, or nil when there is none.
local function answer(...)
  local _, value = ask(...)
  return value
end

-- A value that may be read, else nil: a secret must never be compared, looked up or handed on.
local function plain(v)
  if Env.isSecret(v) then return nil end
  return v
end

local function isSeen(frame) return plain(frame and frame:IsVisible()) == true end

-- Whether the client has no such window, or plainly does not show it.
local function isAway(name)
  local window = Env.resolve(name)
  return not window or plain(window:IsVisible()) == false
end

-- The key that casts -----------------------------------------------------------------------------------------------------

-- Whether a key may do nothing for him now: it can go to a dialog or a game window, as the options (ns.Popups.Blocked), to the text he
-- types, or to one of those three, and no spell can be cast while he casts another, a lure say. In doubt it does nothing.
local function isTaken()
  if ns.Popups.Blocked() then return true end
  local isKnown, focus = ask("GetCurrentKeyBoardFocus") -- the edit box he types in (FA/globals-undocumented.md:479)
  local isCastKnown, cast = ask("UnitCastingInfo", "player") -- a channel is none: Fishing breaks it
  if not isKnown or focus or not isCastKnown or cast then return true end
  for _, name in ipairs(TAKERS) do
    if not isAway(name) then return true end
  end
  return false
end

-- The short text of a key that does now what this command does, or nil. GetBindingAction(key, true) names what the key runs with every
-- override binding counted: another addon's, a vehicle's, a macro addon's. A gamepad's key counts for none (P58).
local function keyOf(command)
  if taken then return nil end
  local keys = { Env.call("GetBindingKey", command) }
  for i = 1, table.maxn(keys) do
    local key = plain(keys[i])
    if key then
      local isKnown, isGamepad = ask("IsBindingForGamePad", key)
      local text = isKnown and not isGamepad and answer("GetBindingAction", key, true) == command and answer("GetBindingText", key, 1)
      if text and text ~= "" then return text end
    end
  end
  return nil
end

-- The action slots that hold Fishing, as a set, and whether every search was answered. One that finds nothing gives no value at all
-- (FA/systems/ActionBar.md:122-124; NOW/Blizzard_ActionBar/Shared/ActionButtonUtil.lua:111-114). The Mkb set leaves out a gamepad's.
local function findSlots()
  local slots, isSure = {}, true
  for spell in pairs(ns.FISHING_CASTS) do
    local isKnown, found = ask("C_ActionBar.FindSpellActionButtons", spell, Env.resolve("Enum.ActionBarSet.Mkb"))
    isSure = isSure and isKnown
    for _, slot in ipairs(found or {}) do
      if Env.isSecret(slot) then isSure = false else slots[slot] = true end
    end
  end
  return slots, isSure
end

-- The key of a button that he can see, that holds Fishing now and that would do something: Blizzard draws the others dark (NOW/
-- Blizzard_ActionBar/Shared/ActionButton.lua:721-734), as for one who is dead. Each of its buttons knows its own slot, so pages,
-- stances and hidden bars need no case of their own; its key as the same file finds it (480-501). On another addon's bar, or in a macro, it
-- is not found (P63).
local function buttonKey(slots)
  for _, bar in ipairs(Env.resolve("ActionButtonUtil.ActionBarButtonNames") or {}) do
    for n = 1, BUTTONS do
      local name = bar .. n
      local button = Env.resolve(name)
      local slot = plain(button and button.action)
      if slots[slot] and isSeen(button) and answer("C_ActionBar.IsUsableAction", slot) == true then
        local key = keyOf(button.bindingAction) or keyOf("CLICK " .. name .. ":LeftButton")
        if key then return key end
      end
    end
  end
  return nil
end

local function isLearned()
  for spell in pairs(ns.FISHING_CASTS) do
    if answer("C_SpellBook.IsSpellKnown", spell, Env.resolve("Enum.SpellBookSpellBank.Player")) == true then return true end
  end
  return false
end

-- Whether a macro may cast it, for all we know.
local function mayBeMacro()
  for slot = 1, SLOTS do
    local isKnown, kind = ask("GetActionInfo", slot)
    if not isKnown or kind == "macro" then return true end
  end
  return false
end

-- "On no bar" sends him to the Professions window, so it takes certainty: he has learned Fishing, has not cast it by a way that we do not
-- know, neither a slot, a macro nor another addon's bars can hold it, and the window opens for him. It does not for one who is dead, nor
-- beside a window that wants the screen for itself (NOW/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua:211-222).
local function readButton(hasCast)
  local slots, isSure = findSlots()
  if next(slots) then
    local key = buttonKey(slots)
    return key and { key = key } or nil
  end
  if not isSure or hasCast or answer("UnitIsDead", "player") ~= false or not isLearned() or not isSeen(Env.resolve("MainActionBar"))
    or mayBeMacro() then return nil end
  -- NOW/Blizzard_FrameXML/Bindings_Camelot.xml:1210. The key closes the window when it is open (NOW/Blizzard_ProfessionsBook/
  -- Blizzard_ProfessionsBook_Bootstrap.lua:7-20).
  local opens = isAway("ProfessionsFrame") and answer("CanOpenPanels") == true
  return { none = true, book = opens and keyOf("TOGGLEPROFESSIONBOOK") or nil }
end

-- How he reels -----------------------------------------------------------------------------------------------------------

-- By the game's own Interact Key when he switched it on for the keyboard, 2 or 3 (FA/cvars.md:1544), and bound it (INTERACTTARGET:
-- NOW/Blizzard_FrameXML/Bindings_Camelot.xml:1140). Else by the mouse, which always can.
local function readReel()
  local setting = answer("C_CVar.GetCVar", "SoftTargetInteract")
  local key = (setting == "2" or setting == "3") and keyOf("INTERACTTARGET")
  return key and { key = key } or { mouse = true }
end

-- Whether this is the bobber, or nil when that is secret. No target, or any other, is none.
local function isBobber(guid)
  if Env.isSecret(guid) then return nil end
  local kind, id = Env.guidKind(guid)
  return kind == "GameObject" and id == BOBBER
end

-- Whether the interact key reaches the bobber, or nil: unknown. The unit token is asked each time. Where the last event since the line
-- went out does not say the same, one of the two is late, wrong or secret, and nobody knows more. The key itself acts on another token,
-- "anyinteract" (NOW/Blizzard_FrameXML/Bindings_Camelot.xml:1140-1142), which can be his target: unless that is the bobber too, the key is not
-- named, and the mouse stands there. Which of the two the client takes, and that the key reaches it with the stock range and arc, is P53.
local function readReach(outAt)
  local isKnown, guid = ask("UnitGUID", "softinteract")
  local reaches = isKnown and isBobber(guid)
  if not isKnown or outAt and heard and heard.at > outAt and heard.reaches ~= reaches then return nil end
  if reaches and not isBobber(answer("UnitGUID", "anyinteract")) then return nil end
  return reaches
end

-- Whether he can hear the splash ----------------------------------------------------------------------------------------

-- Every sound off, the effects off, or one of the two volumes at 0 (FA/cvars.md:1578-1611). Which of them the splash follows is P55.
local function isMute()
  for _, name in ipairs({ "Sound_EnableAllSound", "Sound_EnableSFX", "Sound_MasterVolume", "Sound_SFXVolume" }) do
    if tonumber(answer("C_CVar.GetCVar", name)) == 0 then return true end
  end
  return false
end

-- What Adapters/Line.lua asks --------------------------------------------------------------------------------------------

-- Beside another fishing addon nobody knows what a key does next, and its users need no button on a bar. In doubt there is one.
local function askOthers()
  for _, name in ipairs(OTHERS) do
    local isKnown, isLoaded = ask("C_AddOns.IsAddOnLoaded", name)
    if not isKnown or isLoaded then return false end
  end
  return true
end

function ns.LineEars.keys(hasCast, outAt)
  if isAlone == nil then isAlone = askOthers() end -- the first time is at the login or later, when all of them are loaded
  local sound = not isMute()
  if not isAlone then return nil, nil, nil, sound end
  taken = isTaken()
  return readButton(hasCast), readReel(), readReach(outAt), sound
end

-- The events -------------------------------------------------------------------------------------------------------------

local EVENTS = { "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_OVERRIDE_ACTIONBAR",
  "UPDATE_VEHICLE_ACTIONBAR", "CVAR_UPDATE", "PLAYER_SOFT_INTERACT_CHANGED", "PLAYER_TARGET_CHANGED" }
local HIS_CAST = "UNIT_SPELLCAST_START" -- a lure's, say. Fishing itself is a channel and has none
local LISTENS = { cast = true, hint = true, casting = true, wait = true, turn = true } -- the rows that name a key, now or next

local isListening = false
local changedAt -- when the client told of a change last

-- They are heard only while such a row stands, so never without a pole.
local function listen(row)
  local should = row ~= nil and LISTENS[row.state] == true
  if should == isListening then return end
  isListening = should
  heard = nil -- what comes while nobody listens is not known
  for _, event in ipairs(EVENTS) do
    if should then LineKeys.frame:RegisterEvent(event) else LineKeys.frame:UnregisterEvent(event) end
  end
  if should then LineKeys.frame:RegisterUnitEvent(HIS_CAST, "player") else LineKeys.frame:UnregisterEvent(HIS_CAST) end
end

-- Asked a frame later, for Blizzard's buttons may take their new slot behind us, and once for all that comes in a frame. His cast and his target
-- can make a key wrong that stands there, so they are asked about at once too.
function LineKeys:OnAddonLoaded()
  local askNow = ns.Probe.Guard("LineKeys:time", ns.LineEars.Ask)
  self.frame = CreateFrame("Frame")
  self.frame:SetScript("OnEvent", function(_, event, _, new) -- PLAYER_SOFT_INTERACT_CHANGED: the old target and the new one (FA/systems/Unit.md:2768)
    if event == "PLAYER_SOFT_INTERACT_CHANGED" then heard = { at = Env.now(), reaches = isBobber(new) } end
    if event == HIS_CAST or event == "PLAYER_TARGET_CHANGED" then askNow() end
    if changedAt == Env.now() then return end
    changedAt = Env.now()
    Env.call("C_Timer.After", 0, askNow)
  end)
  -- As Blizzard's Quick Keybind comes up, which takes every key (NOW/Blizzard_QuickKeybind/QuickKeybind.lua:150). The others say nothing.
  Env.call("EventRegistry.RegisterCallback", Env.resolve("EventRegistry"), "QuickKeybindFrame.QuickKeybindModeEnabled", askNow, LineKeys)
  ns.bus:On("LINE_ROW", listen)
end
