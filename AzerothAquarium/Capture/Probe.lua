-- Client-evidence probe. Records what the real Forever client does around fishing: event order,
-- loot-window contents, IsFishingLoot(), the Fishing channel spell, profession skill, lure and
-- pole, zone, game time, API presence, and which widget methods exist. Everything goes into
-- AzerothAquariumDB.capture via ns.Capture. Catch records are the fixtures the sim is tested on.
-- Passive: it only reads; it never casts, loots, uses or moves items.
--
-- Loot windows (capture.windows). One record per loot window, fishing or not, kept apart from the
-- general event ring so no amount of other activity can push a fishing trace out. A record holds every
-- event from the window's first LOOT_READY or LOOT_OPENED until WINDOW_TAIL seconds after its last
-- LOOT_CLOSED (or until the next window), the player's cast before it, and the player's own loot
-- receipts until RECEIPT_TAIL seconds after it. The buffer is capped by window count, and the newest windows with a row in
-- the fishing trace (Capture/FishingTrace.lua) outlast the cap. Records stay in the order they began, so their ids
-- ("<session>.<n>") may skip numbers where others went.
local _, ns = ...
local Env = ns.Env
local Util = ns.Util

local Probe = {}
ns.Probe = Probe

Probe.MAX_WINDOWS = 400        -- window records kept; the oldest the fishing trace does not pin goes first
Probe.MAX_WINDOW_EVENTS = 200  -- events kept in one record (a safety cap; the rest are counted in `dropped`)
Probe.MAX_RECEIPTS = 30        -- receipts kept in one record
Probe.WINDOW_TAIL = 5          -- seconds a record keeps taking events after its last LOOT_CLOSED
Probe.RECEIPT_TAIL = 5         -- seconds after a window ends that the player's receipts still count for it
Probe.WINDOW_TIMEOUT = 120     -- seconds an open window waits for a LOOT_CLOSED before it ends anyway
-- A READY or OPENED after a window's LOOT_CLOSED joins it only within this many seconds of its first
-- event (auto-loot's second LOOT_READY); Adapters/Catch.lua's SAME_WINDOW_SECONDS, for the same reason.
Probe.SAME_WINDOW_SECONDS = 2
Probe.RECENT_WINDOWS = 8       -- windows still matched against verdicts by inference
-- A Fishing cast younger than this is not the one a loot window came from: the player pressed Fishing again just before
-- the window opened. TUNABLE: no document gives the shortest bite; this is below the 2 s SAME_WINDOW_SECONDS counts on.
Probe.BITE_SECONDS = 1.5

-- The general ring (capture.events, 600 events) once filled with one hour of crafting. Pure noise is
-- kept there only in a fishing context: within CONTEXT_SECONDS of a Fishing UNIT_SPELLCAST_SENT, or
-- while a loot window's record is open. Spellcast events count as noise unless their spellID is a
-- plain ns.FISHING_SPELLS entry. Window records keep everything regardless.
Probe.CONTEXT_SECONDS = 40
Probe.NOISE = { BAG_UPDATE_DELAYED = true, ITEM_PUSH = true }

-- The catch pipeline's verdicts (Adapters/Catch.lua's CATCH_CONFIRMED and CATCH_UNCONFIRMED) go into the
-- window whose loot they judge, so one session scores the pipeline against the raw events. A verdict names
-- the window Catch judged it in: windowID (Catch's number for it) and windowAt (the GetTime of the read that
-- opened it), and unitAt, the GetTime of the read that listed its unit. The probe saw that read too, so the verdict
-- goes to the record holding it ("window": RecordOfRead), keeping windowID as catchWindow, windowAt as catchAt and
-- unitAt as catchUnitAt. The read that listed the unit, not the one that opened Catch's window, because the two can
-- sit in different records: Catch reads only item slots, so a mob window of money alone names no loot source for
-- Catch, and Catch joins the next read to it while the probe, seeing the mob as the source, starts a new record
-- (and two Catch windows can share a record: Catch starts a new one for a read more than SAME_WINDOW_SECONDS into an
-- open window). With no record holding that read (capture was off, or cleared), or two records holding reads
-- equally near it, the verdict goes into the general ring as "none", never to a guessed record. A verdict with
-- windowID and windowAt but no unitAt (an earlier Catch) is filed by windowAt the same way.
-- Only a verdict without windowID (from an older Catch) is matched by inference: it goes to the oldest recent
-- window still owed a unit of that item from that loot source (Catch confirms the oldest pending unit
-- first), else the newest window that listed the item at all. A verdict that no window lists is held in the
-- current window as "unlisted"; if a READY that lists it follows within LOOSE_SECONDS (Catch confirmed inside
-- that same READY before the probe saw it), it moves there. With no current window it goes into the general
-- ring, as "none". (That inference can misfile: a window Catch rejected still owes the probe its units.)
Probe.MAX_VERDICTS = 30
Probe.VERDICT_GRACE = 10 -- seconds after a window ends that it still takes verdicts (Catch waits 3)
Probe.LOOSE_SECONDS = 1
-- A verdict's ts is Catch's stamp for its window: time() when Catch admitted it as fishing loot, within
-- SAME_WINDOW_SECONDS of the window's first READY. Only windows whose own time() stamp (rec.at) is this
-- close can take it, so a window Catch rejected never takes a later window's verdict.
Probe.STAMP_SLACK = 2

-- Lua errors raised inside our own event handlers, bus handlers and module hooks (capture.errors), so a
-- capture shows a broken handler instead of looking like "no fishing". Each distinct (where, message)
-- is one entry with a count; MAX_ERRORS entries at most, then one "<overflow>" entry counts the rest.
-- It writes to ns.capture, which exists from ADDON_LOADED on, so module hooks are covered before
-- Probe:Init runs at PLAYER_LOGIN.
Probe.MAX_ERRORS = 50
Probe.OVERFLOW = "<overflow>"

local function errorText(err)
  if Env.isSecret(err) then return "<secret>" end
  local s = tostring(err)
  if #s > 300 then s = s:sub(1, 300) .. "..." end
  return s
end

