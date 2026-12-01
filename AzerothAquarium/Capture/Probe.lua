-- Client-evidence probe. Records what the real Forever client does around fishing: event order,
-- loot-window contents, IsFishingLoot(), the Fishing channel spell, profession skill, lure and
-- pole, zone, game time, API presence, and which widget methods exist. Everything goes into
-- AzerothAquariumDB.capture via ns.Capture. Catch records are the fixtures the sim is tested on.
-- Passive: it only reads; it never casts, loots, uses or moves items.
local _, ns = ...
local Env = ns.Env

local Probe = {}
ns.Probe = Probe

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
  self.lootWindowRecorded = false
  self.lootWindowAt = -1
  self.inCombat = false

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
  c:SetMeta("fishingSkill", self:FishingSkill())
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
  return slot
end

function Probe:OnLoot(event, autoLoot, isFromItem)
  local now = Env.now()
  local isFishing = Env.call("IsFishingLoot")
  local n = Env.call("GetNumLootItems") or 0
  local slots = {}
  for i = 1, n do slots[i] = self:ReadSlot(i) end
  local channel = self.lastChannel
  self.capture:Event(event, {
    autoLoot = autoLoot, isFromItem = isFromItem, isFishing = isFishing, n = n, slots = slots,
    channelSpell = channel and channel.spellID, channelAge = channel and (now - channel.t),
  })
  -- One set of catch records per loot window. LOOT_READY can fire twice and LOOT_OPENED
  -- follows it; LOOT_CLOSED (or 2 s of silence) ends the window.
  if self.lootWindowRecorded and (now - self.lootWindowAt) > 2 then self.lootWindowRecorded = false end
  -- LOOT_READY can report "not fishing loot" before LOOT_OPENED corrects it
  -- (docs/research/fishing-log-addon.md). With auto-loot, LOOT_OPENED may never come, so also
  -- accept a window from a game object right after a Fishing cast, flagged as inferred.
  local inferred = false
  if not isFishing and n > 0 and slots[1].srcKind == "GameObject" and self:RecentFishingCast(now) then
    inferred = true
  end
  if (isFishing or inferred) and not self.lootWindowRecorded then
    self.lootWindowRecorded = true
    self.lootWindowAt = now
    for i = 1, n do self:RecordCatch(slots[i], autoLoot, event, inferred) end
  end
end

function Probe:RecentFishingCast(now)
  local sent = self.lastSent
  return sent ~= nil and ns.FISHING_SPELLS ~= nil and ns.FISHING_SPELLS[sent.spellID] == true
    and (now - sent.t) <= 30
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
    self.pending[rec.itemID] = stored
    Env.call("C_Item.RequestLoadItemDataByID", rec.itemID)
  end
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
function handlers:LOOT_SLOT_CLEARED(slot) self.capture:Event("LOOT_SLOT_CLEARED", { slot = slot }) end
function handlers:LOOT_CLOSED()
  self.capture:Event("LOOT_CLOSED")
  self.lootWindowRecorded = false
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
  self.capture:Event("CHAT_MSG_LOOT", { mine = mine, text = mine and text or nil, itemID = itemID, count = count })
end

function handlers:ITEM_PUSH(bagSlot, iconFileID) self.capture:Event("ITEM_PUSH", { bag = bagSlot, icon = iconFileID }) end
function handlers:BAG_UPDATE_DELAYED() self.capture:Event("BAG_UPDATE_DELAYED") end

function handlers:SKILL_LINES_CHANGED() self.capture:Event("SKILL_LINES_CHANGED", { fishing = self:FishingSkill() }) end
function handlers:CHAT_MSG_SKILL(text) self.capture:Event("CHAT_MSG_SKILL", { text = text, fishing = self:FishingSkill() }) end

