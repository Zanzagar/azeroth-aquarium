-- The fishing trace (capture.meta.fishingTrace): a short list nothing else can push out, so a save can still tell
-- whether the addon missed a catch or the fish were caught where it did not run, after the window log (400 windows) and
-- the event ring (600 events) rolled over. Capture/Probe.lua calls it from its own handlers; it registers no events.
--
-- Rows are flat and dense, oldest first, each with `e` (its kind), `at` (GetServerTime), `session` and `map`:
--   login   the Fishing rank and max at login, `prev` (the last rank a row recorded for this character) and, when the rank
--           rose since that row, `gap` (by how much: fishing happened where the addon did not record, or, with
--           unread = "yes", perhaps where it did but could not read the rank). capture = "off"
--           when capture was off, which only this row may note; damaged = "yes" when the saved trace had to be repaired.
--   rank    the rank moved from the last recorded one: `old` (the rank seen just before), `rank` and `max`, and the whole
--           seconds since the session's last Fishing cast (`castAge`) and last loot window's last read (`windowAge`).
--           `gap` and `unread` as for login: what had risen before this change.
--   cast    a cast the client calls Fishing: `spell`, and `known`, whether ns.FISHING_SPELLS lists it ("yes" or "no").
--   window  a loot window first read at most CAST_SECONDS after such a cast (`castAge`, `spell`), or whose loot
--           IsFishingLoot() ever called fishing. `window` is its id in capture.windows; `ready` and `opened` what
--           IsFishingLoot() said at LOOT_READY and LOOT_OPENED ("yes" once any read said so), and closed = "yes" when it
--           still did at LOOT_CLOSED; `slots` the most slots a read listed; `item` and `src` the first slot's item and
--           source kind; `own` whether, IsFishingLoot() aside, the loot can only be that cast's (ownLoot: "yes", "no", or
--           "unclear" when the client hid what would decide it); `catch` whether the probe stored a catch of that loot;
--           `confirmed` whether Adapters/Catch confirmed one ("no": it judged the loot lost; none: no verdict yet).
-- Beside it, capture.meta.fishingTraceState holds `ranks`, each character's last recorded rank, `unread`, the characters
-- whose rank was hidden or missing at some read since then while capture was on, `dropped`, how many rows between the
-- first FIRST and the last LAST were let go, and `pinned`, the ids of the newest MAX_PINNED window rows, oldest first:
-- their records outlast the window log's cap.
-- It never holds a name or a player's GUID.
local _, ns = ...
local Env = ns.Env
local Util = ns.Util

local Trace = {}
ns.FishingTrace = Trace

Trace.FIRST, Trace.LAST = 100, 200 -- rows kept from the start and from the end; the ones between are counted
Trace.MAX_PINNED = 100 -- the newest window rows whose records Capture/Probe.lua keeps through its cap
Trace.CAST_SECONDS = 40 -- how long after a Fishing cast a loot window still gets a row
Trace.INFER_SECONDS = 30 -- how long the cast vouches for loot IsFishingLoot() does not: Adapters/Catch.lua's CAST_SECONDS

local function plainNumber(v)
  if Env.isSecret(v) or type(v) ~= "number" then return nil end
  return v
end

