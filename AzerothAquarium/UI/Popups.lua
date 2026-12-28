-- The one polite queue behind every toast and banner. One shows at a time, in order, a banner before the toasts that wait.
-- None shows in combat, in an instance, over a game window or over the Watch view: it waits, and nothing is dropped in
-- silence. Accepted: past five waiting toasts the rest share one line, and what waits does not survive a reload. The catch
-- itself does: it is saved before its toast is asked for (docs/design/living-barrel.md section 5).
-- Implements docs/design/brief.md#decided-level-progression-2026-12-01, by docs/design/ui-style.md section 5 and
-- docs/design/keepers-path.md section 5.2 (Etiquette, Bursts merge). What a popup says and wears is its own file's business:
-- UI/CatchToast.lua and UI/LevelBanner.lua. All time runs on the frames' own OnUpdate, so it stands still while the
-- interface is hidden. In citations UI/ is Blizzard's Forever source, as in ui-style.md's path keys.
-- Evidence: stub-verified only (tests/test_popups.lua).
--
-- ns.Popups (call with a dot):
--   Push(kind, data)    a popup of this kind, now or later. The Popups setting off: none, and none kept for later
--   Blocked()           -> why no popup may show now: "loading", "hidden", "watch", "combat", "instance", "restricted",
--                       "dialog" or "window". nil when the way is clear
--   Define(kind, how)   a kind of popup. how:
--     times             { fadeIn, hold, fadeOut } in seconds
--     build(frame)      dresses its one frame, a Button of our own on UIParent, once, at its first use
--     draw(frame, data) makes the frame show this data
--     sound(data)       -> the kit to play as it comes
--     click(data)       a left click. Every click puts the popup away. nil: that is all
--     animate(frame, age)  each frame, with the seconds since it came. nil: only the fades
--     hovers            true: the mouse over it stops its time
--     first             true: it goes before the popups that wait
--     merge(old, new)   -> the data of both in one popup. With it, only one popup of the kind is ever about
--     crowd(n)          -> the data of the last popup, which stands for the n that came when too many waited already
local _, ns = ...
local Env, Kit = ns.Env, ns.Kit

local Popups = {}
ns.Popups = Popups
ns.RegisterModule("Popups", Popups)

-- TUNABLE: numbers and small rules that no document gives. Provisional defaults.
local TUNABLE = {
  provisional = true,
  -- Popups of one kind that wait each for themselves: half a minute of them. The rest share one last popup. One that had to
  -- leave the screen has shown already, and does not count.
  most = 5,
  -- The windows a player deals with the game or with another player in: talk, trade, mail, bank, guild, trainer, stable,
  -- travel, loot, a letter to read, and the game menu. From ReadyCheckFrame on they are the questions that the game asks by
  -- itself in a frame of its own: ready checks, loot rolls and a choice (UI/Blizzard_FrameXML/Mainline/ReadyCheck.xml:15;
  -- UI/Blizzard_UIPanels_Game/Mainline/GroupLootFrame.xml:599, 641-645; UI/Blizzard_PlayerChoice/Blizzard_PlayerChoice.xml:4).
  -- Its other questions are StaticPopups or count as one (UI/Blizzard_StaticPopup/StaticPopup.lua:897-957): Blocked's
  -- "dialog". The last five are large windows at strata HIGH or above, where a popup would lie under or over them: a report,
  -- the options, help, news and the trial's offer (UI/Blizzard_ReportFrame/ReportFrame.xml:3;
  -- UI/Blizzard_Settings_Shared/Blizzard_SettingsPanel.xml:4-8; UI/Blizzard_SplashFrame/Mainline/SplashFrame.xml:23-26). A
  -- window that the client does not have, or has not made yet, is passed over. Windows he only looks at, such as the
  -- character's or the map, and small tools he opens, such as the colour picker, are not here: a popup may stand beside them.
  gameWindows = { "QuestFrame", "GossipFrame", "ItemTextFrame", "PetitionFrame", "GuildRegistrarFrame", "TabardFrame",
    "GuildRenameFrame", "MerchantFrame", "MailFrame", "BankFrame", "GuildBankFrame", "TradeFrame", "AuctionHouseFrame",
    "ClassTrainerFrame", "PetStableFrame", "TaxiFrame", "FlightMapFrame", "LootFrame", "GameMenuFrame",
    "ReadyCheckFrame", "GroupLootFrame1", "GroupLootFrame2", "GroupLootFrame3", "GroupLootFrame4",
    "GamepadGroupLootRollFrame", "BonusRollFrame", "PlayerChoiceFrame",
    "ReportFrame", "SettingsPanel", "HelpFrame", "SplashFrame", "SubscriptionInterstitialFrame" },
  lookEvery = 0.25, -- seconds between two looks at the way while popups wait: soon enough for the eye, and next to no work
  longestFrame = 0.5, -- seconds that one frame can count for, so that a hitch or a loading screen swallows no popup
}
Popups.TUNABLE = TUNABLE

