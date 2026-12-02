-- Replay a client capture's loot windows through Adapters/Catch and compare its verdicts with the client's:
--   lua tools/replay.lua <SavedVariables file>        (from the repository root; or: make replay FILE=<file>)
-- Exit status: 0 when no window is a MISMATCH (also when there is nothing to replay, or a window is INCONCLUSIVE), 1 on
-- any MISMATCH, 2 when the file cannot be read.
-- As a library (tests): local Replay = assert(loadfile("tools/replay.lua"))()
--   Replay.load(path) -> db; Replay.run(db, opts) -> result; Replay.lines(result, path) -> { line, ... };
--   Replay.main({ path }, opts) -> exit status. opts.prepare(ns, env, ctl) runs on each fresh addon before its replay
--   starts (tests inject Catch mutations with it); opts.print receives the lines (default: print).
--
-- Evidence tier: stub-verified. Each capture.windows record (Capture/Probe.lua) is replayed into a FRESH addon booted
-- in the stub client (tests/stubs/wow_env.lua). Its Catch learns only what the replay feeds it, each at its recorded
-- GetTime, from the records' own data:
--   * events: LOOT_READY and LOOT_OPENED, with what IsFishingLoot, GetNumLootItems and each slot (type, link, name,
--     quantity, quality, loot sources) read then; LOOT_SLOT_CLEARED; LOOT_CLOSED, after which the client shows what
--     GetNumLootItems read at the close; the player's own CHAT_MSG_LOOT; UI_ERROR_MESSAGE; UNIT_SPELLCAST_SENT;
--   * the player's cast before each window (rec.cast), ahead of anything with the same time, and the receipts of
--     each receipt period (rec.receipts).
-- Catch's verdict on a window depends on the windows around it (one Fishing cast feeds one window, a receipt confirms
-- an older window's unit first, an "Inventory is full." marks every pending unit, the next read ends a window), so a
-- window's replay is fed everything its run of records holds (records with consecutive ids in one session, from the
-- run's first) up to DUE_SECONDS after the window's last activity, and on while a unit listed at one of its reads still
-- awaits a verdict (Catch can keep a window open across the probe's records). Events Catch does not listen to are left
-- out. Only the verdicts on units listed at one of the record's own reads (their unitAt; windowAt for a Catch before
-- unitAt) are compared with the record's verdicts, as Capture/Probe.lua files them: the read that listed a unit can sit
-- in a later record than the read that opened its Catch window (Catch reads only item slots, so a mob window of money
-- alone names no loot source for it, and Catch joins the next read to that window while the probe starts a new
-- record). They are compared as multisets of (confirmed, item, quantity, reason, inferred): MATCH, MISMATCH (with the
-- difference), NO-VERDICT (neither side judged anything: not a catch) or INCONCLUSIVE, where what differs is what the
-- capture cannot show: verdicts Catch makes only after the last moment the capture shows of its session (the client may
-- have saved before them), or, in a window no recorded LOOT_CLOSED ended, verdicts that differ where the client judged
-- no more of any item than the replay (Catch's watcher ends such a window once the client shows no loot, and a capture
-- does not show when that was, or that it was before the capture ends). Times and kinds are not compared: Catch's
-- timers fire on the client's next frame, and kinds come from item data a capture does not hold.
local W = dofile("tests/stubs/wow_env.lua")

local Replay = {}