local function recordError(where, err)
  local c = ns.capture
  if not c or not c:Enabled() then return end
  local store = c.store
  if type(store.errors) ~= "table" then store.errors = {} end
  local list = store.errors
  local place, msg, now = tostring(where):sub(1, 80), errorText(err), Env.call("time")
  for _, e in ipairs(list) do
    if e.where == place and e.msg == msg then
      e.n, e.last = (e.n or 0) + 1, now
      return
    end
  end
  if #list >= Probe.MAX_ERRORS then
    local over = list[#list]
    if over.where ~= Probe.OVERFLOW then
      over = { where = Probe.OVERFLOW, msg = "more distinct errors than capture.errors keeps", n = 0, first = now }
      list[#list + 1] = over
    end
    over.n, over.last = over.n + 1, now
    return
  end
  list[#list + 1] = { where = place, msg = msg, n = 1, first = now, last = now, t = Util.round(Env.now(), 3) }
end

-- Records an error (never raises, whatever the error value is).
function Probe.RecordError(where, err)
  pcall(recordError, where, err)
end

-- Calls the fishing trace (Capture/FishingTrace.lua). It must never cost the probe a record, so its errors are recorded
-- and go no further.
local function trace(method, ...)
  local T = ns.FishingTrace
  if not T then return nil end
  local ok, result = pcall(T[method], T, ...)
  if ok then return result end
  Probe.RecordError("FishingTrace:" .. method, result)
end

-- Like OnEvent, record failures and let the client report them. A nil source means the bus
-- already owns reporting and this callback only needs to protect nested calls.
-- A guarded close can call the guarded Hide hook. Let the outer callback report a propagated failure once.
local guarding = false
function Probe.Guard(where, fn)
  return function(...)
    if guarding then return fn(...) end
    guarding = true
    local ok, err = pcall(fn, ...)
    guarding = false
    if not ok then
      if where then Probe.RecordError(where, err) end
      error(err, 0)
    end
  end
end

-- /aquarium capture clear: the windows, errors, AFK records (capture.afk: Adapters/Away.lua) and fishing trace go too, and
-- recording starts afresh.
function Probe:ClearEvidence()
  local store = self.capture and self.capture.store
  if not store then return end
  store.windows, store.errors, store.afk = {}, {}, {}
  self.win, self.recent, self.loose, self.early = nil, {}, {}, {}
  self.readable = {}
  self.loot = nil
  trace("Clear")
end

-- A plain Fishing spellID. A secret is never compared or used as a table key.
local function isFishingSpell(spellID)
  if spellID == nil or Env.isSecret(spellID) or type(spellID) ~= "number" then return false end
  local spells = ns.FISHING_SPELLS
  return spells ~= nil and spells[spellID] == true
end

local function isNoise(event, fields)
  if Probe.NOISE[event] then return true end
  return event:sub(1, 15) == "UNIT_SPELLCAST_" and not isFishingSpell(fields and fields.spellID)
end

Probe.EVENTS = {
  "LOOT_READY", "LOOT_OPENED", "LOOT_SLOT_CLEARED", "LOOT_CLOSED",
  "CHAT_MSG_LOOT", "ITEM_PUSH", "BAG_UPDATE_DELAYED",
  "SKILL_LINES_CHANGED", "CHAT_MSG_SKILL",
  "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED",
  "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED",
  "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  "UI_ERROR_MESSAGE",
  "ADDON_ACTION_FORBIDDEN", "ADDON_ACTION_BLOCKED", "ADDON_RESTRICTION_STATE_CHANGED",
  "CHAT_MSG_ADDON",
}
-- UNIT_SPELLCAST_SENT carries a plain spellID; the CHANNEL_* events' spellID arrived secret in
-- every ForeverAPI probe sample (docs/research/forever-api.md), so SENT is how we learn which
-- Fishing spell chain the client casts (7620... or 1240948...).
Probe.UNIT_EVENTS = {
  "UNIT_SPELLCAST_SENT",
  "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
  "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_FAILED",
}

-- APIs whose presence in the running client we record (the dump is from build 70862).
Probe.API_LIST = {
  "IsFishingLoot", "GetNumLootItems", "GetLootSlotInfo", "GetLootSlotLink", "GetLootSlotType",
  "GetLootSourceInfo", "GetLootInfo", "LootSlotHasItem",
  "C_Item.GetItemInfo", "C_Item.GetItemInfoInstant", "C_Item.GetItemIconByID",
  "C_Item.GetItemQualityByID", "C_Item.GetItemNameByID", "C_Item.RequestLoadItemDataByID",
  "C_Item.IsItemDataCachedByID", "C_Item.GetItemQualityColor", "C_Item.GetItemCount",
  "GetProfessions", "GetProfessionInfo", "C_TradeSkillUI.GetProfessionInfoBySkillLineID",
  "C_SkillInfo.GetSkillLineInfoByID", "C_DateAndTime.IsDayTime", "C_AddOnProfiler.GetAddOnMetric",
  "C_Spell.GetSpellInfo", "C_Spell.GetSpellName", "C_Spell.GetSpellTexture",
  "C_Timer.After", "C_Timer.NewTicker", "C_Timer.NewTimer", "GetTime", "GetServerTime",
  "GetGameTime", "C_DateAndTime.GetCurrentCalendarTime", "time", "date",
  "C_Calendar.GetNumDayEvents", "C_Calendar.GetDayEvent", "C_Calendar.OpenCalendar",
  "C_Map.GetBestMapForUnit", "C_Map.GetMapInfo", "GetRealZoneText", "GetSubZoneText", "GetZoneText",
  "C_ChatInfo.SendAddonMessage", "C_ChatInfo.RegisterAddonMessagePrefix",
  "C_EncodingUtil.SerializeCBOR", "C_EncodingUtil.DeserializeCBOR", "C_EncodingUtil.CompressString",
  "C_EncodingUtil.DecompressString", "C_EncodingUtil.EncodeBase64", "C_EncodingUtil.DecodeBase64",
  "PlaySound", "PlaySoundFile", "StopSound", "PlayMusic", "StopMusic",
  "GetInventoryItemID", "GetWeaponEnchantInfo", "UnitGUID", "UnitName", "UnitLevel",
  "UnitFactionGroup", "UnitRace", "UnitClass", "IsSwimming", "IsMounted", "IsResting",
  "InCombatLockdown", "issecretvalue", "C_AddOns.GetAddOnMetadata", "C_Texture.GetAtlasInfo",
  "C_Texture.GetAtlasExists", "GetFileIDFromPath", "C_Texture.GetFilenameFromFileDataID",
  "CreateFramePool", "CreateObjectPool", "Mixin", "CreateFromMixins", "CreateColor",
  "C_PetJournal.GetNumPets", "C_ToyBox.GetNumToys", "C_MountJournal.GetNumMounts",
  "GetAchievementInfo", "C_Reputation.GetFactionDataByID", "C_QuestLog.IsQuestFlaggedCompleted",
}

local function unitEventsSupported(frame) return type(frame.RegisterUnitEvent) == "function" end

function Probe:Init(capture)
  self.capture = capture
  self.pending = {}
  self.loot, self.castAt = nil, nil -- the fishing loot last read, and the last cast that may be Fishing (Catch records, below)
  self.inCombat = false
  self.win, self.recent, self.cast, self.windowCount, self.loose, self.early = nil, {}, nil, 0, {}, {}
  self.readable = {} -- every window whose record is still in capture.windows: RecordOfRead and Receipt look in all
  if ns.bus then
    for _, token in ipairs(self.busTokens or {}) do ns.bus:Off(token) end
    self.busTokens = {
      ns.bus:On("CATCH_CONFIRMED", function(c) self:OnVerdict(true, c) end),
      ns.bus:On("CATCH_UNCONFIRMED", function(c) self:OnVerdict(false, c) end),
    }
  end

  local frame = CreateFrame("Frame")
  self.frame = frame
  self.registered = {}
  for _, ev in ipairs(Probe.EVENTS) do
    self.registered[ev] = pcall(frame.RegisterEvent, frame, ev) and true or false
  end
  for _, ev in ipairs(Probe.UNIT_EVENTS) do
    local ok
    if unitEventsSupported(frame) then
      ok = pcall(frame.RegisterUnitEvent, frame, ev, "player")
    else
      ok = pcall(frame.RegisterEvent, frame, ev)
    end
    self.registered[ev] = ok and true or false
  end
  frame:SetScript("OnEvent", function(_, event, ...) self:OnEvent(event, ...) end)

  self:CheckReloadMarker()
  self:RecordMeta()
end

-- ReloadUI test: /aquarium reloadtest leaves a marker, then calls ReloadUI. If the UI comes back
-- within 2 minutes with the marker still "requested", ReloadUI works for addons on Forever.
function Probe:CheckReloadMarker()
  local meta = self.capture.store.meta
  local m = meta and meta.reloadTest
  if type(m) == "table" and m.result == "requested" then
    local now = Env.call("time") or 0
    m.result = (now - (m.requestedAt or 0) <= 120) and "reloaded" or "stale"
    m.checkedAt = now
  end
end

function Probe:RequestReload()
  local meta = self.capture.store.meta
  meta.reloadTest = { requestedAt = Env.call("time"), result = "requested" }
  local fn = Env.resolve("ReloadUI")
  local ok, err = false, "ReloadUI missing"
  if type(fn) == "function" then ok, err = pcall(fn) end
  -- Still running after the call: record what happened (a successful reload never gets here).
  meta.reloadTest.pcallOk = ok
  meta.reloadTest.err = err and tostring(err) or nil
  C_Timer.After(2, function()
    if meta.reloadTest and meta.reloadTest.result == "requested" then meta.reloadTest.result = "no-reload" end
  end)
  return ok
end

function Probe:RecordMeta()
  local c = self.capture
  local version, build, bdate, toc = Env.call("GetBuildInfo")
  c:SetMeta("build", { version = version, build = build, date = bdate, toc = toc })
  c:SetMeta("locale", Env.call("GetLocale"))
  c:SetMeta("addonVersion", ns.VERSION)
  c:SetMeta("projectID", WOW_PROJECT_ID)
  c:SetMeta("lastLogin", Env.call("time"))
  c:SetMeta("registeredEvents", self.registered)
  local skill = self:FishingSkill()
  c:SetMeta("fishingSkill", skill)
  trace("Login", c, skill)
  c:SetApiPresence(Env.presence(Probe.API_LIST))
  c:SetMeta("widgets", self:ProbeWidgets())
end

function Probe:ProbeWidgets()
  local res = {}
  local okScene, scene = pcall(CreateFrame, "ModelScene")
  res.ModelScene = okScene and scene ~= nil
  if okScene and scene then
    scene:Hide()
    for _, m in ipairs({ "CreateActor", "SetCameraPosition", "SetCameraOrientationByYawPitchRoll",
      "SetCameraFieldOfView", "SetLightAmbientColor", "SetFogColor", "Project3DPointTo2D" }) do
      res["scene:" .. m] = type(scene[m])
    end
    local okActor, actor = pcall(scene.CreateActor, scene)
    res.ModelSceneActor = okActor and actor ~= nil
    if okActor and actor then
      for _, m in ipairs({ "SetModelByCreatureDisplayID", "SetModelByFileID", "SetAnimation", "SetYaw",
        "SetPitch", "SetPosition", "SetScale", "SetAlpha", "GetModelFileID", "ClearModel" }) do
        res["actor:" .. m] = type(actor[m])
      end
    end
  end
  local okModel, model = pcall(CreateFrame, "PlayerModel")
  res.PlayerModel = okModel and model ~= nil
  if okModel and model then
    model:Hide()
    self.probeModel = model
    for _, m in ipairs({ "SetDisplayInfo", "SetCreature", "SetModel", "GetModelFileID", "SetFacing",
      "SetAnimation", "SetPosition", "SetCamDistanceScale", "SetPortraitZoom", "SetKeepModelOnHide" }) do
      res["model:" .. m] = type(model[m])
    end
  end
  res.Settings_RegisterCanvasLayoutCategory = type(Settings) == "table" and type(Settings.RegisterCanvasLayoutCategory) or "nil"
  res.Settings_RegisterAddOnCategory = type(Settings) == "table" and type(Settings.RegisterAddOnCategory) or "nil"
  res.AddonCompartmentFrame = type(AddonCompartmentFrame)
  res.AddonCompartment_RegisterAddon = type(AddonCompartmentFrame) == "table"
    and type(AddonCompartmentFrame.RegisterAddon) or "nil"
  res.SOUNDKIT = type(SOUNDKIT)
  res.Item_CreateFromItemID = type(Item) == "table" and type(Item.CreateFromItemID) or "nil"
  res.ITEM_QUALITY_COLORS = type(ITEM_QUALITY_COLORS)
  res.LibStub = type(rawget(_G, "LibStub")) -- optional, shipped by other addons
  return res
end

function Probe:FishingSkill()
  local p1, p2, arch, fishing, cooking = Env.call("GetProfessions")
  local out = { indices = { p1, p2, arch, fishing, cooking } }
  if fishing then
    local name, icon, rank, maxRank, numSpells, spellOffset, skillLine, rankModifier,
      specIndex, specOffset, skillLineName = Env.call("GetProfessionInfo", fishing)
    out.name, out.icon, out.rank, out.max, out.modifier = name, icon, rank, maxRank, rankModifier
    out.skillLine, out.skillLineName, out.numSpells = skillLine, skillLineName, numSpells
    out.spellOffset, out.specIndex, out.specOffset = spellOffset, specIndex, specOffset
  end
  -- Second read (skill line 356 = Fishing in the client's SkillLine table), as Forever addons do.
  out.byLine = Env.call("C_SkillInfo.GetSkillLineInfoByID", 356)
  return out
end

function Probe:ReadSlot(i)
  local slot = {}
  slot.slotType = Env.call("GetLootSlotType", i)
  slot.link = Env.call("GetLootSlotLink", i)
  slot.itemID = Env.itemIDFromLink(slot.link)
  local texture, name, quantity, currencyID, quality, locked, isQuestItem, questID, isActive =
    Env.call("GetLootSlotInfo", i)
  slot.texture, slot.name, slot.qty, slot.currencyID = texture, name, quantity, currencyID
  slot.quality, slot.locked, slot.isQuest, slot.questID, slot.isActive = quality, locked, isQuestItem, questID, isActive
  local sources = { Env.call("GetLootSourceInfo", i) }
  slot.srcKind, slot.srcId = Env.guidKind(sources[1])
  slot.nSources = math.floor(#sources / 2)
  -- The spawn part's last 6 characters, so the same pool or object across casts is visible. Never for
  -- a player (another player's GUID identifies them); guidKind is nil for a secret GUID.
  if slot.srcKind and slot.srcKind ~= "Player" then slot.srcTag = sources[1]:sub(-6) end
  -- GetLootSourceInfo returns guid, quantity pairs: the plain GUIDs decide which window this is. A slot
  -- that merges several sources also records each one's kind (Catch infers fishing only when all are
  -- GameObjects), ID and spawn tag (so tools/replay.lua rebuilds each source; false where there is none,
  -- and never a player's tag).
  local guids, kinds, ids, tags = {}, {}, {}, {}
  for k = 1, #sources, 2 do
    local guid = sources[k]
    if type(guid) == "string" and not Env.isSecret(guid) then
      guids[#guids + 1] = guid
      local kind, id = Env.guidKind(guid)
      kinds[#kinds + 1], ids[#ids + 1] = kind, id or false
      tags[#tags + 1] = kind ~= "Player" and guid:sub(-6) or false
    end
  end
  if #kinds > 1 then slot.srcKinds, slot.srcIds, slot.srcTags = kinds, ids, tags end
  return slot, guids
end

-- Loot windows ---------------------------------------------------------------------------------

local function ms(t) return Util.round(t, 3) end

-- A copy of the player's last cast for a window record: its SENT, then its CHANNEL_START and _STOP.
function Probe:CastRecord()
  local c = self.cast
  if not c then return nil end
  local out = { spell = c.spell, name = c.name, t = c.t }
  if c.start then out.start = { spell = c.start.spell, name = c.start.name, t = c.start.t } end
  if c.stop then out.stop = { spell = c.stop.spell, name = c.stop.name, t = c.stop.t } end
  return out
end

-- Lets the oldest record the fishing trace does not pin go while there are more than MAX_WINDOWS (never the newest, just
-- begun), and with it its live window: self.readable holds exactly this session's windows whose records are still kept.
function Probe:CapWindows(list)
  if #list <= Probe.MAX_WINDOWS then return end
  local pinned = trace("Pinned") or {}
  while #list > Probe.MAX_WINDOWS do
    local oldest = 1
    for i = 1, #list - 1 do
      if type(list[i]) ~= "table" or not pinned[list[i].id] then oldest = i break end
    end
    local gone = table.remove(list, oldest)
    for i, w in ipairs(self.readable) do
      if w.rec == gone then table.remove(self.readable, i) break end
    end
  end
end

function Probe:BeginWindow(now)
  local store = self.capture.store
  if type(store.windows) ~= "table" then store.windows = {} end
  self.windowCount = self.windowCount + 1
  local rec = {
    id = ("%s.%d"):format(tostring(store.sessions or 0), self.windowCount),
    t0 = ms(now), at = self.capture:Sanitize(Env.call("time")),
    map = self.capture:Sanitize(Env.call("C_Map.GetBestMapForUnit", "player")),
    cast = self:CastRecord(), ev = {}, receipts = {}, verdicts = {}, closes = 0,
  }
  store.windows[#store.windows + 1] = rec
  local w = { rec = rec, firstAt = now, lastLootAt = now, castRef = self.cast, sources = {},
    units = {}, unitAt = {}, listedItem = {}, taken = 0, clears = 0, readAt = {} }
  self.win = w
  Util.pushCapped(self.recent, w, Probe.RECENT_WINDOWS)
  self.readable[#self.readable + 1] = w
  return w
end

local function overlaps(a, b)
  for guid in pairs(a) do if b[guid] then return true end end
  return false
end

-- Is a LOOT_READY or LOOT_OPENED at `now`, whose slots name the loot `sources` (a set, or nil when it
-- names none), part of window w? Loot from another source is another window. While a window is open
-- (no LOOT_CLOSED since its last read), a repeat joins it unless the player cast again first, so a
-- window whose LOOT_CLOSED went missing still ends at the next cast's loot. After its LOOT_CLOSED, only
-- a repeat within SAME_WINDOW_SECONDS of its first event joins it (with auto-loot the second
-- LOOT_READY can come after the close). Adapters/Catch.lua's rule differs: any READY more than
-- SAME_WINDOW_SECONDS after its window's first event starts a new window there, open or not. The two
-- agree on the sequences tests/test_evidence.lua's differential check drives; a READY repeated more than
-- 2 s into an open window would split there and not here.
function Probe:SameWindow(w, now, sources)
  if not w or w.ended then return false end
  if sources and next(w.sources) ~= nil and not overlaps(sources, w.sources) then return false end
  if not w.closedSinceRead then return not w.sentSinceRead end
  return now - w.firstAt <= Probe.SAME_WINDOW_SECONDS
end

-- The window a LOOT_READY or LOOT_OPENED belongs to; a new one ends the current one.
function Probe:WindowFor(now, sources)
  local w = self.win
  if not self:SameWindow(w, now, sources) then
    if w and not w.ended then self:EndWindow(w, "next", now) end
    w = self:BeginWindow(now)
  end
  for guid in pairs(sources or {}) do w.sources[guid] = true end
  w.closedSinceRead, w.sentSinceRead, w.lastLootAt = false, false, now
  w.readAt[now] = true -- the exact GetTime of each read it holds (a Catch verdict names its window's opening one)
  return w
end

function Probe:EndWindow(w, how, at)
  if w.ended then return end
  w.ended = true
  w.endAt = w.lastCloseAt or at
  w.rec.ended = how
end

-- Ends the current window WINDOW_TAIL seconds after its last LOOT_CLOSED (a repeat READY after the close,
-- like auto-loot's second one, does not cancel that), or after WINDOW_TIMEOUT for a window that never
-- saw a LOOT_CLOSED at all.
function Probe:Expire(now)
  local w = self.win
  if not w or w.ended then return end
  if w.lastCloseAt then
    if now > w.lastCloseAt + Probe.WINDOW_TAIL then self:EndWindow(w, "tail", w.lastCloseAt + Probe.WINDOW_TAIL) end
  elseif now > w.lastLootAt + Probe.WINDOW_TIMEOUT then
    self:EndWindow(w, "timeout", w.lastLootAt + Probe.WINDOW_TIMEOUT)
  end
end

function Probe:Append(w, event, fields, now)
  local rec = w.rec
  if #rec.ev >= Probe.MAX_WINDOW_EVENTS then
    rec.dropped = (rec.dropped or 0) + 1
    return
  end
  local e = { t = ms(now), e = event }
  if fields then
    for k, v in pairs(fields) do e[k] = self.capture:Sanitize(v) end
  end
  rec.ev[#rec.ev + 1] = e
end

-- The player's own loot receipt counts for every window whose receipt period covers it, of all whose records are still
-- in capture.windows (more loot windows than RECENT_WINDOWS can open inside one receipt period).
function Probe:Receipt(itemID, count, now)
  for _, w in ipairs(self.readable) do
    if not w.ended or now <= w.endAt + Probe.RECEIPT_TAIL then
      local list = w.rec.receipts
      if #list < Probe.MAX_RECEIPTS then list[#list + 1] = { t = ms(now), itemID = itemID, count = count } end
    end
  end
end

function Probe:InFishingContext(now)
  local w = self.win
  if w and not w.ended then return true end
  return self.lastFishingSentAt ~= nil and now - self.lastFishingSentAt <= Probe.CONTEXT_SECONDS
end

-- Records one event: into the current window, and into the general ring unless it is noise outside a
-- fishing context (counted in meta.ringDropped instead).
function Probe:Log(event, fields)
  if not self.capture:Enabled() then return end
  local now = Env.now()
  local w = self.win
  if w and not w.ended then self:Append(w, event, fields, now) end
  if event == "CHAT_MSG_LOOT" and fields and fields.mine and fields.itemID then
    self:Receipt(fields.itemID, fields.count, now)
  end
  if isNoise(event, fields) and not self:InFishingContext(now) then
    local meta = self.capture.store.meta
    if type(meta.ringDropped) ~= "table" then meta.ringDropped = {} end
    meta.ringDropped[event] = (meta.ringDropped[event] or 0) + 1
    return
  end
  return self.capture:Event(event, fields)
end

-- Catch verdicts -------------------------------------------------------------------------------

-- An item from one loot source: the slot's source kind and ID, as Catch reports them on a verdict.
local function verdictKey(itemID, kind, id) return tostring(itemID) .. ":" .. tostring(kind) .. ":" .. tostring(id) end

-- What a READY or OPENED read lists. As Catch does (Adapters/Catch.lua, AddPending), each slot index
-- becomes one unit the first time a read lists it: its item and source, and how many it still awaits.
function Probe:List(w, slots)
  for i, s in ipairs(slots) do
    if s.itemID then
      w.listedItem[s.itemID] = true
      if not w.unitAt[i] then
        local q = s.qty
        if Env.isSecret(q) or type(q) ~= "number" or q < 1 then q = 1 end
        local u = { key = verdictKey(s.itemID, s.srcKind, s.srcId), remaining = math.floor(q), counted = false }
        w.unitAt[i] = u
        w.units[#w.units + 1] = u
      end
    end
  end
end

-- The window and unit a verdict belongs to, and how it was matched. "fifo": the oldest unit of that item
-- from that source still awaiting a verdict; for a confirmation, only one Catch could have confirmed (its
-- Confirm rule: a unit of the newest window, a unit already partly confirmed, or any unit of a window with
-- more LOOT_SLOT_CLEARED than confirmed units). "item": the newest window that listed the item at all.
function Probe:MatchVerdict(key, itemID, now, confirmed, ts)
  local candidates = {}
  for _, w in ipairs(self.recent) do
    local at = w.rec.at
    local stamped = type(ts) ~= "number" or type(at) ~= "number" or math.abs(at - ts) <= Probe.STAMP_SLACK
    if stamped and (not w.ended or now <= w.endAt + Probe.VERDICT_GRACE) then candidates[#candidates + 1] = w end
  end
  local newest = self.recent[#self.recent]
  for _, w in ipairs(candidates) do
    for _, u in ipairs(w.units) do
      if u.key == key and u.remaining > 0 and (not confirmed or w == newest or u.counted or w.clears > w.taken) then
        return w, "fifo", u
      end
    end
  end
  for i = #candidates, 1, -1 do
    if candidates[i].listedItem[itemID] then return candidates[i], "item" end
  end
  return nil
end

-- The record holding the read that opened a Catch window at GetTime `at`: of every record still in capture.windows (a
-- verdict can come after more loot windows than RECENT_WINDOWS), the one with the read nearest to `at`, within
-- READ_SLACK. Catch and the probe each read GetTime at that event: it has millisecond precision, and that it holds one
-- value for the whole frame is not client-verified, so the two readings may be a tick apart, while two different loot
-- reads are a frame or more apart. None when the probe never saw that read (no record's reads merely surrounding it
-- count), and none when two records' reads are equally near: they cannot be told apart.
Probe.READ_SLACK = 0.0015
-- Distances closer than this are equal: GetTime values are milliseconds held in floating point, so two reads a
-- millisecond either side of `at` come out a hair apart.
Probe.READ_EPSILON = 1e-6
function Probe:RecordOfRead(at)
  local best, nearest, tied = nil, nil, false
  local eps = Probe.READ_EPSILON
  for _, w in ipairs(self.readable) do
    for t in pairs(w.readAt) do
      local d = math.abs(t - at)
      if d <= Probe.READ_SLACK + eps then
        if nearest == nil or d < nearest - eps then
          best, nearest, tied = w, d, false
        elseif d <= nearest + eps and w ~= best then
          tied = true
        end
      end
    end
  end
  if tied then return nil end
  return best
end

local function plainNumber(v)
  if v == nil or Env.isSecret(v) or type(v) ~= "number" then return nil end
  return v
end

function Probe:Attach(w, v, how, unit)
  v.how, v.window = how, w.rec.id
  if unit then
    unit.remaining = math.max(0, unit.remaining - (tonumber(v.qty) or 1))
    if v.confirmed and not unit.counted then
      unit.counted = true
      w.taken = w.taken + 1
    end
  end
  local list = w.rec.verdicts
  if #list < Probe.MAX_VERDICTS then
    list[#list + 1] = v
  else
    w.rec.verdictsDropped = (w.rec.verdictsDropped or 0) + 1
  end
  trace("Verdict", w)
end

-- A verdict no record can be told to hold goes into the general ring, as "none".
function Probe:Unfiled(v)
  v.how = "none"
  return self.capture:Event(v.confirmed and "CATCH_CONFIRMED" or "CATCH_UNCONFIRMED", v)
end

-- Verdicts judged inside (or in the same frame as) the read that listed their unit wait for the next frame, when the
-- probe has recorded every read of that frame, then go to the record holding the nearest read, else into the ring.
function Probe:SettleEarly()
  local early = self.early
  if #early == 0 then return end
  self.early = {}
  for _, e in ipairs(early) do
    local w = self:RecordOfRead(e.at)
    if w then self:Attach(w, e.v, "window") else self:Unfiled(e.v) end
  end
end

function Probe:OnVerdict(ok, c)
  if type(c) ~= "table" or not self.capture:Enabled() then return end
  local now = Env.now()
  local kind = c.kind
  if kind == nil and ns.Classify then kind = ns.Classify.catch(c, ns.Catalog) end
  local S = function(x) return self.capture:Sanitize(x) end
  local v = { t = ms(now), confirmed = ok, itemID = S(c.itemID), qty = S(c.qty), kind = S(kind), reason = S(c.reason),
    inferred = S(c.inferred) }
  local id, at, unitAt = plainNumber(c.windowID), plainNumber(c.windowAt), plainNumber(c.unitAt)
  if id and at then v.catchWindow, v.catchAt = id, ms(at) end
  if unitAt then v.catchUnitAt = ms(unitAt) end
  local read = unitAt or (id and at)
  if read then
    if unitAt and math.abs(unitAt - now) <= Probe.READ_SLACK + Probe.READ_EPSILON then
      -- Catch judged the unit inside the read that listed it (a receipt it held, claimed at that LOOT_READY), or in the
      -- same frame. If the client called Catch's frame first, the probe has not recorded that read yet, and a record
      -- already holding a read as near (a millisecond before, or at the same GetTime) must not take it; nor may the
      -- listing read's record, while another read of that frame may still come. The verdict waits for the next frame,
      -- then goes by every read the records hold.
      self.early[#self.early + 1] = { v = v, at = unitAt }
      Env.call("C_Timer.After", 0, function() self:SettleEarly() end)
      return
    end
    local w = self:RecordOfRead(read)
    if w then return self:Attach(w, v, "window") end
    return self:Unfiled(v)
  end
  local key = verdictKey(c.itemID, c.sourceKind, c.sourceID)
  local ts = (not Env.isSecret(c.ts) and type(c.ts) == "number") and c.ts or nil
  local w, how, unit = self:MatchVerdict(key, c.itemID, now, ok, ts)
  if w and how == "fifo" then return self:Attach(w, v, how, unit) end
  if not w then
    w, how = self.win, "unlisted"
    if not w or w.ended then return self:Unfiled(v) end
  end
  -- "item" and "unlisted" are provisional: a READY that lists the item next may show where it belongs.
  self:Attach(w, v, how)
  self.loose[#self.loose + 1] = { v = v, key = key, t = now, w = w, ts = ts }
end

-- After a READY or OPENED lists more loot, a recent provisional verdict moves to the window that owes it.
function Probe:SettleLoose(now)
  local keep = {}
  for _, l in ipairs(self.loose) do
    if now - l.t <= Probe.LOOSE_SECONDS then
      local w, how, unit = self:MatchVerdict(l.key, l.v.itemID, now, l.v.confirmed, l.ts)
      if w and how == "fifo" then
        local list = l.w.rec.verdicts
        for i = #list, 1, -1 do
          if list[i] == l.v then table.remove(list, i) break end
        end
        trace("Verdict", l.w)
        self:Attach(w, l.v, "fifo", unit)
      else
        keep[#keep + 1] = l
      end
    end
  end
  self.loose = keep
end

-- Catch records -------------------------------------------------------------------------------
--
-- One record for each slot of a fishing window's loot, however many reads list it. The client can list nothing at the
-- first read and the loot at a later one (15 of the 400 windows in fixtures/captures/capture-20261210-190730-1.lua, mob
-- loot), so only a slot that was listed and stored counts as recorded. self.loot is the loot last read that is fishing
-- loot, or may turn out to be:
--   fishing            a read showed that it is (Probe:FishingLoot)
--   at, sources        the GetTime of its first read; the set of source GUIDs its slots named
--   closedAt           the GetTime of the first LOOT_CLOSED since its last read
--   castAt, otherCast  since its first read (or just before it: BITE_SECONDS): the GetTime of the first cast that may be
--                      Fishing; whether a cast may be another spell's
--   slots, held        what each recorded index held (false: the read could not say); of each thing, the quantities recorded
--   renumbered         an index may no longer mean the slot it meant when it was recorded
--   windows            the live windows (Probe:BeginWindow) that read it: another cast can split them

-- Is `t` (nil: no) more than SAME_WINDOW_SECONDS before `now`?
local function over(t, now) return t ~= nil and now - t > Probe.SAME_WINDOW_SECONDS end

-- That loot is over SAME_WINDOW_SECONDS after its LOOT_CLOSED or the next cast: a new catch needs its own cast and bite. A
-- window that stays open has no such end (the client read a slot again after 10 s: record 36.101 of the same capture).
function Probe:LootOver(now)
  return over(self.loot.closedAt, now) or over(self.loot.castAt, now)
end

-- Is a read at `now`, whose slots name `sources` (a set, or nil), of that loot? Not when it is over, or another source's.
-- With no sources to compare, only what a read showed to be fishing loot goes on for more than SAME_WINDOW_SECONDS.
function Probe:SameLoot(now, sources)
  local loot = self.loot
  if not loot or self:LootOver(now) then return false end
  if sources and next(loot.sources) ~= nil then return overlaps(sources, loot.sources) end
  return loot.fishing or not over(loot.at, now)
end

-- Is a cast Fishing: a listed ID, or a spell the client calls so? nil when nothing can tell.
local function isFishingCast(spellID, name) return isFishingSpell(spellID) or trace("IsFishingName", name) end

-- A cast of the player's, from its SENT or its channel's start; fishing: isFishingCast's answer. Fishing starts the next
-- catch, and another spell may open other loot; one that nothing can tell may be either. The client hides a channel's
-- spell ID: it says nothing new then, unless no SENT came since the loot last read.
function Probe:LootCast(fishing, isChannel)
  local loot, now = self.loot, Env.now()
  if fishing or (fishing == nil and not isChannel) then self.castAt = now end
  if not loot or (isChannel and not fishing and (loot.otherCast or loot.castAt)) then return end
  if not fishing then loot.otherCast = true end
  if fishing ~= false then loot.castAt = loot.castAt or now end
end

-- Is every source (a set of GUIDs, or nil) an object, as a bobber or a pool is, and is there one?
local function allObjects(sources)
  for guid in pairs(sources or {}) do
    if Env.guidKind(guid) ~= "GameObject" then return false end
  end
  return sources ~= nil
end

-- The loot a read is of when that is fishing loot, or may turn out to be: new, or the last one. Then whether it is fishing
-- loot, and whether that is inferred because IsFishingLoot() did not say so at this read. Two things stand in for that answer:
--   * the read is of the last fishing loot: it lists the same source, or it lists objects in a window called fishing a
--     moment ago while it named no source, still open and with no other spell cast since;
--   * a game object's loot right after a Fishing cast: LOOT_READY can report "not fishing loot" before LOOT_OPENED
--     corrects it (docs/research/fishing-log-addon.md), and with auto-loot LOOT_OPENED may never come. Not while a
--     catch window opened a moment ago is still open: a cast has one catch.
-- Once the last catch is over, a denied read of objects' loot may be the first of the next one's.
function Probe:FishingLoot(now, isFishing, slots, sources)
  local loot, same, fishing = self.loot, self:SameLoot(now, sources), isFishing
  local last = loot and loot.fishing and loot -- the last catch
  if not isFishing then
    local new = last and not last.closedAt and now - last.at <= Probe.SAME_WINDOW_SECONDS
    local again = same and last
      and (overlaps(sources or {}, last.sources) or (new and not last.otherCast and allObjects(sources)))
    local cast = not new and slots[1] and slots[1].srcKind == "GameObject" and self:RecentFishingCast(now)
    fishing = (again or cast) and true or false
  end
  local maybe = allObjects(sources) and not (last and not self:LootOver(now))
  if not (fishing or maybe) then return nil, false end
  if not same then
    loot = { at = now, sources = {}, slots = {}, held = {}, windows = {} }
    if self.castAt and now - self.castAt < Probe.BITE_SECONDS then loot.castAt = self.castAt end -- the next catch's
    self.loot = loot
  end
  loot.fishing, loot.closedAt = fishing, nil
  for guid in pairs(sources or {}) do loot.sources[guid] = true end
  return loot, fishing, not isFishing
end

-- What a slot holds: its item's ID, "money", or its currency (Enum.LootSlotType Money 2, Currency 3:
-- docs/research/forever-api.md section a5); nil when it is empty or the client hid it. And how many, false when hidden.
local function holds(slot)
  local id, kind, currency = slot.itemID, plainNumber(slot.slotType), plainNumber(slot.currencyID)
  if not id and kind == 2 then id = "money" elseif not id and kind == 3 and currency then id = "currency " .. currency end
  return id, plainNumber(slot.qty) or false
end

-- The indices of the read slots that no record of this loot covers. The client keeps a slot's index while a window is
-- open, emptied or not. One opened again after its LOOT_CLOSED numbers the slots left anew (records 36.100 and 36.101).
-- Then each record covers one slot of the same thing, first one of the same quantity, and only a slot left over is sure to
-- be new.
function Probe:NewSlots(loot, slots)
  local new = {}
  for i, slot in ipairs(slots) do
    local was, id = loot.slots[i], holds(slot)
    if was and id and was ~= id then loot.renumbered = true end
  end
  for i in pairs(loot.slots) do
    if i > #slots then loot.renumbered = true end
  end
  if not loot.renumbered then
    for i, slot in ipairs(slots) do
      local was = loot.slots[i] -- nil: no record at this index; false: only one that could not say what it held
      if was == nil or (was == false and holds(slot)) then new[#new + 1] = i end
    end
    return new
  end
  local left = Util.deepCopy(loot.held)
  local function covered(slot, exactly)
    local id, qty = holds(slot)
    for k, recorded in ipairs(left[id] or {}) do
      if recorded == qty or not exactly then return table.remove(left[id], k) ~= nil end
    end
    return false
  end
  local rest = {}
  for i, slot in ipairs(slots) do
    if holds(slot) and not covered(slot, true) then rest[#rest + 1] = i end
  end
  for _, i in ipairs(rest) do
    if not covered(slots[i]) then new[#new + 1] = i end
  end
  return new
end

function Probe:OnLoot(event, autoLoot, isFromItem)
  local now = Env.now()
  -- The readings are recorded as they came (a secret is stored as "<secret>"); decisions use only
  -- plain values, since a secret must never be compared, counted with or tested.
  local isFishingRead, nRead = Env.call("IsFishingLoot"), Env.call("GetNumLootItems")
  local isFishing = not Env.isSecret(isFishingRead) and isFishingRead == true
  local n = (not Env.isSecret(nRead) and type(nRead) == "number") and nRead or 0
  local slots, sources = {}, nil
  for i = 1, n do
    local s, guids = self:ReadSlot(i)
    slots[i] = s
    for _, guid in ipairs(guids) do
      sources = sources or {}
      sources[guid] = true
    end
  end
  local channel, last = self.lastChannel, self.loot
  local loot, fishing, inferred = self:FishingLoot(now, isFishing, slots, sources)
  local w
  if self.capture:Enabled() then
    -- The next cast's loot is another window, also when this one was read again after that cast.
    if last and self.win and last.windows[self.win] and over(last.castAt, now) then self:EndWindow(self.win, "next", now) end
    w = self:WindowFor(now, sources)
    self:List(w, slots)
    trace("Read", w, event, isFishingRead, nRead, slots, loot, self.cast)
    self:CapWindows(self.capture.store.windows) -- after the trace pinned this window, and let an older pin go
  else
    trace("Unrecorded", self.cast, now, isFishingRead, nRead, slots, loot)
  end
  self:Log(event, {
    autoLoot = autoLoot, isFromItem = isFromItem, isFishing = isFishingRead, n = nRead, slots = slots,
    channelSpell = channel and channel.spellID, channelAge = channel and (now - channel.t),
  })
  if #self.loose > 0 then self:SettleLoose(now) end
  if loot and w then loot.windows[w] = true end
  if not fishing then return end
  for _, i in ipairs(self:NewSlots(loot, slots)) do
    if self:RecordCatch(slots[i], autoLoot, event, inferred) then -- nil while capture is off: a later read can store it
      local id, qty = holds(slots[i])
      loot.slots[i] = id or false
      if id then
        loot.held[id] = loot.held[id] or {}
        table.insert(loot.held[id], qty)
      end
    end
  end
  if next(loot.held) == nil or self.capture.damagedCatches then return end
  for seen in pairs(loot.windows) do trace("Caught", seen) end
end

function Probe:RecentFishingCast(now)
  local sent = self.lastSent
  return sent ~= nil and isFishingSpell(sent.spellID) and (now - sent.t) <= 30
end

function Probe:RecordCatch(slot, autoLoot, viaEvent, inferred)
  local now = Env.now()
  local channel = self.lastChannel
  local rec = {
    ts = Env.call("time"), gt = now, via = viaEvent, autoLoot = autoLoot, inCombat = self.inCombat,
    inferred = inferred or nil,
    zone = Env.call("GetRealZoneText"), sub = Env.call("GetSubZoneText"),
    map = Env.call("C_Map.GetBestMapForUnit", "player"),
    itemID = slot.itemID, link = slot.link, name = slot.name, qty = slot.qty, quality = slot.quality,
    slotType = slot.slotType, currencyID = slot.currencyID, isQuest = slot.isQuest, questID = slot.questID,
    srcKind = slot.srcKind, srcId = slot.srcId,
    channelSpell = channel and channel.spellID, channelName = channel and channel.name,
    channelAge = channel and (now - channel.t),
    sentSpell = self.lastSent and self.lastSent.spellID, sentName = self.lastSent and self.lastSent.name,
    sentAge = self.lastSent and (now - self.lastSent.t),
    pole = Env.call("GetInventoryItemID", "player", 16),
    swimming = Env.call("IsSwimming"),
  }
  rec.hour, rec.minute = Env.call("GetGameTime")
  rec.skill = self:FishingSkill()
  trace("Rank", rec.skill, now, self.win and self.win.lastLootAt)
  local hasMH, mhExp, mhCharges, mhEnchantID = Env.call("GetWeaponEnchantInfo")
  rec.lure = { has = hasMH, exp = mhExp, charges = mhCharges, enchantID = mhEnchantID }
  if rec.itemID then
    local _, itemType, itemSubType, equipLoc, icon, classID, subClassID = Env.call("C_Item.GetItemInfoInstant", rec.itemID)
    rec.item = { type = itemType, subType = itemSubType, equipLoc = equipLoc, icon = icon,
      classID = classID, subClassID = subClassID }
    self:FillItemInfo(rec)
  end
  local stored = self.capture:Catch(rec)
  if ns.bus then ns.bus:Emit("CATCH", stored or rec) end
  if stored and stored.itemInfoPending then
    local waiting = self.pending[rec.itemID] or {}
    self.pending[rec.itemID], waiting[#waiting + 1] = waiting, stored
    Env.call("C_Item.RequestLoadItemDataByID", rec.itemID)
  end
  return stored
end

function Probe:FillItemInfo(rec)
  local name, _, quality, ilvl, minLevel, _, _, stack, _, _, sellPrice, classID, subclassID,
    bindType, expansionID, _, isReagent = Env.call("C_Item.GetItemInfo", rec.itemID)
  if name then
    rec.itemInfo = { name = name, quality = quality, ilvl = ilvl, minLevel = minLevel, stack = stack,
      sellPrice = sellPrice, classID = classID, subclassID = subclassID, bindType = bindType,
      expansionID = expansionID, isReagent = isReagent }
    rec.itemInfoPending = nil
  else
    rec.itemInfoPending = true
  end
end

local handlers = {}

function handlers:LOOT_READY(autoLoot) self:OnLoot("LOOT_READY", autoLoot) end
function handlers:LOOT_OPENED(autoLoot, isFromItem) self:OnLoot("LOOT_OPENED", autoLoot, isFromItem) end
-- Counted, for MatchVerdict's confirmation rule, only until the window's first LOOT_CLOSED: Catch's own
-- window ends there and ignores later clears, even after a repeated READY.
function handlers:LOOT_SLOT_CLEARED(slot)
  self:Log("LOOT_SLOT_CLEARED", { slot = slot })
  local w = self.win
  if w and not w.ended and not w.lastCloseAt then w.clears = w.clears + 1 end
end
-- What the client still reports at the close: does GetNumLootItems() read 0, and IsFishingLoot()?
function handlers:LOOT_CLOSED()
  local n, isFishing, w = Env.call("GetNumLootItems"), Env.call("IsFishingLoot"), self.win
  if w and not w.ended and self.capture:Enabled() then trace("Closed", w, isFishing) end
  self:Log("LOOT_CLOSED", { n = n, isFishing = isFishing })
  if w and not w.ended then
    w.closedSinceRead = true
    w.lastCloseAt = Env.now()
    w.rec.closes = w.rec.closes + 1
  end
  local loot = self.loot
  if loot then loot.closedAt, loot.renumbered = loot.closedAt or Env.now(), next(loot.slots) ~= nil end
end

function handlers:CHAT_MSG_LOOT(text, ...)
  -- Record only the player's own loot lines (never other players' names).
  local guid = select(11, ...)
  local mine = guid ~= nil and not Env.isSecret(guid) and guid == Env.call("UnitGUID", "player")
  local itemID, count
  if mine and not Env.isSecret(text) and type(text) == "string" then
    itemID = Env.itemIDFromLink(text)
    count = tonumber(text:match("|rx(%d+)") or text:match("x(%d+)%.?$")) or 1
  end
  self:Log("CHAT_MSG_LOOT", { mine = mine, text = mine and text or nil, itemID = itemID, count = count })
end

function handlers:ITEM_PUSH(bagSlot, iconFileID) self:Log("ITEM_PUSH", { bag = bagSlot, icon = iconFileID }) end
function handlers:BAG_UPDATE_DELAYED() self:Log("BAG_UPDATE_DELAYED") end

function Probe:OnSkill(event, text)
  local skill = self:FishingSkill()
  trace("Rank", skill, Env.now(), self.win and self.win.lastLootAt)
  self:Log(event, { text = text, fishing = skill })
end
function handlers:SKILL_LINES_CHANGED() self:OnSkill("SKILL_LINES_CHANGED") end
function handlers:CHAT_MSG_SKILL(text) self:OnSkill("CHAT_MSG_SKILL", text) end

function handlers:ZONE_CHANGED_NEW_AREA() self:RecordZone("ZONE_CHANGED_NEW_AREA") end
function handlers:ZONE_CHANGED() self:RecordZone("ZONE_CHANGED") end
function Probe:RecordZone(event)
  self:Log(event, { zone = Env.call("GetRealZoneText"), sub = Env.call("GetSubZoneText"),
    map = Env.call("C_Map.GetBestMapForUnit", "player") })
end

function handlers:PLAYER_EQUIPMENT_CHANGED(slot, hasCurrent)
  if slot == 16 or slot == 17 then
    self:Log("PLAYER_EQUIPMENT_CHANGED", { slot = slot, has = hasCurrent,
      itemID = Env.call("GetInventoryItemID", "player", slot) })
  end
end

function handlers:GET_ITEM_INFO_RECEIVED(itemID, success)
  local waiting = self.pending[itemID]
  if not waiting then return end
  self.pending[itemID] = nil
  for _, rec in ipairs(waiting) do
    self:FillItemInfo(rec)
    if rec.itemInfo then rec.itemInfo = self.capture:Sanitize(rec.itemInfo) end
  end
  self:Log("GET_ITEM_INFO_RECEIVED", { itemID = itemID, success = success })
end

function handlers:PLAYER_REGEN_DISABLED() self.inCombat = true; self:Log("PLAYER_REGEN_DISABLED") end
function handlers:PLAYER_REGEN_ENABLED() self.inCombat = false; self:Log("PLAYER_REGEN_ENABLED") end

function handlers:ADDON_ACTION_FORBIDDEN(isTainted, fn) self:OnBlocked("ADDON_ACTION_FORBIDDEN", isTainted, fn) end
function handlers:ADDON_ACTION_BLOCKED(isTainted, fn) self:OnBlocked("ADDON_ACTION_BLOCKED", isTainted, fn) end
function Probe:OnBlocked(event, isTainted, fn)
  self:Log(event, { addon = isTainted, fn = fn })
  local m = self.capture.store.meta.reloadTest
  if type(m) == "table" and m.result == "requested" and isTainted == ns.name then
    m.result = "blocked"
    m.blockedFn = (not Env.isSecret(fn)) and fn or "<secret>"
  end
end

function handlers:ADDON_RESTRICTION_STATE_CHANGED(rtype, state)
  self:Log("ADDON_RESTRICTION_STATE_CHANGED", { type = rtype, state = state })
end

function handlers:CHAT_MSG_ADDON(prefix, text, channel, sender)
  if ns.CommTest then ns.CommTest:OnAddonMessage(prefix, text, channel, sender) end
end

function handlers:UI_ERROR_MESSAGE(errorType, message)
  self:Log("UI_ERROR_MESSAGE", { errorType = errorType, message = message })
end

local function spellName(spellID)
  if spellID == nil or Env.isSecret(spellID) then return nil end
  return Env.call("C_Spell.GetSpellName", spellID)
end

-- The channel of the player's last cast, kept with it (and with the window it led to) even when the
-- channel's spellID is secret: the record then says "<secret>".
local CAST_PART = { UNIT_SPELLCAST_CHANNEL_START = "start", UNIT_SPELLCAST_CHANNEL_STOP = "stop" }

function Probe:CastPart(part, spellID, name, now)
  local c = self.cast
  if not c or c[part] then return end
  c[part] = { spell = self.capture:Sanitize(spellID), name = self.capture:Sanitize(name), t = ms(now) }
  local w = self.win
  if w and w.castRef == c and w.rec.cast then
    w.rec.cast[part] = { spell = c[part].spell, name = c[part].name, t = c[part].t }
  end
end

local function channelHandler(event)
  return function(self, unit, _, spellID)
    if unit ~= "player" then return end
    local name = spellName(spellID)
    if event == "UNIT_SPELLCAST_CHANNEL_START" then
      self.lastChannel = { spellID = spellID, name = name, t = Env.now() }
      self:LootCast(isFishingCast(spellID, name), true)
    end
    if CAST_PART[event] then self:CastPart(CAST_PART[event], spellID, name, Env.now()) end
    self:Log(event, { spellID = spellID, name = name })
  end
end
for _, ev in ipairs(Probe.UNIT_EVENTS) do handlers[ev] = channelHandler(ev) end

-- (unit, target, castGUID, spellID). The target may be a secret or another player's name, so we
-- never store it.
function handlers:UNIT_SPELLCAST_SENT(unit, _, _, spellID)
  if unit ~= "player" then return end
  local name = spellName(spellID)
  local now = Env.now()
  self.lastSent = { spellID = spellID, name = name, t = now }
  self.cast = { spell = self.capture:Sanitize(spellID), name = self.capture:Sanitize(name), t = ms(now) }
  if self.win then self.win.sentSinceRead = true end
  local known, fishing = isFishingSpell(spellID), isFishingCast(spellID, name)
  self:LootCast(fishing)
  if known then self.lastFishingSentAt = now end
  if fishing then trace("Cast", spellID, known, now, self.cast) end
  self:Log("UNIT_SPELLCAST_SENT", { spellID = spellID, name = name })
end

local function dispatch(self, h, ...)
  self:Expire(Env.now())
  return h(self, ...)
end

-- A handler's error is recorded, then raised again unchanged, so the client reports it as before.
function Probe:OnEvent(event, ...)
  local h = handlers[event]
  if not h then return end
  local ok, err = pcall(dispatch, self, h, ...)
  if not ok then
    Probe.RecordError("Probe:" .. tostring(event), err)
    error(err, 0)
  end
end

-- Model test: show each creature display ID on a hidden PlayerModel and record the model file
-- it resolved to (nil/0 = did not load). Spaced out so each has time to load.
function Probe:TestModels(ids, done)
  local model = self.probeModel
  if not model or type(model.SetDisplayInfo) ~= "function" then return false end
  model:SetParent(UIParent)
  model:SetSize(64, 64)
  model:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", -200, -200) -- off screen
  model:Show()
  local results = {}
  local i = 0
  local function step()
    i = i + 1
    local id = ids[i]
    if not id then
      model:Hide()
      self.capture:SetMeta("modelTests", results)
      if done then done(results) end
      return
    end
    pcall(model.SetDisplayInfo, model, id)
    C_Timer.After(0.4, function()
      local ok, fileID = pcall(model.GetModelFileID, model)
      results[tostring(id)] = ok and fileID or false
      step()
    end)
  end
  step()
  return true
end