local AFTER_MOUSE = 1 -- seconds left at least once the mouse has gone (UI/Blizzard_FrameXML/Mainline/AlertFrames.lua:838-848)

local kinds = {} -- kind -> how, and how.frame once it is built
local waiting = {} -- the popups to come, the next one first: { how =, data =, crowd = n in a crowd's last popup }. One that
-- has shown also has clock, the seconds of its time that are gone, and age, the seconds it has been seen
local current -- the popup on screen, the same, or nil; also hovered
local loadingScreen = false

function Popups.Define(kind, how) kinds[kind] = how end

-- When a popup may show ------------------------------------------------------------------------------------------------

-- A plain yes, or an answer the client keeps secret, which it does only where popups wait anyway.
local function yes(answer) return Env.isSecret(answer) or answer == true end

-- Enum.AddOnRestrictionType, 0 Combat to 5 Chat. Every state but 0, Inactive, counts (UI/
-- Blizzard_APIDocumentationGenerated/RestrictedActionsConstantsDocumentation.lua:13-31).
local function restricted()
  for kind = 0, 5 do
    local state = Env.call("C_RestrictedActions.GetAddOnRestrictionState", kind)
    if Env.isSecret(state) or (state or 0) ~= 0 then return true end
  end
  return false
end

local function gameWindowUp()
  for _, name in ipairs(TUNABLE.gameWindows) do
    local window = Env.resolve(name)
    if window and yes(window:IsShown()) then return true end
  end
  return false
end

function Popups.Blocked()
  if loadingScreen or ns.Away.loading then return "loading" end -- the tank window's own lasts one frame longer
  if not UIParent:IsShown() then return "hidden" end -- Alt-Z or a cinematic: it would sound without being seen
  if ns.TankWindow:IsWatching() then return "watch" end
  if yes(Env.call("InCombatLockdown")) then return "combat" end
  if Env.inInstance() ~= false then return "instance" end -- nil: unknown, which is no "no"
  if restricted() then return "restricted" end
  if yes(Env.call("StaticPopup_IsAnyDialogShown")) then return "dialog" end
  if gameWindowUp() then return "window" end
  return nil
end

-- The Popups setting, read each time, so that a change applies at once. Only a plain false switches them off.
local function switchedOff()
  local settings = type(ns.db) == "table" and ns.db.settings
  return type(settings) == "table" and settings.popups == false
end

-- The popup on screen --------------------------------------------------------------------------------------------------

local function finish()
  local p = current
  current, p.hovered = nil, false -- a mouse that rested on it must not hold it when it comes back
  p.how.frame:Hide()
end

-- The way is no longer clear. The popup goes at once and waits again, before all others but a banner. One that was going
-- already has been seen.
local function interrupt()
  local p = current
  local fadeIn, hold = unpack(p.how.times)
  finish()
  if p.clock >= fadeIn + hold then return end
  table.insert(waiting, waiting[1] and waiting[1].how.first and 2 or 1, p)
end

-- Whether popups may show now. What may not stay goes: the one on screen, and with popups switched off all that wait.
local function wayClear()
  if switchedOff() then
    waiting = {}
    if current then finish() end
  elseif Popups.Blocked() then
    if current then interrupt() end
  else
    return true
  end
  return false
end

-- The popup whose frame this is, or nil. The client may still run a script for one that went in the same frame.
local function shownOn(frame) return current and current.how.frame == frame and current or nil end

local function onUpdate(frame, elapsed)
  local p = shownOn(frame)
  if not p or not wayClear() then return end
  local fadeIn, hold, fadeOut = unpack(p.how.times)
  elapsed = math.min(elapsed, TUNABLE.longestFrame)
  p.age = p.age + elapsed
  local clock = p.clock + elapsed
  if p.hovered then clock = math.max(p.clock, math.min(clock, fadeIn)) end -- it still comes in full
  p.clock = clock
  local left = fadeIn + hold + fadeOut - p.clock
  if left <= 0 then return finish() end
  frame:SetAlpha(math.min(1, p.clock / fadeIn, left / fadeOut))
  if p.how.animate then p.how.animate(frame, p.age) end
end

-- One that was going already is back in full.
local function onEnter(frame)
  local p = shownOn(frame)
  if not p or not p.how.hovers then return end
  local fadeIn, hold = unpack(p.how.times)
  p.hovered, p.clock = true, math.min(p.clock, fadeIn + hold - AFTER_MOUSE)
end

local function onLeave(frame)
  local p = shownOn(frame)
  if p then p.hovered = false end
end

-- A click on a popup is presence, like one on the tank (docs/design/idle-progression.md section 2.1). One that comes after the
-- way has closed, before the next frame, finds a popup that should be gone already: it only sends it back to wait.
local function onClick(frame, button)
  local p = shownOn(frame)
  if not p or not wayClear() then return end
  ns.Away.Presence("click")
  finish()
  if button == "LeftButton" and p.how.click then p.how.click(p.data) end
end

-- An error in a script of ours goes into the capture too (Capture/Probe.lua).
local function guard(where, fn) return ns.Probe and ns.Probe.Guard(where, fn) or fn end

local function build(how)
  local frame = CreateFrame("Button", nil, UIParent)
  frame:SetFrameStrata("HIGH") -- Blizzard's own popups are DIALOG, and draw over it
  frame:Hide()
  frame:RegisterForClicks("AnyUp")
  frame:SetScript("OnUpdate", guard("Popups:time", onUpdate))
  frame:SetScript("OnEnter", onEnter)
  frame:SetScript("OnLeave", onLeave)
  frame:SetScript("OnClick", guard("Popups:click", onClick))
  how.build(frame)
  return frame
end

-- One that had to go comes back in silence, for the time it had left.
local function start(p)
  local how, new = p.how, not p.clock
  how.frame = how.frame or build(how)
  how.draw(how.frame, p.data)
  if new then p.clock, p.age = 0, 0 end
  current = p
  how.frame:SetAlpha(0) -- its first frame fades it in
  how.frame:Show()
  if new and not ns.LineEars.IsLineOut() then Kit.Sound(how.sound(p.data)) end -- else it could be taken for the bite
end

-- The queue ------------------------------------------------------------------------------------------------------------

local function look()
  if wayClear() and not current and waiting[1] then
    start(table.remove(waiting, 1)) -- out of the queue first: one that fails must not stop the rest
  end
  if not current and not waiting[1] then Popups.frame:Hide() end
end

-- Popups.frame looks after the queue: shown, and so at work, only while there is anything in it. Its events come at any time.
-- A loading screen may pass without a frame drawn, so its start acts at once (ForeverAPI d7ba56e, docs/systems/
-- LoadingScreen.md:5-17).
function Popups:OnAddonLoaded()
  local frame, since = CreateFrame("Frame", nil, UIParent), 0
  self.frame = frame
  frame:Hide()
  frame:SetScript("OnUpdate", guard("Popups:queue", function(_, elapsed)
    since = since + elapsed
    if since < TUNABLE.lookEvery and not switchedOff() then return end
    since = 0
    look()
  end))
  frame:RegisterEvent("LOADING_SCREEN_ENABLED")
  frame:RegisterEvent("LOADING_SCREEN_DISABLED")
  frame:SetScript("OnEvent", function(_, event)
    loadingScreen = event == "LOADING_SCREEN_ENABLED"
    wayClear()
  end)
end

-- The last popup of this kind that waits, or nil, and how many wait for the first time.
local function lastWaiting(how)
  local last, n = nil, 0
  for _, p in ipairs(waiting) do
    if p.how == how then last, n = p, p.clock and n or n + 1 end
  end
  return last, n
end

-- A popup says more than it did. If it has shown, it gets its whole hold again.
local function tell(p, data)
  p.data = data
  if p.clock then p.clock = math.min(p.clock, p.how.times[1]) end
  if p == current then p.how.draw(p.how.frame, data) end
end

-- Joins data to the popup of its kind that waits or shows. Returns whether there was one.
local function merge(how, data)
  local into = lastWaiting(how) or (current and current.how == how and current)
  if not into then return false end
  tell(into, how.merge(into.data, data))
  return true
end

-- A crowd's last popup takes in all that come after it, so nothing overtakes.
local function enqueue(how, data)
  if how.merge and merge(how, data) then return end
  local last, n = lastWaiting(how)
  if last and last.crowd then
    last.crowd = last.crowd + 1
    tell(last, how.crowd(last.crowd))
  elseif how.crowd and n >= TUNABLE.most then
    waiting[#waiting + 1] = { how = how, crowd = 1, data = how.crowd(1) }
  else
    table.insert(waiting, how.first and 1 or #waiting + 1, { how = how, data = data })
  end
end

function Popups.Push(kind, data)
  wayClear() -- first the popup that may have to go this very moment, so that a banner comes before it
  enqueue(kinds[kind], data)
  Popups.frame:Show()
  look() -- which drops it again while popups are switched off
end