-- Adds a row, stamped. Every value is sanitized, as in the rest of the capture.
function Trace:Add(row)
  local store = self.capture.store
  row.at, row.session, row.map = Env.call("GetServerTime"), store.sessions, Env.call("C_Map.GetBestMapForUnit", "player")
  for k, v in pairs(row) do row[k] = self.capture:Sanitize(v) end
  local rows, state = store.meta.fishingTrace, self.state
  rows[#rows + 1] = row
  while #rows > Trace.FIRST + Trace.LAST do
    table.remove(rows, Trace.FIRST + 1)
    state.dropped = (state.dropped or 0) + 1
  end
end

-- The entries of a saved list that are of the right kind, in their order, as a dense list; and whether that changed anything.
local function readable(saved, kind)
  if type(saved) ~= "table" then return {}, saved ~= nil end
  local keys, list, damaged = {}, {}, false
  for k, v in pairs(saved) do
    if type(k) == "number" and type(v) == kind then keys[#keys + 1] = k else damaged = true end
  end
  table.sort(keys)
  for i, k in ipairs(keys) do
    list[i], damaged = saved[k], damaged or k ~= i
  end
  return list, damaged
end

-- A window id, "<session>.<n>", as its two numbers.
local function idParts(id)
  local session, n = tostring(id):match("^(%d+)%.(%d+)$")
  return tonumber(session), tonumber(n)
end

-- The newest MAX_PINNED of the saved pins and the window ids the rows still name, in the order the windows began, and
-- whether a saved one was no window id. A sound save's rows name no window its pins lack, except ones let go for newer pins.
local function newestPins(saved, rows)
  local pins, known, wrong = {}, {}, false
  local function add(id)
    if not known[id] and idParts(id) then known[id], pins[#pins + 1] = true, id end
  end
  for _, id in ipairs(saved) do
    add(id)
    wrong = wrong or not known[id]
  end
  for _, row in ipairs(rows) do
    if row.e == "window" and row.window ~= nil then add(row.window) end
  end
  table.sort(pins, function(a, b)
    local as, an = idParts(a)
    local bs, bn = idParts(b)
    if as ~= bs then return as < bs end
    return an < bn
  end)
  while #pins > Trace.MAX_PINNED do table.remove(pins, 1) end
  return pins, wrong
end

-- The saved state with every value of the right kind, and whether one was not. Pins and last ranks it lost are taken from
-- the rows.
local function readableState(saved, rows)
  local lost = type(saved) ~= "table" and (saved ~= nil or #rows > 0)
  if type(saved) ~= "table" then saved = { ranks = {}, pinned = {} } end
  local state, pins, damaged = { ranks = {}, unread = {} }, readable(saved.pinned, "string")
  local wrong
  state.pinned, wrong = newestPins(pins, rows)
  lost = lost or damaged or wrong or type(saved.pinned) ~= "table" or type(saved.ranks) ~= "table"
  for who in pairs(type(saved.unread) == "table" and saved.unread or {}) do state.unread[who] = true end
  for _, row in ipairs(rows) do
    if type(row.who) == "string" and type(row.rank) == "number" then state.ranks[row.who] = row.rank end
  end
  for who, rank in pairs(type(saved.ranks) == "table" and saved.ranks or {}) do
    if type(rank) == "number" then state.ranks[who] = rank else lost = true end
  end
  if type(saved.dropped) == "number" and saved.dropped >= 0 and saved.dropped < math.huge then
    state.dropped = saved.dropped
  elseif saved.dropped ~= nil then
    lost = true
  end
  return state, lost
end

-- The save is account-wide, so the rows of several characters share it. Class and race IDs tell most of them apart
-- without naming anyone; two characters of one class and race still look like one.
local function characterKey()
  local _, _, class = Env.call("UnitClass", "player")
  local _, _, race = Env.call("UnitRace", "player")
  return ("%s.%s"):format(tostring(plainNumber(class) or "?"), tostring(plainNumber(race) or "?"))
end

-- The client's own name for Fishing's first rank (7620: docs/research/forever-api.md section a3), or nil while it gives none.
local function fishingName()
  local name = Env.call("C_Spell.GetSpellName", 7620)
  if Env.isSecret(name) or type(name) ~= "string" then return nil end
  return name
end

local function rise(from, to) return from and to and to > from and to - from or nil end

-- A login or rank row, with what the character's rank had risen by since its last recorded rank, up to `before`.
local function addRank(self, row, before)
  local state, who = self.state, self.who
  row.who, row.gap = who, rise(state.ranks[who], before)
  if row.gap and state.unread[who] then row.unread = "yes" end
  self:Add(row)
end

-- skill: Probe:FishingSkill().
function Trace:Login(capture, skill)
  self.capture = capture
  local meta = capture.store.meta
  local lostRows, lostState
  meta.fishingTrace, lostRows = readable(meta.fishingTrace, "table")
  self.state, lostState = readableState(meta.fishingTraceState, meta.fishingTrace)
  meta.fishingTraceState = self.state
  self.who, self.name = characterKey(), fishingName()
  local rank, prev = plainNumber(skill.rank), self.state.ranks[self.who]
  addRank(self, { e = "login", rank = skill.rank, max = skill.max, prev = prev,
    capture = not capture:Enabled() and "off" or nil, damaged = (lostRows or lostState) and "yes" or nil }, rank)
  self.rank, self.lastCast, self.castBefore = rank, nil, nil
  self.state.ranks[self.who] = rank or prev
  self.state.unread[self.who] = not rank and (capture:Enabled() or self.state.unread[self.who]) or nil
end

-- Seconds from t to now, to the millisecond as GetTime gives them (floating point leaves a hair either side).
local function since(now, t) return Util.round(now - t, 3) end
local function age(now, t) return t and math.floor(since(now, t)) or nil end

-- Every read of the rank (SKILL_LINES_CHANGED, CHAT_MSG_SKILL, a catch): a row when it is not the last recorded one. It is
-- followed while capture is off too, in memory only, so the next row can tell a skill-up seen now from those nothing
-- recorded. One hidden then leaves nothing to compare with: whatever rose since the last recorded rank is a gap.
function Trace:Rank(skill, now, windowAt)
  self.name = self.name or fishingName()
  local rank, old, state, enabled = plainNumber(skill.rank), self.rank, self.state, self.capture:Enabled()
  self.rank = rank or (enabled and old) or nil
  if not enabled then return end
  local seen = self.rank -- while it is hidden, the last one seen: a rise from before is a row before it is forgotten
  if seen and seen ~= state.ranks[self.who] then
    addRank(self, { e = "rank", old = old, rank = seen, max = skill.max,
      castAge = age(now, self.lastCast and self.lastCast.t), windowAge = age(now, windowAt) }, old or seen)
    state.ranks[self.who] = seen
  end
  state.unread[self.who] = not rank or nil
end

-- Does the client name a cast's spell as it names Fishing? nil when nothing can tell: a hidden name, or none (the spell ID
-- was secret, or the client gave no name for it or for Fishing).
function Trace:IsFishingName(name)
  if self.name == nil or Env.isSecret(name) or name == nil then return nil end
  return name == self.name
end

-- A UNIT_SPELLCAST_SENT of the player's that the client calls Fishing: its ID is listed (known), or its name is Fishing's.
-- sent: the probe's record of it, which its next windows hold as castRef unless another spell is cast first.
function Trace:Cast(spellID, known, now, sent)
  local last = self.lastCast
  if not last or now - last.t >= ns.Probe.BITE_SECONDS then self.castBefore = last end -- else the same press again
  self.lastCast = { t = now, spell = spellID, sent = sent }
  if not self.capture:Enabled() then return end
  self:Add({ e = "cast", spell = spellID, known = known and "yes" or "no" })
end

-- "yes" stands over any later answer, and "<secret>" over a "no".
local function answer(old, said)
  if Env.isSecret(said) then said = "<secret>" elseif said ~= nil then said = said == true and "yes" or "no" end
  if said == nil or old == "yes" or (old == "<secret>" and said == "no") then return old end
  return said
end

-- The Fishing cast a read at `now` may come from: the last one, or the one before when the last was made only just now
-- (Probe.BITE_SECONDS). Loot that is or may be fishing loot (Probe:FishingLoot) keeps the one it had at its first read, as
-- the client can list a catch again after the next cast.
local function castFor(self, loot, now)
  if loot and loot.traceCast ~= nil then return loot.traceCast or nil end
  local cast, before = self.lastCast, self.castBefore
  if before and since(now, cast.t) < ns.Probe.BITE_SECONDS and since(now, before.t) <= Trace.CAST_SECONDS then cast = before end
  if loot then loot.traceCast = cast or false end
  return cast
end

-- The row of the probe's live window w (Probe:BeginWindow), kept with it from its first read, listed once it qualifies.
local function rowOf(w)
  if not w.trace then w.trace = { e = "window", window = w.rec.id, catch = "no" } end
  return w.trace
end

-- Notes in window w's row the cast it may come from, anew at each read: a window can stay open into the next cast's bite.
local function bindCast(self, w, loot)
  local cast = castFor(self, loot, w.lastLootAt)
  local at = cast and cast.t > w.firstAt and w.lastLootAt or w.firstAt
  if cast and since(at, cast.t) > Trace.CAST_SECONDS then cast = nil end
  w.traceCast, w.trace.castAge, w.trace.spell = cast, cast and age(at, cast.t), cast and cast.spell
end

-- Window w, fishing loot, had its Fishing cast: no other window can (Catch:OnLoot). An empty one leaves it, as there.
local function useCast(w)
  local cast = w.traceCast
  if cast and w.traceListed then cast.window = cast.window or w end
end

-- Lists window w's row, once, and pins its record.
local function list(self, w)
  if w.traced then return end
  w.traced = true
  self:Add(w.trace)
  Util.pushCapped(self.state.pinned, w.rec.id, Trace.MAX_PINNED)
end

-- Can this read's loot only be window w's Fishing cast's? By Adapters/Catch.lua's rules for loot IsFishingLoot() does not
-- vouch for (Catch:Inferable, Catch:OnLoot): every source is an object, the cast was at most INFER_SECONDS ago with no
-- other spell cast since, and one cast vouches for one window. "no" for a creature's; "unclear" when the client hid what
-- would decide it; nil when the read shows nothing.
local function ownLoot(self, w, isFishing, n, slots, sent)
  local cast, object, hidden = w.traceCast, false, Env.isSecret(n)
  for _, slot in ipairs(slots) do
    for _, kind in ipairs(slot.srcKinds or { slot.srcKind }) do
      if kind ~= "GameObject" then return "no" end
    end
    local sources = slot.srcKinds and #slot.srcKinds or (slot.srcKind and 1 or 0) -- the readable ones
    if Env.isSecret(slot.link) or (slot.itemID and (sources == 0 or sources < slot.nSources)) then
      hidden = true
    elseif slot.itemID then
      object = true
    end
  end
  local latest = cast and (cast.sent == sent or self.lastCast.sent == sent) -- itself, or Fishing pressed again
  local vouched = latest and (cast.window or w) == w and since(w.lastLootAt, cast.t) <= Trace.INFER_SECONDS
  if vouched and object and not hidden then return "yes" end
  if Env.isSecret(isFishing) or (vouched and hidden) then return "unclear" end
end

-- A LOOT_READY or LOOT_OPENED of window w, with what IsFishingLoot() and GetNumLootItems() returned and the slots read.
-- sent: the player's last cast (Probe.cast).
function Trace:Read(w, event, isFishing, n, slots, loot, sent)
  local row, field = rowOf(w), event == "LOOT_READY" and "ready" or "opened"
  bindCast(self, w, loot)
  row[field] = answer(row[field], isFishing)
  local most, count = plainNumber(row.slots) or 0, plainNumber(n)
  if Env.isSecret(n) and most == 0 then
    row.slots = "<secret>"
  elseif count and (count > most or not row.slots) then
    row.slots = count
  end
  local first = slots[1]
  if first then
    w.traceListed = true
    row.item = row.item or self.capture:Sanitize(first.itemID)
    row.src = row.src or self.capture:Sanitize(first.srcKind)
  end
  if row.own ~= "yes" then row.own = ownLoot(self, w, isFishing, n, slots, sent) or row.own or "no" end
  local fishing = row.ready == "yes" or row.opened == "yes"
  if fishing or row.own == "yes" then useCast(w) end
  if w.traceCast or fishing then list(self, w) end
end

-- Loot read while capture is off, when no window is kept. It adds no row, but it spends the Fishing cast it came from.
function Trace:Unrecorded(sent, now, isFishing, n, slots, loot)
  local w = { traceCast = castFor(self, loot, now), traceListed = slots[1] ~= nil, lastLootAt = now }
  if answer(nil, isFishing) == "yes" or ownLoot(self, w, isFishing, n, slots, sent) == "yes" then useCast(w) end
end

-- A LOOT_CLOSED of window w, with what IsFishingLoot() still said.
function Trace:Closed(w, isFishing)
  if Env.isSecret(isFishing) or isFishing ~= true then return end
  rowOf(w).closed = "yes"
  useCast(w)
  list(self, w)
end

-- The set of window ids whose records the probe's cap passes over.
function Trace:Pinned()
  local set = {}
  for _, id in ipairs(self.state.pinned) do set[id] = true end
  return set
end

-- The probe stored a catch from window w.
function Trace:Caught(w) rowOf(w).catch = "yes" end

-- Window w's verdicts changed.
function Trace:Verdict(w)
  local confirmed
  for _, v in ipairs(w.rec.verdicts) do
    if v.confirmed then confirmed = "yes" else confirmed = confirmed or "no" end
  end
  rowOf(w).confirmed = confirmed
end

-- /aquarium capture clear. The last ranks stay: the next gap is measured from them.
function Trace:Clear()
  self.capture.store.meta.fishingTrace, self.state.pinned, self.state.dropped = {}, {}, nil
end