function handlers:ZONE_CHANGED_NEW_AREA() self:RecordZone("ZONE_CHANGED_NEW_AREA") end
function handlers:ZONE_CHANGED() self:RecordZone("ZONE_CHANGED") end
function Probe:RecordZone(event)
  self.capture:Event(event, { zone = Env.call("GetRealZoneText"), sub = Env.call("GetSubZoneText"),
    map = Env.call("C_Map.GetBestMapForUnit", "player") })
end

function handlers:PLAYER_EQUIPMENT_CHANGED(slot, hasCurrent)
  if slot == 16 or slot == 17 then
    self.capture:Event("PLAYER_EQUIPMENT_CHANGED", { slot = slot, has = hasCurrent,
      itemID = Env.call("GetInventoryItemID", "player", slot) })
  end
end

function handlers:GET_ITEM_INFO_RECEIVED(itemID, success)
  local rec = self.pending[itemID]
  if not rec then return end
  self.pending[itemID] = nil
  self:FillItemInfo(rec)
  if rec.itemInfo then rec.itemInfo = self.capture:Sanitize(rec.itemInfo) end
  self.capture:Event("GET_ITEM_INFO_RECEIVED", { itemID = itemID, success = success })
end

function handlers:PLAYER_REGEN_DISABLED() self.inCombat = true; self.capture:Event("PLAYER_REGEN_DISABLED") end
function handlers:PLAYER_REGEN_ENABLED() self.inCombat = false; self.capture:Event("PLAYER_REGEN_ENABLED") end

function handlers:ADDON_ACTION_FORBIDDEN(isTainted, fn) self:OnBlocked("ADDON_ACTION_FORBIDDEN", isTainted, fn) end
function handlers:ADDON_ACTION_BLOCKED(isTainted, fn) self:OnBlocked("ADDON_ACTION_BLOCKED", isTainted, fn) end
function Probe:OnBlocked(event, isTainted, fn)
  self.capture:Event(event, { addon = isTainted, fn = fn })
  local m = self.capture.store.meta.reloadTest
  if type(m) == "table" and m.result == "requested" and isTainted == ns.name then
    m.result = "blocked"
    m.blockedFn = (not Env.isSecret(fn)) and fn or "<secret>"
  end
end

function handlers:ADDON_RESTRICTION_STATE_CHANGED(rtype, state)
  self.capture:Event("ADDON_RESTRICTION_STATE_CHANGED", { type = rtype, state = state })
end

function handlers:CHAT_MSG_ADDON(prefix, text, channel, sender)
  if ns.CommTest then ns.CommTest:OnAddonMessage(prefix, text, channel, sender) end
end

function handlers:UI_ERROR_MESSAGE(errorType, message)
  self.capture:Event("UI_ERROR_MESSAGE", { errorType = errorType, message = message })
end

local function spellName(spellID)
  if spellID == nil or Env.isSecret(spellID) then return nil end
  return Env.call("C_Spell.GetSpellName", spellID)
end

local function channelHandler(event)
  return function(self, unit, _, spellID)
    if unit ~= "player" then return end
    local name = spellName(spellID)
    if event == "UNIT_SPELLCAST_CHANNEL_START" then
      self.lastChannel = { spellID = spellID, name = name, t = Env.now() }
    end
    self.capture:Event(event, { spellID = spellID, name = name })
  end
end
for _, ev in ipairs(Probe.UNIT_EVENTS) do handlers[ev] = channelHandler(ev) end

-- (unit, target, castGUID, spellID). The target may be a secret or another player's name, so we
-- never store it.
function handlers:UNIT_SPELLCAST_SENT(unit, _, _, spellID)
  if unit ~= "player" then return end
  local name = spellName(spellID)
  self.lastSent = { spellID = spellID, name = name, t = Env.now() }
  self.capture:Event("UNIT_SPELLCAST_SENT", { spellID = spellID, name = name })
end

function Probe:OnEvent(event, ...)
  local h = handlers[event]
  if h then h(self, ...) end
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
