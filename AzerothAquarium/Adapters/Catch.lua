-- WoW glue: the production catch pipeline. Implements docs/design/owner-forks.md#decided-catch-types-2026-12-01.
-- Real fishing loot becomes normalized catch events on ns.bus:
--   CATCH_CONFIRMED   the item reached the bags (the player's own CHAT_MSG_LOOT receipt arrived)
--   CATCH_UNCONFIRMED no receipt within CONFIRM_SECONDS of the loot window ending (e.g. bags full)
-- Each event is a fresh table: itemID, name, qty, quality, kind, classID, subclassID, icon, zone,
-- subzone, mapID, hour, minute, ts, sourceKind, sourceID, inferred, confirmed, the loot window it
-- judged: windowID (this session's number for that window, counting up from 1) and windowAt (the
-- GetTime of the read that opened it), and unitAt (the GetTime of the read that listed the unit: the
-- opening read, or a later read joined to the window). CATCH_UNCONFIRMED
-- also carries reason = "bagsFull" | "leftInWindow" | "noReceipt". qty counts the units that event
-- covers: a stack confirmed by two receipts makes two events. kind comes from ns.Classify.catch
-- (Sim/Classify.lua) with ns.Catalog (Data/Catalog.lua); names are the client's own when it gives one.
-- Passive: it never loots, moves or uses items. Capture/Probe.lua keeps recording raw evidence.
local _, ns = ...
local Env = ns.Env

local Catch = {}
ns.Catch = Catch

-- A looted item's receipt must arrive within this many seconds after its loot window ends. The clock
-- starts at the end of the window (LOOT_CLOSED, or the next window opening), not when it opened: a
-- player may read a manual loot window for a long time before clicking.
Catch.CONFIRM_SECONDS = 3
-- UI_ERROR_MESSAGE errorType of "Inventory is full." (client capture 2026-12-01).
Catch.ERR_INVENTORY_FULL = 3
-- Loot events within this many seconds of a window's first event belong to that window, even after
-- its LOOT_CLOSED: LOOT_READY can fire twice about 0.25 s apart, while auto-loot closes the window
-- after about 0.14 s (docs/research/forever-api.md:74; Farscribe's 2 s re-read window, :111). No
-- second fishing window can follow that fast: each needs its own cast and bite.
Catch.SAME_WINDOW_SECONDS = 2
-- A window IsFishingLoot() does not vouch for still counts, flagged inferred, when its slots come from
-- a GameObject within this many seconds of the player's last UNIT_SPELLCAST_SENT, if that cast was in
-- ns.FISHING_SPELLS (the rule Capture/Probe.lua records evidence with). IsFishingLoot() can read false
-- at LOOT_READY, and with auto-loot LOOT_OPENED may never fire (docs/research/fishing-log-addon.md:416).
Catch.CAST_SECONDS = 30
-- Enum.LootSlotType.Item (docs/research/forever-api.md:113); money (2) and currency (3) are not catches.
Catch.LOOT_SLOT_ITEM = 1
-- While a fishing window with pending units is open, check this often whether the client still shows
-- any loot; once it shows none, the window is over even if no LOOT_CLOSED arrives for it.
Catch.WATCH_SECONDS = 1

Catch.EVENTS = { "LOOT_READY", "LOOT_OPENED", "LOOT_CLOSED", "LOOT_SLOT_CLEARED", "CHAT_MSG_LOOT", "UI_ERROR_MESSAGE" }
Catch.UNIT_EVENTS = { "UNIT_SPELLCAST_SENT" }

-- A value the addon may read: nil when absent or secret (secret values must never be compared,
-- formatted or passed into an API).
local function plain(v)
  if v == nil or Env.isSecret(v) then return nil end
  return v
end

local function plainNumber(v) v = plain(v) return type(v) == "number" and v or nil end
local function plainString(v) v = plain(v) return type(v) == "string" and v or nil end

local handlers = {}

function Catch:OnLogin()
  self.pending = {}
  self.held = {}
  self.window = nil
  self.windowCount = 0
  local frame = CreateFrame("Frame")
  self.frame = frame
  for _, ev in ipairs(Catch.EVENTS) do frame:RegisterEvent(ev) end
  for _, ev in ipairs(Catch.UNIT_EVENTS) do
    if type(frame.RegisterUnitEvent) == "function" then frame:RegisterUnitEvent(ev, "player") else frame:RegisterEvent(ev) end
  end
  frame:SetScript("OnEvent", function(_, event, ...)
    local h = handlers[event]
    if h then h(self, ...) end
  end)
end

-- Where and when: read once per fishing window.
local function stamp()
  local hour, minute = Env.call("GetGameTime")
  return {
    zone = plainString(Env.call("GetRealZoneText")),
    subzone = plainString(Env.call("GetSubZoneText")),
    mapID = plainNumber(Env.call("C_Map.GetBestMapForUnit", "player")),
    hour = plainNumber(hour), minute = plainNumber(minute),
    ts = plainNumber(Env.call("time")),
  }
end

local function packed(...) return { n = select("#", ...), ... } end

-- Every plain GUID that GetLootSourceInfo names for a slot: it returns guid, quantity pairs, one per
-- source the slot merges.
local function slotSources(i)
  local r, guids = packed(Env.call("GetLootSourceInfo", i)), {}
  for k = 1, r.n, 2 do
    local guid = plainString(r[k])
    if guid then guids[#guids + 1] = guid end
  end
  return guids
end

-- The item slots of the open loot window. The slot index comes from our own loop, never an event.
function Catch:ReadSlots()
  local n = plainNumber(Env.call("GetNumLootItems")) or 0
  local out = {}
  for i = 1, n do
    local slotType = plainNumber(Env.call("GetLootSlotType", i))
    local itemID = (slotType == nil or slotType == Catch.LOOT_SLOT_ITEM) and Env.itemIDFromLink(Env.call("GetLootSlotLink", i))
    if itemID then
      local texture, name, qty, _, quality = Env.call("GetLootSlotInfo", i)
      qty = plainNumber(qty)
      local guids = slotSources(i)
      local sourceKind, sourceID = Env.guidKind(guids[1])
      out[#out + 1] = { index = i, itemID = itemID, name = plainString(name), texture = plainNumber(texture),
        qty = (qty and qty >= 1) and math.floor(qty) or 1, quality = plainNumber(quality),
        sourceGUIDs = guids, sourceKind = sourceKind, sourceID = sourceID }
    end
  end
  return out
end

-- The set of loot-source GUIDs a read names, or nil when it names none.
local function sourcesOf(slots)
  local set
  for _, s in ipairs(slots) do
    for _, guid in ipairs(s.sourceGUIDs) do set = set or {}; set[guid] = true end
  end
  return set
end

local function overlaps(a, b)
  if not a or not b then return false end
  for guid in pairs(a) do if b[guid] then return true end end
  return false
end

-- A pending catch: the event fields plus how many units still await a receipt, and the GetTime of the read
-- that listed it (`now`).
function Catch:AddPending(w, s, inferred, now)
  local _, _, _, _, icon, classID, subclassID = Env.call("C_Item.GetItemInfoInstant", s.itemID)
  icon, classID, subclassID = plainNumber(icon), plainNumber(classID), plainNumber(subclassID)
  local name = s.name or plainString((Env.call("C_Item.GetItemInfo", s.itemID)))
  local kind, details = ns.Classify.catch({ itemID = s.itemID, name = name, quality = s.quality,
    classID = classID, subclassID = subclassID }, ns.Catalog)
  local entry = details.entry or {}
  local where = w.stamp
  local p = {
    window = w, remaining = s.qty, listedAt = now,
    catch = {
      itemID = s.itemID, name = name or entry.name, qty = s.qty, quality = s.quality or entry.quality,
      kind = kind, classID = classID or entry.classID, subclassID = subclassID or entry.subclassID,
      icon = icon or s.texture or entry.icon,
      zone = where.zone, subzone = where.subzone, mapID = where.mapID,
      hour = where.hour, minute = where.minute, ts = where.ts,
      sourceKind = s.sourceKind, sourceID = s.sourceID, inferred = inferred,
    },
  }
  self.pending[#self.pending + 1] = p
  w.entries[#w.entries + 1] = p
  return p
end

-- The window a LOOT_READY or LOOT_OPENED belongs to. Within SAME_WINDOW_SECONDS of the current
-- window's first event, loot from the same source is that window repeating (even after its
-- LOOT_CLOSED) and loot from a different source is a new window. Without source evidence on both
-- sides, a repeat joins the current window unless that one closed without being fishing loot. A new
-- window also ends the previous one: the client shows one loot window at a time.
function Catch:WindowFor(now, sources)
  local w = self.window
  if w and now - w.beganAt <= Catch.SAME_WINDOW_SECONDS then
    if sources and next(w.sources) ~= nil then
      if overlaps(sources, w.sources) then return w end
    elseif w.fishing or not w.ended then
      return w
    end
  end
  if w then self:EndWindow(w, now) end
  self.windowCount = self.windowCount + 1
  w = { id = self.windowCount, beganAt = now, entries = {}, slots = {}, sources = {}, clears = 0, taken = 0, fishing = false }
  self.window = w
  return w
end

-- Inferred fishing loot: every source any slot names is a GameObject (at least one is named), and
-- the player's last cast was Fishing, recently. A mob (Creature), an item from the bags (Item) or a
-- chest opened with another cast never qualifies.
function Catch:Inferable(slots, now)
  local cast = self.lastFishingCast
  if not cast or now - cast > Catch.CAST_SECONDS then return false end
  local fromObject = false
  for _, s in ipairs(slots) do
    for _, guid in ipairs(s.sourceGUIDs) do
      if Env.guidKind(guid) ~= "GameObject" then return false end
      fromObject = true
    end
  end
  return fromObject
end

function Catch:OnLoot()
  local now = Env.now()
  local isFishing = plain(Env.call("IsFishingLoot")) == true
  local slots = self:ReadSlots()
  local sources = sourcesOf(slots)
  local w = self:WindowFor(now, sources)
  if not w.fishing then
    if not (isFishing or self:Inferable(slots, now)) then
      -- Not a catch, but remember where its loot came from: a fishing window from another source
      -- within SAME_WINDOW_SECONDS is then a new window, never this one (Codex integration pass 2: a
      -- mob window whose LOOT_CLOSED went missing was joined, and its held receipt claimed).
      for guid in pairs(sources or {}) do w.sources[guid] = true end
      return
    end
    w.fishing = true
    w.stamp = stamp()
  elseif not (isFishing or overlaps(sources, w.sources)) then
    return -- a later read that neither IsFishingLoot() nor the window's own loot source vouches for
  end
  if isFishing then
    w.vouched = true -- IsFishingLoot() confirmed what the window was
    for _, p in ipairs(w.entries) do p.catch.inferred = false end
  end
  for guid in pairs(sources or {}) do w.sources[guid] = true end
  local added = false
  for _, s in ipairs(slots) do
    if not w.slots[s.index] then
      local p = self:AddPending(w, s, not w.vouched, now)
      w.slots[s.index] = p
      self:Claim(p, w)
      added = true
    end
  end
  if not added then return end
  -- One cast, one bobber, one window: a cast-less GameObject looted soon after (a quest object,
  -- say) must not count as a second catch.
  self.lastFishingCast = nil
  if w.ended then self:StartClocks(w, now) else self:WatchWindow(w) end
end

-- Units of an ended window have until CONFIRM_SECONDS after its end to show a receipt, including
-- units a repeated LOOT_READY lists after the end.
function Catch:StartClocks(w, now)
  local due, waiting = w.endedAt + Catch.CONFIRM_SECONDS, false
  for _, p in ipairs(w.entries) do
    if not p.done and not p.deadline then p.deadline = due; waiting = true end
  end
  if waiting then Env.call("C_Timer.After", math.max(due - now, 0) + 0.05, function() self:Sweep() end) end
end

function Catch:EndWindow(w, now)
  if w.ended then return end
  w.ended = true
  w.endedAt = now
  self:StartClocks(w, now)
end

-- An open fishing window ends when the client shows no loot any more, so no unit waits forever for
-- a LOOT_CLOSED that never comes. An unreadable count keeps the window open.
function Catch:WatchWindow(w)
  if w.watched then return end
  w.watched = true
  local function check()
    if w.ended then return end
    if plainNumber(Env.call("GetNumLootItems")) == 0 then
      self:EndWindow(w, Env.now())
    else
      Env.call("C_Timer.After", Catch.WATCH_SECONDS, check)
    end
  end
  Env.call("C_Timer.After", Catch.WATCH_SECONDS, check)
end

-- Why a unit went unconfirmed: "bagsFull" ("Inventory is full." while it was pending), else
-- "leftInWindow" (nothing at all was taken from its window), else "noReceipt".
local function reasonOf(p)
  if p.bagsFull then return "bagsFull" end
  if p.window.clears == 0 then return "leftInWindow" end
  return "noReceipt"
end

function Catch:Emit(event, p, qty, confirmed)
  local out = {}
  for k, v in pairs(p.catch) do out[k] = v end
  out.qty = qty
  out.confirmed = confirmed
  out.windowID, out.windowAt, out.unitAt = p.window.id, p.window.beganAt, p.listedAt
  if not confirmed then out.reason = reasonOf(p) end
  if ns.bus then ns.bus:Emit(event, out) end
end

-- Units still without a receipt at their deadline are reported unconfirmed, once.
function Catch:Sweep()
  local now = Env.now()
  local keep = {}
  for _, p in ipairs(self.pending) do
    if not p.done and p.deadline and now >= p.deadline then
      p.done = true
      self:Emit("CATCH_UNCONFIRMED", p, p.remaining, false)
    end
    if not p.done then keep[#keep + 1] = p end
  end
  self.pending = keep
end

-- Confirms up to `count` units of p; returns how many of the count are left. A slot's first
-- confirmation accounts for one of its window's LOOT_SLOT_CLEARED (window.taken).
function Catch:Take(p, count)
  if not p.counted then
    p.counted = true
    p.window.taken = p.window.taken + 1
  end
  local take = math.min(count, p.remaining)
  p.remaining = p.remaining - take
  if p.remaining == 0 then p.done = true end
  self:Emit("CATCH_CONFIRMED", p, take, true)
  return count - take
end

-- A receipt confirms the oldest pending units of its item; returns how many of the count are left.
-- A unit of an earlier window counts only if something taken from that window is still unconfirmed:
-- its slot was already partly confirmed, or the window has more clears than confirmed slots. So a
-- fish left in a window the player closed cannot be confirmed by a later window's receipt for the
-- same item (verifier catch-1: a mob's drop, or the next cast's catch), even when the player took
-- and confirmed another slot of that window (Codex integration pass 1). A money slot's clear
-- cannot be told apart from an item's, so a window where only the money was taken still vouches.
function Catch:Confirm(itemID, count)
  for _, p in ipairs(self.pending) do
    if count <= 0 then break end
    local w = p.window
    if not p.done and p.catch.itemID == itemID and (w == self.window or p.counted or w.clears > w.taken) then
      count = self:Take(p, count)
    end
  end
  return count
end

-- A receipt nothing claims is held for CONFIRM_SECONDS, tied to the window that was current: a
-- repeated LOOT_READY of that same window may yet list its slot. It can never confirm a unit of
-- another window, so an item bought or crafted earlier cannot stand in for a later catch.
function Catch:Hold(itemID, count, now)
  local keep = {}
  for _, h in ipairs(self.held) do
    if h.count > 0 and now - h.t <= Catch.CONFIRM_SECONDS then keep[#keep + 1] = h end
  end
  keep[#keep + 1] = { itemID = itemID, count = count, t = now, window = self.window }
  self.held = keep
end

-- A unit just listed takes any held receipt for its item from its own window (a window is re-read
-- only within SAME_WINDOW_SECONDS of its start, so such a receipt is always recent).
function Catch:Claim(p, w)
  for _, h in ipairs(self.held) do
    if p.done then return end
    if h.window == w and h.itemID == p.catch.itemID and h.count > 0 then h.count = self:Take(p, h.count) end
  end
end

function handlers:LOOT_READY() self:OnLoot() end
function handlers:LOOT_OPENED() self:OnLoot() end
function handlers:LOOT_CLOSED()
  if self.window then self:EndWindow(self.window, Env.now()) end
end

-- Counted, never indexed: its slot number is unreliable (a money-plus-item window fires
-- LOOT_SLOT_CLEARED(1) twice, docs/research/forever-api.md:80).
function handlers:LOOT_SLOT_CLEARED()
  local w = self.window
  if w and not w.ended then w.clears = w.clears + 1 end
end

-- "Inventory is full." while units are pending explains why their receipts may never come. It only
-- annotates: the player can still free a slot and loot, and the error also fires outside fishing.
function handlers:UI_ERROR_MESSAGE(errorType)
  if plainNumber(errorType) ~= Catch.ERR_INVENTORY_FULL then return end
  for _, p in ipairs(self.pending) do
    if not p.done then p.bagsFull = true end
  end
end

-- (unitTarget, target, castGUID, spellID). The player's own SENT spellID is plain on Forever, but any
-- unreadable cast still replaces the last one: it cannot vouch for a Fishing cast.
function handlers:UNIT_SPELLCAST_SENT(unit, _, _, spellID)
  if plainString(unit) ~= "player" then return end
  spellID = plainNumber(spellID)
  local spells = ns.FISHING_SPELLS
  if spellID and spells and spells[spellID] == true then
    self.lastFishingCast = Env.now()
  else
    self.lastFishingCast = nil
  end
end

-- (text, playerName, ..., lineID, guid, ...): the 12th payload value identifies the player's own lines.
function handlers:CHAT_MSG_LOOT(text, ...)
  local guid = plainString((select(11, ...)))
  if guid == nil or guid ~= plainString(Env.call("UnitGUID", "player")) then return end
  text = plainString(text)
  local itemID = text and Env.itemIDFromLink(text)
  if not itemID then return end
  local count = tonumber(text:match("|h|rx(%d+)") or text:match("|hx(%d+)")) or 1
  self:Sweep() -- "within 3 s" is strict, even if the timer runs late
  count = self:Confirm(itemID, count)
  if count > 0 then self:Hold(itemID, count, Env.now()) end
end

ns.RegisterModule("Catch", Catch)