-- After a record's last event or receipt, how long its inputs are fed whatever happens (Catch joins a read within
-- SAME_WINDOW_SECONDS, 2 s, of a window's first read, even one the probe files in the next record), with a margin.
-- Units listed at the record's reads that are still pending are fed on until judged, however long that takes.
Replay.DUE_SECONDS = 5
-- After the last input, time for every timer still set to run out.
Replay.SETTLE_SECONDS = 10
Replay.SECRET = "<secret>" -- what Core/Capture.lua stores for a secret value
-- Capture/Probe.lua ends a record at its first event WINDOW_TAIL seconds after its last LOOT_CLOSED ("tail"), or
-- WINDOW_TIMEOUT seconds after its last read ("timeout"): its session went on at least that long.
Replay.WINDOW_TAIL, Replay.WINDOW_TIMEOUT = 5, 120
-- A replayed verdict made more than TICK after the last moment its session shows came after the capture ends (GetTime
-- is kept to the millisecond).
Replay.TICK = 0.0015
-- A run that begins past its session's first record (the probe keeps the last 400 records, and /aquarium capture clear
-- drops them all) starts Catch without the state those records left. Catch forgets it within STATE_SECONDS of the
-- run's first read: Adapters/Catch.lua's CAST_SECONDS (a cast vouches for loot), SAME_WINDOW_SECONDS (a read joins a
-- window) and CONFIRM_SECONDS (a unit is due after its window ends).
Replay.STATE_SECONDS = 30 + 2 + 3

local function list(t) return type(t) == "table" and t or {} end
local function num(v) return type(v) == "number" and v or nil end
local function plain(v) if v == Replay.SECRET then return nil end return v end

-- The SavedVariables file is loaded as DATA in an empty environment (no functions reachable).
function Replay.load(path)
  local chunk = assert(loadfile(path))
  local env = {}
  setfenv(chunk, env)
  chunk()
  return env.AzerothAquariumDB or {}
end

-- A record id is "<session>.<n>": n counts the session's windows, so records n and n + 1 followed each other.
local function idOf(rec)
  local s, n = tostring(rec.id):match("^(.-)%.(%d+)$")
  return s, tonumber(n)
end

local function follows(a, b) -- does record b come right after record a in the same session?
  local as, an = idOf(a)
  local bs, bn = idOf(b)
  return as ~= nil and as == bs and bn == an + 1
end

-- Stretches of records that followed each other, each a list of indices into ws.
local function runsOf(ws)
  local runs = {}
  for i, rec in ipairs(ws) do
    local run = runs[#runs]
    if run and follows(ws[run[#run]], rec) then run[#run + 1] = i else runs[#runs + 1] = { i } end
  end
  return runs
end

local function isRead(e) return e.e == "LOOT_READY" or e.e == "LOOT_OPENED" end

-- The latest GetTime a record shows its session reached: its events, receipts and verdicts, and the time its tail or
-- timeout took when the probe ended it so.
local function reachedOf(rec)
  local t, lastRead, lastClose = num(rec.t0) or -math.huge, nil, nil
  for _, field in ipairs({ "ev", "receipts", "verdicts" }) do
    for _, x in ipairs(list(rec[field])) do if num(x.t) and x.t > t then t = x.t end end
  end
  for _, e in ipairs(list(rec.ev)) do
    if num(e.t) and isRead(e) then lastRead = e.t end
    if num(e.t) and e.e == "LOOT_CLOSED" then lastClose = e.t end
  end
  if rec.ended == "tail" and lastClose then t = math.max(t, lastClose + Replay.WINDOW_TAIL) end
  if rec.ended == "timeout" and lastRead then t = math.max(t, lastRead + Replay.WINDOW_TIMEOUT) end
  return t
end
local function receiptKey(t, itemID, count) return tostring(t) .. "|" .. tostring(itemID) .. "|" .. tostring(count or 1) end
-- The recorded events feed() passes on: the ones Adapters/Catch.lua listens to (Catch.EVENTS, Catch.UNIT_EVENTS).
local FED = { LOOT_READY = true, LOOT_OPENED = true, LOOT_CLOSED = true, LOOT_SLOT_CLEARED = true, CHAT_MSG_LOOT = true,
  UI_ERROR_MESSAGE = true, UNIT_SPELLCAST_SENT = true }

-- Everything a run feeds, in recorded order: inputs { t, kind = "event" | "cast" | "receipt", data }; each record's
-- read times (reads[i][t]); how many of the run's records hold a read at each time (owners[t]); and the last moment the
-- capture shows of the run's session (reached: a session's records are one run). At one time a cast goes first (it came
-- before its window's first read), then each record's inputs in the run's order.
local function timeline(ws, run)
  local inputs, reads, owners, reached = {}, {}, {}, -math.huge
  for _, i in ipairs(run) do reached = math.max(reached, reachedOf(ws[i])) end
  local function add(t, kind, data, rank, ord)
    if num(t) then inputs[#inputs + 1] = { t = t, kind = kind, data = data, rank = rank, ord = ord, seq = #inputs + 1 } end
  end
  local sentAt, inEvents = {}, {} -- inEvents[key][pos]: that receipt's lines in the events of the run's record pos
  for pos, i in ipairs(run) do
    reads[i] = {}
    for _, e in ipairs(list(ws[i].ev)) do
      if FED[e.e] then add(e.t, "event", e, 1, pos) end
      if num(e.t) and isRead(e) and not reads[i][e.t] then
        reads[i][e.t] = true
        owners[e.t] = (owners[e.t] or 0) + 1
      end
      if e.e == "UNIT_SPELLCAST_SENT" and num(e.t) then sentAt[e.t] = true end
      if e.e == "CHAT_MSG_LOOT" and e.mine == true and e.itemID ~= nil then
        local key = receiptKey(e.t, e.itemID, e.count)
        inEvents[key] = inEvents[key] or {}
        inEvents[key][pos] = (inEvents[key][pos] or 0) + 1
      end
    end
  end
  -- The cast before each record, unless an event holds that SENT already (it came while an earlier record was open).
  -- It came before the record's first read, so it goes ahead of anything with the same time.
  for pos, i in ipairs(run) do
    local c = ws[i].cast
    if type(c) == "table" and num(c.t) and not sentAt[c.t] then
      sentAt[c.t] = true
      add(c.t, "cast", c, 0, pos)
    end
  end
  -- Each record lists every receipt of its receipt period (from its first read on), so one receipt can sit in several
  -- lists, and in the events of the record that was open when it came. Each line belongs to the newest record listing
  -- it: walking the run back from its newest record, a record's lines are those its list holds beyond the newer
  -- records' lines. The ones its events lack (the 200-event cap dropped them) are fed after its events with their
  -- time, and before a later record's.
  local listed, keys, sample = {}, {}, {} -- listed[key][pos]: that receipt's lines in record pos's list
  for pos, i in ipairs(run) do
    for _, x in ipairs(list(ws[i].receipts)) do
      local key = receiptKey(x.t, x.itemID, x.count)
      if not listed[key] then listed[key], keys[#keys + 1], sample[key] = {}, key, x end
      listed[key][pos] = (listed[key][pos] or 0) + 1
    end
  end
  for _, key in ipairs(keys) do
    local newer = 0
    for pos = #run, 1, -1 do
      local own = (listed[key][pos] or 0) - newer
      if own > 0 then
        local inEv = inEvents[key] and inEvents[key][pos] or 0
        for _ = 1, own - inEv do add(sample[key].t, "receipt", sample[key], 1, pos) end
        newer = newer + own
      end
    end
  end
  table.sort(inputs, function(a, b)
    if a.t ~= b.t then return a.t < b.t end
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.ord ~= b.ord then return a.ord < b.ord end
    return a.seq < b.seq
  end)
  return { inputs = inputs, reads = reads, owners = owners, reached = reached }
end

-- The probe keeps each loot source of a slot as its kind, ID and the spawn part's last 6 characters (never a
-- player's): srcKind/srcId/srcTag for the first, and srcKinds/srcIds/srcTags for every one when the slot merges
-- several. The GUIDs are rebuilt from those: one source always gives one GUID, which is all Catch compares
-- (Env.guidKind reads the kind and the ID back). A probe before srcIds kept only the kinds of the others; those get a
-- made-up identity, and the second value says so.
local function guidOf(kind, id, tag, k)
  return ("%s-0-0-0-0-%s-%s%s"):format(kind, num(id) and tostring(id) or "x", type(tag) == "string" and tag or "untagged",
    k and ("." .. k) or "")
end

local function sourcesOf(s)
  local out, kinds = {}, list(s.srcKinds)
  local function add(guid) out[#out + 1], out[#out + 2] = guid, 1 end
  if #kinds > 1 and type(s.srcTags) == "table" then
    local ids = list(s.srcIds)
    for k = 1, #kinds do
      if type(kinds[k]) == "string" then add(guidOf(kinds[k], ids[k], s.srcTags[k])) end
    end
    return out, false
  end
  if type(s.srcKind) == "string" and s.srcKind ~= Replay.SECRET then add(guidOf(s.srcKind, s.srcId, s.srcTag)) end
  for k = 2, #kinds do
    if type(kinds[k]) == "string" then add(guidOf(kinds[k], nil, s.srcTag, k)) end
  end
  return out, #kinds > 1
end

-- What the loot APIs answer after a recorded LOOT_READY or LOOT_OPENED (the stub client reads ctl.loot).
local function readLoot(e)
  local slots = {}
  for i, s in ipairs(list(e.slots)) do
    slots[i] = { slotType = plain(s.slotType), link = plain(s.link), name = plain(s.name), qty = plain(s.qty),
      quality = plain(s.quality), texture = plain(s.texture), currencyID = plain(s.currencyID),
      isQuest = plain(s.isQuest), questID = plain(s.questID), sources = (sourcesOf(s)) }
  end
  return { isFishing = e.isFishing == true, slots = slots }
end

-- After a LOOT_CLOSED the client shows what GetNumLootItems read at the close: usually nothing.
local function afterClose(e, read)
  local n = num(e.n)
  if not n or n < 1 or not read then return nil end
  local slots = {}
  for i = 1, math.min(n, #read.slots) do slots[i] = read.slots[i] end
  return { isFishing = e.isFishing == true, slots = slots }
end

-- A receipt the probe kept without its text (rec.receipts) is written back in the client's form.
local function receiptText(itemID, count)
  count = num(count) or 1
  return ("You receive loot: |cnIQ1:|Hitem:%s::::::::::::::::::|h[item %s]|h|r%s"):format(tostring(itemID),
    tostring(itemID), count > 1 and ("x" .. count) or ".")
end

local function lootLine(ctl, text) ctl.fire("CHAT_MSG_LOOT", text, "", "", "", "", "", 0, 0, "", 0, 1, ctl.playerGUID) end

local function feed(ctl, input, state)
  local d = input.data
  if input.kind == "cast" then
    ctl.fire("UNIT_SPELLCAST_SENT", "player", "", "Cast-replay", plain(d.spell))
    return
  elseif input.kind == "receipt" then
    lootLine(ctl, receiptText(d.itemID, d.count))
    return
  end
  local event = d.e
  if isRead(d) then
    state.read = readLoot(d)
    ctl.loot = state.read
    if event == "LOOT_READY" then ctl.fire(event, plain(d.autoLoot)) else ctl.fire(event, plain(d.autoLoot), plain(d.isFromItem)) end
  elseif event == "LOOT_CLOSED" then
    ctl.loot = afterClose(d, state.read)
    ctl.fire(event)
  elseif event == "LOOT_SLOT_CLEARED" then
    ctl.fire(event, plain(d.slot))
  elseif event == "CHAT_MSG_LOOT" then
    if d.mine == true then lootLine(ctl, plain(d.text)) end -- Catch ignores other players' lines (unrecorded text)
  elseif event == "UI_ERROR_MESSAGE" then
    ctl.fire(event, plain(d.errorType), plain(d.message))
  elseif event == "UNIT_SPELLCAST_SENT" then
    ctl.fire(event, "player", "", "Cast-replay", plain(d.spellID))
  end
end

local function verdictText(confirmed, itemID, qty, reason, inferred)
  return ("%s %sx%s%s%s"):format(confirmed and "CONFIRMED" or "UNCONFIRMED", tostring(itemID), tostring(qty),
    (not confirmed and reason ~= nil) and (" " .. tostring(reason)) or "", inferred == true and " inferred" or "")
end

-- The items of a not matched one for one in b.
local function without(a, b)
  local pool = {}
  for _, x in ipairs(b) do pool[x] = (pool[x] or 0) + 1 end
  local out = {}
  for _, x in ipairs(a) do
    if (pool[x] or 0) > 0 then pool[x] = pool[x] - 1 else out[#out + 1] = x end
  end
  return out
end

-- Until when the record's inputs are fed whatever happens: DUE_SECONDS after its last event or receipt.
local function horizonOf(ws, i)
  local rec, last = ws[i], num(ws[i].t0) or -math.huge
  for _, e in ipairs(list(rec.ev)) do if num(e.t) and e.t > last then last = e.t end end
  for _, x in ipairs(list(rec.receipts)) do if num(x.t) and x.t > last then last = x.t end end
  return last + Replay.DUE_SECONDS
end

-- Does a unit listed at one of the record's reads still await a verdict? (Catch's own pending units,
-- Adapters/Catch.lua: each knows the GetTime of the read that listed it, listedAt.)
local function ownPending(ns, own)
  for _, p in ipairs(list(ns.Catch and ns.Catch.pending)) do
    if not p.done and p.listedAt ~= nil and own[p.listedAt] then return true end
  end
  return false
end

local function replayRecord(ws, i, tl, opts, spells)
  local rec = ws[i]
  local out = { id = tostring(rec.id), recorded = {}, replayed = {}, problems = {}, notes = {} }
  local info = {} -- each verdict text's item and quantity
  for _, v in ipairs(list(rec.verdicts)) do
    local text = verdictText(v.confirmed, v.itemID, v.qty, v.reason, v.inferred)
    info[text] = { item = tostring(v.itemID), qty = num(v.qty) or 1 }
    out.recorded[#out.recorded + 1] = text
    if v.catchWindow == nil then out.filedByInference = true end
  end
  table.sort(out.recorded)
  if num(rec.dropped) then out.notes[#out.notes + 1] = ("the probe dropped %d of this window's events"):format(rec.dropped) end
  if num(rec.verdictsDropped) then
    out.notes[#out.notes + 1] = ("the probe dropped %d of this window's verdicts"):format(rec.verdictsDropped)
  end
  local merged = false
  for _, e in ipairs(list(rec.ev)) do
    for _, s in ipairs(list(e.slots)) do merged = merged or select(2, sourcesOf(s)) end
  end
  if merged then
    out.notes[#out.notes + 1] = "a slot here merges several loot sources whose IDs the capture does not keep (a probe "
      .. "before srcIds): the replay may split or join this window where Catch did not"
  end
  local own = tl.reads[i]
  local shared = {}
  for t in pairs(own) do
    if tl.owners[t] > 1 then shared[#shared + 1] = t end
  end
  table.sort(shared)
  for _, t in ipairs(shared) do
    out.problems[#out.problems + 1] = ("a read of this window and one of another came in the same millisecond (%s): "
      .. "their verdicts cannot be told apart"):format(tostring(t))
  end

  -- A record of a run whose session's earlier records are gone, close enough to the run's start that their state matters.
  out.stateUnknown = tl.lost ~= nil and num(rec.t0) ~= nil and rec.t0 - tl.startAt <= Replay.STATE_SECONDS
  out.lostBefore = tl.lost
  local horizon = horizonOf(ws, i)
  local env, ctl = W.new()
  ctl.clock = (tl.inputs[1] and tl.inputs[1].t or horizon) - 1
  if num(rec.at) then ctl.serverTime = rec.at end
  local ns = W.boot(env)
  for _, id in ipairs(spells) do ns.FISHING_SPELLS[id] = true end
  local got = {}
  ns.bus:On("CATCH_CONFIRMED", function(c) got[#got + 1] = { ok = true, c = c, t = ctl.clock } end)
  ns.bus:On("CATCH_UNCONFIRMED", function(c) got[#got + 1] = { ok = false, c = c, t = ctl.clock } end)
  if opts.prepare then opts.prepare(ns, env, ctl) end

  -- Each window the replayed Catch opens (ns.Catch.window), the ones that were current at a recorded LOOT_CLOSED, and
  -- the ones with a unit still pending (ns.Catch.pending) when the record's first read came.
  local windows, seen, closed, overlapping, atOwn = {}, {}, {}, {}, false
  local function current()
    local cw = type(ns.Catch) == "table" and type(ns.Catch.window) == "table" and ns.Catch.window or nil
    if cw and not seen[cw] then seen[cw], windows[#windows + 1] = true, cw end
    return cw
  end
  local state = {}
  for _, input in ipairs(tl.inputs) do
    if input.t > horizon and not ownPending(ns, own) then break end
    ctl.advance(math.max(0, input.t - ctl.clock))
    ctl.clock = input.t
    if not atOwn and input.kind == "event" and isRead(input.data) and own[input.t] then
      atOwn = true
      for _, p in ipairs(list(ns.Catch and ns.Catch.pending)) do
        if not p.done and type(p.window) == "table" then overlapping[p.window] = true end
      end
    end
    local closing = input.kind == "event" and input.data.e == "LOOT_CLOSED" and current()
    local ok, err = pcall(feed, ctl, input, state)
    if not ok then out.problems[#out.problems + 1] = "the replay raised: " .. tostring(err) end
    if closing then closed[closing] = true end
    current()
  end
  -- Past the horizon the replay is over: whatever loot the client still showed is assumed gone.
  ctl.loot = nil
  local ok, err = pcall(ctl.advance, Replay.SETTLE_SECONDS)
  if not ok then out.problems[#out.problems + 1] = "the replay raised: " .. tostring(err) end
  for _, e in ipairs(ctl.errors) do out.problems[#out.problems + 1] = "a handler raised: " .. tostring(e) end

  -- Replayed verdicts made after the last moment the capture shows of the session (late) are ones the client may not
  -- have made before it saved: they count only where the client recorded them too.
  local early, late = {}, {}
  for _, g in ipairs(got) do
    local at = num(g.c.unitAt) or num(g.c.windowAt) -- the read that listed the unit (a Catch before unitAt: its window's)
    if at == nil or own[at] then
      if at == nil then out.notes[#out.notes + 1] = "a replayed verdict named no window; counted as this one's" end
      local text = verdictText(g.ok, g.c.itemID, g.c.qty, g.c.reason, g.c.inferred)
      info[text] = { item = tostring(g.c.itemID), qty = num(g.c.qty) or 1 }
      out.replayed[#out.replayed + 1] = text
      if g.t > tl.reached + Replay.TICK then late[#late + 1] = text else early[#early + 1] = text end
    end
  end
  table.sort(out.replayed)
  table.sort(early)
  table.sort(late)
  out.reached = tl.reached
  out.missing, out.extra = without(out.recorded, out.replayed), without(early, out.recorded)
  out.beyond = without(late, without(out.recorded, early))
  -- The items of each Catch window no recorded LOOT_CLOSED ended that bears on the record: it holds a unit listed at one
  -- of the record's reads, or had a unit still pending when its first read came. The replay cannot know when the client
  -- stopped showing that window's loot (Catch's watcher ends it then), so it may end it later. That can change how
  -- those items were judged, in that window or in another whose unit a receipt confirmed instead, and nothing else.
  local unseen = {}
  for _, cw in ipairs(windows) do
    if not closed[cw] then
      local bears = overlapping[cw]
      for _, p in ipairs(list(cw.entries)) do
        if p.listedAt ~= nil and own[p.listedAt] then bears = true end
      end
      for _, p in ipairs(bears and list(cw.entries) or {}) do
        if type(p.catch) == "table" then unseen[tostring(p.catch.itemID)] = true end
      end
    end
  end
  local explained, items = true, {}
  for _, diff in ipairs({ out.missing, out.extra }) do
    for _, text in ipairs(diff) do
      local item = info[text].item
      if unseen[item] then items[item] = true else explained = false end
    end
  end
  out.unseenItems = {}
  for item in pairs(items) do out.unseenItems[#out.unseenItems + 1] = item end
  table.sort(out.unseenItems)
  -- How many of each item the record judged, recorded and replayed (the late ones the client lacks left out). The
  -- watcher's timing moves units between confirmed and unconfirmed, and a window still open when the capture ends has
  -- judged fewer, but neither makes the client judge more of an item than the replay.
  local counts = { recorded = {}, replayed = {} }
  for _, v in ipairs(list(rec.verdicts)) do
    local k = tostring(v.itemID)
    counts.recorded[k] = (counts.recorded[k] or 0) + (num(v.qty) or 1)
  end
  local compared = {}
  for _, text in ipairs(early) do compared[#compared + 1] = text end
  for _, text in ipairs(without(late, out.beyond)) do compared[#compared + 1] = text end
  for _, text in ipairs(compared) do
    local x = info[text]
    counts.replayed[x.item] = (counts.replayed[x.item] or 0) + x.qty
  end
  local noneOver = true
  for k, n in pairs(counts.recorded) do if n > (counts.replayed[k] or 0) then noneOver = false end end
  if #out.problems > 0 then
    out.status = "MISMATCH"
  elseif #out.missing > 0 or #out.extra > 0 then
    out.status = ((explained or out.stateUnknown) and noneOver) and "INCONCLUSIVE" or "MISMATCH"
  elseif #out.beyond > 0 then
    out.status = "INCONCLUSIVE"
  elseif #out.recorded == 0 then
    out.status = "NO-VERDICT"
  else
    out.status = "MATCH"
  end
  return out
end

function Replay.run(db, opts)
  opts = opts or {}
  local cap = type(db) == "table" and type(db.capture) == "table" and db.capture or {}
  local meta = type(cap.meta) == "table" and cap.meta or {}
  local ws = list(cap.windows)
  local result = { windows = {}, nothing = #ws == 0,
    counts = { MATCH = 0, MISMATCH = 0, ["NO-VERDICT"] = 0, INCONCLUSIVE = 0 }, synthetic = meta.synthetic }
  -- A synthetic capture casts a made-up spell as Fishing and names it; a client capture names none.
  local spells = {}
  for _, id in ipairs(list(meta.fishingSpells)) do if num(id) then spells[#spells + 1] = id end end
  for _, run in ipairs(runsOf(ws)) do
    local tl = timeline(ws, run)
    local first = ws[run[1]]
    local _, n = idOf(first)
    if n and n > 1 and num(first.t0) then tl.lost, tl.startAt = tostring(first.id), first.t0 end
    for _, i in ipairs(run) do
      local w = replayRecord(ws, i, tl, opts, spells)
      result.windows[#result.windows + 1] = w
      result.counts[w.status] = result.counts[w.status] + 1
      if w.filedByInference then result.filedByInference = true end
    end
  end
  return result
end

local function joined(t) return #t > 0 and table.concat(t, ", ") or "nothing" end

function Replay.lines(result, path)
  local out = {}
  local name = tostring(path or "the capture")
  if result.nothing then
    out[1] = ("nothing to replay: %s has no capture.windows (no loot window, or a probe from before window records)")
      :format(name)
    return out
  end
  out[#out + 1] = ("replay of %s: %d windows, each through a fresh Adapters/Catch in the stub client%s"):format(name,
    #result.windows, result.synthetic and (" (SYNTHETIC: " .. tostring(result.synthetic) .. ")") or "")
  for _, w in ipairs(result.windows) do
    if w.status == "MATCH" then
      out[#out + 1] = ("window %s MATCH: %s"):format(w.id, joined(w.recorded))
    elseif w.status == "NO-VERDICT" then
      out[#out + 1] = ("window %s NO-VERDICT: neither the client nor the replay judged it"):format(w.id)
    else
      out[#out + 1] = ("window %s %s: the client recorded %s; the replay gave %s"):format(w.id, w.status, joined(w.recorded),
        joined(w.replayed))
      if #w.missing > 0 then out[#out + 1] = "  only the client: " .. table.concat(w.missing, ", ") end
      if #w.extra > 0 then out[#out + 1] = "  only the replay: " .. table.concat(w.extra, ", ") end
      if w.status == "INCONCLUSIVE" and (#w.missing > 0 or #w.extra > 0) and #w.unseenItems > 0 then
        out[#out + 1] = ("  no LOOT_CLOSED ended a Catch window holding %s, so the capture does not show when its loot "
          .. "went away (Catch's watcher ends a window once the client shows none), or that it had by the capture's end; "
          .. "the client judged no more of any item than the replay"):format(table.concat(w.unseenItems, ", "))
      end
      if w.status == "INCONCLUSIVE" and (#w.missing > 0 or #w.extra > 0) and w.stateUnknown then
        out[#out + 1] = ("  the capture holds no record of its session before %s (the probe keeps only its latest; "
          .. "/aquarium capture clear drops them), so Catch's state from those windows is unknown here; the client judged "
          .. "no more of any item than the replay"):format(w.lostBefore)
      end
      if #w.beyond > 0 then
        out[#out + 1] = ("  the capture ends at GetTime %s, before the replay's %s: the client may not have judged it yet")
          :format(tostring(w.reached), table.concat(w.beyond, ", "))
      end
      for _, p in ipairs(w.problems) do out[#out + 1] = "  " .. p end
    end
    for _, n in ipairs(w.notes) do out[#out + 1] = "  note: " .. n end
  end
  if result.filedByInference then
    out[#out + 1] = "note: verdicts here carry no Catch window (a probe before window ids filed them by inference), "
      .. "so a misfiled one shows as a MISMATCH in two neighbouring windows"
  end
  local c = result.counts
  out[#out + 1] = ("summary: %d windows: %d MATCH, %d MISMATCH, %d NO-VERDICT%s"):format(#result.windows, c.MATCH, c.MISMATCH,
    c["NO-VERDICT"], c.INCONCLUSIVE > 0 and (", %d INCONCLUSIVE"):format(c.INCONCLUSIVE) or "")
  return out
end

function Replay.main(argv, opts)
  opts = opts or {}
  local say = opts.print or print
  local path = type(argv) == "table" and argv[1] or nil
  if type(path) ~= "string" then
    say("usage: lua tools/replay.lua <SavedVariables file>")
    return 2
  end
  local ok, db = pcall(Replay.load, path)
  if not ok then
    say(("cannot read %s: %s"):format(path, tostring(db)))
    return 2
  end
  local result = Replay.run(db, opts)
  for _, line in ipairs(Replay.lines(result, path)) do say(line) end
  return result.counts.MISMATCH > 0 and 1 or 0
end

-- Run as a script: replay the file named on the command line.
local isMain = type(arg) == "table" and type(arg[0]) == "string" and arg[0]:find("replay%.lua$") ~= nil
if isMain then os.exit(Replay.main({ ... })) end

return Replay
